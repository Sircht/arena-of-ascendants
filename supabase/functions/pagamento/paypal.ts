// PAYPAL (Orders v2). Segredos só no servidor: PAYPAL_CLIENT_ID, PAYPAL_CLIENT_SECRET, PAYPAL_WEBHOOK_ID.
// PAYPAL_AMBIENTE: só a palavra "producao" cobra de verdade. Vazio ou qualquer outra coisa = sandbox.
// deno-lint-ignore-file no-explicit-any
import { type Ambiente, centavos, env, type Meio, type Pedido, type Resultado } from "./contrato.ts";

const NADA: Resultado = { situacao: "nada" };
const ORDEM = /^[A-Z0-9]{1,36}$/;
const PEDIDO = /^[0-9a-f-]{36}$/i;

const ambiente = (): Ambiente => env("PAYPAL_AMBIENTE") === "producao" ? "producao" : "sandbox";

function base(): string {
  const teste = env("PAYPAL_URL"); // só o teste automático usa, e só nesta máquina
  if (/^http:\/\/127\.0\.0\.1:\d+$/.test(teste)) return teste;
  return ambiente() === "producao" ? "https://api-m.paypal.com" : "https://api-m.sandbox.paypal.com";
}

let passe = { valor: "", ate: 0 };
async function entrar(): Promise<string> {
  if (Date.now() < passe.ate) return passe.valor;
  const r = await fetch(base() + "/v1/oauth2/token", {
    method: "POST",
    headers: {
      Authorization: "Basic " + btoa(`${env("PAYPAL_CLIENT_ID")}:${env("PAYPAL_CLIENT_SECRET")}`),
      "Content-Type": "application/x-www-form-urlencoded",
    },
    body: "grant_type=client_credentials",
    signal: AbortSignal.timeout(8000),
  });
  if (!r.ok) throw new Error(`paypal entrar: ${r.status}`);
  const d = await r.json();
  passe = { valor: d.access_token, ate: Date.now() + (Number(d.expires_in) - 60) * 1000 };
  return passe.valor;
}

async function chamar(metodo: string, caminho: string, corpo?: string, chave = ""): Promise<Response> {
  return await fetch(base() + caminho, {
    method: metodo,
    headers: {
      Authorization: "Bearer " + await entrar(),
      "Content-Type": "application/json",
      Prefer: "return=representation",
      ...(chave ? { "PayPal-Request-Id": chave } : {}), // repetir a chamada não cria nem cobra de novo
    },
    body: corpo,
    signal: AbortSignal.timeout(12000),
  });
}

// Lê uma captura (o dinheiro cobrado) e diz o que ela vale para o saldo.
function lerCaptura(c: any, ordem: string): Resultado {
  const pedido = String(c?.custom_id ?? "");
  if (!PEDIDO.test(pedido)) return NADA;
  const dados = { pedido, ordem, pagamento: String(c.id), centavos: c.amount?.currency_code === "BRL" ? centavos(c.amount.value) : -1 };
  if (c.status === "COMPLETED") return { situacao: "pago", ...dados };
  if (c.status === "REFUNDED") return { situacao: "estornado", ...dados };
  return { situacao: "nada", ...dados }; // pendente, recusada ou devolvida em parte
}

// Cobra uma ordem que o jogador aprovou. Pode ser chamada duas vezes (volta e aviso): cobra uma só.
async function capturar(ordem: string, ligado: boolean): Promise<Resultado> {
  if (!ORDEM.test(ordem)) return NADA;
  const ver = async () => {
    const r = await chamar("GET", "/v2/checkout/orders/" + ordem);
    if (r.status === 404) return null;
    if (!r.ok) throw new Error(`paypal ordem: ${r.status}`);
    return await r.json();
  };
  let o = await ver();
  if (o?.status === "APPROVED") {
    if (!ligado) return { situacao: "nada", ordem };
    const r = await chamar("POST", `/v2/checkout/orders/${ordem}/capture`, "{}", "captura-" + ordem);
    // 422 = já cobrada pela outra chamada, ou recusada: a ordem conta qual dos dois
    if (!r.ok && r.status !== 422) throw new Error(`paypal captura: ${r.status}`);
    o = r.ok ? await r.json() : await ver();
  }
  const u = o?.purchase_units?.[0];
  const c = u?.payments?.captures?.[0];
  return c ? lerCaptura({ custom_id: u.custom_id, ...c }, ordem) : { situacao: "nada", ordem };
}

async function verCaptura(id: string): Promise<Resultado> {
  if (!ORDEM.test(id)) return NADA;
  const r = await chamar("GET", "/v2/payments/captures/" + id);
  if (r.status === 404) return NADA;
  if (!r.ok) throw new Error(`paypal consulta: ${r.status}`);
  const c = await r.json();
  return lerCaptura(c, String(c.supplementary_data?.related_ids?.order_id ?? ""));
}

// Contestação aberta só é registrada. No fim: perdida tira o Gold, ganha devolve o que tinha sido tirado.
async function contestacao(id: string): Promise<Resultado> {
  if (!/^[A-Z0-9-]{1,255}$/i.test(id)) return NADA;
  const r = await chamar("GET", "/v1/customer/disputes/" + id);
  if (r.status === 404) return NADA;
  if (!r.ok) throw new Error(`paypal contestação: ${r.status}`);
  const d = await r.json();
  const lido = await verCaptura(String(d.disputed_transactions?.[0]?.seller_transaction_id ?? ""));
  if (lido.situacao !== "pago") return lido; // devolvida inteira já é estorno; em parte só registra
  const fim = d.status === "RESOLVED" ? d.dispute_outcome?.outcome_code : "";
  const situacao = fim === "RESOLVED_BUYER_FAVOUR" ? "estornado" : fim === "RESOLVED_SELLER_FAVOUR" || fim === "CANCELED_BY_BUYER" ? "restituido" : "nada";
  return { ...lido, situacao };
}

// Quem confere a assinatura é o próprio PayPal. O aviso vai de volta com o texto original, sem remontar.
async function assinado(req: Request, corpo: string): Promise<boolean> {
  const campos: Record<string, string> = { webhook_id: env("PAYPAL_WEBHOOK_ID") };
  for (const [campo, cab] of [["auth_algo", "auth-algo"], ["cert_url", "cert-url"], ["transmission_id", "transmission-id"], ["transmission_sig", "transmission-sig"], ["transmission_time", "transmission-time"]]) {
    campos[campo] = req.headers.get("paypal-" + cab) ?? "";
  }
  if (Object.values(campos).some((v) => !v)) return false;
  const r = await chamar("POST", "/v1/notifications/verify-webhook-signature", JSON.stringify(campos).slice(0, -1) + `,"webhook_event":${corpo}}`);
  if (r.status === 400 || r.status === 422) return false;
  if (!r.ok) throw new Error(`paypal assinatura: ${r.status}`);
  return (await r.json()).verification_status === "SUCCESS";
}

export const paypal: Meio = {
  ambiente,
  pronto: () => ["PAYPAL_CLIENT_ID", "PAYPAL_CLIENT_SECRET", "PAYPAL_WEBHOOK_ID"].every((n) => env(n) !== ""),

  async criar(p: Pedido, volta: string) {
    const valor = { currency_code: "BRL", value: (p.centavos / 100).toFixed(2) };
    const nome = `${p.gold} de Gold`;
    const r = await chamar("POST", "/v2/checkout/orders", JSON.stringify({
      intent: "CAPTURE",
      purchase_units: [{
        custom_id: p.pedido,
        invoice_id: p.pedido,
        description: nome,
        amount: { ...valor, breakdown: { item_total: valor } },
        items: [{ name: nome, quantity: "1", category: "DIGITAL_GOODS", unit_amount: valor }],
      }],
      payment_source: {
        paypal: {
          experience_context: {
            brand_name: "Arena of Ascendants",
            locale: "pt-BR",
            shipping_preference: "NO_SHIPPING",
            user_action: "PAY_NOW",
            return_url: volta,
            cancel_url: volta + "?cancelado=1",
          },
        },
      },
    }), p.pedido);
    if (!r.ok) throw new Error(`paypal criar: ${r.status}`);
    const o = await r.json();
    const link = o.links?.find((l: any) => l.rel === "payer-action" || l.rel === "approve")?.href ?? "";
    if (!ORDEM.test(o.id ?? "") || !link) throw new Error("paypal criar: resposta sem link");
    return { ordem: o.id, link };
  },

  async voltou(url: URL, ligado: boolean) {
    return url.searchParams.has("cancelado") ? NADA : await capturar(url.searchParams.get("token") ?? "", ligado);
  },

  conferir: capturar,

  async aviso(req: Request, corpo: string, ligado: boolean) {
    let e: any;
    try {
      e = JSON.parse(corpo);
    } catch {
      return null;
    }
    if (!await assinado(req, corpo)) return null;
    const evento = String(e.id ?? "");
    const recurso = e.resource ?? {};
    if (e.event_type === "CHECKOUT.ORDER.APPROVED") return { ...await capturar(String(recurso.id), ligado), evento };
    if (String(e.event_type).startsWith("CUSTOMER.DISPUTE.")) return { ...await contestacao(String(recurso.dispute_id ?? "")), evento };
    if (!String(e.event_type).startsWith("PAYMENT.CAPTURE.")) return NADA;
    // o aviso só diz "olhe esta captura". Na devolução o recurso é a devolução, e a captura vem no link "up"
    const acima = recurso.links?.find((l: any) => l.rel === "up")?.href ?? "";
    const id = /\/captures\/([A-Z0-9]+)$/.exec(acima)?.[1] ?? String(recurso.id ?? "");
    const lido = { ...await verCaptura(id), evento };
    // o PayPal tirou o dinheiro (contestação), mas a captura pode continuar como concluída
    if (e.event_type === "PAYMENT.CAPTURE.REVERSED" && lido.pedido) lido.situacao = "estornado";
    return lido;
  },
};
