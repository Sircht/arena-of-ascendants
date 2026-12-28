"""Pose da Aurelia: a do Mori (arma na mão direita da conta, escudo na outra, IK de braço e perna) mais as asas e a auréola."""
import importlib.util
import os
import numpy as np
from modelo import JUNTAS

_s = importlib.util.spec_from_file_location("poses_mori", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../mori/poses.py"))
_m = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_m)
v, unit, rot, euler, quat, dequat, meio_giro, quadro, dois_ossos = (getattr(_m, k) for k in ("v", "unit", "rot", "euler", "quat", "dequat", "meio_giro", "quadro", "dois_ossos"))


DEITA, ABRE_ATRAS = 14, 20                                # a câmera do jogo olha de cima: asa em pé vira um risco quando ela está de lado


PULSO_MAX = 50                                            # graus: passou disso a mão parece quebrada


def aliviar_pulso(p):
    """gira a maça o mínimo para o pulso não dobrar demais: afasta o cabo da linha do antebraço."""
    p = dict(p)
    for _ in range(8):
        R, T = _m.resolver(p, {})
        braco, cabo = unit(T["hand.R"] - T["forearm.R"]), -(R["Root"].T @ R["maca"])[:, 1]
        braco = R["Root"].T @ braco
        s = braco @ cabo
        sobra = np.degrees(np.arcsin(min(abs(s), 1))) - PULSO_MAX
        if sobra < .5:
            break
        d = rot(unit(np.cross(braco, cabo) * np.sign(s)), sobra) @ cabo
        p["raz"], p["rel"] = np.degrees(np.arctan2(d[0], d[2])), np.degrees(np.arcsin(np.clip(d[1], -1, 1)))
    return p


def resolver(p, erros):
    p = aliviar_pulso(p)
    R, T = _m.resolver(p, erros)
    for lado, s in (("R", 1), ("L", -1)):                   # asa: graus para cima; varre: graus para trás; a ponta atrasa
        R["asa_1." + lado] = R["chest"] @ rot((1, 0, 0), -DEITA) @ rot((0, 1, 0), (p["varre"] + ABRE_ATRAS) * s) @ rot((0, 0, 1), p["asa"] * s)
        R["asa_2." + lado] = R["asa_1." + lado] @ rot((0, 1, 0), p["varre"] * .5 * s) @ rot((0, 0, 1), p["asa2"] * s)
    R["halo"] = R["Root"] @ rot((1, 0, 0), 4)               # a auréola fica deitada mesmo quando a cabeça inclina
    return R, T
