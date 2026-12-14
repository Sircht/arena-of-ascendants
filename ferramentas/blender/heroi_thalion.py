"""Thalion, Mago (classe mag): modelo, rig e clipes por script, no padrão dos heróis GLB atuais.

Fonte do visual (sem inventar): prompts_spritesheets.md e a folha atual dos sprites do Thalion:
jovem mago do gelo, cabelo espetado branco-lavanda, olhos azul-gelo, expressão calma e fria,
casaco longo azul-escuro com gola grossa de pele branca e barras de pele, gema de gelo azul
brilhando no peito, luvas e botas azul-escuras com fivelas douradas, cajado fino com um cristal
de gelo flutuando na ponta.
Kit (herois/skills_mag.gd): Estilhaço de gelo, Lança de Gelo, Muralha de Gelo, Zero Absoluto, Blink.

Uso: python3 heroi_thalion.py [saida.glb]   (padrão: assets/mag/3d/thalion.glb)
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import heroi_base as hb  # noqa: E402
from mathutils import Quaternion, Vector  # noqa: E402

RAIZ = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
SAIDA = sys.argv[1] if len(sys.argv) > 1 and sys.argv[1].endswith(".glb") else os.path.join(RAIZ, "assets/mag/3d/thalion.glb")

hb.limpar()
hb.DETALHE = 1.3
M = {
    "pele": hb.mat("Thalion pele", (0.96, 0.82, 0.74), 0.7),
    "pele_sombra": hb.mat("Thalion pele sombra", (0.82, 0.64, 0.58), 0.7),
    "cabelo": hb.mat("Thalion cabelo", (0.88, 0.86, 0.97), 0.55),
    "cabelo_sombra": hb.mat("Thalion cabelo lavanda", (0.7, 0.66, 0.88), 0.6),
    "olho": hb.mat("Thalion olho gelo", (0.35, 0.75, 1.0), 0.3, 0.0, 0.8),
    "escuro": hb.mat("Thalion quase preto", (0.08, 0.08, 0.14), 0.6),
    "casaco": hb.mat("Thalion casaco azul", (0.13, 0.17, 0.42), 0.8),
    "casaco_luz": hb.mat("Thalion casaco azul claro", (0.22, 0.3, 0.62), 0.75),
    "forro": hb.mat("Thalion forro", (0.08, 0.1, 0.26), 0.85),
    "pele_branca": hb.mat("Thalion pele branca", (0.93, 0.94, 0.98), 0.95),
    "ouro": hb.mat("Thalion ouro", (0.95, 0.74, 0.3), 0.35, 0.7),
    "luva": hb.mat("Thalion luva", (0.1, 0.13, 0.3), 0.7),
    "calca": hb.mat("Thalion calca", (0.16, 0.16, 0.24), 0.85),
    "bota": hb.mat("Thalion bota", (0.12, 0.14, 0.32), 0.7),
    "sola": hb.mat("Thalion sola", (0.07, 0.07, 0.1), 0.9),
    "gelo": hb.mat("Thalion gelo", (0.55, 0.88, 1.0), 0.15, 0.0, 1.6),
    "gelo_claro": hb.mat("Thalion gelo claro", (0.85, 0.97, 1.0), 0.1, 0.0, 2.0),
    "madeira": hb.mat("Thalion cajado", (0.36, 0.3, 0.42), 0.6),
    "runa": hb.mat("Thalion runa", (0.45, 0.8, 1.0), 0.3, 0.0, 1.0),
}

OMBRO_X, OMBRO_Z = 0.16, 1.27
PUNHO_X = 0.715
OSSOS = [
    ("hips", (0, 0, 0.84), (0, 0, 0.96), None),
    ("spine", (0, 0, 0.96), (0, 0, 1.1), "hips"),
    ("chest", (0, 0, 1.1), (0, 0, 1.32), "spine"),
    ("head", (0, 0, 1.32), (0, 0, 1.58), "chest"),
]
for s, sx in (("R", 1), ("L", -1)):
    OSSOS += [
        (f"upper_arm.{s}", (sx * OMBRO_X, 0, OMBRO_Z), (sx * 0.42, 0, OMBRO_Z), "chest"),
        (f"forearm.{s}", (sx * 0.42, 0, OMBRO_Z), (sx * 0.645, 0, OMBRO_Z), f"upper_arm.{s}"),
        (f"hand.{s}", (sx * 0.645, 0, OMBRO_Z), (sx * 0.79, 0, OMBRO_Z), f"forearm.{s}"),
        (f"thigh.{s}", (sx * 0.09, 0, 0.84), (sx * 0.09, 0, 0.48), "hips"),
        (f"shin.{s}", (sx * 0.09, 0, 0.48), (sx * 0.09, 0, 0.1), f"thigh.{s}"),
        (f"foot.{s}", (sx * 0.09, 0, 0.1), (sx * 0.09, -0.17, 0.03), f"shin.{s}"),
    ]
# abas do casaco: frente esquerda/direita e trás (mesma ideia das abas da Vesper e da capa do Valeron)
for lado, (x0, y0, x1, y1) in {"L": (-0.12, 0.02, -0.2, 0.03), "C": (0.0, 0.1, 0.0, 0.17), "R": (0.12, 0.02, 0.2, 0.03)}.items():
    OSSOS += [
        (f"cape{lado}_1", (x0, y0, 0.98), (x1 * 0.85, y1, 0.7), "hips"),
        (f"cape{lado}_2", (x1 * 0.85, y1, 0.7), (x1, y1 + 0.03, 0.36), f"cape{lado}_1"),
    ]
TOPO_CAJADO = OMBRO_Z + 0.62
OSSOS += [("cristal", (PUNHO_X, 0, TOPO_CAJADO + 0.12), (PUNHO_X, 0, TOPO_CAJADO + 0.22), "hand.R")]

partes = []


def parte(nome, osso=None):
    return hb.Parte(nome, osso or nome)


# ------------------------------------------------------------------ cabeça
P = parte("head")
P.elipsoide((0, -0.004, 1.44), (0.104, 0.106, 0.12), M["pele"], 16, 12)
P.elipsoide((0, -0.04, 1.37), (0.07, 0.066, 0.055), M["pele"], 12, 8)
P.caixa((0, -0.108, 1.425), (0.016, 0.02, 0.03), M["pele_sombra"], 0.005)
for sx in (-1, 1):
    P.caixa((sx * 0.041, -0.1, 1.45), (0.036, 0.012, 0.03), M["olho"], 0.004)
    P.caixa((sx * 0.041, -0.103, 1.448), (0.013, 0.012, 0.02), M["escuro"], 0.003)
    P.caixa((sx * 0.044, -0.1, 1.484), (0.044, 0.01, 0.008), M["cabelo_sombra"], 0.002,
            rot=Quaternion((0, 1, 0), sx * -0.12).to_matrix())   # sobrancelha reta: calma e fria
    P.cilindro((sx * 0.1, 0.0, 1.44), (sx * 0.125, 0.01, 1.46), 0.022, 0.012, M["pele"], 6)
P.caixa((0, -0.097, 1.385), (0.022, 0.008, 0.005), M["pele_sombra"], 0.002)
# cabelo espetado branco-lavanda: calota + mechas em cone para todos os lados
P.elipsoide((0, 0.01, 1.475), (0.116, 0.114, 0.126), M["cabelo"], 14, 10,
            corte=lambda c: c.y < -0.04 and c.z < 0.045)
mechas = [(-0.6, 0.15, 0.95), (0.0, 0.0, 1.0), (0.6, 0.15, 0.95), (-1.0, 0.4, 0.4), (1.0, 0.4, 0.4),
          (-0.45, 0.85, 0.55), (0.45, 0.85, 0.55), (0.0, 1.0, 0.3), (-0.85, -0.45, 0.45), (0.85, -0.45, 0.45),
          (-0.3, -0.95, 0.35), (0.3, -0.95, 0.4), (0.0, -1.0, 0.55), (-0.75, 0.75, -0.1), (0.75, 0.75, -0.1),
          (-0.95, 0.1, -0.15), (0.95, 0.1, -0.15)]
for k, (dx, dy, dz) in enumerate(mechas):
    d = Vector((dx, dy, dz)).normalized()
    base = Vector((0, 0.01, 1.48)) + Vector((d.x * 0.09, d.y * 0.09, d.z * 0.1))
    P.cilindro(base, base + d * (0.09 + 0.03 * (k % 3)), 0.045, 0.004,
               M["cabelo" if k % 3 else "cabelo_sombra"], 5)
partes.append(P)

# ------------------------------------------------------------------ tronco: casaco e gola de pele
P = parte("chest")
P.elipsoide((0, 0.005, 1.19), (0.135, 0.098, 0.135), M["casaco"], 14, 10)
P.caixa((0, -0.09, 1.19), (0.05, 0.02, 0.22), M["casaco_luz"], 0.01)                     # peitilho
for z in (1.13, 1.25):
    P.caixa((0, -0.1, z), (0.08, 0.01, 0.012), M["ouro"], 0.003)
P.elipsoide((0, -0.105, 1.19), (0.034, 0.02, 0.04), M["gelo"], 8, 6)                     # gema de gelo
P.tubo([(0, -0.11, 1.235), (0.03, -0.112, 1.19), (0, -0.11, 1.145), (-0.03, -0.112, 1.19), (0, -0.11, 1.235)],
       [0.006] * 5, M["ouro"], 5)
# gola grossa de pele branca: anel de tufos em volta do pescoço
for k in range(14):
    a = 2 * math.pi * k / 14
    r = 0.13 if math.sin(a) > -0.6 else 0.115
    c = (math.cos(a) * r, math.sin(a) * r * 0.85 + 0.01, 1.32 + 0.02 * (math.sin(a) > 0))
    P.elipsoide(c, (0.06, 0.055, 0.05), M["pele_branca"], 8, 6)
P.cilindro((0, 0, 1.31), (0, 0, 1.38), 0.05, 0.046, M["pele"], 8)
partes.append(P)

P = parte("spine")
P.elipsoide((0, 0, 1.03), (0.115, 0.085, 0.1), M["casaco"], 12, 8)
P.cilindro((0, 0, 0.93), (0, 0, 0.975), 0.122, 0.119, M["escuro"], 14)                    # cinto
P.caixa((0, -0.122, 0.952), (0.045, 0.014, 0.038), M["ouro"], 0.006)
partes.append(P)

P = parte("hips")
P.elipsoide((0, 0, 0.87), (0.125, 0.09, 0.08), M["calca"], 12, 8)
partes.append(P)


# saia longa do casaco, aberta na frente, com barra de pele branca e runas
def ponto_saia(u, v):
    z = 0.97 - u * 0.6
    rx = 0.13 + 0.1 * u
    ry = 0.1 + 0.09 * u
    th = v * math.radians(160)
    return (rx * math.sin(th), 0.01 + ry * math.cos(th), z)


def pesos_saia(co):
    u = max(0.0, min(1.0, (0.97 - co.z) / 0.6))
    ang = math.atan2(co.x, co.y)   # 0 = costas, +-pi = frente
    h = max(0.0, 1.0 - u * 6.0)
    s2 = max(0.0, min(1.0, (u - 0.35) / 0.4))
    wc = max(0.0, math.cos(ang))
    wr = max(0.0, math.sin(ang)) * (1 - wc * 0.5)
    wl = max(0.0, -math.sin(ang)) * (1 - wc * 0.5)
    tot = wc + wl + wr + 1e-6
    out = {"hips": h}
    for nome, w in (("L", wl / tot), ("C", wc / tot), ("R", wr / tot)):
        out[f"cape{nome}_1"] = (1 - h) * w * (1 - s2)
        out[f"cape{nome}_2"] = (1 - h) * w * s2
    return out


P = parte("coat", "hips")
P.pesos = pesos_saia
NU, NV = 7, 15
P.lamina([[ponto_saia(i / (NU - 1) * 0.92, -1 + 2 * j / (NV - 1)) for j in range(NV)] for i in range(NU)],
         0.016, M["casaco"])
P.lamina([[(lambda p: (p[0] * 1.06, (p[1] - 0.01) * 1.06 + 0.01, p[2]))(ponto_saia(u, -1 + 2 * j / (NV - 1)))
           for j in range(NV)] for u in (0.88, 0.95, 1.0)], 0.035, M["pele_branca"])
for k, v in enumerate((-0.55, -0.2, 0.2, 0.55)):   # runas de gelo nas costas do casaco
    p = Vector(ponto_saia(0.6, v))
    n = Vector((p.x, p.y - 0.01, 0)).normalized()
    P.caixa(p + n * 0.012, (0.045, 0.008, 0.045), M["runa"], 0.003,
            rot=Quaternion((0, 0, 1), math.atan2(n.x, n.y)).to_matrix() @ Quaternion((0, 1, 0), 0.785).to_matrix())
partes.append(P)

# ------------------------------------------------------------------ braços (mangas largas e luvas)
for s, sx in (("R", 1), ("L", -1)):
    P = parte(f"upper_arm.{s}")
    P.cilindro((sx * 0.15, 0, OMBRO_Z), (sx * 0.43, 0, OMBRO_Z), 0.05, 0.046, M["casaco"], 10)
    P.elipsoide((sx * 0.19, 0, OMBRO_Z + 0.015), (0.07, 0.065, 0.055), M["casaco_luz"], 10, 6)
    partes.append(P)
    P = parte(f"forearm.{s}")
    P.cilindro((sx * 0.415, 0, OMBRO_Z), (sx * 0.6, 0, OMBRO_Z), 0.046, 0.06, M["casaco"], 10)   # manga larga
    P.cilindro((sx * 0.585, 0, OMBRO_Z), (sx * 0.63, 0, OMBRO_Z), 0.066, 0.066, M["pele_branca"], 10)
    P.cilindro((sx * 0.6, 0, OMBRO_Z), (sx * 0.66, 0, OMBRO_Z), 0.034, 0.034, M["luva"], 8)
    partes.append(P)
    P = parte(f"hand.{s}")
    P.elipsoide((sx * 0.69, 0, OMBRO_Z), (0.048, 0.034, 0.042), M["luva"], 10, 6)
    P.caixa((sx * 0.72, -0.01, OMBRO_Z - 0.005), (0.04, 0.05, 0.06), M["luva"], 0.012)
    P.caixa((sx * 0.668, -0.03, OMBRO_Z), (0.012, 0.012, 0.03), M["ouro"], 0.003)              # fivela
    partes.append(P)

# ------------------------------------------------------------------ pernas e botas com fivela
for s, sx in (("R", 1), ("L", -1)):
    x = sx * 0.09
    P = parte(f"thigh.{s}")
    P.cilindro((x, 0, 0.86), (x, 0, 0.46), 0.068, 0.052, M["calca"], 10)
    partes.append(P)
    P = parte(f"shin.{s}")
    P.cilindro((x, 0, 0.49), (x, 0, 0.1), 0.054, 0.046, M["bota"], 10)
    P.cilindro((x, 0, 0.44), (x, 0, 0.5), 0.062, 0.064, M["pele_branca"], 10)                  # barra de pele
    P.cilindro((x, 0, 0.26), (x, 0, 0.28), 0.056, 0.054, M["escuro"], 10)
    P.caixa((x, -0.056, 0.27), (0.024, 0.01, 0.026), M["ouro"], 0.003)
    partes.append(P)
    P = parte(f"foot.{s}")
    P.caixa((x, -0.045, 0.05), (0.086, 0.2, 0.08), M["bota"], 0.02)
    P.elipsoide((x, -0.13, 0.045), (0.044, 0.05, 0.04), M["bota"], 8, 6)
    P.caixa((x, -0.05, 0.009), (0.092, 0.23, 0.018), M["sola"], 0.004)
    partes.append(P)

# ------------------------------------------------------------------ cajado fino e cristal flutuante
P = parte("staff", "hand.R")
P.cilindro((PUNHO_X, 0, OMBRO_Z - 0.62), (PUNHO_X, 0, TOPO_CAJADO), 0.013, 0.016, M["madeira"], 8)
for z in (OMBRO_Z - 0.6, OMBRO_Z + 0.08, TOPO_CAJADO - 0.06):
    P.cilindro((PUNHO_X, 0, z), (PUNHO_X, 0, z + 0.025), 0.022, 0.022, M["ouro"], 8)
for k in range(3):   # garras que seguram o cristal no ar
    a = 2 * math.pi * k / 3
    P.tubo([(PUNHO_X, 0, TOPO_CAJADO), (PUNHO_X + math.cos(a) * 0.05, math.sin(a) * 0.05, TOPO_CAJADO + 0.06),
            (PUNHO_X + math.cos(a) * 0.035, math.sin(a) * 0.035, TOPO_CAJADO + 0.12)], [0.008, 0.007, 0.003], M["ouro"], 5)
partes.append(P)

P = parte("crystal", "cristal")
c = Vector((PUNHO_X, 0, TOPO_CAJADO + 0.17))
P.cilindro(c, c + Vector((0, 0, 0.12)), 0.05, 0.0, M["gelo"], 6)
P.cilindro(c, c - Vector((0, 0, 0.08)), 0.05, 0.0, M["gelo"], 6)
for k in range(4):   # lascas em volta
    a = 2 * math.pi * k / 4 + 0.4
    b = c + Vector((math.cos(a) * 0.075, math.sin(a) * 0.075, 0.02 * (k % 2)))
    P.cilindro(b, b + Vector((math.cos(a) * 0.03, math.sin(a) * 0.03, 0.06)), 0.014, 0.0, M["gelo_claro"], 4)
partes.append(P)

# ------------------------------------------------------------------ polimento de proporções
# Mais perto dos heróis atuais (Valeron, Vesper): cabeça maior, membros e botas mais cheios,
# mais segmentos nas formas redondas. Só a malha muda; ossos, pivôs e clipes ficam iguais.
for P in partes:
    n = P.nome
    lado = 1 if n.endswith(".R") else -1
    if n == "head":
        P.escalar(1.28, (0, 0, 1.34))
    elif n.startswith(("upper_arm", "forearm")):
        P.escalar(1.3, (0, 0, OMBRO_Z), (0, 1, 1))
    elif n.startswith("hand."):
        P.escalar(1.2, (lado * 0.70, 0, OMBRO_Z))
    elif n.startswith(("thigh", "shin")):
        P.escalar(1.3, (lado * 0.09, 0, 0), (1, 1, 0))
    elif n.startswith("foot."):
        P.escalar(1.15, (lado * 0.09, -0.05, 0))
    elif n in ("chest", "spine", "hips"):
        P.escalar(1.1, (0, 0, 0), (1, 1, 0))

rig = hb.criar_rig("ThalionRig", OSSOS)
obs = hb.ligar(partes, rig, "Thalion")

# ------------------------------------------------------------------ poses
CADEIA = ["hips", "spine", "chest", "upper_arm.R", "forearm.R"]


def segura(p, frente=0.0, lado=0.0):
    """Cajado em pé (ou inclinado `frente` graus para a frente) onde quer que a mão esteja."""
    alvo = Quaternion((1, 0, 0), math.radians(frente)) @ Quaternion((0, 1, 0), math.radians(lado))
    p["hand.R"] = [hb.segurar(p, CADEIA, alvo)]
    return p


def bracos(balanco=0.0, cotovelo=20.0, cajado_frente=24.0):
    return {
        "upper_arm.R": [("Y", 68), ("Z", -cajado_frente), ("X", -balanco * 0.3)],
        "forearm.R": [("Z", -cotovelo - 30)],
        "upper_arm.L": [("Y", -72), ("X", balanco)],
        "forearm.L": [("Z", cotovelo)],
    }


def flutua(f, n, amp=0.02):
    return {"cristal": (0, 0, amp * math.sin(2 * math.pi * f / n))}


def pose_base(resp=0.0, f=0, n=48):
    p = bracos(0.0, 20 + resp * 2)
    p.update({
        "spine": [("X", 1 + resp)], "chest": [("X", 0.5 - resp * 0.7)], "head": [("X", -1 + resp * 0.5)],
        "thigh.R": [("Y", 4)], "thigh.L": [("Y", -4)],
        "capeC_1": [("X", -3 - resp)], "capeL_1": [("Y", -2)], "capeR_1": [("Y", 2)],
        "_loc": dict({"hips": (0, 0, -0.003 * resp)}, **flutua(f, n)),
    })
    return segura(p)


def idle(f):
    return pose_base(math.sin(f / 48.0 * 2 * math.pi), f, 48)


def ciclo(f, n, passo, joelho, balanco, sobe, inclina, aba):
    t = f / n * 2 * math.pi
    s, c = math.sin(t), math.cos(t)
    p = bracos(balanco * s, 26, 30 + inclina)
    p.update({
        "hips": [("Z", -5 * s)], "spine": [("X", inclina * 0.5), ("Z", 4 * s)],
        "chest": [("X", inclina * 0.5), ("Z", 4 * s)], "head": [("X", -inclina * 0.8)],
        "thigh.R": [("X", passo * s)], "thigh.L": [("X", -passo * s)],
        "shin.R": [("X", joelho * max(0.0, -c) + 6)], "shin.L": [("X", joelho * max(0.0, c) + 6)],
        "foot.R": [("X", -10 * s)], "foot.L": [("X", 10 * s)],
        "capeC_1": [("X", -aba)], "capeC_2": [("X", -aba * 0.6)],
        "capeL_1": [("X", passo * s * 0.6 - aba * 0.3)], "capeR_1": [("X", -passo * s * 0.6 - aba * 0.3)],
        "_loc": dict({"hips": (0, 0, sobe * abs(c) - sobe * 0.5)}, **flutua(f, n, 0.015)),
    })
    return segura(p, 10 + inclina)


def walk(f):
    return ciclo(f, 24, 26, 28, 16, 0.016, 4, 8)


def run(f):
    return ciclo(f, 16, 42, 65, 26, 0.035, 14, 30)


def pose_aponta(k, mao_livre=0.0, cajado=0.0):
    """k 0..1: cajado vai para a frente (estilhaço); mao_livre: braço esquerdo à frente (lança)."""
    p = {
        "hips": [("Z", 10 * k)], "spine": [("Z", -4 * k), ("X", 4 * k)], "chest": [("Z", -12 * k), ("X", 3 * k)],
        "head": [("Z", 8 * k)],
        "upper_arm.R": [("Y", 68 - 60 * k), ("Z", -24 - 50 * k)], "forearm.R": [("Z", -50 + 40 * k)],
        "upper_arm.L": [("Y", -72 + 62 * mao_livre), ("Z", 70 * mao_livre)], "forearm.L": [("Z", 20 - 10 * mao_livre)],
        "thigh.R": [("X", -10 * k)], "thigh.L": [("X", 8 * k)], "shin.L": [("X", 6 * k)],
        "capeC_1": [("X", -6 * k)],
        "_loc": {"hips": (0, 0, -0.01 * k), "cristal": (0, 0, 0.01)},
    }
    return segura(p, cajado)


def attack(f):
    """Estilhaço: aponta o cajado e dispara no quadro 5 (0,2 s)."""
    return hb.trilha([(0, pose_base()), (3, pose_aponta(0.7, 0, 30)), (5, pose_aponta(1.0, 0, 70)),
                      (8, pose_aponta(0.9, 0, 55)), (14, pose_base())], f)


def q_lanca(f):
    """Lança de Gelo: ergue a mão livre carregando e arremessa no quadro 10 (0,42 s)."""
    ergue = {"upper_arm.L": [("Y", -72 + 130), ("Z", 30)], "forearm.L": [("Z", -30)]}
    carga = hb.soma(pose_aponta(0.3, 0, 20), {})
    carga.update(ergue)
    carga = segura(carga, 20)
    return hb.trilha([(0, pose_base()), (6, carga), (9, carga), (10, pose_aponta(0.6, 1.0, 30)),
                      (14, pose_aponta(0.5, 0.8, 25)), (20, pose_base())], f)


def wall(f):
    """Muralha: ergue o cajado e bate no chão no quadro 7 (0,3 s)."""
    alto = segura({"upper_arm.R": [("Y", 10), ("Z", -40)], "forearm.R": [("Z", -30)],
                   "chest": [("X", -6)], "spine": [("X", -4)], "head": [("X", -6)],
                   "_loc": {"hips": (0, 0, 0.01)}}, 0)
    bate = segura({"upper_arm.R": [("Y", 50), ("Z", -55)], "forearm.R": [("Z", -10)],
                   "chest": [("X", 16)], "spine": [("X", 10)], "head": [("X", -8)],
                   "thigh.R": [("X", -30)], "shin.R": [("X", 40)], "thigh.L": [("X", 20)], "shin.L": [("X", 30)],
                   "capeC_1": [("X", -20)], "_loc": {"hips": (0, 0, -0.08)}}, 25)
    return hb.trilha([(0, pose_base()), (5, alto), (7, bate), (13, bate), (20, pose_base())], f)


def ult(f):
    """Zero Absoluto: ergue o cajado bem alto com as duas mãos e solta no quadro 12 (0,5 s)."""
    alto = segura({"upper_arm.R": [("Y", -60), ("Z", -10)], "forearm.R": [("Z", -10)],
                   "upper_arm.L": [("Y", 55)], "forearm.L": [("Z", -10)],
                   "chest": [("X", -10)], "spine": [("X", -6)], "head": [("X", -14)],
                   "capeC_1": [("X", -12)], "capeL_1": [("X", -6)], "capeR_1": [("X", -6)],
                   "_loc": {"hips": (0, 0, 0.02), "cristal": (0, 0, 0.08)}}, 0)
    return hb.trilha([(0, pose_base()), (8, alto), (14, alto), (24, pose_base())], f)


def dash(f):
    """Blink: encolhe (o corpo vira faíscas no jogo) e reaparece em guarda."""
    u = f / 12.0
    k = math.sin(math.pi * min(1.0, u))
    p = bracos(0, 20 + 40 * k, 24 + 30 * k)
    p.update({"spine": [("X", 20 * k)], "chest": [("X", 15 * k)], "head": [("X", -10 * k)],
              "thigh.R": [("X", -40 * k)], "shin.R": [("X", 60 * k)], "thigh.L": [("X", -30 * k)], "shin.L": [("X", 55 * k)],
              "capeC_1": [("X", -40 * k)], "capeL_1": [("X", -25 * k)], "capeR_1": [("X", -25 * k)],
              "_loc": {"hips": (0, 0, -0.14 * k), "cristal": (0, 0, 0.05 * k)}})
    return segura(p, 20 * k)


CLIPES = [("idle", 48, idle, 2), ("walk", 24, walk, 2), ("run", 16, run, 1), ("dash", 12, dash, 1),
          ("attack", 14, attack, 1), ("q", 20, q_lanca, 1), ("wall", 20, wall, 1), ("ult", 24, ult, 1)]

for nome, n, fn, passo in CLIPES:
    hb.gravar_clipe(rig, nome, n, fn, passo)
hb.aplicar_pose(rig, {})
hb.exportar(SAIDA, rig, obs)
rel = hb.relatorio(rig, obs)
rel["saida"] = SAIDA
hb.salvar_relatorio(os.path.splitext(SAIDA)[0] + "_relatorio.json", rel)
print("thalion:", rel)
