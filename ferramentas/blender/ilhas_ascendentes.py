# As outras Ilhas dos Ascendentes, vistas ao longe embaixo do mapa da Disputa das Runas (data/lore.json):
# Pedraluz com a praça, o Portal aceso e as casas; os templos; as ilhas de cristal; e os aros dourados.
#   assets/arena3d/runas/ilhas_ascendentes.glb   nós pedraluz, templo, cristal e aros
# Uso: python3 ferramentas/blender/ilhas_ascendentes.py [arquivo de saída]
# Reaproveita as peças de props_biomas.py na versão leve. Luz e sombra já vão na cor do vértice, e o alfa diz
# o que brilha: no jogo não gasta luz, sombra nem textura (shaders/ilha_distante.gdshader).
# ONDE MUDAR: o que tem em cada ilha nas funções abaixo; direção do sol em SOL.
import math, os, sys
import numpy as np
import bpy  # precisa vir antes do bmesh
import bmesh
from mathutils import Vector
from mathutils.bvhtree import BVHTree
import props_biomas as pb
from props_biomas import Peca, malha, leve, lin, grava_glb, BRILHO, LISO, PEDRA

SAIDA = sys.argv[1] if len(sys.argv) > 1 else pb.R + "/assets/arena3d/runas/ilhas_ascendentes.glb"
SOL = np.array([-.45, .80, -.40])
AZUL = (lin("2f7fd0"), lin("a8e8ff"))


def peca(forma, bioma="jardim", semente=1, x=0, y=0, z=0, giro=0, s=1.0, reduz=True):
    q = Peca(bioma, semente)
    forma(q)
    p, n, c = malha(q)
    if reduz:
        p, n, c = leve(p, c)
    a = math.radians(giro)
    m = np.array([[math.cos(a), 0, math.sin(a)], [0, 1, 0], [-math.sin(a), 0, math.cos(a)]])
    return p @ m.T * s + [x, y, z], n @ m.T, c


def rochedo(raio, fundo, semente, topo="7d9450"):
    """ilha de cabeça para baixo, com cristais acesos embaixo: são eles que a mantêm no céu"""
    def f(q):
        r, pts = q.r, []
        for y, k in ((0, 1.0), (-.10, 1.05), (-.38, .74), (-.70, .36), (-1.0, .07)):
            for i in range(11):
                a = (i + r.uniform(-.25, .25)) * math.tau / 11
                e = k * r.uniform(.84, 1) * raio
                pts.append((math.cos(a) * e, y * fundo, math.sin(a) * e * .86))
        c, t = q.c, lin(topo)
        q.casco(pts, lambda p, n: t if n.y > .7 else c["p0"].lerp(c["p1"], max(0, min(1, 1 + p.y / fundo * 1.1 - .2 * n.x))), .05 * raio)
    def g(q):
        for i in range(7):
            a, k = i * 2.4, q.r.uniform(.25, .85)
            b = Vector((math.cos(a) * k * raio, -fundo * (.80 - .66 * k), math.sin(a) * k * raio * .86))
            d = Vector((math.cos(a) * .5, -1, math.sin(a) * .5 + .35)).normalized()
            u = d.cross(Vector((0, 0, 1))).normalized(); w = d.cross(u)
            R, L = raio * q.r.uniform(.07, .12), raio * q.r.uniform(.35, .62)
            pts = [b + (u * math.cos(j * math.tau / 5) + w * math.sin(j * math.tau / 5)) * R * e + d * L * h for h, e in ((0, .8), (.6, 1)) for j in range(5)] + [b + d * L]
            q.casco([tuple(p) for p in pts], lambda p, n: AZUL[0].lerp(AZUL[1], .5 + .5 * n.y), 0, BRILHO)
    return [peca(f, "centro", semente, reduz=False), peca(g, "gelo", semente, reduz=False)]


def cascata(x, z, larg, alt, giro):
    def f(q):
        for k, (t, tom) in enumerate(((1.0, "8fc4e6"), (.5, "d8f0fa"))):
            bm = bmesh.new()
            ant = None
            for i in range(6):
                y = -alt * i / 5
                l = larg * t * (1 + .25 * i / 5) / 2
                fora = .55 * math.sqrt(i / 5) * larg + .05 * k
                par = [bm.verts.new((s * l, y + .06, fora)) for s in (-1, 1)]
                if ant:
                    bm.faces.new((ant[0], par[0], par[1], ant[1]))
                ant = par
            cor = lin(tom)
            q.junta(bm, lambda p, n: cor * (1 - .35 * -p.y / alt), LISO)
    return [peca(f, "gelo", 3, x, 0, z, giro, reduz=False)]


def casa(l, p):
    """casa clara de telhado vermelho, simples: é vista de longe e do alto"""
    def f(q):
        q.bloco(0, 0, 0, l, 2.4, p, 0, lambda v, n: lin("9a8f78").lerp(lin("d8ccb0"), min(1, max(0, v.y / 2.4))), LISO, .05, .01)
        t0, t1 = lin("7d3a2c"), lin("c4694a")
        for s in (-1, 1):
            q.casco([(x, y + e, z * s) for x in (-l / 2 - .35, l / 2 + .35) for y, z in ((2.15, p / 2 + .45), (3.9, 0)) for e in (0, .28)], lambda v, n: t0.lerp(t1, min(1, max(0, .3 + (v.y - 2.1) / 2.4))), .04, LISO)
        q.bloco(0, 4.02, 0, l + .8, .26, .42, 0, lambda v, n: lin("d9b46a"), LISO, .04, .01)
        q.bloco(0, .5, p / 2, .8, .9, .1, 0, lambda v, n: lin("ffca70"), BRILHO, 0, 0)
        q.bloco(l * .3, 2.6, -p * .22, .6, 1.7, .6, 0, lambda v, n: lin("b3a78e"), LISO, .04, .02)
    return f


def praca(raio, y):
    def f(q):
        cl, es, ou = lin("cfc3a6"), lin("8f8672"), lin("c99a4a")
        q.tubo([((0, 0, 0), raio), ((0, y, 0), raio * .985)], lambda p, n: cl if n.y > .5 else es, LISO, 20)
        for r0, r1, c in ((.80, .86, ou), (.34, .40, ou)):
            bm = bmesh.new()
            a = [[bm.verts.new((math.cos(i * math.tau / 20) * raio * r, y + .03, math.sin(i * math.tau / 20) * raio * r)) for i in range(20)] for r in (r0, r1)]
            for i in range(20):
                o = (i + 1) % 20
                bm.faces.new((a[0][i], a[0][o], a[1][o], a[1][i]))
            q.junta(bm, lambda p, n, c=c: c, LISO)
    return peca(f, "centro", 5, reduz=False)


def luz_do_portal():
    def f(q):
        bm = bmesh.new()
        v = [bm.verts.new((math.cos(a) * 2.0 if y is None else x, (3.3 + math.sin(a) * 1.0) if y is None else y, 0)) for a, x, y in
             [(0, -2.0, 0), (0, 2.0, 0)] + [(math.pi * i / 6, 0, None) for i in range(7)]]
        bm.faces.new(v)
        q.junta(bm, lambda p, n: AZUL[0].lerp(AZUL[1], max(0, 1 - Vector((p.x, p.y - 2.2)).length / 3.2)), BRILHO)
    return f


def pedraluz():
    out = rochedo(15, 13, 11) + [praca(7.2, .35), peca(pb.arco_ruina, "centro", 2, 0, .3, -5.4, 0, 1.25), peca(luz_do_portal(), "gelo", 2, 0, .3, -5.4, 0, 1.25, False)]
    fonte = lambda q: (q.tubo([((0, 0, 0), 1.5), ((0, .5, 0), 1.5)], lambda p, n: lin("5fb4dc") if n.y > .5 else lin("a89c84"), LISO, 10), q.tubo([((0, .4, 0), .3), ((0, 1.5, 0), .5)], lambda p, n: lin("b9ad92"), LISO, 6))
    out.append(peca(fonte, "centro", 4, 0, .35, 0, reduz=False))
    for i, (a, r, f, s) in enumerate(((-28, 10.6, casa(6, 4.6), .85), (18, 10.4, casa(4.4, 3.8), .95), (62, 10.6, casa(6, 4.6), .8), (118, 10.4, casa(4.4, 3.8), .95), (162, 10.8, casa(6, 4.6), .8), (208, 10.6, casa(4.4, 3.8), 1.0), (-58, 11.4, pb.torre, .95), (238, 11.4, pb.torre, .95))):
        t = math.radians(a)
        out.append(peca(f, "jardim", 20 + i, math.cos(t) * r, 0, math.sin(t) * r * .84, 90 - a if f is not pb.torre else 0, s))
    for i, a in enumerate((40, 90, 140, 0, 185)):
        t = math.radians(a)
        out.append(peca(pb.arvore_g, "jardim", 40 + i, math.cos(t) * 12.6, 0, math.sin(t) * 10.6, a, .62))
    return out + cascata(-3.5, 12.4, 2.4, 15, 0) + cascata(12.6, 6.0, 1.7, 13, 55)


def templo():
    out = rochedo(7.5, 9, 23) + [praca(4.4, .3), peca(pb.torre, "jardim", 7, 0, .3, -1.6, 0, 1.25)]
    for i in range(6):
        a = math.tau * (i + .5) / 6
        out.append(peca(pb.coluna, "centro", 50 + i, math.cos(a) * 3.9, .25, math.sin(a) * 3.6, 0, .95))
    out += [peca(pb.arvore_g, "jardim", 61, -5.4, 0, 1.6, 0, .6), peca(pb.arvore_g, "jardim", 62, 5.3, 0, -1.8, 90, .7), peca(casa(4.4, 3.8), "jardim", 63, 4.6, 0, 2.6, -60, .6)]
    return out + cascata(-2.0, 6.0, 1.5, 11, 0)


def cristal():
    out = rochedo(4.6, 7, 37, "8a9a62") + [peca(pb.cristal_g, "centro", 9, 0, 0, 0, 0, 1.5)]
    return out + [peca(pb.arvore_g, "jardim", 71, -2.7, 0, .8, 0, .5), peca(pb.coluna, "centro", 72, 2.7, 0, 1.0, 20, .8), peca(pb.rocha_m, "centro", 73, 1.2, 0, -2.7, 0, .8)]


def aros():
    """três aros dourados, um dentro do outro"""
    def f(q):
        for raio, g, h in ((9.0, 14, 0), (7.9, 62, 40), (6.8, -48, 100)):
            a, b = math.radians(g), math.radians(h)
            eixo = Vector((math.sin(a) * math.cos(b), math.cos(a), math.sin(a) * math.sin(b)))
            u = eixo.cross(Vector((.3, .2, 1))).normalized(); w = eixo.cross(u)
            bm = bmesh.new()
            ant = prim = None
            for i in range(49):
                t = math.tau * i / 48
                d = u * math.cos(t) + w * math.sin(t)
                an = prim if i == 48 else [bm.verts.new(d * (raio + x) + eixo * y) for x, y in ((-.22, 0), (0, .30), (.22, 0), (0, -.30))]
                if ant:
                    for j in range(4):
                        bm.faces.new((ant[j], ant[(j + 1) % 4], an[(j + 1) % 4], an[j]))
                prim = prim or an
                ant = an
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            q.junta(bm, lambda p, n: lin("b9812f").lerp(lin("ffe2a0"), .5 + .5 * n.y), LISO)
    p, n, c = peca(f, "centro", 1, reduz=False)
    c[:, 3] = .30
    return p, n, c


def acender(partes):
    """luz do sol, sombra jogada e canto escuro direto na cor"""
    p, n, c = (np.concatenate([a[i] for a in partes]) for i in range(3))
    bvh = BVHTree.FromPolygons([tuple(v) for v in p], [(i, i + 1, i + 2) for i in range(0, len(p), 3)])
    s = SOL / np.linalg.norm(SOL)
    raios = [Vector((math.cos(i * 2.4) * math.sqrt(1 - z * z), z, math.sin(i * 2.4) * math.sqrt(1 - z * z))) for i, z in ((i, (i + .5) / 14) for i in range(14))]
    brilha = np.abs(c[:, 3] * 8 - .5 - BRILHO) < .3
    cache, saida = {}, np.zeros((len(p), 4))
    for i in range(len(p)):
        if brilha[i]:
            saida[i] = (*c[i, :3], .85)
            continue
        k = tuple(np.round(np.hstack([p[i], n[i]]), 2))
        if k not in cache:
            o, nn = Vector(p[i]), Vector(n[i])
            o = o + nn * .06
            sol = max(0, float(n[i] @ s)) * (bvh.ray_cast(o, Vector(s), 40)[0] is None)
            cima = [d for d in raios if d.dot(nn) > .05]
            ao = sum(bvh.ray_cast(o, d, 5)[0] is None for d in cima) / max(1, len(cima)) if cima else .55
            cache[k] = np.array([.30, .38, .56]) * (.35 + .65 * ao) + np.array([1.02, .92, .74]) * sol
        saida[i] = (*np.clip(c[i, :3] * cache[k] * 1.25, 0, 1), 0)
    return p, n, saida


if __name__ == "__main__":
    lista = [(f.__name__, acender(f())) for f in (pedraluz, templo, cristal)] + [("aros", aros())]
    for nome, (p, _, _) in lista:
        print(nome, "tris", len(p) // 3)
    grava_glb(SAIDA, lista)
    print("gravei", SAIDA, os.path.getsize(SAIDA))
