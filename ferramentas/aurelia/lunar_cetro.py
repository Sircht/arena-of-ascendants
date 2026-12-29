"""Cetro da Guardiã Lunar: a lua larga e facetada da splash, os cristais acesos e as travas de ouro."""
import numpy as np
from malha import v3, unit, loft
from modelo import J, PA

X, Y, Z = v3(1, 0, 0), v3(0, 1, 0), v3(0, 0, 1)


def cristal(nome, c, eixo, comp, r, peso, mats="gema"):
    e = unit(eixo)
    a = unit(np.cross(e, Z if abs(e[2]) < .9 else X))
    b = np.cross(e, a)
    return loft(nome, [(c + e * comp * t, a * r * q, b * r * q, 2) for t, q in ((-1, .04), (-.25, 1), (.25, .92), (1, .04))], n_seg=6, mats=mats, pesos=peso, tampa=(False, False))


def pecas():
    P = []
    add = P.append
    # cetro: a lua da splash. Barriga larga e facetada, chifre curto do lado do cabo, chifre comprido do outro,
    # cristal aceso no côncavo e duas travas de ouro em triângulo
    wm, ce = {"maca": 1}, J["maca"] - Y * PA["centro"]
    g = np.radians(42)
    boca = v3(np.sin(g), -np.cos(g), 0)                      # para onde a lua abre
    lado = v3(np.cos(g), np.sin(g), 0)                       # lado do chifre curto, perto da mão
    an, curto, longo = [], 128, 156
    for i, a in enumerate(np.linspace(-longo, curto, 12)):
        t, k = np.radians(a), abs(a) / (longo if a < 0 else curto)
        d = -boca * np.cos(t) + lado * np.sin(t)
        q = max(.02, 1 - k ** 2.2)
        fora_, dentro = .300 + (.030 * k ** 3 if a < 0 else 0), .300 - .182 * q
        an.append((ce + d * (fora_ + dentro) / 2, d * (fora_ - dentro) / 2, Z * (.012 + .050 * q) + d * (.022 if i % 2 else -.018) * q, 2))
    p = loft("mc_lua", an, n_seg=4, mats="placa", pesos=wm, tampa=(False, False))
    p.liso = 8
    add(p)

    def trava(nome, c, r, gira):
        a, b = v3(np.cos(gira), np.sin(gira), 0), v3(-np.sin(gira), np.cos(gira), 0)
        for n, q, z, m in ((nome, 1, .066, "ouro"), (nome + "_fundo", .56, .070, "azul")):
            x = loft(n, [(c - Z * z, a * r * q * .86, b * r * q * .86, 2), (c - Z * z * .8, a * r * q, b * r * q, 2), (c + Z * z * .8, a * r * q, b * r * q, 2), (c + Z * z, a * r * q * .86, b * r * q * .86, 2)], n_seg=3, mats=m, pesos=wm)
            x.liso = 8
            add(x)
    trava("mc_trava", ce - boca * .222, .088, np.arctan2(-boca[1], -boca[0]))
    trava("mc_trava_cabo", ce + Y * .235, .070, np.pi / 2)
    for i, (x, y, e, comp, r) in enumerate(((.0, -.015, .0, .150, .088), (.085, -.030, .42, .110, .056), (-.085, -.020, -.40, .125, .060))):
        p = cristal("mc_cristal%d" % i, ce + lado * x + boca * y, boca + lado * e, comp, r, wm, "brasa")
        p.liso = 8
        add(p)
    return P
