"""
KIT MODULAR DO MAPA — modelagem das peças por script (Blender 4.5+/5.x ou o módulo bpy do pip).

Gera assets/arena3d/kit/<peca>.glb (+ variantes _b) e assets/arena3d/kit/relatorio_kit.json
(triângulos, pegada no chão, normais, UV) para o teste e o QC.

Rode (na raiz do projeto):
    blender -b -P ferramentas/blender/kit_modular.py -- [peca ...]
    python3 ferramentas/blender/kit_modular.py [peca ...]        (com `pip install bpy`)
Sem nome de peça, gera todas.

Regras (as mesmas do kit em data/mapas3d/kit_modular.json — não mudar aqui sem mudar lá):
- Medidas em metros. Pivô = centro da base (origem). Blender: +X = leste, -Y = sul (vira +Z no
  Godot, lado da câmera), +Z = cima.
- A pegada no chão (tudo que encosta em z = 0) cabe no retângulo de colisão da peça (folga de
  até 0,15 m para chanfro/beirada) e cobre a maior parte dele: o que se vê é o que bloqueia.
- Cada material tem o nome do material do mapa (pedra_mural, bronze, ...): o Godot troca pelo
  material do mapa ao montar, então a paleta continua num lugar só (mapa_ilha.gd / mapa_modular.gd).
- Sombreamento chapado (faces planas) com chanfros: lê bem de cima a 50 graus e combina com o
  pixel art. UV por projeção de caixa em metros (1 UV = 1 m).
"""
import bpy, bmesh, math, os, sys, json, random
from mathutils import Vector, Matrix

RAIZ = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
SAIDA = os.path.join(RAIZ, "assets", "arena3d", "kit")


# ------------------------------------------------------------------ cena e materiais
def limpar():
    bpy.ops.wm.read_factory_settings(use_empty=True)


_MATS = {}
CORES = {   # só para o próprio Blender/preview; no jogo vale o material do mapa com o mesmo nome
    "pedra_mural": (0.6, 0.56, 0.5), "pedra_mural_escura": (0.42, 0.4, 0.42), "arenito": (0.66, 0.52, 0.38),
    "arenito_topo": (0.92, 0.88, 0.8), "marmore_ilha": (0.58, 0.55, 0.5), "basalto": (0.34, 0.32, 0.36),
    "bronze": (0.62, 0.48, 0.26), "madeira": (0.45, 0.3, 0.18), "telha_ilha": (0.62, 0.3, 0.22),
    "copa_ilha": (0.3, 0.5, 0.25), "moita": (0.07, 0.18, 0.09), "moita_clara": (0.11, 0.26, 0.12),
    "barril": (0.45, 0.17, 0.13), "runa": (0.3, 0.62, 0.72), "estandarte_ilha": (0.6, 0.12, 0.1),
}


def mat(nome):
    if nome not in _MATS:
        m = bpy.data.materials.new(nome)
        c = CORES.get(nome, (0.5, 0.5, 0.5))
        m.diffuse_color = (c[0], c[1], c[2], 1.0)
        _MATS[nome] = m
    return _MATS[nome]


class Peca:
    """Acumula a malha de uma peça num bmesh só, com um material por face."""

    def __init__(self, nome):
        self.nome = nome
        self.bm = bmesh.new()
        self.mats = []   # índice -> nome

    def _mi(self, m):
        if m not in self.mats:
            self.mats.append(m)
        return self.mats.index(m)

    def _adicionar(self, bm2, m):
        mi = self._mi(m)
        for f in bm2.faces:
            f.material_index = mi
        tmp = bpy.data.meshes.new("tmp")
        bm2.to_mesh(tmp)
        bm2.free()
        self.bm.from_mesh(tmp)
        bpy.data.meshes.remove(tmp)

    # caixa com chanfro: c = centro (x, y_sul_negativo, z), t = tamanho (x, y, z)
    # polimento: chanfro de 2 segmentos (aresta macia) a partir de 3,5 cm; abaixo disso, 1 segmento
    def caixa(self, c, t, m, chanfro=0.04, rot_z=0.0, rot_x=0.0, rot_y=0.0, seg=None):
        bm2 = bmesh.new()
        bmesh.ops.create_cube(bm2, size=1.0)
        bmesh.ops.scale(bm2, vec=Vector(t), verts=bm2.verts)
        ch = min(chanfro, min(t) * 0.45)
        if seg is None:
            seg = 2 if ch >= 0.035 else 1
        if ch > 0.002:
            bmesh.ops.bevel(bm2, geom=list(bm2.edges), offset=ch, segments=seg,
                            profile=0.6 if seg > 1 else 0.5, affect="EDGES")
        r = Matrix.Rotation(rot_x, 4, "X") @ Matrix.Rotation(rot_y, 4, "Y") @ Matrix.Rotation(rot_z, 4, "Z")
        bmesh.ops.transform(bm2, matrix=Matrix.Translation(Vector(c)) @ r, verts=bm2.verts)
        self._adicionar(bm2, m)

    def cilindro(self, c, r_base, r_topo, alt, m, lados=10, chanfro=0.0, eixo="Z", rot=0.0):
        bm2 = bmesh.new()
        bmesh.ops.create_cone(bm2, cap_ends=True, cap_tris=False, segments=lados,
                              radius1=r_base, radius2=r_topo, depth=alt)
        if chanfro > 0.0:
            bordas = [e for e in bm2.edges if abs(e.verts[0].co.z - e.verts[1].co.z) < 1e-4]
            bmesh.ops.bevel(bm2, geom=bordas, offset=chanfro, segments=2, profile=0.6, affect="EDGES")
        rr = Matrix.Identity(4)
        if eixo == "X":
            rr = Matrix.Rotation(math.pi / 2, 4, "Y")
        elif eixo == "Y":
            rr = Matrix.Rotation(math.pi / 2, 4, "X")
        rr = Matrix.Rotation(rot, 4, "Z") @ rr
        bmesh.ops.transform(bm2, matrix=Matrix.Translation(Vector(c)) @ rr, verts=bm2.verts)
        self._adicionar(bm2, m)

    def bolha(self, c, raios, m, sub=1, semente=0, bossa=0.12):
        """Massa orgânica (copa, moita): icosfera achatada com vértices empurrados."""
        rnd = random.Random(semente)
        bm2 = bmesh.new()
        bmesh.ops.create_icosphere(bm2, subdivisions=sub, radius=1.0)
        for v in bm2.verts:
            k = 1.0 + (rnd.random() - 0.5) * bossa * 2.0
            v.co = Vector((v.co.x * raios[0] * k, v.co.y * raios[1] * k, v.co.z * raios[2] * k))
        bmesh.ops.translate(bm2, vec=Vector(c), verts=bm2.verts)
        self._adicionar(bm2, m)

    def prisma_telhado(self, c, lx, ly, subida, beiral, m):
        """Telhado de duas águas com cumeeira ao longo de X; ly = profundidade (N-S)."""
        bm2 = bmesh.new()
        hx = lx * 0.5 + beiral
        hy = ly * 0.5 + beiral
        esp = 0.14
        pts = []
        for sx in (-1, 1):
            for (y, z) in ((-hy, 0.0), (0.0, subida), (hy, 0.0)):
                pts.append(bm2.verts.new((sx * hx, y, z)))
        # empena: faces de cima (duas águas) e de baixo, com espessura
        a0, a1, a2, b0, b1, b2 = pts
        baixo = [bm2.verts.new((v.co.x, v.co.y, v.co.z - esp)) for v in pts]
        c0, c1, c2, d0, d1, d2 = baixo
        bm2.faces.new((a0, a1, b1, b0))
        bm2.faces.new((a1, a2, b2, b1))
        bm2.faces.new((c1, c0, d0, d1))
        bm2.faces.new((c2, c1, d1, d2))
        bm2.faces.new((a0, b0, d0, c0))
        bm2.faces.new((b2, a2, c2, d2))
        bm2.faces.new((a0, c0, c1, a1))
        bm2.faces.new((a1, c1, c2, a2))
        bm2.faces.new((b1, d1, d0, b0))
        bm2.faces.new((b2, d2, d1, b1))
        bmesh.ops.recalc_face_normals(bm2, faces=bm2.faces)
        bmesh.ops.translate(bm2, vec=Vector(c), verts=bm2.verts)
        self._adicionar(bm2, m)

    def empena(self, c, lx, ly, subida, m):
        """Prisma triangular cheio ao longo de X (parede da empena debaixo do telhado)."""
        bm2 = bmesh.new()
        hx, hy = lx * 0.5, ly * 0.5
        tri = []
        for sx in (-1, 1):
            tri.append([bm2.verts.new((sx * hx, -hy, 0.0)), bm2.verts.new((sx * hx, hy, 0.0)),
                        bm2.verts.new((sx * hx, 0.0, subida))])
        a, b = tri
        bm2.faces.new(a)
        bm2.faces.new(list(reversed(b)))
        for i in range(3):
            j = (i + 1) % 3
            bm2.faces.new((a[i], b[i], b[j], a[j]))
        bmesh.ops.recalc_face_normals(bm2, faces=bm2.faces)
        bmesh.ops.translate(bm2, vec=Vector(c), verts=bm2.verts)
        self._adicionar(bm2, m)

    def finalizar(self):
        bm = self.bm
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0005)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        # UV por projeção de caixa (1 UV = 1 m)
        uv = bm.loops.layers.uv.new("UVMap")
        for f in bm.faces:
            n = f.normal
            ax = max(range(3), key=lambda i: abs(n[i]))
            for l in f.loops:
                p = l.vert.co
                if ax == 0:
                    l[uv].uv = (p.y, p.z)
                elif ax == 1:
                    l[uv].uv = (p.x, p.z)
                else:
                    l[uv].uv = (p.x, p.y)
        me = bpy.data.meshes.new(self.nome)
        bm.to_mesh(me)
        bm.free()
        for p in me.polygons:
            p.use_smooth = False
        for m in self.mats:
            me.materials.append(mat(m))
        ob = bpy.data.objects.new(self.nome, me)
        bpy.context.scene.collection.objects.link(ob)
        return ob


# ------------------------------------------------------------------ peças
# Convenção: y negativo = sul (frente, lado da câmera).

def blocos_parede(p, L, prof, z0, z1, m, semente, fiada=0.5, bloco=1.0, recuo=0.0, chanfro=0.05):
    """Cantaria: fiadas de blocos desencontrados com chanfro (silhueta e juntas legíveis)."""
    rnd = random.Random(semente)
    z = z0
    k = 0
    while z < z1 - 0.01:
        h = min(fiada, z1 - z)
        x = -L * 0.5
        desloc = (bloco * 0.5) if k % 2 else 0.0
        primeiro = True
        while x < L * 0.5 - 0.01:
            comp = bloco - (desloc if primeiro else 0.0)
            if comp <= 0.05:
                comp = bloco
            comp = min(comp, L * 0.5 - x)
            ressalto = (rnd.random() - 0.5) * 0.03   # variação controlada do plano da face
            p.caixa((x + comp * 0.5, 0.0, z + h * 0.5), (comp - 0.012, prof - recuo * 2 + ressalto, h - 0.012), m, chanfro)
            x += comp
            primeiro = False
        z += h
        k += 1


def muro_alto(L, variante="a"):
    p = Peca(f"muro_alto_{int(L)}")
    s = 11 if variante == "a" else 29
    p.caixa((0, 0, 0.15), (L, 1.0, 0.3), "pedra_mural_escura", 0.05)          # embasamento na pegada toda
    blocos_parede(p, L, 0.9, 0.3, 2.38, "arenito", s, fiada=0.52, bloco=1.0, chanfro=0.06)
    n = max(1, int(round(L / 2.0)))                                            # capeamento em lajes de 2 m
    for i in range(n):
        lx = (L + 0.12) / n
        p.caixa((-(L + 0.12) * 0.5 + lx * (i + 0.5), 0, 2.49), (lx - 0.03, 1.12, 0.22), "marmore_ilha", 0.07)
    p.caixa((0, 0, 2.34), (L + 0.04, 1.04, 0.07), "bronze", 0.015)            # filete de bronze sob o capeamento
    # pilastras discretas nas pontas (marcam o módulo ao encaixar paredes em fila)
    for sx in (-1, 1):
        p.caixa((sx * (L * 0.5 - 0.16), -0.47, 1.3), (0.3, 0.08, 2.0), "pedra_mural", 0.02)
        p.caixa((sx * (L * 0.5 - 0.16), 0.47, 1.3), (0.3, 0.08, 2.0), "pedra_mural", 0.02)
    if variante == "b":
        # desgaste: um bloco lascado e hera seca no pé (só leitura, sem mudar a silhueta)
        p.caixa((-L * 0.2, -0.47, 0.42), (0.6, 0.06, 0.22), "basalto", 0.02)
    return p.finalizar()


def muro_baixo(L, variante="a"):
    p = Peca(f"muro_baixo_{int(L)}")
    s = 5 if variante == "a" else 17
    p.caixa((0, 0, 0.11), (L, 1.0, 0.22), "pedra_mural_escura", 0.04)
    blocos_parede(p, L, 0.9, 0.22, 0.98, "pedra_mural", s, fiada=0.38, bloco=0.66, chanfro=0.06)
    p.caixa((0, 0, 0.95), (L + 0.03, 1.03, 0.05), "bronze", 0.012)           # filete sob o topo
    p.caixa((0, 0, 1.04), (L + 0.1, 1.1, 0.14), "basalto", 0.05)
    return p.finalizar()


def pilar(alt=2.8, nome="pilar"):
    p = Peca(nome)
    p.caixa((0, 0, 0.12), (1.0, 1.0, 0.24), "pedra_mural_escura", 0.02)       # plinto = pegada
    p.caixa((0, 0, 0.31), (0.9, 0.9, 0.14), "pedra_mural", 0.04)
    fuste = alt - 0.75
    p.caixa((0, 0, 0.38 + fuste * 0.5), (0.74, 0.74, fuste), "pedra_mural", 0.11)  # fuste chanfrado (lê octogonal)
    for z in (0.62, 0.38 + fuste - 0.22):
        p.caixa((0, 0, z), (0.82, 0.82, 0.08), "bronze", 0.02)              # anéis de bronze
    p.caixa((0, 0, alt - 0.3), (1.12, 1.12, 0.16), "marmore_ilha", 0.04)    # capitel em 2 degraus
    p.caixa((0, 0, alt - 0.12), (1.24, 1.24, 0.2), "marmore_ilha", 0.05)
    return p


def peca_pilar():
    return pilar().finalizar()


def arco_portao():
    p = Peca("arco_portao")
    for sx in (-1, 1):
        x = sx * 2.5
        p.caixa((x, 0, 0.14), (1.0, 1.0, 0.28), "pedra_mural_escura", 0.05)
        p.caixa((x, 0, 1.7), (0.82, 0.82, 2.84), "pedra_mural", 0.1)
        p.caixa((x, 0, 0.6), (0.9, 0.9, 0.1), "bronze", 0.02)
        p.caixa((x, 0, 3.0), (1.0, 1.0, 0.2), "marmore_ilha", 0.04)
        # mísulas que apoiam o lintel
        p.caixa((x - sx * 0.55, 0, 2.95), (0.3, 0.7, 0.3), "arenito_topo", 0.04)
    p.caixa((0, 0, 3.13), (6.36, 1.16, 0.07), "bronze", 0.02)              # filete sob o lintel
    p.caixa((0, 0, 3.42), (6.3, 1.1, 0.5), "marmore_ilha", 0.06)             # lintel
    p.caixa((0, 0, 3.45), (0.7, 1.18, 0.66), "arenito", 0.05)               # pedra de fecho
    for sx in (-1, 1):
        p.caixa((sx * 2.5, 0, 3.8), (0.46, 0.46, 0.26), "pedra_mural", 0.06)  # remates
    return p.finalizar()


def pedestal():
    p = Peca("pedestal")
    p.caixa((0, 0, 0.1), (1.0, 1.0, 0.2), "pedra_mural_escura", 0.05)
    p.caixa((0, 0, 0.55), (0.8, 0.8, 0.72), "pedra_mural", 0.08)
    p.caixa((0, 0, 0.94), (1.12, 1.12, 0.12), "marmore_ilha", 0.04)
    p.cilindro((0, 0, 1.06), 0.36, 0.42, 0.14, "bronze", 12, 0.02)            # braseiro (a chama é do Godot)
    return p.finalizar()


def altar_selo():
    p = Peca("altar_selo")
    p.caixa((0, 0, 0.12), (2.0, 2.0, 0.24), "pedra_mural_escura", 0.02)
    p.caixa((0, 0, 0.42), (1.7, 1.7, 0.36), "pedra_mural", 0.07)
    p.caixa((0, 0, 0.7), (1.86, 1.86, 0.2), "marmore_ilha", 0.05)
    p.caixa((0, 0, 0.83), (1.4, 1.4, 0.06), "bronze", 0.015)
    for a in range(4):
        ang = a * math.pi / 2 + math.pi / 4
        p.caixa((math.cos(ang) * 0.78, math.sin(ang) * 0.78, 0.42), (0.22, 0.22, 0.4), "bronze", 0.03)
    p.cilindro((0, 0, 0.96), 0.3, 0.22, 0.2, "pedra_mural", 8, 0.02)
    p.cilindro((0, 0, 1.36), 0.22, 0.02, 0.6, "runa", 6)                     # cristal do selo
    return p.finalizar()


def caixote():
    p = Peca("caixote")
    p.caixa((0, 0, 0.5), (0.94, 0.94, 0.94), "madeira", 0.04)
    for sy in (-1, 1):   # tábuas em X nas faces sul/norte
        for d in (-1, 1):
            p.caixa((0, sy * 0.48, 0.5), (1.18, 0.05, 0.1), "madeira", 0.015,
                    rot_y=d * math.atan2(0.8, 0.8))
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.caixa((sx * 0.46, sy * 0.46, 0.5), (0.1, 0.1, 1.0), "bronze", 0.02)  # cantoneiras
    return p.finalizar()


def barris():
    p = Peca("barris")
    for sx in (-1, 1):
        x = sx * 0.5
        p.cilindro((x, 0, 0.25), 0.4, 0.46, 0.5, "barril", 16, 0.02)
        p.cilindro((x, 0, 0.755), 0.459, 0.4, 0.49, "barril", 16, 0.02)  # 1 cm de folga, escondida pelo aro
        for z in (0.14, 0.5, 0.86):
            p.cilindro((x, 0, z), 0.47 if z == 0.5 else 0.43, 0.47 if z == 0.5 else 0.43, 0.06, "bronze", 16)
        p.cilindro((x, 0, 1.01), 0.36, 0.36, 0.03, "madeira", 16)
    return p.finalizar()


def casa(lx, ly, alt_parede, nome):
    p = Peca(nome)
    p.caixa((0, 0, 0.2), (lx, ly, 0.4), "pedra_mural_escura", 0.05)          # embasamento = pegada
    p.caixa((0, 0, 0.4 + (alt_parede - 0.4) * 0.5), (lx - 0.16, ly - 0.16, alt_parede - 0.4), "arenito", 0.04)
    for sx in (-1, 1):   # cunhais de pedra clara nos 4 cantos
        for sy in (-1, 1):
            p.caixa((sx * (lx * 0.5 - 0.17), sy * (ly * 0.5 - 0.17), alt_parede * 0.5 + 0.2),
                    (0.34, 0.34, alt_parede - 0.4), "pedra_mural", 0.03)
    p.caixa((0, 0, alt_parede + 0.1), (lx + 0.16, ly + 0.16, 0.2), "arenito_topo", 0.04)   # cornija
    # porta (sul) e janelas (leste/oeste) em relevo
    p.caixa((-lx * 0.2 if lx > 5 else 0, -ly * 0.5 - 0.02, 0.4 + 0.85), (1.1, 0.1, 1.7), "madeira", 0.03)
    p.caixa((-lx * 0.2 if lx > 5 else 0, -ly * 0.5 - 0.05, 2.2), (1.4, 0.12, 0.14), "bronze", 0.02)
    for sx in (-1, 1):
        p.caixa((sx * (lx * 0.5 + 0.02), 0, 1.6), (0.1, 0.8, 0.7), "madeira", 0.02)
    if lx > 5:
        p.caixa((lx * 0.1, -ly * 0.5 - 0.02, 1.6), (0.9, 0.1, 0.7), "madeira", 0.02)   # janela longe da arandela
        # arandela de bronze sob a chama do kit (pos Godot [1.6, 2.2, 2.2])
        p.caixa((1.6, -ly * 0.5 - 0.1, 2.08), (0.26, 0.26, 0.08), "bronze", 0.02)
        p.caixa((1.6, -ly * 0.5 - 0.04, 1.96), (0.08, 0.12, 0.24), "bronze", 0.01)
    subida = math.tan(math.radians(32)) * (ly * 0.5 + 0.3)
    # empenas fechadas: sem elas a 3/4 mostra o vão do telhado
    p.empena((0, 0, alt_parede + 0.2), lx - 0.1, ly - 0.1, math.tan(math.radians(32)) * (ly * 0.5 - 0.05) - 0.02, "arenito")
    p.prisma_telhado((0, 0, alt_parede + 0.2), lx, ly, subida, 0.3, "telha_ilha")
    # fiadas de telha (ripas) e cumeeira de bronze
    n = 4
    for i in range(1, n):
        t = i / n
        y = (ly * 0.5 + 0.3) * t
        z = alt_parede + 0.2 + subida * (1 - t) + 0.02
        for sy in (-1, 1):
            p.caixa((0, sy * y, z), (lx + 0.62, 0.08, 0.06), "telha_ilha", 0.0,
                    rot_x=-sy * math.radians(32))
    p.caixa((0, 0, alt_parede + 0.2 + subida + 0.02), (lx + 0.7, 0.3, 0.16), "bronze", 0.03)
    # chaminé
    p.caixa((lx * 0.3, ly * 0.15, alt_parede + 0.2 + subida * 0.6), (0.5, 0.5, 1.0), "pedra_mural", 0.03)
    return p.finalizar()


def torre_mirante():
    p = Peca("torre_mirante")
    p.caixa((0, 0, 0.2), (3.0, 3.0, 0.4), "pedra_mural_escura", 0.06)
    p.caixa((0, 0, 1.95), (2.7, 2.7, 3.1), "pedra_mural", 0.06)
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.caixa((sx * 1.3, sy * 1.3, 1.95), (0.5, 0.5, 3.1), "arenito", 0.05)   # contrafortes
    p.caixa((0, -1.36, 1.2), (1.0, 0.1, 1.9), "madeira", 0.03)                   # porta sul
    p.caixa((0, 0, 3.6), (3.5, 3.5, 0.24), "marmore_ilha", 0.05)                 # varanda
    for sx in (-1, 1):   # guarda-corpo da varanda
        p.caixa((sx * 1.62, 0, 3.9), (0.14, 3.3, 0.36), "bronze", 0.02)
        p.caixa((0, sx * 1.62, 3.9), (3.3, 0.14, 0.36), "bronze", 0.02)
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.caixa((sx * 1.3, sy * 1.3, 4.25), (0.22, 0.22, 0.9), "madeira", 0.02)
    subida = math.tan(math.radians(34)) * 1.9
    p.empena((0, 0, 4.7), 2.8, 2.8, math.tan(math.radians(34)) * 1.4 - 0.02, "arenito")   # empena fechada
    p.prisma_telhado((0, 0, 4.7), 3.0, 3.0, subida, 0.3, "telha_ilha")
    p.caixa((0, 0, 4.7 + subida + 0.04), (3.7, 0.3, 0.16), "bronze", 0.03)
    return p.finalizar()


def comporta():
    p = Peca("comporta")
    p.caixa((0, 0, 0.12), (6.0, 1.2, 0.24), "pedra_mural_escura", 0.05)
    for i in range(5):   # pranchas verticais da comporta
        p.caixa((-2.08 + i * 1.04, 0, 0.78), (1.0, 0.8, 1.08), "madeira", 0.03)
    for z in (0.5, 1.1):
        p.caixa((0, -0.42, z), (5.2, 0.08, 0.12), "bronze", 0.02)
    for sx in (-1, 1):
        p.caixa((sx * 2.75, 0, 1.15), (0.5, 1.2, 2.3), "pedra_mural", 0.06)
        p.caixa((sx * 2.75, 0, 2.38), (0.62, 1.3, 0.16), "marmore_ilha", 0.04)
    p.caixa((0, 0, 2.3), (6.2, 0.36, 0.2), "bronze", 0.04)                    # viga do guincho
    p.cilindro((0, 0, 2.3), 0.22, 0.22, 1.4, "madeira", 10, 0.0, eixo="X")    # tambor
    return p.finalizar()


def alavanca():
    p = Peca("alavanca")
    p.caixa((0, 0, 0.12), (1.0, 1.0, 0.24), "pedra_mural_escura", 0.05)
    p.caixa((0, 0, 0.42), (0.8, 0.8, 0.36), "pedra_mural", 0.06)
    p.caixa((0, 0, 0.64), (0.5, 0.3, 0.1), "bronze", 0.02)                    # trilho
    p.cilindro((0, -0.05, 1.0), 0.05, 0.05, 0.75, "bronze", 6)
    p.cilindro((0, -0.05, 1.42), 0.12, 0.12, 0.18, "barril", 8, 0.02)          # punho vermelho
    return p.finalizar()


def arvore():
    p = Peca("arvore")
    p.cilindro((0, 0, 0.12), 0.5, 0.46, 0.24, "madeira", 8, 0.03)              # raízes (dentro do 1 x 1)
    p.cilindro((0, 0, 1.6), 0.4, 0.26, 2.8, "madeira", 10)
    p.cilindro((0.3, 0.05, 2.6), 0.12, 0.06, 1.1, "madeira", 6, rot=0.0)       # galho
    # copa com o mesmo raio de leitura do kit (1,7 m): massa central + 5 lóbulos
    copa = [((0, 0, 3.55), (1.45, 1.45, 1.0)), ((0.95, 0.35, 3.3), (0.9, 0.85, 0.7)),
            ((-0.9, 0.45, 3.35), (0.9, 0.9, 0.7)), ((0.15, -0.95, 3.25), (0.9, 0.85, 0.65)),
            ((-0.55, -0.6, 3.9), (0.8, 0.8, 0.6)), ((0.2, 0.25, 4.25), (0.9, 0.9, 0.55))]
    for k, (c, r) in enumerate(copa):
        p.bolha(c, r, "copa_ilha", 2, 40 + k, 0.1)
    return p.finalizar()


def moita():
    """Enche a área de moita do kit (3,0 x 2,4 m) para o jogador ler onde se esconde."""
    p = Peca("moita")
    rnd = random.Random(7)
    tufos = [(0.0, 0.0, 0.85), (-0.85, 0.35, 0.62), (0.85, -0.3, 0.62), (-0.8, -0.5, 0.55),
             (0.8, 0.55, 0.55), (0.0, 0.75, 0.55), (0.0, -0.75, 0.55), (-1.15, -0.05, 0.42),
             (1.15, 0.05, 0.42)]
    for k, (x, y, r) in enumerate(tufos):
        x, y, r = x * 1.0, y * 1.02, r * 1.08   # borda visível = borda da regra (3,0 x 2,4 m)
        z = 0.28 + r * 0.3 + rnd.random() * 0.06
        p.bolha((x, y, z), (r * 1.05, r, r * 0.68), "moita_clara" if k % 3 == 1 else "moita", 2, 70 + k, 0.12)
    return p.finalizar()


def lanterna():
    p = Peca("lanterna")
    p.caixa((0, 0, 0.15), (0.6, 0.6, 0.3), "pedra_mural", 0.05)
    p.cilindro((0, 0, 0.85), 0.07, 0.06, 1.1, "pedra_mural_escura", 6)
    p.caixa((0, 0, 1.45), (0.34, 0.34, 0.34), "bronze", 0.04)
    p.cilindro((0, 0, 1.68), 0.24, 0.02, 0.16, "bronze", 6)
    return p.finalizar()


def degraus():
    p = Peca("degraus")
    p.caixa((0, 0.1, 0.04), (4.0, 0.8, 0.08), "marmore_ilha", 0.02)
    p.caixa((0, 0.2, 0.11), (3.8, 0.5, 0.08), "marmore_ilha", 0.02)
    for sx in (-1, 1):
        p.caixa((sx * 1.95, 0.15, 0.09), (0.14, 0.7, 0.18), "bronze", 0.02)
    return p.finalizar()


def placa_mirante():
    p = Peca("placa_mirante")
    for sy in (-1, 1):
        p.caixa((0, sy * 3.375, 0.02), (7.0, 0.25, 0.04), "bronze", 0.01)
        p.caixa((sy * 3.375, 0, 0.02), (0.25, 6.46, 0.04), "bronze", 0.01)   # sem tocar nas travessas
    for sx in (-1, 1):   # marcos de canto (só ornamento rente ao chão)
        for sy in (-1, 1):
            p.caixa((sx * 3.375, sy * 3.375, 0.05), (0.45, 0.45, 0.1), "marmore_ilha", 0.02)
    return p.finalizar()


PECAS = {
    "muro_alto_2": lambda v: muro_alto(2.0, v), "muro_alto_4": lambda v: muro_alto(4.0, v),
    "muro_baixo_2": lambda v: muro_baixo(2.0, v), "muro_baixo_4": lambda v: muro_baixo(4.0, v),
    "pilar": lambda v: peca_pilar(), "arco_portao": lambda v: arco_portao(),
    "pedestal": lambda v: pedestal(), "altar_selo": lambda v: altar_selo(),
    "caixote": lambda v: caixote(), "barris": lambda v: barris(),
    "casa_pequena": lambda v: casa(4.0, 4.0, 2.5, "casa_pequena"),
    "casa_grande": lambda v: casa(6.0, 4.0, 2.9, "casa_grande"),
    "torre_mirante": lambda v: torre_mirante(), "comporta": lambda v: comporta(),
    "alavanca": lambda v: alavanca(), "arvore": lambda v: arvore(), "moita": lambda v: moita(),
    "lanterna": lambda v: lanterna(), "degraus": lambda v: degraus(), "placa_mirante": lambda v: placa_mirante(),
}
VARIANTES = {"muro_alto_2": ["a", "b"], "muro_alto_4": ["a", "b"], "muro_baixo_2": ["a", "b"], "muro_baixo_4": ["a", "b"]}


def medir(ob):
    me = ob.data
    tris = sum(len(p.vertices) - 2 for p in me.polygons)
    xs = [v.co.x for v in me.vertices]
    ys = [v.co.y for v in me.vertices]
    zs = [v.co.z for v in me.vertices]
    chao = [v.co for v in me.vertices if v.co.z < 0.05]
    pegada = None
    if chao:
        # Godot: x = x, z = -y
        pegada = [round(min(c.x for c in chao), 3), round(min(-c.y for c in chao), 3),
                  round(max(c.x for c in chao), 3), round(max(-c.y for c in chao), 3)]
    bm = bmesh.new()
    bm.from_mesh(me)
    nao_manifold = sum(1 for e in bm.edges if not e.is_manifold)
    bm.free()
    return {"tris": tris, "caixa": [round(min(xs), 3), round(min(-y for y in ys), 3), round(min(zs), 3),
                                    round(max(xs), 3), round(max(-y for y in ys), 3), round(max(zs), 3)],
            "pegada_chao": pegada, "materiais": [m.name for m in me.materials],
            "arestas_abertas": nao_manifold, "uv": len(me.uv_layers) > 0}


def exportar(ob, caminho):
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.export_scene.gltf(filepath=caminho, export_format="GLB", use_selection=True,
                              export_apply=True, export_yup=True, export_materials="EXPORT",
                              export_normals=True, export_texcoords=True)


def main(nomes):
    os.makedirs(SAIDA, exist_ok=True)
    rel_caminho = os.path.join(SAIDA, "relatorio_kit.json")
    relatorio = json.load(open(rel_caminho)) if os.path.exists(rel_caminho) else {}
    for nome in nomes:
        for v in VARIANTES.get(nome, ["a"]):
            limpar()
            _MATS.clear()
            ob = PECAS[nome](v)
            sufixo = "" if v == "a" else "_" + v
            caminho = os.path.join(SAIDA, f"{nome}{sufixo}.glb")
            exportar(ob, caminho)
            relatorio[nome + sufixo] = medir(ob)
            print(f"kit: {nome}{sufixo} -> {relatorio[nome + sufixo]['tris']} tris, pegada {relatorio[nome + sufixo]['pegada_chao']}")
    with open(rel_caminho, "w") as f:
        json.dump(relatorio, f, ensure_ascii=False, indent=1, sort_keys=True)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    args = [a for a in args if not a.endswith(".py")]
    main(args if args else list(PECAS.keys()))
