// PIX DO GOLD: única ponte entre o jogo, o Mercado Pago e o saldo de Gold. Guia: docs/LOJA_GOLD.md.
//
//   POST /gold_pix          o jogo pede um Pix (login do jogador). Devolve o QR e o código para copiar.
//   POST /gold_pix/aviso    o Mercado Pago avisa que algo mudou (assinado). Só aqui o Gold é creditado.
//
// O jogo nunca diz quanto pagou: o valor vem do banco, e o pagamento é conferido direto no Mercado Pago.
// Segredos (Supabase > Edge Functions > Secrets, nunca no jogo nem no repositório):
//   MP_ACCESS_TOKEN     credencial do Mercado Pago (a de teste, até o ok do dono do jogo)
//   MP_WEBHOOK_SECRET   assinatura secreta dos avisos
// Publicar com verify_jwt desligado: o Mercado Pago não tem login do jogo. O login é conferido aqui dentro.

const env = (n: string, padrao = "") => Deno.env.get(n) ?? padrao;
const BASE = env("SUPABASE_URL");
const SERVICO = env("SUPABASE_SERVICE_ROLE_KEY");
const MP = env("MP_URL", "https://api.mercadopago.com");
const VALIDADE = "PT1H"; // tempo para pagar; o mínimo do Mercado Pago é 30 minutos

const json = (corpo: unknown, status = 200) =>
  new Response(JSON.stringify(corpo), { status, headers: { "Content-Type": "application/json" } });
const nao = (motivo: string, status = 200) => json({ ok: false, motivo }, status);

// deno-lint-ignore no-explicit-any
async function banco(funcao: string, corpo: unknown): Promise<any> {
  const r = await fetch(`${BASE}/rest/v1/rpc/${funcao}`, {
    method: "POST",
    headers: { apikey: SERVICO, Authorization: `Bearer ${SERVICO}`, "Content-Type": "application/json" },
    body: JSON.stringify(corpo),
    signal: AbortSignal.timeout(8000),
  });
  if (!r.ok) throw new Error(`banco ${funcao}: ${r.status}`);
  return await r.json();
}

function mercadoPago(caminho: string, extra: RequestInit = {}, chave = "") {
  return fetch(MP + caminho, {
    ...extra,
    headers: {
      Authorization: `Bearer ${env("MP_ACCESS_TOKEN")}`,
      "Content-Type": "application/json",
      ...(chave ? { "X-Idempotency-Key": chave } : {}),
    },
    signal: AbortSignal.timeout(12000),
  });
}

// "19.90" -> 1990, sem conta com vírgula flutuante. Qualquer outra coisa = -1, que nunca bate com o pedido.
export function centavos(valor: unknown): number {
  const m = /^(\d{1,7})(?:\.(\d{1,2}))?$/.exec(String(valor ?? ""));
  return m ? Number(m[1]) * 100 + Number((m[2] ?? "0").padEnd(2, "0")) : -1;
}

// ---------------------------------------------------------------- o jogador pede o Pix
async function pedir(req: Request): Promise<Response> {
  const u = await fetch(`${BASE}/auth/v1/user`, {
    headers: { apikey: env("SUPABASE_ANON_KEY"), Authorization: req.headers.get("authorization") ?? "" },
    signal: AbortSignal.timeout(8000),
  });
  if (!u.ok) return nao("sessao", 401);
  const conta = await u.json();
  if (!conta.id || !conta.email) return nao("sem_conta");
  const corpo = await req.json().catch(() => ({}));
  const p = await banco("gold_pedido_abrir", {
    p_conta: conta.id,
    p_pacote: String(corpo.pacote ?? ""),
    p_provedor: "mercadopago",
    p_maior_ou_responsavel: corpo.maior_ou_responsavel === true,
  });
  if (!p.ok) return json(p);
  const valor = (p.centavos / 100).toFixed(2);
  const r = await mercadoPago("/v1/orders", {
    method: "POST",
    body: JSON.stringify({
      type: "online",
      processing_mode: "automatic",
      external_reference: p.pedido,
      total_amount: valor,
      description: `${p.gold} de Gold`,
      payer: { email: conta.email },
      transactions: { payments: [{ amount: valor, payment_method: { id: "pix", type: "bank_transfer" }, expiration_time: VALIDADE }] },
    }),
  }, p.pedido);
  if (!r.ok) {
    console.error("mercado pago recusou o pedido", p.pedido, r.status);
    return nao("provedor");
  }
  const m = (await r.json()).transactions?.payments?.[0]?.payment_method ?? {};
  if (!m.qr_code) return nao("provedor");
  return json({ ok: true, pedido: p.pedido, centavos: p.centavos, gold: p.gold, codigo: m.qr_code, qr: m.qr_code_base64 ?? "" });
}

// ---------------------------------------------------------------- aviso do Mercado Pago
// x-signature: "ts=...,v1=...". O v1 é o HMAC-SHA256 de "id:...;request-id:...;ts:...;" com a assinatura secreta.
export async function assinado(req: Request, id: string, segredo: string): Promise<boolean> {
  const partes = Object.fromEntries((req.headers.get("x-signature") ?? "").split(",").map((x) => x.trim().split("=", 2)));
  if (!segredo || !/^\d+$/.test(partes.ts ?? "") || !/^[0-9a-f]{64}$/i.test(partes.v1 ?? "")) return false;
  const pedido = req.headers.get("x-request-id");
  const texto = (id ? `id:${id.toLowerCase()};` : "") + (pedido ? `request-id:${pedido};` : "") + `ts:${partes.ts};`;
  const e = new TextEncoder();
  const chave = await crypto.subtle.importKey("raw", e.encode(segredo), { name: "HMAC", hash: "SHA-256" }, false, ["verify"]);
  const v1 = Uint8Array.from(partes.v1.match(/../g)!, (h: string) => parseInt(h, 16));
  return await crypto.subtle.verify("HMAC", chave, v1, e.encode(texto)); // comparação em tempo constante
}

async function aviso(req: Request, url: URL): Promise<Response> {
  const id = url.searchParams.get("data.id") ?? "";
  if (!await assinado(req, id, env("MP_WEBHOOK_SECRET"))) return nao("assinatura", 401);
  if (!/^ORD[0-9A-Z]+$/i.test(id)) return json({ ok: true, motivo: "ignorado" });
  // o aviso só diz "olhe este pedido"; quem conta o que aconteceu é a consulta ao Mercado Pago
  const r = await mercadoPago("/v1/orders/" + id.toUpperCase());
  if (r.status === 404) return json({ ok: true, motivo: "ignorado" });
  if (!r.ok) return nao("provedor", 502); // sem 200 o Mercado Pago avisa de novo mais tarde
  const o = await r.json();
  const pedido = String(o.external_reference ?? "");
  if (!/^[0-9a-f-]{36}$/i.test(pedido)) return json({ ok: true, motivo: "ignorado" });
  let feito;
  if (o.status === "processed" && o.status_detail === "accredited") {
    feito = await banco("gold_pedido_confirmar", { p_pedido: pedido, p_pagamento: String(o.id), p_centavos: centavos(o.total_paid_amount ?? o.total_amount) });
  } else if (o.status === "refunded" || o.status === "charged_back") {
    feito = await banco("gold_pedido_estornar", { p_pedido: pedido });
  } else {
    return json({ ok: true, motivo: "ignorado" }); // criado, vencido, cancelado: nada muda no saldo
  }
  if (!feito.ok) console.error("aviso sem efeito", pedido, o.id, o.status, feito.motivo);
  return json({ ok: true, motivo: feito.motivo ?? "" });
}

if (import.meta.main) {
  Deno.serve({ port: Number(env("PORTA", "8000")) }, async (req) => {
    const url = new URL(req.url);
    try {
      if (req.method !== "POST") return nao("metodo", 405);
      return url.pathname.endsWith("/aviso") ? await aviso(req, url) : await pedir(req);
    } catch (e) {
      console.error(String(e));
      return nao("erro", 500);
    }
  });
}
