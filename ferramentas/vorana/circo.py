"""Skin Grand Circus da Ember: ilusionista de cartola, laço vermelho, casaca roxa de cauda em chamas, mangas de sino, calça listrada
e frascos de fogo na corrente. Mesmos clipes e mesmos tempos da Ember normal; a casaca tem uma cauda de cada lado, então ganha os ossos skirt_l.
Gerar: python ferramentas/vorana/gerar.py --circo. Cores: PALETA. Peças: montar(). Desenhos: pintar()."""
import os
import sys
import numpy as np
from scipy import ndimage
sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../grand_circus"))
import modelo
from linha import mistura, lapidar, listra
from malha import Peca, v3, unit, loft, membro, tubo, bulbo, pano, espelhar
from modelo import J, CORRENTES, CORRENTES_MOLDE, CABECA, suave, raios, troca_lado, peso_corrente

X, Y, Z = v3(1, 0, 0), v3(0, 1, 0), v3(0, 0, 1)
PALETA = {
    "pele": ("eba684", "b9674f", "ffd0ae"), "pele_dedo": ("f0a57c", "c06a4c", "ffd2a8"), "rosto": ("efae8c", "c47a62", "ffd6b6"),
    "cabelo": ("e6cfa8", "a5846c", "fdf0d2"), "roxo": ("3f1a3a", "1d0b20", "6e3460"), "roxo_escuro": ("2c1230", "14081a", "50284e"), "cartola": ("3a1428", "1a0816", "682c40"),
    "vermelho": ("c01a22", "5c0a18", "f04a3c"), "forro": ("8e1620", "420a16", "cc3a2c"), "camisa": ("dccaa8", "96765c", "f6ead0"), "calca": ("d2b077", "8a6440", "efd8a4"),
    "ouro": ("cf9032", "77441a", "ffdd86"), "sola": ("b87e2e", "683c18", "f0c470"), "luva": ("2c2030", "130d18", "5a4660"), "bota": ("3c1632", "1a0818", "6c3058"), "couro": ("4a2c28", "241416", "82564a"),
    "fogo": ("ff8a1e", "e04a10", "ffe37a"),
}
MATS = list(PALETA)
PRIOR = {"rosto": 2.6, "calca": 1.0, "sino": 1.5, "manga": .6, "cauda": 1.15, "casaca": 1.1, "chapeu": 1.15, "rabo": .6, "mecha": .6, "bota": .7, "dedo": .8, "laco": 1.2, "frasco": 1.3, "gola": 1.0}
CHAPEU = v3(.006, 1.868, -.008)                              # centro da aba, no molde da cabeça (antes de crescer)
TOMBA, LADO = 13, -7                                        # graus: para trás (mostra os olhos de cima) e para o lado
RABO = [(0, 1.900, -.150), (.030, 2.030, -.300), (.065, 1.950, -.460), (.090, 1.700, -.560), (.100, 1.420, -.540)]
CAUDA = [(.140, 1.110, -.100), (.215, .840, -.165), (.275, .570, -.215), (.325, .300, -.260)]


def preparar():
    """Chame antes de importar geometria, glb e animacao: troca as peças, alonga o rabo de cavalo e cria a cauda do outro lado."""
    normal = modelo.montar
    CORRENTES_MOLDE["hair"] = ("head", RABO)
    o = v3(0, 1.60, 0)
    CORRENTES["hair"] = ("head", [tuple(o + (v3(*q) - o) * CABECA) for q in RABO])
    CORRENTES["skirt_r"] = ("hips", CAUDA)
    CORRENTES["skirt_l"] = ("hips", [(-x, y, z) for x, y, z in CAUDA])
    for nome in ("hair", "skirt_r", "skirt_l"):
        pai, pts = CORRENTES[nome]
        CORRENTES_MOLDE.setdefault(nome, CORRENTES[nome])
        for i, q in enumerate(pts[:-1]):
            b = "%s_%d" % (nome, i + 1)
            modelo.JUNTAS[b] = (pai if i == 0 else "%s_%d" % (nome, i), q)
            J[b] = v3(*q)
    modelo.OSSOS[:] = list(modelo.JUNTAS)
    modelo.montar = lambda: montar(normal())
    import tecido
    tecido.PANO["hair"] = dict(forma=120.0, peso=3.2, ar=2.5, abre=(14, 30, 42, 52))
    tecido.PANO["skirt_r"] = tecido.PANO["skirt_l"] = dict(forma=75.0, peso=6.0, ar=2.6, abre=(24, 42, 56))


TRONCO = np.array([(1.06, .158, .124, 0), (1.11, .136, .106, .001), (1.17, .118, .093, .003), (1.23, .116, .090, .006), (1.29, .134, .102, .008), (1.35, .152, .124, .014), (1.40, .158, .132, .014), (1.45, .154, .114, .002), (1.50, .118, .088, -.006), (1.54, .064, .062, -.008)])


def casco(g, y, folga=0.0):
    """ponto do tronco no ângulo g (0 = frente, + = lado do fogo) e na altura y"""
    rx, rz, cz = (np.interp(y, TRONCO[:, 0], TRONCO[:, k]) for k in (1, 2, 3))
    s, c = np.sin(np.radians(g)), np.cos(np.radians(g))
    return v3(np.sign(s) * abs(s) ** .88 * (rx + folga), y, cz + np.sign(c) * abs(c) ** .88 * (rz + folga))


def _peso(y):
    for a, b, oa, ob in ((1.10, 1.18, "hips", "spine"), (1.24, 1.34, "spine", "chest")):
        if y < a:
            return {oa: 1}
        if y < b:
            k = (y - a) / (b - a)
            return {oa: 1 - k, ob: k}
    return {"chest": 1}


def eixo_chapeu():
    a, b = np.radians(TOMBA), np.radians(LADO)
    u = unit(v3(np.sin(b), np.cos(a), -np.sin(a)))
    f = unit(np.cross(X, u))
    return np.cross(u, f), u, f


def estrela(nome, c, B, pontas, e, mat, w):
    """estrela em relevo: pontas = [(ângulo, raio)], aresta viva no meio"""
    p = Peca(nome)
    C = [B[0] * np.cos(np.radians(a)) * r + B[1] * np.sin(np.radians(a)) * r for a, r in pontas]
    n = len(C)
    p.V = [c + q for q in C] + [c + B[2] * e, c - B[2] * e * .3]
    p.UV = [(np.cos(np.radians(a)) * r, np.sin(np.radians(a)) * r) for a, r in pontas] + [(0, 0), (.001, 0)]
    for k in range(n):
        p.F += [(k, (k + 1) % n, n), ((k + 1) % n, k, n + 1)]
        p.M += [mat, mat]
    p.C, p.W, p.liso = [0] * (n + 2), [w] * (n + 2), 14
    return p.fechar()


FICAM = ("rosto", "nariz", "orelha", "cabelo", "franja", "lateral", "nuca", "rabo", "mecha", "quadril", "calca_", "bota", "biqueira", "palma", "dedo", "pulso")


def montar(base):
    P = [p for p in base if p.nome.startswith(FICAM) and p.nome != "bota_gola" and not p.nome.startswith(("bota_gola", "bota_cano"))]
    for p in P:
        n = p.nome
        if n.startswith(("rabo", "mecha")):                  # rabo de cavalo mais cheio que o da Ember normal
            meio = CORRENTES["hair"][1]
            A, T = np.array(meio[:-1]), np.diff(np.array(meio), axis=0)
            k = np.clip(((p.V[:, None] - A) * T).sum(2) / (T * T).sum(1), 0, 1)
            C = A + k[..., None] * T
            i = np.argmin(np.linalg.norm(p.V[:, None] - C, axis=2), axis=1)
            t = (i + k[np.arange(len(i)), i]) / len(A)
            p.V = p.V + (p.V - C[np.arange(len(i)), i]) * (.28 * np.clip(t * 4, 0, 1))[:, None]
        novo = "calca" if n.startswith("calca_") else "roxo_escuro" if n == "quadril" else "bota" if n.startswith("biqueira") or n == "bota" else None
        if novo:
            p.M = [novo] * len(p.M)

    def add(p, par=False, troca=troca_lado):
        P.append(p)
        if par:
            P.append(espelhar(p, troca))
        return p

    def vestir(nome, G, esp, mats, w, par=False, troca=troca_lado):
        """pano com o lado de fora virado para longe do eixo do corpo"""
        p = pano(nome, G, esp, mats, w)
        f = p.F[2 * (len(G[0]) // 2)]
        c = p.V[f[0]] * (1, 0, 1)
        if np.cross(p.V[f[1]] - p.V[f[0]], p.V[f[2]] - p.V[f[0]]) @ c < 0:
            n = len(G) - 1
            p = pano(nome, G[::-1], esp, mats, lambda i, j: w(n - i, j))
        return add(p, par, troca)
    hips, chest, head = {"hips": 1}, {"chest": 1}, {"head": 1}

    # ------------------------------------------------------------ colete justo, babado, pescoço
    ys = TRONCO[:, 0]
    add(loft("corpete", [(v3(0, y, cz), X * rx, Z * rz) for y, rx, rz, cz in TRONCO], n_seg=20, mats="roxo_escuro", pesos=[_peso(y) for y in ys], expo=2.3, fase=np.pi / 2))
    for s in (-1, 1):
        add(bulbo("busto%d" % s, (s * .064, 1.388, .098), (.068, .060, .056), n_seg=10, n_an=5, mats="roxo_escuro", pesos=chest))
    # bico do colete na cintura, com fio de ouro
    nu, nv = 11, 4
    G = np.array([[casco(a, 1.155 - t * (.030 + .105 * (1 - abs(a) / 62) ** 1.1), .010 + .022 * t) for t in np.linspace(0, 1, nv)] for a in np.linspace(-62, 62, nu)])
    vestir("colete_bico", G, .010, ("roxo", "roxo_escuro"), lambda i, j: {"hips": .7, "spine": .3} if j < 2 else hips)
    add(tubo("colete_fio", G[:, -1], [.0085] * nu, n_seg=5, mats="ouro", pesos=hips, cima=(0, 0, 1)))
    for y in (1.17, 1.23, 1.29):
        add(bulbo("botao%d" % (y * 100), casco(0, y, .008), (.011, .011, .009), 6, 3, mats="ouro", pesos=_peso(y)))
    add(loft("pescoco", [(v3(0, y, z), X * r, Z * r) for y, r, z in ((1.50, .060, -.008), (1.535, .060, -.006), (1.560, .058, -.004), (1.566, .047, -.003), (1.64, .046, .004))], n_seg=10,
             mats=["camisa", "camisa", "camisa", "pele"], pesos=[chest, chest, {"chest": .6, "head": .4}, {"chest": .5, "head": .5}, head], expo=2))
    for i, (y, l, z) in enumerate(((1.335, .030, .172), (1.375, .044, .176), (1.420, .050, .158), (1.465, .046, .128))):           # babado creme, quatro folhas
        add(loft("babado%d" % i, [(v3(0, y + dy, z + dz), X * l * k, Z * .016 + Y * .006, 3) for dy, dz, k in ((.040, -.022, .55), (.012, .004, .9), (-.022, .014, 1.1), (-.030, .006, .9))], n_seg=10, mats="camisa", pesos=chest))

    # ------------------------------------------------------------ laço vermelho: duas asas, nó e duas pontas de ouro
    m = v3(0, 1.487, .150)
    for s in (-1, 1):
        an = []
        for x, dy, ry, rz, dz in ((.012, 0, .024, .024, .008), (.050, .008, .048, .036, .010), (.105, .022, .078, .038, .002), (.150, .030, .090, .026, -.014), (.166, .032, .086, .010, -.020)):
            an.append((m + v3(s * x * 1.15, dy, dz), Y * ry * 1.10 + X * s * ry * .10, Z * rz, 3.2))
        p = add(loft("laco%d" % s, an, n_seg=10, mats=["vermelho"] * 3 + ["vermelho"], pesos=chest))
        p.liso = 30
        q = [m + v3(s * .010, -.010, .012), m + v3(s * .045, -.070, .030), m + v3(s * .078, -.135, .020), m + v3(s * .098, -.172, .004)]
        p = add(loft("laco_ponta%d" % s, [(c, X * r + Y * s * r * .35, Z * .010, 4) for c, r in zip(q, (.014, .034, .042, .004))], n_seg=8, mats=["vermelho", "vermelho", "ouro"], pesos=chest))
        p.liso = 30
    add(bulbo("laco_no", m + Z * .020, (.030, .034, .026), 8, 4, mats="vermelho", pesos=chest)).liso = 30

    # ------------------------------------------------------------ casaca aberta na frente, gola de bico
    nu, nv = 23, 7
    ys = np.linspace(1.105, 1.515, nv)
    abre = np.interp(ys, (1.10, 1.25, 1.40, 1.52), (66, 48, 40, 34))
    G = np.array([[casco(a + (360 - 2 * a) * i / (nu - 1), y, .016) for a, y in zip(abre, ys)] for i in range(nu)])
    vestir("casaca", G, .012, ("roxo", "forro"), lambda i, j: _peso(ys[j]))
    for k in (0, nu - 1):
        add(tubo("casaca_fio%d" % k, G[k], [.0095] * nv, n_seg=5, mats="ouro", pesos=[_peso(y) for y in ys], cima=(0, 0, 1)))
    nu, nv = 15, 4
    G = np.zeros((nu, nv, 3))
    for i, a in enumerate(np.linspace(22, 180, nu)):
        s, c = np.sin(np.radians(a)), np.cos(np.radians(a))
        bico = np.exp(-((a - 62) / 17) ** 2)
        for j, t in enumerate(np.linspace(0, 1, nv)):
            G[i, j] = v3(s * (.080 + (.105 + .050 * bico) * t), 1.560 - .020 * t - .085 * t ** 1.7 + .045 * bico * t, -.008 + c * (.080 + (.060 + .050 * bico) * t))
    wg = lambda i, j: chest
    vestir("gola", G, .012, ("roxo", "roxo"), wg, True)
    add(tubo("gola_fio", np.vstack([G[0], G[1:, -1]]), [.010] * (nv + nu - 1), n_seg=5, mats="ouro", pesos=chest, cima=(0, 1, .2)), True)

    # ------------------------------------------------------------ caudas: um lado inteiro com duas pontas compridas; o outro é espelhado
    nu, nv = 17, 11
    an = np.linspace(72, 179, nu)
    comp = np.interp(an, (72, 84, 98, 113, 130, 142, 158, 170, 179), (.16, .38, .62, .90, .66, .66, .88, .60, .34))
    G = np.zeros((nu, nv, 3))
    for i, g in enumerate(an):
        d = v3(np.sin(np.radians(g)), 0, np.cos(np.radians(g)))
        for j, t in enumerate(np.linspace(0, 1, nv)):
            q = t * comp[i]
            dobra = .014 * np.sin(np.radians(g - 72) * 9) * min(1, q / .4)
            G[i, j] = casco(g, 1.135, .018) + d * (.052 * np.sin(min(1, q / .25) * np.pi / 2) + .22 * q + dobra) - Y * q + X * .05 * q * (g > 150)

    def wc(i, j):
        t = j / (nv - 1) * comp[i] / .84
        return hips if j == 0 else peso_corrente("skirt_r", min(1, t))
    troca = lambda b: b.replace("skirt_r", "skirt_l") if b.startswith("skirt_r") else troca_lado(b)
    vestir("cauda", G, .012, ("roxo", "forro"), wc, True, troca)
    add(tubo("cauda_fio", np.vstack([G[0], G[1:, -1]]), [.0105] * (nv + nu - 1), n_seg=5, mats="ouro", pesos=[wc(0, j) for j in range(nv)] + [wc(i, nv - 1) for i in range(1, nu)], cima=(.3, .2, 1)), True, troca)
    add(tubo("cauda_fio_c", G[-1], [.009] * nv, n_seg=5, mats="ouro", pesos=[wc(nu - 1, j) for j in range(nv)], cima=(1, 0, 0)), True, troca)

    # ------------------------------------------------------------ cinto fino e dois frascos na corrente
    add(loft("cinto", [(v3(0, y, .001) + Y * 0, X * rx, Z * rz) for y, rx, rz in ((1.040, .158, .128), (1.040, .172, .142), (1.072, .168, .137), (1.072, .150, .118))], n_seg=18, mats="couro", pesos=hips, tampa=(False, False), expo=2.4))
    add(loft("fivela", [(v3(0, 1.056, z), X * .024 * q, Y * .020 * q, 5) for z, q in ((.134, .9), (.140, 1), (.150, 1), (.153, .7))], n_seg=8, mats="ouro", pesos=hips, fase=np.pi / 8))
    for i, (x, z, y, g) in enumerate(((.092, .172, .980, 2), (.168, .134, .965, 16))):
        d = unit(v3(np.sin(np.radians(g)), -1, .16))
        a = unit(np.cross(d, Z))
        b = np.cross(d, a)
        c, l, r = v3(x, y, z), .165, .031
        wq = {"hips": .75, "thigh.R": .25}
        ring = lambda pares: [(c + d * l * t, a * r * q, b * r * q, 2) for t, q in pares]
        add(loft("frasco%d" % i, ring(((.10, .84), (.14, .88), (.86, .88), (.90, .86))), n_seg=8, mats="fogo", pesos=wq))
        add(loft("frasco%d_topo" % i, ring(((-.28, .30), (-.26, .50), (-.12, .50), (-.08, .74), (-.04, 1.14), (.14, 1.14), (.17, .90))), n_seg=8, mats="ouro", pesos=wq))
        add(loft("frasco%d_meio" % i, ring(((.44, .9), (.45, 1.08), (.56, 1.08), (.57, .9))), n_seg=8, mats="roxo", pesos=wq, tampa=(False, False)))
        add(loft("frasco%d_base" % i, ring(((.83, .90), (.86, 1.16), (.99, 1.16), (1.05, .80), (1.08, .30))), n_seg=8, mats="ouro", pesos=wq))
        topo = casco(np.degrees(np.arctan2(x, z)), 1.06, .020)
        elos = np.array([topo + (c - d * l * .24 - topo) * t for t in np.linspace(0, 1, 7)])
        add(tubo("frasco%d_elo" % i, elos, [.0085 if k % 2 else .0045 for k in range(7)], n_seg=4, mats="ouro", pesos=wq, cima=(1, 0, .3)))
    cur = suave([(.165, 1.055, .060), (.205, .955, .085), (.190, .880, .135), (.155, .965, .150)], 15)
    add(tubo("frasco_corrente", cur, [.0085 if k % 2 else .0045 for k in range(15)], n_seg=4, mats="ouro", pesos={"hips": .7, "thigh.R": .3}, cima=(.3, .2, 1)))

    # ------------------------------------------------------------ barra de bico da calça e bota alta com fivelas
    ft = J["foot.R"]
    fim, bx = v3(.183, .385, .000), ft[0] + .006
    an = []
    for y, r, bico in ((.030, .078, 0), (.030, .102, 0), (.008, .108, 0), (-.030, .100, .030), (-.042, .092, .034), (-.030, .060, .02)):
        an.append((fim + v3(.001, y, 0), X * r, Z * r * 1.04 - Y * bico))
    add(loft("barra_calca", an, n_seg=12, mats="ouro", pesos={"shin.R": 1}, tampa=(False, False), expo=2.4), True)
    sh = {"shin.R": 1}
    add(loft("bota_cano", [(v3(bx - .004 * (y > .2), y, -.022 + z), X * r, Z * r * 1.10) for y, r, z in ((.085, .068, 0), (.150, .060, .002), (.220, .062, .006), (.310, .074, .014), (.372, .080, .018))], n_seg=12, mats="bota",
             pesos=[{"foot.R": 1}, {"foot.R": .7, "shin.R": .3}, {"foot.R": .2, "shin.R": .8}, sh, sh], expo=2.3), True)
    for k, (y, r) in enumerate(((.178, .066), (.268, .072))):
        w = {"foot.R": .45, "shin.R": .55} if k == 0 else sh
        add(loft("bota_cinta%d" % k, [(v3(bx - .002, y + dy, -.018 + .006 * k), X * r * q, Z * r * q * 1.10 - Y * .010) for dy, q in ((-.014, .9), (-.014, 1.08), (.014, 1.10), (.014, .9))], n_seg=12, mats="ouro", pesos=w, tampa=(False, False), expo=2.3), True)

    # ------------------------------------------------------------ manga justa e sino em chamas
    ua, fa, ha = J["upper_arm.R"], J["forearm.R"], J["hand.R"]
    add(membro("manga", ua + (-.050, .014, 0), fa, [(-.06, .054, .062), (.06, .072, .080), (.24, .076, .082), (.52, .062, .068), (.82, .058, .062), (1.02, .060, .064), (1.18, .058, .060)], n_seg=12, mats="roxo",
               pesos=[{"chest": .75, "upper_arm.R": .25}, {"chest": .4, "upper_arm.R": .6}, {"upper_arm.R": 1}, {"upper_arm.R": 1}, {"upper_arm.R": .85, "forearm.R": .15}, {"upper_arm.R": .5, "forearm.R": .5}, {"forearm.R": 1}], expo=2.1), True)
    u2, L = unit(ha - fa), np.linalg.norm(ha - fa)
    a = unit(np.cross(Z, u2))
    b = np.cross(u2, a)
    b = b if b[2] > 0 else -b
    an = []
    for t, r, cai in ((.02, .060, 0), (.10, .070, .002), (.34, .090, .010), (.62, .118, .022), (.88, .146, .036), (.90, .156, .038), (.965, .160, .040), (.975, .148, .040), (.80, .124, .032), (.45, .060, .010)):
        an.append((fa + u2 * L * t - b * cai, a * r * .90, b * r * 1.06 - u2 * L * .22 * np.clip(t - .3, 0, .67)))       # boca cortada em diagonal: comprida embaixo
    add(loft("sino", an, n_seg=16, mats=["roxo"] * 4 + ["ouro"] * 3 + ["forro"] * 2, pesos=[{"upper_arm.R": .35, "forearm.R": .65}] + [{"forearm.R": 1}] * 9, tampa=(False, True), expo=2.1), True)

    # ------------------------------------------------------------ cartola: aba enrolada, faixa vermelha e estrela-coroa de ouro
    cab = []
    ex, u, f = eixo_chapeu()
    aro = lambda lst: [(CHAPEU + u * h, ex * r, f * r * 1.03, 2) for h, r in lst]
    p = loft("chapeu_aba", aro(((.022, .140), (.012, .185), (.006, .250), (.004, .268), (-.010, .268), (-.011, .250), (-.006, .18), (-.002, .11))), n_seg=24, mats=["cartola", "cartola", "ouro", "ouro", "ouro", "cartola", "cartola"], pesos=head, tampa=(False, False), fase=np.pi / 2)
    d = p.V - CHAPEU
    p.V = p.V + u * (.085 * (d @ ex / .268) ** 2 - .020 * (d @ f / .268) ** 2)[:, None]
    cab.append(p)
    p = loft("chapeu", aro(((-.01, .138), (.020, .144), (.22, .158), (.365, .186), (.372, .186), (.378, .176))), n_seg=14, mats=["cartola"] * 5, pesos=head, tampa=(False, True), fase=np.pi / 2)
    p.liso = 22
    cab.append(p)
    p = loft("chapeu_faixa", aro(((.014, .140), (.016, .156), (.050, .158), (.090, .162), (.094, .148))), n_seg=16, mats="vermelho", pesos=head, tampa=(False, False), fase=np.pi / 2)
    d = p.V - CHAPEU
    p.V = p.V + u * (.010 * np.sin(np.arctan2(d @ ex, d @ f) * 2 + .6))[:, None]
    cab.append(p)
    g = np.radians(34)
    fora = f * np.cos(g) + ex * np.sin(g)
    B = (np.cross(u, fora), u, fora)
    cab.append(estrela("chapeu_estrela", CHAPEU + u * .088 + fora * .166, B, [(90, .098), (64, .034), (38, .078), (14, .034), (-8, .060), (-50, .030), (-90, .034), (-130, .030), (-172, .060), (166, .034), (142, .078), (116, .034)], .026, "ouro", head))
    o = v3(0, 1.60, 0)
    for p in cab:
        p.V = o + (p.V - o) * CABECA
        add(p)
    return P


def pintar(G):
    import pintura
    from geometria import TAM
    from pintura import HEX, Ruido, LABAREDA, fogo, rosto
    pintura.MATS = MATS
    B, ID, PC = pintura.rasterizar(G)
    m = ID >= 0
    P, N = B[m][:, :3].astype(float), B[m][:, 3:6].astype(float)
    N = N / np.maximum(1e-6, np.linalg.norm(N, axis=1))[:, None]
    ao, bo, uvm, id_ = B[m][:, 6], np.clip(B[m][:, 7], -1, 1), B[m][:, 8:10].astype(float), ID[m]
    nomes = G["nomes"][PC[m]].astype(str)
    eh = lambda *n: np.isin(id_, [MATS.index(x) for x in n])
    peca = lambda *n: np.any([np.char.startswith(nomes, x) for x in n], axis=0)
    r1, r2 = Ruido(3), Ruido(11)
    larga = r1(P, 7.0) * .6 + r1(P, 15.0) * .4 - .5
    pinc = r2(P * np.array([1, .35, 1]), 52.0) - .5
    cor, emi = np.zeros((len(P), 3)), np.zeros((len(P), 3))

    def banhar(s, nome, k=1.0):
        """pinta a área s com as três cores de um material; k = quanto cobre"""
        base, esc, luz = (np.tile(HEX(h), (s.sum(), 1)) for h in PALETA[nome])
        v = .56 + .28 * N[s][:, 1] + .08 * N[s][:, 2] + .24 * larga[s] + .10 * pinc[s] + .75 * (ao[s] - .80)
        c = np.where((v < .5)[:, None], mistura(esc, base, v * 2), mistura(base, luz, (v - .5) * 1.5))
        c = mistura(c, luz, np.clip(bo[s] * 1.2 - .14 + pinc[s] * .35, 0, .35 if nome in ("pele", "rosto", "cabelo", "camisa") else .75))
        c = mistura(c, esc, np.clip(-bo[s] * 1.1, 0, .5))
        cor[s] = mistura(cor[s], c, np.broadcast_to(k, s.sum()))
    for nome in MATS:
        banhar(id_ == MATS.index(nome), nome)

    # calça: listras roxas de cima a baixo, dobras que apertam na barra
    s = peca("calca_")
    a = uvm[s][:, 0] / uvm[s][:, 0].max()
    banhar(s, "roxo", listra(a + .004 * np.sin(uvm[s][:, 1] * 14), 11, .50, .05))
    d = np.sin(a * 2 * np.pi * 5.5 + larga[s] * 5) * np.clip(np.abs(uvm[s][:, 1] / uvm[s][:, 1].max() - .5) * 2.2, 0, 1)
    cor[s] *= (1 - .30 * np.clip(d - .1, 0, 1))[:, None]

    # lapidado: cada pedaço do pano e do metal pega um tom
    for mat, passo, forca in (("roxo", .070, .20), ("roxo_escuro", .065, .18), ("cartola", .095, .26), ("vermelho", .055, .20), ("forro", .07, .16), ("camisa", .04, .08), ("calca", .070, .11), ("bota", .05, .22), ("ouro", .035, .15), ("sola", .04, .12), ("luva", .035, .16)):
        lapidar(cor, eh(mat), P, passo, forca)

    # sino e caudas: labaredas que sobem da barra de ouro, por fora e por dentro
    fa, ha = J["forearm.R"], J["hand.R"]
    ax = unit(ha - fa)
    for nome, alto, forca in (("roxo", .135, .30), ("forro", .100, .22)):
        s = peca("sino") & eh(nome)
        q = P[s] * np.where(P[s][:, :1] < 0, -1, 1) ** np.array([1, 0, 0]) - fa
        b = np.cross(ax, unit(np.cross(Z, ax)))
        b = b if b[2] > 0 else -b
        lat = np.arctan2(q @ b, q @ np.cross(ax, b))
        r = np.hypot(q @ b, q @ np.cross(ax, b))
        boca = .88 * np.linalg.norm(ha - fa) - np.sin(lat) * .22 * np.linalg.norm(ha - fa) * .58 * 1.0 - (q @ ax)
        k = lat / (2 * np.pi) * 7
        alt = alto * (1 + .28 * np.sin(np.floor(k) * 2.6))
        d = LABAREDA(((k % 1) * 2 - 1) * 1.02, boca / alt * 2 - 1.0)
        c, k = fogo(cor[s], d - .01, np.clip(boca / alt, 0, 1), 1.0, "a01c16")
        cor[s], emi[s] = c, c * (k * forca)[:, None]
    for nome, forca in (("roxo", .26), ("forro", .16)):
        s = peca("cauda") & eh(nome)
        ang = np.degrees(np.arctan2(np.abs(P[s][:, 0]), P[s][:, 2]))
        t = uvm[s][:, 1]
        alto = np.clip(1.135 - P[s][:, 1], 0, 1)
        comp = np.interp(ang, (72, 84, 98, 113, 130, 142, 158, 170, 179), (.16, .38, .62, .90, .66, .66, .88, .60, .34))
        falta = comp - alto
        k = (ang - 72) / 107 * 6.0
        alt = (.20 + .24 * np.clip(comp - .4, 0, .5)) * (1 + .22 * np.sin(np.floor(k) * 2.1 + 1))
        cor[s] = mistura(cor[s], HEX("8a1626"), np.clip(1.15 - falta / (alt * 1.9), 0, 1) * .75)
        d = LABAREDA(((k % 1) * 2 - 1) * 1.02, falta / alt * 2 - 1.0)
        c, k = fogo(cor[s], d - .01, np.clip(falta / alt, 0, 1), 1.0, "a01c16")
        cor[s], emi[s] = c, c * (k * forca)[:, None]

    # ouro: faixa larga de reflexo, sombra quente embaixo
    s = eh("ouro", "sola")
    f = np.exp(-((N[s][:, 1] - .32 - larga[s] * .7) / .22) ** 2)
    cor[s] = mistura(mistura(cor[s], HEX("fff0b0"), f * .36), HEX("743a1c"), np.clip(-N[s][:, 1] * 1.1 - .12, 0, .5))
    # cabelo platinado em mechas, ponta esquentada pelo fogo
    s = eh("cabelo")
    fio = np.sin(uvm[s][:, 0] * 165 + larga[s] * 7) * .5 + np.sin(uvm[s][:, 0] * 78 + 1) * .5
    cor[s] = mistura(cor[s], HEX("96745c"), np.clip(fio - .28, 0, 1) * .62)
    cor[s] = mistura(cor[s], HEX("fff4da"), np.clip(-fio - .35, 0, 1) * .60)
    ponta = np.clip((1.50 - P[s][:, 1]) / .22, 0, 1) * (P[s][:, 2] < -.30)
    cor[s] = mistura(cor[s], HEX("ffbe74"), ponta * .55)
    # laço, faixa e babado: dobras que nascem no nó
    s = peca("laco") & eh("vermelho")
    q = P[s] - v3(0, 1.487, .150)
    d = np.sin(np.arctan2(q[:, 1] - .01, np.abs(q[:, 0]) + .015) * 11 + larga[s] * 3)
    cor[s] = mistura(mistura(cor[s], HEX("6a0a18"), np.clip(d - .35, 0, 1) * .75), HEX("ff6a50"), np.clip(-d - .55, 0, 1) * .6)
    s = peca("chapeu_faixa")
    d = np.sin(P[s][:, 1] * 190 + np.arctan2(P[s][:, 0], P[s][:, 2]) * 4 + larga[s] * 4)
    cor[s] = mistura(mistura(cor[s], HEX("6a0a18"), np.clip(d - .25, 0, 1) * .6), HEX("ff6a50"), np.clip(-d - .55, 0, 1) * .5)
    s = eh("camisa")
    d = np.sin(P[s][:, 0] * 260 + larga[s] * 4)
    cor[s] = mistura(cor[s], HEX("8c6c5a"), np.clip(d - .3, 0, 1) * .6)
    # costura das costas
    s = peca("casaca") & eh("roxo")
    cor[s] *= (1 - .5 * np.clip((.004 - np.abs(P[s][:, 0])) / .002, 0, 1) * (P[s][:, 2] < 0))[:, None]

    # dedo de tiro aquecido, rosto com sardas
    s = eh("pele_dedo")
    f = (P[s] * np.where(P[s][:, :1] < 0, -1, 1) ** np.array([1, 0, 0]) - ha) @ modelo.F0
    k = np.clip((f - .185) / .055, 0, 1) * (nomes[s] == "dedo_indicador")
    cor[s] = mistura(cor[s], HEX("ff8a3a"), k * .85)
    emi[s] = (HEX("ff7a1f") * .55) * k[:, None]
    s = nomes == "rosto"
    o = np.array([0, 1.60, 0])
    q = (P[s] - o) / CABECA + o
    c = rosto(q, N[s], larga[s])
    sem = np.linalg.norm(q[:, :2] * (1, 1) - (-.070, 1.683), axis=1) < .021                                                # tira as marcas de brasa da Ember normal
    c[sem & (q[:, 2] > 0)] = mistura(c, HEX("e89a7c"), np.ones(len(c)))[sem & (q[:, 2] > 0)]
    g = np.random.default_rng(5)
    for _ in range(26):
        x0, y0, r = g.normal(0, .048), 1.690 + g.normal(0, .011), g.uniform(.0013, .0024)
        c = mistura(c, HEX("b0593f"), np.clip((r - np.hypot(q[:, 0] - x0, q[:, 1] - y0)) / .0008 + .5, 0, 1) * .75 * (q[:, 2] > .03))
    cor[s] = c
    # fogo dos frascos
    s = eh("fogo")
    d = np.sin(uvm[s][:, 0] * 90 + P[s][:, 1] * 70 + larga[s] * 9)
    c = mistura(mistura(np.tile(HEX("ff7a18"), (s.sum(), 1)), HEX("ffe98a"), np.clip(d * .7 + .2, 0, 1)), HEX("d8400f"), np.clip(-d - .35, 0, 1) * .8)
    cor[s], emi[s] = c, c * .75
    # sombra do pano puxa para o roxo; o sol da arena bate de cima e lava o que é claro
    s = eh("roxo", "roxo_escuro", "cartola", "bota", "ouro", "vermelho")
    cor[s] = mistura(cor[s], HEX("4a2cc0"), np.clip(-N[s][:, 1] * .9 - .15 + larga[s] * .5, 0, 1) * .11)
    for lista, peso in (("cabelo camisa calca", .84), ("ouro", .86)):
        s = eh(*lista.split())
        cor[s] *= (1 - (1 - peso) * (.45 + .55 * np.clip(N[s][:, 1], 0, 1)))[:, None]
    img, im2 = np.zeros((TAM, TAM, 3), np.float32), np.zeros((TAM, TAM, 3), np.float32)
    img[m], im2[m] = np.clip(cor, 0, 1), np.clip(emi, 0, 1)
    ij = ndimage.distance_transform_edt(~m, return_distances=False, return_indices=True)
    img, im2 = img[ij[0], ij[1]], im2[ij[0], ij[1]]
    return (img * 255).astype(np.uint8), (im2 * 255).astype(np.uint8)
