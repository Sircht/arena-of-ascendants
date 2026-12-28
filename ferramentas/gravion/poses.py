"""Pose do Gravion: corpo e mãos com as contas da Vorana (IK de braço e perna, dedos), mais as seis lâminas soltas.
Lâminas: f = quanto a formação é leque nas costas (0) ou anel em volta da cintura (1); abre, sobe, longe, gira e aponta mexem no
conjunto; l1x..l6z empurram uma por uma. A ponta de cada lâmina olha para fora do corpo."""
import importlib.util
import os
import numpy as np
from modelo import JUNTAS, LAMINAS

_s = importlib.util.spec_from_file_location("poses_vorana", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../vorana/poses.py"))
_m = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_m)
_m.PULSO = 58.0
v, unit, rot, euler, quat, dequat, meio_giro, quadro = (getattr(_m, k) for k in ("v", "unit", "rot", "euler", "quat", "dequat", "meio_giro", "quadro"))
GRAUS = (58, 28, -4)                                        # altura de cada par do leque


def lamina(i, p):
    """(posição, rotação) no espaço do corpo: pares 0-1 em cima, 2-3 no meio, 4-5 embaixo; par = lado +X."""
    s, k = (1 if i % 2 == 0 else -1), i // 2
    # leque: raiz atrás do ombro, ponta para fora, para cima e um pouco para trás; chapa virada para a câmera
    g = np.radians(GRAUS[k] + p["abre"] * (1 - k) + p["sobe"])
    d1 = unit(v(np.cos(g) * s, np.sin(g) * .80, -.62 - .12 * k + p["aponta"]))
    c1 = v(0, 1.50 - .12 * k, -.30) + d1 * v(.42 + p["longe"], .34 + p["longe"], .40 + p["longe"])
    # anel: em volta da cintura, girando
    a = np.radians(60 * i + p["gira"])
    d2 = unit(v(np.sin(a) + .55 * np.cos(a), .06, np.cos(a) - .55 * np.sin(a)))
    c2 = v(np.sin(a), 0, np.cos(a)) * (.72 + p["longe"]) + v(0, 1.18 + .10 * np.sin(a * 2), 0)
    f = p["f"]
    c, d = c1 + (c2 - c1) * f, unit(d1 + (d2 - d1) * f)
    c = c + v(p["l%dx" % (i + 1)], p["l%dy" % (i + 1)], p["l%dz" % (i + 1)])
    cima = unit(v(0, 1, .55) - d * (v(0, 1, .55) @ d))
    lado = np.cross(cima, d)                                # colunas: X, Y (chapa), Z (ponta)
    R = np.stack([lado, cima, d], 1)
    if s < 0 and f < .5:                                    # fio sempre para baixo e para fora nos dois lados
        R = R @ np.diag([-1.0, -1.0, 1.0])
    return c, R @ rot((0, 0, 1), 0)


def resolver(p, erros):
    R, T = _m.resolver({k: x for k, x in p.items()}, erros)
    G = R["Root"]
    q = v(p["hx"], p["hy"] * .8, p["hz"])
    incl = euler(p["cp"] * .5 + p["hp"] * .5, (p["hw"] + p["sw"] + p["cw"]) * .45, 0)
    for i, b in enumerate(LAMINAS):
        c, L = lamina(i, p)
        o = v(0, 1.1, 0)
        T[b], R[b] = G @ (o + incl @ (c - o) + q), G @ incl @ L
    return R, T
