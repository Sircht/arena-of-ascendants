#!/usr/bin/env python3
"""Prova do Pix do Gold (supabase/functions/gold_pix) com um Mercado Pago de mentira e o banco descartável.
Nenhum dinheiro e nenhuma conta de verdade. Uso: DENO=/caminho/deno python3 supabase/testes/testar_gold_pix.py"""
import hashlib, hmac, http.server, json, os, shutil, subprocess, sys, threading, time, traceback, urllib.error, urllib.request, uuid
from banco_teste import Banco, RAIZ, _porta

SEGREDO = "assinatura-de-teste"
b = Banco()
contas, ordens, recebidos = {}, {}, []      # token -> conta; id -> pedido no Mercado Pago; o que ele recebeu
falha = {"mp": 0}


class Falso(http.server.BaseHTTPRequestHandler):
    """Faz o papel do Mercado Pago (/v1/orders), do login (/auth/v1/user) e repassa /rest/v1 ao PostgREST."""
    def log_message(self, *a): pass

    def _dar(self, s, corpo):
        d = json.dumps(corpo).encode()
        self.send_response(s); self.send_header("Content-Type", "application/json"); self.send_header("Content-Length", str(len(d)))
        self.end_headers(); self.wfile.write(d)

    def do_GET(self):
        if self.path == "/auth/v1/user":
            c = contas.get(self.headers["Authorization"])
            return self._dar(200, c) if c else self._dar(401, {})
        o = ordens.get(self.path.split("/")[-1])
        self._dar(falha["mp"] or (200 if o else 404), o or {})

    def do_POST(self):
        corpo = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        if self.path.startswith("/rest/v1"):
            s, r = b.http("POST", self.path[8:], corpo, self.headers["Authorization"][7:])
            return self._dar(s, r)
        recebidos.append((dict(self.headers), corpo))
        if falha["mp"]:
            return self._dar(falha["mp"], {})
        i = "ORD" + uuid.uuid4().hex.upper()
        ordens[i] = {"id": i, "status": "action_required", "status_detail": "waiting_transfer",
                     "external_reference": corpo["external_reference"], "total_amount": corpo["total_amount"]}
        self._dar(201, dict(ordens[i], transactions={"payments": [{"payment_method": {"qr_code": "00020126-" + i, "qr_code_base64": "QUJD"}}]}))


def chamar(caminho, corpo=None, cab=None):
    req = urllib.request.Request(FUNCAO + caminho, method="POST", data=json.dumps(corpo or {}).encode(), headers=dict({"Content-Type": "application/json"}, **(cab or {})))
    try:
        with urllib.request.urlopen(req, timeout=20) as r:
            return r.status, json.loads(r.read())
    except urllib.error.HTTPError as e:
        return e.code, json.loads(e.read() or b"{}")


class Conta:
    def __init__(self):
        self.id = str(uuid.uuid4())
        b.sql("insert into auth.users values ('%s'); insert into public.perfis (id, nome) values ('%s', 'P%s')" % (self.id, self.id, self.id[:8]))
        self.aut = "Bearer " + b.token("authenticated", self.id)
        contas[self.aut] = {"id": self.id, "email": "comprador@example.com"}

    def pedir(self, pacote="gold_500", maior=True):
        return chamar("", {"pacote": pacote, "maior_ou_responsavel": maior}, {"Authorization": self.aut})[1]

    def saldo(self):
        return b.http("POST", "/rpc/loja_gold_ver", {}, self.aut[7:])[1]["saldo"]


def avisar(i, segredo=SEGREDO, id_assinado=None):
    ts, rid = str(int(time.time() * 1000)), str(uuid.uuid4())
    texto = "id:%s;request-id:%s;ts:%s;" % ((id_assinado or i).lower(), rid, ts)
    v1 = hmac.new(segredo.encode(), texto.encode(), hashlib.sha256).hexdigest()
    return chamar("/aviso?data.id=%s&type=order" % i, {"type": "order"}, {"x-signature": "ts=%s,v1=%s" % (ts, v1), "x-request-id": rid})


def ordem(r):
    return next(o for o in ordens.values() if o["external_reference"] == r["pedido"])


def pagar(r, valor=None):
    o = ordem(r)
    o.update(status="processed", status_detail="accredited", total_paid_amount=valor or o["total_amount"])
    return o["id"]


def vender(sim, testador=None):
    b.sql("update public.gold_config set vende_gold = %s, testador = %s" % (sim, "'%s'" % testador if testador else "null"))


def t_venda_desligada_nao_chega_ao_provedor():
    vender(False)
    n = len(recebidos)
    assert Conta().pedir()["motivo"] == "fechada" and len(recebidos) == n


def t_so_o_testador_compra_com_a_venda_desligada():
    a, z = Conta(), Conta()
    vender(False, a.id)
    assert a.pedir()["ok"] and z.pedir()["motivo"] == "fechada"
    vender(True)


def t_pedido_leva_o_preco_do_banco_e_nao_credita_sozinho():
    c = Conta()
    r = c.pedir()
    cab, corpo = recebidos[-1]
    assert r["ok"] and r["codigo"].startswith("00020126") and r["centavos"] == 990, r
    assert corpo["total_amount"] == "9.90" and corpo["transactions"]["payments"][0]["amount"] == "9.90"
    assert corpo["transactions"]["payments"][0]["payment_method"] == {"id": "pix", "type": "bank_transfer"}
    assert {k.lower(): v for k, v in cab.items()}["x-idempotency-key"] == r["pedido"]
    assert avisar(ordem(r)["id"])[0] == 200 and c.saldo() == 0


def t_pagamento_credita_uma_vez_com_o_bonus():
    c = Conta()
    i = pagar(c.pedir())
    for _ in range(3):
        assert avisar(i)[0] == 200
    assert c.saldo() == 525


def t_aviso_falso_ou_trocado_nao_credita():
    c = Conta()
    i = pagar(c.pedir())
    assert avisar(i, segredo="chute")[0] == 401
    assert avisar(i, id_assinado="ORD0000")[0] == 401
    assert chamar("/aviso?data.id=" + i)[0] == 401
    assert c.saldo() == 0


def t_valor_menor_nao_credita():
    c = Conta()
    assert avisar(pagar(c.pedir(), "0.01"))[0] == 200 and c.saldo() == 0


def t_devolucao_tira_o_gold_uma_vez():
    c = Conta()
    r = c.pedir()
    i = pagar(r)
    avisar(i)
    ordem(r).update(status="refunded", status_detail="refunded")
    avisar(i), avisar(i)
    assert c.saldo() == 0


def t_provedor_fora_do_ar_pede_novo_aviso():
    c = Conta()
    i = pagar(c.pedir())
    falha["mp"] = 503
    assert avisar(i)[0] == 502 and c.pedir()["motivo"] == "provedor"
    falha["mp"] = 0
    assert avisar(i)[0] == 200 and c.saldo() == 525


def t_precisa_de_conta_idade_e_pacote_de_verdade():
    c = Conta()
    assert chamar("", {"pacote": "gold_500"}, {"Authorization": "Bearer nada"})[0] == 401
    assert c.pedir(maior=False)["motivo"] == "precisa_responsavel" and c.pedir("gold_1")["motivo"] == "fora_da_loja"


def t_no_maximo_dez_pedidos_sem_pagar_por_hora():
    c = Conta()
    assert [c.pedir()["ok"] for _ in range(11)] == [True] * 10 + [False]


if __name__ == "__main__":
    falhas, f = 0, None
    try:
        for arq in ["schema.sql", "codigos_promocionais.sql", "loja_gold.sql"]:
            b.arquivo(arq)
        b.ligar_api()
        srv = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Falso)
        threading.Thread(target=srv.serve_forever, daemon=True).start()
        base, porta = "http://127.0.0.1:%d" % srv.server_port, _porta()
        FUNCAO = "http://127.0.0.1:%d/gold_pix" % porta
        env = dict(os.environ, SUPABASE_URL=base, MP_URL=base, SUPABASE_SERVICE_ROLE_KEY=b.token("service_role"), SUPABASE_ANON_KEY="anon",
                   MP_ACCESS_TOKEN="TEST", MP_WEBHOOK_SECRET=SEGREDO, PORTA=str(porta), NO_PROXY="127.0.0.1")
        f = subprocess.Popen([os.environ.get("DENO") or shutil.which("deno"), "run", "--allow-net=127.0.0.1,0.0.0.0", "--allow-env", str(RAIZ / "supabase/functions/gold_pix/index.ts")],
                             env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        for _ in range(100):
            try:
                chamar("")
                break
            except OSError:
                time.sleep(0.1)
        vender(True)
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
        if f:
            f.kill()
        b.fechar()
    print("FALHAS: %d" % falhas)
    sys.exit(1 if falhas else 0)
