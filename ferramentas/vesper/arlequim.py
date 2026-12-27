"""Skin Reflexo da Loucura da Vesper: arlequim de máscara espelhada e lâminas de espelho partido.
Usa o mesmo esqueleto, as mesmas poses e as mesmas peças de modelagem da Vesper; muda a roupa, as armas,
a pintura e acrescenta um osso em cada chifre do capuz, que balança com a cabeça.
Gerar: python ferramentas/vesper/gerar.py --arlequim. Onde mudar cor: TONS. Losangos: funções losango e casaco."""
import numpy as np
import modelo
from malha import v3, unit, loft, membro, tubo, bulbo, pena, painel, pano, espelhar
from modelo import JUNTAS, J, SAIAS, CAPA_U, capa_ponto, cintura, troca_lado

X, Y, Z = v3(1, 0, 0), v3(0, 1, 0), v3(0, 0, 1)
# lado -X (esquerda de quem olha): chifre xadrez, manga preta, manopla de losangos. Lado +X: chifre listrado, manga lilás, perna de losangos
SEPARADAS = ("saia_FR", "chifre", "manga", "manopla", "coxa", "canela")
CHIFRE = [(.040, 1.915, -.030), (.095, 2.010, -.033), (.150, 2.062, -.036), (.212, 2.078, -.040), (.272, 2.052, -.043), (.320, 1.990, -.045), (.357, 1.890, -.045), (.382, 1.790, -.040), (.392, 1.690, -.030)]
CHIFRE_R = (.128, .126, .114, .099, .085, .071, .054, .034, .012)
INC = np.radians(15)
YI, ZI = v3(0, np.cos(INC), -np.sin(INC)), v3(0, np.sin(INC), np.cos(INC))
HC = v3(0, 1.838, 0)


def preparar():
    """Chame antes de importar geometria, pintura, animacao e glb: eles leem o modelo na importação."""
    for l, s in (("R", 1), ("L", -1)):
        JUNTAS["chifre." + l] = ("head", (.150 * s, 2.045, -.035))
    modelo.OSSOS[:] = list(JUNTAS)
    for l in "RL":
        J["chifre." + l] = v3(*JUNTAS["chifre." + l][1])
    modelo.montar = montar
    import tecido
    chifres(tecido)


# ---------------------------------------------------------------- balanço dos chifres
def chifres(tecido, freq=2.3, amort=.22, teto=26.0):
    """Mola na ponta de cada chifre, gravada nos clipes: nada disso é calculado durante a partida."""
    from poses import rot
    capa0, ossos0, fila = tecido.capa, tecido.ossos_capa, []

    def capa(S, dt, vento, ciclo, giro=None):
        n, w = len(S), 2 * np.pi * freq
        G = [rot((0, 1, 0), g) for g in (giro if giro is not None else np.zeros(n))]
        sai = [dict() for _ in range(n)]
        for l, s in (("R", 1), ("L", -1)):
            r = v3(.242 * s, -.355, .005)                       # do osso até a ponta, em repouso
            o = J["chifre." + l] - J["head"]
            H = np.array([G[i] @ S[i][0]["head"] for i in range(n)])
            P = np.array([G[i] @ S[i][1]["head"] for i in range(n)]) + H @ o
            alvo = P + H @ r
            x, vel = alvo[0].copy(), np.zeros(3)
            for i in list(range(n - 1)) * 6 + [0] if ciclo else list(range(n)):
                for _ in range(8):
                    vel += (w * w * (alvo[i] - x) - 2 * amort * w * vel + v3(0, 0, -vento * 3.2)) * dt / 8
                    x = x + vel * dt / 8
                d = unit(H[i].T @ (x - P[i]))
                e = np.cross(unit(r), d)
                a = min(np.degrees(np.arcsin(min(1, np.linalg.norm(e)))), teto)
                sai[i][l] = rot(e, a) if a > .05 else np.eye(3)
            if ciclo:
                sai[n - 1][l] = sai[0][l]
        fila[:] = sai
        return capa0(S, dt, vento, ciclo, giro)

    def ossos(Xc, R, T):
        ossos0(Xc, R, T)
        b = fila.pop(0)
        for l in "RL":
            R["chifre." + l] = R["head"] @ b[l]
    tecido.capa, tecido.ossos_capa = capa, ossos


# ---------------------------------------------------------------- corpo
def peso_capa(u, t, preso, onde="chest"):
    """Pesos nas correntes da capa; preso (0 a 1) = quanto ainda segue o corpo."""
    a = np.clip(np.interp(u, CAPA_U, range(5)), 0, 4)
    c0 = min(3, int(a))
    g = np.clip(np.interp(t, (.0, .17, .505, .835, 1), (0, 0, 1, 2, 2)), 0, 2)
    g0 = min(1, int(g))
    o = {onde: preso}
    for c, wu in ((c0, 1 - (a - c0)), (c0 + 1, a - c0)):
        for h, wg in ((g0, 1 - (g - g0)), (g0 + 1, g - g0)):
            if wu * wg > .01:
                o["capa%d_%d" % (c + 1, h + 1)] = wu * wg * (1 - preso)
    return {b: w for b, w in sorted(o.items(), key=lambda k: -k[1])[:4] if w > .004}


def montar():
    P = []

    def add(p, par=False):
        P.append(p)
        if par:
            q = espelhar(p, troca_lado)
            if p.nome.startswith(SEPARADAS):
                del q.espelho_de                                 # pintura própria em cada lado
            P.append(q)
    hips, chest, head = {"hips": 1}, {"chest": 1}, {"head": 1}
    # tronco do casaco
    T = [(.92, .150, .118, 0), (1.00, .178, .138, 0), (1.09, .168, .132, 0), (1.18, .148, .120, .004), (1.29, .170, .132, .008),
         (1.41, .204, .148, .008), (1.51, .206, .142, 0), (1.575, .160, .115, -.005), (1.62, .085, .080, -.005)]
    w = [hips, hips, {"hips": .75, "spine": .25}, {"hips": .15, "spine": .85}, {"spine": .55, "chest": .45}] + [chest] * 4
    add(loft("tronco", [(v3(0, y, cz), X * rx, Z * rz) for y, rx, rz, cz in T], n_seg=16, mats="casaco", pesos=w, expo=2.5))
    # cinto magenta com fivela
    an = [(v3(0, 1.10 + dy, .002), X * (.166 + .018 * q) + Y * .012, Z * (.130 + .018 * q), 2.4) for dy, q in ((-.034, .1), (-.028, 1), (.028, 1), (.034, .1))]
    add(loft("cinto", an, n_seg=16, mats="tira", pesos={"hips": .8, "spine": .2}, tampa=(False, False)))

    def fiv(u, v, h):
        a = np.radians(24) + u * .20
        return v3(np.sin(a) * (.186 + h), 1.106 + v * .040, np.cos(a) * (.150 + h))
    add(painel("cinto_fivela", [(-1, 1), (1, 1), (1, -1), (-1, -1)], fiv, mats=("tira", "aco"), pesos={"hips": .8, "spine": .2}, moldura=.42, relevo=.012, fundo=.006))

    # frente e lados do casaco: pontas compridas presas aos ossos do saiote
    comp, meia = {"saia_FR": .47, "saia_R": .53}, {"saia_FR": 27, "saia_R": 34}
    for nome, l in comp.items():
        def ss(u, v, h, nome=nome, l=l):
            t = (1 - v) / 2
            return cintura(SAIAS[nome] + u * meia[nome] * (1 - .12 * t), .016 + .115 * t + h) + v3(0, 1.085 - l * t, 0)
        ponta = .45 if nome == "saia_FR" else .15
        cont = [(-1, 1), (-.33, 1), (.33, 1), (1, 1), (1.02, .1), (.95, -.55), (ponta + .14, -1.0), (ponta, -1.16), (ponta - .3, -.72), (-.72, -.18), (-1.0, .30)]
        add(painel(nome, cont, ss, mats=("saia", "saia_barra"), pesos={nome: 1}, moldura=.10, relevo=.006, fundo=.008, forro="forro"), True)

    # costas do casaco: duas caudas em ponta sobre as correntes de pano da capa
    nu, nv = 21, 8
    us, ts = np.linspace(-1, 1, nu), np.linspace(.36, 1, nv)
    dente = [.70, .80, .92, 1.06, .97, .86, .93, .84, .74, .64, .55, .66, .78, .90, .99, .90, 1.0, 1.10, .96, .82, .70]
    G = np.zeros((nu, nv, 3))
    tt = np.zeros((nu, nv))
    for i, u in enumerate(us):
        for j in range(nv):
            q = j / (nv - 1)
            t = tt[i, j] = .36 + (dente[i] - .36) * q
            a = np.pi - np.radians(98) * u
            perto = v3(np.sin(a) * .186, 1.115, np.cos(a) * .150)
            longe = capa_ponto(u * .92, min(1, t), 1 + max(0, t - 1) * 1.1)
            m = np.clip((t - .36) / .30, 0, 1)
            m = m * m * (3 - 2 * m)
            G[i, j] = perto * (1 - m) + longe * m
            G[i, j, 1] = 1.115 + (longe[1] - 1.115) * q if t < .60 and longe[1] > 1.115 else min(1.115, G[i, j, 1])
            G[i, j] += unit(v3(u * .8, .1, -1)) * .016 * np.sin(u * np.pi * 3) * m
    add(pano("caudas", G, .012, ("saia", "forro"), lambda i, j: peso_capa(us[i] * .92, min(1, tt[i, j]), 1 - np.clip((tt[i, j] - .38) / .17, 0, 1), "hips")))

    # cachecol: duas voltas, duas fitas rasgadas nas costas e uma na frente
    pg = [{"chest": 1}, {"chest": 1}, {"chest": .85, "head": .15}, {"chest": .7, "head": .3}, {"chest": .6, "head": .4}, {"chest": .6, "head": .4}]
    for i, (dy, k_, queda) in enumerate(((-.026, 1.12, .070), (.004, .98, .035))):
        an = [(v3(0, y + dy, cz), X * rx * k_, Z * rz * k_ - Y * queda * q_, 2.2) for y, rx, rz, cz, q_ in
              ((1.525, .125, .110, .0, .8), (1.545, .160, .138, .008, 1), (1.592, .172, .150, .012, 1), (1.640, .158, .140, .014, 1), (1.655, .130, .118, .014, .9), (1.625, .095, .090, .012, .6))]
        add(loft("gola%d" % i, an, n_seg=16, mats="cachecol", pesos=pg, tampa=(False, False)))
    add(bulbo("no_cachecol", (.035, 1.560, -.150), (.048, .052, .036), n_seg=8, mats="cachecol", pesos=chest))
    for n, (u0, u1, fim, larg) in enumerate(((.10, .62, .80, .062), (-.02, -.50, .66, .056))):
        nl = 10
        G = np.zeros((4, nl, 3))
        W = {}
        for j in range(nl):
            t = fim * j / (nl - 1)
            for i in range(4):
                e = (i / 3 * 2 - 1)
                u = u0 + (u1 - u0) * (t / fim) ** 1.2 + .07 * np.sin(t * 9 + n * 2)
                tf = t * (1 + (.10 if i in (0, 2) else -.07) * (j == nl - 1))
                c = capa_ponto(u, tf)
                fora = unit(v3(u * .8, .15, -1))
                G[i, j] = c + v3(1, -.25 * np.sign(u1), 0) * e * larg * (1 + .35 * t / fim) + fora * (.030 + .055 * t + .020 * np.sin(t * 12 + e * 1.2 + n))
                W[i, j] = peso_capa(u, t, max(0.0, 1 - t / .12))
        add(pano("fita%d" % n, G, .008, ("fita", "fita"), lambda i, j, W=W: W[i, j]))

    def frente(y):
        ys = [r[0] for r in T]
        return np.interp(y, ys, [r[2] for r in T]) + np.interp(y, ys, [r[3] for r in T])
    G = np.zeros((3, 8, 3))
    for j, y in enumerate(np.linspace(1.545, .800, 8)):
        for i in range(3):
            z = frente(max(y, 1.02)) + (.020 if y > 1.2 else .040) + .012 * (i == 1)
            G[i, j] = v3(.040 + (i - 1) * (.040 + .010 * (1.5 - y)), y - (.045 if i == 1 and j == 7 else 0), z)
    ys = np.linspace(1.545, .800, 8)
    add(pano("fita_frente", G[::-1], .010, ("fita", "fita"), lambda i, j: {"chest": 1} if ys[j] > 1.38 else ({"spine": .6, "chest": .4} if ys[j] > 1.2 else ({"hips": .8, "spine": .2} if ys[j] > 1.0 else {"hips": .5, "saia_FR": .5}))))

    # pernas: calça fofa no joelho, tiras magenta com fivela, bota baixa
    q, k, ft = J["thigh.R"], J["shin.R"], J["foot.R"]
    pw = [{"hips": .7, "thigh.R": .3}, {"hips": .2, "thigh.R": .8}, {"thigh.R": 1}, {"thigh.R": 1}, {"thigh.R": .85, "shin.R": .15}, {"thigh.R": .4, "shin.R": .6}]
    add(membro("coxa", q + (0, .03, 0), k - (0, .03, 0), [(0, .088, .100), (.2, .102, .112), (.45, .100, .108), (.72, .090, .098), (.88, .094, .102), (1, .078, .086)],
               n_seg=10, mats="calca", pesos=pw), True)
    add(membro("canela", k + (0, .03, 0), ft, [(0, .084, .092), (.12, .090, .100, 0, -.004), (.22, .068, .078, 0, -.006), (.45, .070, .080, 0, -.010), (.70, .058, .066, 0, -.004), (1, .056, .062)],
               n_seg=10, mats="calca", pesos=[{"thigh.R": .35, "shin.R": .65}] + [{"shin.R": 1}] * 5), True)
    for i, (t, r) in enumerate(((.25, .083), (.42, .084))):
        add(membro("tira_perna%d" % i, k + (0, .03, 0), ft, [(t, r - .014, r - .004, 0, -.008), (t + .006, r, r + .010, 0, -.008), (t + .075, r, r + .010, 0, -.008), (t + .081, r - .014, r - .004, 0, -.008)],
                   n_seg=10, mats="tira", pesos={"shin.R": 1}, tampa=(False, False)), True)
        add(bulbo("tira_fivela%d" % i, k + (ft - k) * (t + .02) + v3(.034, .004, .078), (.022, .022, .014), n_seg=6, n_an=2, mats="aco", pesos={"shin.R": 1}), True)
    add(membro("bota_cano", v3(k[0] + .010, .290, -.006), ft - (0, .02, 0), [(.0, .078, .088), (.0, .104, .116), (.12, .108, .120), (.48, .092, .102), (.50, .072, .082), (1, .070, .078)],
               n_seg=10, mats=["bota", "couro", "couro", "bota", "bota"], pesos={"shin.R": 1}, expo=2.5), True)
    an = []
    for z, rx, h, ex in ((-.105, .046, .10, 3), (-.095, .062, .145, 3.2), (-.03, .070, .185, 3.0), (.05, .074, .160, 3.0), (.115, .084, .130, 3.2), (.185, .082, .112, 2.8), (.235, .062, .088, 2.5), (.262, .028, .054, 2.2)):
        an.append((v3(ft[0] + .006, h / 2, ft[2] + z), X * rx, Y * h / 2, ex))
    add(loft("bota", an, n_seg=12, mats="bota", pesos={"foot.R": 1}, fase=np.pi / 12), True)
    for i, z0 in enumerate((.008, .078)):
        add(loft("bota_tira%d" % i, [(v3(ft[0] + .006, h * .5 + .006, ft[2] + z0 + z), X * rx, Y * h * .5, 3.0) for z, rx, h in ((0, .068, .150 - .2 * z0), (.003, .083, .180 - .32 * z0), (.030, .085, .168 - .32 * z0), (.033, .070, .140 - .2 * z0))],
                 n_seg=12, mats="tira", pesos={"foot.R": 1}, fase=np.pi / 12, tampa=(False, False)), True)

    # braços: manga, manopla aberta no cotovelo
    ua, fa, ha, mt = J["upper_arm.R"], J["forearm.R"], J["hand.R"], J["adaga.R"]
    pw = [{"chest": .5, "upper_arm.R": .5}, {"upper_arm.R": 1}, {"upper_arm.R": 1}, {"upper_arm.R": .85, "forearm.R": .15}, {"upper_arm.R": .5, "forearm.R": .5}, {"forearm.R": 1}]
    add(membro("manga", ua + (-.03, .012, 0), fa + unit(ha - fa) * .05, [(0, .070, .078), (.25, .084, .090), (.55, .076, .082), (.78, .072, .078), (.92, .068, .074), (1, .056, .062)],
               n_seg=10, mats="manga", pesos=pw), True)
    add(membro("manopla", fa, ha, [(.20, .050, .054), (.02, .090, .096), (.02, .100, .106), (.30, .080, .086), (.62, .062, .067), (.92, .062, .067), (.92, .046, .050)],
               n_seg=10, mats=["forro", "manopla_barra", "manopla", "manopla", "manopla", "manopla_barra"], pesos={"forearm.R": 1}), True)

    def ombro(u, v, h):
        a, b = np.radians(4 + 80 * (1 - v) / 2), np.radians(64 * u)
        return ua + v3(.010, -.010, 0) + v3(np.sin(a) * np.cos(b), np.cos(a) * np.cos(b), np.sin(b)) * (.100 + .022 * max(0, -v) + h)
    add(painel("ombro", [(-1, 1), (-.4, 1), (.4, 1), (1, 1), (1.02, .2), (.80, -.40), (0, -1.16), (-.80, -.40), (-1.02, .2)], ombro, mats=("manga_ombro", "manga_ombro"),
               pesos={"ombreira.R": 1}, moldura=.12, relevo=.006, fundo=.014, forro="forro"), True)
    s, rc = .60, .025
    an = [(mt + v3(dx * s, -t * s, 0), X * rx * s, Z * rz * s, 3.0) for t, rx, rz, dx in
          ((-.17, .070, .078, .010), (-.10, .088, .108, .03), (-.03, .075, .128, .072), (.05, .07, .130, .084), (.10, .055, .122, .072), (.125, .03, .105, .052))]
    add(loft("dorso_mao", an, n_seg=10, mats="luva", pesos=[{"forearm.R": .4, "hand.R": .6}] + [{"hand.R": 1}] * 5), True)
    for i in range(4):
        cur, ra = [], []
        for a, r in ((-38, .036), (-62, .040), (-95, .039), (-130, .036), (-165, .037), (-200, .034), (-222, .026)):
            a = np.radians(a)
            rr = (rc + .034 * s) * (1.12 if r == .040 else 1.0)
            cur.append(mt + v3(np.cos(a) * rr, np.sin(a) * rr, (-.099 + .066 * i) * s))
            ra.append(r * s)
        add(tubo("dedo%d" % i, cur, ra, n_seg=5, achata=(.93, 1.0), expo=2.6, mats="luva", pesos={"hand.R": 1}), True)
    pol = ((.02, .105, .080, .040), (-.045, .080, .105, .042), (-.100, .018, .105, .040), (-.104, -.050, .080, .034), (-.088, -.072, .060, .022))
    add(tubo("polegar", [mt + v3(x, y, z) * s for x, y, z, _ in pol], [r * s for *_, r in pol], n_seg=6, expo=2.6, mats="luva", pesos={"hand.R": 1}), True)

    # lâminas de espelho partido: cabo e guarda de aço preto espinhoso, fio reto e largo com degraus
    ad = {"adaga.R": 1}
    add(loft("cabo", [(mt + Z * z, X * r, Y * r, 2) for z, r in ((-.125, .021), (-.085, rc), (0, rc * 1.04), (.085, rc), (.115, .023))], n_seg=8, mats="cabo", pesos=ad), True)
    add(loft("pomo", [(mt + Z * z, X * r * .7, Y * r, 2) for z, r in ((-.235, .003), (-.190, .050), (-.165, .034), (-.140, .046), (-.112, .024))], n_seg=4, mats="aco", pesos=ad), True)
    add(loft("colar", [(mt + Z * z, X * r * .62, Y * r, 2.2) for z, r in ((.098, .028), (.108, .060), (.150, .074), (.215, .050), (.275, .004))], n_seg=6, mats="aco", pesos=ad), True)
    for i, (sy, y1, z1) in enumerate(((1, .135, .185), (-1, .135, .185), (1, .110, .085), (-1, .110, .085))):
        add(tubo("guarda%d" % i, [mt + v3(0, sy * a * y1, .128 + (z1 - .128) * b) for a, b in ((.2, 0), (.6, .3), (1, 1))], (.024, .017, .002), n_seg=4, achata=(1, .7), cima=(1, 0, 0), mats="aco", pesos=ad), True)
    Lb, an = .690, []
    for t, h, dy in ((0, .040, 0), (.07, .092, .006), (.20, .076, -.004), (.23, .092, .008), (.44, .078, .004), (.47, .066, -.006), (.70, .056, -.004), (.86, .034, -.008), (1, .002, -.014)):
        an.append((mt + v3(0, dy, .165 + Lb * t), Y * -h, X * (.024 * (1 - t) + .003), 2))
    add(loft("lamina", an, n_seg=4, mats="cristal", pesos=ad, tampa=(True, False)), True)
    for i, (y0, z0, y1, z1, l) in enumerate(((.050, .190, .128, .330, .026), (-.052, .185, -.124, .300, .024), (.030, .215, .058, .420, .022), (-.040, .330, -.106, .455, .020))):
        add(pena("farpa%d" % i, mt + v3(.004, y0, z0), mt + v3(.010, y1, z1), l, X, mats="cristal", pesos=ad), True)
    # borla só na mão de -X
    m2 = mt * (-1, 1, 1)
    add(tubo("pomo_fio", [m2 + v3(0, y, z) for y, z in ((-.030, -.170), (-.065, -.176), (-.095, -.180))], (.006, .010, .012), n_seg=5, cima=(1, 0, 0), mats="tira", pesos={"adaga.L": 1}))
    add(tubo("pomo_borla", [m2 + v3(0, y, z) for y, z in ((-.090, -.180), (-.110, -.181), (-.180, -.186), (-.235, -.190))], (.012, .022, .026, .034), n_seg=7, cima=(1, 0, 0), mats="tira", pesos={"adaga.L": 1}))

    # capuz redondo com dois chifres e pingente na ponta
    R_ = [(.090, .122, .162, 0), (.128, .136, .180, .002), (.106, .158, .204, .004), (.045, .172, .216, .006), (-.035, .172, .214, .004), (-.110, .150, .190, .000), (-.170, .108, .142, -.006), (-.205, .050, .070, -.006), (-.215, .008, .010, -.006)]
    hw = [head] * 5 + [{"head": .9, "chest": .1}] * 4
    add(loft("capuz", [(HC + ZI * z + YI * dy, X * rx, YI * ry, 2.0) for z, rx, ry, dy in R_], n_seg=18, mats=["capuz_borda"] * 2 + ["capuz"] * 6, pesos=hw, pico=.16, tampa=(False, True)))
    add(loft("capuz_forro", [(HC + ZI * z, X * rx, YI * ry, 2.0) for z, rx, ry in ((.086, .124, .164), (.02, .124, .164), (-.04, .10, .13))], n_seg=18, mats="escuro", pesos=head, pico=.16, tampa=(False, True), fora=-1))
    pc = [head, head, {"head": .8, "chifre.R": .2}, {"head": .35, "chifre.R": .65}] + [{"chifre.R": 1}] * 5
    add(tubo("chifre", CHIFRE, CHIFRE_R, n_seg=10, mats="chifre", pesos=pc, tampa=(False, True)), True)
    add(loft("pingente", [(v3(.393, y, -.029), X * r, Z * r, 2) for y, r in ((1.622, .003), (1.655, .024), (1.690, .015), (1.702, .017))], n_seg=6, mats="aco", pesos={"chifre.R": 1}), True)

    # máscara: ovo espelhado, sem olhos
    def masc(u, v, h):
        return MC + X * u * MR[0] + YI * v * MR[1] + ZI * (h + .060 * (1 - .85 * u * u) - .024 * v * v)
    cont = [(0, 1.10), (.42, 1.02), (.78, .78), (.98, .38), (1.0, -.06), (.84, -.52), (.52, -.94), (.22, -1.20), (0, -1.28)]
    cont = cont + [(-u, v) for u, v in cont[-2:0:-1]]
    add(painel("mascara", cont, masc, mats=("mascara", "mascara"), pesos=head, moldura=.24, relevo=0, fundo=.030, pico=.012))
    return P


MC, MR = v3(0, 1.836, .076), (.108, .134)

# ---------------------------------------------------------------- pintura
TONS = {  # base, sombra, luz
    "preto": ("2a262f", "110f15", "5a5265"), "branco": ("cfc8d6", "82789a", "f7f3fb"), "magenta": ("b4207f", "570d42", "ee62ba"), "prata": ("a7a3b4", "5d586e", "dcd8e6"),
    "lilas": ("a580c2", "5b4380", "dcc2f0"), "aco": ("35323d", "121017", "8c8599"), "couro": ("4a3f42", "1f191c", "85747a"), "luva": ("2f2b3b", "14121b", "625a78"), "bota": ("292730", "100f15", "6b657c"),
    "vinho": ("7c1259", "3a0829", "c13c93"), "escuro": ("0d0a12", "07060b", "17131d"),
}
MATERIAIS = ["casaco", "saia", "saia_barra", "forro", "cachecol", "fita", "tira", "aco", "calca", "bota", "couro", "manga", "manga_ombro", "manopla", "manopla_barra", "luva", "cabo", "cristal", "capuz", "capuz_borda", "escuro", "chifre", "mascara"]
LISO = {"forro": "magenta", "tira": "magenta", "aco": "aco", "bota": "bota", "couro": "couro", "luva": "luva", "cabo": "preto", "escuro": "escuro", "capuz_borda": "preto", "manga_ombro": "preto", "saia_barra": "preto"}


def pintar(G):
    import pintura as pt
    from scipy import ndimage
    pt.MATS[:] = MATERIAIS
    B, ID, PC = pt.rasterizar(G)
    m = ID >= 0
    P, N = B[m][:, :3], B[m][:, 3:6]
    N = N / np.maximum(1e-6, np.linalg.norm(N, axis=1))[:, None]
    ao, bo, uvm, id_ = B[m][:, 6], np.clip(B[m][:, 7], -1, 1), B[m][:, 8:10], ID[m]
    nome = G["nomes"][PC[m]].astype(str)
    eh = lambda *n: np.isin(id_, [MATERIAIS.index(x) for x in n])
    nm = lambda *n: np.any([np.char.startswith(nome, x) for x in n], axis=0)
    r1, r2 = pt.Ruido(3), pt.Ruido(11)
    larga = r1(P, 7.0) * .6 + r1(P, 15.0) * .4 - .5
    pinc = r2(P * np.array([1, .35, 1]), 52.0) - .5
    # receita: peso de cada tom em cada ponto; a luz vem depois, igual para todos
    nt = list(TONS)
    K = np.zeros((len(P), len(nt)), np.float32)

    def poe(s, tom, f=1.0):
        f = np.broadcast_to(np.clip(f, 0, 1), (len(P),))[s][:, None]
        K[s] = K[s] * (1 - f)
        K[s, nt.index(tom)] += f[:, 0]
    for mat, tom in LISO.items():
        poe(eh(mat), tom)
    x, y, z = P.T

    def losango(p, q, claro="branco", escuro="preto", rosa=None, s=None, macio=.05):
        """Losangos de um período em p e um em q. rosa(a, b) diz quais células escuras viram magenta."""
        a, b = p + q, p - q
        f = .5 + np.sin(np.pi * a) * np.sin(np.pi * b) / macio
        poe(s, claro)
        poe(s, escuro, f)
        if rosa is not None:
            poe(s, "magenta", np.where(rosa(np.floor(a).astype(int), np.floor(b).astype(int)), f, 0))
    ang = np.arctan2(x, z) / (2 * np.pi)
    # casaco: losangos no peito e nas costas, ombros e lado +X da frente pretos
    s = eh("casaco")
    losango(ang * 10, y / .185, rosa=lambda a, b: (a - b) % 10 == 7, s=s)
    lado = np.abs(ang) * 360
    frente = N[:, 2] > .0
    poe(s, "preto", ((x - .035) / .006) * frente)
    poe(s & ~frente, "preto", (np.abs(x) - .150) / .006)
    poe(s & frente & (x < 0), "magenta", (-.128 - x) / .006 * (y > 1.12))
    poe(s, "branco", (1 - np.abs(x - .035) / .007) * frente * 1.5)
    # saia e caudas do casaco: losangos maiores para baixo; a frente de +X é preta
    s = eh("saia")
    losango(ang * 16, y / .200, rosa=lambda a, b: ((a * 3 + b * 5) % 11 == 0), s=s)
    s = s & nm("saia_FR") & (x > 0)
    poe(s, "preto")
    s = eh("saia") & nm("caudas") & (x > 0) & (np.abs(x) < .20) & (y < .80)      # a ponta magenta de dentro, do desenho
    poe(s, "magenta", (.80 - y - (.20 - x) * .2) / .008)
    # cachecol e fitas
    s = eh("cachecol")
    c = np.floor(ang * 15 + y * 9).astype(int) % 5
    for i, t in enumerate(("branco", "preto", "branco", "magenta", "preto")):
        poe(s & (c == i), t)
    s = eh("fita") & nm("fita0", "fita1")
    f1 = nm("fita1")
    corte = y + .25 * x + .02 * larga
    poe(s, "preto")
    poe(s, "branco", np.minimum((1.24 - corte) / .012, (corte - np.where(f1, 1.02, .86)) / .012))
    poe(s, "magenta", (np.where(f1, .96, .72) - corte) / .012)
    s = eh("fita") & nm("fita_frente")
    losango((x - .04) / .095, y / .150, rosa=lambda a, b: (a - b) % 4 == 1, s=s)
    poe(s, "magenta", (.90 - y) / .010)
    # calça: preta; na perna de +X, losangos na frente do joelho
    s = eh("calca")
    poe(s, "preto")
    d = s & (x > 0)
    px = (x - .125) / .078
    f = np.clip((.50 - np.abs(px) * .5) / .03, 0, 1) * (N[:, 2] > .05) * np.clip((.80 - y) / .01, 0, 1)
    ca = np.sin(np.pi * (px * .5 + y / .15)) * np.sin(np.pi * (px * .5 - y / .15))
    poe(d, "branco", f * (.5 - ca / .10))
    # mangas e manoplas
    s = eh("manga")
    poe(s & (x < 0), "preto")
    poe(s & (x > 0), "lilas")
    s = eh("manopla", "manopla_barra")
    per = np.array([uvm[nome == n][:, 0].max() if (nome == n).any() else 1 for n in ("manopla", "manopla_L")])
    volta = uvm[:, 0] / np.where(nome == "manopla_L", per[1], per[0])
    e = s & (x < 0)
    poe(e, "branco")
    losango(volta * 4, y / .130, claro="branco", escuro="magenta", s=e & eh("manopla"))
    d = s & (x > 0)
    poe(d, "preto")
    t = np.interp(y, (1.005, 1.265), (1, 0))
    poe(d, "magenta", (.085 - np.abs(t - .70)) / .02)
    # capuz: xadrez, com o lado +X da frente todo magenta
    s = eh("capuz")
    Q = P - HC
    zi, yi = Q @ ZI, Q @ YI
    losango(np.arctan2(x, yi) / (2 * np.pi) * 12, zi / .130, s=s)
    losango(x / .105, yi / .165, s=s & (zi < -.075))             # nuca: sem isso os losangos viram estrela no polo
    poe(s, "magenta", np.minimum((x - .004) / .006, (zi + .055 + .5 * np.abs(x)) / .006))
    # chifres: +X listrado de magenta e prata, -X xadrez que vira magenta na ponta
    s = eh("chifre")
    comp = uvm[:, 1] / uvm[s][:, 1].max()
    vol = uvm[:, 0] / uvm[s][:, 0].max()
    d = s & (x > 0)
    poe(d, "magenta")
    poe(d, "prata", .5 + np.sin((comp * 5.2 + .06 * np.sin(vol * 2 * np.pi)) * 2 * np.pi) / .25)
    e = s & (x < 0)
    losango(vol * 5, comp * 4.6, rosa=lambda a, b: False, s=e)
    ce = np.sin(np.pi * (vol * 5 + comp * 4.6)) * np.sin(np.pi * (vol * 5 - comp * 4.6))
    poe(e, "magenta", np.clip((comp - .52) / .01, 0, 1) * (.5 - ce / .10))
    # máscara e cristal são pintados inteiros mais abaixo
    poe(eh("mascara", "cristal"), "prata")

    base, esc, luz = (K @ np.array([pt.HEX(TONS[n][i]) for n in nt], np.float32) for i in range(3))
    v = .52 + .28 * N[:, 1] + .08 * N[:, 2] + .34 * larga + .14 * pinc + .85 * (ao - .80)
    cor = np.where((v < .5)[:, None], pt.mistura(esc, base, v * 2), pt.mistura(base, luz, (v - .5) * 1.4))
    cor = pt.mistura(cor, luz, np.clip(bo * 1.2 - .14 + pinc * .35, 0, .75))
    cor = pt.mistura(cor, esc, np.clip(-bo * 1.1, 0, .55))
    emi = np.zeros_like(cor)
    # dobras largas nas caudas e fitas
    s = nm("caudas")
    dob = np.sin(ang * 2 * np.pi * 9)
    cor[s] *= (.90 + .14 * dob[s] * np.clip((1.1 - y[s]) * 2, 0, 1))[:, None]
    s = eh("aco", "bota")
    f = np.exp(-((N[:, 1] - .42 - larga * .6) / .18) ** 2)
    cor[s] = pt.mistura(cor[s], pt.HEX("b9b2cc"), f[s] * .38)
    s = eh("cabo")
    t = np.sin((uvm[:, 1] + uvm[:, 0] * .45) * 210)
    cor[s] = pt.mistura(cor[s], pt.HEX("7c1259"), np.clip(t[s] - .35, 0, 1) * 1.1)
    # máscara: pérola espelhada com reflexos na diagonal
    s = eh("mascara")
    u = x[s] / MR[0]
    w = (P[s] - MC) @ YI / MR[1]
    dg = w * .8 + u * .55 + larga[s] * .5
    c = np.tile(pt.HEX("cfc9e2"), (s.sum(), 1))
    for cx, lg, h, f in ((.62, .16, "ffffff", .95), (.28, .10, "a9b4dc", .75), (.04, .13, "f3e6f4", .8), (-.24, .10, "e6b9d2", .75), (-.48, .14, "9fb2d6", .7), (-.80, .14, "f0eafa", .6)):
        c = pt.mistura(c, pt.HEX(h), np.exp(-((dg - cx) / lg) ** 2) * f)
    beira = np.clip((np.sqrt(u * u + np.where(w > 0, w / 1.08, w / 1.26) ** 2) - .78) / .22, 0, 1)
    c = pt.mistura(c, pt.HEX("5a4c78"), beira ** 1.5 * .8)
    cor[s], emi[s] = c * .86, c * (.16 * (1 - beira))[:, None]
    # espelho partido: cada estilhaço com um reflexo próprio e a rachadura clara entre eles
    s = eh("cristal")
    rng = np.random.default_rng(14)
    A = J["adaga.R"]
    q = np.stack([(P[s][:, 2] - A[2] - .165) / .69, (P[s][:, 1] - A[1]) / .30], 1)
    q[:, 1] += np.sign(P[s][:, 0] - A[0]) * 3                    # cada face da lâmina quebra de um jeito
    sem = np.concatenate([np.stack([rng.uniform(-.02, 1.0, 18), rng.uniform(-.28, .28, 18) + l * 3], 1) for l in (-1, 1)])
    D = np.linalg.norm((q[:, None] - sem[None]) * (1.0, 1.25), axis=2)
    o = np.argsort(D, axis=1)[:, :2]
    d1, d2 = np.take_along_axis(D, o, 1).T
    vidro = np.array([pt.HEX(h) for h in ("dfe9f6", "8397c4", "e2bfe2", "a5dbe2", "666c94", "ee9cc9", "f4f2fb", "9088c4")])
    c = vidro[rng.integers(0, len(vidro), len(sem))][o[:, 0]]
    rel = q - sem[o[:, 0]]
    grad = np.clip(.5 + (rel[:, 0] * 3 + rel[:, 1] * 4) * np.where(o[:, 0] % 2, 1, -1), 0, 1)
    c = pt.mistura(c * .74, np.ones(3), grad * .38)
    c = pt.mistura(c, pt.HEX("5c5a78"), np.clip(1 - (d2 - d1) / .034, 0, 1) * .85)
    c = pt.mistura(c, pt.HEX("ffffff"), np.clip(1 - (d2 - d1) / .012, 0, 1))
    c = pt.mistura(c, pt.HEX("ffffff"), np.clip(bo[s] * 1.1 - .2, 0, .7))
    cor[s], emi[s] = c * .84, c * (.12 + .12 * grad)[:, None]

    img, im2 = np.zeros((pt.TAM, pt.TAM, 3), np.float32), np.zeros((pt.TAM, pt.TAM, 3), np.float32)
    img[m], im2[m] = np.clip(cor, 0, 1), np.clip(emi, 0, 1)
    ij = ndimage.distance_transform_edt(~m, return_distances=False, return_indices=True)
    img, im2 = img[ij[0], ij[1]], im2[ij[0], ij[1]]
    return (img * 255).astype(np.uint8), (im2 * 255).astype(np.uint8)
