"""Ícones de skill do Mori: branco puro, um caminho só, viewBox 272 (padrão de data/icones_skill_svg.json).
Uso: python3 ferramentas/mori/icones.py   (precisa de numpy e shapely). Traços (curva, traco, estrela) iguais aos da Vorana."""
import os
import sys
import numpy as np
from shapely import affinity as af
from shapely.geometry import LineString, Point, Polygon, box
from shapely.ops import unary_union
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../vorana"))
from icones import curva, traco, estrela, C
SAIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/ui/icones_skill/mori")


def lirio(x, y, r, giro=0.0, achata=1.0):
    pet = curva([(0, 4, 1), (r * .27, r * .42), (r * .20, r * .76), (0, r, 1), (-r * .20, r * .76), (-r * .27, r * .42)])
    f = unary_union([af.rotate(pet, k * 60 + giro, origin=(0, 0)) for k in range(6)])
    sulcos = [af.rotate(LineString([(0, r * .30), (0, r * .70)]).buffer(max(1.6, r * .028)), k * 60 + giro, origin=(0, 0)) for k in range(6)]
    f = f.difference(unary_union(sulcos)).difference(Point(0, 0).buffer(r * .10))
    return af.translate(af.scale(f, 1, achata, origin=(0, 0)), x, y)


def macio(pontos, larguras, n=10):
    """traço que passa pelos pontos em curva, sem quinas"""
    p = np.array(pontos, float)
    p = np.concatenate([[2 * p[0] - p[1]], p, [2 * p[-1] - p[-2]]])
    s = []
    for a, b, c, d in zip(p, p[1:], p[2:], p[3:]):
        for t in np.linspace(0, 1, n, endpoint=False):
            s.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    return traco(s + [p[-2]], larguras)


def chama(x, y, h):
    f = curva([(0, -h, 1), (h * .20, -h * .55), (h * .30, -h * .22), (0, 0), (-h * .30, -h * .22), (-h * .16, -h * .52)])
    m = curva([(0, -h * .52, 1), (h * .11, -h * .24), (0, -h * .09), (-h * .11, -h * .24)])
    return af.translate(f.difference(m), x, y)


def vela(x, y, l, h):
    """x, y = meio da base"""
    cera = box(x - l / 2, y - h, x + l / 2, y).difference(box(x + l * .12, y - h, x + l * .24, y - h * .45))
    return unary_union([cera, chama(x, y - h - 5, h * .75)])


def caixao(x, y, l, h):
    return Polygon([(x + a * l, y + b * h) for a, b in ((-.30, -.5), (.30, -.5), (.5, -.22), (.32, .5), (-.32, .5), (-.5, -.22))])


def pa(x, y, esc, giro=0.0, flor=True):
    lam = Polygon([(-34, -30), (34, -30), (50, 6), (44, 48), (0, 92), (-44, 48), (-50, 6)])
    miolo = lam.buffer(-11, join_style=2)
    p = [lam.difference(miolo), box(-8, -150, 8, -30), box(-18, -46, 18, -30), Polygon([(-15, -150), (15, -150), (10, -172), (-10, -172)])]
    p = unary_union(p).difference(unary_union([LineString([(-12, -138 + 22 * k), (12, -130 + 22 * k)]).buffer(2.4) for k in range(4)]))
    if flor:
        p = unary_union([p, lirio(0, 18, 34, 30)])
    return af.translate(af.rotate(af.scale(p, esc, esc, origin=(0, 0)), giro, origin=(0, 0)), x, y)


def passiva():
    cranio = curva([(136, 22), (196, 40), (214, 96), (198, 138, 1), (176, 146), (96, 146), (74, 138, 1), (58, 96), (76, 40)])
    olhos = unary_union([Point(104, 106).buffer(21), Point(168, 106).buffer(21)])
    fogo = unary_union([chama(104, 122, 34), chama(168, 122, 34)])
    nariz = Polygon([(136, 120), (147, 142), (125, 142)])
    barba = curva([(136, 158, 1), (170, 150), (226, 164, 1), (206, 188), (184, 226), (136, 262, 1), (88, 226), (66, 188), (46, 164, 1), (102, 150)])
    fios = unary_union([LineString([(136 + s * 9, 178), (136 + s * 7, 238 - abs(s) * 8)]).buffer(2.6) for s in (-4, -2, 0, 2, 4)])
    return unary_union([cranio.difference(olhos).difference(nariz), fogo, barba.difference(fios)])


def basico():
    arco = macio([(16, 150), (30, 214), (92, 254), (170, 250), (232, 204), (258, 130), (250, 62)], [0, 16, 26, 34, 32, 18, 0])
    f = pa(150, 100, .92, 226)
    return unary_union([arco.difference(f.buffer(9)), f])


def q():
    f = pa(136, 128, .86, 0)
    flores = [lirio(136 + 104 * np.cos(a), 206 + 34 * np.sin(a), 38, k * 25, .8) for k, a in enumerate(np.radians([200, 155, 110, 70, 25, -20]))]
    fl = unary_union(flores)
    return unary_union([f.difference(fl.buffer(6)), fl])


def e():
    topo = Polygon([(66, 92), (162, 92), (142, 64), (86, 64)])
    aro = Point(114, 42).buffer(20).difference(Point(114, 42).buffer(11))
    corpo = box(76, 100, 152, 190).difference(box(86, 100, 142, 190))
    base = Polygon([(66, 196), (162, 196), (152, 220), (76, 220)])
    fio = macio([(114, 232), (150, 254), (206, 240), (238, 196), (228, 144), (222, 118)], [6, 13, 11, 13, 10, 5])
    return unary_union([topo, aro, corpo, base, chama(114, 184, 72), fio, lirio(220, 84, 46, 10)])


def shift():
    c = caixao(134, 136, 146, 244)
    esc = unary_union([c.difference(c.buffer(-14, join_style=2)), lirio(134, 104, 52, 0), LineString([(134, 150), (130, 226)]).buffer(4.5),
                       curva([(132, 192, 1), (150, 172), (168, 170, 1), (156, 190)])])
    golpes = []
    for y, g in ((60, -18), (136, 0), (212, 18)):
        x = 226 if y != 136 else 236
        golpes.append(af.rotate(unary_union([traco([(x + 40, y), (x, y)], [4, 12]), estrela(x - 4, y, 20, 6, 4, 45)]), g, origin=(x, y)))
    rastro = [traco([(4, y), (50, y)], [0, 13]) for y in (66, 136, 206)]
    fora = c.buffer(8, join_style=2)
    return unary_union([esc] + [p.difference(fora) for p in golpes + rastro])


def ult():
    t = np.radians(np.linspace(180, 360, 13))
    cup = macio([(136 + 124 * np.cos(a), 176 + 158 * np.sin(a)) for a in t], [10, 16, 18, 16, 10])
    f = pa(136, 142, .74, 0)
    velas = unary_union([vela(40, 250, 34, 62), vela(232, 250, 34, 62), vela(80, 262, 26, 40), vela(192, 262, 26, 40)])
    return unary_union([cup.difference(unary_union([f, velas]).buffer(8)), f.difference(velas.buffer(5)), velas, lirio(136, 240, 30, 0, .85)])


def grava(nome, forma):
    x0, y0, x1, y1 = forma.bounds
    k = min(1.0, 256 / max(x1 - x0, y1 - y0))
    forma = af.translate(af.scale(forma, k, k), C - (x0 + x1) / 2, C - (y0 + y1) / 2).simplify(.25)
    d = []
    for g in getattr(forma, "geoms", [forma]):
        if g.geom_type == "Polygon":
            for anel in [g.exterior, *g.interiors]:
                d.append("M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in list(anel.coords)[:-1]) + "Z")
    with open(os.path.join(SAIDA, f"mori_{nome}.svg"), "w") as f:
        f.write('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 272 272"><path fill="#ffffff" fill-rule="evenodd" d="' + " ".join(d) + '"/></svg>\n')


if __name__ == "__main__":
    os.makedirs(SAIDA, exist_ok=True)
    for nome, f in (("passiva", passiva), ("basico", basico), ("q", q), ("e", e), ("shift", shift), ("ult", ult)):
        grava(nome, f())
