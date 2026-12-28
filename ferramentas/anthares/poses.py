"""Pose do Anthares: a do Mori (arma na mão direita da conta, IK de braço e perna) mais a segunda mão no cabo da lança.
duas = quanto a mão livre segura o cabo (0 solta, 1 agarrada); pd = onde ela pega, em metros a partir da outra mão
(positivo vai para a lâmina)."""
import importlib.util
import os
import numpy as np
from modelo import JUNTAS, J

_s = importlib.util.spec_from_file_location("poses_mori", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../mori/poses.py"))
_m = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_m)
v, unit, rot, euler, quat, dequat, meio_giro, quadro, dois_ossos = (getattr(_m, k) for k in ("v", "unit", "rot", "euler", "quat", "dequat", "meio_giro", "quadro", "dois_ossos"))

ALCANCE = .70                                               # do ombro livre até o cabo, em metros


def resolver(p, erros):
    R, T = _m.resolver(dict(p, gy=0), erros)
    k, pd = p["duas"], p["pd"]
    if k > .001:                                            # a mão corre pelo cabo até onde o braço alcança; se nem assim, solta
        ombro = T["chest"] + R["chest"] @ (J["upper_arm.L"] - J["chest"] + v(0, p["om"], 0))
        longe = lambda x: np.linalg.norm(T["lanca"] - R["lanca"][:, 1] * x - ombro)
        while longe(pd) > ALCANCE and abs(pd) > .14:
            pd -= .01 * np.sign(pd)
        k *= np.clip((ALCANCE + .16 - longe(pd)) / .14, 0, 1)
    if k > .001:
        livre = _m.base_escudo(p["laz"], p["lel"], p["lr"])[:, 0]
        cabo = R["lanca"][:, 1] * (1 if R["lanca"][:, 1] @ livre > 0 else -1)
        eixo = unit(livre * (1 - k) + cabo * k)
        solta = v(p["lx"], p["ly"], p["lz"]) + (v(p["hx"], p["hy"] * .8, p["hz"]) if p["lsolta"] < .5 else 0)
        pega = solta * (1 - k) + (T["lanca"] - R["lanca"][:, 1] * pd) * k
        er = {}
        _m.mao(R, T, "L", ombro, pega, R["chest"] @ v(-p["lc"], -.55, -.55), eixo, er)
        if k > .99:
            erros["mao2"] = max(erros.get("mao2", 0), er["mao"])
    G = rot((0, 1, 0), p["gy"])
    for b in T:
        T[b] = G @ T[b]
        R[b] = G @ R[b]
    R["fogo"], T["fogo"] = R["lanca"], T["lanca"] + R["lanca"] @ (J["fogo"] - J["lanca"])
    return R, T
