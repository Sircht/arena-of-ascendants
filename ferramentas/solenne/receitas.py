"""Escreve data/efeitos_skill/solenne.json (guia: docs/EFEITOS_SKILL.md). Uso: python ferramentas/solenne/receitas.py
Regra de cor: dourado = dano, verde-menta = cura, branco = impacto. Tudo sai da espingarda ou dos frascos."""
import json
import os

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../..")


def som(nome, db, **k):
    return {"tipo": "som", "som": "solenne_" + nome, "vol_db": db, **k}


def usa(nome, **k):
    return {"usa": nome, **k}


def penas(n):
    """penas em chamas que saltam do alvo e caem planando; quem desenha é arena3d/solenne_fenix_3d.gd"""
    return {"tipo": "penas", "quantidade": n}


def tremor(f, p=0.0):
    return {"tipo": "tremor", "forca": f, **({"pausa_s": p} if p else {})}


BOCA = dict(ancora="osso", osso="boca")
MENTA = dict(cor="@cura", nucleo="@nucleo")
BRANCO = dict(cor="@nucleo", nucleo="@nucleo")


def boca(tam, faiscas):
    """fogo do cano: estouro seco, clarão curto e fagulhas para a frente"""
    return [usa("estouro_2d", **BOCA, tamanho_m=tam, vida=.16, altura_m=0), usa("clarao", **BOCA, tamanho_m=tam * .8, vida=.09, altura_m=0, **BRANCO),
            usa("faiscas", **BOCA, quantidade=faiscas, vida=.22, altura_m=0, velocidade=[5, 11], abertura_graus=24), usa("luz_golpe", vida=.10, energia=1.6)]


def acerto(tam, faiscas, *resto):
    return [usa("estouro_2d", tamanho_m=tam), usa("clarao", tamanho_m=tam * .6, vida=.09, **BRANCO), usa("faiscas", quantidade=faiscas), *resto]


def cura(quantas, tam, *resto):
    """brilho verde-menta que sobe do corpo: nunca um círculo em volta"""
    return [{"tipo": "particulas", "forma": "faisca", "segue": True, "quantidade": quantas, "vida": .75, "velocidade": [.9, 2.2], "direcao": [0, 1, 0], "abertura_graus": 16, "gravidade": -.8,
             "tamanhos_m": [.12, .30], "espalha_m": .42, "altura_m": .4, **MENTA},
            usa("clarao", segue=True, tamanho_m=tam, vida=.22, altura_m=1.0, cor="@cura:0.45", nucleo="@cura"), *resto]


R = {
    "_leia": "SOLENNE: dourado = dano, verde-menta = cura, branco = impacto. Guia: docs/EFEITOS_SKILL.md. Escrito por ferramentas/solenne/receitas.py. Fragmentos, raio, frasco no ar, luz no chão e cone da ult: arena3d/solenne_3d.gd. Sons próprios solenne_* (ferramentas/solenne/sons.py).",
    "paleta": {"principal": "ffb930", "nucleo": "fffbe6", "cura": "66f7b4", "foco": "66f7b4", "vidro": "d8fff0", "poeira": "d8c49a"},
    "variantes": {"fenix": {"paleta": {"principal": "ff6a1c", "nucleo": "fff0c0", "foco": "ff8a2c", "vidro": "ffd9a0", "poeira": "c98a5a"}, "a_mais": {
        "tiro": {"acerto": [penas(1)]}, "q": {"preparo": [{"tipo": "particulas", "forma": "faisca", "ancora": "osso", "osso": "boca",
            "quantidade": 10, "vida": .45, "velocidade": [.8, 2.0], "direcao": [0, 1, 0], "abertura_graus": 26, "gravidade": -1.6,
            "tamanhos_m": [.07, .15], "cor": "@principal", "nucleo": "@nucleo", "importancia": "enfeite"}], "acerto": [penas(8)]}, "s": {"acerto": [penas(7)]}, "r": {"acerto": [penas(10)]}}}},    # skin Arauto da Fênix
    "skills": {
        "tiro": {"nome": "Fragmentos Solares: um cano", "preparo": boca(1.35, 7) + [som("tiro", -4, tom_varia=.05), tremor(1.0)],
                 "acerto": acerto(1.05, 4, som("acerto", -9, tom_varia=.08))},
        "recarrega": {"nome": "Fragmentos Solares: recarga", "preparo": [som("recarga", -10, atraso=.30, so_dono=True),
                      {"tipo": "particulas", "forma": "faisca", "atraso": .34, "ancora": "osso", "osso": "arma", "quantidade": 5, "vida": .35, "velocidade": [1.0, 2.2], "direcao": [-.4, 1, 0],
                       "abertura_graus": 30, "gravidade": 7, "tamanhos_m": [.08, .16], "cor": "@principal", "nucleo": "@nucleo", "importancia": "enfeite"}]},
        "cura": {"nome": "Cura do tiro", "preparo": cura(7, 1.5, som("cura", -10, tom_varia=.06))},
        "cura_forte": {"nome": "Cura da ult", "preparo": cura(16, 2.6, som("cura", -5, tom=.85))},
        "q": {"nome": "Luz Concentrada", "preparo": [usa("carga_no_osso", osso="boca", tamanho_m=.9, cor="@foco"), som("foca", -7)],
              "impacto": boca(2.0, 12) + [som("raio", -2), tremor(2.2)],
              "acerto": acerto(1.9, 9, som("acerto", -4, tom=.8), tremor(1.6, .02))},
        "e": {"nome": "Essência do Alvorecer: arremesso", "preparo": [som("joga", -7)]},
        "quebra": {"nome": "Essência do Alvorecer: o frasco quebra", "preparo": [
            usa("estouro_2d", ancora="ponto", tamanho_m=2.6, altura_m=.35, **MENTA),
            {"tipo": "particulas", "forma": "cristal", "ancora": "ponto", "quantidade": 14, "vida": .55, "velocidade": [2.5, 5.5], "direcao": [0, 1, 0], "abertura_graus": 62, "gravidade": 15,
             "tamanhos_m": [.10, .24], "altura_m": .15, "cor": "@vidro", "nucleo": "@nucleo"},
            usa("faiscas", ancora="ponto", quantidade=10, direcao=[0, 1, 0], abertura_graus=70, altura_m=.2),
            som("quebra", -3, ancora="ponto")]},
        "s": {"nome": "Propulsão Solar", "impacto": boca(2.3, 14) + [
            usa("riscos_2d", frente_m=1.3, tamanho_m=2.4, plano="chao", pela_mira=True, giro_sorteado=False, vida=.2), usa("poeira_2d", tamanho_raios=.45, importancia="enfeite"),
            som("propulsao", -2), tremor(2.6)],
              "acerto": acerto(1.9, 9, som("acerto", -4, tom=.75), tremor(1.8, .02))},
        "r_carga": {"nome": "Nascer do Sol: carga", "preparo": [
            usa("carga_no_osso", osso="boca", tamanho_m=2.0, vida=.9, ate_impacto=False), som("carga", -2)]},
        "r": {"nome": "Nascer do Sol", "impacto": boca(3.4, 24) + [usa("luz_golpe", energia=3.2, vida=.3), usa("poeira_2d", tamanho_raios=.24, importancia="enfeite"), som("nascer", 0), tremor(5.0, .05)],
              "acerto": acerto(2.8, 14, som("acerto", -2, tom=.65), tremor(2.5, .03))},
    },
}

if __name__ == "__main__":
    with open(os.path.join(RAIZ, "data/efeitos_skill/solenne.json"), "w", encoding="utf8") as f:
        json.dump(R, f, ensure_ascii=False, indent=1)
        f.write("\n")
