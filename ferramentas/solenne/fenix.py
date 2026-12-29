"""Skin Arauto da Fênix da Solenne: casaca vermelha, plumas de fogo na cabeça, nos ombros, na capa e nas grevas,
armadura de marfim e espingarda de aço com ouro lavrado. Mesmo esqueleto, mesmas poses e mesmos panos da Solenne;
troca peças e pintura. Gerar: python ferramentas/solenne/gerar.py --fenix
Onde mudar cor: TONS (base, sombra, luz) e FOGO (da raiz à ponta da pena). Penas: plumas()."""
import numpy as np
import geometria
import modelo
import pintura
from malha import v3, unit, loft, tubo, espelhar
from modelo import J, G0, GUN, CABECA, troca_lado

X, Y, Z = v3(1, 0, 0), v3(0, 1, 0), v3(0, 0, 1)
TONS = {"rubro": ("a81c1a", "4a0a16", "e2452a"), "rubro_dentro": ("5e1018", "2a0610", "8e2420"), "vinho": ("6a1420", "2c0812", "9c2a2a"),
        "pena": ("d8401c", "6e1016", "ff9a34"), "aco": ("4a4c58", "1c1c26", "9a9cac"), "prata": ("a8a6ae", "54525e", "eeeaf0"),
        "brasa": ("ff8a24", "c43c10", "ffe08a")}
FOGO = ((0, "a81c1a"), (.30, "cf2a1a"), (.62, "f26a1c"), (.86, "ffae34"), (1, "ffe07a"))
TROCA = {"verde": "rubro", "verde_saia": "rubro", "verde_dentro": "rubro_dentro", "calca": "vinho", "creme": "rubro", "creme_dentro": "rubro_dentro", "vidro": "brasa", "madeira": "ouro"}
SAEM = ("lapela", "tira_peito", "tira_fivela", "broche", "tira_coxa", "ombreira1", "ombreira2", "ombreira_sol", "capa_gola", "capa_emenda",
        "gun_ponta", "gun_camara", "gun_cano", "gun_boca", "gun_fundo", "gun_sol_cima", "gun_cinta", "gun_trilho")


def preparar():
    """Chame antes de gerar a malha: troca as peças e as cores da Solenne pelas da skin."""
    pintura.PALETA.update(TONS)
    pintura.PALETA["cabelo"] = ("efe2cc", "8f7a70", "fffaf0")
    pintura.MATS[:] = list(pintura.PALETA)
    base = modelo.montar
    modelo.montar = geometria.montar = lambda: montar(base())


def pena(nome, base, ponta, larg, normal, pesos, curva=0.0, esp=.16):
    """folha comprida de quatro lados com quina no meio; curva dobra a ponta para o lado da normal."""
    A, B, n = np.asarray(base, float), np.asarray(ponta, float), unit(normal)
    d = unit(B - A)
    a = unit(np.cross(n, d))
    n = np.cross(d, a)
    an = [(A + (B - A) * t + n * curva * t * t, a * larg * l, n * larg * esp * (l + .15), 2.0) for t, l in ((0, .35), (.25, .85), (.55, 1.0), (.82, .62), (1, .03))]
    return loft(nome, an, n_seg=4, mats="pena", pesos=pesos, tampa=(False, False))


def plumas(P, add):
    head = {"head": 1}
    o = v3(0, 1.60, 0)
    c = lambda *q: o + (v3(*q) - o) * CABECA
    # crista: leque que sai das têmporas para cima e para trás
    for i, (b, p, l) in enumerate((((.112, 1.800, .050), (.225, 2.200, -.060), .042), ((.120, 1.780, .015), (.330, 2.120, -.150), .042), ((.122, 1.755, -.015), (.385, 1.985, -.215), .038),
                                   ((.122, 1.735, -.035), (.370, 1.850, -.235), .032), ((.116, 1.825, .065), (.150, 2.060, .030), .028))):
        add(pena("pluma_crista%d" % i, c(*b), c(*p), l * CABECA, (.75, .1, .65), head, -.035), True)
    add(loft("crista_base", [(c(.118, 1.775, .015) + X * h, Y * .052 * q, Z * .050 * q, 2.0) for h, q in ((-.010, .8), (.012, 1), (.022, .6))], n_seg=8, mats="ouro", pesos=head), True)
    # ombros: penas em leque saindo de baixo da placa de marfim
    ua, w = J["upper_arm.R"], {"ombreira.R": .8, "upper_arm.R": .2}
    for i, g in enumerate((62, 28, -6, -40, -74)):
        a = np.radians(g)
        s = v3(.55, .10, -np.sin(a))
        add(pena("pluma_ombro%d" % i, ua + v3(.075, .055 - .02 * abs(np.sin(a)), -np.sin(a) * .085), ua + v3(.235 + .05 * np.cos(a), -.075 - .05 * (i % 2) + .10 * (g < 0), -np.sin(a) * .235), .046, s + Y * .8, w, .030), True)
    for i, z in enumerate((.02, -.055, -.125)):             # três penas altas, varridas para trás
        add(pena("pluma_alta%d" % i, ua + v3(.060, .085, z + .02), ua + v3(.215 - .03 * i, .275 - .055 * i, z - .150), .040, (.8, .5, .1), w, -.02), True)
    # grevas: três penas do lado de fora da perna
    k, ft = J["shin.R"], J["foot.R"]
    for i, (t, h) in enumerate(((.24, .185), (.46, .170), (.72, .150))):
        b = k + (ft - k) * t
        add(pena("pluma_greva%d" % i, b + v3(.062, -.03, -.035), b + v3(.140, h, -.120), .030, (.8, .1, .5), {"shin.R": 1}, -.015), True)
    # capa: duas fiadas de penas que passam da barra
    capa = next(p for p in P if p.nome == "capa")
    nu, nv = 25, 13
    G, W = capa.V[:nu * nv].reshape(nu, nv, 3), capa.W[:nu * nv]
    fora = lambda i, j: unit(np.cross(G[min(nu - 1, i + 1), j] - G[max(0, i - 1), j], G[i, min(nv - 1, j + 1)] - G[i, max(0, j - 1)]))
    for f, (j0, j1, passa, lista, l) in enumerate(((9, 12, .17, range(0, 25, 2), .062), (5, 10, .02, range(1, 25, 3), .066))):
        for m, i in enumerate(lista):
            n = fora(i, j0)
            n = n if n[2] < 0 else -n
            A, M_, B = (G[i, j] + n * (.012 + .012 * f + .006 * (m % 2)) for j in (j0, (j0 + j1) // 2, j1))
            d = unit(B - M_)
            B = B + d * (passa + .07 * (m % 2) - .05 * abs(i - 12) / 12)
            a = unit(np.cross(n, unit(B - A)))
            an = [(A, .22, j0), (A * .4 + M_ * .6, .95, j0 + 1), (M_ * .6 + B * .4, 1.0, j1 - 1), (M_ * .22 + B * .78, .62, j1), (B, .03, j1)]
            add(loft("pluma_capa%d_%02d" % (f, i), [(q, a * l * k_, n * l * .13 * (k_ + .1), 2.0) for q, k_, _ in an], n_seg=4, mats="pena", pesos=[W[i * nv + j] for *_, j in an], tampa=(False, False)))


def espingarda(add):
    """dois canos retos de aço escuro lado a lado, culatra de prata, telha e aros de ouro."""
    w, ey = {"canos": 1}, GUN["eixo"]
    q = lambda x, y, z: G0 + v3(x, y, z)
    for s in (-1, 1):
        tubo_ = lambda nome, lst, m, n=12, **k: add(loft("gun_%s%d" % (nome, s), [(q(s * .050, ey, z), X * r, Y * r, 2.0) for z, r in lst], n_seg=n, mats=m, pesos=w, fase=np.pi / n, **k))
        tubo_("aco", ((.300, .050), (.420, .049), (.640, .049)), "aco", tampa=(False, False))
        tubo_("anel", ((.440, .046), (.442, .055), (.462, .055), (.464, .046)), "ouro", tampa=(False, False))
        tubo_("bocal", ((.628, .046), (.630, .058), (.672, .060), (.684, .054), (.682, .038), (.560, .036)), ["ouro", "ouro", "ouro", "escuro", "escuro"], tampa=(False, False), fora=1)
        tubo_("alma", ((.570, .004), (.571, .037)), "escuro", 8, tampa=(False, True))
    lam = lambda nome, lst, m, n=12, e=3.4: add(loft("gun_" + nome, [(q(0, y, z), X * a, Y * b, e) for z, y, a, b in lst], n_seg=n, mats=m, pesos=w, fase=np.pi / n))
    lam("corpo_prata", ((.176, ey - .012, .070, .046), (.184, ey - .010, .094, .062), (.290, ey - .006, .098, .062), (.318, ey - .002, .100, .056), (.322, ey, .080, .040)), "prata", 14)
    lam("nervura", ((.200, ey + .048, .012, .012), (.420, ey + .050, .012, .012), (.660, ey + .052, .010, .012)), "ouro", 6)
    lam("lavrado", ((.300, -.006, .060, .026), (.330, -.012, .082, .036), (.480, -.008, .080, .034), (.560, .002, .060, .024), (.600, .008, .030, .014)), "ouro", 12, 2.6)
    for s in (-1, 1):                                       # voluta de ouro na lateral da culatra
        c = q(s * .100, ey - .008, .245)
        add(tubo("gun_voluta%d" % s, [c + v3(0, np.sin(a) * r, np.cos(a) * r * 1.3) for a, r in zip(np.linspace(0, 3.4 * np.pi, 13), np.linspace(.040, .006, 13))], [.0065] * 13, n_seg=4, mats="ouro", pesos=w, cima=(1, 0, 0)))


def montar(P):
    P = [p for p in P if not p.nome.startswith(SAEM)]
    for p in P:
        p.M = [TROCA.get(m, m) for m in p.M]

    def add(p, par=False):
        P.append(p)
        if par:
            P.append(espelhar(p, troca_lado))
    plumas(P, add)
    espingarda(add)
    return P


# ---------------------------------------------------------------- pintura
def pintar(G):
    """A pintura da Solenne faz rosto, marfim, ouro, couro e cabelo; por cima dela entram o fogo e os desenhos daqui."""
    img, im2 = pintura.pintar(G)
    B, ID, PC = pintura._m.rasterizar(G, pintura.MATS)
    m = ID >= 0
    P, N, uv, ao, id_ = B[m][:, :3].astype(float), B[m][:, 3:6].astype(float), B[m][:, 8:10], B[m][:, 6], ID[m]
    peca_ = PC[m]
    nomes = G["nomes"][peca_].astype(str)
    HEX, mis = pintura.HEX, pintura.mistura
    eh = lambda *n: np.isin(id_, [pintura.MATS.index(x) for x in n])
    peca = lambda *n: np.any([np.char.startswith(nomes, x) for x in n], axis=0)
    cor, emi = img[m] / 255.0, im2[m] / 255.0
    r1 = pintura.Ruido(31)
    larga = r1(P, 9.0) - .5
    x, y = P[:, 0], P[:, 1]

    # penas: da raiz escura à ponta clara, com raque, farpas e a ponta acesa
    s = eh("pena")
    alto, lado = np.zeros(len(G["nomes"])), np.zeros(len(G["nomes"]))
    np.maximum.at(alto, peca_[s], uv[s][:, 1])
    np.maximum.at(lado, peca_[s], uv[s][:, 0])
    t = uv[s][:, 1] / np.maximum(alto[peca_[s]], 1e-6)
    u = uv[s][:, 0] / np.maximum(lado[peca_[s]], 1e-6)
    beira = np.abs((u * 2) % 1 - .5) * 2                    # 1 na quina de fora da folha, 0 na raque
    k = np.clip(t + larga[s] * .22 + (beira - .4) * .10, 0, 1)
    fogo = np.stack([np.interp(k, [a for a, _ in FOGO], [HEX(h)[c] for _, h in FOGO]) for c in range(3)], 1)
    c = fogo * (.72 + .30 * np.clip(N[s][:, 1] * .6 + .5, 0, 1) - .55 * np.clip(.80 - ao[s], 0, 1))[:, None]
    farpa = np.abs(((uv[s][:, 1] + beira * .030) / .026) % 1 - .5) * 2
    c = mis(c, HEX("5a0c14"), np.clip(1 - farpa / .22, 0, 1) * .45 * np.clip(beira * 2, 0, 1))
    c = mis(c, HEX("ffd070"), np.clip(1 - beira / .10, 0, 1) * .75)
    cor[s], emi[s] = c, fogo * (np.clip(t - .35, 0, 1) * .55)[:, None]

    # tecido: dobras; a capa e as saias esquentam para a barra
    s = eh("rubro") & peca("capa", "saia", "tabardo")
    d = np.sin(np.where(peca("capa")[s], x[s] * 44 / (1 + (1.5 - y[s]) * .9), np.arctan2(x[s], P[s][:, 2]) * 17) + larga[s] * 5)
    cor[s] = mis(mis(cor[s], HEX("3c0812"), np.clip(d, 0, 1) * .50), HEX("ee5a2c"), np.clip(-d - .4, 0, 1) * .40)
    s = eh("rubro") & peca("capa")
    cor[s] = mis(cor[s], HEX("f07a20"), np.clip((.95 - y[s]) / .55, 0, 1) * .55)
    # espartilho e peito: costuras de ouro e a fênix
    s = eh("rubro") & peca("tunica", "busto") & (N[:, 2] > .1)
    pintura._dourar(cor, s, np.where(y[s] < 1.33, .0032 - np.abs(np.abs(x[s]) - .040 - .16 * np.clip(y[s] - 1.12, 0, 1)), -1), larga)
    fenix = lambda X_, Y_, e: np.maximum(pintura.meio_sol(X_, Y_, .012 * e, .036 * e, .062 * e, 9, 176, .0055 * e), pintura.meio_sol(X_, -Y_, .012 * e, .030 * e, .090 * e, 7, 120, .0050 * e))
    pintura._dourar(cor, s, fenix(x[s], y[s] - 1.405, 1.05), larga)
    s = eh("rubro") & peca("tabardo") & (N[:, 2] > 0)
    pintura._dourar(cor, s, fenix(x[s] - .046, y[s] - .790, 1.05), larga)
    s = eh("rubro") & peca("capa")
    pintura._dourar(cor, s, fenix(x[s], y[s] - 1.13, 2.2), larga)

    # cabelo platinado, aço com reflexo, ouro lavrado, frascos em brasa
    s = eh("cabelo")
    cinza = cor[s] @ np.array([.30, .59, .11])
    cor[s] = np.clip(mis(cor[s], (cinza ** .72 * 1.18)[:, None] * np.array([1.0, .95, .87]), np.full(s.sum(), .62)), 0, 1)
    s = eh("aco", "prata")
    cor[s] = mis(cor[s], HEX("dfe2ee"), np.exp(-((N[s][:, 1] - .55 - larga[s] * .3) / .14) ** 2) * .55)
    s = eh("ouro") & peca("gun_lavrado", "gun_coronha")
    q = P[s] - G0
    onda = np.sin(q[:, 2] * 95 + np.sin(q[:, 1] * 130) * 1.8) * np.sin(q[:, 1] * 120 + np.sin(q[:, 2] * 70) * 1.5)
    cor[s] = mis(mis(cor[s], HEX("6a3412"), np.clip(1 - np.abs(onda) / .22, 0, 1) * .65), HEX("ffe9a4"), np.clip(onda - .55, 0, 1) * .8)
    s = eh("brasa")
    t = np.clip((y[s] - .935) / .10, 0, 1)
    c = mis(np.tile(HEX("ffd458"), (s.sum(), 1)), HEX("f0541a"), t * 1.25)
    c = mis(c, HEX("fff4c0"), np.clip(np.sin(P[s] @ np.array([90, 60, 90]) + larga[s] * 9) - .35, 0, 1))
    cor[s], emi[s] = c, c * .60
    s = eh("escuro") & peca("gun_alma")
    emi[s] = HEX("ff6a1c") * .55
    s = peca("gun_") & ~eh("escuro")                        # a câmara de luz da Solenne não existe aqui
    emi[s] = 0

    for im, v in ((img, cor), (im2, emi)):
        im[m] = (np.clip(v, 0, 1) * 255).astype(np.uint8)
    from scipy import ndimage
    ij = ndimage.distance_transform_edt(~m, return_distances=False, return_indices=True)
    return img[ij[0], ij[1]], im2[ij[0], ij[1]]
