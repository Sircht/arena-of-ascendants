"""Elmo da Guardiã Lunar, peça por peça: casco, testa em bico, moldura e gema, duas chapas do rosto, abas, crescente e chifre.
Os olhos e a fenda são vãos de verdade entre a testa e as chapas; a luz fica no fundo escuro, atrás deles."""
import numpy as np
from malha import v3, unit, loft
from lunar_formas import Z, pele, crescente, chapa

X = v3(1, 0, 0)
W = {"head": 1}
FUNDO = -.026                                               # quanto o fundo aceso fica atrás das chapas
OLHO, FENDA = ((.040, 1.752), (.092, 1.777)), ((0, 1.748), (0, 1.600))
teto = lambda x: 1.764 + .36 * x                            # beira de cima do olho (testa)
piso = lambda x: 1.728 + .36 * x                            # beira de baixo do olho (chapa do rosto)


def rosto(y, b, h=0.0):
    """Ponto do elmo na altura y e no ângulo b (0 = frente), h para fora. Na frente ele faz quina."""
    k = np.interp(y, (1.560, 1.640, 1.740, 1.840, 1.920, 2.040), (.74, .90, 1.0, 1.0, .90, .66))
    q = max(0, 1 - abs(b) / 1.30)
    return v3(np.sin(b) * .152 * k, y, -.012 + np.cos(b) * .160 * k + .050 * q * np.interp(y, (1.56, 1.70, 1.82, 2.04), (.8, 1.0, 1.0, .55))) + unit(v3(np.sin(b), 0, np.cos(b))) * h


def grade(nome, sup, linhas, colunas, mats, esp):
    """Chapa grossa: sup(s, t) -> ponto da frente; o avesso acompanha para dentro."""
    F = [[sup(s, t, 0) for t in colunas] for s in linhas]
    A = [[sup(s, t, -esp) for t in colunas] for s in linhas]
    return pele(nome, [f + a[::-1] for f, a in zip([A[0]] + F + [A[-1]], [A[0]] + A + [A[-1]])], mats, W)


def pecas():
    P = []
    # casco: cúpula baixa e facetada, recuada na frente para dar fundo à viseira
    P.append(loft("elmo_casco", [(v3(0, y, -.030), X * .146 * k, Z * .142 * k, 2) for y, k in ((1.585, .80), (1.700, .96), (1.800, 1.0), (1.880, .94), (1.945, .74), (1.985, .40), (1.995, .04))], n_seg=14, mats="placa", pesos=W, tampa=(True, True)))
    P[-1].liso = 8

    # testa: bico alto no meio, beira de baixo em V acompanhando os olhos
    ang = np.radians([-88, -66, -46, -28, -13, 0, 13, 28, 46, 66, 88])
    alto = lambda b: np.interp(abs(b), np.radians((0, 13, 28, 46, 66, 88)), (2.040, 1.990, 1.945, 1.915, 1.895, 1.885))

    def testa(s, b, h):
        y0 = teto(abs(np.sin(b)) * .15) - .020 * max(0, 1 - abs(b) / .22)
        rel = np.interp(s, (0, .14, .42, 1), (.016, .026, .012, .008)) + .012 * max(0, 1 - abs(b) / .30)
        return rosto(y0 + s * (alto(b) - y0), b, rel + h)
    P.append(grade("elmo_testa", testa, (0, .14, .42, .72, 1), ang, "placa", .020))

    # moldura em losango e gema
    c = rosto(1.900, 0, .030)
    los = lambda a, l, z: [c + v3(x * l, y * a, z - abs(x) * l * .5) for x, y in ((0, 1), (1, 0), (0, -1), (-1, 0))]
    P.append(pele("elmo_moldura", [los(.098, .060, -.022), los(.094, .056, .008), los(.074, .042, .016), los(.054, .029, .006), los(.050, .026, -.008)], "ouro_claro", W))
    P.append(pele("elmo_gema", [los(.052, .028, -.006), los(.030, .015, .014), los(.001, .001, .020)], "brasa", W))

    # chapas do rosto: beira reta na fenda, vinco no meio e ponta embaixo
    for l in (1, -1):
        def face(s, b, h, l=l):
            x = abs(np.sin(b)) * .15
            y1 = piso(x)
            y0 = np.interp(b, np.radians((11, 30, 58, 104)), (1.556, 1.590, 1.640, 1.672))
            y = y1 + s * (y0 - y1)
            k = np.interp(y, (1.560, 1.640, 1.740), (.74, .90, 1.0))
            rel = np.interp(np.degrees(b), (11, 17, 34, 60, 90), (.010, .016, .020, .008, .004)) + np.interp(s, (0, .10, .5, 1), (.004, .010, .0, .008))
            q = rosto(y, b, rel + h)
            if b < .22:
                q[0] = .031                                 # a beira da fenda desce reta
            return q * v3(l, 1, 1)
        P.append(grade("elmo_face%d" % l, face, (0, .10, .42, .74, 1), np.radians((11, 17, 34, 58, 104)), "placa", .018))

    # fundo: a parede escura de onde a luz sai
    P.append(pele("elmo_fundo", [[rosto(y, b, FUNDO) for b in np.radians(np.linspace(-72, 72, 13))] for y in (1.565, 1.620, 1.680, 1.735, 1.780, 1.840)], "escuro", W, fechada=False))
    q = P[-1]
    a, b, d = (q.V[q.F[30][i]] for i in (0, 1, 3))
    if np.cross(b - a, d - a)[2] < 0:                       # a parede olha para a frente
        q.F = [f[::-1] for f in q.F]

    # nuca: três lâminas sobrepostas que abrem para fora
    for i, (y, r) in enumerate(((1.735, .008), (1.680, .014), (1.625, .022))):
        aba = lambda s, b, h, y=y, r=r: v3(np.sin(b) * (.146 + r + s * .020 + h), y - s * .070, -.030 + np.cos(b) * (.142 + r + s * .026 + h))
        P.append(grade("elmo_nuca%d" % i, aba, (0, .75, 1), np.radians(np.linspace(100, 260, 9)), "placa", .010))

    # abas dos lados: ponta para cima e para trás, recorte fundo e ponta menor embaixo
    z = lambda x, y: .075 - (abs(x) - .12) * .62
    for l, g in ((1, 1.0), (-1, .80)):
        o = [(.120, 1.900), (.205, 1.880), (.300, 1.955), (.272, 1.850), (.248, 1.775), (.196, 1.728), (.205, 1.668), (.160, 1.640), (.126, 1.700)]
        P.append(chapa("elmo_aba%d" % l, [(l * (.12 + (x - .12) * g), y) for x, y in o][::l], z, .024, "placa", W, (l * (.12 + .062 * g), 1.810)))

    # crescente: nasce larga na têmpora, sobe por fora e passa por cima da cabeça
    fora = [(.130, 1.800), (.222, 1.850), (.278, 1.945), (.272, 2.050), (.222, 2.142), (.138, 2.208), (.030, 2.236), (-.080, 2.216), (-.190, 2.148)]
    dentro = [(.050, 1.850), (.098, 1.888), (.148, 1.950), (.172, 2.035), (.152, 2.108), (.094, 2.162), (.018, 2.192), (-.078, 2.192), (-.188, 2.144)]
    P.append(crescente("elmo_lua", fora, dentro, (.016, .034, .042, .038, .034, .028, .022, .014, .002), (.142, .108, .066, .040, .028, .022, .020, .020, .020), "placa", W))
    # chifre curto do outro lado
    fora = [(-.120, 1.806), (-.205, 1.832), (-.248, 1.900), (-.268, 1.998)]
    dentro = [(-.056, 1.856), (-.124, 1.884), (-.196, 1.920), (-.264, 1.994)]
    P.append(crescente("elmo_chifre", fora, dentro, (.014, .030, .024, .002), (.140, .100, .060, .035), "placa", W))
    return P


def acender(P, N, nomes, cor, emi):
    """miolo branco nos olhos e na fenda, azul que cai em volta e lambe a beira das chapas."""
    x, y = np.abs(P[:, 0]), P[:, 1]

    def ate(a, b):
        dx, dy = b[0] - a[0], b[1] - a[1]
        t = np.clip(((x - a[0]) * dx + (y - a[1]) * dy) / (dx * dx + dy * dy), 0, 1)
        return np.hypot(x - a[0] - dx * t, y - a[1] - dy * t), t
    olho, t = ate(*OLHO)
    fenda, _ = ate(*FENDA)
    d = np.minimum(olho - .0100 * np.sin(np.pi * (.12 + .78 * t)), fenda - .0085)
    azul, branco = np.array([.24, .52, 1.0]), np.array([.93, .98, 1.0])
    s = nomes == "elmo_fundo"
    q, k = np.clip(-d[s] / .003, 0, 1)[:, None], np.exp(-np.maximum(d[s], 0) / .014)[:, None]
    cor[s] = (np.array([.03, .05, .16]) * (1 - k) + azul * k * .8) * (1 - q) + branco * q
    emi[s] = np.clip(azul * k * .85 * (1 - q) + branco * q, 0, 1)
    s = (np.char.startswith(nomes, "elmo_face") | (nomes == "elmo_testa")) & (P[:, 2] > .04)
    k = np.exp(-np.maximum(d[s], 0) / .010)[:, None]
    cor[s] = cor[s] * (1 - k * .55) + np.array([.62, .80, 1.0]) * k * .55
    emi[s] += azul * k * .75
