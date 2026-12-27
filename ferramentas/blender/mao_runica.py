# Mão do Primeiro Ascendente: o ponto de captura da Disputa das Runas. Um braço de pedra rasga o chão, com a algema
# partida no pulso e os dedos em concha em volta da esfera de luz (a esfera e o símbolo são de arena3d/runas_3d.gd).
#   assets/arena3d/runas/mao_runica.glb   nó "mao" e a versão leve "mao_lod1", que só faz sombra
# Uso: python3 ferramentas/blender/mao_runica.py [arquivo de saída]     (pip install bpy scikit-image)
# A mão é esculpida como volume (cápsulas e elipses fundidas), cortada por rachaduras e depois lascada em facetas.
#   cor = pedra já com sombra; alfa = 1 nas rachaduras que acendem, 0,5 no bronze, 0 no resto.
# Quem acende na cor do dono é shaders/mao_runica.gdshader. Medidas em metros: y para cima, z para a câmera.
# ONDE MUDAR: dedos em DEDOS, inclinação em TOMBO, lascas do chão em lascas(), detalhe em TRIANGULOS.
import math, os, random, sys
import bpy, bmesh
import numpy as np
from mathutils import Vector, Euler
from mathutils.bvhtree import BVHTree
from scipy.ndimage import map_coordinates
from scipy.spatial import cKDTree
from skimage.measure import marching_cubes
from props_biomas import Peca, malha, lin, grava_glb, LISO, PEDRA

R = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
SAIDA = sys.argv[1] if len(sys.argv) > 1 else R + "/assets/arena3d/runas/mao_runica.glb"
TRIANGULOS = (4400, 900)
PASSO = .028
TAMANHO = 1.14                       # a peça inteira, já pronta
PULSO = np.array([0, 1.50, -.05])
TOMBO = math.radians(-37)          # a palma olha para cima e para a câmera
# raiz (x, y, z), leque em graus, comprimento, grossura, curva de cada junta em graus (para a palma)
DEDOS = [((-.52, 1.04, -.02), 21, 1.00, .150, (8, 30, 40)), ((-.18, 1.17, -.05), 7, 1.30, .172, (2, 24, 40)),
         ((.18, 1.17, -.05), -5, 1.24, .172, (4, 28, 36)), ((.51, 1.06, -.02), -18, 1.10, .160, (8, 30, 34))]
ESCURA, CLARA, QUENTE = lin("4a4654"), lin("b9b2a8"), lin("e2dccf")
BRONZE = (lin("2f2620"), lin("a8895c"))
TERRA = (lin("4a3e44"), lin("a8968f"))


def mundo(p):
    c, s = math.cos(TOMBO), math.sin(TOMBO)
    return np.array([p[0], p[1] * c - p[2] * s, p[1] * s + p[2] * c]) + PULSO


# ---------------------------------------------------------------- volume
def capsula(P, a, b, ra, rb, achata=1.0):
    """distância até um cone de ponta redonda; achata < 1 deixa mais fino em z"""
    a, b = np.array(a, float), np.array(b, float)
    d = b - a
    t = np.clip(((P - a) @ d) / (d @ d), 0, 1)
    v = P - a - t[..., None] * d
    v = v * [1, 1, 1 / achata]
    return np.linalg.norm(v, axis=-1) - (ra + (rb - ra) * t)


def elipse(P, c, r):
    r = np.array(r, float)
    k = np.linalg.norm((P - c) / r, axis=-1)
    return (k - 1) * r.min()


def funde(a, b, k):
    h = np.clip(.5 + .5 * (b - a) / k, 0, 1)
    return b * (1 - h) + a * h - k * h * (1 - h)


def ossos_do_dedo(raiz, leque, comp, grosso, curva):
    p, ang, saida = np.array(raiz, float), 0, []
    lado = math.radians(leque)
    for k, (fr, c) in enumerate(zip((.46, .31, .23), curva)):
        ang += math.radians(c)
        d = np.array([-math.sin(lado) * math.cos(ang), math.cos(lado) * math.cos(ang), math.sin(ang)])
        q = p + d * comp * fr
        saida.append((p, q, grosso * (1 - .11 * k), grosso * (1 - .11 * (k + 1))))
        p = q
    return saida


def polegar():
    a, b, c, d = np.array([.42, .28, .10]), np.array([.84, .62, .30]), np.array([1.10, 1.00, .44]), np.array([1.12, 1.38, .60])
    return [(a, b, .25, .215), (b, c, .20, .185), (c, d, .18, .125)]


def esculpir():
    eixos = [np.arange(a, b, PASSO) for a, b in ((-1.35, 1.45), (-.35, 4.35), (-2.05, 1.25))]
    G = np.stack(np.meshgrid(*eixos, indexing="ij"), -1).astype(np.float32)
    W = G - PULSO                               # espaço da mão: desfaz o tombo
    c, s = math.cos(-TOMBO), math.sin(-TOMBO)
    H = np.stack([W[..., 0], W[..., 1] * c - W[..., 2] * s, W[..., 1] * s + W[..., 2] * c], -1)
    # antebraço, mais largo embaixo, com os dois tendões do pulso
    v = capsula(G, (.06, -.6, .22), (0, 1.52, -.05), .66, .43, .82)
    for x in (-.12, .10):
        v = funde(v, capsula(G, (x * 1.6, .35, .60), (x, 1.62, .27), .10, .07), .10)
    # palma: base, montes e o osso de cada dedo por trás
    v = funde(v, elipse(H, (0, .62, -.06), (.66, .72, .27)), .22)
    v = funde(v, elipse(H, (.36, .42, .13), (.33, .46, .27)), .12)
    v = funde(v, elipse(H, (-.38, .46, .10), (.27, .50, .24)), .12)
    for raiz, *_ in DEDOS:
        v = funde(v, capsula(H, (raiz[0] * .55, .25, -.14), (raiz[0], raiz[1], -.06), .17, .19), .10)
        v = funde(v, elipse(H, (raiz[0] * .98, raiz[1] - .06, .07), (.17, .15, .15)), .08)
    v = -funde(-v, elipse(H, (0, .72, .46), (.36, .38, .25)), .14)      # concha da palma
    for x0, y0, x1, y1 in ((-.52, .92, .30, .98), (-.50, .72, .22, .62)):    # linhas da mão
        v = -funde(-v, capsula(H, (x0, y0, .20), (x1, y1, .16), .035, .03), .04)
    dedos = None
    for conj in [ossos_do_dedo(*d) for d in DEDOS] + [polegar()]:
        um = None
        for k, (a, b, ra, rb) in enumerate(conj):
            o = capsula(H, a, b, ra, rb)
            um = o if um is None else funde(um, o, .05)
            if k:                               # nó do dedo por trás e a dobra na frente
                um = funde(um, elipse(H, a + np.array([0, 0, -.05]), (ra * 1.06, ra * .8, ra * 1.0)), .05)
                n = np.array([0, -(b - a)[2], (b - a)[1]]); n = n / (np.linalg.norm(n) + 1e-6)
                q = a + n * ra * 1.05
                um = -funde(-um, capsula(H, q - [ra, 0, 0], q + [ra, 0, 0], .028, .028), .03)
        dedos = um if dedos is None else np.minimum(dedos, um)
    v = funde(v, dedos, .07)
    # pontas quebradas: o tempo levou um pedaço do mindinho e do indicador
    for i, corte, n in ((0, .80, (-.5, .8, .2)), (3, .93, (.6, .7, -.2))):
        a, b = ossos_do_dedo(*DEDOS[i])[-1][:2]
        n = np.array(n) / np.linalg.norm(n)
        q = a + (b - a) * corte
        fora = (H - q) @ n
        perto = np.linalg.norm(H - q, axis=-1) - .30
        v = np.maximum(v, np.minimum(fora, -perto))
    # pele de pedra: cada golpe de cinzel deixa uma concha rasa, e as beiras delas viram quina
    perto = np.abs(v) < .16
    sorte = np.random.default_rng(5)
    golpes = sorte.uniform([-1.4, -.4, -1.8], [1.5, 4.4, 1.3], (1100, 3))
    d, _ = cKDTree(golpes).query(G[perto])
    v[perto] += .014 - np.minimum(d, .30) ** 2 * .28
    return v, eixos


# ---------------------------------------------------------------- rachaduras: cavam a pedra e guardam onde está a luz
def linha_torta(pontos, r, solta=.05):
    saida = [np.array(pontos[0], float)]
    for a, b in zip(pontos, pontos[1:]):
        a, b = np.array(a, float), np.array(b, float)
        n = max(2, int(np.linalg.norm(b - a) / .14))
        for i in range(1, n + 1):
            p = a + (b - a) * i / n
            saida.append(p + (np.array([r.uniform(-solta, solta) for _ in range(3)]) if i < n else 0))
    return saida


def rachaduras(r):
    m = lambda x, y, z=.0: mundo((x, y, z))
    sobe = [
        [(.10, .02, .95), (.02, .50, .85), (.12, 1.02, .70), m(.02, .10, .40), m(-.06, .42, .40), m(.02, .72, .30)],
        [m(.02, .72, .30), m(-.14, .92, .34), m(-.19, 1.20, .30), m(-.27, 1.62, .34)],
        [m(.02, .72, .30), m(.17, .95, .34), m(.20, 1.36, .30)],
        [m(-.06, .42, .40), m(.30, .50, .50), m(.62, .60, .60), m(.82, .82, .62)],
        [m(-.06, .42, .40), m(-.32, .60, .44), m(-.50, .95, .36)],
        [(.10, .72, .75), (.34, .50, .75), (.44, .12, .75)],
    ]
    return [linha_torta(c, r) for c in sobe]


def cavar(v, eixos, linhas, prof=.055):
    """cada rachadura gruda na superfície e vira um sulco"""
    grad = np.gradient(v, PASSO)
    ori = np.array([e[0] for e in eixos])

    def le(campo, p):
        return float(map_coordinates(campo, ((p - ori) / PASSO)[:, None], order=1, mode="nearest")[0])
    presas = []
    for linha in linhas:
        nova = []
        for p in linha:
            p = p.copy()
            for _ in range(12):
                g = np.array([le(c, p) for c in grad])
                p -= g / (np.linalg.norm(g) + 1e-6) * le(v, p) * .8
            nova.append(p)
        presas.append(nova)
    G = np.stack(np.meshgrid(*eixos, indexing="ij"), -1).astype(np.float32)
    for linha in presas:
        for i, (a, b) in enumerate(zip(linha, linha[1:])):
            if np.linalg.norm(b - a) < 1e-3:
                continue
            fino = prof * (1 - .55 * i / len(linha))
            cx = [slice(max(0, int((min(a[k], b[k]) - .2 - ori[k]) / PASSO)), int((max(a[k], b[k]) + .2 - ori[k]) / PASSO) + 1) for k in range(3)]
            cx = tuple(cx)
            v[cx] = np.maximum(v[cx], -capsula(G[cx], a, b, fino, fino))
    return v, presas


# ---------------------------------------------------------------- facetas e pintura
def facetar(vert, faces, alvo):
    me = bpy.data.meshes.new("mao")
    me.from_pydata(vert.tolist(), [], faces.tolist())
    o = bpy.data.objects.new("mao", me)
    bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o
    m = o.modifiers.new("d", "DECIMATE")
    m.ratio = min(1, alvo / len(faces))
    dg = bpy.context.evaluated_depsgraph_get()
    bm = bmesh.new()
    bm.from_mesh(o.evaluated_get(dg).to_mesh())
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.normal_update()
    return bm


def dist_linhas(p, linhas):
    melhor = 9.0
    for l in linhas:
        a, b = np.array(l[:-1]), np.array(l[1:])
        d = b - a
        t = np.clip(((p - a) * d).sum(1) / ((d * d).sum(1) + 1e-9), 0, 1)
        melhor = min(melhor, float(np.linalg.norm(p - a - t[:, None] * d, axis=1).min()))
    return melhor


def pintar_mao(bm, v, eixos, linhas, r, alto_m=3.2):
    ori = np.array([e[0] for e in eixos])
    le = lambda p: float(map_coordinates(v, ((np.array(p) - ori) / PASSO)[:, None], order=1, mode="nearest")[0])
    canto = {}
    for x in bm.verts:
        n = x.normal
        fecha = np.mean([min(1, max(0, le(x.co + n * h) / h)) for h in (.06, .14, .28, .5)])      # canto fechado = escuro
        quina = min(1, max(0, (le(x.co - n * .07) + .066) / .030))                                # quina fina = clara
        canto[x.index] = (fecha, quina, dist_linhas(np.array(x.co), linhas))
    pos, nor, cor = [], [], []
    for f in bm.faces:
        tom = r.uniform(-.06, .06)
        n = f.normal
        for x in f.verts:
            fecha, quina, racha = canto[x.index]
            alto = min(1, max(0, (x.co.y - .1) / alto_m))
            c = ESCURA.lerp(CLARA, .10 + .34 * alto + .40 * max(0, n.y * .75 + n.z * .35) + .10 * -n.x)
            c = c.lerp(QUENTE, .45 * quina)
            c = c * (.38 + .66 * fecha) * (1 + tom)
            if racha < .10:
                c = c * (.35 + 5.0 * racha)
            pos.append(tuple(x.co)); nor.append(tuple(n)); cor.append((*c, max(0, .40 * (1 - racha / .22)) if racha < .22 else 0))
    return pos, nor, cor


def fitas(bm, linhas, grossa=1.0):
    """o traço que acende: tira fina no fundo de cada sulco"""
    bvh = BVHTree.FromBMesh(bm)
    pos, nor, cor = [], [], []
    for linha in linhas:
        fino = [Vector(a).lerp(Vector(b), k / 3) for a, b in zip(linha, linha[1:]) for k in range(3)] + [Vector(linha[-1])]
        ant = None
        for i, p in enumerate(fino):
            q, n, _, _ = bvh.find_nearest(p)
            if q is None:
                continue
            d = fino[min(i + 1, len(fino) - 1)] - fino[max(0, i - 1)]
            if d.length < 1e-5:
                continue
            fora = Vector((0, .75, .66))
            n = (n + fora).normalized()
            lado = d.cross(n).normalized() * (.036 - .021 * i / len(fino)) * grossa
            par = (q + n * .030 - lado, q + n * .030 + lado)
            if ant and (par[0] - ant[0]).length < .3:
                for t in ((ant[0], ant[1], par[1]), (ant[0], par[1], par[0])):
                    if (t[1] - t[0]).cross(t[2] - t[0]).dot(n) < 0:
                        t = (t[0], t[2], t[1])
                    for x in t:
                        pos.append(tuple(x)); nor.append(tuple(n)); cor.append((1, 1, 1, 1))
            ant = par
    return pos, nor, cor


# ---------------------------------------------------------------- bronze e chão
def bronze(y0, y1):
    return lambda p, n: BRONZE[0].lerp(BRONZE[1], max(0, min(1, .18 + .35 * (p.y - y0) / (y1 - y0) + .42 * max(0, n.y) + .22 * max(0, n.z))))


def elo(q, c, d, gira, pinta, comp=.17, larg=.105, grosso=.040):
    c, d = Vector(c), Vector(d).normalized()
    u = d.cross(Vector((0, 0, 1)) if abs(d.z) < .8 else Vector((1, 0, 0))).normalized()
    w = d.cross(u)
    u = u * math.cos(gira) + w * math.sin(gira)
    pts = []
    for k in range(11):
        a = k * math.tau / 10
        pts.append((tuple(c + u * math.cos(a) * larg + d * (math.sin(a) * larg + math.copysign(comp - larg, math.sin(a)) * (abs(math.sin(a)) > .2))), grosso))
    q.tubo(pts, pinta, LISO, 5, False)


def corrente(q, pontos, pinta):
    P = [Vector(p) for p in pontos]
    comp = [0]
    for a, b in zip(P, P[1:]):
        comp.append(comp[-1] + (b - a).length)
    n = int(comp[-1] / .235)
    for i in range(n):
        s = (i + .5) * comp[-1] / n
        k = max(j for j in range(len(P) - 1) if comp[j] <= s)
        d = P[k + 1] - P[k]
        elo(q, P[k] + d * ((s - comp[k]) / d.length), d, (i % 2) * math.pi / 2 + .25, pinta)


def algema(q, leve=False):
    """aro largo com beira, rebites e um rasgo onde partiu, torto no pulso"""
    m = Euler((math.radians(-7), 0, math.radians(8))).to_matrix()
    base, br = Vector((.02, 1.22, .03)), bronze(.95, 1.55)
    lugar = lambda a, raio, y: base + m @ Vector((math.cos(a) * raio * 1.04, y, math.sin(a) * raio * .92))
    n, falta = 26, 2                        # o rasgo fica à direita, de frente para a câmera
    for i in range(n - falta):
        a0, a1 = [math.radians(62) + math.tau * (i + k) / n for k in (0, 1.02)]
        rasgo = [.05 if i in (0, n - falta - 1) else 0, 0]
        q.casco([tuple(lugar(a, raio, y)) for a in (a0, a1) for raio in (.50, .60) for y in (-.17 + rasgo[0], .17 - rasgo[0])], br, 0 if leve else .012, LISO)
        if leve:
            continue
        for y in (-.17, .17):
            q.casco([tuple(lugar(a, raio, y + e)) for a in (a0, a1) for raio in (.52, .645) for e in (-.045, .045)], br, .012, LISO)
        if i % 4 == 2:
            p = lugar((a0 + a1) / 2, .61, 0)
            f = (p - base).normalized()
            q.casco([tuple(p + f * h + Vector((math.cos(t), math.sin(t), 0)).cross(f).normalized() * rr) for t in np.arange(0, math.pi * 2, math.pi / 3) for h, rr in ((-.02, .055), (.045, .035))], br, 0, LISO)
    if leve:
        return
    # argolas dos dois lados, com a corrente que arrebentou caindo até o chão
    for lado, pts in ((math.radians(172), [(-.80, 1.12, .12), (-.90, .78, .22), (-.98, .42, .40), (-1.10, .14, .72), (-1.38, .07, 1.08), (-1.36, .07, 1.42)]),
                      (math.radians(8), [(.82, 1.20, .16), (.93, .86, .26), (1.02, .52, .42)])):
        elo(q, lugar(lado, .69, 0), (0, 1, 0), math.pi / 2, br, .15, .13, .05)
        corrente(q, pts, bronze(-.1, 1.3))
    elo(q, (1.44, .07, 1.18), (1, 0, .5), 1.4, bronze(-.1, .4))       # os que caíram longe
    elo(q, (1.22, .07, 1.42), (.3, 0, 1), 1.5, bronze(-.1, .4))


def lasca(q, ang, longe, alt, larg, deita, tom=1.0, chanfro=.035):
    """placa do chão arrancada: base grossa, ponta torta, caída para fora"""
    r = q.r
    e, l = Vector((math.cos(ang), 0, math.sin(ang))), Vector((-math.sin(ang), 0, math.cos(ang)))
    sobe = (Vector((0, 1, 0)) * math.cos(deita) + e * math.sin(deita)).normalized()
    grossa = sobe.cross(l)
    o, pts = e * longe - sobe * .25, []
    for h, lw, gw in ((0, 1.0, .95), (.45, .92, .80), (.80, .55, .45)):
        for s in (-1, 1):
            for g in (-1, 1):
                pts.append(o + sobe * (alt + .25) * h + l * s * larg * .5 * lw * r.uniform(.82, 1.1) + grossa * g * larg * .30 * gw * r.uniform(.8, 1.1))
    pts.append(o + sobe * (alt + .25) + l * larg * r.uniform(-.28, .28))
    a, b = TERRA
    q.casco([tuple(p) for p in pts], lambda p, n: a.lerp(b, max(0, min(1, .10 + .42 * p.y / 1.3 + .42 * max(0, n.y) + .10 * -n.x))) * tom, chanfro, PEDRA)


def lascas(q, leve=False):
    r = q.r
    # ângulo (0 = direita, 90 = câmera), distância, altura, largura, quanto deita
    for a, d, h, l, t in ((-152, .95, 1.45, .74, 32), (-28, .95, 1.55, .78, 34), (-95, .90, 1.15, .85, 26), (172, 1.10, .85, .66, 46), (12, 1.12, .95, .64, 48),
                          (143, 1.15, .72, .72, 44), (52, 1.05, .70, .74, 40), (95, 1.02, .50, .80, 38), (-62, 1.15, .90, .55, 40), (-122, 1.20, .80, .52, 42)):
        lasca(q, math.radians(a + r.uniform(-4, 4)), d, h, l, math.radians(t), r.uniform(.88, 1.10), 0 if leve else .035)
    if leve:
        return
    for i in range(16):                      # pedaços soltos
        a, d, s = r.uniform(0, math.tau), r.uniform(1.65, 2.35), r.uniform(.14, .34)
        q.rocha(math.cos(a) * d, math.sin(a) * d, s * 1.2, s, s * .8, -.03, lambda p, n: TERRA[0].lerp(TERRA[1], .25 + .6 * max(0, n.y)), 6, .6, .03)


def rasgo(r):
    """o buraco: mancha escura com pontas, rente ao chão, que some para fora (o alfa negativo não existe: vai na cor)"""
    pos, nor, cor, n = [], [], [], 44
    raios = [(1.85 if i % 4 == 0 else 1.40) * r.uniform(.82, 1.14) if i % 2 == 0 else r.uniform(1.0, 1.25) for i in range(n)]
    pt = lambda i, k: (math.cos(i % n * math.tau / n) * raios[i % n] * k, .045, math.sin(i % n * math.tau / n) * raios[i % n] * k)
    escuro = lin("56414a")
    for i in range(n):
        for t in (((0, .045, 0), pt(i + 1, 1), pt(i, 1)),):
            for p in t:
                pos.append(p); nor.append((0, 1, 0)); cor.append((*escuro, 0))
    return pos, nor, cor


def montar():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    r = random.Random(7)
    v, eixos = esculpir()
    v, linhas = cavar(v, eixos, rachaduras(r))
    vert, faces, _, _ = marching_cubes(v, 0, spacing=(PASSO,) * 3)
    vert += [e[0] for e in eixos]
    metal, pedra = [], []
    for leve in (False, True):
        q = Peca("centro", 7)
        algema(q, leve)
        metal.append(malha(q))
        q = Peca("centro", 9)
        lascas(q, leve)
        pedra.append(malha(q))
    saida = []
    for nivel, alvo in enumerate(TRIANGULOS):
        bm = facetar(vert, faces[:, ::-1], alvo)
        if sum(f.normal.dot(f.calc_center_median() - Vector((0, f.calc_center_median().y, 0))) for f in bm.faces) < 0:
            bmesh.ops.reverse_faces(bm, faces=bm.faces)
            bm.normal_update()
        partes = [pintar_mao(bm, v, eixos, linhas, r)]
        if nivel == 0:
            partes += [fitas(bm, linhas), rasgo(r)]
        for (p, n, c), alfa in ((metal[nivel], .5), (pedra[nivel], 0)):
            c = np.array(c)[:, :4].copy()
            c[:, 3] = alfa
            partes.append((p, n, c))
        pos, nor, cor = (np.concatenate([np.array(x[k], float) for x in partes]) for k in range(3))
        print("mao" + ["", "_lod1"][nivel], [len(x[0]) // 3 for x in partes], "triângulos, altura %.2f m" % pos[:, 1].max())
        pos *= TAMANHO
        saida.append((["mao", "mao_lod1"][nivel], (pos, nor, cor)))
    grava_glb(SAIDA, saida)


if __name__ == "__main__":
    montar()
