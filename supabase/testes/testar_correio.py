#!/usr/bin/env python3
"""Prova do correio (supabase/correio.sql e correio_protecao.sql) no banco descartável, pela API HTTP.
Uso: python3 supabase/testes/testar_correio.py [sem-protecao]   (sem-protecao mostra a falha antiga)"""
import json, sys, uuid
from banco_teste import Banco

b, falhas = Banco(), 0


def conferir(ok, nome):
    global falhas
    print("OK    " if ok else "FALHA ", nome)
    falhas += not ok


try:
    b.arquivo("schema.sql")
    b.arquivo("correio.sql")
    if "sem-protecao" not in sys.argv:
        b.arquivo("correio_protecao.sql")
        b.arquivo("correio_protecao.sql")      # rodar de novo não pode quebrar
    b.ligar_api()
    eu, outro = str(uuid.uuid4()), str(uuid.uuid4())
    b.sql("insert into auth.users values ('%s'), ('%s')" % (eu, outro))
    tk, tk_outro = b.token("authenticated", eu), b.token("authenticated", outro)
    # a ferramenta de envio usa a chave secreta e continua podendo criar cartas
    s, _ = b.http("POST", "/correio", [{"dono": eu, "chave_unica": "c1", "titulo": "Primeira Luz", "recompensas": {"moedas": 50}}], b.token("service_role"))
    conferir(s == 201, "envio pela chave secreta")
    carta = lambda: json.loads(b.sql("select to_jsonb(c) from public.correio c"))
    alvo = "/correio?id=eq." + carta()["id"]

    conferir(len(b.http("GET", "/correio?select=id,titulo,recompensas,lido", token=tk)[1]) == 1, "o dono le a carta")
    conferir(b.http("GET", "/correio", token=tk_outro)[1] == [], "outra conta nao le")
    s, r = b.http("PATCH", alvo, {"lido": True}, tk)      # igual ao jogo: supabase_cliente.gd, correio_marcar_lido
    conferir(s == 200 and len(r) == 1 and carta()["lido"], "marcar como lida")
    b.http("PATCH", alvo, {"lido": False}, tk_outro)
    conferir(carta()["lido"], "outra conta nao marca")

    antes = carta()
    for campo, valor in [("recompensas", {"moedas": 999999}), ("expira_em", "2099-01-01"), ("titulo", "x"), ("corpo", "x"),
                         ("chave_unica", "x"), ("criado_em", "2020-01-01"), ("resgatado_em", "2020-01-01"), ("dono", outro)]:
        s, _ = b.http("PATCH", alvo, {campo: valor}, tk)
        conferir(s in (401, 403) and carta() == antes, "o jogador nao altera " + campo)
    s, _ = b.http("PATCH", alvo, {"lido": True, "recompensas": {"moedas": 999999}}, tk)
    conferir(s in (401, 403) and carta() == antes, "nem junto com marcar como lida")
    b.http("DELETE", alvo, token=tk)
    s, _ = b.http("POST", "/correio", {"dono": eu, "chave_unica": "c2", "titulo": "x", "recompensas": {"moedas": 9}}, tk)
    conferir(s in (401, 403) and b.sql("select count(*) from public.correio") == "1", "nem apaga nem cria carta")

    resgatar = lambda t: b.http("POST", "/rpc/resgatar_correio", {"p_id": antes["id"]}, t)[1]
    conferir(resgatar(tk_outro) is None, "outra conta nao resgata")
    conferir(resgatar(tk) == {"moedas": 50}, "resgatar entrega o premio enviado")
    conferir(resgatar(tk) is None, "a segunda vez nao entrega")
    b.http("PATCH", alvo, {"resgatado_em": None}, tk)
    conferir(resgatar(tk) is None, "nem zerando a data do resgate")
finally:
    b.fechar()
print("FALHAS: %d" % falhas)
sys.exit(1 if falhas else 0)
