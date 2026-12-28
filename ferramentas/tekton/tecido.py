"""Fitas e saia do Tekton: mesma simulação da Vorana (ferramentas/vorana/tecido.py), com os pesos daqui.
abre = maior desvio em graus de cada elo; forma = quanto quer voltar ao desenho; peso = gravidade; ar = quanto o vento carrega."""
import importlib.util
import os
import numpy as np
from modelo import J
from poses import v

_s = importlib.util.spec_from_file_location("tecido_vorana", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../vorana/tecido.py"))
_m = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_m)
_FITA, _LADO = dict(forma=20.0, peso=1.6, ar=2.6, abre=(34, 46, 56, 64, 70, 76, 82)), dict(forma=60.0, peso=4.0, ar=2.4, abre=(16, 30, 42))
_MEIO = dict(forma=52.0, peso=4.5, ar=2.6, abre=(18, 32, 44, 54))
_m.PANO = {"fita_r": _FITA, "fita_l": _FITA, "saia_r": _LADO, "saia_l": _LADO, "frente": _MEIO, "tras": _MEIO}
_m.OMBRO = {}


def _capsulas(R, T, nome):
    c = [(T["hips"], T["chest"], .150)]
    for l in "RL":
        c += [(T["thigh." + l], T["shin." + l], .105), (T["shin." + l], T["foot." + l], .080)]
    return np.array([x[0] for x in c]), np.array([x[1] for x in c]), np.array([x[2] for x in c])


_m._capsulas = _capsulas
simular = _m.simular
