"""Capa, barba, faixa e lanterna do Mori: mesma simulação da Vorana (ferramentas/vorana/tecido.py), com os pesos daqui.
abre = maior desvio em graus de cada elo; forma = quanto quer voltar ao desenho; peso = gravidade; ar = quanto o vento carrega."""
import importlib.util
import os
import numpy as np
from modelo import J
from poses import v

_s = importlib.util.spec_from_file_location("tecido_vorana", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../vorana/tecido.py"))
_m = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_m)
_m.PANO = {"barba": dict(forma=95.0, peso=8.0, ar=1.2, abre=(10, 20, 32, 40)), "faixa": dict(forma=60.0, peso=7.0, ar=2.0, abre=(24, 46)), "lanterna": dict(forma=26.0, peso=9.8, ar=.7, abre=(42,)),
           "capa_c": dict(forma=46.0, peso=7.0, ar=2.3, abre=(14, 30, 44, 56)), "capa_r": dict(forma=46.0, peso=7.0, ar=2.3, abre=(14, 30, 44, 56)), "capa_l": dict(forma=46.0, peso=7.0, ar=2.3, abre=(14, 30, 44, 56))}
_m.OMBRO = {}


def _capsulas(R, T, nome):
    q = lambda b, *a: T[b] + R[b] @ (v(*a) - J[b])
    if nome == "lanterna":
        c = [(q("hips", -.1, 1.0, 0), q("hips", .1, 1.0, 0), .34)]
    elif nome == "barba":
        c = [(q("spine", 0, 1.16, .03), q("chest", 0, 1.52, .02), .515)]
    else:
        c = [(q("hips", 0, 1.0, .02), q("chest", 0, 1.60, .0), .49)]
    for l in "RL":
        c += [(T["thigh." + l], T["shin." + l], .22), (T["shin." + l], T["foot." + l], .20)]
    return np.array([x[0] for x in c]), np.array([x[1] for x in c]), np.array([x[2] for x in c])


_m._capsulas = _capsulas
simular = _m.simular
