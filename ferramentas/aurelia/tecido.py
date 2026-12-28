"""Cabelo, capa, faixas e aba do tabardo da Aurelia: mesma simulação da Vorana (ferramentas/vorana/tecido.py), com os pesos daqui.
abre = maior desvio em graus de cada elo; forma = quanto quer voltar ao desenho; peso = gravidade; ar = quanto o vento carrega."""
import importlib.util
import os
import numpy as np
from modelo import J
from poses import v

_s = importlib.util.spec_from_file_location("tecido_vorana", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../vorana/tecido.py"))
_m = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_m)
_m.PANO = {"hair": dict(forma=78.0, peso=4.5, ar=2.6, abre=(14, 32, 44, 56)), "capa_c": dict(forma=52.0, peso=6.5, ar=2.6, abre=(18, 38, 54)), "aba": dict(forma=70.0, peso=7.0, ar=1.8, abre=(30, 46)),
           "faixa_r": dict(forma=46.0, peso=4.0, ar=3.4, abre=(16, 36, 52, 66)), "faixa_l": dict(forma=46.0, peso=4.0, ar=3.4, abre=(16, 36, 52, 66))}
_m.OMBRO = {}


def _capsulas(R, T, nome):
    q = lambda b, *a: T[b] + R[b] @ (v(*a) - J[b])
    c = [(q("hips", 0, 1.0, 0), q("chest", 0, 1.40, 0), .150)]
    if nome == "hair":
        c += [(q("chest", -.14, 1.46, -.02), q("chest", .14, 1.46, -.02), .145)]
    elif nome.startswith("faixa"):
        l = nome[-1].upper()
        c += [(T["upper_arm." + l], T["forearm." + l], .085), (T["forearm." + l], T["hand." + l], .085)]
    for l in "RL":
        c += [(T["thigh." + l], T["shin." + l], .115), (T["shin." + l], T["foot." + l], .090)]
    return np.array([x[0] for x in c]), np.array([x[1] for x in c]), np.array([x[2] for x in c])


_m._capsulas = _capsulas
simular = _m.simular
