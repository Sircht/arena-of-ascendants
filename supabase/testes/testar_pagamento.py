#!/usr/bin/env python3
"""Prova do pagamento do Gold (supabase/functions/pagamento) com um PayPal de mentira e o banco descartável.
Nenhum dinheiro e nenhuma conta de verdade. Uso: DENO=/caminho/deno python3 supabase/testes/testar_pagamento.py"""
import http.server, json, os, shutil, subprocess, sys, threading, time, traceback, urllib.error, urllib.request, uuid
from banco_teste import Banco, RAIZ, _porta

WEBHOOK = "WEBHOOKTESTE"
b = Banco()
contas, ordens, capturas, chaves, disputas, recebidos = {}, {}, {}, {}, {}, []
falha = {"pp": 0}
sinc = threading.Lock()


class Falso(http.server.BaseHTTPRequestHandler):
    """Faz o papel do PayPal, do login (/auth/v1/user) e repassa /rest/v1 ao PostgREST."""
    def log_message(self, *a): pass

    def _dar(self, s, corpo):
        d = json.dumps(corpo).encode()
        self.send_response(s); self.send_header("Content-Type", "application/json"); self.send_header("Content-Length", str(len(d)))
        self.end_headers(); self.wfile.write(d)

    def do_GET(self):
        if self.path == "/auth/v1/user":
            c = contas.get(self.headers["Authorization"])
            return self._dar(200, c) if c else self._dar(401, {})
        o = (capturas if "/captures/" in self.path else disputas if "/disputes/" in self.path else ordens).get(self.path.split("/")[-1])
        self._dar(falha["pp"] or (200 if o else 404), o or {})

    def do_POST(self):
        texto = self.rfile.read(int(self.headers["Content-Length"])).decode()
        if self.path.startswith("/rest/v1"):
            s, r = b.http("POST", self.path[8:], json.loads(texto), self.headers["Authorization"][7:])
            return self._dar(s, r)
        if falha["pp"]:
            return self._dar(falha["pp"], {})
        if self.path == "/v1/oauth2/token":
            return self._dar(200, {"access_token": "passe", "expires_in": 32400})
        if self.path.endswith("verify-webhook-signature"):
            c = json.loads(texto)
            # a assinatura vale para o texto exato do aviso: se o servidor remontar o JSON, não confere
            certo = c["webhook_id"] == WEBHOOK and c["transmission_sig"] == "s" + str(abs(hash(texto.split('"webhook_event":', 1)[1][:-1])))
            return self._dar(200, {"verification_status": "SUCCESS" if certo else "FAILURE"})
        corpo, chave = json.loads(texto), self.headers["PayPal-Request-Id"]
        with sinc:
            recebidos.append((self.path, chave, corpo))
            if self.path.endswith("/capture"):
                o = ordens[self.path.split("/")[-2]]
                if o["status"] != "APPROVED":
                    return self._dar(200, o) if chave in chaves else self._dar(422, {"details": [{"issue": "ORDER_ALREADY_CAPTURED"}]})
                chaves[chave] = 1
                u, i = o["purchase_units"][0], uuid.uuid4().hex[:17].upper()
                capturas[i] = {"id": i, "status": "COMPLETED", "amount": {"currency_code": "BRL", "value": u["amount"]["value"]}, "custom_id": u["custom_id"],
                               "supplementary_data": {"related_ids": {"order_id": o["id"]}}}
                o.update(status="COMPLETED")
                u["payments"] = {"captures": [capturas[i]]}
                return self._dar(201, o)
            i = uuid.uuid4().hex[:17].upper()
            ordens[i] = {"id": i, "status": "PAYER_ACTION_REQUIRED", "purchase_units": corpo["purchase_units"]}
        self._dar(200, dict(ordens[i], links=[{"rel": "payer-action", "href": "https://www.sandbox.paypal.com/checkoutnow?token=" + i}]))


def chamar(caminho, corpo=None, cab=None, metodo="POST"):
    dados = corpo.encode() if isinstance(corpo, str) else json.dumps(corpo or {}).encode()
    req = urllib.request.Request(FUNCAO + caminho, method=metodo, data=dados if metodo == "POST" else None, headers=dict({"Content-Type": "application/json"}, **(cab or {})))
    try:
        with urllib.request.urlopen(req, timeout=20) as r:
            s, t = r.status, r.read().decode()
    except urllib.error.HTTPError as e:
        s, t = e.code, e.read().decode()
    try:
        return s, json.loads(t)
    except ValueError:
        return s, t


class Conta:
    def __init__(self, testador=True):
        self.id = str(uuid.uuid4())
        b.sql("insert into auth.users values ('%s'); insert into public.perfis (id, nome) values ('%s', 'P%s')" % (self.id, self.id, self.id[:8]))
        self.aut = "Bearer " + b.token("authenticated", self.id)
        contas[self.aut] = {"id": self.id, "email": "comprador@example.com"}
        if testador:
            vender(False, self.id)

    def pedir(self, pacote="gold_500", maior=True, meio="paypal"):
        r = chamar("", {"meio": meio, "pacote": pacote, "maior_ou_responsavel": maior}, {"Authorization": self.aut})[1]
        if r["ok"]:
            r["ordem"] = r["link"].split("token=")[1]
        return r

    def aprovado(self):
        r = self.pedir()
        ordens[r["ordem"]]["status"] = "APPROVED"
        return r

    def saldo(self):
        return b.http("POST", "/rpc/loja_gold_ver", {}, self.aut[7:])[1]["saldo"]


def voltar(r, extra=""):
    return chamar("/volta/paypal?token=%s&PayerID=X%s" % (r["ordem"], extra), metodo="GET")


def avisar(tipo, recurso, assinatura=None, evento=None, sem=None):
    texto = json.dumps({"id": evento or "WH-" + uuid.uuid4().hex, "event_type": tipo, "resource": recurso, "nota": "R$ 9,90 é 1.0"}, ensure_ascii=False, indent=1)
    cab = {"paypal-auth-algo": "SHA256withRSA", "paypal-cert-url": "https://api.sandbox.paypal.com/cert", "paypal-transmission-id": "t1",
           "paypal-transmission-time": "2026-12-23T00:00:00Z", "paypal-transmission-sig": assinatura or "s" + str(abs(hash(texto)))}
    cab.pop(sem, None)
    return chamar("/aviso/paypal", texto, cab)[0]


def captura(r):
    return ordens[r["ordem"]]["purchase_units"][0]["payments"]["captures"][0]


def cobrancas(r):
    return sum(p.endswith(r["ordem"] + "/capture") for p, _, _ in recebidos)


def vender(sim, testador=None):
    b.sql("update public.gold_config set vende_gold = %s, testador = %s" % (sim, "'%s'" % testador if testador else "null"))


def registro(r):
    return b.sql("select string_agg(situacao, ',' order by id) from public.pagamento_registro where pedido = '%s'" % r["pedido"])


def t_desligado_nao_abre_nem_cobra_mas_conclui_o_que_ja_foi_pago():
    global FUNCAO
    c = Conta()
    r, pago = c.aprovado(), c.aprovado()
    ligada, n = FUNCAO, len(recebidos)
    FUNCAO = DESLIGADA
    try:
        assert c.pedir()["motivo"] == "fechada"
        assert voltar(r)[0] == 200 and avisar("CHECKOUT.ORDER.APPROVED", {"id": r["ordem"]}) == 200
        assert len(recebidos) == n and c.saldo() == 0
        FUNCAO = ligada
        b.sql("update public.pagamento_registro set provedor = 'x' where pedido = '%s'" % pago["pedido"])
        voltar(pago)                               # cobrou, mas o crédito não saiu
        b.sql("update public.pagamento_registro set provedor = 'paypal' where pedido = '%s'" % pago["pedido"])
        FUNCAO = DESLIGADA
        assert c.saldo() == 0
        assert avisar("PAYMENT.CAPTURE.COMPLETED", {"id": captura(pago)["id"]}) == 200 and c.saldo() == 525
    finally:
        FUNCAO = ligada


def t_sem_credencial_nada_abre():
    global FUNCAO
    ligada, FUNCAO = FUNCAO, SEM_CHAVE
    try:
        assert Conta().pedir()["motivo"] == "fechada" and chamar("/aviso/paypal")[0] == 503
    finally:
        FUNCAO = ligada


def t_em_sandbox_so_o_testador_compra_mesmo_com_a_venda_ligada():
    a, z = Conta(), Conta(False)
    assert a.pedir()["ok"] and z.pedir()["motivo"] == "fechada"
    vender(True)
    assert z.pedir()["motivo"] == "fechada"


def t_pedido_leva_o_preco_do_banco_e_nao_credita_sozinho():
    c = Conta()
    r = c.pedir()
    _, chave, corpo = recebidos[-1]
    u = corpo["purchase_units"][0]
    assert r["ok"] and r["centavos"] == 990 and r["gold"] == 525 and chave == r["pedido"] == u["custom_id"]
    assert u["amount"]["value"] == "9.90" and u["amount"]["currency_code"] == "BRL" and u["items"][0]["category"] == "DIGITAL_GOODS"
    assert corpo["intent"] == "CAPTURE" and corpo["payment_source"]["paypal"]["experience_context"]["return_url"].endswith("/pagamento/volta/paypal")
    assert "comprador@" not in json.dumps(corpo)
    assert voltar(r)[0] == 200 and c.saldo() == 0 and cobrancas(r) == 0      # voltou sem aprovar


def t_volta_e_avisos_repetidos_creditam_uma_vez():
    c = Conta()
    r = c.aprovado()
    assert "confirmado" in voltar(r)[1] and c.saldo() == 525
    voltar(r)
    for _ in range(3):
        assert avisar("PAYMENT.CAPTURE.COMPLETED", {"id": captura(r)["id"]}, evento="WH-igual-" + r["ordem"]) == 200
    assert avisar("CHECKOUT.ORDER.APPROVED", {"id": r["ordem"]}) == 200
    assert c.saldo() == 525 and cobrancas(r) == 1
    assert registro(r).startswith("aberto,ordem,pago")
    assert b.sql("select count(*) from public.pagamento_registro where evento = 'WH-igual-%s'" % r["ordem"]) == "1"


def t_volta_e_aviso_ao_mesmo_tempo_creditam_uma_vez():
    c = Conta()
    r = c.aprovado()
    ts = [threading.Thread(target=f) for f in [lambda: voltar(r), lambda: avisar("CHECKOUT.ORDER.APPROVED", {"id": r["ordem"]})] * 3]
    [t.start() for t in ts], [t.join() for t in ts]
    assert c.saldo() == 525 and len([x for x in capturas.values() if x["custom_id"] == r["pedido"]]) == 1


def t_fechou_o_navegador_o_aviso_cobra_e_credita():
    c = Conta()
    r = c.aprovado()
    assert avisar("CHECKOUT.ORDER.APPROVED", {"id": r["ordem"]}) == 200 and c.saldo() == 525


def t_cancelar_nao_cobra():
    c = Conta()
    r = c.aprovado()
    assert voltar(r, "&cancelado=1")[0] == 200 and cobrancas(r) == 0 and c.saldo() == 0


def t_aviso_falso_nao_credita():
    c = Conta()
    r = c.aprovado()
    assert avisar("CHECKOUT.ORDER.APPROVED", {"id": r["ordem"]}, assinatura="chute") == 401
    assert avisar("CHECKOUT.ORDER.APPROVED", {"id": r["ordem"]}, sem="paypal-transmission-sig") == 401
    assert chamar("/aviso/paypal", "isto não é json")[0] == 401
    assert c.saldo() == 0 and cobrancas(r) == 0


def t_valor_ou_moeda_diferente_nao_credita():
    for troca in [{"value": "0.01"}, {"currency_code": "USD"}]:
        c = Conta()
        r = c.aprovado()
        b.sql("update public.pagamento_registro set ambiente = 'producao' where pedido = '%s'" % r["pedido"])
        voltar(r)                                  # pedido de outro ambiente: também não credita
        b.sql("update public.pagamento_registro set ambiente = 'sandbox' where pedido = '%s'" % r["pedido"])
        assert c.saldo() == 0
        captura(r)["amount"].update(troca)
        assert avisar("PAYMENT.CAPTURE.COMPLETED", {"id": captura(r)["id"]}) == 200 and c.saldo() == 0


def t_pendente_espera_e_credita_depois():
    c = Conta()
    r = c.aprovado()
    ordens[r["ordem"]].update(status="COMPLETED")
    cap = {"id": "PEND" + r["ordem"][:10], "status": "PENDING", "amount": {"currency_code": "BRL", "value": "9.90"}, "custom_id": r["pedido"]}
    capturas[cap["id"]] = cap
    ordens[r["ordem"]]["purchase_units"][0]["payments"] = {"captures": [cap]}
    assert "ainda não" in voltar(r)[1] and c.saldo() == 0
    cap["status"] = "COMPLETED"
    assert avisar("PAYMENT.CAPTURE.COMPLETED", {"id": cap["id"]}) == 200 and c.saldo() == 525


def t_devolucao_e_contestacao_tiram_o_gold_uma_vez():
    for tipo, estado in [("PAYMENT.CAPTURE.REFUNDED", "REFUNDED"), ("PAYMENT.CAPTURE.REVERSED", "COMPLETED")]:
        c = Conta()
        r = c.aprovado()
        voltar(r)
        captura(r)["status"] = estado
        devolucao = {"id": "DEV1", "links": [{"rel": "up", "href": "https://api.sandbox.paypal.com/v2/payments/captures/" + captura(r)["id"]}]}
        assert avisar(tipo, devolucao) == 200 and avisar(tipo, devolucao) == 200 and c.saldo() == 0, tipo


def t_devolucao_em_parte_so_registra():
    c = Conta()
    r = c.aprovado()
    voltar(r)
    captura(r)["status"] = "PARTIALLY_REFUNDED"
    assert avisar("PAYMENT.CAPTURE.REFUNDED", {"id": captura(r)["id"]}) == 200 and c.saldo() == 525 and registro(r).endswith("nada")


def contestar(r, fim=None):
    d = {"dispute_id": "PP-D-" + r["ordem"], "status": "RESOLVED" if fim else "OPEN", "disputed_transactions": [{"seller_transaction_id": captura(r)["id"]}]}
    if fim:
        d["dispute_outcome"] = {"outcome_code": fim}
    disputas[d["dispute_id"]] = d
    return avisar("CUSTOMER.DISPUTE.RESOLVED" if fim else "CUSTOMER.DISPUTE.CREATED", {"dispute_id": d["dispute_id"]})


def t_contestacao_ganha_devolve_o_gold_e_perdida_tira():
    c = Conta()
    r = c.aprovado()
    voltar(r)
    assert contestar(r) == 200 and c.saldo() == 525                      # aberta: só registra
    for volta_completa in range(2):                                      # tirar e devolver funciona mais de uma vez
        assert avisar("PAYMENT.CAPTURE.REVERSED", {"id": captura(r)["id"]}, evento="WH-rev%d-%s" % (volta_completa, r["ordem"])) == 200 and c.saldo() == 0
        assert contestar(r, "RESOLVED_SELLER_FAVOUR") == 200 and c.saldo() == 525
        assert contestar(r, "CANCELED_BY_BUYER") == 200 and c.saldo() == 525
        # aviso velho repetido depois de ganhar não tira de novo
        assert avisar("PAYMENT.CAPTURE.REVERSED", {"id": captura(r)["id"]}, evento="WH-rev%d-%s" % (volta_completa, r["ordem"])) == 200 and c.saldo() == 525
    assert contestar(r, "RESOLVED_BUYER_FAVOUR") == 200 and c.saldo() == 0
    voltar(r)
    assert c.saldo() == 0


def t_gold_gasto_e_contestado_deixa_saldo_negativo():
    c = Conta()
    r = c.aprovado()
    voltar(r)
    b.http("POST", "/rpc/loja_gold_comprar", {"p_conjunto": "gold_moldura_chama", "p_preco": 250, "p_pedido": str(uuid.uuid4())}, c.aut[7:])
    contestar(r, "RESOLVED_BUYER_FAVOUR")
    assert c.saldo() == -250
    contestar(r, "RESOLVED_SELLER_FAVOUR")
    assert c.saldo() == 275


def t_contestacao_antes_do_credito_nao_credita_ate_ganhar():
    c = Conta()
    r = c.aprovado()
    b.sql("update public.pagamento_registro set ambiente = 'producao' where pedido = '%s'" % r["pedido"])
    voltar(r)
    b.sql("update public.pagamento_registro set ambiente = 'sandbox' where pedido = '%s'" % r["pedido"])
    avisar("PAYMENT.CAPTURE.REVERSED", {"id": captura(r)["id"]})
    avisar("PAYMENT.CAPTURE.COMPLETED", {"id": captura(r)["id"]})
    assert c.saldo() == 0
    contestar(r, "RESOLVED_SELLER_FAVOUR")
    assert c.saldo() == 525


def reconciliar(chave="tarefa"):
    return chamar("/reconciliar", {}, {"Authorization": "Bearer " + chave})


def envelhecer(r, tempo="10 minutes"):
    b.sql("update public.pagamento_registro set criado_em = now() - interval '%s' where pedido = '%s'" % (tempo, r["pedido"]))


def t_reconciliacao_acha_pago_sem_credito_e_credita_uma_vez():
    global FUNCAO
    c = Conta()
    aprovado, cobrado, novo, velho, largado = c.aprovado(), c.aprovado(), c.aprovado(), c.aprovado(), c.pedir()
    b.sql("update public.pagamento_registro set ambiente = 'producao' where pedido = '%s'" % cobrado["pedido"])
    voltar(cobrado)                                # o PayPal cobrou e o crédito se perdeu
    b.sql("update public.pagamento_registro set ambiente = 'sandbox' where pedido = '%s'" % cobrado["pedido"])
    [envelhecer(r) for r in (aprovado, cobrado, largado)], envelhecer(velho, "4 days")
    assert reconciliar("chute")[0] == 401 and chamar("/reconciliar")[0] == 401 and c.saldo() == 0
    ligada, FUNCAO = FUNCAO, DESLIGADA             # desligado: credita o que já foi cobrado, não cobra mais nada
    try:
        reconciliar()
        assert c.saldo() == 525 and cobrancas(aprovado) == 0
    finally:
        FUNCAO = ligada
    s, d = reconciliar()
    assert s == 200 and d["creditados"] >= 1 and d["falhas"] == 0 and c.saldo() == 1050, d
    reconciliar()
    assert c.saldo() == 1050 and cobrancas(novo) == cobrancas(velho) == cobrancas(largado) == 0


def t_provedor_fora_do_ar_pede_novo_aviso():
    c = Conta()
    r = c.aprovado()
    falha["pp"] = 503
    assert avisar("CHECKOUT.ORDER.APPROVED", {"id": r["ordem"]}) == 502 and voltar(r)[0] == 502 and c.pedir()["motivo"] == "provedor"
    falha["pp"] = 0
    assert avisar("CHECKOUT.ORDER.APPROVED", {"id": r["ordem"]}) == 200 and c.saldo() == 525


def t_precisa_de_conta_idade_pacote_e_meio_de_verdade():
    c = Conta()
    assert chamar("", {"meio": "paypal", "pacote": "gold_500"}, {"Authorization": "Bearer nada"})[0] == 401
    assert c.pedir(maior=False)["motivo"] == "precisa_responsavel" and c.pedir("gold_1")["motivo"] == "fora_da_loja"
    assert c.pedir(meio="outro")["motivo"] == "fechada" and c.pedir(meio="constructor")["motivo"] == "fechada"
    assert chamar("/aviso/outro")[0] == 503 and chamar("", metodo="GET")[0] == 405


def t_jogador_nao_alcanca_o_pagamento_pelo_banco():
    c = Conta()
    r = c.aprovado()
    corpo = {"p_provedor": "paypal", "p_ambiente": "sandbox", "p_situacao": "pago", "p_pedido": r["pedido"], "p_pagamento": "X", "p_centavos": 990, "p_ordem": "", "p_evento": "x"}
    assert b.http("POST", "/rpc/pagamento_concluir", corpo, c.aut[7:])[0] in (401, 403, 404) and c.saldo() == 0


def subir(**extra):
    porta = _porta()
    env = dict(os.environ, SUPABASE_URL=BASE, PAYPAL_URL=BASE, SUPABASE_SERVICE_ROLE_KEY=b.token("service_role"), SUPABASE_ANON_KEY="anon", PORTA=str(porta), NO_PROXY="127.0.0.1",
               PAGAMENTO_LIGADO="sim", PAGAMENTO_TAREFA_CHAVE="tarefa", PAYPAL_CLIENT_ID="id", PAYPAL_CLIENT_SECRET="x", PAYPAL_WEBHOOK_ID=WEBHOOK)
    env.update(extra)
    processos.append(subprocess.Popen([os.environ.get("DENO") or shutil.which("deno"), "run", "--allow-net=127.0.0.1,0.0.0.0", "--allow-env", str(RAIZ / "supabase/functions/pagamento/index.ts")],
                                      env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL))
    url = "http://127.0.0.1:%d/pagamento" % porta
    for _ in range(100):
        try:
            urllib.request.urlopen(url, timeout=5)
        except urllib.error.HTTPError:
            return url
        except OSError:
            time.sleep(0.1)
    raise RuntimeError("a função não subiu")


if __name__ == "__main__":
    falhas, processos = 0, []
    try:
        for arq in ["schema.sql", "codigos_promocionais.sql", "loja_gold.sql", "pagamento.sql", "pagamento.sql"]:
            b.arquivo(arq)
        b.ligar_api()
        srv = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Falso)
        threading.Thread(target=srv.serve_forever, daemon=True).start()
        BASE = "http://127.0.0.1:%d" % srv.server_port
        FUNCAO, DESLIGADA, SEM_CHAVE = subir(), subir(PAGAMENTO_LIGADO=""), subir(PAYPAL_CLIENT_SECRET="")
        for nome, t in list(globals().items()):
            if nome.startswith("t_"):
                try:
                    t()
                    print("OK    ", nome[2:].replace("_", " "))
                except Exception:
                    falhas += 1
                    print("FALHA ", nome[2:].replace("_", " "))
                    traceback.print_exc()
    finally:
        [p.kill() for p in processos]
        b.fechar()
    print("FALHAS: %d" % falhas)
    sys.exit(1 if falhas else 0)
