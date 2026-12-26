#!/usr/bin/env python3
"""Prova da guild (supabase/guild.sql) num banco descartável, sem tocar no Supabase.
Tudo passa pela API HTTP, com os mesmos papéis do Supabase. Uso: python3 supabase/testes/testar_guild.py"""
import concurrent.futures as cf, sys, traceback, uuid
from banco_teste import Banco

b = Banco()
N = {"conta": 0, "tag": 0}


class Conta:
    def __init__(self, nome=None):
        N["conta"] += 1
        self.id, self.nome = str(uuid.uuid4()), nome or "Jogador%d" % N["conta"]
        b.sql("insert into auth.users values ('%s'); insert into public.perfis (id, nome) values ('%s', '%s')" % (self.id, self.id, self.nome))
        self.token = b.token("authenticated", self.id)

    def __getattr__(self, funcao):          # conta.criar(p_nome=..., p_tag=...) chama /rpc/guild_criar
        def chamar(**corpo):
            s, r = b.http("POST", "/rpc/guild_" + funcao, corpo, self.token)
            assert s == 200, (s, r)
            return r
        return chamar


def nova_tag():
    N["tag"] += 1
    return "T%d" % N["tag"]


def guild(*membros):
    lider = Conta()
    r = lider.criar(p_nome="Guild %d" % (N["tag"] + 1), p_tag=nova_tag())
    assert r["ok"], r
    for m in membros:
        assert lider.convidar(p_nome=m.nome)["ok"]
        assert m.responder(p_guild=r["guild"]["id"], p_aceitar=True)["ok"]
    return lider, r["guild"]["id"]


def nao(r, motivo):
    assert r == {"ok": False, "motivo": motivo}, r


# ------------------------------------------------------------------ provas
def t_criar_poe_a_tag_em_maiuscula_e_o_dono_como_lider():
    c = Conta()
    assert c.ver()["guild"] is None
    r = c.criar(p_nome="  Lobos   do Norte ", p_tag=" lob ")
    assert r["guild"]["tag"] == "LOB" and r["guild"]["nome"] == "Lobos do Norte" and r["cargo"] == "lider", r
    assert [m["nome"] for m in r["membros"]] == [c.nome]
    nao(c.criar(p_nome="Outra", p_tag="OUT"), "ja_tem_guild")
    nao(Conta().criar(p_nome="Diferente", p_tag="lob"), "tag_em_uso")
    nao(Conta().criar(p_nome="LOBOS do norte", p_tag="LB2"), "nome_em_uso")


def t_tag_e_nome_fora_da_regra():
    c = Conta()
    for tag in ["", "A", "ABCDEF", "A B", "A]B", "ÁB", None]:
        nao(c.criar(p_nome="Certo", p_tag=tag), "tag_invalida")
    for nome in ["", "ab", "x" * 25, "oi<b>", "[ADM] eu", None]:
        nao(c.criar(p_nome=nome, p_tag="OK1"), "nome_invalido")
    assert c.criar(p_nome="União Ágil", p_tag="OK1")["ok"]


def t_tag_reservada_so_para_o_dono():
    nao(Conta().criar(p_nome="Impostores", p_tag="aoa"), "tag_em_uso")
    nao(Conta().criar(p_nome="Impostores", p_tag="ADM"), "tag_em_uso")
    assert Conta("Saint").criar(p_nome="Arena of Ascendants", p_tag="AOA")["guild"]["tag"] == "AOA"


def t_so_entra_com_convite():
    a, gid = guild()
    c = Conta()
    nao(c.responder(p_guild=gid, p_aceitar=True), "convite_nao_existe")
    assert a.convidar(p_nome=c.nome.upper())["enviados"] == [{"conta": c.id, "nome": c.nome}]
    v = c.ver()["convites"]
    assert len(v) == 1 and v[0]["id"] == gid and v[0]["de"] == a.nome, v
    r = c.responder(p_guild=gid, p_aceitar=True)
    assert r["cargo"] == "membro" and len(r["membros"]) == 2, r
    assert a.ver()["enviados"] == []


def t_recusar_e_cancelar():
    a, gid = guild()
    c = Conta()
    a.convidar(p_nome=c.nome)
    assert c.responder(p_guild=gid, p_aceitar=False)["convites"] == []
    a.convidar(p_nome=c.nome)
    assert a.cancelar_convite(p_conta=c.id)["enviados"] == []
    nao(c.responder(p_guild=gid, p_aceitar=True), "convite_nao_existe")


def t_membro_comum_nao_administra():
    m, o = Conta(), Conta()
    a, _ = guild(m, o)
    nao(m.convidar(p_nome=Conta().nome), "sem_permissao")
    nao(m.expulsar(p_conta=o.id), "sem_permissao")
    nao(m.cargo(p_conta=m.id, p_cargo="lider"), "sem_permissao")
    assert m.ver()["enviados"] == []


def t_oficial_convida_e_expulsa_so_membro():
    m, o, o2 = Conta(), Conta(), Conta()
    a, _ = guild(m, o, o2)
    a.cargo(p_conta=o.id, p_cargo="oficial"); a.cargo(p_conta=o2.id, p_cargo="oficial")
    assert o.convidar(p_nome=Conta().nome)["ok"]
    nao(o.expulsar(p_conta=a.id), "sem_permissao")
    nao(o.expulsar(p_conta=o2.id), "sem_permissao")
    nao(o.cargo(p_conta=m.id, p_cargo="oficial"), "sem_permissao")
    assert o.expulsar(p_conta=m.id)["ok"] and m.ver()["guild"] is None


def t_ninguem_mexe_na_guild_dos_outros():
    m = Conta()
    guild(m)
    z, _ = guild()
    nao(z.expulsar(p_conta=m.id), "jogador_nao_existe")
    nao(z.cargo(p_conta=m.id, p_cargo="membro"), "jogador_nao_existe")
    nao(z.convidar(p_nome=m.nome), "jogador_tem_guild")
    nao(z.convidar(p_nome="NaoExiste"), "jogador_nao_existe")


def t_passar_lideranca():
    m = Conta()
    a, _ = guild(m)
    assert a.cargo(p_conta=m.id, p_cargo="lider")["cargo"] == "oficial"
    assert m.ver()["cargo"] == "lider"


def t_lider_sai_e_o_oficial_assume_a_vazia_some():
    m, o = Conta(), Conta()
    a, gid = guild(m, o)
    a.cargo(p_conta=o.id, p_cargo="oficial")
    assert a.sair()["guild"] is None
    assert o.ver()["cargo"] == "lider" and m.ver()["cargo"] == "membro"
    b.sql("delete from auth.users where id = '%s'" % o.id)         # conta apagada também passa a liderança
    assert m.ver()["cargo"] == "lider"
    m.sair()
    assert b.sql("select count(*) from public.guilds where id = '%s'" % gid) == "0"


def t_limite_vale_com_pedidos_ao_mesmo_tempo():
    a, gid = guild()
    cs = [Conta() for _ in range(6)]
    for c in cs:
        a.convidar(p_nome=c.nome)
    for i in range(47):
        x = Conta()
        b.sql("insert into public.guild_membros (conta, guild) values ('%s', '%s')" % (x.id, gid))
    with cf.ThreadPoolExecutor(6) as ex:
        rs = list(ex.map(lambda c: c.responder(p_guild=gid, p_aceitar=True), cs))
    assert sum(r["ok"] for r in rs) == 2, rs
    nao(a.convidar(p_nome=Conta().nome), "guild_cheia")


def t_mesma_tag_ao_mesmo_tempo_so_um_leva():
    cs = [Conta() for _ in range(6)]
    with cf.ThreadPoolExecutor(6) as ex:
        rs = list(ex.map(lambda i: cs[i].criar(p_nome="Corrida %d" % i, p_tag="RACE"), range(6)))
    assert sum(r["ok"] for r in rs) == 1, rs


def t_tabelas_fechadas_e_sem_conta_nao_chama():
    a, gid = guild()
    for tab in ["guilds", "guild_membros", "guild_convites", "guild_tags_reservadas"]:
        assert b.http("GET", "/" + tab, token=a.token)[0] in (401, 403), tab
    assert b.http("POST", "/guild_membros", {"conta": Conta().id, "guild": gid}, a.token)[0] in (401, 403)
    for f in ["ver", "sair"]:
        assert b.http("POST", "/rpc/guild_" + f, {})[0] in (401, 403)
    assert b.http("POST", "/rpc/guild_travar", {"p_conta": a.id}, a.token)[0] in (401, 403)


def t_rodar_de_novo_nao_apaga_nada():
    a, _ = guild()
    b.arquivo("guild.sql")
    assert a.ver()["cargo"] == "lider"


if __name__ == "__main__":
    falhas = 0
    try:
        for arq in ["schema.sql", "guild.sql"]:
            b.arquivo(arq)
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
