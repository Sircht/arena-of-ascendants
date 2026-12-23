"""Ícones de skill da Vorana: branco puro, um caminho só, viewBox 272 (padrão de data/icones_skill_svg.json).
Uso: python3 ferramentas/vorana/icones.py   (precisa de numpy e shapely)"""
import os

import numpy as np
from shapely import affinity as af
from shapely.geometry import LineString, Point, Polygon
from shapely.ops import unary_union

SAIDA = os.path.join(os.path.dirname(__file__), "../../assets/ui/icones_skill/vorana")
C = 136.0


def curva(pontos, n=14):
    """Catmull-Rom fechada; ponto com terceiro valor 1 vira quina."""
    p = [np.array(q[:2], float) for q in pontos]
    quina = [len(q) > 2 for q in pontos]
    saida = []
    for i in range(len(p)):
        a, b, c, d = p[i - 1], p[i], p[(i + 1) % len(p)], p[(i + 2) % len(p)]
        m1 = np.zeros(2) if quina[i] else (c - a) / 2
        m2 = np.zeros(2) if quina[(i + 1) % len(p)] else (d - b) / 2
        for t in np.linspace(0, 1, n, endpoint=False):
            h = 2 * t**3 - 3 * t**2 + 1, t**3 - 2 * t**2 + t, -2 * t**3 + 3 * t**2, t**3 - t**2
            saida.append(h[0] * b + h[1] * m1 + h[2] * c + h[3] * m2)
    return Polygon(saida).buffer(0)


def traco(pontos, larguras):
    """Risco de largura variável (some nas pontas)."""
    pontos = np.array(pontos, float)
    n = 60
    t = np.linspace(0, 1, len(pontos))
    q = np.linspace(0, 1, n)
    xy = np.stack([np.interp(q, t, pontos[:, k]) for k in (0, 1)], 1)
    w = np.interp(q, np.linspace(0, 1, len(larguras)), larguras) / 2
    d = np.gradient(xy, axis=0)
    d /= np.linalg.norm(d, axis=1)[:, None]
    lado = np.stack([-d[:, 1], d[:, 0]], 1) * w[:, None]
    return Polygon(np.concatenate([xy + lado, (xy - lado)[::-1]])).buffer(0)


def estrela(x, y, fora, dentro, pontas, giro=0.0):
    a = np.radians(giro) + np.arange(pontas * 2) * np.pi / pontas
    r = np.where(np.arange(pontas * 2) % 2 == 0, fora, dentro)
    return Polygon(np.stack([x + r * np.cos(a), y + r * np.sin(a)], 1))


def chama():
    fora = curva([(140, 14, 1), (170, 62), (212, 112), (218, 176), (184, 232), (136, 250), (88, 232), (54, 178),
                  (62, 128), (84, 92, 1), (98, 124), (126, 90)])
    dentro = curva([(142, 122, 1), (164, 160), (172, 194), (136, 226), (100, 196), (108, 168, 1), (124, 178)])
    return fora, dentro


def mao():
    """Mão em pistola apontando para a direita: indicador, polegar em pé e três dedos fechados."""
    palma = LineString([(62, 158), (104, 154)]).buffer(33)
    indicador = LineString([(96, 134), (176, 134)]).buffer(13.5)
    polegar = LineString([(84, 138), (74, 100), (82, 78)]).buffer(13.5)
    dedos = unary_union([LineString([(92, 162 + 22 * k), (132 - 7 * k, 162 + 22 * k)]).buffer(11.5) for k in range(3)])
    punho = Polygon([(14, 134), (52, 126), (52, 200), (14, 206)]).buffer(5)
    corpo = unary_union([palma, indicador, polegar, dedos]).difference(LineString([(48, 110), (48, 230)]).buffer(4))
    frestas = [LineString([(100, 151 + 22 * k), (150, 151 + 22 * k)]).buffer(3) for k in range(3)]
    return unary_union([corpo, punho.difference(LineString([(52, 110), (52, 230)]).buffer(7))]).difference(unary_union(frestas))


def passiva():
    fora, dentro = chama()
    faisca = estrela(136, 190, 30, 9, 4, 0)
    return unary_union([fora.difference(dentro.buffer(4)), faisca])


def basico():
    tiro = estrela(222, 132, 44, 15, 8, 0)
    return unary_union([mao(), tiro.difference(Point(222, 132).buffer(7))])


def q():
    ponta = curva([(262, 136, 1), (214, 104), (160, 100), (110, 116), (150, 126, 1), (60, 130), (8, 136, 1), (60, 142),
                   (150, 146, 1), (110, 156), (160, 172), (214, 168)])
    aneis = []
    for x, r in ((84, 74), (150, 98)):
        e = af.scale(Point(x, 136).buffer(1, 48), r * .36, r)
        aneis.append(e.difference(af.scale(Point(x, 136).buffer(1, 48), r * .36 - 11, r - 11)))
    return unary_union([unary_union(aneis).difference(ponta.buffer(9)), ponta])


def e():
    linguas = []
    for k in range(9):
        lingua = curva([(-17, -80), (-6, -104), (30, -128, 1), (20, -98), (20, -78)])
        linguas.append(af.translate(af.rotate(lingua, k * 40, origin=(0, 0)), C, C))
    anel = Point(C, C).buffer(92, 48).difference(Point(C, C).buffer(66, 48))
    return unary_union(linguas + [anel, estrela(C, C, 40, 12, 4, 0)])


def shift():
    fora, dentro = chama()
    fogo = fora.difference(af.scale(dentro, .8, .8))
    fogo = af.translate(af.rotate(af.scale(fogo, .54, .54, origin=(136, 250)), 48, origin=(136, 250)), 34, -128)
    palito = LineString([(168, 124), (92, 198)]).buffer(10, cap_style=2)
    riscos = [traco([(150, 214), (84, 236), (12, 244)], [14, 11, 0]), traco([(120, 158), (66, 184), (14, 194)], [12, 10, 0]),
              traco([(140, 104), (82, 130), (28, 138)], [12, 9, 0]), traco([(262, 178), (206, 200), (166, 208)], [0, 11, 8])]
    return unary_union([fogo, palito] + riscos)


def ult():
    partes = []
    for k in range(5):
        pa = curva([(-20, -28), (-14, -70), (22, -104), (74, -108, 1), (42, -84), (28, -56), (30, -22)])
        bala = curva([(20, -142, 1), (6, -120), (-10, -112), (-20, -122), (-12, -134)])
        partes += [af.rotate(pa, k * 72, origin=(0, 0)), af.rotate(bala, k * 72, origin=(0, 0))]
    miolo = Point(0, 0).buffer(40, 32)
    return af.translate(unary_union(partes + [miolo]).difference(Point(0, 0).buffer(17, 32)), C, C)


def grava(nome, forma):
    x0, y0, x1, y1 = forma.bounds
    k = min(1.0, 256 / max(x1 - x0, y1 - y0))
    forma = af.translate(af.scale(forma, k, k), C - (x0 + x1) / 2, C - (y0 + y1) / 2).simplify(.25)
    d = []
    for g in getattr(forma, "geoms", [forma]):
        for anel in [g.exterior, *g.interiors]:
            d.append("M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in list(anel.coords)[:-1]) + "Z")
    with open(os.path.join(SAIDA, f"vorana_{nome}.svg"), "w") as f:
        f.write('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 272 272"><path fill="#ffffff" fill-rule="evenodd" d="'
                + " ".join(d) + '"/></svg>\n')
    return forma


if __name__ == "__main__":
    for nome, f in (("passiva", passiva), ("basico", basico), ("q", q), ("e", e), ("shift", shift), ("ult", ult)):
        grava(nome, f())
