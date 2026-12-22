"""Formas basicas do Nocthar: tudo e escrito no espaco do jogo (x lado, y altura, z frente)
e convertido para o Blender so na hora de criar a malha.

Cada peca guarda: vertices, faces, "param" (u, v da propria forma, usado pela pintura
para desenhar barra, filete e emblema no lugar certo), a tinta de cada face e os pesos.
"""
import math
import numpy as np
import bpy
import bmesh

PECAS = []          # objetos prontos, na ordem em que foram criados
TINTAS = []         # nomes das tintas; o indice vai na face (atributo "tinta")


def tinta_id(nome):
    if nome not in TINTAS:
        TINTAS.append(nome)
    return TINTAS.index(nome)


def para_blender(p):
    return (p[0], -p[2], p[1])


def criar(nome, verts, faces, params, tintas, pesos, subdividir=0, costuras=(), densidade=1.0, luz=False):
    """Cria o objeto, abre a UV pelas costuras e so depois subdivide (a UV acompanha)."""
    me = bpy.data.meshes.new(nome)
    me.from_pydata([para_blender(v) for v in verts], [], faces)
    ob = bpy.data.objects.new(nome, me)
    bpy.context.collection.objects.link(ob)
    uv = me.uv_layers.new(name="UVMap")
    par = me.uv_layers.new(name="param")
    k = 0
    for f in params:
        for c in f:
            par.data[k].uv = c
            k += 1
    at = me.attributes.new("tinta", "INT", "FACE")
    at.data.foreach_set("value", [tinta_id(t) for t in tintas])
    juntas = {tuple(sorted(c)) for c in costuras}
    for e in me.edges:
        e.use_seam = tuple(sorted(e.vertices)) in juntas
    me.uv_layers.active = uv
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.uv.unwrap(method="ANGLE_BASED", margin=0.01)
    bpy.ops.object.mode_set(mode="OBJECT")
    if subdividir:
        m = ob.modifiers.new("s", "SUBSURF")
        m.levels = subdividir
        bpy.ops.object.modifier_apply(modifier="s")
    me = ob.data
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    ob["densidade"] = densidade
    ob["luz"] = luz
    # pesos calculados na malha final: funcao(posicao no jogo) -> {osso: peso}
    grupos = {}
    for v in me.vertices:
        p = np.array((v.co.x, v.co.z, -v.co.y))
        w = pesos(p) if callable(pesos) else {pesos: 1.0}
        w = sorted(((b, x) for b, x in w.items() if x > 0.004), key=lambda i: -i[1])[:4]
        total = sum(x for _, x in w)
        for b, x in w:
            if b not in grupos:
                grupos[b] = ob.vertex_groups.new(name=b)
            grupos[b].add([v.index], x / total, "REPLACE")
    PECAS.append(ob)
    return ob


def anel(cx, cy, cz, a, frente, tras=None, n=12, exp=1.0):
    """Anel horizontal. a = meia largura, frente/tras = profundidade. Comeca atras (costura)."""
    tras = frente if tras is None else tras
    pts = []
    for i in range(n):
        t = 2 * math.pi * i / n
        s, c = -math.sin(t), -math.cos(t)
        s = math.copysign(abs(s) ** exp, s)
        c = math.copysign(abs(c) ** exp, c)
        pts.append((cx + a * s, cy, cz + (frente if c > 0 else tras) * c))
    return pts


def tubo(nome, aneis, tinta, pesos, tampas=True, sub=1, densidade=1.0, luz=False, tinta_faixa=None):
    """Liga aneis de mesmo tamanho. tinta_faixa(v) pode trocar a tinta por faixa."""
    m, n = len(aneis), len(aneis[0])
    verts = [p for r in aneis for p in r]
    faces, par, tin, cost = [], [], [], []
    for j in range(m - 1):
        for i in range(n):
            k = (i + 1) % n
            faces.append((j * n + i, j * n + k, (j + 1) * n + k, (j + 1) * n + i))
            v0, v1 = j / (m - 1), (j + 1) / (m - 1)
            par.append([(i / n, v0), ((i + 1) / n, v0), ((i + 1) / n, v1), (i / n, v1)])
            tin.append(tinta_faixa((v0 + v1) / 2) if tinta_faixa else tinta)
        cost.append((j * n, (j + 1) * n))
    if tampas:
        for j in (0, m - 1):
            c = len(verts)
            verts.append(tuple(np.mean(aneis[j], axis=0)))
            for i in range(n):
                k = (i + 1) % n
                faces.append((j * n + i, j * n + k, c))
                par.append([(i / n, j / (m - 1)), ((i + 1) / n, j / (m - 1)), ((i + .5) / n, j / (m - 1))])
                tin.append(tinta_faixa(j / (m - 1)) if tinta_faixa else tinta)
                cost.append((j * n + i, j * n + k))
    return criar(nome, verts, faces, par, tin, pesos, sub, cost, densidade, luz)


def base_de(d, ref=(0, 1, 0)):
    """Eixos (lado, cima) perpendiculares a direcao d."""
    d = np.array(d, float)
    d /= np.linalg.norm(d)
    r = np.array(ref, float)
    if abs(d @ r) > .97:
        r = np.array((0, 0, 1.0))
    a = np.cross(r, d)
    a /= np.linalg.norm(a)
    return a, np.cross(d, a)


def ao_longo(pontos, raios, n=8, achatar=1.0, ref=(0, 1, 0), giro=0.0):
    """Aneis perpendiculares a uma linha: braco, chifre, mecha, corda."""
    pontos = np.array(pontos, float)
    tang = np.gradient(pontos, axis=0)
    aneis = []
    for p, t, r in zip(pontos, tang, raios):
        a, b = base_de(t, ref)
        aneis.append([tuple(p + r * (a * math.cos(w) + b * achatar * math.sin(w)))
                      for w in np.arange(n) * 2 * math.pi / n + giro])
    return aneis


def curva(pontos, m):
    """Catmull-Rom com m amostras."""
    p = np.array(pontos, float)
    q = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for s in np.linspace(0, len(p) - 1 - 1e-9, m):
        i = int(s)
        t = s - i
        a, b, c, d = q[i:i + 4]
        out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out)


def pano(nome, grade, espessura, fora, dentro, pesos, borda=None, densidade=1.0, sub=0, eixo=None):
    """Tecido com espessura: face de fora, forro e borda. grade[v][u] = ponto.
    O lado de fora e o que olha para longe do eixo (padrao: o eixo do corpo)."""
    g = np.array(grade, float)
    m, n = g.shape[:2]
    du = np.gradient(g, axis=1)
    dv = np.gradient(g, axis=0)
    nor = np.cross(du, dv)
    nor /= np.maximum(np.linalg.norm(nor, axis=2, keepdims=True), 1e-9)
    tinta_borda = fora
    centro = g * (0, 1, 0) if eixo is None else np.array(eixo, float)[:, None, :]
    if np.sum(nor * (g - centro)) > 0:
        fora, dentro = dentro, fora
    verts = [tuple(p) for p in g.reshape(-1, 3)] + [tuple(p) for p in (g + nor * espessura).reshape(-1, 3)]
    N = m * n
    faces, par, tin, cost = [], [], [], []
    uv = lambda j, i: (i / (n - 1), j / (m - 1))
    for j in range(m - 1):
        for i in range(n - 1):
            q = [(j, i), (j, i + 1), (j + 1, i + 1), (j + 1, i)]
            faces.append(tuple(a * n + b for a, b in q))
            par.append([uv(*c) for c in q])
            tin.append(fora)
            q = q[::-1]
            faces.append(tuple(N + a * n + b for a, b in q))
            par.append([uv(*c) for c in q])
            tin.append(dentro)
    volta = [(0, i) for i in range(n)] + [(j, n - 1) for j in range(1, m)] + \
            [(m - 1, i) for i in range(n - 2, -1, -1)] + [(j, 0) for j in range(m - 2, 0, -1)]
    for a, b in zip(volta, volta[1:] + volta[:1]):
        ia, ib = a[0] * n + a[1], b[0] * n + b[1]
        faces.append((ib, ia, N + ia, N + ib))
        par.append([uv(*b), uv(*a), uv(*a), uv(*b)])
        tin.append(borda or tinta_borda)
        cost += [(ia, ib), (N + ia, N + ib)]
    cost.append((volta[0][0] * n + volta[0][1], N + volta[0][0] * n + volta[0][1]))
    return criar(nome, verts, faces, par, tin, pesos, sub, cost, densidade)


def losango(nome, centro, normal, largura, altura, fundo, tinta, pesos, cima=(0, 1, 0), luz=False):
    """Gema ou moldura em losango, facetada: volume grande e limpo."""
    c = np.array(centro, float)
    z = np.array(normal, float)
    z /= np.linalg.norm(z)
    x = np.cross(cima, z)
    x /= np.linalg.norm(x)
    y = np.cross(z, x)
    pts = [c + y * altura, c + x * largura, c - y * altura, c - x * largura]
    pts += [c + z * fundo + (p - c) * .45 for p in pts] + [c - z * fundo * .6]
    faces = [(i, (i + 1) % 4, 4 + (i + 1) % 4, 4 + i) for i in range(4)] + [(4, 5, 6, 7)] + [((i + 1) % 4, i, 8) for i in range(4)]
    par = [[(0, 0), (1, 0), (1, 1), (0, 1)]] * 4 + [[(0, 1)] * 4] + [[(0, 0), (1, 0), (.5, 0)]] * 4
    ob = criar(nome, [tuple(p) for p in pts], faces, par, [tinta] * 9, pesos, 0,
               [(i, (i + 1) % 4) for i in range(4)] + [(0, 8)], 1.4, luz)
    ob.data.polygons.foreach_set("use_smooth", [False] * 9)
    return ob


def esfera(nome, c, r, tinta, pesos, n=16, m=10, luz=False, escala=(1, 1, 1), sub=0):
    aneis = []
    for j in range(1, m):
        f = math.pi * j / m
        aneis.append([(c[0] - escala[0] * r * math.sin(f) * math.sin(t), c[1] - escala[1] * r * math.cos(f),
                       c[2] - escala[2] * r * math.sin(f) * math.cos(t)) for t in np.arange(n) * 2 * math.pi / n])
    return tubo(nome, aneis, tinta, pesos, True, sub, 1.0, luz)


def suave(a, b, x):
    t = min(1.0, max(0.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)
