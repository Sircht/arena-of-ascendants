# Props chunky da arena de 105 m, originais do projeto, modelados por código (Blender/bpy).
# Um GLB por bioma em assets/arena3d/biomas/<bioma>.glb, com uma malha por peça e a versão leve
# (<peca>_lod1). Tudo usa UM material: a cor pintada vai no vértice e o alfa diz qual quadro do atlas
# (assets/arena3d/biomas/atlas_props.png) dá a pincelada: 0 pedra, 1 folha, 2 madeira, 3 liso, 4 brilho.
# As duas UVs não são coordenadas: levam a cor do que pousa em cima da pedra (UV.xy, UV2.x) e quanto (UV2.y).
# Uso: python3 ferramentas/blender/props_biomas.py
# ONDE MUDAR: cores em PALETA; forma de cada peça na função com o nome dela.
# Bioma em PINTADOS usa a folhagem de folhas soltas, a lâmina clara e a pedra de quina marcada.
# Coordenadas como no Godot: x leste, y para cima, z sul. Base em y = 0, dentro da colisão do kit.
import json
import math
import os
import random
import struct
import sys
import numpy as np
import bpy
import bmesh
from mathutils import Vector, noise

R = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
SAIDA = R + "/assets/arena3d/biomas"
PEDRA, FOLHA, MADEIRA, LISO, BRILHO = range(5)

PINTADOS = {"jardim", "gelo", "deserto", "lava", "centro"}

PALETA = {   # pedra escura, pedra clara, topo (musgo/neve/areia/cinza), folha escura, folha clara, tronco, cristal escuro, cristal claro
    "jardim": dict(p0="6a5d49", p1="b9a37c", topo="8a9a55", f0="4a6a38", f1="a9b452", t0="5a4030", t1="9a7552", c0="5c6660", c1="a3a99a"),
    "gelo": dict(p0="5e6b84", p1="a6b5c8", topo="c3cbe6", f0="3f6468", f1="8fb0ac", t0="3f3a42", t1="766a68", c0="3f7fb0", c1="b9e6f5"),
    "deserto": dict(p0="8a6242", p1="cfa677", topo="dcbc8a", f0="7d6a35", f1="c2a552", t0="5d432f", t1="a07a54", c0="a06a42", c1="dcb47e"),
    "lava": dict(p0="3b353b", p1="746a6e", topo="8a7f82", f0="6b3428", f1="c06a42", t0="221e22", t1="4a4044", c0="7a1f1a", c1="ee6a3c"),
    "centro": dict(p0="675a47", p1="b9a37c", topo="c2b89f", f0="4a5c36", f1="98984e", t0="4a3a2e", t1="8a7050", c0="3a86a4", c1="9fe2ee"),
}

# construções: parede escura, parede clara, capa do muro (o que mais se vê de cima), telhado escuro, telhado claro, janela acesa.
# A capa contrasta com o chão do bioma: clara no jardim e na lava, escura no gelo e no deserto.
CONSTRUCAO = {
    "jardim": dict(m0="75654c", m1="b59f78", k="bda57a", r0="75574a", r1="ab8268", j="f0c465"),
    "gelo": dict(m0="666d7e", m1="9ba4b2", k="6c7486", r0="4a5160", r1="7c8698", j="ffd588"),
    "deserto": dict(m0="85603f", m1="c0915f", k="a3714a", r0="9a5f40", r1="c98a5c", j="ffcf7a"),
    "lava": dict(m0="544a4f", m1="87797d", k="aca0a2", r0="664540", r1="a07264", j="ff8a3c"),
    "centro": dict(m0="6b5c46", m1="b59f78", k="bfa87d", r0="2d4668", r1="567aa0", j="f0c465"),
}


def lin(h):
    v = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return Vector([c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4 for c in v])


class Peca:
    """Junta pedaços pintados numa malha só."""
    def __init__(self, bioma, semente):
        self.c = {k: lin(v) for k, v in {**PALETA[bioma], **CONSTRUCAO[bioma]}.items()}
        self.bioma = bioma
        self.r = random.Random(semente)
        self.v, self.f, self.cor = [], [], []
        self.capa = []                    # por canto: cor do que pousa em cima (musgo, neve, areia, cinza) e quanto
        self.nor, self.solta = [], []     # por face: normal pintada (ou None) e se some na versão leve
        self.pintado = bioma in PINTADOS

    def junta(self, bm, pinta, tile, normal=None, claras=()):
        bm.normal_update()
        base = len(self.v)
        bm.verts.index_update()
        for v in bm.verts:
            self.v.append(tuple(v.co))
        # quanto cada vértice olha para cima, já somando as faces vizinhas: o shader rasga a borda daí
        cobre = getattr(pinta, "cobre", None) if self.pintado else None
        cima = {}
        if cobre:
            for v in bm.verts:
                m = sum((f.normal for f in v.link_faces), Vector())
                cima[v.index] = max(0, m.normalized().y) * min(1, max(0, (v.co.y - .25) / .3)) if m.length > 1e-6 else 0
        for f in bm.faces:
            tom = self.r.uniform(-.07, .07)
            quina = self.pintado and f in claras and f.normal.y > -.1
            if self.pintado:
                tom = tom * .6 + (self.r.uniform(.14, .48) if quina else 0)    # quina gasta, mais clara
            self.nor.append(normal and [normal(v.co) for v in f.verts]); self.solta.append(False)
            self.f.append([base + v.index for v in f.verts])
            for v in f.verts:
                q, t = pinta(v.co, f.normal), tile
                if isinstance(q, tuple):
                    q, t = q
                q = q * (1 + tom)
                if quina:           # o sol pega primeiro na quina: luz quente
                    q = Vector((q.x * 1.14, q.y * 1.03, q.z * .84))
                self.cor.append((max(0, q.x), max(0, q.y), max(0, q.z), (t + .5) / 8))
                self.capa.append((*self.c["topo"], cima[v.index]) if cobre else (0, 0, 0, 0))
        bm.free()

    # --- tintas
    def pedra(self, alt, topo=.72, y0=0.0):
        c = self.c
        def f(p, n):
            h = min(1, max(0, (p.y - y0) / max(.1, alt)))
            q = c["p0"].lerp(c["p1"], .12 + .62 * h + .22 * max(0, n.y) + .08 * -n.x)
            if self.bioma == "deserto":     # camadas de arenito
                q = q * (1 + .10 * math.sin(p.y * 7.0 + p.x))
            if n.y > topo and p.y > .35 and not self.pintado:
                q = q.lerp(c["topo"], .85)
            return q
        f.cobre = True
        return f

    def grad(self, a, b, y0, y1):
        def f(p, n):
            h = min(1, max(0, (p.y - y0) / (y1 - y0)))
            return a.lerp(b, .15 + .6 * h + .25 * max(0, n.y))
        return f

    # --- entalhes
    def entalhe(self, linhas, eixo, larg=.06, cor=None):
        """Sulco cavado: fita escura e um fio de luz na beira de baixo, sem mexer na forma da peça.
        linhas: trechos ((x, y, z), (x, y, z)); eixo: para onde a face olha."""
        n, base = Vector(eixo), cor or self.c["k"]
        luz = Vector((.6, 0, .8)) if abs(n.y) > .5 else Vector((.35, -.9, 0)) if abs(n.z) > .5 else Vector((0, -.9, .35))
        ini, sorte = len(self.f), self.r.getstate()          # o entalhe não gasta a sorte: o resto da peça sai igual
        for tom, desvio, w in ((1.45, larg * .75, larg * .6), (.40, 0, larg)):
            for a, b in linhas:
                a, b = Vector(a), Vector(b)
                d = (b - a).normalized()
                lado = n.cross(d) * w / 2
                fora = luz * desvio + n * (.012 if desvio else .018)
                bm = bmesh.new()
                f = bm.faces.new([bm.verts.new(p + fora) for p in (a - d * w / 2 - lado, b + d * w / 2 - lado, b + d * w / 2 + lado, a - d * w / 2 + lado)])
                f.normal_update()
                if f.normal.dot(n) < 0:
                    f.normal_flip()
                self.junta(bm, lambda p, _n, tom=tom: base * tom, LISO, lambda p: n)
        self.r.setstate(sorte)
        self.solta[ini:] = [True] * (len(self.f) - ini)      # de longe e na sombra o entalhe nem é desenhado

    def moldura(self, meio, l, h, eixo, larg=.05, cor=None, sinal=None):
        """Quadro entalhado com um sinal no meio: "losango", "runa" ou nada."""
        n = Vector(eixo)
        u = Vector((0, 0, 1)) if abs(n.x) > .5 else Vector((1, 0, 0))
        v = Vector((0, 0, 1)) if abs(n.y) > .5 else Vector((0, 1, 0))
        q = lambda x, y: Vector(meio) + u * x * l / 2 + v * y * h / 2
        t = [(q(-1, -1), q(1, -1)), (q(1, -1), q(1, 1)), (q(1, 1), q(-1, 1)), (q(-1, 1), q(-1, -1))]
        e = min(l, h) * .29
        z = lambda x, y: Vector(meio) + u * x * e + v * y * e
        if sinal == "losango":
            t += [(z(-1, 0), z(0, -1)), (z(0, -1), z(1, 0)), (z(1, 0), z(0, 1)), (z(0, 1), z(-1, 0))]
        elif sinal == "runa":
            t += [(z(0, -1.2), z(0, 1.2)), (z(0, .9), z(.8, .2)), (z(0, .1), z(-.8, -.6))]
        self.entalhe(t, eixo, larg, cor)

    # --- formas
    def casco(self, pts, pinta, chanfro=.08, tile=PEDRA):
        bm = bmesh.new()
        for p in pts:
            bm.verts.new(p)
        g = bmesh.ops.convex_hull(bm, input=bm.verts)
        bmesh.ops.delete(bm, geom=[e for e in set(g["geom_interior"] + g["geom_unused"]) if isinstance(e, bmesh.types.BMVert)], context="VERTS")
        bmesh.ops.dissolve_limit(bm, angle_limit=.16, verts=bm.verts, edges=bm.edges)
        claras = set()
        if chanfro:
            claras = bmesh.ops.bevel(bm, geom=[e for e in bm.edges if e.calc_face_angle(0) > .35], offset=chanfro, segments=1, affect="EDGES", clamp_overlap=True)["faces"]
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        self.junta(bm, pinta, tile, None, set(claras) if tile == PEDRA else ())

    def rocha(self, cx, cz, l, p, h, y0=0.0, pinta=None, lados=7, fecha=.62, chanfro=.09):
        r, pts, fase = self.r, [], self.r.uniform(0, 1)
        for y, k in ((0, .97), (.42, 1.0), (.8, .84), (1, fecha)):
            for i in range(lados):
                a = (i + fase + r.uniform(-.2, .2)) * math.tau / lados
                e = 3.2   # quase retângulo: a base cobre a colisão
                s = (abs(math.cos(a)) ** e + abs(math.sin(a)) ** e) ** (-1 / e)
                q = k * r.uniform(.88, 1.0)
                hy = h * y * (r.uniform(.8, 1) if y == 1 else 1)
                pts.append((cx + math.cos(a) * s * l / 2 * q, y0 + hy, cz + math.sin(a) * s * p / 2 * q))
        if self.pintado and pinta is None and max(l, p, h) > .9:
            pts = self.lapida(pts, Vector((cx, y0 + h * .45, cz)), (l, h, p))
            chanfro = .05 + .02 * max(l, p, h)
        self.casco(pts, pinta or self.pedra(h, y0=y0), chanfro)

    def lapida(self, pts, meio, tam):
        """Corta lascas grandes do ovo: sobram poucos planos largos, com quina viva entre eles."""
        r, pts = self.r, [Vector(q) for q in pts]
        giro = r.uniform(0, math.tau)
        for i in range(6):
            a = giro + i * math.tau / 6 + r.uniform(-.3, .3)
            n = Vector((math.cos(a) / tam[0], r.uniform(.15, .75) / tam[1], math.sin(a) / tam[2])).normalized()
            d = max((q - meio).dot(n) for q in pts) * r.uniform(.76, .90)
            pts = [q - n * max(0, (q - meio).dot(n) - d) if q.y > .12 else q for q in pts]
        return pts

    def bloco(self, cx, cy, cz, l, h, p, giro=0.0, pinta=None, tile=PEDRA, chanfro=.06, torto=.04, alt=3.0):
        r, pts = self.r, []
        for sx in (-.5, .5):
            for sy in (-.5, .5):
                for sz in (-.5, .5):
                    x, z = sx * l * (1 - r.uniform(0, torto)), sz * p * (1 - r.uniform(0, torto))
                    pts.append((cx + x * math.cos(giro) - z * math.sin(giro), cy + h / 2 + sy * h * (1 - r.uniform(0, torto) * (sy > 0)), cz + x * math.sin(giro) + z * math.cos(giro)))
        self.casco(pts, pinta or self.pedra(alt, .8), chanfro, tile)

    def tubo(self, aneis, pinta, tile, lados=8, tampa=True):
        """aneis: [(centro, raio)] ligados em sequência."""
        bm, ant = bmesh.new(), None
        for n, (c, raio) in enumerate(aneis):
            c = Vector(c)
            d = (Vector(aneis[min(n + 1, len(aneis) - 1)][0]) - Vector(aneis[max(0, n - 1)][0])).normalized()
            u = d.cross(Vector((0, 0, 1)) if abs(d.z) < .9 else Vector((1, 0, 0))).normalized()
            w = d.cross(u)
            anel = [bm.verts.new(c + (u * math.cos(i * math.tau / lados) + w * math.sin(i * math.tau / lados)) * raio) for i in range(lados)]
            if ant:
                for i in range(lados):
                    bm.faces.new((ant[i], ant[(i + 1) % lados], anel[(i + 1) % lados], anel[i]))
            elif tampa:
                bm.faces.new(anel)
            ant = anel
        if tampa:
            bm.faces.new(ant)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        self.junta(bm, pinta, tile)

    def copa(self, c, raio, achata=.72, sub=2, folga=.26):
        """Bolota de folhas em gomos: icosfera amassada, clara em cima e escura embaixo."""
        if self.pintado:
            return self.folhagem(c, raio, achata)
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1)
        s = Vector((self.r.uniform(0, 50), self.r.uniform(0, 50), 0))
        for v in bm.verts:
            k = 1 + folga * noise.cell(v.co * 2.3 + s) + folga * .8 * noise.noise(v.co * 1.7 + s)
            v.co = Vector(c) + Vector((v.co.x, v.co.y * achata, v.co.z)) * raio * k * .86
        a, b = self.c["f0"], self.c["f1"]
        def tinta(p, n):
            k = .5 + .5 * n.y
            q = a.lerp(b, min(1, .08 + .8 * k * k + .18 * noise.noise(p * 1.3 + s)))
            return q.lerp(self.c["topo"], .8) if self.bioma == "gelo" and n.y > .45 else q
        self.junta(bm, tinta, FOLHA)

    def folhagem(self, c, raio, achata=.72):
        """Copa pintada: miolo escuro e folhas soltas por cima. A luz segue a bolota, não cada folha."""
        c, r = Vector(c), self.r
        a, b = self.c["f0"], self.c["f1"]
        escuro = a * (.72 if raio > .8 else 1.0)       # o musgo e a hera são rasos: sem miolo escuro
        if raio <= .8:
            a, b = a.lerp(b, .25), b.lerp(self.c["topo"], .4 if self.bioma != "lava" else 0)
        def fofo(p):
            d = p - c
            return (Vector((d.x, d.y / achata, d.z)).normalized() + Vector((0, .35, 0))).normalized()
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=2 if raio > .8 else 1, radius=1)
        s = Vector((r.uniform(0, 50), r.uniform(0, 50), 0))
        for v in bm.verts:
            v.co = c + Vector((v.co.x, v.co.y * achata, v.co.z)) * raio * (.84 + .12 * noise.noise(v.co * 1.7 + s))
        self.junta(bm, lambda p, n: escuro.lerp(a, max(0, fofo(p).y)), FOLHA, fofo)
        n = int(30 + 128 * raio * raio) if raio > .8 else int(26 + 50 * raio)
        ini = len(self.f)
        for i in range(n):
            y = 1 - 1.62 * (i + .5) / n         # quase nada embaixo, onde a câmera não vê
            an = i * 2.39996 + r.uniform(-.25, .25)
            k = math.sqrt(max(0, 1 - y * y))
            d = Vector((math.cos(an) * k, y, math.sin(an) * k))
            o = c + Vector((d.x, d.y * achata, d.z)) * raio * r.uniform(.84, .98)
            desce = (Vector((d.x, -.25, d.z)) + Vector((r.uniform(-.6, .6), r.uniform(-.2, .2), r.uniform(-.6, .6)))).normalized()
            comp = r.uniform(.36, .54) if raio > .8 else r.uniform(.20, .30)
            lado = d.cross(desce).normalized() * comp * .36
            fim = o + desce * comp + d * comp * .16
            meio = o + desce * comp * .45 + d * comp * .20
            luz = max(0, min(1, (.16 if raio > .8 else .34) + .62 * max(0, d.y) - .18 * d.x - .10 * d.z + r.uniform(-.13, .13)))
            q0, q1 = escuro.lerp(b, luz * .55), a.lerp(b, min(1, luz + .12))
            if self.bioma == "gelo" and d.y > .45:      # neve pousada em cima
                q0, q1 = q0.lerp(self.c["topo"], .6), self.c["topo"]
            normal = (Vector((d.x, d.y / achata, d.z)).normalized() + Vector((0, .35, 0))).normalized()
            self.folha(o, meio, fim, lado, d, q0, q1, normal)
        self.solta[ini:] = [True] * (len(self.f) - ini)

    def folha(self, o, meio, fim, lado, d, q0, q1, normal):
        """Uma folha solta (losango) virada para d, com a cor indo do pé à ponta."""
        bm = bmesh.new()
        v = [bm.verts.new(p) for p in (o, meio + lado, fim, meio - lado)]
        f = bm.faces.new(v)
        f.normal_update()
        if f.normal.dot(d) < 0:
            f.normal_flip()
        cor = {0: q0, 1: q0.lerp(q1, .6), 2: q1}
        self.junta(bm, lambda p, _n: cor[0 if (p - o).length < 1e-4 else 2 if (p - fim).length < 1e-4 else 1], FOLHA, lambda p: normal)

    def lamina(self, x, z, h, larg, giro, inclina, a, b, tile=FOLHA, y0=0.0):
        d, n = Vector((math.cos(giro), 0, math.sin(giro))), Vector((-math.sin(giro), 0, math.cos(giro)))
        o = Vector((x, y0, z))
        p = [o - d * larg / 2, o + d * larg / 2, o + d * larg * .4 + n * inclina * .4 + Vector((0, h * .6, 0)),
             o - d * larg * .4 + n * inclina * .4 + Vector((0, h * .6, 0)), o + n * inclina + Vector((0, h, 0))]
        bm = bmesh.new()
        v = [bm.verts.new(q) for q in p]
        bm.faces.new((v[0], v[1], v[2], v[3])); bm.faces.new((v[3], v[2], v[4]))
        if self.pintado:    # duas faces e luz vinda do chão: a lâmina nunca fica preta
            w = [bm.verts.new(q) for q in p]
            bm.faces.new((w[3], w[2], w[1], w[0])); bm.faces.new((w[4], w[2], w[3]))
            cima = (Vector((0, 1, 0)) + n * .25 * (1 if inclina > 0 else -1)).normalized()
            self.junta(bm, lambda q, _n: (a * .85).lerp(b, min(1, max(0, (q.y - y0) / h)) ** 1.2), LISO, lambda q: cima)
            return
        self.junta(bm, lambda q, _n: a.lerp(b, min(1, max(0, (q.y - y0) / h))), tile)

    def prisma(self, base, dir, raio, comp, a, b, lados=6, tile=BRILHO):
        base, d = Vector(base), Vector(dir).normalized()
        pts = []
        u = d.cross(Vector((0, 0, 1))).normalized(); w = d.cross(u)
        f = self.r.uniform(0, 1)
        for k, q in ((0, .8), (.68, 1.0)):
            for i in range(lados):
                an = (i + f) * math.tau / lados
                pts.append(base + d * comp * k + (u * math.cos(an) + w * math.sin(an)) * raio * q)
        pts.append(base + d * comp + u * raio * .12)
        alto = base.y + comp
        self.casco([(q.x, max(0, q.y), q.z) for q in pts], lambda p, n: a.lerp(b, min(1, max(0, .1 + .6 * p.y / alto + .35 * n.y + .15 * -n.x))), .03, tile)


# ------------------------------------------------------------------ peças do kit
def rocha_p(q):
    q.rocha(-.2, 0, 1.6, 1.5, 1.0); q.rocha(.62, .12, .74, 1.2, .62)

def tronco(q):
    c = q.c
    if q.bioma in ("jardim", "gelo", "lava"):
        q.tubo([((-1.5, .46, 0), .44), ((-.4, .5, .04), .47), ((.7, .46, -.02), .43), ((1.5, .43, 0), .4)], q.grad(c["t0"], c["t1"], 0, .95), MADEIRA, 9)
        q.bloco(0, 0, 0, 2.94, .3, .94, 0, q.grad(c["t0"], c["t0"], 0, 1), MADEIRA)
        q.tubo([((.5, .7, 0), .16), ((.75, 1.0, .1), .1)], q.grad(c["t0"], c["t1"], .4, 1), MADEIRA, 6)
        if q.bioma == "gelo":
            q.rocha(-.4, 0, 1.7, .5, .2, .84, lambda p, n: c["topo"], 7, .5, .03)
        if q.bioma == "jardim":
            q.copa((-1.0, .86, .1), .36, .4, 1)
    else:
        q.bloco(-.7, 0, 0, 1.56, .8, .96, .02); q.bloco(.8, 0, .02, 1.36, .62, .94, -.03); q.bloco(.2, .6, 0, 1.1, .34, .7, .2)

def rocha_m(q):
    q.rocha(-.12, -.1, 1.76, 1.8, 1.8); q.rocha(.62, .6, .74, .78, .75)

def rocha_g(q):
    q.rocha(-.75, -.25, 2.4, 2.5, 3.1, lados=8); q.rocha(1.0, .1, 1.95, 2.3, 2.1); q.rocha(-1.2, 1.0, 1.5, .98, 1.2); q.rocha(.5, 1.1, 1.0, .78, .7)
    if q.bioma == "jardim":
        q.copa((1.0, 2.15, .1), .62, .45, 1); q.copa((-1.1, 1.25, 1.0), .4, .5, 1)
    elif q.bioma == "gelo":
        q.prisma((.9, 1.8, .2), (.35, 1, .1), .3, 1.3, q.c["c0"], q.c["c1"]); q.prisma((1.3, 1.6, .3), (.8, 1, .3), .2, .9, q.c["c0"], q.c["c1"])
    elif q.bioma == "lava":
        for x, z, h in ((.9, .2, 1.1), (1.35, .4, .7)):
            q.prisma((x, 1.85, z), (.3, 1, .15), .2, h, q.c["c0"], q.c["c1"], 5)

def ruina_baixa(q, l):
    n, x = int(l / .95), -l / 2
    passo = l / n
    q.bloco(0, 0, 0, l - .06, .32, .97)
    for i in range(n):
        alto = q.r.choice((.42, .55, .68))
        q.bloco(x + passo * (i + .5), .3, 0, passo * .97, alto, .82, q.r.uniform(-.03, .03))
        q.moldura((x + passo * (i + .5), .3 + alto, 0), passo * .60, .46, (0, 1, 0), .05, q.c["p1"] * .8, "losango" if i % 2 else None)
    q.bloco(x + passo * .8, .86, 0, passo * .8, .22, .74, .06)
    musgo(q, [(x + .5, .75, .3), (-x - .6, .65, -.2)], .3)

def ruina_baixa_2(q): ruina_baixa(q, 2.0)
def ruina_baixa_4(q): ruina_baixa(q, 4.0)

def musgo(q, pontos, r):
    if q.bioma in ("jardim", "centro"):
        for p in pontos:
            q.copa(p, r * q.r.uniform(.8, 1.2), .45, 1)

def ruina_alta_4(q):
    q.bloco(0, 0, 0, 3.94, .45, .97)
    alturas = [5, 5, 4, 3] if q.r.random() < .5 else [4, 5, 5, 3]
    for k in range(5):
        desl = .5 if k % 2 else 0
        for i in range(4):
            if k < alturas[i]:
                x = -1.47 + i * .98 + (desl * .3)
                x = max(-1.46, min(1.46, x))
                q.bloco(x, .44 + k * .54, 0, .95, .53, .84 - .02 * k, q.r.uniform(-.025, .025))
                if (i + k) % 2:
                    for z in (-1, 1):
                        q.moldura((x, .70 + k * .54, z * (.425 - .01 * k)), .60, .28, (0, 0, z), .045, q.c["p1"] * .8)
    q.bloco(-.9, .44 + 5 * .54 - .02, 0, 1.4, .2, .95, .03)
    musgo(q, [(1.4, 2.1, 0), (-1.2, 3.15, .1)], .36)

def coluna(q):
    q.bloco(0, 0, 0, .98, .34, .98)
    for z in (-1, 1):
        q.moldura((0, .17, z * .49), .66, .14, (0, 0, z), .04, q.c["p1"] * .8)
    y = .32
    for i in range(4):
        h = q.r.uniform(.6, .72)
        rr = .39 - .012 * i
        dx, dz = q.r.uniform(-.03, .03), q.r.uniform(-.03, .03)
        q.tubo([((dx, y, dz), rr * .94), ((dx, y + .05, dz), rr), ((dx, y + h - .05, dz), rr), ((dx + (.09 if i == 3 else 0), y + h, dz), rr * .9)], q.pedra(3.2, .8), PEDRA, 9)
        y += h
    if q.bioma == "centro":
        q.bloco(0, y - .02, 0, .94, .24, .94)
    else:
        q.casco([(-.3, y - .05, -.3), (.3, y - .05, -.25), (.25, y - .05, .3), (-.3, y - .05, .25), (-.22, y + .5, -.15), (-.05, y + .42, .1), (.2, y + .1, .1)], q.pedra(3.2, .8), .05)
    musgo(q, [(.2, .42, .3), (-.1, y + .1, 0)], .26)

def arco_ruina(q):
    for s in (-1, 1):
        q.bloco(s * 2.5, 0, 0, .98, .4, .98)
        for k in range(5):
            q.bloco(s * 2.5, .39 + k * .56, 0, .84 - .02 * (k % 2), .55, .86, q.r.uniform(-.02, .02), alt=4.6)
        q.bloco(s * 2.5, 3.18, 0, 1.0, .22, .98, alt=4.6)
        for z in (-1, 1):
            q.moldura((s * 2.5, 1.7, z * .43), .50, 2.0, (0, 0, z), .05, q.c["p1"] * .8, "runa")
    n = 9
    for i in range(n):
        a = math.pi * (i + .5) / n
        if q.bioma != "centro" and i == 6:
            continue
        x, y = math.cos(a) * 2.42, 3.35 + math.sin(a) * .95
        l = 1.02
        pts = []
        for da in (-.5, .5):
            b = math.pi * (i + .5 + da * .95) / n
            for rr, ry in ((2.05, .62), (2.85, 1.3)):
                for z in (-.42, .42):
                    pts.append((math.cos(b) * rr, 3.38 + math.sin(b) * ry, z))
        q.casco(pts, q.pedra(4.8, .8), .05)
    ouro = lin("b8904a")
    q.bloco(0, 4.45, 0, .62, .34, .98, 0, q.grad(ouro * .6, ouro, 4.4, 4.8), LISO)
    musgo(q, [(-2.3, 3.5, 0), (2.5, .5, .3)], .36)

def cristal_g(q):
    c = q.c
    if q.bioma in ("gelo", "lava", "centro"):
        q.rocha(-.45, -.4, 1.1, 1.15, .8); q.rocha(.5, .42, .96, 1.1, .6); q.rocha(-.5, .55, .96, .85, .5); q.rocha(.55, -.5, .85, .95, .7)
        for x, z, dx, dz, r, h in ((0, 0, .06, .02, .5, 3.0), (.42, .18, .45, .1, .33, 1.9), (-.42, .12, -.5, .12, .3, 1.7), (.1, -.4, .1, -.5, .28, 1.5), (-.05, .48, -.1, .5, .26, 1.25)):
            q.prisma((x, .15, z), (dx, 1, dz), r, h, c["c0"], c["c1"])
    elif q.bioma == "deserto":
        for y, l, h in ((0, 1.96, .8), (.76, 1.55, .7), (1.42, 1.7, .55), (1.93, 1.15, .6), (2.5, .8, .5)):
            q.rocha(q.r.uniform(-.05, .05), 0, l, l, h, y, q.pedra(3, .75), 7, .9, .1)
    else:
        q.rocha(0, 0, 1.9, 1.9, .7); q.rocha(0, 0, 1.25, 1.0, 2.9, lados=6, fecha=.55); q.copa((.5, .75, .5), .45, .5, 1); q.copa((-.1, 2.8, 0), .4, .4, 1)
        ouro = lin("b8904a"); q.bloco(0, 1.5, .47, .4, .4, .08, .1, q.grad(ouro * .6, ouro, 1.4, 2), LISO)

def pinheiro(q):
    """Pinheiro carregado: saias de gomos de neve grossos e redondos, com o verde escuro só nas frestas."""
    c, r = q.c, q.r
    escuro, neve = c["f0"] * .7, c["topo"] * 1.02
    fria, beira = lin("b0b7d6"), lin("8993bb")       # sombra da neve: azul puxado para o roxo
    q.tubo([((0, .8, 0), 1.3), ((0, 2.6, 0), .82), ((0, 4.2, 0), .36), ((0, 5.2, 0), .05)], lambda p, n: escuro, FOLHA, 9)
    ini = len(q.f)
    for k, (y, raio, h) in enumerate(((.80, 1.95, 1.25), (1.72, 1.56, 1.2), (2.64, 1.18, 1.15), (3.50, .82, 1.1), (4.30, .48, 1.1))):
        n = int(4 + raio * 3.0)
        for i in range(n):
            a = (i + .5 * (k % 2) + r.uniform(-.12, .12)) * math.tau / n
            d, u = Vector((math.cos(a), 0, math.sin(a))), Vector((-math.sin(a), 0, math.cos(a)))
            meia, longe = math.pi * raio / n * .98, raio * r.uniform(.86, 1.08)
            baixo = r.uniform(-.20, .08)
            bm, linhas = bmesh.new(), []
            # do tronco à ponta: quanto anda para fora, quanto desce, largura e o quanto o gomo estufa
            for fora, alto, larg, fofo in ((.12, 1.0, .30, .02), (.58, .60, .80, .20), (.90, .14, .98, .20), (1.02, -.12, .52, .03), (.84, -.24, .46, -.02)):
                meio = d * longe * fora + Vector((0, y + h * alto + baixo * fora, 0))
                linhas.append([bm.verts.new(meio + u * meia * larg * s + (Vector((0, fofo, 0)) + d * fofo * .5) * (1 if s == 0 else 0)) for s in (-1, 0, 1)])
            for l0, l1 in zip(linhas, linhas[1:]):
                for j in range(2):
                    bm.faces.new((l0[j], l0[j + 1], l1[j + 1], l1[j]))
            pe, tom = y - .10 * h, r.uniform(.94, 1.06)
            def tinta(p, _n, d=d, u=u, pe=pe, h=h, meia=meia, tom=tom):
                t = max(0, min(1, (p.y - pe) / h))
                miolo = 1 - min(1, abs(p.dot(u)) / meia) * .45
                q0 = beira if t < .02 else fria.lerp(neve, max(0, min(1, (.70 + 1.2 * t) * miolo)))
                if t > .5:          # por baixo da saia de cima é sempre sombra
                    q0 = q0.lerp(beira * .8, min(1, (t - .5) / .35))
                return q0 * tom
            q.junta(bm, tinta, LISO, lambda p, d=d, u=u, meia=meia: (d * 1.0 + Vector((0, .6, 0)) + u * (p.dot(u) / meia) * .7).normalized())
    q.solta[ini:] = [True] * (len(q.f) - ini)

def arvore_g(q):
    c, r = q.c, q.r
    casca = q.grad(c["t0"], c["t1"], 0, 3.0)
    q.rocha(0, 0, 1.46, 1.46, .22, 0, casca, 8, .7, .05)
    if q.bioma == "gelo":
        q.tubo([((0, 0, 0), .42), ((0, 1.2, 0), .3), ((0, 4.6, 0), .1)], casca, MADEIRA, 7)
        if q.pintado:
            return pinheiro(q)
        for y, raio, h in ((1.0, 1.75, 1.7), (2.05, 1.42, 1.5), (3.05, 1.08, 1.35), (4.0, .7, 1.5)):
            n, bm, giro = 9, bmesh.new(), r.uniform(0, 1)
            topo = bm.verts.new((0, y + h, 0))
            fora = [bm.verts.new((math.cos((i + giro) * math.tau / n / 2) * raio * (1 if i % 2 == 0 else .74), y - (.18 if i % 2 == 0 else -.1), math.sin((i + giro) * math.tau / n / 2) * raio * (1 if i % 2 == 0 else .74))) for i in range(2 * n)]
            meio = [bm.verts.new((v.co.x * .52, y + h * .42, v.co.z * .52)) for v in fora]
            baixo = bm.verts.new((0, y + .25, 0))
            for i in range(2 * n):
                k = (i + 1) % (2 * n)
                bm.faces.new((fora[i], fora[k], meio[k], meio[i])); bm.faces.new((meio[i], meio[k], topo)); bm.faces.new((fora[k], fora[i], baixo))
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            def tinta(p, n, y=y, h=h):
                k = (p.y - y) / h
                q0 = c["f0"].lerp(c["f1"], max(0, min(1, .2 + .5 * n.y)))
                return q0.lerp(c["topo"], .85 if n.y > .2 and k > .3 else .15) if n.y > 0 else c["f0"] * .7
            q.junta(bm, tinta, FOLHA)
        return
    # tronco torto com raízes grossas
    pts = [((0, 0, 0), .52), ((.05, .5, .02), .4), ((.18, 1.3, -.05), .33), ((.02, 2.2, .06), .29), ((-.12, 3.0, 0), .25)]
    q.tubo(pts, casca, MADEIRA, 9)
    for i in range(5):
        a = i * math.tau / 5 + r.uniform(-.2, .2)
        d = Vector((math.cos(a), 0, math.sin(a)))
        q.tubo([(d * .2 + Vector((0, .62, 0)), .2), (d * .46 + Vector((0, .24, 0)), .17), (d * .7 + Vector((0, .06, 0)), .06)], casca, MADEIRA, 6)
    galhos = [(1.2, 3.5, .3), (-1.35, 3.4, -.25), (.2, 3.7, -1.1), (-.2, 3.3, 1.0)]
    for g in galhos:
        q.tubo([((-.02, 2.3, .05), .2), (Vector(g) * .55 + Vector((0, 1.15, 0)), .14), (g, .08)], casca, MADEIRA, 6)
    if q.bioma in ("jardim", "centro"):
        for g, k in zip(galhos + [(0, 4.5, 0)], (1.3, 1.35, 1.15, 1.2, 1.5)):
            q.copa((g[0], g[1] + .35, g[2]), k)
    elif q.bioma == "deserto":     # acácia seca: copas chatas e ralas
        for g, k in zip(galhos, (1.1, 1.2, .95, .9)):
            q.copa((g[0], g[1] + .25, g[2]), k, .34, 2, .4)
    else:                          # queimada: galhos nus e poucas folhas em brasa
        for g in galhos:
            v = Vector(g)
            q.tubo([(v, .08), (v * 1.18 + Vector((0, .3, 0)), .03)], casca, MADEIRA, 5)
            q.copa((g[0] * 1.05, g[1] + .15, g[2] * 1.05), .62, .5, 1, .4)
        q.copa((-.1, 4.2, 0), .8, .5, 2, .4)

def barris_b(q):
    mad, mad2, ferro = lin("4f3524"), lin("93663f"), lin("4a4c55")
    for x, z, r, h in ((-.52, 0, .46, 1.05), (.5, -.02, .47, .98)):
        q.tubo([((x, 0, z), r * .84), ((x, h * .28, z), r * .98), ((x, h * .72, z), r * .98), ((x, h, z), r * .84)], q.grad(mad, mad2, 0, h), MADEIRA, 10)
        for y in (.2, .74):
            q.tubo([((x, h * y, z), r * 1.02), ((x, h * y + .09, z), r * 1.04)], q.grad(ferro * .7, ferro, 0, h), LISO, 10)
    q.bloco(0, 0, 0, 1.9, .1, .94, 0, q.pedra(3), alt=3)

def estandarte(q):
    mad, ouro, azul, azul2 = lin("4a3524"), lin("c09a50"), lin("1f3152"), lin("37548a")
    q.bloco(0, 0, 0, .98, .5, .98)
    q.tubo([((0, .3, 0), .08), ((0, 4.1, 0), .06)], q.grad(mad, mad * 1.8, 0, 4), MADEIRA, 6)
    q.casco([(0, 4.45, 0), (-.12, 4.12, 0), (.12, 4.12, 0), (0, 4.12, .1), (0, 4.12, -.1), (0, 4.0, 0)], q.grad(ouro * .6, ouro, 4, 4.4), .0, LISO)
    q.tubo([((-.62, 3.82, .06), .05), ((.62, 3.82, .06), .05)], q.grad(ouro * .6, ouro, 3.7, 3.9), LISO, 6)
    bm = bmesh.new()
    lin_ = []
    for k in range(6):
        y = 3.8 - k * .42
        z = .12 + .07 * math.sin(k * 1.3)
        lin_.append([bm.verts.new((x, y - (.28 if k == 5 and abs(x) < .1 else 0), z + .03 * math.cos(x * 6))) for x in (-.54, -.44, 0, .44, .54)])
    for a, b in zip(lin_, lin_[1:]):
        for i in range(4):
            bm.faces.new((a[i], b[i], b[i + 1], a[i + 1]))
    q.junta(bm, lambda p, n: ouro if abs(p.x) > .5 or p.y < 1.75 else azul.lerp(azul2, (p.y - 1.6) / 2.2), LISO)
    q.casco([(0, 3.25, .2), (-.24, 2.95, .2), (.24, 2.95, .2), (0, 2.65, .2), (0, 2.95, .26)], q.grad(ouro * .7, ouro, 2.6, 3.3), 0, LISO)

def moita_alta(q):
    c, r = q.c, q.r
    a, b = c["f0"], c["f1"]
    for i in range(120):
        x, z = r.uniform(-1.4, 1.4), r.uniform(-1.1, 1.1)
        if (abs(x) / 1.45) ** 3 + (abs(z) / 1.15) ** 3 > 1:
            continue
        q.lamina(x, z, r.uniform(.75, 1.3), r.uniform(.14, .22), r.uniform(-.7, .7) + (math.pi if r.random() < .5 else 0), r.uniform(-.35, .35), a * r.uniform(.8, 1.1), b * r.uniform(.8, 1.1))
    for x, z in ((-.8, .3), (.7, -.3), (0, .5)):
        q.copa((x, .22, z), .55, .5, 1)
    if q.bioma in ("jardim", "gelo"):
        flor = lin("d8c268" if q.bioma == "jardim" else "dbe8f0")
        for i in range(9):
            x, z = r.uniform(-1.1, 1.1), r.uniform(-.8, .8)
            q.casco([(x + dx, 1.05 + dy, z + dz) for dx, dy, dz in ((.08, 0, 0), (-.08, 0, 0), (0, 0, .08), (0, 0, -.08), (0, .08, 0))], lambda p, n: flor, 0, LISO)


# ------------------------------------------------------------------ enfeites sem colisão
def tufo(q):
    a, b, r = q.c["f0"], q.c["f1"], q.r
    for i in range(9):
        q.lamina(r.uniform(-.2, .2), r.uniform(-.2, .2), r.uniform(.22, .46), .09, r.uniform(0, 6.28), r.uniform(-.2, .2), a, b)

def enfeite(q):
    """Flores (jardim), cristalzinhos (gelo), seixos (deserto), brasas (lava)."""
    r, c = q.r, q.c
    if q.bioma in ("jardim", "centro"):
        flor = [lin("dcc766"), lin("e4e2da")]
        for i in range(5):
            x, z, h = r.uniform(-.35, .35), r.uniform(-.35, .35), r.uniform(.16, .3)
            q.lamina(x, z, h, .05, r.uniform(0, 6), 0, c["f0"], c["f1"])
            f = flor[i % 2]
            q.casco([(x + .07, h, z), (x - .07, h, z), (x, h, z + .07), (x, h, z - .07), (x, h + .05, z)], lambda p, n: f, 0, LISO)
    elif q.bioma in ("gelo", "lava"):
        for i in range(3):
            q.prisma((r.uniform(-.2, .2), 0, r.uniform(-.2, .2)), (r.uniform(-.5, .5), 1, r.uniform(-.5, .5)), .09, r.uniform(.3, .55), c["c0"], c["c1"], 5)
    else:
        for i in range(4):
            q.rocha(r.uniform(-.4, .4), r.uniform(-.3, .3), r.uniform(.16, .34), r.uniform(.16, .3), r.uniform(.1, .2), 0, None, 6, .7, .02)

# ------------------------------------------------------------------ construções e corredores
def pintura(q, a, b, alt):
    return q.grad(q.c[a], q.c[b], 0, alt)

def capa(q):
    """Cor da capa do muro: lisa, com a borda de cima mais clara."""
    return lambda p, n: q.c["k"] * (1.12 if n.y > .6 else .72)

def gasto(q, cx, y, cz, l, p):
    """O que o bioma deixa em cima da construção: musgo, neve, areia ou brasa."""
    if q.bioma in ("jardim", "centro"):
        q.copa((cx, y, cz), .34, .4, 1)
    elif q.bioma == "gelo":
        q.rocha(cx, cz, l, p, .13, y, lambda v, n: q.c["topo"], 7, .75, .03)
    elif q.bioma == "deserto":
        q.rocha(cx, cz, l, p, .10, y, lambda v, n: q.c["topo"] * .9, 7, .5, .03)
    else:
        q.bloco(cx, y - .02, cz, l * .8, .05, .16, .2, lambda v, n: q.c["c1"], BRILHO, .01)

def muro(q, comp):
    """Muro de corredor: rodapé, fiadas de pedra, pilar nas pontas e capa que contrasta com o chão."""
    pedra = pintura(q, "m0", "m1", 2.1)
    q.bloco(0, 0, 0, comp - .04, .36, .97, 0, pedra, torto=.01)
    vao = comp - 1.5
    n = max(1, round(vao / 1.1))
    for k in range(3):
        desl = (k % 2) * .5
        for i in range(n + (k % 2)):
            a, b = max(0, (i - desl) / n), min(1, (i + 1 - desl) / n)
            q.bloco(-vao / 2 + vao * (a + b) / 2, .34 + k * .53, 0, vao * (b - a) - .03, .52, .74, q.r.uniform(-.012, .012), pedra)
    m = max(1, round(vao / 1.5))
    for i in range(m):
        q.bloco(-vao / 2 + vao * (i + .5) / m, 1.9, 0, vao / m - .03, .24, .96, q.r.uniform(-.012, .012), capa(q))
        q.moldura((-vao / 2 + vao * (i + .5) / m, 2.14, 0), vao / m - .36, .62, (0, 1, 0), .05)
    for s in (-1, 1):       # pilar da ponta: diz de cima onde o muro acaba e a porta começa
        x = s * (comp / 2 - .47)
        q.bloco(x, .3, 0, .84, 1.75, .88, 0, pedra, torto=.02)
        q.bloco(x, 2.02, 0, .92, .28, .98, 0, capa(q), torto=.02)
        q.moldura((x, 2.30, 0), .62, .66, (0, 1, 0), .06, None, "losango")
        for z in (-1, 1):
            q.moldura((x, 1.22, z * .44), .52, 1.2, (0, 0, z), .05, q.c["m1"] * .8, "runa")
        q.moldura((x + s * .42, 1.22, 0), .54, 1.2, (s, 0, 0), .05, q.c["m1"] * .8, "runa")
    gasto(q, -comp * .16, 2.13, .05, 1.3, .8)
    if comp > 4:
        gasto(q, comp * .26, 2.13, -.1, .9, .7)

def muro_6(q): muro(q, 6.0)
def muro_3(q): muro(q, 3.0)

def porta(q, x, z, l=1.1, h=1.75):
    mad = q.grad(q.c["t0"], q.c["t1"], 0, 2)
    q.bloco(x, .1, z, l, h, .16, 0, mad, MADEIRA, .02, .01)
    q.bloco(x, h + .08, z + .03, l + .4, .2, .26, 0, capa(q), torto=.02)
    for s in (-1, 1):
        q.bloco(x + s * (l / 2 + .1), 0, z + .02, .2, h + .1, .22, 0, capa(q), torto=.02)

def janela(q, x, y, z, giro=0.0):
    q.bloco(x, y - .07, z, .82, .82, .12, giro, capa(q), torto=.01, chanfro=.02)
    q.bloco(x, y, z, .6, .66, .2, giro, lambda p, n: q.c["j"], BRILHO, .01, .0)

def telhado(q, l, p, y, h, beiral=.28):
    """Duas águas com fileiras de telha; a cumeeira corre no sentido L-O e se lê de cima."""
    a, b = q.c["r0"], q.c["r1"]
    L_, P_ = l + 2 * beiral, p / 2 + beiral
    q.casco([(sx * l / 2, y, sz * p / 2) for sx in (-1, 1) for sz in (-1, 1)] + [(sx * l / 2, y + h * .92, 0) for sx in (-1, 1)], pintura(q, "m0", "m1", y + h), .02)
    filas = 5
    for s in (-1, 1):
        for k in range(filas):
            z0, z1 = P_ * (1 - k / filas), P_ * (1 - (k + 1) / filas) - .06
            y0, y1 = y - .12 + (h + .12) * k / filas, y - .12 + (h + .12) * (k + 1) / filas
            n = round(L_ / .95)
            for i in range(n):
                x0 = -L_ / 2 + L_ * (i + (.5 if k % 2 else 0)) / n
                x1 = min(L_ / 2, x0 + L_ / n - .03)
                if k % 2 and i == 0:
                    x0 = -L_ / 2
                d = q.r.uniform(0, .05)
                pts = [(x, yy + e, s * zz) for x in (x0, x1) for zz, yy in ((z0, y0), (max(0, z1), y1)) for e in (0, .16 + d if zz == z0 else .10)]
                tom = q.r.uniform(.1, 1)
                # neve inteira perto da cumeeira, com a beirada ondulada; telha solta virava xadrez na câmera
                neve = q.bioma == "gelo" and k + .5 > 1.7 + 1.2 * math.sin(x0 * 1.35 + s)
                q.casco(pts, lambda v, nn, tom=tom, neve=neve: q.c["topo"] * (.97 if nn.y > .3 else .7) if neve else a.lerp(b, min(1, tom * .55 + .4 * max(0, nn.y))) * (1.0 if s > 0 else .86), 0)
    n = 6
    for i in range(n):      # cumeeira
        q.bloco(-L_ / 2 + L_ * (i + .5) / n, y + h - .02, 0, L_ / n - .03, .24, .42, 0, capa(q), torto=.03)

def corpo(q, l, p, h):
    pedra = pintura(q, "m0", "m1", h)
    q.bloco(0, 0, 0, l - .04, .42, p - .04, 0, pintura(q, "m0", "m0", 1), torto=.005)
    q.bloco(0, .3, 0, l - .24, h - .3, p - .24, 0, pedra, torto=.005)
    for sx in (-1, 1):      # cunhais de pedra nas quinas
        for sz in (-1, 1):
            for k in range(3):
                e = .62 if k % 2 else .46
                q.bloco(sx * (l / 2 - .02 - e / 2), .4 + k * (h - .4) / 3, sz * (p / 2 - .02 - (.98 - e) / 2), e, (h - .4) / 3 - .02, 1.08 - e, 0, capa(q), torto=.01)

def terraco(q, l, p, y):
    """Casa do deserto: laje plana com platibanda, claraboia em cúpula e toldo listrado."""
    q.bloco(0, y - .05, 0, l - .1, .16, p - .1, 0, lambda v, n: q.c["topo"] * (.92 if n.y > .5 else .6), torto=.005)
    for s in (-1, 1):
        q.bloco(0, y, s * (p / 2 - .17), l - .04, .46, .32, 0, capa(q), torto=.005)
        q.bloco(s * (l / 2 - .17), y, 0, .32, .46, p - .5, 0, capa(q), torto=.005)
        for t in (-1, 1):
            q.bloco(s * (l / 2 - .28), y + .1, t * (p / 2 - .28), .54, .66, .54, 0, capa(q), torto=.03)
    r = min(l, p) * .24
    q.tubo([((l * .16, y, -p * .1), r), ((l * .16, y + .35, -p * .1), r), ((l * .16, y + .75, -p * .1), r * .72), ((l * .16, y + .98, -p * .1), r * .2)],
           lambda v, n: q.c["r0"].lerp(q.c["r1"], min(1, .3 + .8 * max(0, n.y))), LISO, 12)
    creme, azul = lin("d9c9a4"), lin("35608a")
    for i in range(6):
        x = -l * .36 + i * .36
        q.bloco(x, y + .5, p * .16, .34, .06, p * .42, 0, lambda v, n, i=i: creme if i % 2 else azul, LISO, .01, .0)
    for x in (-l * .36 - .1, -l * .36 + 1.9):
        for z in (-p * .03, p * .35):
            q.tubo([((x, y, z), .05), ((x, y + .54, z), .05)], q.grad(q.c["t0"], q.c["t1"], y, y + .5), MADEIRA, 5)

def chamine(q, x, z, y, h):
    q.bloco(x, y, z, .84, h, .84, 0, pintura(q, "m0", "m1", y + h), torto=.02)
    q.bloco(x, y + h - .04, z, 1.0, .2, 1.0, 0, capa(q), torto=.02)
    if q.bioma == "lava":
        q.bloco(x, y + h + .1, z, .56, .1, .56, 0, lambda v, n: q.c["j"], BRILHO, .02)

def casa(q, l, p, h, sobe):
    corpo(q, l, p, h)
    porta(q, -.2 if l > 5 else 0, p / 2 - .1)
    for x in ((-l * .34, l * .28) if l > 5 else (l * .32,)):
        janela(q, x, h * .42, p / 2 - .1)
    for s in (-1, 1):
        janela(q, s * (l / 2 - .1), h * .42, 0, math.pi / 2)
    if q.bioma == "deserto":
        terraco(q, l, p, h)
        return
    telhado(q, l, p, h, sobe)
    chamine(q, l * .27, -p * .2, h + .2, sobe + (.5 if q.bioma == "lava" else .25))
    if q.bioma in ("jardim", "centro"):
        for x, z in ((-l * .4, p * .3), (-l * .3, p * .36), (l * .42, -p * .3)):
            q.copa((x, h + sobe * (1 - abs(z) / (p / 2 + .28)) + .12, z), .42, .5, 1)

def casa_m(q): casa(q, 6.0, 5.0, 2.35, 1.2)
def casa_p(q): casa(q, 4.0, 4.0, 2.2, 1.05)

def torre(q):
    pedra = pintura(q, "m0", "m1", 4.6)
    q.bloco(0, 0, 0, 2.96, .5, 2.96, 0, pintura(q, "m0", "m0", 1), torto=.005)
    for k in range(5):
        l = 2.62 - .05 * k
        q.bloco(0, .46 + k * .74, 0, l, .73, l, q.r.uniform(-.015, .015), pedra, torto=.015, alt=5)
        if k in (1, 4):     # faixa entalhada em volta da torre
            for z in (-1, 1):
                q.moldura((0, .82 + k * .74, z * l / 2), 1.9, .34, (0, 0, z), .06, q.c["m1"] * .8)
                q.moldura((z * l / 2, .82 + k * .74, 0), 1.9, .34, (z, 0, 0), .06, q.c["m1"] * .8)
    q.bloco(0, 4.12, 0, 2.96, .26, 2.96, 0, capa(q), torto=.01)
    janela(q, 0, 2.9, 1.28); porta(q, 0, 1.36, .9, 1.6)
    if q.bioma in ("deserto", "lava"):      # ameias; na lava, uma fogueira acesa no alto
        for sx in (-1, 0, 1):
            for sz in (-1, 0, 1):
                if sx or sz:
                    q.bloco(sx * 1.16, 4.36, sz * 1.16, .6, .56, .6, 0, capa(q), torto=.03)
        if q.bioma == "lava":
            q.rocha(0, 0, 1.3, 1.3, .4, 4.36); q.prisma((0, 4.6, 0), (.1, 1, .05), .34, .8, q.c["c0"], q.c["c1"], 5); q.prisma((.3, 4.6, .2), (.5, 1, .3), .2, .55, q.c["c0"], q.c["c1"], 5)
        else:
            q.tubo([((0, 4.34, 0), .8), ((0, 4.7, 0), .8), ((0, 5.1, 0), .55), ((0, 5.36, 0), .12)], lambda v, n: q.c["r0"].lerp(q.c["r1"], min(1, .3 + .8 * max(0, n.y))), LISO, 12)
    else:                                   # telhado de quatro águas com ponta dourada
        for k in range(4):
            a, b = 1.66 * (1 - k / 4), 1.66 * (1 - (k + 1) / 4) + .1
            y = 4.36 + k * .26
            q.casco([(sx * r_, yy, sz * r_) for r_, yy in ((a, y), (a, y + .08), (b, y + .3)) for sx in (-1, 1) for sz in (-1, 1)],
                    lambda v, n, k=k: q.c["topo"] if q.bioma == "gelo" and k > 1 else q.c["r0"].lerp(q.c["r1"], min(1, .15 + .7 * max(0, n.y) + .12 * k)), .03)
        ouro = lin("b8904a")
        q.tubo([((0, 5.3, 0), .16), ((0, 5.62, 0), .03)], q.grad(ouro * .6, ouro, 5.2, 5.6), LISO, 6)


def ilhota(q):
    """Ilha flutuante de fundo, raio 1 (a cena aumenta)."""
    r, pts = q.r, []
    for y, k in ((0, 1.0), (-.12, 1.02), (-.6, .62), (-1.15, .24), (-1.5, .05)):
        for i in range(9):
            a = (i + r.uniform(-.25, .25)) * math.tau / 9
            pts.append((math.cos(a) * k * r.uniform(.85, 1), y, math.sin(a) * k * r.uniform(.85, 1)))
    c = q.c
    q.casco(pts, lambda p, n: c["topo"] * .9 if n.y > .7 else c["p0"].lerp(c["p1"], max(0, min(1, 1 + p.y * .8 - .2 * n.x))), .04)
    for x, z, s in ((-.35, -.1, .42), (.4, .2, .3), (.1, -.5, .34)):
        q.rocha(x, z, s, s * .8, s * .9, 0, None, 6, .6, .03)
    if q.bioma in ("jardim", "deserto"):
        q.tubo([((.1, 0, 0), .07), ((.14, .4, 0), .05)], q.grad(c["t0"], c["t1"], 0, .4), MADEIRA, 6)
        q.copa((.12, .58, 0), .34, .7, 1)
    else:
        for dx in (-.3, .1, .5):
            q.prisma((.15 + dx * .3, 0, 0), (dx, 1, .1), .08, .55 - abs(dx) * .3, c["c0"], c["c1"], 5)


KIT = [rocha_p, tronco, rocha_m, rocha_g, ruina_baixa_2, ruina_baixa_4, ruina_alta_4, coluna, arco_ruina, cristal_g, arvore_g, barris_b, estandarte, moita_alta]
SOLTAS = [tufo, enfeite, ilhota]
CONSTRUCOES = [muro_6, muro_3, casa_m, casa_p, torre]   # no fim: a semente das outras peças não muda


def malha(q, sem_soltas=False):
    """(posições, normais, cores) por canto de triângulo, com sombreado facetado."""
    pos, cor, nor, k = [], [], [], 0
    for f, pintada, solta in zip(q.f, q.nor, q.solta):
        c = [a + b for a, b in zip(q.cor[k:k + len(f)], q.capa[k:k + len(f)])]
        k += len(f)
        if solta and sem_soltas:
            continue
        nada = (0.0, 0.0, 0.0)
        g = [tuple(p) for p in pintada] if pintada else [nada] * len(f)
        for i in range(1, len(f) - 1):
            pos += [q.v[f[0]], q.v[f[i]], q.v[f[i + 1]]]
            cor += [c[0], c[i], c[i + 1]]
            nor += [g[0], g[i], g[i + 1]]
    return normais(np.array(pos), np.array(cor), np.array(nor))


def normais(pos, cor, pintadas=None):
    t = pos.reshape(-1, 3, 3)
    n = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])
    area = np.linalg.norm(n, axis=1)
    ok = area > 1e-7
    n = np.repeat(n[ok] / area[ok, None], 3, axis=0)
    if pintadas is not None:
        g = pintadas.reshape(-1, 3, 3)[ok].reshape(-1, 3)
        n = np.where(np.abs(g).sum(1, keepdims=True) > 0, g, n)
    return t[ok].reshape(-1, 3), n, cor.reshape(-1, 3, cor.shape[-1])[ok].reshape(-1, cor.shape[-1])


def leve(pos, cor, ralo=False):
    """Versão leve (LOD): funde vértices próximos até sobrar perto de 40 por cento dos triângulos.
    Mato (ralo) só perde lâminas: fundir viraria um borrão."""
    if ralo:
        fica = np.repeat(np.arange(len(pos) // 9) % 5 < 2, 9)
        n = len(fica)
        return normais(pos[:n][fica] * [1, 1, 1], cor[:n][fica])
    alvo = len(pos) // 3 * .4
    saida = (pos, cor)
    for passo in np.arange(.02, 1.2, .02):
        ch = np.round(pos / passo).astype(int)
        _, inv = np.unique(ch, axis=0, return_inverse=True)
        inv = inv.ravel()
        cont = np.bincount(inv)
        media = np.stack([np.bincount(inv, pos[:, i]) / cont for i in range(3)], 1)
        media[:, 1] = np.where(np.bincount(inv, pos[:, 1] < .02) > 0, 0, media[:, 1])
        t = inv.reshape(-1, 3)
        ok = (t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])
        if ok.sum() < alvo * .5:
            break   # passou do ponto: fica com a versão anterior
        saida = (media[inv].reshape(-1, 3, 3)[ok].reshape(-1, 3), cor.reshape(-1, 3, cor.shape[-1])[ok].reshape(-1, cor.shape[-1]))
        if ok.sum() <= alvo:
            break
    return normais(*saida)


def grava_glb(caminho, malhas):
    """GLB mínimo: um nó por peça, sem material (o jogo põe o dele)."""
    buf, vistas, acess, meshes = b"", [], [], []
    for nome, (pos, nor, cor) in malhas:
        cor = np.hstack([cor, np.zeros((len(cor), 8 - cor.shape[1]))])     # malha sem capa (ilhas ao longe, estátua)
        # junta cantos iguais para reaproveitar vértices
        linha = np.round(np.hstack([pos, nor, cor]), 4)
        u, inv = np.unique(linha, axis=0, return_inverse=True)
        blocos = [(u[:, :3].astype("<f4"), 5126, "VEC3", 34962), (u[:, 3:6].astype("<f4"), 5126, "VEC3", 34962),
                  ((np.clip(u[:, 6:10], 0, 1) * 65535).round().astype("<u2"), 5123, "VEC4", 34962),
                  (u[:, 10:12].astype("<f4"), 5126, "VEC2", 34962), (u[:, 12:14].astype("<f4"), 5126, "VEC2", 34962), (inv.ravel().astype("<u2"), 5123, "SCALAR", 34963)]
        ids = []
        for dado, tipo, forma, alvo in blocos:
            b = dado.tobytes()
            vistas.append({"buffer": 0, "byteOffset": len(buf), "byteLength": len(b), "target": alvo})
            a = {"bufferView": len(vistas) - 1, "componentType": tipo, "count": len(dado), "type": forma}
            if forma == "VEC4":
                a["normalized"] = True
            if not ids:
                a["min"], a["max"] = dado.min(0).tolist(), dado.max(0).tolist()
            acess.append(a); ids.append(len(acess) - 1)
            buf += b + b"\0" * (-len(b) % 4)
        meshes.append({"name": nome, "primitives": [{"attributes": {"POSITION": ids[0], "NORMAL": ids[1], "COLOR_0": ids[2], "TEXCOORD_0": ids[3], "TEXCOORD_1": ids[4]}, "indices": ids[5]}]})
    g = {"asset": {"version": "2.0", "generator": "props_biomas.py"}, "scene": 0, "scenes": [{"nodes": list(range(len(meshes)))}],
         "nodes": [{"name": m["name"], "mesh": i} for i, m in enumerate(meshes)], "meshes": meshes, "accessors": acess, "bufferViews": vistas,
         "buffers": [{"byteLength": len(buf)}]}
    j = json.dumps(g, separators=(",", ":")).encode()
    j += b" " * (-len(j) % 4)
    with open(caminho, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(j) + len(buf)) + struct.pack("<I4s", len(j), b"JSON") + j + struct.pack("<I4s", len(buf), b"BIN\0") + buf)


def main():
    # python3 ferramentas/blender/props_biomas.py -- jardim   refaz só um bioma
    pedidos = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else list(PALETA)
    total = {}
    for b, bioma in enumerate(PALETA):
        if bioma not in pedidos:
            continue
        lista = []
        for n, forma in enumerate(KIT + SOLTAS + CONSTRUCOES):
            q = Peca(bioma, 100 * n + b)
            forma(q)
            cheia = malha(q)
            miolo = malha(q, True) if any(q.solta) else cheia
            pouca = leve(miolo[0], miolo[2], forma in (moita_alta, tufo))
            lista += [(forma.__name__, cheia), (forma.__name__ + "_lod1", pouca)]
            total.setdefault(forma.__name__, []).append((len(cheia[0]) // 3, len(pouca[0]) // 3))
        grava_glb(f"{SAIDA}/{bioma}.glb", lista)
    for k, v in total.items():
        print(f"{k:14s} triângulos (cheia, leve) {v}")


if __name__ == "__main__":
    main()
