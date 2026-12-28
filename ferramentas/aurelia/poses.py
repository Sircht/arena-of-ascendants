"""Pose da Aurelia: a do Mori (arma na mão direita da conta, escudo na outra, IK de braço e perna) mais as asas e a auréola."""
import importlib.util
import os
from modelo import JUNTAS

_s = importlib.util.spec_from_file_location("poses_mori", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../mori/poses.py"))
_m = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_m)
v, unit, rot, euler, quat, dequat, meio_giro, quadro, dois_ossos = (getattr(_m, k) for k in ("v", "unit", "rot", "euler", "quat", "dequat", "meio_giro", "quadro", "dois_ossos"))


DEITA, ABRE_ATRAS = 14, 20                                # a câmera do jogo olha de cima: asa em pé vira um risco quando ela está de lado


def resolver(p, erros):
    R, T = _m.resolver(p, erros)
    for lado, s in (("R", 1), ("L", -1)):                   # asa: graus para cima; varre: graus para trás; a ponta atrasa
        R["asa_1." + lado] = R["chest"] @ rot((1, 0, 0), -DEITA) @ rot((0, 1, 0), (p["varre"] + ABRE_ATRAS) * s) @ rot((0, 0, 1), p["asa"] * s)
        R["asa_2." + lado] = R["asa_1." + lado] @ rot((0, 1, 0), p["varre"] * .5 * s) @ rot((0, 0, 1), p["asa2"] * s)
    R["halo"] = R["Root"] @ rot((1, 0, 0), 4)               # a auréola fica deitada mesmo quando a cabeça inclina
    return R, T
