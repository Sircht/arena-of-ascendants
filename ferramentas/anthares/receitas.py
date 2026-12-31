"""Escreve data/efeitos_skill/anthares.json (guia: docs/EFEITOS_SKILL.md). Uso: python ferramentas/anthares/receitas.py"""
import json
import os

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../..")


def som(nome, db, **k):
    return {"tipo": "som", "som": "anthares_" + nome, "vol_db": db, **k}


def usa(nome, **k):
    return {"usa": nome, **k}


def tremor(f, p=0.0):
    return {"tipo": "tremor", "forca": f, **({"pausa_s": p} if p else {})}


def estrela(nome, vida, **campos):
    return {"tipo": "cena", "cena": f"res://assets/anthares/efeitos/{nome}.tscn",
            "vida": vida, "cor": "@principal", "nucleo": "@nucleo", **campos}


def corte(n, forte):
    return {"nome": "Corte Real: golpe %d" % n,
            "preparo": [usa("fio_da_lanca", vida=.5 if forte else .36), som("corte_forte" if forte else "corte", -3, tom_varia=.05)],
            "impacto": ([estrela("direita" if n == 1 else "esquerda", .29, tamanho_raios=.99, atraso=-.045)] if not forte else
                        [estrela("queda", .39, tamanho_raios=1., atraso=-.035), usa("chama_2d", frente_raios=.7, tamanho_m=1.65),
                         usa("lascas_pedra", frente_raios=.7, quantidade=8), usa("poeira_2d", frente_raios=.7, tamanho_m=2.6, importancia="enfeite"), tremor(2.5)]),
            "acerto": [usa("estouro_2d", tamanho_m=2.6 if forte else 1.9), usa("faiscas", quantidade=14 if forte else 8),
                       som("acerto_forte" if forte else "acerto", -3, tom_varia=.05), tremor(3.0 if forte else 1.2, .04 if forte else .015)]}


R = {
    "_leia": "ANTHARES: carmim, brasa e ouro, a cor da estrela vermelha. Guia: docs/EFEITOS_SKILL.md. Escrito por ferramentas/anthares/receitas.py. Onda do Q, rastro da Marcha, anel e arena do duelo: arena3d/anthares_3d.gd. Sons próprios anthares_* (ferramentas/anthares/sons.py).",
    "terra": 1,
    "paleta": {"principal": "ff4a22", "nucleo": "ffe6b0", "ouro": "ffb64a", "vermelho": "c81c14", "poeira": "b09a8c"},
    "modelos": {
        "fio_da_lanca": {"tipo": "rastro", "ancora": "osso", "osso": "fogo", "base": [0, .25, 0], "ponta": [0, 1.2, 0], "cauda_s": .13, "vida": .36, "cor": "@principal:0.85", "nucleo": "@nucleo"},
    },
    "skills": {
        "corte_1": corte(1, False), "corte_2": corte(2, False), "corte_3": corte(3, True),
        "passiva": {"nome": "Lâmina Acesa: subiu um nível", "preparo": [
            estrela("acender", .32, ancora="osso", osso="fogo", tamanho_m=1.8), usa("brasas", quantidade=6, altura_m=1.4),
            som("acende", -7, tom_varia=.05)]},
        "q": {"nome": "Maré de Fogo", "preparo": [usa("fio_da_lanca", vida=.55), usa("carga_no_osso", osso="fogo", tamanho_m=1.1), som("carga", -6)],
              "impacto": [usa("clarao", frente_m=1.3, tamanho_m=2.6), usa("faiscas", quantidade=14, frente_m=1.2), usa("luz_golpe"), som("onda", -1), tremor(2.5)],
              "acerto": [usa("estouro_2d", tamanho_m=2.4), usa("chama_2d", tamanho_m=1.8), usa("faiscas", quantidade=10), som("acerto", -2, tom=.9), tremor(2.0, .02)]},
        "e": {"nome": "Exílio: a estocada", "preparo": [usa("fio_da_lanca", vida=.4), som("estoca", -3)],
              "impacto": [estrela("estocada", .26, tamanho_raios=1., atraso=-.025)],
              "acerto": [usa("estouro_2d", tamanho_m=2.3), usa("riscos_2d", tamanho_m=2.2), usa("faiscas", quantidade=12), som("espeta", -2), tremor(2.5, .05)]},
        "e_joga": {"nome": "Exílio: o arremesso", "preparo": [usa("fio_da_lanca", vida=.4), usa("poeira_2d", tamanho_m=2.4, importancia="enfeite"), som("joga", -3), tremor(2.0)]},
        "shift": {"nome": "Marcha do Rei", "preparo": [estrela("marcha", .38, tamanho_m=3.6), usa("chama_2d", tamanho_m=2.4, altura_m=.7), usa("brasas", segue=True, quantidade=12), som("marcha", -3), tremor(2.0)]},
        "r": {"nome": "Duelo Real: o desafio", "preparo": [usa("carga_no_osso", osso="fogo", tamanho_m=1.5), usa("aviso_chao", importancia="enfeite"), som("desafio", -1)],
              "impacto": [usa("onda_chao", vida=.4), usa("luz_golpe", energia=2.6), tremor(3.0)]},
        "r_alvo": {"nome": "Duelo Real: o aviso no pé de quem foi escolhido", "acerto": [
            usa("onda_chao", segue=True, tamanho_m=3.6, vida=.8, escala=[1.0, .5], espessura=.09, erosao=0.0, entra=.06, sai=.92, importancia="essencial"),
            usa("onda_chao", segue=True, tamanho_m=1.85, vida=.8, escala=[1.0, 1.0], espessura=.12, erosao=0.0, entra=.06, sai=.92, cor="@vermelho:0.95", importancia="essencial"),
            usa("brasas", segue=True, quantidade=8), som("desafio", -4, tom=1.15)]},
        "duelo": {"nome": "Duelo Real: os dois mudam de plano", "preparo": [
            usa("onda_chao", ancora="ponto", tamanho_m=15.8, vida=.45), usa("estouro_2d", ancora="ponto", tamanho_m=4.6),
            usa("faiscas", ancora="ponto", quantidade=20), som("duelo", 0, ancora="ponto"), tremor(4.0, .05)]},
        "sentenca": {"nome": "Duelo Real: o último golpe", "preparo": [usa("fio_da_lanca", vida=.6, importancia="essencial"), usa("carga_no_osso", osso="fogo", tamanho_m=1.6), som("sentenca", -1)],
                     "acerto": [estrela("sentenca", .59, tamanho_m=6.2, importancia="essencial"), usa("chama_2d", tamanho_m=2.3), usa("lascas_pedra", quantidade=14),
                                usa("faiscas", quantidade=20), usa("luz_golpe", energia=3.0), som("golpe_final", 0), tremor(6.0, .09)]},
        "duelo_fim": {"nome": "Duelo Real: a arena se desfaz", "preparo": [usa("onda_chao", ancora="ponto", tamanho_m=7.0, vida=.5), usa("brasas", ancora="ponto", quantidade=14, espalha_m=2.2), som("volta", -4, ancora="ponto")]},
    },
}

if __name__ == "__main__":
    with open(os.path.join(RAIZ, "data/efeitos_skill/anthares.json"), "w", encoding="utf8") as f:
        json.dump(R, f, ensure_ascii=False, indent=1)
        f.write("\n")
