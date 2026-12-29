"""Escudo da Guardiã Lunar, peça por peça: aro de prata em gota comprida com cantos em ponta, face em dois planos,
dois chifres de lua no alto, crescente, cristal e duas estrelas."""
import numpy as np
from malha import Peca, v3
from modelo import J, ESCUDO
from lunar_formas import Z, pele, crescente, estrela, recuo, fecha

W = {"escudo": 1}
E0 = J["escudo"]
# metade direita do contorno, do bico de cima à ponta de baixo
MEIO = [(0, .500), (.045, .462), (.100, .448), (.150, .420), (.190, .398), (.236, .402), (.284, .440), (.282, .330), (.273, .215), (.252, .095), (.220, -.030), (.178, -.155), (.130, -.275), (.070, -.390), (0, -.510)]
CONT = MEIO + [(-x, y) for x, y in MEIO[-2:0:-1]]
LUA_Y, LUA_R = .120, .166


def curva(x, y):
    """o escudo abraça o braço: as beiras caem para trás."""
    return ESCUDO["frente"] - .080 * (x / .27) ** 2 - .040 * (y / .50) ** 2


def pt(x, y, h):
    return E0 + v3(x, y, curva(x, y) + h)


def pecas():
    P = []
    # aro: parede, chanfro de fora, quina alta e chanfro de dentro
    r = [recuo(CONT, d) for d in (0, 0, .030, .058, .062)]
    P.append(pele("es_aro", [[pt(x, y, h) for x, y in c] for c, h in zip(r, (-.026, .014, .042, .030, .002))], "placa", W))

    # face: dois planos que sobem até a quina do meio; o avesso é chapa lisa de couro
    dentro = recuo(CONT, .060)
    n = len(MEIO)
    p = Peca("es_face")
    for lado, (h0, h1, m) in enumerate(((.004, .046, "azul"), (-.026, -.020, "couro"))):
        for s in (1, -1):
            b = len(p.V)
            borda = [(abs(x) * s, y) for x, y in (dentro if lado == 0 else np.array(CONT))[:n]]
            eixo = np.minimum.accumulate([y for _, y in borda])
            for (x, y), ye in zip(borda, eixo):
                for a, c, h in ((x, y, h0), (x * .5, (y + ye) / 2, (h0 + h1) / 2), (0, ye, h1)):
                    p.V.append(pt(a, c, h) if lado == 0 else E0 + v3(a, c, curva(x, y) * abs(a) / max(abs(x), 1e-6) + curva(0, c) * (1 - abs(a) / max(abs(x), 1e-6)) + h))
                    p.UV.append((a, c))
                    p.C.append(lado)
                    p.W.append(W)
            for i in range(n - 1):
                for k in (0, 1):
                    q = (b + i * 3 + k, b + i * 3 + 3 + k, b + i * 3 + 4 + k, b + i * 3 + 1 + k)
                    p.F.append(q[::-1] if (s > 0) == (lado == 0) else q)
                    p.M.append(m)
    p.fechar()
    p.liso = 8
    P.append(p)

    # chifres de lua no alto do aro
    base = lambda pts: [(E0[0] + s * x, E0[1] + y) for x, y in pts]
    zz = [E0[2] + curva(.14, .46) + h for h in (.010, .012, .010, .006, .004)]
    for s in (1, -1):
        P.append(crescente("es_chifre%d" % s, base([(.186, .392), (.202, .452), (.200, .512), (.176, .562), (.134, .596)]), base([(.104, .430), (.142, .468), (.156, .512), (.152, .552), (.132, .592)]), (.022, .026, .022, .016, .002), zz, "placa", W))

    # crescente em volta do cristal, aberta para cima
    fora, dentro_, esp, z = [], [], [], []
    for a in np.linspace(-150, 150, 15):
        t, k = np.radians(a), abs(a) / 150
        q = max(.03, 1 - k ** 2.2)
        d = np.array([np.sin(t), -np.cos(t)])
        c = np.array([0, LUA_Y])
        o, i = c + d * LUA_R, c + d * LUA_R * (1 - .44 * q) + np.array([0, .004])
        fora.append(E0[:2] + o)
        dentro_.append(E0[:2] + i)
        esp.append(.006 + .020 * q)
        m = (o + i) / 2
        z.append(E0[2] + curva(*m) + .046 - .034 * abs(m[0]) / .2)
    P.append(crescente("es_lua", fora, dentro_, esp, z, "ouro_claro", W, .5))

    # cristal de quatro pontas, estrela em cima e estrela comprida embaixo
    P.append(estrela("es_gema", pt(0, LUA_Y + .012, .060), .125, .060, .044, "brasa", W, .30))
    P.append(estrela("es_estrela0", pt(0, .352, .050), .066, .036, .016, "ouro_claro", W))
    P.append(estrela("es_estrela1", pt(0, -.150, .050), .100, .046, .018, "ouro_claro", W))
    return P
