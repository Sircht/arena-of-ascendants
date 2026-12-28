"""Rabo de tranças, capa e tabardo da Solenne: mesma simulação da Vorana (ferramentas/vorana/tecido.py), com os pesos daqui.
abre = maior desvio em graus de cada elo; forma = quanto quer voltar ao desenho; peso = gravidade; ar = quanto o vento carrega."""
import importlib.util
import os
import numpy as np
from modelo import J
from poses import v

_s = importlib.util.spec_from_file_location("tecido_vorana", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../vorana/tecido.py"))
_m = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_m)
_m.PANO = {"hair": dict(forma=95.0, peso=4.0, ar=2.4, abre=(14, 26, 38, 48, 56)), "capa_c": dict(forma=46.0, peso=6.0, ar=2.6, abre=(16, 34, 48)),
           "capa_r": dict(forma=50.0, peso=6.0, ar=2.6, abre=(16, 32, 46)), "capa_l": dict(forma=50.0, peso=6.0, ar=2.6, abre=(16, 32, 46)), "aba": dict(forma=60.0, peso=6.0, ar=2.0, abre=(34, 52))}
_m.OMBRO = {}


def _capsulas(R, T, nome):
    q = lambda b, *a: T[b] + R[b] @ (v(*a) - J[b])
    c = [(T["hips"], T["chest"], .165)]
    if nome == "hair":
        c += [(q("head", 0, 1.76, 0), q("head", 0, 1.84, -.01), .17), (T["upper_arm.R"], T["upper_arm.L"], .15)]
    for l in "RL":
        c += [(T["thigh." + l], T["shin." + l], .115), (T["shin." + l], T["foot." + l], .105)]
    return np.array([x[0] for x in c]), np.array([x[1] for x in c]), np.array([x[2] for x in c])


_m._capsulas = _capsulas
simular = _m.simular
