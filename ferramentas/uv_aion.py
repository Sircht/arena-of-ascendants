#!/usr/bin/env python3
# UV de verdade do Aion: unwrap por anatomia e peca, ilhas organicas com
# a forma da parte do corpo, nada de grade 4x4 de quadrados por categoria
# (reprovado por Christopher em 16/12/2026: "fez tudo quadrado").
# Este modulo e a referencia para todos os bonecos: cada heroi define as
# suas ilhas com nome, tamanho e forma, e a projecao de cada peca para
# dentro da ilha. O gerador usa uv_ilha() para gravar TEXCOORD_0 e o
# pintor usa ILHAS para pintar dentro da silhueta de cada ilha.
import math

TAM = 2048

# ilha: nome, x, y, largura, altura, forma, rotulo
# forma e o poligono da silhueta em coordenadas locais 0..1 da ilha.
def _oval(n=28):
    return [(0.5 + 0.48 * math.cos(2 * math.pi * i / n),
             0.5 + 0.49 * math.sin(2 * math.pi * i / n)) for i in range(n)]

ILHAS = [
    # nome,        x,    y,    larg, alt,  forma, rotulo
    ("rosto",      70,   60,   500,  560,  _oval(), "ROSTO"),
    ("cabelo",     620,  60,   580,  480,
     [(0.08,0.02),(0.35,0.0),(0.68,0.02),(0.92,0.10),(0.98,0.34),(0.90,0.62),
      (0.94,0.88),(0.80,0.78),(0.74,1.0),(0.60,0.82),(0.50,0.98),(0.38,0.80),
      (0.26,1.0),(0.16,0.80),(0.04,0.92),(0.08,0.60),(0.0,0.34),(0.03,0.12)],
     "CABELO EM MECHAS"),
    ("mecha",      1250, 60,   200,  580,
     [(0.30,0.0),(0.72,0.02),(0.88,0.30),(0.78,0.62),(0.58,1.0),(0.42,0.66),
      (0.20,0.34),(0.16,0.10)], "MECHA BRANCA"),
    ("relogio",    1500, 60,   470,  470, _oval(), "RELOGIO DO PEITO"),
    ("barba",      70,   660,  500,  430,
     [(0.04,0.06),(0.30,0.0),(0.70,0.0),(0.96,0.06),(0.92,0.42),(0.78,0.78),
      (0.58,1.0),(0.50,0.90),(0.40,1.0),(0.20,0.76),(0.07,0.40)],
     "BARBA E BIGODE"),
    ("casaco_frente", 620, 580, 500,  780,
     [(0.18,0.0),(0.40,0.06),(0.50,0.16),(0.60,0.06),(0.82,0.0),(0.94,0.22),
      (0.88,0.62),(0.96,1.0),(0.66,0.97),(0.52,0.90),(0.48,0.90),(0.34,0.97),
      (0.04,1.0),(0.12,0.62),(0.06,0.22)], "CASACO FRENTE"),
    ("capa_costas", 1170, 580, 620,  820,
     [(0.22,0.0),(0.78,0.0),(0.88,0.20),(0.94,0.55),(1.0,1.0),(0.78,0.96),
      (0.58,1.0),(0.42,0.96),(0.20,1.0),(0.0,1.0),(0.06,0.55),(0.12,0.20)],
     "CAPA E COSTAS"),
    ("tunica",     1840, 580,  170,  820,
     [(0.12,0.0),(0.88,0.0),(0.96,0.40),(1.0,1.0),(0.62,0.96),(0.38,1.0),
      (0.0,1.0),(0.04,0.40)], "TUNICA"),
    ("manga_l",    70,   1130, 290,  580,
     [(0.06,0.0),(0.94,0.0),(0.86,0.45),(0.78,1.0),(0.22,1.0),(0.14,0.45)],
     "MANGA ESQUERDA"),
    ("manga_r",    390,  1130, 290,  580,
     [(0.06,0.0),(0.94,0.0),(0.86,0.45),(0.78,1.0),(0.22,1.0),(0.14,0.45)],
     "MANGA DIREITA"),
    ("calca_l",    720,  1400, 250,  530,
     [(0.04,0.0),(0.96,0.0),(0.88,0.50),(0.80,1.0),(0.20,1.0),(0.12,0.50)],
     "CALCA ESQUERDA"),
    ("calca_r",    1000, 1400, 250,  530,
     [(0.04,0.0),(0.96,0.0),(0.88,0.50),(0.80,1.0),(0.20,1.0),(0.12,0.50)],
     "CALCA DIREITA"),
    ("bota_l",     1290, 1440, 240,  430,
     [(0.18,0.0),(0.82,0.0),(0.86,0.55),(1.0,0.78),(0.98,1.0),(0.02,1.0),
      (0.06,0.78),(0.14,0.55)], "BOTA ESQUERDA"),
    ("bota_r",     1560, 1440, 240,  430,
     [(0.18,0.0),(0.82,0.0),(0.86,0.55),(1.0,0.78),(0.98,1.0),(0.02,1.0),
      (0.06,0.78),(0.14,0.55)], "BOTA DIREITA"),
    ("luva",       1840, 1440, 170,  430,
     [(0.20,0.0),(0.80,0.0),(0.94,0.30),(0.90,0.72),(0.72,1.0),(0.50,0.90),
      (0.28,1.0),(0.10,0.70),(0.06,0.30)], "LUVAS"),
    ("gola",       70,   1750, 610,  260,
     [(0.02,0.30),(0.20,0.04),(0.50,0.22),(0.80,0.04),(0.98,0.30),
      (0.90,0.86),(0.62,1.0),(0.38,1.0),(0.10,0.86)], "GOLA E OMBREIRAS"),
    ("espada",     720,  1990, 0,    0,    [], "ESPADA"),  # faixa longa abaixo
]
# espada: ilha longa horizontal na faixa de baixo, lamina inteira
ILHAS[-1] = ("espada", 720, 1950, 1290, 90,
             [(0.0,0.18),(0.10,0.05),(0.30,0.30),(0.97,0.42),(1.0,0.50),
              (0.97,0.58),(0.30,0.70),(0.10,0.95),(0.0,0.82)], "ESPADA PONTEIRO")
ILHA = {i[0]: i for i in ILHAS}

def _clamp(v, a=0.03, b=0.97):
    return max(a, min(b, v))

def _uv(nome, u, v):
    _, x, y, larg, alt, _, _ = ILHA[nome]
    return ((x + _clamp(u) * larg) / TAM, (y + _clamp(v) * alt) / TAM)

def _perto(cor, alvo):
    return sum((cor[i] - alvo[i]) ** 2 for i in range(3)) < 0.004

def uv_ilha(parte, cor, p, paleta):
    """Projecao anatomica da peca para dentro da sua ilha organica."""
    x, y, z = p
    lado = "l" if x < 0 else "r"
    if parte == "Aion_espada_ponteiro":
        return _uv("espada", (y - 1.02) / 1.46, 0.5 + z * 3.2)
    if parte == "Aion_relogio_peito" or parte == "Aion_olho_relogio":
        return _uv("relogio", 0.5 + x / 0.15, 0.5 - (y - 1.205) / 0.15)
    if parte == "Aion_mecha_branca":
        return _uv("mecha", 0.5 + (x - 0.07) * 3.4, (1.88 - y) / 0.85)
    if parte == "Aion_cabelo_longo":
        return _uv("cabelo", 0.5 + x * 2.3, (1.88 - y) / 0.88)
    if parte == "Aion_barba":
        return _uv("barba", 0.5 + x * 3.4, (1.50 - y) / 0.48)
    if parte == "Aion_head":
        if _perto(cor, paleta["HAIR"]) or _perto(cor, paleta["HAIR_L"]) or _perto(cor, paleta["HAIR_D"]):
            return _uv("cabelo", 0.5 + x * 2.3, (1.88 - y) / 0.88)
        if _perto(cor, paleta["BEARD"]) or _perto(cor, paleta["GREY"]):
            return _uv("barba", 0.5 + x * 3.4, (1.50 - y) / 0.48)
        return _uv("rosto", (x + 0.14) / 0.28, (1.68 - y) / 0.36)
    if parte == "Aion_paineis_marfim":
        return _uv("tunica", abs(x) / 0.24, (0.95 - y) / 0.72)
    if parte == "Aion_coat":
        if y > 0.86 and z > 0:
            return _uv("casaco_frente", 0.5 + x * 2.4, (1.02 - y) / 0.30)
        return _uv("capa_costas", 0.5 + x * 1.65, (0.98 - y) / 0.76)
    if parte in ("Aion_chest", "Aion_spine", "Aion_hips"):
        if z >= -0.02:
            return _uv("casaco_frente", 0.5 + x * 2.6, (1.44 - y) / 0.68)
        return _uv("capa_costas", 0.5 + x * 1.9, (1.42 - y) / 0.72)
    if parte == "Aion_ombreiras_gola" or parte == "Aion_anel_costas":
        return _uv("gola", 0.5 + x * 2.3, (1.52 - y) / 0.34)
    if parte == "Aion_pendulo" or parte == "Aion_areia_barra":
        return _uv("relogio", 0.5 + x * 2.0, 0.88 - y * 0.25)
    if parte.startswith("Aion_upper_arm") or parte.startswith("Aion_forearm"):
        ang = math.atan2(z, y - 1.27) / (2 * math.pi) + 0.5
        return _uv("manga_" + lado, ang, (abs(x) - 0.14) / 0.52)
    if parte.startswith("Aion_hand"):
        return _uv("luva", (abs(x) - 0.56) / 0.30, 0.5 + (y - 1.27) * 3.4)
    if parte.startswith("Aion_thigh"):
        ang = math.atan2(z, x - (0.09 if x >= 0 else -0.09)) / (2 * math.pi) + 0.5
        return _uv("calca_" + lado, ang, (0.90 - y) / 0.52)
    if parte.startswith("Aion_shin") or parte.startswith("Aion_foot"):
        return _uv("bota_" + lado, 0.5 + (x - (0.09 if x >= 0 else -0.09)) * 4.6
                   + z * 0.7, (0.50 - y) / 0.52)
    # reserva por cor, sempre numa ilha de peca, nunca celula generica
    if _perto(cor, paleta["IVORY"]):
        return _uv("tunica", abs(x) / 0.24, (0.95 - y) / 0.72)
    if _perto(cor, paleta["SKIN"]):
        return _uv("rosto", (x + 0.14) / 0.28, (1.68 - y) / 0.36)
    return _uv("casaco_frente", 0.5 + x * 2.4, (1.44 - y) / 0.80)
