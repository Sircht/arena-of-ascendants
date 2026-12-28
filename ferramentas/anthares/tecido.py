"""Capa rasgada e saia de panos soltos do Anthares: mesma simulação da Vorana (ferramentas/vorana/tecido.py), com os pesos daqui.
abre = maior desvio em graus de cada elo; forma = quanto quer voltar ao desenho; peso = gravidade; ar = quanto o vento carrega."""
import importlib.util
import os
import numpy as np
from modelo import J
from poses import v

_s = importlib.util.spec_from_file_location("tecido_vorana", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../vorana/tecido.py"))
_m = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_m)
_capa = dict(forma=40.0, peso=7.0, ar=2.4, abre=(14, 32, 46, 58))
_saia = dict(forma=58.0, peso=8.0, ar=2.0, abre=(24, 38, 50))
_m.PANO = {"capa_c": _capa, "capa_r": _capa, "capa_l": _capa, "aba": dict(_saia, abre=(34, 46, 54)), "saia_r": _saia, "saia_l": _saia, "saia_c": _saia}
_m.OMBRO = {}


def _capsulas(R, T, nome):
    q = lambda b, *a: T[b] + R[b] @ (v(*a) - J[b])
    folga = .06 if nome.startswith("capa") else .0
    c = [(q("hips", 0, 1.0, 0), q("chest", 0, 1.55, 0), .215 + folga)]
    for l in "RL":
        c += [(T["thigh." + l], T["shin." + l], .165 + folga), (T["shin." + l], T["foot." + l], .125 + folga)]
    return np.array([x[0] for x in c]), np.array([x[1] for x in c]), np.array([x[2] for x in c])


_m._capsulas = _capsulas
simular = _m.simular
