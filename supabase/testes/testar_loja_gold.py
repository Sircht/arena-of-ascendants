#!/usr/bin/env python3
"""Prova da loja de Gold (supabase/loja_gold.sql) num banco descartável, sem tocar no Supabase.
Tudo passa pela API HTTP, com os mesmos papéis do Supabase. Uso: python3 supabase/testes/testar_loja_gold.py"""
import concurrent.futures as cf, json, sys, traceback, uuid
from banco_teste import Banco, RAIZ

b = Banco()
N = {"conta": 0}
VITRINE = json.loads((RAIZ / "data/loja_gold.json").read_text(encoding="utf-8"))
CONJ = {c["id"]: c for c in json.loads((RAIZ / "supabase/testes/conjuntos_teste.json").read_text(encoding="utf-8"))["conjuntos"]}
BRASA = CONJ["conj_teste_a"]


class Conta:
    def __init__(self, gold=0, progresso=None, perfil=True):
        N["conta"] += 1
        self.id = str(uuid.uuid4())
        b.sql("insert into auth.users values ('%s')" % self.id)
        if perfil:
            b.sql("insert into public.perfis (id, nome, progresso) values ('%s', 'Gold%d', '%s')" % (
                self.id, N["conta"], json.dumps(progresso if progresso is not None else {"gold": 99999999, "colecao": []})))
        self.token = b.token("authenticated", self.id)
        if gold:                  # saldo de partida, pelo mesmo caminho interno das compras
            b.sql("select public.gold_mover('%s', 'compra', %d, gen_random_uuid())" % (self.id, gold))

    def ver(self):
        s, r = b.http("POST", "/rpc/loja_gold_ver", {}, self.token)
        assert s == 200, (s, r)
        return r

    def comprar(self, conj=BRASA["id"], preco=BRASA["preco"], pedido=None):
        s, r = b.http("POST", "/rpc/loja_gold_comprar", {"p_conjunto": conj, "p_preco": preco, "p_pedido": pedido or str(uuid.uuid4())}, self.token)
        assert s == 200, (s, r)
        return r

    def progresso(self):
        return json.loads(b.sql("select progresso from public.perfis where id='%s'" % self.id))

    def extrato(self):
        return json.loads(b.sql("select coalesce(jsonb_agg(valor order by id), '[]') from public.gold_extrato where conta='%s'" % self.id))


def srv(funcao, **corpo):
    s, r = b.http("POST", "/rpc/" + funcao, corpo, b.token("service_role"))
    assert s == 200, (s, r)
    return r


def abrir(c, pacote="gold_500", maior=True):
    return srv("gold_pedido_abrir", p_conta=c.id, p_pacote=pacote, p_provedor="teste", p_maior_ou_responsavel=maior)


def vender(sim):
    b.sql("update public.gold_config set vende_gold = %s" % ("true" if sim else "false"))


def recusou(c, r, motivo, saldo):
    assert r["ok"] is False and r["motivo"] == motivo and "recompensa" not in r, r
    assert c.ver()["saldo"] == saldo and c.ver()["entregas"] == [] and c.progresso()["colecao"] == []


# ------------------------------------------------------------------ provas
def t_venda_nasce_desligada_e_saldo_em_zero():
    c = Conta()                                  # tem 99.999.999 de Prata no progresso
    v = c.ver()
    assert v["saldo"] == 0 and v["vende_gold"] is False, v
    assert abrir(c) == {"ok": False, "motivo": "fechada"}
    recusou(c, c.comprar(), "sem_saldo", 0)


def t_vitrine_igual_ao_arquivo_do_jogo():
    v = Conta().ver()
    assert v["pacotes"] == VITRINE["pacotes"], v["pacotes"]
    assert v["conjuntos"] == [{k: c[k] for k in ("id", "preco", "recompensa")} for c in CONJ.values()], v["conjuntos"]
    assert json.loads(VITRINE_SQL) == [c["id"] for c in VITRINE["conjuntos"]], VITRINE_SQL


def t_compra_cobra_e_entrega_uma_vez():
    c = Conta(600)
    r = c.comprar()
    assert r["ok"] and r["saldo"] == 350 and r["versao"] == 2 and r["recompensa"] == BRASA["recompensa"], r
    p = c.progresso()
    assert p["gold"] == 99999999, "Gold não mexe na Prata"
    assert p["colecao"] == BRASA["recompensa"]["colecao"] and sorted(p["owned"]) == sorted(BRASA["recompensa"]["mercado"]), p
    assert p["entregas_codigo"] == [r["entrega"]] == [e["entrega"] for e in c.ver()["entregas"]], p
    assert c.comprar()["motivo"] == "ja_tem" and c.ver()["saldo"] == 350 and c.extrato() == [600, -250]


def t_queda_de_rede_nao_cobra_de_novo():
    c, pedido = Conta(600), str(uuid.uuid4())
    a, z = c.comprar(pedido=pedido), c.comprar(pedido=pedido)
    assert a["entrega"] == z["entrega"] and z["ok"] and z["saldo"] == 350 and c.extrato() == [600, -250], (a, z)


def t_cliques_juntos_nao_gastam_o_mesmo_saldo():
    for _ in range(4):
        c = Conta(500)                           # dá para um de 500, ou para os dois de 250
        alvos = [x for x in CONJ.values() if x["preco"] <= 500] * 5
        with cf.ThreadPoolExecutor(12) as ex:
            rs = list(ex.map(lambda x: c.comprar(x["id"], x["preco"]), alvos))
        gasto = sum(x["preco"] for x, r in zip(alvos, rs) if r["ok"])
        assert gasto == 500 and c.ver()["saldo"] == 0, (gasto, rs)


def t_preco_que_o_jogador_viu_e_o_que_vale():
    c = Conta(600)
    for preco in [1, 0, -250, 249, None]:
        recusou(c, c.comprar(preco=preco), "preco_mudou", 600)
    recusou(c, c.comprar(conj="inventado"), "fora_da_loja", 600)


def t_quem_ja_tem_tudo_nao_paga_e_quem_tem_parte_pode():
    tudo = {"colecao": BRASA["recompensa"]["colecao"], "owned": BRASA["recompensa"]["mercado"]}
    c = Conta(600, tudo)
    assert c.comprar()["motivo"] == "ja_tem" and c.ver()["saldo"] == 600
    c = Conta(600, dict(tudo, owned=["aura_brasas"]))
    assert c.comprar()["ok"] and c.progresso()["colecao"] == tudo["colecao"]


def t_sem_perfil_nao_cobra():
    c = Conta(600, perfil=False)
    assert c.comprar()["motivo"] == "sem_perfil" and c.ver()["saldo"] == 600


def t_pagamento_credita_uma_vez_com_o_valor_certo():
    vender(True)
    c = Conta()
    assert abrir(c, maior=False)["motivo"] == "precisa_responsavel" and abrir(c, "nada")["motivo"] == "fora_da_loja"
    p = abrir(c)
    assert (p["centavos"], p["gold"]) == (990, 525), p
    assert srv("gold_pedido_confirmar", p_pedido=p["pedido"], p_pagamento="pg1", p_centavos=1)["motivo"] == "valor_diferente"
    assert c.ver()["saldo"] == 0
    with cf.ThreadPoolExecutor(8) as ex:         # o provedor repete o aviso
        rs = list(ex.map(lambda _: srv("gold_pedido_confirmar", p_pedido=p["pedido"], p_pagamento="pg1", p_centavos=990), range(8)))
    assert all(r["ok"] for r in rs) and c.ver()["saldo"] == 525 and c.extrato() == [525], rs
    # o mesmo pagamento não serve para outro pedido
    q = abrir(c)
    s, _ = b.http("POST", "/rpc/gold_pedido_confirmar", {"p_pedido": q["pedido"], "p_pagamento": "pg1", "p_centavos": 990}, b.token("service_role"))
    assert s == 409 and c.ver()["saldo"] == 525
    vender(False)


def t_mudar_o_preco_nao_muda_pedido_aberto():
    vender(True)
    c = Conta()
    p = abrir(c)
    b.sql("update public.gold_pacotes set centavos = 1, gold = 9 where id = 'gold_500'")
    r = srv("gold_pedido_confirmar", p_pedido=p["pedido"], p_pagamento="pg2", p_centavos=990)
    b.arquivo("loja_gold.sql")                   # volta a vitrine
    assert r["ok"] and c.ver()["saldo"] == 525, r
    vender(False)


def t_estorno_tira_o_gold_uma_vez_e_saldo_negativo_nao_compra():
    vender(True)
    c = Conta()
    p = abrir(c)
    assert srv("gold_pedido_estornar", p_pedido=p["pedido"])["motivo"] == "nao_pago"
    srv("gold_pedido_confirmar", p_pedido=p["pedido"], p_pagamento="pg3", p_centavos=990)
    assert c.comprar()["ok"]
    assert srv("gold_pedido_estornar", p_pedido=p["pedido"])["saldo"] == -250
    assert srv("gold_pedido_estornar", p_pedido=p["pedido"])["motivo"] == "repetido" and c.ver()["saldo"] == -250
    assert c.comprar("conj_teste_b", 250)["motivo"] == "sem_saldo"
    assert srv("gold_pedido_confirmar", p_pedido=p["pedido"], p_pagamento="pg3", p_centavos=990)["estado"] == "estornado" and c.ver()["saldo"] == -250
    vender(False)


def t_jogador_nao_alcanca_tabela_nem_funcao_de_pagamento():
    c = Conta()
    tabelas = b.sql("select string_agg(relname, ',') from pg_class where relkind='r' and relname like 'gold\\_%'").split(",")
    assert len(tabelas) == 7, tabelas
    for token in [c.token, None]:
        for t in tabelas:
            for metodo, corpo in [("GET", None), ("POST", {}), ("PATCH", {"saldo": 9}), ("DELETE", None)]:
                s, _ = b.http(metodo, "/" + t, corpo, token)
                assert s in (400, 401, 403), (metodo, t, s)
    assert c.ver()["saldo"] == 0
    abertas = b.sql("select string_agg(p.proname, ',' order by p.proname) from pg_proc p where p.pronamespace='public'::regnamespace "
                    "and p.proname like '%gold%' and has_function_privilege('authenticated', p.oid, 'execute')")
    assert abertas == "loja_gold_comprar,loja_gold_ver", abertas
    assert b.sql("select count(*) from pg_proc p where p.proname like '%gold%' and has_function_privilege('anon', p.oid, 'execute')") == "0"
    assert b.sql("select count(*) from pg_class where relname like 'gold\\_%' and relkind='r' and not relrowsecurity") == "0"


def t_mexer_no_progresso_nao_da_gold():
    c = Conta()
    s, _ = b.http("PATCH", "/perfis?id=eq." + c.id, {"progresso": {"gold": 1, "saldo": 5000, "gold_carteira": 5000}}, c.token)
    assert s == 200 and c.ver()["saldo"] == 0


def t_cada_conta_ve_so_o_que_e_seu():
    a, z = Conta(600), Conta()
    assert a.comprar()["ok"]
    assert z.ver()["saldo"] == 0 and z.ver()["entregas"] == []


def t_saldo_sempre_bate_com_o_extrato():
    ruim = b.sql("select count(*) from public.gold_carteiras c where saldo <> (select coalesce(sum(valor), 0) from public.gold_extrato e where e.conta = c.conta)")
    assert ruim == "0", ruim


def t_migracao_pode_rodar_de_novo_sem_mexer_em_saldo():
    c = Conta(600)
    b.arquivo("loja_gold.sql")
    assert c.ver()["saldo"] == 600 and c.ver()["vende_gold"] is False


if __name__ == "__main__":
    falhas = 0
    try:
        for arq in ["schema.sql", "codigos_promocionais.sql", "loja_gold.sql"]:
            b.arquivo(arq)
        VITRINE_SQL = b.sql("select coalesce(jsonb_agg(id order by ordem), '[]') from public.gold_conjuntos where ativo")
        b.conjuntos_teste()
        b.ligar_api()
        for nome, f in list(globals().items()):
            if nome.startswith("t_") and (len(sys.argv) < 2 or sys.argv[1] in nome):
                try:
                    f()
                    print("OK    ", nome[2:].replace("_", " "))
                except Exception:
                    falhas += 1
                    print("FALHA ", nome[2:].replace("_", " "))
                    traceback.print_exc()
    finally:
        b.fechar()
    print("FALHAS: %d" % falhas)
    sys.exit(1 if falhas else 0)
