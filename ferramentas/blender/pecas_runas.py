# Peças que só o mapa da Disputa das Runas usa: as pontes e o que pende da beirada das ilhas.
#   assets/arena3d/runas/pecas_runas.glb
#     ponte_0 a ponte_3 (e _lod1, que só faz sombra) ... na ordem e no tamanho de "metade_pontes" em
#                                                        data/mapas3d/ilhas_runas.json
#     <bioma>_pende ..... capim caído, gelo pendurado ou lava escorrendo
#     <bioma>_raizes .... raízes que descem pela pedra (neve acumulada no gelo)
#     <bioma>_arbusto ... mato que cresce para fora da beirada (não esconde ninguém)
# Uso: python3 ferramentas/blender/pecas_runas.py [arquivo de saída]
# Mesma classe, mesmas cores e mesmo material das pedras e árvores (props_biomas.py): por isso ponte, pedra e
# tronco parecem do mesmo lugar. O entalhe é um sulco escuro desenhado em cima da madeira.
# Ponte: x = por onde se anda, z = de um lado ao outro, y = 0 no chão. Pende e raízes: z = para fora da ilha.
import json, math, os, sys
import bpy  # precisa vir antes do bmesh
import bmesh
import numpy as np
from mathutils import Vector
import props_biomas as pb
from props_biomas import Peca, malha, leve, lin, grava_glb, MADEIRA, LISO, FOLHA, BRILHO

SAIDA = sys.argv[1] if len(sys.argv) > 1 else pb.R + "/assets/arena3d/runas/pecas_runas.glb"
PONTES = json.load(open(pb.R + "/data/mapas3d/ilhas_runas.json"))["metade_pontes"]
ESCURA, CLARA, SULCO = lin("4d3e30"), lin("b0946a"), lin("2a2018")
CORDA = (lin("6b5638"), lin("b89b68"))
SINAIS = [   # sinais inventados para o jogo, traços em uma caixa de -0,5 a 0,5
    [[(0, -.5), (.45, -.2), (0, .1), (-.45, -.2), (0, -.5)], [(0, .1), (0, .5)]],
    [[(-.5, -.1), (0, -.5), (.5, -.1)], [(-.5, .3), (0, -.1), (.5, .3)]],
    [[(-.4, -.5), (-.4, .2), (0, .5), (.4, .2), (.4, -.5)], [(0, -.4), (0, .1)]],
    [[(0, -.5), (.45, 0), (0, .5), (-.45, 0), (0, -.5)], [(0, -.12), (0, .12)]],
]


def madeira(tom=1.0, y0=-.3, y1=.05):
    """topo gasto, quina clara e lado escuro: o mesmo jeito de pintar das pedras"""
    def f(p, n):
        q = ESCURA.lerp(CLARA, .55 + .1 * -n.x) if n.y > .95 else CLARA * 1.12 if n.y > .3 else ESCURA.lerp(CLARA, .30 * max(0, min(1, (p.y - y0) / (y1 - y0))))
        return q * tom
    return f


def tabua(q, x, z, l, comp, topo, giro, tom):
    """tábua lascada: cada canto num lugar, sem o fundo que ninguém vê"""
    r, pts = q.r, []
    for sx in (-1, 1):
        for sz in (-1, 1):
            a, b = sx * l / 2 * r.uniform(.86, 1), sz * comp / 2 + r.uniform(-.05, .05)
            px, pz = x + a * math.cos(giro) - b * math.sin(giro), z + a * math.sin(giro) + b * math.cos(giro)
            t = topo + r.uniform(-.014, .014)
            pts += [(px, t, pz), (px, t - .15, pz)]
    q.casco(pts, madeira(tom), .035, MADEIRA)


def corda(q, pontos, raio, lados=5):
    q.tubo([(p, raio) for p in pontos], lambda p, n: CORDA[0].lerp(CORDA[1], .35 + .65 * max(0, n.y)), LISO, lados, False)


def anel_de_corda(q, c, raio, voltas, passo=.075):
    for k in range(voltas):
        y = c[1] + k * passo
        q.tubo([((c[0], y, c[2]), raio), ((c[0], y + passo * .5, c[2]), raio + .035), ((c[0], y + passo, c[2]), raio)],
               lambda p, n: CORDA[0].lerp(CORDA[1], .5 + .5 * n.y), LISO, 8, False)


def sulco(q, tracos, centro, eixo_u, eixo_v, n, larg, funda=True):
    """entalhe: fita escura colada na face, com um fio claro na quina que pega o sol"""
    o, u, v, n = Vector(centro), Vector(eixo_u), Vector(eixo_v), Vector(n)
    for cor, grosso, sobe in ((CLARA * 1.35, larg * 1.45, .004), (SULCO, larg, .010)) if funda else ((ESCURA * .75, larg, .006),):
        for t in tracos:
            for a, b in zip(t, t[1:]):
                a, b = Vector(a), Vector(b)
                d = (b - a).normalized()
                s = Vector((-d.y, d.x)) * grosso / 2
                a, b = a - d * grosso * .35, b + d * grosso * .35
                desvio = Vector((.012, .012)) if grosso > larg else Vector((0, 0))
                bm = bmesh.new()
                f = bm.faces.new([bm.verts.new(o + u * (p.x + desvio.x) + v * (p.y + desvio.y) + n * sobe) for p in (a + s, b + s, b - s, a - s)])
                f.normal_update()
                if f.normal.dot(n) < 0:
                    f.normal_flip()
                q.junta(bm, lambda p, _n, c=cor: c, LISO)


def mourao(q, x, z, semente):
    """poste de tronco lascado, com um sinal entalhado de cada lado e a corda amarrada em volta"""
    r = q.r
    lados, pts = 4, []
    for y, k in ((-1.1, .25), (0, .35), (.98, .33), (1.20, .20)):
        for i in range(lados):
            a = (i + .5) * math.tau / lados
            pts.append((x + math.cos(a) * k * r.uniform(.98, 1.02), y + (r.uniform(-.06, .06) if y > 1 else 0), z + math.sin(a) * k * r.uniform(.98, 1.02)))
    q.casco(pts, lambda p, n: (CLARA * 1.1 if n.y > .3 else ESCURA.lerp(CLARA, max(0, min(1, .12 + .55 * p.y)))), .035, MADEIRA)
    for k in range(4):       # um sinal em cada face
        a = k * math.pi / 2
        n, u = Vector((math.sin(a), 0, math.cos(a))), Vector((math.cos(a), 0, -math.sin(a)))
        sulco(q, [[(b * .26, d * .36) for b, d in t] for t in SINAIS[(semente + k) % 4]], Vector((x, .34, z)) + n * .249, u, (0, -1, 0), n, .05)
    anel_de_corda(q, (x, .70, z), .30, 3)


def ponte(comp, larg, semente):
    q = Peca("jardim", semente)
    r = q.r
    # troncos de baixo: aparecem nas frestas e na ponta
    n = max(2, round(larg / 2.6))
    for k in range(n + 1):
        z = -larg / 2 + .32 + (larg - .64) * k / n
        q.tubo([((-comp / 2 + .05, -.30, z), .17), ((0, -.34, z), .19), ((comp / 2 - .05, -.30, z), .17)], lambda p, m: ESCURA * (.6 + .3 * max(0, m.y)), MADEIRA, 6)
    # fileiras de tábuas com emendas desencontradas
    soleira = .52
    util = comp - soleira * 2
    fil = max(3, round(util / .50))
    cortes = np.cumsum([0] + [r.uniform(.75, 1.25) for _ in range(fil)])
    cortes = cortes / cortes[-1] * util - util / 2
    for a, b in zip(cortes, cortes[1:]):
        z, fim = -larg / 2 - r.uniform(.02, .20), larg / 2 + r.uniform(.02, .20)
        while fim - z > .3:
            l = r.uniform(2.3, 3.9)
            if fim - z - l < 1.3:
                l = fim - z
                if l > 4.6:
                    l /= 2
            tabua(q, (a + b) / 2, z + l / 2, b - a - .035, l - .03, r.uniform(.035, .060), r.uniform(-.012, .012), r.uniform(.74, 1.12))
            # pinos de madeira nas pontas e rachadura que entra pela tábua
            meio, y = (a + b) / 2, .071
            for zz in (z + .16, z + l - .16):
                sulco(q, [[(-.02, 0), (.02, 0)]], (meio, y, zz), (1, 0, 0), (0, 0, 1), (0, 1, 0), .055, False)
            if r.random() < .55:
                s, x0, c = r.choice((-1, 1)), meio + r.uniform(-.1, .1), r.uniform(.35, .8)
                o = z + l / 2 - s * (l / 2 - .06)
                sulco(q, [[(0, 0), (r.uniform(-.03, .03), c * .5), (r.uniform(-.05, .05), c)]], (x0, y, o), (1, 0, 0), (0, 0, s), (0, 1, 0), .022, False)
            z += l
    # soleira: tronco lavrado nas duas pontas, com um sinal grande entalhado no meio de cada peça
    pecas = max(1, round(larg / 3.7))
    for s in (-1, 1):
        for k in range(pecas):
            l = larg / pecas
            z = -larg / 2 + l * (k + .5)
            q.bloco(s * (comp - soleira) / 2, -.30, z, soleira, .385, l - .04, r.uniform(-.008, .008), madeira(r.uniform(.92, 1.05)), MADEIRA, .06, .03)
            for d, t in ((0, SINAIS[(k + (s > 0)) % 4]), (-l * .27, None), (l * .27, None)):
                tr = [[(a * .40, b * .40) for a, b in x] for x in t] if t else [[(-.05, -.15), (-.05, .15)], [(.07, -.15), (.07, .15)]]
                sulco(q, tr, (s * (comp - soleira) / 2, .086, z + d), (0, 0, 1), (1, 0, 0), (0, 1, 0), .055 if t else .04)
    # mourões e corda frouxa dos dois lados, do lado de fora do caminho
    vaos = max(1, round(comp / 4.4))
    for s in (-1, 1):
        z = s * (larg / 2 + .34)
        xs = [-comp / 2 + .30 + (comp - .60) * k / vaos for k in range(vaos + 1)]
        for k, x in enumerate(xs):
            mourao(q, x, z, k + (s > 0))
        for a, b in zip(xs, xs[1:]):
            for y, cai in ((.80, .20), (.36, .10)):
                corda(q, [(a + (b - a) * t, y - cai * 4 * t * (1 - t) + r.uniform(-.01, .01), z) for t in np.linspace(0, 1, 7)], .045)
            for t in (.25, .5, .75):    # amarras verticais até a tábua
                x = a + (b - a) * t
                corda(q, [(x, .80 - .20 * 4 * t * (1 - t), z), (x + .03, .3, z), (x, -.05, z - s * .22)], .028, 4)
    return q


def sombra_da_ponte(comp, larg):
    q = Peca("jardim", 1)
    c = madeira(.9)
    q.bloco(0, -.2, 0, comp, .22, larg + .2, 0, c, MADEIRA, 0, 0)
    for sx in (-1, 1):
        for sz in (-1, 1):
            q.bloco(sx * (comp / 2 - .30), 0, sz * (larg / 2 + .34), .42, 1.1, .42, 0, c, MADEIRA, 0, 0)
    for s in (-1, 1):
        q.bloco(0, .60, s * (larg / 2 + .34), comp - .8, .08, .08, 0, c, MADEIRA, 0, 0)
    return q


def pende(q):
    c, r = q.c, q.r
    if q.bioma == "gelo":
        for i in range(6):
            x, h = -.75 + i * .3 + r.uniform(-.06, .06), r.uniform(.35, 1.0)
            q.tubo([((x, -.12, .52), r.uniform(.09, .15)), ((x, -.12 - h * .5, .60), .07), ((x, -.12 - h, .60), .01)], lambda p, n: c["c1"].lerp(c["c0"], max(0, min(1, -p.y))), LISO, 5)
    elif q.bioma == "lava":     # lava que escorre da borda e esfria
        for x, l, h in ((-.12, .17, 1.7), (.26, .11, 1.0), (-.40, .08, .7)):
            bm, ant = bmesh.new(), None
            for y, z, k in ((.02, .0, 1), (-.10, .45, 1.1), (-.45, .82, .9), (-h * .6, .86, .8), (-h, .84, .35)):
                par = [bm.verts.new((x + s * l * k + r.uniform(-.03, .03), y + .02, z + .05)) for s in (-1, 1)]
                if ant:
                    bm.faces.new((ant[0], par[0], par[1], ant[1]))
                ant = par
            q.junta(bm, lambda p, n, h=h: lin("e8742a").lerp(lin("8a1f10"), max(0, min(1, -p.y / h))), BRILHO)
    else:
        for i in range(26):     # lâminas longas que saem do chão e dobram para baixo
            x, k = r.uniform(-.95, .95), r.uniform(.7, 1.25)
            o = Vector((x, .02, r.uniform(-.05, .30)))
            meio = o + Vector((r.uniform(-.1, .1), .14 * k, .42 * k))
            fim = meio + Vector((r.uniform(-.12, .12), -.62 * k, .22 * k))
            a, b = c["f0"] * r.uniform(.85, 1.1), c["f1"] * r.uniform(.85, 1.1)
            q.folha(o, meio, fim, Vector((r.uniform(.055, .09), 0, 0)), Vector((0, .7, .7)), a, b, Vector((0, .85, .5)).normalized())


def raizes(q):
    c, r = q.c, q.r
    if q.bioma == "gelo":       # neve acumulada na quina
        for x, l in ((-.7, 1.1), (.3, 1.4), (1.1, .8)):
            q.rocha(x, .45, l, .8, .34, -.24, lambda p, n: c["p1"].lerp(c["topo"], .4 + .6 * max(0, n.y)) * 1.1, 7, .55, .06)
        return
    escura, clara = (lin("4b4030"), lin("93815c")) if q.bioma != "lava" else (c["t0"], c["t1"])
    casca = lambda p, n: escura.lerp(clara, max(0, min(1, .35 + .5 * max(0, n.y) + .15 * p.y)))
    for x, h, g, vai in ((-.55, 1.9, .13, -.25), (.05, 2.6, .17, .15), (.6, 1.5, .10, .35)):
        q.tubo([((x * .4, -.06, -.42), g * .5), ((x * .7, .10, .15), g), ((x, -.05, .72), g * .95), ((x + vai * .4, -h * .45, .92), g * .7),
                ((x + vai, -h * .75, .84), g * .45), ((x + vai * 1.3, -h, .95), g * .12)], casca, MADEIRA, 6)


def arbusto(q):
    """mato fofo que cresce para fora da beirada: duas bolotas baixas, menos na lava, onde sobram gravetos"""
    c, r = q.c, q.r
    if q.bioma in ("lava", "gelo"):
        for i in range(7):
            a = i * 2.4
            d = Vector((math.cos(a) * .5, .9, math.sin(a) * .5))
            q.tubo([((0, -.1, 0), .07), (tuple(d * .55), .05), (tuple(d * r.uniform(.9, 1.25) + Vector((0, .1, 0))), .01)], q.grad(c["t0"], c["t1"], 0, 1), MADEIRA, 4)
        if q.bioma == "gelo":
            q.copa((0, .25, 0), .7, .5, 1)
        return
    for x, y, z, k in ((-.45, .18, .05, .80), (.48, .24, -.05, .74)):
        q.copa((x, y, z), k, .62, 1)


if __name__ == "__main__":
    lista = []
    for i, p in enumerate(PONTES):
        comp, larg = (p[2], p[3]) if p[4] == "x" else (p[3], p[2])
        lista += [(f"ponte_{i}", malha(ponte(comp, larg, 40 + i))), (f"ponte_{i}_lod1", malha(sombra_da_ponte(comp, larg)))]
    for b in ("jardim", "gelo", "deserto", "lava"):
        for f in (pende, raizes, arbusto):
            q = Peca(b, 90)
            f(q)
            lista.append((f"{b}_{f.__name__}", malha(q)))
    for nome, (p, _, _) in lista:
        print(f"{nome:18s} {len(p) // 3} triângulos")
    grava_glb(SAIDA, lista)
    print("gravei", SAIDA, os.path.getsize(SAIDA))
