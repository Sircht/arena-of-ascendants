"""Pose do Tekton: corpo e mãos com as contas da Vorana (IK de braço e perna, dedos), mais o que flutua.
Cristal: cy altura, cg giro. Anéis: a1 a a3 = giro de cada um, at = inclinação. Obeliscos: os = sobe, ol = afasta, oa = abre,
og = gira em volta dele (0 = leque atrás dos ombros)."""
import importlib.util
import os
import numpy as np
from modelo import JUNTAS, ANEIS, OBELISCOS, J

_s = importlib.util.spec_from_file_location("poses_vorana", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../vorana/poses.py"))
_m = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_m)
_m.PULSO = 60.0
_m.GESTO[0] = {"indicador": (10, 16), "medio": (18, 24), "anelar": (26, 32), "minimo": (32, 36), "polegar": (6, 8)}      # mão de regente
v, unit, rot, euler, quat, dequat, meio_giro, quadro = (getattr(_m, k) for k in ("v", "unit", "rot", "euler", "quat", "dequat", "meio_giro", "quadro"))
EIXOS = ((1, .15, .25), (.2, .1, 1), (.75, .2, -.7))         # em volta do que cada anel tomba
INCLINA = ((12, 0, 24), (64, 0, 8), (38, 0, -52))


def resolver(p, erros):
    R, T = _m.resolver(p, erros)
    for l in "RL":
        a = "forearm." + l
        T["fbase." + l] = T[a] + R[a] @ (J["fbase." + l] - J[a])
        R["fbase." + l] = meio_giro(meio_giro(R["Root"], R["chest"], .5), R[a], .22)
    H, c = R["head"], T["head"] + R["head"] @ (J["cristal"] - J["head"]) + v(0, p["cy"], 0)
    T["cristal"], R["cristal"] = c, H @ rot((0, 1, 0), p["cg"])
    for i, b in enumerate(ANEIS):
        T[b], R[b] = c, H @ rot(EIXOS[i], p["a%d" % (i + 1)]) @ euler(*[x * p["at"] for x in INCLINA[i]])
    G = R["Root"]
    q = v(p["hx"], p["hy"] * .8, p["hz"])
    for i, b in enumerate(OBELISCOS):
        # leque: um em cada ombro e o terceiro no meio, mais alto
        a = np.radians((-58, 58, 0)[i] * p["oa"] + p["og"])
        d = v(np.sin(a), 0, -np.cos(a))
        T[b] = G @ (d * (.50 + p["ol"]) + v(0, (1.62, 1.62, 1.98)[i] + p["os"] + p["o%d" % (i + 1)], -.04) + q)
        R[b] = G @ rot((d[2], 0, -d[0]), -7)
    return R, T
