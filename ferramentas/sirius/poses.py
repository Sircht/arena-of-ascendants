"""Pose do Sirius: corpo e mãos com as contas da Vorana (IK de braço e perna, dedos), mais o cajado e os tambores.
O cajado manda na mão direita: ca/ce = para onde a ponta de cima aponta (giro, altura); rx ry rz = onde a mão o segura.
Tambores: aro atrás dos ombros. ts = sobe, tl = abre o raio, tg = gira o aro, tz = afasta para trás."""
import importlib.util
import os
import numpy as np
from modelo import J, F0, R0, TAMBORES, CENTRO_ARO, RAIO_ARO

_s = importlib.util.spec_from_file_location("poses_vorana", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../vorana/poses.py"))
_m = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_m)
_m.PULSO = 75.0
_m.GESTO[0] = {"indicador": (18, 26), "medio": (24, 32), "anelar": (30, 38), "minimo": (34, 40), "polegar": (12, 10)}
_m.GESTO[1] = {"indicador": (74, 84), "medio": (78, 86), "anelar": (80, 86), "minimo": (82, 86), "polegar": (44, 30)}           # fechada no cabo
v, unit, rot, euler, quat, dequat, meio_giro, quadro = (getattr(_m, k) for k in ("v", "unit", "rot", "euler", "quat", "dequat", "meio_giro", "quadro"))


def aponta(az, el):
    az, el = np.radians(az), np.radians(el)
    return v(np.sin(az) * np.cos(el), np.sin(el), np.cos(az) * np.cos(el))


def resolver(p, erros):
    p = dict(p)
    d = aponta(p["ca"], p["ce"])
    # a mão aponta o mais perto possível da linha do braço, sempre em pé no cabo
    fr = unit(v(p["rx"], p["ry"], p["rz"]) - v(.225, 1.40, 0) + v(-.25, 0, .15))
    g = fr - d * (fr @ d)
    g = unit(g) if np.linalg.norm(g) > .08 else unit(np.cross(d, v(1, 0, 0)))
    if abs(g[1]) > .90:
        g = unit(v(g[0], np.sign(g[1]) * .85 * np.hypot(g[0], g[2]) / .5, g[2]) + v(0, 0, .05))
    ref = unit(v(0, 1, 0) - g * g[1])
    p["raz"], p["rel"] = np.degrees(np.arctan2(g[0], g[2])), np.degrees(np.arcsin(np.clip(g[1], -1, 1)))
    dd = unit(d - g * (d @ g))
    p["rr"] = np.degrees(np.arctan2(np.cross(ref, dd) @ g, ref @ dd))
    R, T = _m.resolver(p, erros)
    H, G = R["hand.R"], R["Root"]
    eixo = H @ R0
    palma = T["hand.R"] + H @ (F0 * .125 + (np.cross(R0, F0) if np.cross(R0, F0)[0] < 0 else -np.cross(R0, F0)) * .042)
    z = G @ v(0, 0, 1)
    z = z - eixo * (z @ eixo)
    if np.linalg.norm(z) < .25:
        z = G @ v(0, -1, 0) * np.sign(eixo @ (G @ v(0, 0, 1)) or 1)
        z = z - eixo * (z @ eixo)
    z = unit(z)
    M = np.stack([np.cross(eixo, z), eixo, z], 1)
    R["cajado"], T["cajado"] = M, palma
    R["cristal"], T["cristal"] = M @ rot((0, 1, 0), p["cg"]), palma + M @ (J["cristal"] - J["cajado"] + v(0, p["cy"], 0))
    # aro: um corpo só; na morte (ts bem baixo) ele deita no chão
    q = v(p["hx"], p["hy"] * .8, p["hz"])
    deita = np.clip((-p["ts"] - .5) / .7, 0, 1)
    meio = v(0, (1.72 + p["ts"]) * (1 - deita) + .10 * deita, -.50 - p["tz"]) + q * (1 - deita)
    A = rot((1, 0, 0), -24 - 64 * deita) @ rot((0, 0, 1), -p["tg"])
    for i, b in enumerate(TAMBORES):
        fora = (J[b] - CENTRO_ARO) / RAIO_ARO
        raio = max(.30, RAIO_ARO + p["tl"] + .008 * np.sin(np.radians(p["tf"]) + i * 1.57))
        T[b], R[b] = G @ (A @ fora * raio + meio), G @ A
    return R, T
