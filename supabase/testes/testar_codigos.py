#!/usr/bin/env python3
"""Prova dos códigos promocionais (supabase/codigos_promocionais.sql) num banco descartável.
Tudo passa pela API HTTP, com os mesmos papéis do Supabase. Uso: python3 supabase/testes/testar_codigos.py"""
import concurrent.futures as cf, json, re, sys, traceback, uuid
from banco_teste import Banco, RAIZ

b = Banco()
N = {"conta": 0, "lote": 0, "ip": 0}
PREMIO = {"ouro": 150, "colecao": ["moldura_beta_tester", "tit_errante"], "mercado": ["aura_brasas"]}


def ip_novo():
    N["ip"] += 1
    return "198.51.%d.%d" % (N["ip"] // 250, N["ip"] % 250 + 1)


class Conta:
    def __init__(self, progresso=None, perfil=True):
        N["conta"] += 1
        self.id, self.ip = str(uuid.uuid4()), ip_novo()
        b.sql("insert into auth.users values ('%s')" % self.id)
        if perfil:
            b.sql("insert into public.perfis (id, nome, progresso) values ('%s', 'Teste%d', '%s')" % (
                self.id, N["conta"], json.dumps(progresso if progresso is not None else {"gold": 10, "colecao": []})))
        self.token = b.token("authenticated", self.id)

    def resgatar(self, codigo, pedido=None, ip=None):
        s, r = b.http("POST", "/rpc/resgatar_codigo", {"p_codigo": codigo, "p_pedido": pedido or str(uuid.uuid4())}, self.token, ip or self.ip)
        assert s == 200, (s, r)
        return r

    def progresso(self):
        return json.loads(b.sql("select progresso from public.perfis where id='%s'" % self.id))

    def entregas(self):
        return int(b.sql("select count(*) from public.codigos_entregas where conta='%s'" % self.id))

    def passar(self, tempo):     # volta as tentativas no relógio, como se o tempo tivesse passado
        b.sql("update public.codigos_tentativas set criado_em = criado_em - interval '%s' where conta='%s'" % (tempo, self.id))


def admin(funcao, **corpo):
    return b.http("POST", "/rpc/" + funcao, corpo, b.token("service_role"))


def gerar(n=1, premio=None, expira=None):
    N["lote"] += 1
    s, r = admin("codigos_admin_gerar", p_nome="lote %d" % N["lote"], p_recompensa=premio or PREMIO, p_quantidade=n, p_expira_em=expira)
    assert s == 200, (s, r)
    return r["lote"], [c["codigo"] for c in r["codigos"]]


def nada(c, r, motivo="invalido"):
    assert r["ok"] is False and r["motivo"] == motivo, r
    assert "recompensa" not in r, r
    assert c.entregas() == 0 and c.progresso() == {"gold": 10, "colecao": []}, c.progresso()


# ------------------------------------------------------------------ provas
def t_valido_resgata_uma_vez_e_entra_na_conta():
    c, (_, cods) = Conta(), gerar()
    r = c.resgatar(cods[0])
    assert r["ok"] and r["recompensa"] == PREMIO and r["versao"] == 2, r
    p = c.progresso()
    assert p["gold"] == 160 and p["colecao"] == PREMIO["colecao"] and p["inv"] == {"aura_brasas": 1} and p["owned"] == ["aura_brasas"], p
    assert p["entregas_codigo"] == [r["entrega"]], p


def t_segunda_vez_falha():
    a, z, (_, cods) = Conta(), Conta(), gerar()
    assert a.resgatar(cods[0])["ok"]
    nada(z, z.resgatar(cods[0]))
    r = a.resgatar(cods[0])
    assert not r["ok"] and r["motivo"] == "ja_seu" and "recompensa" not in r, r
    assert a.progresso()["gold"] == 160 and a.entregas() == 1


def t_simultaneo_so_um_ganha():
    for _ in range(5):
        contas, (_, cods) = [Conta() for _ in range(12)], gerar()
        with cf.ThreadPoolExecutor(12) as ex:
            rs = list(ex.map(lambda c: c.resgatar(cods[0]), contas))
        assert sum(r["ok"] for r in rs) == 1, rs
        assert sum(c.entregas() for c in contas) == 1
        assert sum(c.progresso()["gold"] == 160 for c in contas) == 1


def t_repetir_apos_queda_de_rede_nao_duplica():
    c, (_, cods) = Conta(), gerar()
    pedido = str(uuid.uuid4())
    with cf.ThreadPoolExecutor(8) as ex:       # o mesmo pedido chegando várias vezes, até junto
        rs = list(ex.map(lambda _: c.resgatar(cods[0], pedido), range(8)))
    rs.append(c.resgatar(cods[0], pedido))
    assert all(r["ok"] for r in rs) and len({r["entrega"] for r in rs}) == 1, rs
    assert c.progresso()["gold"] == 160 and c.entregas() == 1


def t_erro_no_meio_nao_consome_o_codigo():
    c, (_, cods) = Conta(perfil=False), gerar()
    assert c.resgatar(cods[0])["motivo"] == "sem_perfil"
    assert Conta().resgatar(cods[0])["ok"]


def t_errado_expirado_e_revogado_dao_a_mesma_resposta():
    lote_exp, exp = gerar(expira="2099-01-01T00:00:00Z")
    b.sql("update public.codigos_lotes set expira_em = now() - interval '1 second' where id='%s'" % lote_exp)
    lote_rev, rev = gerar()
    assert admin("codigos_admin_revogar", p_lote=lote_rev)[1] == 1
    _, usado = gerar()
    assert Conta().resgatar(usado[0])["ok"]
    respostas = []
    for cod in ["ABCD-EFGH-JKMN-PQRS", "", "x" * 5000, exp[0], rev[0], usado[0]]:
        c = Conta()
        r = c.resgatar(cod)
        nada(c, r)
        respostas.append(json.dumps(r, sort_keys=True))
    assert len(set(respostas)) == 1, respostas


def t_digitacao_aceita_minuscula_espaco_e_sem_traco():
    _, cods = gerar(3)
    for cod in [" %s " % cods[0].lower(), cods[1].replace("-", ""), cods[2].replace("-", " ")]:
        assert Conta().resgatar(cod)["ok"], "forma de digitar recusada"


def t_chute_bloqueia_a_conta_e_a_espera_cresce():
    c, (_, cods) = Conta(), gerar()
    for _ in range(5):
        assert c.resgatar("ERRADO")["motivo"] == "invalido"
    r = c.resgatar(cods[0])                      # nem o código certo passa durante o bloqueio
    nada(c, r, "bloqueado")
    assert 0 < r["espera_s"] <= 60, r
    esperas = []
    for passo in ["61 seconds"] * 5 + ["16 minutes"] * 5 + ["61 minutes"] * 5:
        c.passar(passo)
        assert c.resgatar("ERRADO")["motivo"] == "invalido"
        esperas.append(c.resgatar("ERRADO")["espera_s"])
    assert esperas[0] <= 60 and 60 < esperas[4] <= 900 and 900 < esperas[9] <= 3600 and esperas[14] > 3600, esperas
    c.passar("25 hours")
    assert c.resgatar(cods[0])["ok"], "o bloqueio devia acabar"


def t_chute_em_paralelo_nao_fura_o_limite():
    c = Conta()
    with cf.ThreadPoolExecutor(16) as ex:
        rs = list(ex.map(lambda _: c.resgatar("ERRADO"), range(40)))
    assert sum(r["motivo"] == "invalido" for r in rs) == 5, rs


def t_chute_trocando_de_conta_bloqueia_o_ip():
    ip, erros = ip_novo(), 0
    for _ in range(8):
        c = Conta()
        for _ in range(4):
            erros += c.resgatar("ERRADO", ip=ip)["motivo"] == "invalido"
    assert erros == 30, erros
    _, cods = gerar()
    c = Conta()
    nada(c, c.resgatar(cods[0], ip=ip), "bloqueado")
    assert c.resgatar(cods[0], ip=ip_novo())["ok"]


def t_tentativas_ficam_registradas_sem_codigo_nem_ip():
    c = Conta()
    c.resgatar("MEU-CHUTE-SECRETO")
    linha = b.sql("select to_jsonb(t) from public.codigos_tentativas t where conta='%s'" % c.id)
    assert '"inexistente"' in linha and "CHUTE" not in linha and c.ip not in linha, linha


def t_banco_guarda_so_hash():
    _, cods = gerar(20)
    c = Conta()
    c.resgatar(cods[0])
    tudo = b.sql("select string_agg(x, ' ') from (select to_jsonb(t)::text x from public.codigos_promocionais t union all "
                 "select to_jsonb(t)::text from public.codigos_lotes t union all select to_jsonb(t)::text from public.codigos_entregas t "
                 "union all select to_jsonb(t)::text from public.codigos_tentativas t) q").upper()
    for cod in cods:
        assert cod not in tudo and cod.replace("-", "") not in tudo
        assert cod.replace("-", "").encode().hex().upper() not in tudo, "código só em hexadecimal, não em hash"
    # sem o pepper do cofre, o hash simples do código não acha a linha
    assert b.sql("select count(*) from public.codigos_promocionais where hash = sha256(convert_to('%s','utf8'))" % cods[1].replace("-", "")) == "0"
    assert b.sql("select count(*) from public.codigos_promocionais where octet_length(hash) <> 32") == "0"


def t_codigo_forte_e_legivel():
    _, cods = gerar(1000)
    assert len(set(cods)) == 1000
    assert all(re.fullmatch(r"([2-9AC-HJKMNPQRTV-Y]{4}-){3}[2-9AC-HJKMNPQRTV-Y]{4}", c) for c in cods), cods[0]
    letras = "".join(cods).replace("-", "")
    contagem = {x: letras.count(x) for x in set(letras)}
    assert len(contagem) == 27 and min(contagem.values()) > 470 and max(contagem.values()) < 720, contagem


def t_jogador_nao_alcanca_tabela_nem_funcao_admin():
    c, (lote, _) = Conta(), gerar()
    for token in [c.token, None]:
        for t in ["codigos_promocionais", "codigos_lotes", "codigos_entregas", "codigos_tentativas"]:
            for metodo, corpo in [("GET", None), ("POST", {}), ("PATCH", {"criado_em": "2020-01-01"}), ("DELETE", None)]:
                s, _ = b.http(metodo, "/" + t + ("" if metodo in ("GET", "POST") else "?criado_em=gt.2000-01-01"), corpo, token)
                assert s in (401, 403), (metodo, t, s)
        for f, corpo in [("codigos_admin_gerar", {"p_nome": "x", "p_recompensa": PREMIO, "p_quantidade": 1, "p_expira_em": None}),
                         ("codigos_admin_lotes", {}), ("codigos_admin_listar", {"p_lote": lote}), ("codigos_admin_revogar", {"p_lote": lote})]:
            s, r = b.http("POST", "/rpc/" + f, corpo, token)
            assert s in (401, 403), (f, s, r)
    assert b.http("POST", "/rpc/resgatar_codigo", {"p_codigo": "x", "p_pedido": str(uuid.uuid4())})[0] in (401, 403)
    # nenhuma função de apoio ficou aberta para o jogador
    abertas = b.sql("select string_agg(p.proname, ',' order by p.proname) from pg_proc p where p.pronamespace='public'::regnamespace "
                    "and p.proname like '%codigo%' and has_function_privilege('authenticated', p.oid, 'execute')")
    assert abertas == "minhas_entregas_codigo,resgatar_codigo", abertas
    assert b.sql("select count(*) from pg_class where relname like 'codigos\\_%' and relkind='r' and not relrowsecurity") == "0"


def t_entregas_mostram_so_as_minhas():
    a, z, (_, cods) = Conta(), Conta(), gerar()
    r = a.resgatar(cods[0])
    s, minhas = b.http("POST", "/rpc/minhas_entregas_codigo", {}, a.token)
    assert s == 200 and [(m["entrega"], m["recompensa"]) for m in minhas] == [(r["entrega"], PREMIO)], minhas
    assert b.http("POST", "/rpc/minhas_entregas_codigo", {}, z.token)[1] == []


def t_nao_estraga_o_que_a_conta_ja_tinha():
    c = Conta({"gold": 5, "colecao": ["tit_errante"], "owned": ["nome_ouro"], "xp": 77})
    _, cods = gerar()
    assert c.resgatar(cods[0])["ok"]
    p = c.progresso()
    assert p["xp"] == 77 and sorted(p["colecao"]) == ["moldura_beta_tester", "tit_errante"], p
    assert p["inv"] == {"nome_ouro": 1, "aura_brasas": 1} and sorted(p["owned"]) == ["aura_brasas", "nome_ouro"], p


def t_admin_lista_revoga_e_recusa_premio_invalido():
    lote, cods = gerar(4)
    c = Conta()
    assert c.resgatar(cods[0])["ok"]
    assert admin("codigos_admin_revogar", p_lote=lote, p_numero=2)[1] == 1
    assert admin("codigos_admin_revogar", p_lote=lote, p_numero=1)[1] == 0, "código usado não se revoga"
    s, l = admin("codigos_admin_listar", p_lote=lote)
    assert [x["estado"] for x in l] == ["usado", "revogado", "nao_usado", "nao_usado"] and l[0]["conta"].startswith("Teste"), l
    b.sql("update public.codigos_lotes set expira_em = now() - interval '1 day' where id='%s'" % lote)
    r = [x for x in admin("codigos_admin_lotes")[1] if x["lote"] == lote][0]
    assert (r["nao_usado"], r["usado"], r["expirado"], r["revogado"]) == (0, 1, 2, 1), r
    for ruim in [{}, {"ouro": -5}, {"ouro": 1.5}, {"ouro": 10**9}, {"gema": 1}, {"colecao": ["a b'"]}, {"colecao": "x"}, {"colecao": []}, [1]]:
        assert admin("codigos_admin_gerar", p_nome="ruim", p_recompensa=ruim, p_quantidade=1, p_expira_em=None)[0] == 400, ruim
    for qtd in [0, -1, 1001]:
        assert admin("codigos_admin_gerar", p_nome="ruim", p_recompensa=PREMIO, p_quantidade=qtd, p_expira_em=None)[0] == 400
    assert admin("codigos_admin_gerar", p_nome="ruim", p_recompensa=PREMIO, p_quantidade=1, p_expira_em="2020-01-01")[0] == 400
    assert admin("codigos_admin_gerar", p_nome=r["nome"].upper(), p_recompensa=PREMIO, p_quantidade=1, p_expira_em=None)[0] == 400, "nome repetido"


def t_migracao_pode_rodar_de_novo():
    _, cods = gerar()
    b.arquivo("codigos_promocionais.sql")
    assert Conta().resgatar(cods[0])["ok"], "rodar a migração de novo invalidou códigos já entregues"


def t_nenhum_segredo_no_repositorio():
    import subprocess
    achados = subprocess.run(["git", "-C", str(RAIZ), "grep", "-nIE", r"sb_secret_[A-Za-z0-9_-]{8,}|eyJ[A-Za-z0-9_-]{15,}\.eyJ[A-Za-z0-9_-]{15,}|codigo_sha256"],
                             capture_output=True, text=True).stdout.splitlines()
    achados = [a[:120] for a in achados if "supabase/testes/testar_codigos.py" not in a]
    assert not achados, achados


if __name__ == "__main__":
    falhas = 0
    try:
        b.arquivo("schema.sql")
        b.arquivo("codigos_promocionais.sql")
        b.ligar_api()
        print("Postgres e PostgREST no ar. Cofre:", "supabase_vault de verdade" if b.cofre_real else "imitação")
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
