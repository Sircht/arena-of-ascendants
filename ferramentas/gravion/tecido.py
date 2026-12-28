"""Abas do casaco do Gravion: mesma simulação da Vorana (ferramentas/vorana/tecido.py), com os pesos daqui.
abre = maior desvio em graus de cada elo; forma = quanto quer voltar ao desenho; peso = gravidade; ar = quanto o vento carrega."""
import importlib.util
import os
import numpy as np
from modelo import J
from poses import v

_s = importlib.util.spec_from_file_location("tecido_vorana", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../vorana/tecido.py"))
_m = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_m)
_m.PANO = {**{"aba_" + l: dict(forma=46.0, peso=5.0, ar=3.2, abre=(20, 40, 54, 66)) for l in "rl"}, **{"lado_" + l: dict(forma=60.0, peso=5.0, ar=2.6, abre=(20, 38, 52)) for l in "rl"}}
_m.OMBRO = {}


def _capsulas(R, T, nome):
    c = [(T["hips"], T["chest"], .150)]
    for l in "RL":
        c += [(T["thigh." + l], T["shin." + l], .120), (T["shin." + l], T["foot." + l], .095)]
    return np.array([x[0] for x in c]), np.array([x[1] for x in c]), np.array([x[2] for x in c])


_m._capsulas = _capsulas
simular = _m.simular
