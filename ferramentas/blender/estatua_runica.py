# Estátua rúnica das bases da Disputa das Runas: um herói de pedra em investida, espada erguida e capa ao vento.
#   assets/arena3d/runas/estatua_runica.glb   uma malha só (nó "estatua") e a versão leve (nó "estatua_lod1")
# Uso: python3 ferramentas/blender/estatua_runica.py [arquivo de saída]
# Parte do modelo do jogo em pose de golpe, engrossa espada e capa e corta tudo em facetas de pedra.
# Nada de textura nem luz extra: a cor da pedra, a sombra dos cantos e o clarão em volta das runas vão no vértice.
#   cor = pedra já com sombra; alfa = brilho (1 = traço da runa, menos = luz que a runa joga na pedra).
# Quem pinta de azul ou vermelho é shaders/estatua_runica.gdshader, na cor do time.
# ONDE MUDAR: pose em QUADRO e GIROS, altura em ALTURA_M, runas em RUNAS, detalhe em TRIANGULOS.
import math, os, sys
import bpy, bmesh
import numpy as np
from mathutils import Vector, Matrix, noise
from mathutils.bvhtree import BVHTree
from props_biomas import grava_glb

R = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
SAIDA = sys.argv[1] if len(sys.argv) > 1 else R + "/assets/arena3d/runas/estatua_runica.glb"
MODELO, GOLPE, QUADRO = R + "/assets/war/3d/valeron_imperial.glb", "attack2", 0.40
ALTURA_M = 5.0            # da sola do pé ao alto da cabeça
PEDESTAL_M = 1.25
TRIANGULOS = (7000, 1800)
GIROS = {}                # osso: (x, y, z) em graus, somado à pose do golpe
ESPADA = (2.6, 1.25)      # quanto engrossa e quanto estica
ESCURA, CLARA, MUSGO = Vector((.105, .115, .150)), Vector((.46, .47, .50)), Vector((.16, .20, .13))


def carregar():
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
    if GIROS:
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
            partes[o.name.split("_")[1].split(".")[0]] = bm
    if "-ossos" in sys.argv:
        print([p.name for p in arm.pose.bones])
    return partes


def engrossar_espada(bm):
    p = np.array([v.co for v in bm.verts])
    c = p.mean(0)
    _, _, ev = np.linalg.svd(p - c, full_matrices=False)
    eixo, largo, fino = (Vector(e) for e in ev)
    t = (p - c) @ ev[0]
    # o cabo é a ponta com mais volume para os lados (a guarda)
    lado = np.abs((p - c) @ ev[1])
    cabo = Vector(c) + eixo * float(t[lado.argmax()])
    ponta = eixo if abs(t.max() - t[lado.argmax()]) > abs(t.min() - t[lado.argmax()]) else -eixo
    for v in bm.verts:
        d = v.co - cabo
        v.co = cabo + ponta * d.dot(ponta) * ESPADA[1] + largo * d.dot(largo) * 1.9 + fino * d.dot(fino) * ESPADA[0]
    k = max((v.co - cabo).dot(ponta) for v in bm.verts)
    return cabo, ponta, k, largo, fino


def objeto(nome, bm):
    me = bpy.data.meshes.new(nome)
    bm.to_mesh(me)
    o = bpy.data.objects.new(nome, me)
    bpy.context.scene.collection.objects.link(o)
    return o


def modificar(o, tipo, **k):
    m = o.modifiers.new(tipo, tipo)
    for a, b in k.items():
        setattr(m, a, b)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.modifier_apply(modifier=m.name)


def prisma(bm, c, raio, topo, y0, y1, lados, torto=0.0):
    a = [bm.verts.new((c[0] + math.cos(math.tau * (i + .5) / lados) * raio * (1 + torto * noise.noise((i * 3.1, y0, 1))),
                       c[1] + math.sin(math.tau * (i + .5) / lados) * raio * (1 + torto * noise.noise((i * 2.3, y0, 5))), y0)) for i in range(lados)]
    b = [bm.verts.new((c[0] + (v.co.x - c[0]) * topo / raio, c[1] + (v.co.y - c[1]) * topo / raio, y1)) for v in a]
    for i in range(lados):
        o = (i + 1) % lados
        bm.faces.new((a[i], a[o], b[o], b[i]))
    bm.faces.new(b)


def rocha(bm, c, r, semente):
    g = bmesh.ops.create_icosphere(bm, subdivisions=2, radius=1.0)
    for v in g["verts"]:
        n = v.co.normalized()
        v.co = Vector((c[0] + n.x * r[0], c[1] + n.y * r[1], c[2] + n.z * r[2])) * 1.0
        q = noise.noise(n * 1.4 + Vector((semente, 0, 0)))
        v.co += n * q * .35 * min(r)


# ---------------------------------------------------------------- runas: traços em metros, no plano da frente
# (x, s): x para a direita e s para cima na tela do jogo; o traço cai na pedra pela direção da câmera (60 graus)
MIRA = Vector((0, .5, -.866))
SOBE = Vector((0, .866, .5))
ALVO = Vector((0, 0, 3.6))


def glifo(n, x, s, t, giro=0.0):
    c, d = math.cos(giro), math.sin(giro)
    return [[(x + (a * c - b * d) * t, s + (a * d + b * c) * t) for a, b in tr] for tr in GLIFOS[n]]


def RUNAS():
    peito = [[(0, .72), (.42, .1), (0, -.62), (-.42, .1), (0, .72)], [(0, 1.05), (0, -.95)], [(-.72, .55), (0, .05), (.72, .55)]]
    out = [([(.40 + a * .62, -.02 + b * .62) for a, b in tr], .10) for tr in peito]
    for n, x, s in ((3, -2.72, 1.98), (1, -1.95, 1.50), (0, -1.15, 1.02)):      # a capa conta a história dele
        out += [(tr, .085) for tr in glifo(n, x, s, .34, -.45)]
    out += [([(.60, -.85), (.68, -1.30), (.80, -1.85)], .085), ([(-.12, -.95), (-.42, -1.20)], .085)]
    return out


def fita(bm, pontos, normais, larg, cor_lay):
    """tira fina colada na pedra: dois triângulos por passo"""
    antes = None
    for i, (p, n) in enumerate(zip(pontos, normais)):
        d = (pontos[min(i + 1, len(pontos) - 1)] - pontos[max(i - 1, 0)])
        if d.length < 1e-5:
            continue
        lado = d.cross(n).normalized() * larg * .5
        par = (bm.verts.new(p + n * .035 - lado), bm.verts.new(p + n * .035 + lado))
        if antes:
            f = bm.faces.new((antes[0], antes[1], par[1], par[0]))
            f.normal_update()
            if f.normal.dot(n) < 0:
                f.normal_flip()
        antes = par


def projetar(bvh, linha, larg, bm, passo=.08, pontos_luz=None):
    pts, nor = [], []

    def fecha():
        if len(pts) > 1:
            fita(bm, pts, nor, larg * 1.45, None)
        pts.clear(); nor.clear()
    for a, b in zip(linha, linha[1:]):
        n = max(1, int(math.hypot(b[0] - a[0], b[1] - a[1]) / passo))
        for i in range(n + 1):
            k = i / n
            x, z = a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k
            q, nn, _, _ = bvh.ray_cast(ALVO + Vector((x, 0, 0)) + SOBE * z - MIRA * 12, MIRA)
            if q is None or nn.dot(-MIRA) < .10 or (pts and (q - pts[-1]).length > .45):
                fecha()
                continue
            pts.append(q.copy()); nor.append((nn * .5 - MIRA * .5).normalized())
            pontos_luz.append(q.copy())
    fecha()


def montar():
    partes = carregar()
    esp = engrossar_espada(partes["Espada"])
    capa = objeto("capa", partes["Capa"])
    modificar(capa, "SOLIDIFY", thickness=.055, offset=0)
    tudo = bmesh.new()
    for bm in (partes["Corpo"], partes["Espada"]):
        me = bpy.data.meshes.new("t"); bm.to_mesh(me); tudo.from_mesh(me)
    tudo.from_mesh(capa.data)
    corpo = objeto("corpo", tudo)
    modificar(corpo, "REMESH", mode="VOXEL", voxel_size=.017)
    z = np.array([v.co for v in corpo.data.vertices])
    pes = z[:, 2].min()
    esc = ALTURA_M / 1.95
    meio = Vector((np.median(z[:, 0]), np.median(z[:, 1]), pes))
    T = Matrix.Translation((0, 0, PEDESTAL_M - .04)) @ Matrix.Scale(esc, 4) @ Matrix.Translation(-meio)
    corpo.data.transform(T)
    cabo, ponta, comp, largo, fino = esp
    saida = []
    for nivel, alvo in enumerate(TRIANGULOS):
        o = corpo.copy(); o.data = corpo.data.copy()
        bpy.context.scene.collection.objects.link(o)
        n = sum(len(p.vertices) - 2 for p in o.data.polygons)
        modificar(o, "DECIMATE", ratio=alvo / n)
        saida.append(acabar(o, nivel, (T @ cabo, ponta, comp * esc, largo, fino)))
    return saida


def acabar(o, nivel, esp):
    bm = bmesh.new()
    bm.from_mesh(o.data)
    # pedestal: dois degraus de oito lados e a rocha em que o pé da frente se apoia
    prisma(bm, (0, 0), 2.05, 1.95, 0, .42, 8, .05)
    prisma(bm, (0, 0), 1.66, 1.52, .42, PEDESTAL_M, 8, .03)
    if nivel == 0:
        for i, (x, y, s) in enumerate([(-1.75, -.9, .42), (1.85, -.55, .36), (1.35, 1.35, .5), (-1.3, 1.5, .45), (-1.45, -1.35, .24)]):
            rocha(bm, (x, y, s * .35), (s, s * .9, s * .75), i * 7.0)
    bm.normal_update()
    bvh = BVHTree.FromBMesh(bm)
    # runas
    luz = bmesh.new()
    pl = []
    for linha, larg in RUNAS():
        projetar(bvh, linha, larg, luz, pontos_luz=pl)
    c, p, k, largo, fino = esp
    for lado in (-1, 1):          # a lâmina inteira: um veio de cada lado
        pts, nor = [], []
        for i in range(11):
            q = c + p * k * (.16 + .76 * i / 10)
            h, nn, _, _ = bvh.ray_cast(q + fino * lado * 1.5, -fino * lado)
            if h is not None:
                pts.append(h.copy()); nor.append(fino * lado); pl.append(h.copy())
        if len(pts) > 1:
            fita(luz, pts, nor, .19, None)
    # aro aceso no degrau e runas gravadas em cada face dele
    for i in range(8):
        a0, a1 = math.tau * (i + .5) / 8, math.tau * (i + 1.5) / 8
        am = (a0 + a1) / 2
        n = Vector((math.cos(am), math.sin(am), .12)).normalized()
        t = Vector((-math.sin(am), math.cos(am), 0))
        ap = 1.60 * math.cos(math.pi / 8)
        cc = Vector((math.cos(am) * ap, math.sin(am) * ap, .82))
        for tr in GLIFOS[i % len(GLIFOS)]:
            pts = [cc + t * x * .30 + Vector((0, 0, y * .30)) for x, y in tr]
            pts = [q - n * ((q - cc).dot(n)) for q in pts]
            fita(luz, pts, [n] * len(pts), .11, None)
            pl += pts
        e = [Vector((math.cos(a) * 1.80, math.sin(a) * 1.80, .425)) for a in (a0, a1)]
        fita(luz, e, [Vector((0, 0, 1))] * 2, .14, None)
        pl += [e[0], (e[0] + e[1]) / 2]
    # cor: pedra por ruído e altura, sombra dos cantos por raios, clarão perto das runas
    from mathutils.kdtree import KDTree
    kd = KDTree(len(pl))
    for i, q in enumerate(pl):
        kd.insert(q, i)
    kd.balance()
    raios = [Vector((math.cos(a) * math.sqrt(1 - z * z), math.sin(a) * math.sqrt(1 - z * z), z))
             for z, a in (((i + .5) / 40, i * 2.39996) for i in range(40))]
    cl = bm.verts.layers.float_color.new("Color")
    for v in bm.verts:
        n = v.normal
        livre = tot = 0
        for r in raios:
            d = (r + n * .55).normalized()
            if d.dot(n) <= .05:
                continue
            tot += 1
            livre += bvh.ray_cast(v.co + n * .03, d, 1.6)[0] is None
        ao = livre / max(tot, 1)
        q = noise.noise(v.co * .9) * .5 + noise.noise(v.co * 3.1) * .28
        c0 = ESCURA.lerp(CLARA, max(0, min(1, .50 + .42 * q + .22 * n.z)))
        c0 = c0.lerp(MUSGO, max(0, min(.75, (n.z - .35) * 1.4 * (noise.noise(v.co * 1.3 + Vector((9, 0, 0))) + .15) * 2)) * (1 if v.co.z < 3.2 else .3))
        c0 = c0 * (.16 + 1.0 * ao ** 1.5)
        d = kd.find(v.co)[2]
        v[cl] = (*c0, .55 * math.exp(-(d / .30) ** 1.3))
    me = bpy.data.meshes.new("e")
    clz = luz.verts.layers.float_color.new("Color")
    for v in luz.verts:
        v[clz] = (.8, .8, .8, 1.0)
    luz.to_mesh(me)
    bm.from_mesh(me)
    nome = "estatua" if nivel == 0 else "estatua_lod1"
    f = objeto(nome, bm)
    f.data.name = nome
    f.data.validate()
    for p in f.data.polygons:
        p.use_smooth = True
    bpy.context.view_layer.objects.active = f
    f.select_set(True)
    f.data.set_sharp_from_angle(angle=math.radians(38))
    f.data.color_attributes.active_color = f.data.color_attributes["Color"]
    print(nome, "tris", sum(len(p.vertices) - 2 for p in f.data.polygons), "altura", max(v.co.z for v in f.data.vertices))
    return f


GLIFOS = [
    [[(0, 1), (0, -1)], [(0, .9), (.7, .3), (0, -.2)]],
    [[(-.6, 1), (.6, .2), (-.6, -.3), (.6, -1)]],
    [[(0, 1), (0, -1)], [(-.7, .9), (0, .3), (.7, .9)]],
    [[(-.5, 1), (-.5, -1)], [(.5, 1), (.5, -1)], [(-.5, .4), (.5, -.4)]],
]


def soltar(o):
    """posição, normal e cor de cada canto, com o eixo do jogo (y para cima, sul = +z)"""
    me = o.data
    me.calc_loop_triangles()
    idx = np.array([t.loops for t in me.loop_triangles]).ravel()
    co = np.array([v.co for v in me.vertices])[np.array([l.vertex_index for l in me.loops])[idx]]
    no = np.array([n.vector for n in me.corner_normals])[idx]
    cor = np.array([c.color for c in me.color_attributes["Color"].data])[np.array([l.vertex_index for l in me.loops])[idx]]
    jogo = lambda a: np.stack([a[:, 0], a[:, 2], -a[:, 1]], 1)
    return jogo(co), jogo(no), cor


if __name__ == "__main__":
    grava_glb(SAIDA, [(o.name, soltar(o)) for o in montar()])
    print("gravei", SAIDA, os.path.getsize(SAIDA))
