# Arca das cartas (o baú que cai na Ascensão), original do projeto, modelada por código (Blender/bpy).
#   assets/arena3d/bau/bau_cartas.glb
#     corpo ... nogueira escura entre quatro marcos de pedra rúnica; oca por dentro
#     tampa ... gira na dobradiça de trás: a origem (0, 0, 0) desta malha É a dobradiça
#     leito ... fundo de luz de dentro da arca
#     carta ... a carta que sobe quando a arca abre
# Uso: python3 ferramentas/blender/bau_cartas.py [arquivo de saída]
# Mesma classe e mesma pintura das pedras e árvores do mapa (props_biomas.py). O que é pintado como BRILHO acende
# na cor que o jogo mandar (shaders/bau_pintado.gdshader): âmbar fechada, cor da raridade depois de aberta.
# O selo do sol na frente é metade do corpo, metade da tampa: abrir a arca parte o selo.
# Coordenadas como no Godot: x leste, y para cima, z para a câmera. MUDOU ALTURA ou FUNDO: mude também
# "dobradica_m" em data/bau_3d.json (o script mostra o valor).
import math, os, sys
import bpy  # precisa vir antes do bmesh
import bmesh
from mathutils import Vector
import props_biomas as pb
from props_biomas import Peca, malha, leve, lin, grava_glb, PEDRA, MADEIRA, LISO, BRILHO

SAIDA = sys.argv[1] if len(sys.argv) > 1 else pb.R + "/assets/arena3d/bau/bau_cartas.glb"
L, P = 1.50, 1.04            # largura e fundo na boca (m)
BASE, ALTURA = .16, .80      # chão da arca e altura da boca
SOBE = .46                   # quanto a tampa sobe no meio
NOG0, NOG1 = lin("3a2418"), lin("8d5c37")
OURO0, OURO1 = lin("5e3f24"), lin("cda062")
PED0, PED1 = lin("46506a"), lin("a9b3c6")
ACESO = Vector((1, 1, 1))    # a cor vem do jogo
SINAIS = [   # os mesmos sinais inventados das pontes
    [[(0, -.5), (.45, -.2), (0, .1), (-.45, -.2), (0, -.5)], [(0, .1), (0, .5)]],
    [[(-.5, -.1), (0, -.5), (.5, -.1)], [(-.5, .3), (0, -.1), (.5, .3)]],
]


def tinta(a, b, y0, y1, tom=1.0):
    return lambda p, n: a.lerp(b, max(0, min(1, .10 + .45 * (p.y - y0) / (y1 - y0) + .42 * max(0, n.y) + .12 * max(0, n.z)))) * tom


def ouro(y0=0, y1=1.0):
    return tinta(OURO0, OURO1, y0, y1, 1.05)


def viga(q, a, b, pinta, tile, chanfro=.02):
    """caixa entre dois retângulos (4 pontos cada)"""
    q.casco(list(a) + list(b), pinta, chanfro, tile)


def aceso(q, tracos, centro, u, v, n, larg):
    """risco de luz encaixado num sulco escuro: a linha acende na cor do jogo"""
    c, u, v, n = Vector(centro), Vector(u), Vector(v), Vector(n)
    for cor, w, fora, tile in ((NOG0 * .45, larg * 2.1, .010, LISO), (ACESO, larg, .016, BRILHO)):
        for t in tracos:
            for a, b in zip(t, t[1:]):
                a, b = c + u * a[0] + v * a[1], c + u * b[0] + v * b[1]
                d = (b - a).normalized()
                s = n.cross(d) * w / 2
                bm = bmesh.new()
                f = bm.faces.new([bm.verts.new(p + n * fora) for p in (a - d * w / 2 - s, b + d * w / 2 - s, b + d * w / 2 + s, a - d * w / 2 + s)])
                f.normal_update()
                if f.normal.dot(n) < 0:
                    f.normal_flip()
                q.junta(bm, lambda p, _n: cor, tile)


def meio_sol(q, cima, y, z):
    """metade do selo: disco de ouro com raios; cima = metade que vai na tampa"""
    s = 1 if cima else -1
    arco = [math.pi * k / 6 for k in range(7)]
    disco = lambda r, za, zb: [(math.cos(a) * r, y + s * math.sin(a) * r, w) for a in arco for w in (za, zb)]
    for k in range(5):
        a = math.pi * (k + .5) / 5
        d, t = Vector((math.cos(a), s * math.sin(a), 0)), Vector((-math.sin(a), s * math.cos(a), 0))
        o = Vector((0, y, z))
        r1 = .335 if k % 2 == 0 else .285
        q.casco([o + d * .19 + t * .055, o + d * .19 - t * .055, o + d * r1, o + d * .19 + t * .055 + Vector((0, 0, .06)),
                 o + d * .19 - t * .055 + Vector((0, 0, .06)), o + d * r1 + Vector((0, 0, .025))], ouro(y - .3, y + .3), 0, LISO)
    q.casco(disco(.215, z - .02, z + .075), ouro(y - .25, y + .25), .018, LISO)
    q.casco(disco(.135, z + .05, z + .085), lambda p, n: NOG0 * .6, 0, LISO)
    q.casco(disco(.105, z + .06, z + .115), lambda p, n: ACESO, .012, BRILHO)


def corpo(q):
    r = q.r
    nog = lambda tom: tinta(NOG0, NOG1, 0, ALTURA, tom)
    abre = lambda y: .86 + .14 * (y - BASE) / (ALTURA - BASE)        # a arca abre para cima
    e = .085
    cortes = [BASE, BASE + .21, BASE + .43, ALTURA]
    for i, (y0, y1) in enumerate(zip(cortes, cortes[1:])):
        y1 -= .012
        for s in (-1, 1):        # frente e trás, depois os lados
            tom = r.uniform(.86, 1.12)
            viga(q, [(x * L / 2 * abre(y), y, s * (P / 2 * abre(y) - d)) for x in (-1, 1) for y in (y0, y1) for d in (0, e)], [], nog(tom), MADEIRA, .022)
            viga(q, [(s * (L / 2 * abre(y) - d), y, z * (P / 2 * abre(y) - .02)) for z in (-1, 1) for y in (y0, y1) for d in (0, e)], [], nog(tom * .95), MADEIRA, .022)
    q.bloco(0, BASE - .05, 0, L * .84, .10, P * .84, 0, lambda p, n: NOG0 * .7, MADEIRA, .02, 0)
    # cinta de ouro na boca e no pé
    for y, h, k in ((ALTURA - .065, .075, 1.0), (BASE - .02, .09, .875)):
        for s in (-1, 1):
            q.bloco(0, y, s * (P / 2 * k + .005), L * k, h, .06, 0, ouro(), LISO, .016, 0)
            q.bloco(s * (L / 2 * k + .005), y, 0, .06, h, P * k, 0, ouro(), LISO, .016, 0)
    # marcos de pedra nos cantos: mais altos que a boca, inclinados para fora, com ponta lascada e anel de ouro
    for sx in (-1, 1):
        for sz in (-1, 1):
            pts = []
            for y, w, fora in ((0, .150, -.035), (.10, .140, -.03), (ALTURA + .10, .105, .055), (ALTURA + .27, .012, .085)):
                cx, cz = sx * (L / 2 + fora), sz * (P / 2 + fora)
                pts += [(cx + a * w * r.uniform(.93, 1.04), y, cz + b * w * r.uniform(.93, 1.04)) for a in (-1, 1) for b in (-1, 1)]
            q.casco(pts, tinta(PED0, PED1, 0, ALTURA + .25), .030, PEDRA)
            q.bloco(sx * (L / 2 + .035), ALTURA - .09, sz * (P / 2 + .035), .275, .085, .275, 0, ouro(), LISO, .02, 0)
            q.bloco(sx * (L / 2 - .02), .0, sz * (P / 2 - .02), .36, .11, .36, 0, tinta(PED0, PED1, -.1, .3), PEDRA, .035, .05)
            if sz > 0:
                aceso(q, [[(a * .13, b * .20) for a, b in t] for t in SINAIS[sx > 0]], (sx * (L / 2 + .002), .43, P / 2 + .131), (1, 0, 0), (0, 1, .10), (0, 0, 1), .022)
    # tirantes de ouro na frente, com cravos
    for x in (-.40, .40):
        q.casco([(x + a * .055, y, P / 2 * abre(y) + d) for a in (-1, 1) for y in (BASE, ALTURA - .04) for d in (-.01, .035)], ouro(), .012, LISO)
        for y in (.30, .56):
            q.rocha(x, P / 2 * abre(y) + .035, .07, .06, .07, y - .035, lambda p, n: OURO1, 6, .8, 0)
    meio_sol(q, False, ALTURA + .005, P / 2 + .035)


def perfil(t, k=1.0):
    """contorno da tampa de trás (0) para a frente (1): facetado, não redondo"""
    pts = [(-.5, .0), (-.47, .24), (-.27, .43), (.05, SOBE), (.33, .36), (.49, .17), (.5, .0)]
    i = min(len(pts) - 2, int(t))
    a, b = pts[i], pts[i + 1]
    z, y = a[0] + (b[0] - a[0]) * (t - i), a[1] + (b[1] - a[1]) * (t - i)
    return P / 2 + z * P * k, y * k


def tampa(q):
    """y = 0 na boca e z = 0 na dobradiça"""
    r, n = q.r, 6
    def faixa(x0, x1, i, k0, k1, pinta, tile, ch):
        q.casco([(x, y, z) for x in (x0, x1) for k in (k0, k1) for z, y in (perfil(i + .012, k), perfil(i + .988, k))], pinta, ch, tile)
    for i in range(n):
        faixa(-L / 2 + .07, L / 2 - .07, i, .86, 1.0, tinta(NOG0, NOG1, -.1, .5, r.uniform(.84, 1.14)), MADEIRA, .022)
    for s in (-1, 1):        # testeiras: madeira por dentro, arco de ouro na borda
        x = s * (L / 2 - .11)
        q.casco([(x + a * .035, y, z) for a in (-1, 1) for z, y in (perfil(i, .93) for i in range(n + 1))], tinta(NOG0, NOG1, -.1, .5, .9), MADEIRA, .015)
        for i in range(n):
            faixa(s * (L / 2 - .165), s * (L / 2 + .012), i, .90, 1.075, ouro(-.1, .5), LISO, .014)
    # dois arcos de pedra que abraçam a tampa e a espinha de luz entre eles
    for x in (-.40, .40):
        for i in range(n):
            faixa(x - .085, x + .085, i, .95, 1.10, tinta(PED0, PED1, -.1, .5), PEDRA, .022)
        for i in (1, 2, 3, 4):
            (z0, y0), (z1, y1) = perfil(i + .22, 1.10), perfil(i + .78, 1.10)
            d = Vector((0, y1 - y0, z1 - z0)).normalized()
            m = d.cross(Vector((1, 0, 0)))
            m = m if m.y > 0 else -m
            aceso(q, [[(0, -.5), (0, .5)]], (x, (y0 + y1) / 2, (z0 + z1) / 2), (1, 0, 0), d * (Vector((0, y1 - y0, z1 - z0)).length), m, .030)
    # losango de pedra com a gema no alto: é o que mais se vê da câmera
    z, y = perfil(2.55, 1.0)
    z1, y1 = perfil(3.0, 1.0)
    o = Vector((0, y, z)) + Vector((0, .02, .03))
    q.casco([o + Vector((a, h, b)) for h, k in ((0, 1), (.07, .82)) for a, b in ((-.25 * k, 0), (.25 * k, 0), (0, .20 * k), (0, -.20 * k))], ouro(.2, .5), .018, LISO)
    q.casco([o + Vector((a, h, b)) for h, k in ((.06, 1), (.10, .8), (.165, .25)) for a, b in ((-.145 * k, 0), (.145 * k, 0), (0, .115 * k), (0, -.115 * k))], lambda p, n: ACESO * (.72 + .28 * max(0, n.y)), .0, BRILHO)
    # cinta da boca
    q.bloco(0, .0, P + .005, L - .02, .075, .06, 0, ouro(-.1, .4), LISO, .016, 0)
    meio_sol(q, True, .005, P + .035)


def leito(q):
    q.bloco(0, 0, 0, L * .80, .02, P * .76, 0, lambda p, n: ACESO, BRILHO, 0, 0)


def carta(q):
    """de pé, virada para a câmera (z), centro na origem"""
    l, a = .44, .64
    q.casco([(x * l / 2, y * a / 2, z) for x in (-1, 1) for y in (-1, 1) for z in (-.022, .022)], lambda p, n: OURO1, .012, LISO)
    for s in (-1, 1):
        q.casco([(x * (l / 2 - .035), y * (a / 2 - .035), s * z) for x in (-1, 1) for y in (-1, 1) for z in (.0, .028)], lambda p, n: lin("22283d"), 0, LISO)
        aceso(q, [[(0, .22), (.13, 0), (0, -.22), (-.13, 0), (0, .22)], [(0, .09), (0, -.09)]], (0, 0, s * .020), (1, 0, 0), (0, 1, 0), (0, 0, s), .026)


if __name__ == "__main__":
    lista = []
    for i, f in enumerate((corpo, tampa, leito, carta)):
        q = Peca("centro", 700 + i)
        f(q)
        cheia = malha(q)
        lista.append((f.__name__, cheia))
        if i < 2:
            miolo = leve(cheia[0], cheia[2])
            lista.append((f.__name__ + "_lod1", miolo))      # só faz sombra
    for nome, (p, _, _) in lista:
        print(f"{nome:12s} {len(p) // 3} triângulos")
    os.makedirs(os.path.dirname(SAIDA), exist_ok=True)
    grava_glb(SAIDA, lista)
    print("gravei", SAIDA, os.path.getsize(SAIDA), "dobradica_m", [0, ALTURA, -P / 2])
