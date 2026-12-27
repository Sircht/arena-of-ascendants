# Estátua rúnica das bases da Disputa das Runas: um herói de pedra em investida, espada erguida e capa ao vento.
# Mesmo acabamento da Mão do Primeiro Ascendente: pedra lascada a cinzel, quina gasta, bronze velho, corrente
# partida e rachaduras que acendem. As ferramentas de pedra e de bronze são as de mao_runica.py.
#   assets/arena3d/runas/estatua_runica.glb   nó "estatua" e a versão leve "estatua_lod1", que só faz sombra
# Uso: python3 ferramentas/blender/estatua_runica.py [arquivo de saída]     (pip install bpy scikit-image)
# Parte do modelo do jogo em pose de golpe: o corpo vira volume, é talhado, rachado e depois cortado em facetas.
#   cor = pedra já com sombra; alfa = 1 no que acende, 0,5 no bronze, menos que 0,4 no clarão da pedra em volta.
# Quem acende na cor do time é shaders/mao_runica.gdshader. Medidas em metros: y para cima, z para a câmera.
# ONDE MUDAR: pose em QUADRO e GIROS, altura em ALTURA_M, rachaduras em rachaduras(), sinais em SINAIS,
# peças de bronze em METAL, detalhe em TRIANGULOS.
import math, os, random, sys
import bpy, bmesh
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
from scipy.ndimage import binary_fill_holes, gaussian_filter, label, map_coordinates
from scipy.spatial import cKDTree
from skimage.measure import marching_cubes
import mao_runica as M
from props_biomas import Peca, malha, grava_glb, LISO, PEDRA

R = M.R
SAIDA = sys.argv[1] if len(sys.argv) > 1 else R + "/assets/arena3d/runas/estatua_runica.glb"
MODELO, GOLPE, QUADRO = R + "/assets/war/3d/valeron_imperial.glb", "attack2", 0.40
ALTURA_M = 5.0                    # da sola do pé ao alto da cabeça
PEDESTAL_M = 1.22
TRIANGULOS = (7200, 1500)
GIROS = {"head": (-24, 0, 0)}     # osso: (x, y, z) em graus, somado à pose do golpe: queixo erguido, rosto para a câmera
ESPADA = (4.6, 1.22, 2.2)         # quanto a lâmina engrossa, estica e alarga
METAL = {"Corpo": [10, 11, 25, 26, 39, 40], "Espada": [1, 2, 3, 4, 5, 6, 7, 8, 9]}     # cinto, joelhos, cotovelos e guarda
PANOS = range(12, 19)              # abas do saiote: finas demais para pedra, engrossam antes de virar volume
FORA = (7, 8, 125, 126, 127, 128)  # gola, que tapava o rosto, e os olhos pintados, que viram duas fendas acesas
PASSO = .027
# sinais inventados, os mesmos das três runas (gema, asas, coroa): não usar runa nórdica de verdade
SINAIS = [
    [[(0, .62), (.42, 0), (0, -.62), (-.42, 0), (0, .62)], [(0, .3), (0, -.3)]],
    [[(-.44, .1), (0, .52), (.44, .1)], [(-.44, -.38), (0, .04), (.44, -.38)]],
    [[(-.46, .38), (-.36, -.36), (.36, -.36), (.46, .38), (0, -.04), (-.46, .38)]],
]
CAMERA = np.array([0, .866, .5])        # para onde a câmera do jogo está
jogo = lambda p: Vector((p.x, p.z, -p.y))


# ---------------------------------------------------------------- pose do modelo
def carregar():
    """partes em pose, no eixo do jogo e já no tamanho; e onde ficou cada junta"""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=MODELO)
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    acao = next(a for a in bpy.data.actions if a.name == GOLPE or a.name.startswith(GOLPE + "_"))
    arm.animation_data_create()
    for t in arm.animation_data.nla_tracks:
        t.mute = True
    arm.animation_data.action = acao
    if acao.slots:
        arm.animation_data.action_slot = acao.slots[0]
    a, b = acao.frame_range
    bpy.context.scene.frame_set(int(a + (b - a) * QUADRO))
    poses = {p.name: p.matrix_basis.copy() for p in arm.pose.bones}
    arm.animation_data.action = None
    for p in arm.pose.bones:
        p.matrix_basis = poses[p.name]
    bpy.context.view_layer.update()
    for nome, (x, y, z) in GIROS.items():      # giro em eixos do mundo, em volta da junta
        p = arm.pose.bones[nome]
        w = arm.matrix_world @ p.matrix
        c = w.to_translation()
        g = Matrix.Rotation(math.radians(z), 4, "Z") @ Matrix.Rotation(math.radians(y), 4, "Y") @ Matrix.Rotation(math.radians(x), 4, "X")
        p.matrix = arm.matrix_world.inverted() @ Matrix.Translation(c) @ g @ Matrix.Translation(-c) @ w
        bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    partes = {}
    for o in bpy.data.objects:
        if o.type == "MESH" and o.name.startswith("Valeron"):
            e = o.evaluated_get(dg)
            bm = bmesh.new()
            bm.from_mesh(e.to_mesh())
            bm.transform(e.matrix_world)
            bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
            partes[o.name.split("_")[1].split(".")[0]] = bm
    esc = ALTURA_M / 1.95
    T = lambda p: jogo(Vector((p.x, p.y + .13, p.z))) * esc + Vector((0, PEDESTAL_M - .03, 0))
    juntas = {p.name: np.array(T(arm.matrix_world @ p.head)) for p in arm.pose.bones}
    for bm in partes.values():
        for v in bm.verts:
            v.co = T(v.co)
    return partes, juntas


def ilhas(bm):
    """pedaços soltos do modelo, sempre na mesma ordem"""
    bm.faces.ensure_lookup_table()
    visto, saida = set(), []
    for f in bm.faces:
        if f in visto:
            continue
        pilha, grupo = [f], []
        visto.add(f)
        while pilha:
            a = pilha.pop()
            grupo.append(a)
            for e in a.edges:
                for b in e.link_faces:
                    if b not in visto:
                        visto.add(b)
                        pilha.append(b)
        saida.append(grupo)
    return saida


def recorte(bm, faces):
    novo, de = bmesh.new(), {}
    for f in faces:
        vs = [de.setdefault(v, None) or de.__setitem__(v, novo.verts.new(v.co)) or de[v] for v in f.verts]
        if len(set(vs)) > 2:
            novo.faces.new(vs)
    novo.normal_update()
    return novo


def engrossar_espada(lamina, resto):
    """a lâmina do herói é fina demais para pedra; devolve cabo, ponta, comprimento e o lado chato"""
    p = np.array([v.co for v in lamina.verts])
    c = p.mean(0)
    _, _, (eixo, largo, fino) = np.linalg.svd(p - c, full_matrices=False)
    g = np.array([v.co for v in resto.verts]).mean(0)
    if (c - g) @ eixo < 0:
        eixo = -eixo
    if fino @ CAMERA < 0:
        fino = -fino
    cabo = c + eixo * ((p - c) @ eixo).min()
    for v in lamina.verts:
        d = np.array(v.co) - c
        v.co = c + eixo * ((d @ eixo - (cabo - c) @ eixo) * ESPADA[1] + (cabo - c) @ eixo) + largo * (d @ largo) * ESPADA[2] + fino * (d @ fino) * ESPADA[0]
    comp = max((np.array(v.co) - cabo) @ eixo for v in lamina.verts)
    return cabo, eixo, comp, largo, fino


def engrossar(bm, quanto):
    me = bpy.data.meshes.new("fino")
    bm.to_mesh(me)
    o = bpy.data.objects.new("fino", me)
    bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o
    s = o.modifiers.new("s", "SOLIDIFY")
    s.thickness, s.offset = quanto, 0
    bpy.ops.object.modifier_apply(modifier="s")
    novo = bmesh.new()
    novo.from_mesh(o.data)
    return novo


# ---------------------------------------------------------------- volume
def volume(bms):
    """distância até a pedra numa grade: negativa por dentro"""
    tudo = bmesh.new()
    for bm in bms:
        me = bpy.data.meshes.new("t")
        bm.to_mesh(me)
        tudo.from_mesh(me)
    me = bpy.data.meshes.new("corpo")
    tudo.to_mesh(me)
    o = bpy.data.objects.new("corpo", me)
    bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o
    m = o.modifiers.new("r", "REMESH")
    m.mode, m.voxel_size = "VOXEL", PASSO
    bpy.ops.object.modifier_apply(modifier="r")
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bm.normal_update()
    p, n = np.array([v.co for v in bm.verts]), np.array([v.normal for v in bm.verts])
    eixos = [np.arange(a - .45, b + .45, PASSO) for a, b in zip(p.min(0), p.max(0))]
    G = np.stack(np.meshgrid(*eixos, indexing="ij"), -1).astype(np.float32)
    forma = G.shape[:3]
    d, i = cKDTree(p).query(G.reshape(-1, 3), k=3, workers=-1, distance_upper_bound=.62)
    longe = ~np.isfinite(d[:, 0])
    i[~np.isfinite(d)] = 0
    plano = np.einsum("ijk,ijk->ij", G.reshape(-1, 3)[:, None, :] - p[i], n[i]).mean(1)
    v = np.where(d[:, 0] < PASSO * 1.6, plano, np.sign(plano) * d[:, 0])
    v[longe] = .62
    v = v.reshape(forma).astype(np.float32)
    dentro = binary_fill_holes(v < 0)                # o que o modelo tem de oco vira pedra maciça
    v = np.where(dentro & (v > 0), -v - PASSO, v)
    return gaussian_filter(v, .7), eixos


def sem_farelo(v):
    """apaga pedaço solto no ar: fica só o maior"""
    nome, n = label(v < 0)
    if n > 1:
        conta = np.bincount(nome.ravel())
        conta[0] = 0
        v[(nome > 0) & (nome != conta.argmax())] = PASSO
    return v


def talhar(v, eixos, finos):
    """golpes de cinzel: conchas rasas que se encontram em quina, como na mão"""
    perto = np.argwhere(np.abs(v) < .14)
    P = perto * PASSO + [e[0] for e in eixos]
    sorte = np.random.default_rng(5)
    pele = P[np.abs(v[tuple(perto.T)]) < PASSO]
    golpes = pele[sorte.choice(len(pele), 2600, replace=False)] + sorte.normal(0, .05, (2600, 3))
    d, _ = cKDTree(golpes).query(P, workers=-1)
    longe, _ = cKDTree(finos).query(P, workers=-1)       # lâmina, capa e rosto levam golpe mais leve
    v[tuple(perto.T)] += (.010 - np.minimum(d, .20) ** 2 * .75) * np.clip((longe - .12) / .25, .30, 1)
    return v


def lascar(v, eixos, cortes):
    """arranca um canto: (ponto, para onde olha o corte, raio)"""
    ori = np.array([e[0] for e in eixos])
    for p, n, raio in cortes:
        n = np.array(n, float) / np.linalg.norm(n)
        cx = tuple(slice(max(0, int((p[k] - raio - ori[k]) / PASSO)), int((p[k] + raio - ori[k]) / PASSO) + 1) for k in range(3))
        G = np.stack(np.meshgrid(*[e[s] for e, s in zip(eixos, cx)], indexing="ij"), -1)
        v[cx] = np.maximum(v[cx], np.minimum((G - p) @ n, raio - np.linalg.norm(G - p, axis=-1)))
    return v


# ---------------------------------------------------------------- o que acende
def na_vista(v, eixos, linha, teto=99.0):
    """leva a linha até a primeira pedra que a câmera vê; onde ela pula de uma peça para outra, a linha parte"""
    ori = np.array([e[0] for e in eixos])
    h = np.arange(3.2, -1.2, -PASSO * .7)[:, None]
    partes, atual = [], []
    for p in linha:
        raio = p + CAMERA * h
        d = map_coordinates(v, ((raio - ori) / PASSO).T, order=1, mode="constant", cval=.6)
        q = raio[np.argmax(d < 0)] if (d < 0).any() else None
        if q is not None and q[1] > teto:                    # a cabeça tapa o peito: a rachadura não sobe no rosto
            q = None
        if q is None or (atual and np.linalg.norm(q - atual[-1]) > .34):
            partes.append(atual)
            atual = []
        if q is not None:
            atual.append(q)
    return [l for l in partes + [atual] if len(l) > 2]


def rachaduras(j, espada, r):
    """sobe do pé da frente pelo corpo até a espada, e desce pelo ombro livre"""
    f = lambda nome, x=0, y=0, z=0: j[nome] + np.array([x, y, z])
    cabo, eixo, comp, largo, fino = espada
    peito = f("chest", .16, .25)
    linhas = [
        [f("foot.L", 0, -.1, .35), f("shin.L", .02, -.40), f("shin.L", -.05, .15), f("thigh.L", .05, -.45)],
        [f("foot.R", 0, -.1, .30), f("shin.R", 0, -.35), f("shin.R", 0, .1)],
        [f("hips", .10, .22), f("spine", .02, .25), peito, f("upper_arm.R", -.10, .05), f("forearm.R", -.05, .05), f("hand.R", -.1)],
        [f("chest", -.02, .10), f("upper_arm.L", .22, .10), f("upper_arm.L", -.05, -.12), f("upper_arm.L", -.12, -.52), f("forearm.L", .02, .05)],
        [f("upper_arm.L", -.05, -.12), f("upper_arm.L", -.38, .06)],
        [peito, f("chest", .42, .02), f("spine", .50, .12)],
    ]
    # o nome dos lados no esqueleto é o do herói: o braço da espada é o que está mais perto do cabo
    if np.linalg.norm(j["hand.L"] - cabo) < np.linalg.norm(j["hand.R"] - cabo):
        raise SystemExit("a espada mudou de mão: troque os lados em rachaduras()")
    lamina = [cabo + eixo * comp * t for t in (.10, .34, .58, .80, .93)]
    return [M.linha_torta(c, r, .045) for c in linhas] + [M.linha_torta(lamina, r, .022)]


def sinais_da_capa(capa):
    """gema, asas e coroa ao longo da capa, gravadas do lado que a câmera vê"""
    p = np.array([v.co for v in capa.verts])
    c = p.mean(0)
    _, _, (ao_longo, de_lado, _) = np.linalg.svd(p - c, full_matrices=False)
    if ao_longo[0] < 0:
        ao_longo = -ao_longo
    if de_lado @ [0, 1, -1] < 0:
        de_lado = -de_lado
    t = (p - c) @ ao_longo
    linhas = []
    for sinal, k in zip(SINAIS, (.72, .49, .27)):
        meio = c + ao_longo * (t.min() + (t.max() - t.min()) * k) + CAMERA * .25
        linhas += [[meio + (ao_longo * x + de_lado * y) * .60 for x, y in tr] for tr in sinal]
    return [passos(l) for l in linhas]


def passos(linha, passo=.09):
    saida = [np.array(linha[0], float)]
    for a, b in zip(linha, linha[1:]):
        a, b = np.array(a, float), np.array(b, float)
        n = max(1, int(np.linalg.norm(b - a) / passo))
        saida += [a + (b - a) * i / n for i in range(1, n + 1)]
    return saida


def fita_plana(linha, n, meia):
    """traço que acende numa face lisa do pedestal"""
    n, pos, nor = Vector(n).normalized(), [], []
    for a, b in zip(linha, linha[1:]):
        a, b = Vector(a), Vector(b)
        d = (b - a).normalized()
        l = d.cross(n) * meia
        a, b = a - d * meia * .8, b + d * meia * .8
        for t in ((a - l, a + l, b + l), (a - l, b + l, b - l)):
            if (t[1] - t[0]).cross(t[2] - t[0]).dot(n) < 0:
                t = (t[0], t[2], t[1])
            pos += [tuple(x + n * .012) for x in t]
            nor += [tuple(n)] * 3
    return pos, nor, [(1, 1, 1, 1)] * len(pos)


# ---------------------------------------------------------------- pedestal, bronze e chão
def pedra(alto0, alto1, luzes=()):
    def f(p, n):
        h = max(0, min(1, (p.y - alto0) / (alto1 - alto0)))
        c = M.ESCURA.lerp(M.CLARA, .10 + .30 * h + .44 * max(0, n.y * .75 + n.z * .35) + .10 * -n.x)
        return c * (.70 + .30 * h)
    return f


FACE = math.tau / 8
RAIOS = ((2.12, 2.06, 0, .34), (1.94, 1.58, .34, 1.02), (1.72, 1.68, 1.00, PEDESTAL_M))     # base, face inclinada e tampo


def canto(raio, i, y):
    a = FACE * (i + .5)
    return Vector((math.cos(a) * raio, y, math.sin(a) * raio))


def pedestal(q, leve=False):
    r = q.r
    for n, (r0, r1, y0, y1) in enumerate(RAIOS):
        for i in range(8):
            partes = 1 if leve or n == 1 else 2
            for k in range(partes):
                a0, a1 = k / partes + .012, (k + 1) / partes - .012
                gasto = r.uniform(.97, 1.0)
                pts = []
                for raio, y in ((r0, y0), (r1, y1 - r.uniform(0, .025))):
                    for a in (a0, a1):
                        p = canto(raio, i, y).lerp(canto(raio, i + 1, y), a)
                        pts += [tuple(Vector((p.x * gasto, y, p.z * gasto))), (p.x * .45, y, p.z * .45)]
                q.casco(pts, pedra(-.2, 1.5), 0 if leve else .045, PEDRA)
    q.casco([tuple(canto(.86, i, y)) for i in range(8) for y in (.9, PEDESTAL_M + .02)], pedra(-.2, 1.5), 0 if leve else .05, PEDRA)


def cinta(q, j):
    """aro de bronze com rebites em volta do tampo, corrente partida nas argolas e a algema do pulso"""
    br = M.bronze(.95, 1.35)
    for i in range(8):
        pts = [tuple(canto(raio, i, y).lerp(canto(raio, i + 1, y), a)) for raio in (1.70, 1.80) for y in (1.03, 1.16) for a in (.0, 1.0)]
        q.casco(pts, br, .014, LISO)
        for a in (.12, .88):
            p = canto(1.80, i, 1.095).lerp(canto(1.80, i + 1, 1.095), a)
            q.casco([tuple(p + Vector((x, y, z)) * .042) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)], br, 0, LISO)
    ch = M.bronze(0, 1.2)
    for lado, pts in ((1, [(1.30, 1.02, 1.42), (1.50, .62, 1.62), (1.66, .40, 1.86), (1.82, .10, 2.10), (2.05, .07, 2.36), (1.86, .07, 2.62)]),
                      (-1, [(-1.30, 1.02, 1.42), (-1.48, .64, 1.60), (-1.62, .40, 1.82)])):
        M.elo(q, (lado * 1.27, 1.06, 1.36), (0, 1, 0), .8, ch, .16, .13, .045)
        M.corrente(q, pts, ch)
    M.elo(q, (-1.75, .07, 2.42), (1, 0, .4), 1.4, ch)
    # algema partida no pulso livre: a mesma da mão
    a, b = Vector(j["forearm.L"]), Vector(j["hand.L"])
    d = (b - a).normalized()
    c, u = a.lerp(b, .74), d.cross(Vector((0, 0, 1))).normalized()
    w = d.cross(u)
    br = M.bronze(c.y - .3, c.y + .3)
    for i in range(12):
        t0, t1 = math.tau * i / 12, math.tau * (i + 1.02) / 12
        aro = lambda t, raio, h: tuple(c + (u * math.cos(t) + w * math.sin(t)) * raio + d * h)
        q.casco([aro(t, raio, h) for t in (t0, t1) for raio in (.27, .37) for h in (-.10, .10)], br, 0, LISO)
        for h in (-.10, .10):
            q.casco([aro(t, raio, h + e) for t in (t0, t1) for raio in (.28, .40) for e in (-.028, .028)], br, 0, LISO)
    o = c + Vector((-.36, -.06, .16))
    M.corrente(q, [o, o + Vector((-.10, -.45, .05)), o + Vector((-.05, -1.05, .05))], M.bronze(o.y - 1.2, o.y + .3))


def entorno(q, leve=False):
    """placas do chão que subiram com a estátua; na frente ficam baixas, para não tapar o pedestal"""
    r = q.r
    for a, h, l in ((-155, .85, .8), (-122, .60, .6), (-88, .95, .9), (-55, .62, .6), (-25, .90, .8), (8, .52, .7), (172, .50, .7), (62, .34, .6), (118, .32, .6)):
        M.lasca(q, math.radians(a + r.uniform(-4, 4)), 2.06, h, l, math.radians(r.uniform(34, 46)), r.uniform(.88, 1.1), 0 if leve else .035)
    if leve:
        return
    for i in range(9):
        a, d, s = r.uniform(0, math.tau), r.uniform(2.45, 2.95), r.uniform(.14, .32)
        q.rocha(math.cos(a) * d, math.sin(a) * d, s * 1.2, s, s * .8, -.03, lambda p, n: M.TERRA[0].lerp(M.TERRA[1], .25 + .6 * max(0, n.y)), 6, .6, .03)


def bronze_do_modelo(bms, v, eixos):
    """peças de metal da armadura, com a forma do modelo; a sombra sai do volume da pedra"""
    pos, nor, cor = [], [], []
    ori = np.array([e[0] for e in eixos])
    for bm in bms:
        bm.normal_update()
        for x in bm.verts:
            x.co += x.normal * .022
        bmesh.ops.triangulate(bm, faces=bm.faces)
        bm.normal_update()
        ys = [x.co.y for x in bm.verts]
        tinta = M.bronze(min(ys), max(ys) + 1e-3)
        for f in bm.faces:
            for x in f.verts:
                fora = np.array(x.co + f.normal * .16)
                i = tuple(np.clip(((fora - ori) / PASSO).astype(int), 0, np.array(v.shape) - 1))
                c = tinta(x.co, f.normal) * (.45 + .55 * min(1, max(0, v[i] / .16)))
                pos.append(tuple(x.co)); nor.append(tuple(f.normal)); cor.append((*c, .5))
    return pos, nor, cor


def montar():
    M.PASSO = PASSO
    r = random.Random(11)
    partes, j = carregar()
    pedras, metal, olhos = [], [], []
    for nome in ("Corpo", "Espada"):
        for i, faces in enumerate(ilhas(partes[nome])):
            bm = recorte(partes[nome], faces)
            if nome == "Corpo" and i in (125, 126):
                olhos.append(np.mean([v.co for v in bm.verts], 0))
            if nome == "Corpo" and i in FORA:
                continue
            if nome == "Corpo" and i in PANOS:
                bm = engrossar(bm, .085)
            (metal if i in METAL[nome] else pedras).append(bm)
            if nome == "Espada" and i == 10:
                lamina = bm
    espada = engrossar_espada(lamina, metal[-1])
    capa = partes["Capa"]
    capa.normal_update()
    sinais = sinais_da_capa(capa)
    v, eixos = volume(pedras + [m.copy() for m in metal] + [engrossar(capa, .17)])
    cabo, eixo, comp, largo, fino = espada
    v = talhar(v, eixos, np.array([x.co for x in capa.verts] + [cabo + eixo * comp * t + largo * l for t in np.linspace(.05, 1, 24) for l in (-.2, 0, .2)] + olhos))
    fim = np.array([x.co for x in capa.verts])
    ponta = fim[fim[:, 0].argmin()]
    v = lascar(v, eixos, [(cabo + eixo * comp * .52 + largo * .27, largo + eixo * .5, .15), (cabo + eixo * comp * .74 - largo * .27, -largo - eixo * .3, .12),
                          (ponta + [.12, 0, .1], (-1, .1, .5), .22), (ponta + [.35, -.1, -.75], (-.8, 0, -.7), .26)])
    v = sem_farelo(v)
    rach = [p for k, l in enumerate(rachaduras(j, espada, r)) for p in na_vista(v, eixos, l, j["neck"][1] + .12 if k < 6 else 99)]
    # olhos: duas fendas fundas, caídas para o nariz
    meio = (olhos[0] + olhos[1]) / 2
    rach += [passos([o + (meio - o) * k + np.array([0, y, .12]) for k, y in ((-.55, .045), (.45, -.02))], .05) for o in olhos]
    v, rach = M.cavar(v, eixos, rach, .060)
    sinais = [p for l in sinais for p in na_vista(v, eixos, l)]
    v, sinais = M.cavar(v, eixos, sinais, .050)
    linhas = rach + sinais
    vert, faces, _, _ = marching_cubes(v, 0, spacing=(PASSO,) * 3)
    vert += [e[0] for e in eixos]
    saida = []
    for nivel, alvo in enumerate(TRIANGULOS):
        bm = M.facetar(vert, faces[:, ::-1], alvo)
        if sum(f.normal.y * f.calc_center_median().y * f.calc_area() for f in bm.faces) < 0:       # volume negativo: avesso
            bmesh.ops.reverse_faces(bm, faces=bm.faces)
            bm.normal_update()
        nomes, lista = ["corpo"], [M.pintar_mao(bm, v, eixos, linhas, r, 14.0)]
        q = Peca("centro", 7)
        pedestal(q, bool(nivel))
        ped = malha(q)
        q = Peca("centro", 9)
        entorno(q, bool(nivel))
        lista += [(ped[0], ped[1], ped[2][:, :3], 0), (*[x if k < 2 else x[:, :3] for k, x in enumerate(malha(q))], 0)]
        nomes += ["pedestal", "chão"]
        if nivel == 0:
            q = Peca("centro", 5)
            cinta(q, j)
            m = malha(q)
            lista += [(m[0], m[1], m[2][:, :3], .5), M.fitas(bm, linhas, 1.35), bronze_do_modelo(metal, v, eixos)]
            nomes += ["cinta", "luz", "armadura"]
            for i in range(8):        # sinais nas faces inclinadas e um friso aceso no degrau
                b, c = [canto(RAIOS[1][0], k, RAIOS[1][2]) for k in (i, i + 1)], [canto(RAIOS[1][1], k, RAIOS[1][3]) for k in (i, i + 1)]
                n = (b[1] - b[0]).cross(c[0] - b[0]).normalized()
                n = n if n.y > 0 else -n
                meio, u = (b[0] + b[1] + c[0] + c[1]) / 4, (b[1] - b[0]).normalized()
                u = -u if u.x < 0 else u
                w = n.cross(u)
                w = -w if w.y < 0 else w
                for tr in SINAIS[i % 3]:
                    lista.append(fita_plana([meio + (u * x + w * y) * .44 for x, y in tr], n, .040))
                lista.append(fita_plana([canto(1.99, i, .345).lerp(canto(1.99, i + 1, .345), a) for a in (.10, .90)], (0, 1, 0), .050))
            p, n, c = M.rasgo(r)
            lista.append(([(x * 1.62, y, z * 1.62) for x, y, z in p], n, c))
        pecas = []
        for t in lista:
            c = np.array(t[2], float)
            if len(t) == 4:
                c = np.hstack([c, np.full((len(c), 1), float(t[3]))])
            pecas.append((np.array(t[0], float), np.array(t[1], float), c))
        pos, nor, cor = (np.concatenate([x[k] for x in pecas]) for k in range(3))
        nome = ["estatua", "estatua_lod1"][nivel]
        print(nome, dict(zip(nomes, [len(x[0]) // 3 for x in pecas])), "total", len(pos) // 3, "triângulos, altura %.2f m" % pos[:, 1].max(), pos.min(0).round(2), pos.max(0).round(2))
        saida.append((nome, (pos, nor, cor)))
    grava_glb(SAIDA, saida)
    print("gravei", SAIDA, os.path.getsize(SAIDA))


if __name__ == "__main__":
    montar()
