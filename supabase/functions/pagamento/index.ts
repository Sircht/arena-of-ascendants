// PAGAMENTO DO GOLD: única porta entre o jogo, o meio de pagamento e o saldo. Guia: docs/PAGAMENTO.md.
//
//   POST /pagamento                o jogo pede uma cobrança (login do jogador). Devolve o link para pagar.
//   GET  /pagamento/volta/<meio>   o navegador volta do provedor: o servidor cobra e confere.
//   POST /pagamento/aviso/<meio>   aviso assinado do provedor. Vale mesmo se o jogador fechar o navegador.
//   POST /pagamento/reconciliar    tarefa agendada: acha pagamento sem crédito e resolve (PAGAMENTO_TAREFA_CHAVE).
//
// NASCE DESLIGADO: sem PAGAMENTO_LIGADO = "sim" nada é cobrado. Desligar não perde quem já pagou: o aviso
// de pagamento concluído ou devolvido continua valendo.
// Publicar com verify_jwt desligado: o provedor não tem login do jogo. O login é conferido aqui dentro.
import { env, type Meio, type Resultado } from "./contrato.ts";
import { paypal } from "./paypal.ts";

const MEIOS: Record<string, Meio> = { paypal };

const BASE = env("SUPABASE_URL");
const SERVICO = env("SUPABASE_SERVICE_ROLE_KEY");
const ligado = () => env("PAGAMENTO_LIGADO") === "sim";

const json = (corpo: unknown, status = 200) =>
  new Response(JSON.stringify(corpo), { status, headers: { "Content-Type": "application/json" } });
const nao = (motivo: string, status = 200) => json({ ok: false, motivo }, status);
const texto = (t: string, status = 200) => new Response(t, { status, headers: { "Content-Type": "text/plain; charset=utf-8" } });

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

// O jogador pede a cobrança. O preço vem do banco: o jogo só diz qual pacote.
async function pedir(req: Request): Promise<Response> {
  if (!ligado()) return nao("fechada");
  const u = await fetch(`${BASE}/auth/v1/user`, {
    headers: { apikey: env("SUPABASE_ANON_KEY"), Authorization: req.headers.get("authorization") ?? "" },
    signal: AbortSignal.timeout(8000),
  });
  if (!u.ok) return nao("sessao", 401);
  const conta = await u.json();
  const corpo = await req.json().catch(() => ({}));
  const nome = String(corpo.meio ?? "");
  const meio = Object.hasOwn(MEIOS, nome) ? MEIOS[nome] : null;
  if (!conta.id || !meio?.pronto()) return nao("fechada");
  const p = await banco("pagamento_abrir", {
    p_conta: conta.id,
    p_pacote: String(corpo.pacote ?? ""),
    p_provedor: nome,
    p_ambiente: meio.ambiente(),
    p_maior_ou_responsavel: corpo.maior_ou_responsavel === true,
  });
  if (!p.ok) return json(p);
  try {
    const { ordem, link } = await meio.criar(p, `${BASE}/functions/v1/pagamento/volta/${nome}`);
    // sem guardar o número da ordem a reconciliação não a acharia: se falhar, o jogador nem recebe o link
    await banco("pagamento_guardar_ordem", { p_pedido: p.pedido, p_ordem: ordem });
    return json({ ok: true, pedido: p.pedido, centavos: p.centavos, gold: p.gold, link });
  } catch (e) {
    console.error("cobrança não criada", p.pedido, String(e));
    return nao("provedor");
  }
}

// Único lugar que manda creditar ou tirar Gold. O banco confere pedido, valor e repetição.
async function concluir(nome: string, r: Resultado): Promise<boolean> {
  if (!r.pedido) return false;
  const f = await banco("pagamento_concluir", {
    p_provedor: nome,
    p_ambiente: MEIOS[nome].ambiente(),
    p_situacao: r.situacao,
    p_pedido: r.pedido,
    p_pagamento: r.pagamento ?? null,
    p_centavos: r.centavos ?? null,
    p_ordem: r.ordem ?? null,
    p_evento: r.evento ?? null,
  });
  if (!f.ok) console.error("pagamento sem efeito, conferir à mão", nome, r.pedido, r.pagamento, r.situacao, f.motivo);
  return f.ok && r.situacao === "pago";
}

// Rede de segurança: o jogador pagou, mas a volta e o aviso se perderam. Roda sozinha a cada poucos minutos.
async function reconciliar(req: Request): Promise<Response> {
  const chave = env("PAGAMENTO_TAREFA_CHAVE");
  if (!chave || await resumo(req.headers.get("authorization") ?? "") !== await resumo("Bearer " + chave)) return nao("chave", 401);
  const conta = { vistos: 0, creditados: 0, falhas: 0 };
  for (const [nome, meio] of Object.entries(MEIOS)) {
    if (!meio.pronto()) continue;
    const fila: { ordem: string }[] = await banco("pagamento_pendentes", { p_provedor: nome, p_ambiente: meio.ambiente() });
    while (fila.length) {
      await Promise.all(fila.splice(0, 5).map(async ({ ordem }) => {
        conta.vistos++;
        try {
          const r = await meio.conferir(ordem, ligado());
          if (r.situacao !== "nada" && await concluir(nome, r)) conta.creditados++;
        } catch (e) {
          conta.falhas++; // fica para a próxima rodada
          console.error("reconciliar", ordem, String(e));
        }
      }));
    }
  }
  return json({ ok: true, ...conta });
}

// compara resumos, e não a chave, para o tempo de resposta não dar pista dela
async function resumo(t: string): Promise<string> {
  return [...new Uint8Array(await crypto.subtle.digest("SHA-256", new TextEncoder().encode(t)))].join();
}

if (import.meta.main) {
  Deno.serve({ port: Number(env("PORTA", "8000")) }, async (req) => {
    const url = new URL(req.url);
    const [, rota = "", nome = ""] = /\/pagamento(?:\/(volta|aviso)\/([a-z]+))?\/?$/.exec(url.pathname) ?? [];
    try {
      if (url.pathname.endsWith("/pagamento/reconciliar")) return req.method === "POST" ? await reconciliar(req) : nao("metodo", 405);
      if (!rota) return req.method === "POST" ? await pedir(req) : nao("metodo", 405);
      if (!Object.hasOwn(MEIOS, nome) || !MEIOS[nome].pronto()) return nao("fechada", 503);
      if (rota === "volta" && req.method === "GET") {
        const pago = await concluir(nome, await MEIOS[nome].voltou(url, ligado()));
        return texto(pago ? "Pagamento confirmado. O Gold já está na sua conta. Pode voltar ao jogo." : "Pagamento ainda não confirmado. Se você pagou, o Gold chega assim que a confirmação sair. Pode voltar ao jogo.");
      }
      if (rota === "aviso" && req.method === "POST") {
        const r = await MEIOS[nome].aviso(req, await req.text(), ligado());
        if (!r) return nao("assinatura", 401);
        await concluir(nome, r);
        return json({ ok: true });
      }
      return nao("metodo", 405);
    } catch (e) {
      console.error(String(e)); // sem resposta 200 o provedor avisa de novo mais tarde
      return rota === "volta" ? texto("Não deu para confirmar agora. Se você pagou, o Gold chega assim que a confirmação sair. Pode voltar ao jogo.", 502) : nao("erro", 502);
    }
  });
}
