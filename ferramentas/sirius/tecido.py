"""Capa e abas do Sirius: mesma simulação da Vorana (ferramentas/vorana/tecido.py), com os pesos daqui.
abre = maior desvio em graus de cada elo; forma = quanto quer voltar ao desenho; peso = gravidade; ar = quanto o vento carrega."""
import importlib.util
import os
import numpy as np
from poses import v

_s = importlib.util.spec_from_file_location("tecido_vorana", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../vorana/tecido.py"))
_m = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_m)
_CAPA, _ABA = dict(forma=26.0, peso=3.2, ar=2.6, abre=(20, 42, 54, 62)), dict(forma=54.0, peso=4.5, ar=2.4, abre=(20, 36, 48))
_m.PANO = {"capa_c": _CAPA, "capa_r": _CAPA, "capa_l": _CAPA, "aba_r": _ABA, "aba_l": _ABA}
_m.OMBRO = {}


def _capsulas(R, T, nome):
    c = [(T["hips"], T["chest"], .185)]
    for l in "RL":
        c += [(T["thigh." + l], T["shin." + l], .125), (T["shin." + l], T["foot." + l], .110)]
    return np.array([x[0] for x in c]), np.array([x[1] for x in c]), np.array([x[2] for x in c])


_m._capsulas = _capsulas
simular = _m.simular
