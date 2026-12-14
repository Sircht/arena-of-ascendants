"""Lyra, Arqueira (classe arc): modelo, rig e clipes por script, no padrão dos heróis GLB atuais.

Fonte do visual (sem inventar): prompts_spritesheets.md e a folha atual dos sprites da Lyra:
elfa esguia, cabelo castanho-claro em trança lateral, orelhas pontudas, olhos verdes, capuz e
capa longa verdes com bordado dourado, armadura de couro marrom justa e braçadeiras, calça
oliva, botas altas marrons, aljava nas costas e arco recurvo dourado ornamentado.
Kit (herois/skills_arc.gd): tiro rápido ou carregado, Flecha Perfurante, Armadilha de espinhos,
Chuva de Flechas e rolamento com tiro.

Uso: python3 heroi_lyra.py [saida.glb]   (padrão: assets/arc/3d/lyra.glb)
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import heroi_base as hb  # noqa: E402
from mathutils import Quaternion, Vector  # noqa: E402

RAIZ = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
SAIDA = sys.argv[1] if len(sys.argv) > 1 and sys.argv[1].endswith(".glb") else os.path.join(RAIZ, "assets/arc/3d/lyra.glb")

hb.limpar()
hb.DETALHE = 1.3
M = {
    "pele": hb.mat("Lyra pele", (0.93, 0.74, 0.6), 0.7),
    "pele_sombra": hb.mat("Lyra pele sombra", (0.78, 0.55, 0.45), 0.7),
    "cabelo": hb.mat("Lyra cabelo", (0.6, 0.42, 0.24), 0.65),
    "cabelo_luz": hb.mat("Lyra cabelo luz", (0.78, 0.6, 0.36), 0.6),
    "olho": hb.mat("Lyra olho verde", (0.25, 0.85, 0.4), 0.3, 0.0, 0.6),
    "escuro": hb.mat("Lyra quase preto", (0.12, 0.08, 0.06), 0.6),
    "capuz": hb.mat("Lyra capuz verde", (0.2, 0.46, 0.17), 0.85),
    "capa": hb.mat("Lyra capa verde", (0.15, 0.36, 0.13), 0.85),
    "capa_dentro": hb.mat("Lyra capa forro", (0.1, 0.22, 0.09), 0.9),
    "verde_vivo": hb.mat("Lyra verde vivo", (0.42, 0.72, 0.24), 0.6),
    "ouro": hb.mat("Lyra ouro", (0.95, 0.72, 0.28), 0.35, 0.7),
    "ouro_escuro": hb.mat("Lyra ouro velho", (0.7, 0.5, 0.2), 0.45, 0.6),
    "couro": hb.mat("Lyra couro", (0.46, 0.28, 0.14), 0.75),
    "couro_escuro": hb.mat("Lyra couro escuro", (0.27, 0.16, 0.09), 0.8),
    "calca": hb.mat("Lyra calca oliva", (0.4, 0.42, 0.18), 0.85),
    "bota": hb.mat("Lyra bota", (0.36, 0.21, 0.11), 0.75),
    "sola": hb.mat("Lyra sola", (0.17, 0.11, 0.07), 0.9),
    "corda": hb.mat("Lyra corda", (0.92, 0.9, 0.8), 0.5),
    "pena": hb.mat("Lyra pena verde", (0.5, 0.82, 0.3), 0.6),
    "ponta": hb.mat("Lyra ponta da flecha", (0.75, 0.78, 0.8), 0.3, 0.8),
}

# ------------------------------------------------------------------ rig (metros, olhando -Y)
OMBRO_X, OMBRO_Z = 0.155, 1.29
PUNHO_X = 0.725                              # centro do punho no repouso (arco na mão +X)
OSSOS = [
    ("hips", (0, 0, 0.86), (0, 0, 0.98), None),
    ("spine", (0, 0, 0.98), (0, 0, 1.12), "hips"),
    ("chest", (0, 0, 1.12), (0, 0, 1.34), "spine"),
    ("head", (0, 0, 1.34), (0, 0, 1.58), "chest"),
]
for s, sx in (("R", 1), ("L", -1)):
    OSSOS += [
        (f"upper_arm.{s}", (sx * OMBRO_X, 0, OMBRO_Z), (sx * 0.42, 0, OMBRO_Z), "chest"),
        (f"forearm.{s}", (sx * 0.42, 0, OMBRO_Z), (sx * 0.655, 0, OMBRO_Z), f"upper_arm.{s}"),
        (f"hand.{s}", (sx * 0.655, 0, OMBRO_Z), (sx * 0.8, 0, OMBRO_Z), f"forearm.{s}"),
        (f"thigh.{s}", (sx * 0.085, 0, 0.86), (sx * 0.085, 0, 0.49), "hips"),
        (f"shin.{s}", (sx * 0.085, 0, 0.49), (sx * 0.085, 0, 0.1), f"thigh.{s}"),
        (f"foot.{s}", (sx * 0.085, 0, 0.1), (sx * 0.085, -0.17, 0.03), f"shin.{s}"),
    ]
for lado, sx in (("L", -1), ("C", 0), ("R", 1)):
    OSSOS += [
        (f"cape{lado}_1", (sx * 0.15, 0.12 + 0.03 * (sx == 0), 1.3), (sx * 0.21, 0.16 + 0.04 * (sx == 0), 0.86), "chest"),
        (f"cape{lado}_2", (sx * 0.21, 0.16 + 0.04 * (sx == 0), 0.86), (sx * 0.26, 0.2 + 0.04 * (sx == 0), 0.4), f"cape{lado}_1"),
    ]


def arco_x(t):
    """Perfil do arco recurvo (no repouso, ventre para +X): empunhadura na frente,
    braços voltam para o corpo e as pontas recurvam de novo para fora."""
    a = abs(t)
    x = PUNHO_X + 0.02 - 0.15 * a * a
    if a > 0.78:
        x += 0.09 * ((a - 0.78) / 0.22) ** 2
    return x


ARCO_MEIO = 0.52   # meia altura do arco
X_CORDA = arco_x(1.0) - 0.004
OSSOS += [
    ("corda", (X_CORDA, 0, OMBRO_Z), (X_CORDA - 0.08, 0, OMBRO_Z), "hand.R"),
    ("flecha", (X_CORDA, 0, OMBRO_Z), (X_CORDA + 0.08, 0, OMBRO_Z), "hand.R"),
]


def parte(nome, osso=None):
    return hb.Parte(nome, osso or nome)


partes = []

# ------------------------------------------------------------------ cabeça
P = parte("head")
P.elipsoide((0, -0.004, 1.455), (0.1, 0.104, 0.118), M["pele"], 16, 12)
P.elipsoide((0, -0.04, 1.385), (0.068, 0.066, 0.055), M["pele"], 12, 8)               # queixo fino
P.caixa((0, -0.106, 1.44), (0.018, 0.02, 0.034), M["pele_sombra"], 0.006)              # nariz
for sx in (-1, 1):
    P.caixa((sx * 0.04, -0.098, 1.462), (0.034, 0.012, 0.026), M["olho"], 0.004)       # olhos verdes
    P.caixa((sx * 0.04, -0.101, 1.462), (0.012, 0.012, 0.018), M["escuro"], 0.003)      # pupila
    P.caixa((sx * 0.042, -0.099, 1.493), (0.042, 0.01, 0.008), M["cabelo"], 0.002)      # sobrancelha
    # orelha élfica atravessando o capuz, para cima e para trás
    P.cilindro((sx * 0.092, 0.0, 1.455), (sx * 0.215, 0.045, 1.53), 0.03, 0.003, M["pele"], 6)
P.caixa((0, -0.094, 1.4), (0.026, 0.008, 0.006), M["pele_sombra"], 0.002)              # boca
# cabelo: calota atrás e franja repartida
P.elipsoide((0, 0.012, 1.468), (0.11, 0.108, 0.128), M["cabelo"], 14, 10,
            corte=lambda c: c.y < -0.035 and c.z < 0.06)
for sx, inc in ((-1, 0.5), (1, -0.4), (-0.4, 0.2)):
    P.caixa((sx * 0.045, -0.09, 1.535), (0.07, 0.03, 0.05), M["cabelo_luz"], 0.01,
            rot=Quaternion((0, 1, 0), inc).to_matrix())
# trança lateral (cai pela frente do ombro -X), gomos alternados e laço dourado
tr = [(-0.075, -0.05, 1.42), (-0.1, -0.07, 1.36), (-0.12, -0.085, 1.29), (-0.128, -0.095, 1.22),
      (-0.13, -0.1, 1.15), (-0.128, -0.1, 1.09)]
for i, c in enumerate(tr):
    P.elipsoide(c, (0.028 - i * 0.002, 0.026 - i * 0.002, 0.036), M["cabelo_luz" if i % 2 else "cabelo"], 8, 6)
P.cilindro((-0.128, -0.1, 1.07), (-0.128, -0.1, 1.05), 0.016, 0.016, M["ouro"], 8)
P.cilindro((-0.128, -0.1, 1.05), (-0.126, -0.098, 1.0), 0.016, 0.004, M["cabelo"], 8)
# capuz verde aberto na frente, com bico atrás e debrum dourado
P.elipsoide((0, 0.012, 1.48), (0.135, 0.14, 0.15), M["capuz"], 16, 12,
            corte=lambda c: c.y < -0.06 and c.z < 0.11 and abs(c.x) < 0.125)
P.cilindro((0, 0.09, 1.56), (0, 0.205, 1.43), 0.06, 0.008, M["capuz"], 8)
P.tubo([(-0.105, -0.11, 1.35), (-0.115, -0.125, 1.46), (-0.07, -0.13, 1.56), (0, -0.128, 1.59),
        (0.07, -0.13, 1.56), (0.115, -0.125, 1.46), (0.105, -0.11, 1.35)],
       [0.009] * 7, M["ouro"], 6)
partes.append(P)

# ------------------------------------------------------------------ tronco
P = parte("chest")
P.elipsoide((0, 0.005, 1.2), (0.13, 0.092, 0.13), M["couro"], 14, 10)                  # couraça de couro
P.elipsoide((0, -0.012, 1.215), (0.118, 0.088, 0.105), M["couro_escuro"], 12, 8,
            corte=lambda c: c.y > -0.03)                                                 # placa do peito
for sx in (-1, 1):                                                                       # bordado da couraça
    P.tubo([(sx * 0.06, -0.09, 1.3), (sx * 0.075, -0.1, 1.2), (sx * 0.06, -0.09, 1.11)], [0.006] * 3, M["ouro"], 5)
# gola-capa (mantelete) verde sobre os ombros, debrum dourado
P.cilindro((0, 0.005, 1.25), (0, 0.005, 1.355), 0.19, 0.085, M["capuz"], 16)
P.cilindro((0, 0.005, 1.245), (0, 0.005, 1.26), 0.193, 0.19, M["ouro"], 16)
P.cilindro((0, 0.0, 1.33), (0, 0.0, 1.39), 0.05, 0.045, M["pele"], 8)                    # pescoço
# alça da aljava em diagonal (ombro +X à cintura -X) com fivela
P.tubo([(0.13, -0.075, 1.3), (0.02, -0.1, 1.2), (-0.1, -0.08, 1.1)], [0.012] * 3, M["couro_escuro"], 5)
P.caixa((0.03, -0.108, 1.19), (0.03, 0.012, 0.03), M["ouro"], 0.004)
# aljava nas costas, inclinada, com aros dourados e flechas de pena verde
a, b = Vector((-0.07, 0.13, 1.0)), Vector((0.1, 0.15, 1.36))
P.cilindro(a, b, 0.048, 0.056, M["couro"], 10)
for t in (0.08, 0.92):
    c = a.lerp(b, t)
    P.cilindro(c - (b - a) * 0.02, c + (b - a) * 0.02, 0.059, 0.059, M["ouro"], 10)
eixo = (b - a).normalized()
for k, off in enumerate([(-0.02, -0.012), (0.018, -0.01), (0.0, 0.018), (-0.025, 0.015), (0.025, 0.012)]):
    base = b + Vector((off[0], off[1], 0))
    topo = base + eixo * (0.1 + 0.02 * (k % 2))
    P.cilindro(base, topo, 0.005, 0.005, M["couro_escuro"], 4)
    P.caixa(topo - eixo * 0.03, (0.006, 0.03, 0.055), M["pena" if k % 2 == 0 else "verde_vivo"], 0.002,
            rot=Vector((0, 0, 1)).rotation_difference(eixo).to_matrix())
partes.append(P)

P = parte("spine")
P.elipsoide((0, 0.0, 1.04), (0.108, 0.078, 0.095), M["couro"], 12, 8)
P.cilindro((0, 0, 0.945), (0, 0, 0.99), 0.118, 0.115, M["couro_escuro"], 14)            # cinto
P.caixa((0, -0.118, 0.967), (0.045, 0.014, 0.04), M["ouro"], 0.006)                    # fivela
P.caixa((0.105, -0.04, 0.94), (0.05, 0.06, 0.07), M["couro"], 0.01)                     # bolsa
P.caixa((0.105, -0.072, 0.955), (0.04, 0.008, 0.02), M["ouro_escuro"], 0.003)
partes.append(P)

P = parte("hips")
P.elipsoide((0, 0.0, 0.885), (0.122, 0.088, 0.08), M["calca"], 12, 8)
# abas da túnica (frente e trás), verdes com barra dourada
for sy in (-1, 1):
    g = [[(x, sy * (0.098 + 0.01 * (0.95 - z) / 0.25), z) for x in (-0.1, -0.05, 0.0, 0.05, 0.1)]
         for z in (0.95, 0.86, 0.78, 0.75)]
    P.lamina(g, 0.012, M["capa"])
    P.caixa((0, sy * (0.109 + 0.003), 0.748), (0.2, 0.012, 0.016), M["ouro"], 0.003)
partes.append(P)

# ------------------------------------------------------------------ braços (couro e braçadeiras)
for s, sx in (("R", 1), ("L", -1)):
    P = parte(f"upper_arm.{s}")
    P.cilindro((sx * 0.15, 0, OMBRO_Z), (sx * 0.43, 0, OMBRO_Z), 0.043, 0.036, M["couro"], 10)
    P.elipsoide((sx * 0.19, 0, OMBRO_Z + 0.018), (0.07, 0.062, 0.05), M["couro_escuro"], 10, 6)   # ombreira
    P.cilindro((sx * 0.215, 0, OMBRO_Z - 0.02), (sx * 0.23, 0, OMBRO_Z - 0.02), 0.058, 0.058, M["ouro"], 10)
    partes.append(P)
    P = parte(f"forearm.{s}")
    P.cilindro((sx * 0.415, 0, OMBRO_Z), (sx * 0.665, 0, OMBRO_Z), 0.04, 0.034, M["couro_escuro"], 10)   # braçadeira
    for x in (0.47, 0.6):
        P.cilindro((sx * x, 0, OMBRO_Z), (sx * (x + 0.014), 0, OMBRO_Z), 0.044, 0.042, M["ouro"], 10)
    P.caixa((sx * 0.535, -0.035, OMBRO_Z), (0.05, 0.012, 0.03), M["verde_vivo"], 0.004)     # gema
    partes.append(P)
    P = parte(f"hand.{s}")
    P.elipsoide((sx * 0.705, 0, OMBRO_Z), (0.048, 0.034, 0.042), M["pele"], 10, 6)
    P.caixa((sx * 0.735, -0.01, OMBRO_Z - 0.005), (0.04, 0.05, 0.06), M["pele"], 0.012)        # dedos
    P.cilindro((sx * 0.67, 0, OMBRO_Z), (sx * 0.69, 0, OMBRO_Z), 0.04, 0.04, M["couro_escuro"], 8)  # luva
    partes.append(P)

# ------------------------------------------------------------------ pernas (calça oliva, botas altas)
for s, sx in (("R", 1), ("L", -1)):
    x = sx * 0.085
    P = parte(f"thigh.{s}")
    P.cilindro((x, 0, 0.87), (x, 0, 0.47), 0.068, 0.05, M["calca"], 10)
    partes.append(P)
    P = parte(f"shin.{s}")
    P.cilindro((x, 0, 0.5), (x, 0, 0.1), 0.054, 0.044, M["bota"], 10)
    P.cilindro((x, 0, 0.47), (x, 0, 0.53), 0.063, 0.066, M["couro_escuro"], 10)            # dobra da bota
    P.cilindro((x, 0, 0.3), (x, 0, 0.318), 0.054, 0.052, M["ouro_escuro"], 10)             # tira
    P.caixa((x, -0.054, 0.309), (0.02, 0.01, 0.024), M["ouro"], 0.003)
    partes.append(P)
    P = parte(f"foot.{s}")
    P.caixa((x, -0.045, 0.05), (0.082, 0.2, 0.08), M["bota"], 0.02)
    P.elipsoide((x, -0.13, 0.045), (0.042, 0.05, 0.04), M["bota"], 8, 6)
    P.caixa((x, -0.05, 0.009), (0.088, 0.23, 0.018), M["sola"], 0.004)
    partes.append(P)

# ------------------------------------------------------------------ capa longa com bordado dourado
def ponto_capa(u, v):
    """u: 0 (ombro) a 1 (barra); v: -1 a 1 (lado -X a +X)."""
    z = 1.31 - u * 0.86
    rx = 0.17 + 0.11 * u
    ry = 0.11 + 0.11 * u
    th = v * math.radians(105 - 10 * u)
    return (rx * math.sin(th), 0.02 + ry * math.cos(th) + 0.02 * u * u, z)


def pesos_capa(co):
    u = max(0.0, min(1.0, (1.31 - co.z) / 0.86))
    lado = max(-1.0, min(1.0, co.x / 0.24))
    c = max(0.0, 1.0 - u * 5.0)                       # gola presa no peito
    s2 = max(0.0, min(1.0, (u - 0.3) / 0.45))
    wl, wr = max(0.0, -lado), max(0.0, lado)
    wc = 1.0 - wl - wr
    out = {"chest": c}
    for nome, w in (("L", wl), ("C", wc), ("R", wr)):
        out[f"cape{nome}_1"] = (1 - c) * w * (1 - s2)
        out[f"cape{nome}_2"] = (1 - c) * w * s2
    return out


P = parte("cape", "chest")
P.pesos = pesos_capa
NU, NV = 9, 13
P.lamina([[ponto_capa(i / (NU - 1) * 0.93, -1 + 2 * j / (NV - 1)) for j in range(NV)] for i in range(NU)],
         0.016, M["capa"])
# barra dourada embaixo e bordado de folhas nas costas
P.lamina([[(lambda p: (p[0] * 1.03, (p[1] - 0.02) * 1.03 + 0.02, p[2]))(ponto_capa(u, -1 + 2 * j / (NV - 1)))
           for j in range(NV)] for u in (0.9, 0.96, 1.0)], 0.02, M["ouro"])
for k, (v, u) in enumerate([(0.0, 0.5), (-0.25, 0.62), (0.25, 0.62), (0.0, 0.74), (-0.45, 0.8), (0.45, 0.8)]):
    p = Vector(ponto_capa(u, v))
    n = Vector((p.x, p.y - 0.02, 0)).normalized()
    P.caixa(p + n * 0.012, (0.05, 0.008, 0.09), M["ouro" if k % 2 == 0 else "verde_vivo"], 0.003,
            rot=Quaternion((0, 0, 1), math.atan2(n.x, n.y)).to_matrix() @ Quaternion((0, 1, 0), 0.6 * (1 if v >= 0 else -1)).to_matrix())
partes.append(P)

# ------------------------------------------------------------------ arco recurvo dourado (mão +X)
P = parte("bow", "hand.R")
N = 15
ts = [-1 + 2 * i / (N - 1) for i in range(N)]
P.tubo([(arco_x(t), 0, OMBRO_Z + t * ARCO_MEIO) for t in ts],
       [0.014 + 0.012 * (1 - abs(t)) for t in ts], M["ouro"], 6)
P.cilindro((PUNHO_X + 0.01, 0, OMBRO_Z - 0.06), (PUNHO_X + 0.01, 0, OMBRO_Z + 0.06), 0.022, 0.022, M["couro_escuro"], 8)
for sz in (-1, 1):   # folhas ornamentais junto da empunhadura e pontas enroladas
    P.caixa((arco_x(0.22) + 0.012, 0, OMBRO_Z + sz * 0.13), (0.018, 0.02, 0.07), M["verde_vivo"], 0.004,
            rot=Quaternion((0, 1, 0), sz * 0.5).to_matrix())
    P.elipsoide((arco_x(1.0) + 0.006, 0, OMBRO_Z + sz * (ARCO_MEIO + 0.008)), (0.014, 0.012, 0.014), M["ouro_escuro"], 8, 6)
partes.append(P)


def pesos_corda(co):
    w = max(0.0, 1.0 - abs(co.z - OMBRO_Z) / ARCO_MEIO)
    return {"corda": w, "hand.R": 1.0 - w + 1e-4}


P = parte("string", "corda")
P.pesos = pesos_corda
P.tubo([(X_CORDA, 0, OMBRO_Z + t * ARCO_MEIO) for t in (-1, -0.5, 0, 0.5, 1)], [0.0035] * 5, M["corda"], 4)
partes.append(P)

P = parte("arrow", "flecha")   # flecha encaixada: só aparece (escala 1) quando ela puxa a corda
P.cilindro((X_CORDA - 0.01, 0, OMBRO_Z), (PUNHO_X + 0.12, 0, OMBRO_Z), 0.0045, 0.0045, M["couro"], 5)
P.cilindro((PUNHO_X + 0.12, 0, OMBRO_Z), (PUNHO_X + 0.17, 0, OMBRO_Z), 0.012, 0.0, M["ponta"], 5)
for sz in (-1, 1):
    P.caixa((X_CORDA + 0.04, 0, OMBRO_Z + sz * 0.01), (0.05, 0.004, 0.018), M["pena"], 0.001)
P.caixa((X_CORDA + 0.04, 0.01, OMBRO_Z), (0.05, 0.018, 0.004), M["verde_vivo"], 0.001)
partes.append(P)

# ------------------------------------------------------------------ polimento de proporções
# Mais perto dos heróis atuais (Valeron, Vesper): cabeça maior, membros e botas mais cheios,
# mais segmentos nas formas redondas. Só a malha muda; ossos, pivôs e clipes ficam iguais.
for P in partes:
    n = P.nome
    lado = 1 if n.endswith(".R") else -1
    if n == "head":
        P.escalar(1.28, (0, 0, 1.36))
    elif n.startswith(("upper_arm", "forearm")):
        P.escalar(1.3, (0, 0, OMBRO_Z), (0, 1, 1))
    elif n.startswith("hand."):
        P.escalar(1.2, (lado * 0.70, 0, OMBRO_Z))
    elif n.startswith(("thigh", "shin")):
        P.escalar(1.3, (lado * 0.085, 0, 0), (1, 1, 0))
    elif n.startswith("foot."):
        P.escalar(1.15, (lado * 0.085, -0.05, 0))
    elif n in ("chest", "spine", "hips"):
        P.escalar(1.1, (0, 0, 0), (1, 1, 0))

rig = hb.criar_rig("LyraRig", OSSOS)
obs = hb.ligar(partes, rig, "Lyra")

# ------------------------------------------------------------------ poses
CADEIA_ARCO = ["hips", "spine", "chest", "upper_arm.R", "forearm.R"]
ARCO_EM_PE = Quaternion((0, 0, 1), math.radians(-90))     # ventre do arco para a frente (-Y), corda vertical


def braços_baixos(balanço=0.0, cotovelo=18.0):
    return {
        "upper_arm.R": [("Y", 74), ("X", -balanço * 0.4)],
        "forearm.R": [("Z", -cotovelo - 6)],
        "upper_arm.L": [("Y", -74), ("X", balanço)],
        "forearm.L": [("Z", cotovelo)],
    }


def segura_arco(p, inclina=0.0, frente=0.0):
    """Mão do arco: arco em pé com o ventre para a frente, onde quer que o braço esteja."""
    alvo = Quaternion((1, 0, 0), math.radians(frente)) @ Quaternion((0, 1, 0), math.radians(inclina)) @ ARCO_EM_PE
    p["hand.R"] = [hb.segurar(p, CADEIA_ARCO, alvo)]
    return p


def pose_base(resp=0.0, balanço_capa=0.0):
    p = braços_baixos(0.0, 16 + resp * 2)
    p.update({
        "hips": [("X", 0.0)], "spine": [("X", 1.5 + resp)], "chest": [("X", 1 - resp * 0.8)],
        "head": [("X", -2 + resp * 0.6)],
        "thigh.R": [("Y", 3)], "thigh.L": [("Y", -3)],
        "capeC_1": [("X", -2 - balanço_capa)], "capeL_1": [("X", -2 - balanço_capa * 0.7)], "capeR_1": [("X", -2 - balanço_capa * 0.7)],
        "capeC_2": [("X", -1 - balanço_capa)],
        "_loc": {"hips": (0, 0, -0.004 * resp)},
    })
    return segura_arco(p, 8)


def pose_tiro(puxada, frente=0.0, mira_cima=0.0, agacha=0.0):
    """puxada 0..1: arco à frente e mão da corda indo ao queixo. mira_cima em graus (ult)."""
    p = {
        "hips": [("Z", 22)], "spine": [("Z", -8), ("X", -mira_cima * 0.25)],
        "chest": [("Z", -34), ("X", 4 - mira_cima * 0.3)], "head": [("Z", 18), ("X", -mira_cima * 0.3)],
        "upper_arm.R": [("Z", -82 - frente * 0.0), ("Y", -mira_cima * 0.75)],
        "forearm.R": [("Z", 4)],
        # cotovelo da corda vai para trás e a mão chega ao queixo na puxada cheia
        "upper_arm.L": [("Z", 80 - 70 * puxada), ("Y", 8 + 12 * puxada + mira_cima * 0.75), ("X", -4)],
        "forearm.L": [("Z", 70 + 80 * puxada)],
        "hand.L": [("Z", 20 * puxada)],
        "thigh.R": [("X", -12), ("Y", 6)], "shin.R": [("X", 6 + agacha * 30)],
        "thigh.L": [("X", 10 - agacha * 40), ("Y", -6)], "shin.L": [("X", 4 + agacha * 60)],
        "foot.L": [("X", -agacha * 20)],
        "capeC_1": [("X", -6)], "capeL_1": [("X", -4)], "capeR_1": [("X", -8)],
        "_loc": {"hips": (0, 0, -0.012 - agacha * 0.2), "corda": (0, 0, 0)},
    }
    p = segura_arco(p, 0, -mira_cima)
    # a corda segue a mão que puxa (para trás, no eixo da mão do arco) e a flecha vai junto
    p["_loc"]["corda"] = (-0.4 * puxada, 0, 0)
    p["_loc"]["flecha"] = (-0.4 * puxada, 0, 0)
    p["flecha_escala"] = 1.0 if puxada > 0.05 else 0.0
    return p


# ------------------------------------------------------------------ clipes
def idle(f):
    t = f / 48.0 * 2 * math.pi
    return pose_base(math.sin(t), 2 * math.sin(t + 0.8))


def ciclo_passos(f, n, passo, joelho, balanço, sobe, inclina, capa):
    t = f / n * 2 * math.pi
    s, c = math.sin(t), math.cos(t)
    p = braços_baixos(balanço * s, 22 + abs(s) * 10)
    p.update({
        "hips": [("Z", -6 * s)], "spine": [("X", inclina * 0.5), ("Z", 4 * s)],
        "chest": [("X", inclina * 0.5), ("Z", 5 * s)], "head": [("X", -inclina * 0.8), ("Z", -3 * s)],
        "thigh.R": [("X", passo * s)], "thigh.L": [("X", -passo * s)],
        "shin.R": [("X", joelho * max(0.0, -c) + 8)], "shin.L": [("X", joelho * max(0.0, c) + 8)],
        "foot.R": [("X", -12 * s)], "foot.L": [("X", 12 * s)],
        "capeC_1": [("X", -capa - capa * 0.3 * abs(c))], "capeL_1": [("X", -capa * 0.8), ("Y", -4 * s)],
        "capeR_1": [("X", -capa * 0.8), ("Y", -4 * s)], "capeC_2": [("X", -capa * 0.6)],
        "capeL_2": [("X", -capa * 0.5)], "capeR_2": [("X", -capa * 0.5)],
        "_loc": {"hips": (0, 0, sobe * abs(c) - sobe * 0.5)},
    })
    return segura_arco(p, 10, -10)


def walk(f):
    return ciclo_passos(f, 24, 26, 30, 18, 0.018, 4, 6)


def run(f):
    return ciclo_passos(f, 16, 44, 70, 30, 0.04, 14, 24)


def dash(f):
    """Rolamento de costas com tiro: agacha, gira uma volta e cai mirando."""
    u = f / 16.0
    volta = 360 * hb.suave((u - 0.1) / 0.65)
    enco = math.sin(math.pi * min(1.0, u / 0.85))
    p = {
        "hips": [("X", -volta)], "spine": [("X", 30 * enco)], "chest": [("X", 25 * enco)], "head": [("X", 20 * enco)],
        "upper_arm.R": [("Y", 60), ("X", -40 * enco)], "forearm.R": [("Z", -60 * enco)],
        "upper_arm.L": [("Y", -60), ("X", -40 * enco)], "forearm.L": [("Z", 60 * enco)],
        "thigh.R": [("X", -100 * enco)], "thigh.L": [("X", -95 * enco)],
        "shin.R": [("X", 120 * enco)], "shin.L": [("X", 125 * enco)],
        "capeC_1": [("X", -30 * enco)], "capeL_1": [("X", -25 * enco)], "capeR_1": [("X", -25 * enco)],
        "capeC_2": [("X", -20 * enco)],
        "_loc": {"hips": (0, 0, -0.42 * enco)},
    }
    return segura_arco(p, 0, 0)


def attack(f):
    """Tiro rápido: arma (0-4), puxa (4-8), solta no quadro 8 (0,33 s), acompanha e volta."""
    chaves = [(0, pose_base()), (3, pose_tiro(0.1)), (7, pose_tiro(1.0)), (8, pose_tiro(1.0)),
              (9, pose_tiro(0.0)), (12, pose_tiro(0.0)), (16, pose_base())]
    p = hb.trilha(chaves, f)
    p["flecha_escala"] = 1.0 if 3 <= f <= 8 else 0.0
    if 9 <= f <= 11:   # acompanhamento: mão da corda abre para trás
        p.setdefault("forearm.L", []).append(("Z", -15))
    return p


def charge(f):
    """Carga (segurando): puxada cheia, tremor leve e capa ao vento."""
    t = f / 24.0 * 2 * math.pi
    p = pose_tiro(1.0)
    p["chest"] = p["chest"] + [("X", 0.8 * math.sin(t * 3))]
    p["capeC_1"] = [("X", -8 - 4 * math.sin(t))]
    p["flecha_escala"] = 1.0
    return p


def trap(f):
    """Armadilha: ajoelha, põe a armadilha no chão com a mão livre e levanta."""
    def ajoelhada(m):
        p = braços_baixos(0.0, 20)
        p.update({
            "hips": [("X", 10 * m)], "spine": [("X", 18 * m)], "chest": [("X", 14 * m)], "head": [("X", -10 * m)],
            "thigh.R": [("X", -80 * m)], "shin.R": [("X", 85 * m)], "foot.R": [("X", -8 * m)],
            "thigh.L": [("X", 20 * m)], "shin.L": [("X", 110 * m)], "foot.L": [("X", 30 * m)],
            "upper_arm.L": [("Y", -74 + 40 * m), ("X", -50 * m)], "forearm.L": [("Z", 20 + 10 * m)],
            "capeC_1": [("X", -20 * m)], "capeC_2": [("X", 25 * m)],
            "_loc": {"hips": (0, 0, -0.33 * m)},
        })
        return segura_arco(p, 8 + 20 * m, 0)
    chaves = [(0, ajoelhada(0)), (6, ajoelhada(1)), (14, ajoelhada(1)), (20, ajoelhada(0)), (24, ajoelhada(0))]
    return hb.trilha(chaves, f)


def ult(f):
    """Chuva de Flechas: mira para o céu, puxa e solta no quadro 12 (0,5 s)."""
    chaves = [(0, pose_base()), (5, pose_tiro(0.3, mira_cima=55)), (11, pose_tiro(1.0, mira_cima=62)),
              (12, pose_tiro(1.0, mira_cima=62)), (13, pose_tiro(0.0, mira_cima=64)), (18, pose_tiro(0.0, mira_cima=50)),
              (24, pose_base())]
    p = hb.trilha(chaves, f)
    p["flecha_escala"] = 1.0 if 4 <= f <= 12 else 0.0
    return p


CLIPES = [("idle", 48, idle, 2), ("walk", 24, walk, 2), ("run", 16, run, 1), ("dash", 16, dash, 1),
          ("attack", 16, attack, 1), ("charge", 24, charge, 2), ("trap", 24, trap, 2), ("ult", 24, ult, 1)]


def gravar():
    for nome, n, fn, passo in CLIPES:
        act = None

        def pose_em(f, fn=fn):
            p = fn(f)
            esc = p.pop("flecha_escala", 0.0)
            pb = rig.pose.bones["flecha"]
            e = max(0.001, esc)
            pb.scale = (e, e, e)
            return p
        act = hb.gravar_clipe(rig, nome, n, pose_em, passo)
        # chaves de escala da flecha (gravar_clipe grava rotação e local; escala vai aqui)
        rig.animation_data.action = act
        fs = list(range(0, n + 1, 1))
        for f in fs:
            p = fn(f)
            e = max(0.001, p.get("flecha_escala", 0.0))
            rig.pose.bones["flecha"].scale = (e, e, e)
            rig.pose.bones["flecha"].keyframe_insert("scale", frame=f)
            for fc in _curvas_escala(act):
                for kp in fc.keyframe_points:
                    kp.interpolation = "CONSTANT"
        rig.animation_data.action = None
    hb.aplicar_pose(rig, {})
    rig.pose.bones["flecha"].scale = (0.001, 0.001, 0.001)


def _curvas_escala(act):
    try:
        return [fc for fc in act.fcurves if fc.data_path.endswith(".scale")]
    except AttributeError:   # Blender 5: curvas ficam nos canais do slot
        out = []
        for layer in act.layers:
            for strip in layer.strips:
                for bag in strip.channelbags:
                    out += [fc for fc in bag.fcurves if fc.data_path.endswith(".scale")]
        return out


gravar()
hb.exportar(SAIDA, rig, obs)
rel = hb.relatorio(rig, obs)
rel["saida"] = SAIDA
hb.salvar_relatorio(os.path.splitext(SAIDA)[0] + "_relatorio.json", rel)
print("lyra:", rel)
if "--blend" in sys.argv:
    import bpy
    bpy.ops.wm.save_as_mainfile(filepath=os.path.splitext(SAIDA)[0] + ".blend")
