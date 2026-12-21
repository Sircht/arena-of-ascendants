"""Peças da Lyra (sheet oficial): corpo feminino remodelado, cabelo e roupa em massa esculpida,
flores brancas e o arco vivo com vinha. Medidas em metros da geometria (corpo com 1,75 m)."""
import numpy as np
from malha import V3, norm, loft, anel, curva, petala, mecha, gema, quadros
import esqueleto as es
from esqueleto import cadeia_peso, mistura

X, Y, Z = V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1)
LADOS = ((1, "R"), (-1, "L"))


def interp(x, xs, ys):
    return np.interp(x, xs, ys)


# ------------------------------------------------------------------ tronco
def peso_tronco(p, t=0, s=0):
    z = p[2]
    if z < .76:
        return {"hips": 1}
    if z < .84:
        return mistura({"hips": 1}, {"spine": 1}, (z - .76) / .08)
    if z < .95:
        return mistura({"spine": 1}, {"chest": 1}, (z - .84) / .11)
    if z < 1.13:
        return {"chest": 1}
    return mistura({"chest": 1}, {"head": 1}, min(1, (z - 1.13) / .06) * .8)


def anel_corpo(z, rx, rb, rf, n=12, quad=.12, cy=0.0):
    a = np.linspace(0, 2 * np.pi, n, endpoint=False)
    ex = 2 / (2 + 6 * quad)
    co, si = np.cos(a), np.sin(a)
    x = np.sign(si) * np.abs(si) ** ex * rx
    y = np.sign(co) * np.abs(co) ** ex
    y = cy + np.where(y > 0, y * rb, y * rf)
    return np.column_stack([x, y, np.full(n, z)])


def tronco(m):
    q = [  # z, meia largura, costas, frente
        (.630, .060, .060, .055), (.665, .128, .108, .088), (.715, .140, .112, .094), (.770, .114, .090, .080),
        (.830, .094, .074, .072), (.890, .103, .078, .084), (.940, .119, .084, .104), (.950, .124, .088, .112),
        (.985, .134, .092, .130), (1.030, .136, .092, .122), (1.042, .137, .092, .118),
        (1.075, .134, .084, .092), (1.112, .108, .072, .072), (1.140, .058, .055, .052), (1.225, .046, .048, .046)]
    A = np.array([anel_corpo(*r) for r in q])

    def cor(i, j):
        frente = 3 <= j <= 8
        if i < 2:
            return "verdeE"
        if i < 6:
            return "branco"
        if i in (6, 9):
            return "ouro"
        if i < 9:
            return "verde" if frente else "branco"
        return "pele"
    # peito com dois volumes: recua o centro
    for i in (7, 8, 9, 10):
        A[i, 6, 1] += .020
        A[i, (5, 7), 1] -= .006
    loft(m, A, cor, peso_tronco, "corpete", (True, False))
    # gola alta com gema e tiras cruzadas até o corpete
    loft(m, [anel_corpo(z, r, r * 1.02, r, 10) for z, r in ((1.125, .066), (1.140, .063), (1.178, .056), (1.192, .058), (1.194, .046))],
         lambda i, j: "ouro" if i in (0, 2) else "verdeE", {"chest": .55, "head": .45}, "", (False, False))
    gema(m, (0, -.066, 1.150), (0, -1, .25), Z, .020, .028, {"chest": .7, "head": .3}, moldura=.009)
    gema(m, (0, -.116, 1.022), (0, -1, .1), Z, .020, .030, {"chest": 1}, moldura=.010)
    for s, _ in LADOS:
        e = [(s * .030, -.064, 1.135), (s * .062, -.096, 1.088), (s * .092, -.116, 1.036)]
        petala(m, curva(e, 4), [.011] * 4, X, {"chest": 1}, esp=.016, borda=.004, kf="verdeE", kr="ouro", fora=-Y)
        e = [(s * .040, .055, 1.135), (s * .080, .086, 1.080), (s * .105, .092, 1.035)]
        petala(m, curva(e, 4), [.012] * 4, X, {"chest": 1}, esp=.016, borda=.004, kf="verdeE", kr="ouro", fora=Y)
    # cinto de couro com fivela em losango
    loft(m, [anel_corpo(z, rx, rb, rf, 12) for z, rx, rb, rf in (
        (.712, .146, .118, .102), (.722, .152, .124, .108), (.758, .138, .112, .100), (.768, .126, .102, .092))],
        lambda i, j: "ouro" if i != 1 else "couro", {"hips": 1}, "cinto", (False, False))
    gema(m, (0, -.110, .742), (0, -1, .12), Z, .030, .040, {"hips": 1}, moldura=.014)


# ------------------------------------------------------------------ braços e mãos
def bracos(m):
    zb = es.ZB
    for s, l in LADOS:
        ua, fa, ha = "upper_arm." + l, "forearm." + l, "hand." + l
        q = [(.110, .046), (.150, .054), (.200, .049), (.262, .043), (.268, .049), (.308, .047), (.314, .041),
             (.340, .039), (.358, .041), (.378, .042), (.420, .043), (.530, .032)]

        def cor(i, j):
            if i in (3, 5):
                return "ouro"
            return "pele" if i < 6 else "verdeE" if i > 6 else "pele"

        def cor2(i, j):
            return "verde" if i == 4 else cor(i, j)

        def peso(p, t, u):
            x = abs(p[0])
            if x < .19:
                return mistura({"chest": 1}, {ua: 1}, np.clip((x - .10) / .08, .15, 1))
            if x < .325:
                return {ua: 1}
            if x < .385:
                return mistura({ua: 1}, {fa: 1}, (x - .325) / .06)
            return {fa: 1}
        # leve cotovelo e antebraço mais grosso: braço com desenho, não cano
        A = [anel((s * x, .01, zb), Y, Z, r * .96, r, 8, .1, np.pi / 8) for x, r in q]
        loft(m, A, cor2, peso, "braco", (False, True))
        # bracelete: placa clara com friso dourado, aba apontada para o cotovelo
        qb = [(.392, .050, .050), (.398, .064, .064), (.412, .063, .063), (.505, .047, .047), (.522, .049, .049), (.526, .036, .036)]
        loft(m, [anel((s * x, .01, zb), Y, Z, a, b, 8, .25, np.pi / 8) for x, a, b in qb],
             lambda i, j: "branco" if i == 2 else "ouro", {fa: 1}, "bracelete", (False, False))
        e = [(s * .520, .01, zb + .050), (s * .440, .01, zb + .066), (s * .375, .01, zb + .078), (s * .325, .01, zb + .074)]
        petala(m, e, [.018, .034, .030, .002], Y, {fa: 1}, esp=.016, borda=.009, nerv=.010, kf="branco", kr="ouro", fora=Z)
        gema(m, (s * .455, .01, zb + .072), Z, (s, 0, 0), .014, .022, {fa: 1}, moldura=.006)
        mao(m, s, l, zb)
        ombreira(m, s, l)


def mao(m, s, l, zb):
    """Mão grande em blocos: palma chanfrada, indicador, três dedos e polegar com dobra de verdade."""
    ha, P = "hand." + l, es.PULSO
    y0 = .01
    sec = [(-.012, .028, .024), (.012, .034, .022), (.045, .048, .022), (.074, .049, .019), (.088, .044, .013)]
    loft(m, [anel((s * (P + x), y0, zb), Y, Z, a, b, 8, .55, np.pi / 8) for x, a, b in sec],
         "verdeE", {ha: 1}, "luva", (True, True))
    larg = .0118
    for i, y in enumerate((-.0345, -.0115, .0115, .0345)):
        nome = "indicador" if i == 0 else "dedos"
        a = P + .072
        compr = (.112, .122, .116, .098)[i]
        d1, d2 = f"{nome}_1.{l}", f"{nome}_2.{l}"
        base, junta = P + .082, P + .138
        xs = [a, base + .012, junta - .010, junta + .010, a + compr - .012, a + compr]
        rs = [1.0, 1.05, 1.0, .98, .86, .5]

        def peso(p, t, u, d1=d1, d2=d2, base=base, junta=junta):
            x = abs(p[0])
            if x < base:
                return {ha: .6, d1: .4}
            if x < junta - .005:
                return {d1: 1}
            if x < junta + .005:
                return {d1: .5, d2: .5}
            return {d2: 1}
        loft(m, [anel((s * x, y0 + y, zb - .001), Y, Z, larg * r, .0125 * r, 6, .5, np.pi / 6) for x, r in zip(xs, rs)],
             lambda i, j: "verdeE" if i < 2 else "pele", peso, "dedo", (False, True))
    p1a, p1b = es.POS["polegar_1." + l]
    p2b = es.POS["polegar_2." + l][1]
    eixo = np.array([p1a - (p1b - p1a) * .25, p1a + (p1b - p1a) * .5, p1b, p1b + (p2b - p1b) * .6, p2b])
    L, N = quadros(eixo, Z)
    rs = [.017, .017, .0155, .0145, .008]
    ps = [{ha: .7, "polegar_1." + l: .3}, {"polegar_1." + l: 1}, {"polegar_1." + l: .5, "polegar_2." + l: .5},
          {"polegar_2." + l: 1}, {"polegar_2." + l: 1}]
    loft(m, [anel(eixo[i], L[i], N[i], rs[i] * .9, rs[i], 6, .4) for i in range(5)],
         lambda i, j: "verdeE" if i < 2 else "pele", lambda p, t, u: ps[int(round(t * 4))], "dedo")


def ombreira(m, s, l):
    """Duas camadas de penas brancas grandes, silhueta de asa vista de cima e de trás."""
    peso = {"chest": .42, "upper_arm." + l: .58}
    for cam, (n, comp, larg, zc, ab) in enumerate(((5, .150, .034, 1.108, 62), (5, .205, .040, 1.126, 74))[::-1]):
        for k in range(n):
            a = np.radians(-ab + 2 * ab * k / (n - 1))
            d = V3(s * np.cos(a), np.sin(a), 0)
            c = comp * (1 - .18 * abs(k - (n - 1) / 2) / ((n - 1) / 2))
            b = V3(s * .118, .008, zc + (.018 if cam else 0))
            e = curva([b + d * .015, b + d * c * .35 + Z * .020, b + d * c * .72 + Z * .008, b + d * c - Z * .034], 5)
            petala(m, e, [.016, larg * .9, larg, larg * .74, .001], np.cross(d, Z), peso, esp=.013, borda=.0,
                   nerv=.009, concha=.010, kf="branco", kb="branco_s", parte="pena", fora=Z)
    # placa verde que prende as penas
    e = [(s * .070, .008, 1.128), (s * .120, .008, 1.152), (s * .172, .008, 1.150), (s * .212, .008, 1.128)]
    petala(m, e, [.020, .038, .030, .001], Y, peso, esp=.018, borda=.010, nerv=.008, kf="verde", kr="ouro", fora=Z)


# ------------------------------------------------------------------ pernas
def pernas(m):
    for s, l in LADOS:
        th, sh, ft, x = "thigh." + l, "shin." + l, "foot." + l, s * es.QX
        q = [(.700, .070, .082, .004), (.655, .080, .090, .002), (.600, .079, .086, 0), (.562, .074, .080, -.002),
             (.557, .082, .088, -.002), (.540, .081, .087, -.002), (.535, .073, .079, -.002), (.460, .064, .070, -.005),
             (.405, .055, .061, -.008), (.375, .054, .060, -.009), (.345, .054, .060, -.006), (.300, .058, .066, .004),
             (.160, .042, .046, .010)]

        def cor(i, j):
            return "pele" if i < 3 else "ouro" if i < 6 else "verdeE"

        def peso(p, t, u):
            z = p[2]
            if z > .60:
                return mistura({th: 1}, {"hips": 1}, np.clip((z - .60) / .12, 0, .75))
            if z > .41:
                return {th: 1}
            if z > .335:
                return mistura({sh: 1}, {th: 1}, (z - .335) / .075)
            return {sh: 1}
        # o anel de cima inclina: abre para o quadril e some dentro do tronco
        A = [anel((x + s * (.0 if z < .62 else -.006), y, z), Y, X * s, ry, rx, 10, .08, np.pi / 10) for z, rx, ry, y in q]
        loft(m, A, cor, peso, "perna", (True, True))
        # losango na barra da meia
        gema(m, (x + s * .012, -.092, .552), (s * .12, -1, .1), Z, .017, .034, {th: 1}, moldura=.008)
        # greva: placa clara facetada com friso dourado
        g = [(.352, .064, .070, .0), (.340, .074, .080, .0), (.322, .074, .082, .003), (.255, .070, .078, .012), (.165, .054, .058, .012),
             (.150, .060, .064, .010), (.136, .058, .062, .010), (.132, .044, .048, .010)]
        loft(m, [anel((x, y, z), Y, X * s, ry, rx, 8, .30, np.pi / 8) for z, rx, ry, y in g],
             lambda i, j: "branco" if i in (2, 3) else "ouro", {sh: 1}, "greva", (False, False))
        # joelheira pontuda, volume grande que lê de longe
        e = [(x, -.078, .285), (x, -.094, .345), (x, -.096, .405), (x, -.080, .470)]
        petala(m, e, [.012, .050, .046, .001], X, {sh: .55, th: .45}, esp=.026, borda=.013, nerv=.016, concha=.026,
               kf="branco", kr="ouro", fora=-Y)
        gema(m, (x, -.122, .372), (0, -1, .02), Z, .014, .024, {sh: .55, th: .45}, moldura=.007)
        # aba lateral da greva
        e = [(x + s * .058, .02, .20), (x + s * .078, .025, .29), (x + s * .092, .035, .385)]
        petala(m, e, [.018, .036, .001], Y, {sh: 1}, esp=.018, borda=.009, nerv=.008, kf="branco", kr="ouro", fora=X * s)
        bota(m, s, x, sh, ft)


def bota(m, s, x, sh, ft):
    sec = [  # y, meia largura, sola, topo
        (.066, .024, .040, .096), (.046, .040, .034, .140), (.005, .048, .030, .148), (-.045, .053, .014, .118),
        (-.100, .055, .0, .080), (-.150, .040, .0, .056), (-.190, .006, .004, .028)]
    A = []
    for y, a, z0, z1 in sec:
        h = z1 - z0
        A.append([(x - a * .92, y, z0), (x + a * .92, y, z0), (x + a, y, z0 + h * .25), (x + a * .82, y, z0 + h * .72),
                  (x + a * .30, y, z1), (x - a * .30, y, z1), (x - a * .82, y, z0 + h * .72), (x - a, y, z0 + h * .25)])

    def peso(p, t, u):
        return {ft: 1} if p[2] < .11 else {ft: .6, sh: .4}

    def cor(i, j):
        if j in (0, 1, 7):
            return "ouro"
        return "verdeE" if i == 2 and j in (3, 5) else "branco"
    loft(m, np.array(A), cor, peso, "bota")
    # salto em bloco: pontudo de perfil como na sheet, grosso o bastante para não sumir
    loft(m, [anel((x, y, z), X, Y, a, b, 6, .4, np.pi / 6) for y, z, a, b in (
        (.044, .050, .030, .028), (.052, .026, .020, .019), (.056, .0, .017, .016))], "ouro", {ft: 1}, "ouro")
    petala(m, [(x, -.055, .124), (x, -.095, .100), (x, -.140, .074)], [.030, .034, .001], X, {ft: 1}, esp=.016,
           borda=.009, nerv=.008, kf="branco", kr="ouro", fora=Z)


# ------------------------------------------------------------------ saia de pétalas
def saia(m):
    def painel(nome, dx, larg, kf, kb="teal", kr="ouro", comp=1.0, parte="painel", dentro=0.0, borda=.012, nerv=.013, desl=0.0):
        pts = np.array([es.POS[f"{nome}_1"][0], es.POS[f"{nome}_2"][0], es.POS[f"{nome}_3"][0], es.POS[f"{nome}_3"][1]])
        c = pts.copy()
        c[:, 0] += np.array(dx)
        r = norm(np.array([pts[-1][0] - pts[0][0] * .3, pts[-1][1], 0]))
        r = norm(np.array([c[2][0], c[2][1], 0]))
        c -= r * dentro
        e = curva(c, 7)
        e = e[0] + (e - e[0]) * V3(1, 1, comp)
        e[:, 2] += desl
        lado = np.cross(r, Z)
        prof = np.array([.62, .80, .95, 1.0, .92, .62, .0])
        petala(m, e, larg * prof + np.array([0] * 6 + [.0015]), lado, cadeia_peso_saia(nome), esp=.014, borda=borda,
               nerv=nerv, concha=.016, kf=kf, kb=kb, kr=kr, parte=parte, fora=r)

    # camada de baixo clara, camada de cima verde: o verde do meio carrega o desenho dourado
    for s, l in LADOS:
        painel("skirtT" + l, [-s * .055, -s * .070, -s * .080, -s * .075], .072, "marfim", parte="petala_clara", dentro=.018, comp=.95)
        painel("skirtS" + l, [0, 0, 0, 0], .088, "limaP", parte="petala_lima", dentro=.0, comp=1.0)
        painel("skirtT" + l, [s * .020, s * .010, s * .015, s * .035], .088, "verde", parte="petala_verde", dentro=.004, comp=1.03)
    painel("skirtC", [0, 0, 0, 0], .118, "verde", parte="painel_costas", dentro=-.012, comp=1.05, borda=.016, nerv=.010)
    # faixa dourada curta sobre o painel
    painel("skirtC", [0, 0, 0, 0], .036, "ouroC", kb="ouro", parte="faixa", dentro=-.034, comp=.52, borda=.0, nerv=.010)
    gema(m, (0, .128, .742), Y, Z, .024, .034, {"hips": 1}, moldura=.012)

    # abas curtas da frente e penas do quadril
    def aba(ang, comp, larg, kf, kr, peso, z=.735, abre=.045, parte="aba", esp=.013, borda=.010, r0=1.0):
        a = np.radians(ang)
        d = V3(np.sin(a), -np.cos(a), 0)
        rx, ry = .148 * r0, (.106 if abs(ang) < 90 else .120) * r0
        b = V3(np.sin(a) * rx, -np.cos(a) * ry, z)
        e = curva([b, b + d * abre * .75 - Z * comp * .4, b + d * abre * 1.1 - Z * comp * .75, b + d * abre * 1.15 - Z * comp], 5)
        petala(m, e, [larg * .7, larg, larg * .95, larg * .6, .001], np.cross(d, Z), peso, esp=esp, borda=borda, nerv=.009,
               concha=.012, kf=kf, kb="teal" if "verde" in kf else "branco_s", kr=kr, parte=parte, fora=d)
    for s, l in LADOS:
        w = lambda a, b=l: {"aba." + b: a, "hips": 1 - a}
        aba(s * 62, .235, .044, "branco", "branco", w(.8), z=.728, parte="pena", borda=0, abre=.060)
        aba(s * 86, .250, .046, "branco", "branco", {"hips": .45, f"skirtS{l}_1": .55}, z=.728, parte="pena", borda=0, abre=.075)
        aba(s * 112, .225, .044, "branco", "branco", {"hips": .45, f"skirtS{l}_1": .55}, z=.728, parte="pena", borda=0, abre=.075)
        aba(s * 34, .215, .046, "branco", "branco", w(.85), z=.728, parte="pena", borda=0, abre=.048)
        aba(s * 48, .165, .044, "verde", "ouro", w(.8), abre=.062, r0=1.04)
        aba(s * 80, .150, .044, "verde", "ouro", {"hips": .6, f"skirtS{l}_1": .4}, abre=.070, r0=1.05)
        aba(s * 116, .150, .046, "verde", "ouro", {"hips": .6, f"skirtS{l}_1": .4}, abre=.070, r0=1.05)
    aba(0, .230, .052, "verde", "ouro", {"aba.C": .85, "hips": .15}, abre=.050, parte="aba_frente", r0=1.05, borda=.011)


def cadeia_peso_saia(nome):
    f = cadeia_peso(nome, "hips")
    return lambda p, t, s: f(p)


# ------------------------------------------------------------------ cabeça
CAB = [  # z, meia largura, costas, frente
    (1.196, .026, -.020, .112), (1.206, .056, .020, .150), (1.240, .100, .070, .166), (1.285, .134, .115, .170),
    (1.325, .151, .145, .172), (1.350, .157, .160, .170), (1.390, .162, .175, .166), (1.440, .166, .185, .170),
    (1.500, .168, .190, .172), (1.570, .156, .178, .156), (1.640, .112, .128, .108), (1.675, .045, .055, .045)]


def cabeca(m):
    A = []
    for z, rx, rb, rf in CAB:
        r = anel_corpo(z, rx, max(rb, .01), rf, 16, .16, .0)
        if rb < 0:
            r[:, 1] = np.minimum(r[:, 1], rb)
        A.append(r)
    A = np.array(A)
    # nariz e queixo: um vértice puxado basta para o plano
    A[4, 8] += V3(0, -.024, -.006)
    A[5, 8] += V3(0, -.010, 0)
    A[6, 8] += V3(0, .003, 0)
    A[6, (6, 7, 9, 10), 1] += .008      # órbita levemente funda
    loft(m, A, "pele", {"head": 1}, "rosto", (True, True), dens=2.6)
    for s, _ in LADOS:                   # orelha pontuda, um plano só
        e = [(s * .152, .010, 1.345), (s * .182, .022, 1.385), (s * .200, .045, 1.425), (s * .222, .075, 1.468)]
        petala(m, e, [.014, .026, .018, .001], Y, {"head": 1}, esp=.016, borda=.006, kf="pele", kr="pele", fora=(s, -.6, 0))


C_CAP, R_CAP = V3(0, .014, 1.490), V3(.207, .224, .262)


def cap(th, z):
    """Ponto na casca do cabelo: th = 0 costas, 90 = +X, 180 = frente."""
    a = np.radians(th)
    c = np.clip((z - C_CAP[2]) / R_CAP[2], -1, 1)
    s = np.sqrt(1 - c * c)
    return C_CAP + R_CAP * V3(s * np.sin(a), s * np.cos(a), c)


def cabelo(m):
    n = 16
    th = np.arange(n) * 360 / n
    zr = np.interp(np.minimum(th, 360 - th), [0, 60, 90, 120, 150, 180], [1.300, 1.300, 1.360, 1.450, 1.560, 1.590])
    A = []
    for k in (0.02, .30, .58, .82, 1.0):
        linha = []
        for j in range(n):
            f_r = np.degrees(np.arccos((zr[j] - C_CAP[2]) / R_CAP[2]))
            f = np.radians(f_r * k)
            sul = 1 + (.022 if j % 2 else -.020) * min(1, k * 2)      # sulcos grandes, não fios
            a = np.radians(th[j])
            linha.append(C_CAP + R_CAP * V3(np.sin(f) * np.sin(a) * sul, np.sin(f) * np.cos(a) * sul, np.cos(f)))
        A.append(linha)
    A = np.array(A)
    fim = A[-1] * V3(.90, .90, 1) + V3(0, 0, .012)
    loft(m, np.concatenate([A, fim[None]]), lambda i, j: "cabelo" if i < 4 else "cabelo_s", {"head": 1}, "cabelo_topo", (True, True))

    H = {"head": 1}
    # franja: mechas grandes a partir da risca, varridas para os dois lados
    for x1, z1, w, dy, th0 in ((-.158, 1.385, .038, .046, 206), (-.106, 1.412, .043, .014, 198), (-.044, 1.432, .040, .0, 191),
                               (.024, 1.452, .037, .0, 186), (.086, 1.420, .045, .010, 178), (.150, 1.385, .040, .044, 168)):
        p0, p1 = cap(th0, 1.728), cap(180 - np.degrees(np.arcsin(np.clip(x1 / .23, -1, 1))) * .72, 1.668)
        p2 = V3(x1 * .98, -.224 + dy * .95, 1.560)
        p3 = V3(x1 + np.sign(x1) * .016, -.206 + dy, z1)
        e = curva([p0 * V3(1, 1, .994), p1, p2, p3], 7)
        mecha(m, e, np.array([.35, .85, 1.05, 1.08, .95, .58, .03]) * w, np.array([.35, .8, 1, 1, .9, .6, .05]) * .026, X, H, (x1 * 1.5, -1, .5))
    # mechas longas que emolduram o rosto e caem na frente do ombro
    for s, l in LADOS:
        f = cadeia_peso("mecha" + l, "head", 2)
        pf = lambda p, t, u, f=f: f(p)
        e = curva([(s * .150, -.085, 1.590), (s * .188, -.112, 1.460), (s * .198, -.128, 1.300), (s * .178, -.150, 1.150), (s * .205, -.150, .985)], 8)
        mecha(m, e, np.array([.5, .85, 1, 1, .95, .85, .55, .03]) * .038, np.array([.6, 1, 1, 1, 1, .9, .6, .05]) * .026, Y, pf, (s, -.55, 0))
    # costas: cinco massas com onda larga e ponta virada para fora
    c, L, R = (cadeia_peso(f"capeCabelo{k}", "head") for k in "CLR")

    def pc(p, t, u):
        lado = R if p[0] > 0 else L
        return mistura(c(p), lado(p), np.clip((abs(p[0]) - .03) / .11, 0, 1))
    w5 = np.array([.70, .92, 1.0, 1.0, 1.02, .98, .80, .48, .03])
    a5 = np.array([.55, .90, 1.0, 1.0, 1.0, .95, .75, .5, .05])
    for s in (1, -1):
        e = curva([(s * .150, .085, 1.500), (s * .205, .105, 1.330), (s * .250, .140, 1.140), (s * .222, .185, .950), (s * .280, .215, .780), (s * .385, .215, .715)], 9)
        mecha(m, e, w5 * .066, a5 * .046, (0, 1, 0), pc, (s, .35, 0))
        e = curva([(s * .100, .185, 1.480), (s * .130, .215, 1.300), (s * .168, .250, 1.100), (s * .122, .285, .890), (s * .178, .305, .700), (s * .280, .345, .600)], 9)
        mecha(m, e, w5 * .078, a5 * .054, X, pc, (s * .45, 1, 0))
        # massa de fundo, fecha o vão entre as mechas
        e = curva([(s * .060, .170, 1.420), (s * .075, .195, 1.200), (s * .070, .215, .980), (s * .085, .235, .760), (s * .060, .262, .610)], 8)
        mecha(m, e, np.array([.8, 1, 1, 1, 1, .85, .5, .03]) * .070, np.array([.6, .9, 1, 1, .9, .7, .5, .05]) * .036, X, pc, (0, 1, 0), kf="cabelo_s")
    e = curva([(0, .215, 1.470), (.006, .252, 1.290), (-.030, .290, 1.080), (.028, .312, .860), (-.022, .335, .665), (.060, .385, .525)], 9)
    mecha(m, e, w5 * .088, a5 * .058, X, pc, (0, 1, 0), vinco=.35)
    # meia-trança: dois cordões grossos das têmporas ao laço
    for s in (1, -1):
        e = curva([(s * .185, -.055, 1.600), (s * .200, .060, 1.572), (s * .140, .185, 1.535), (s * .030, .246, 1.500)], 7)
        mecha(m, e, [.018, .030, .034, .033, .033, .030, .022], [.018, .030, .032, .032, .032, .030, .022], Z, H, (s * .7, .6, .3), kf="cabelo_l")
    laco(m)
    flores_cabelo(m)


def laco(m):
    H = {"head": 1}
    c = V3(0, .285, 1.490)
    for s in (1, -1):
        e = [c, c + V3(s * .055, .020, .032), c + V3(s * .108, .010, .040), c + V3(s * .135, -.012, .022)]
        petala(m, e, [.012, .034, .044, .030], Z, H, esp=.024, borda=.008, nerv=.012, kf="ouroC", kr="ouro", parte="fita", fora=Y)
    f = cadeia_peso("capeFita", "head", 2)
    for s, comp in ((1, 1.0), (-1, .84)):
        e = curva([c + V3(0, .005, -.005), c + V3(s * .030, .040, -.10), c + V3(s * .048, .056, -.22 * comp), c + V3(s * .085, .070, -.36 * comp)], 6)
        petala(m, e, [.012, .022, .026, .028, .026, .004], X, lambda p, t, u: f(p), esp=.010, borda=.005, nerv=.006,
               kf="ouroC", kr="ouro", parte="fita", fora=Y)
    loft(m, [anel(c + V3(0, y, 0), X, Z, a, b, 6, .4) for y, a, b in ((-.02, .020, .022), (.012, .024, .026), (.026, .014, .016))], "ouro", H, "ouro")


def flor(m, c, n, r, peso, giro=0.0):
    """Flor branca de cinco pétalas grandes e miolo dourado: assinatura da Lyra."""
    n = norm(n)
    u = norm(np.cross(n, V3(.3, .2, 1)))
    v = np.cross(n, u)
    c = np.asarray(c, float)
    for k in range(5):
        a = giro + 2 * np.pi * k / 5
        d = u * np.cos(a) + v * np.sin(a)
        e = [c + d * r * .10, c + d * r * .55 + n * r * .20, c + d * r * .92 + n * r * .22, c + d * r * 1.06 + n * r * .12]
        petala(m, e, [r * .14, r * .44, r * .46, r * .16], np.cross(n, d), peso, esp=r * .16, borda=0, nerv=-r * .06,
               kf="flor", kb="flor", parte="flor", fora=n, dens=1.3)
    loft(m, [anel(c + n * h, u, v, a, a, 6) for h, a in ((r * .05, r * .26), (r * .24, r * .24), (r * .34, r * .10))], "miolo", peso, "ouro")


def folha(m, b, d, fora, comp, larg, peso, kf="lima", nerv=.006, curv=.12):
    b, d, fora = np.asarray(b, float), norm(d), norm(fora)
    e = [b + d * comp * t + fora * curv * comp * np.sin(np.pi * t) * (1 - t * .6) for t in (0, .3, .65, 1)]
    petala(m, e, [larg * .25, larg, larg * .75, .001], np.cross(d, fora), peso, esp=.009, borda=0, nerv=nerv,
           kf=kf, kb=kf, parte="folha", fora=fora)


def flores_cabelo(m):
    H = {"head": 1}

    def na_cap(th, z, alt=.030):
        p = cap(th, z)
        n = norm((p - C_CAP) / R_CAP ** 2)
        return p + n * alt, n
    # coroa lateral: três flores grandes, a de trás virada para a câmera de jogo
    for th, z, r, g in ((112, 1.600, .064, .2), (70, 1.655, .068, .9), (62, 1.545, .058, .5), (128, 1.680, .050, 0)):
        p, n = na_cap(th, z)
        flor(m, p, n + V3(0, .0, .25), r, H, g)
    for th, z, d, comp, larg, k in ((100, 1.700, (.55, -.35, .9), .150, .024, "ouroC"), (88, 1.715, (.45, .15, 1), .165, .026, "ouroC"),
                                    (66, 1.710, (.45, .55, .9), .140, .024, "ouroC"),
                                    (128, 1.560, (.7, -.8, -.2), .110, .030, "folhaE"), (48, 1.600, (.35, .9, .15), .125, .034, "folhaE"),
                                    (78, 1.500, (.9, .25, -.55), .110, .032, "folhaE")):
        p, n = na_cap(th, z, .018)
        folha(m, p, d, n, comp, larg, H, k)
    # meia-grinalda atrás da cabeça: na câmera de jogo (60°, de costas) é ela que diz "Lyra"
    for th, z, r, g in ((38, 1.668, .066, .4), (8, 1.660, .058, 1.0), (-20, 1.648, .048, .1), (60, 1.728, .046, .6)):
        p, n = na_cap(th, z)
        flor(m, p, n + V3(0, .05, .15), r, H, g)
    for th, z, d, comp, larg, k in ((24, 1.715, (-.1, .35, 1), .100, .030, "folhaE"), (-34, 1.640, (-.95, .25, .1), .115, .030, "folhaE"),
                                    (-6, 1.610, (-.35, .5, -.6), .085, .028, "folhaE")):
        p, n = na_cap(th, z, .018)
        folha(m, p, d, n, comp, larg, H, k)
    # flor menor presa no laço: a assinatura aparece mesmo de costas retas
    flor(m, V3(-.052, .285, 1.545), (-.25, .85, .55), .046, H, .3)
    flor(m, V3(.030, .300, 1.560), (.15, .8, .7), .036, H, .8)


# ------------------------------------------------------------------ aljava e flor do cinto
def aljava(m):
    H = {"hips": 1}
    a, b = V3(.262, .165, .480), V3(.178, .120, .800)
    d = norm(b - a)
    e1 = norm(np.cross(d, Y))
    e2 = np.cross(d, e1)
    c = lambda t: a + (b - a) * t
    q = [(-.02, .020), (.0, .040), (.05, .043), (.08, .038), (.80, .047), (.84, .054), (.97, .056), (1.0, .050), (.985, .036)]
    loft(m, [anel(c(t), e1, e2, r, r, 8, .1) for t, r in q], lambda i, j: "ouro" if i in (0, 1, 2, 4, 5, 6) else "couroE" if i == 7 else "couro",
         H, "aljava", (True, True), chave_tampa="couroE")
    for k, (x, y, h) in enumerate(((-.018, .012, .165), (.018, .016, .185), (.004, -.018, .150), (-.020, -.014, .175))):
        p = b + e1 * x + e2 * y
        t = p + d * h
        loft(m, [anel(p - d * .03, e1, e2, .006, .006, 5), anel(t, e1, e2, .006, .006, 5)], "madeira", H, "")
        for g in range(3):
            an = g * 2 * np.pi / 3 + k
            n = e1 * np.cos(an) + e2 * np.sin(an)
            petala(m, [t - d * .085 + n * .012, t - d * .045 + n * .020, t + n * .018], [.010, .020, .016], n, H, esp=.006, borda=0,
                   kf="branco", parte="pena")
    # tira que prende no cinto
    loft(m, [anel(c(t), e1, e2, .052, .052, 8, .1) for t in (.60, .66)], "couroE", H, "", (True, True))
    flor(m, (-.112, .118, .748), (-.6, .8, .25), .050, H, .4)
    folha(m, (-.135, .110, .735), (-.7, .35, -.6), (-.6, .8, .3), .095, .028, H, "folhaE")
    folha(m, (-.085, .128, .735), (.35, .3, -.85), (-.3, .9, .3), .090, .026, H, "lima")


# ------------------------------------------------------------------ arco
def arco(m):
    """Arco vivo: madeira torcida grossa, lâminas douradas, gema e vinha com folhas grandes."""
    B = es.arco_mundo
    eixo = np.array([(.000, .0), (.004, .085), (.034, .150), (.046, .230), (.020, .340), (-.050, .470), (-.140, .590), (-.198, .690), (-.176, .775), (-.118, .840)])
    esp = np.array([(.0165, .0170), (.0190, .0190), (.034, .028), (.038, .031), (.035, .030), (.030, .027), (.025, .023), (.021, .019), (.017, .016), (.004, .004)])

    def peso(sinal):
        nome = "arco_cima" if sinal > 0 else "arco_baixo"

        def f(p, t=0, s=0):
            z = sinal * ((p - es.PEGA) @ es.ZBW)
            return mistura({"arco": 1}, {nome: 1}, np.clip((z - .19) / .20, 0, 1))
        return f
    for s in (1, -1):
        e = np.array([B(0, y, s * z) for y, z in eixo])
        T = norm(np.gradient(e, axis=0))
        A = []
        for i in range(len(e)):
            n = norm(np.cross(es.XB, T[i]))
            A.append(anel(e[i], es.XB, n, esp[i, 1], esp[i, 0], 6, .15, np.pi / 6 + .0 * i))
        loft(m, A, lambda i, j: "couroE" if i == 0 else "ouro" if i in (1, 8) else "madeira", peso(s), "arco", (False, True), dens=1.2)
        # lâminas douradas junto da empunhadura, silhueta de asa
        e = [B(0, .030, s * .115), B(0, .078, s * .175), B(0, .092, s * .260), B(0, .070, s * .360)]
        petala(m, e, [.018, .036, .026, .001], es.YB, peso(s), esp=.034, borda=.0, nerv=.006, kf="ouro", kb="ouro", parte="ouro", fora=es.XB)
        e = [B(0, -.180, s * .660), B(0, -.196, s * .735), B(0, -.150, s * .820), B(0, -.070, s * .885)]
        petala(m, e, [.020, .030, .024, .001], es.YB, peso(s), esp=.030, borda=.0, nerv=.004, kf="ouro", kb="ouro", parte="ouro", fora=es.XB)
        # vinha enrolada
        pts = []
        for k in range(13):
            t = k / 12
            z = .20 + .42 * t
            y = np.interp(z, eixo[:, 1], eixo[:, 0])
            r = np.interp(z, eixo[:, 1], esp[:, 0]) + .004
            a = t * 2 * np.pi * 1.75 * s
            pts.append(B(np.cos(a) * r * .95, y + np.sin(a) * r * 1.1, s * z))
        pts = np.array(pts)
        L, N = quadros(pts, es.XB)
        loft(m, [anel(pts[i], L[i], N[i], .0075, .0075, 5) for i in range(13)], "lima", peso(s), "")
        for z, dy, dz, comp, larg, lx in ((.300, .9, .55, .130, .034, .5), (.410, -.75, .75, .115, .030, -.5), (.500, .95, .35, .140, .036, -.3), (.600, .8, .8, .100, .028, .4)):
            y = np.interp(z, eixo[:, 1], eixo[:, 0])
            b = B(0, y + np.sign(dy) * .022, s * z)
            d = es.ARCO @ V3(lx * .35, dy, s * dz)
            folha(m, b, d, es.ARCO @ V3(np.sign(lx), 0, .2), comp, larg, peso(s), "lima", .007)
    g = B(0, .040, .128)
    gema(m, g + es.YB * .012, es.YB, es.ZBW, .026, .044, {"arco": 1}, moldura=.012, prof=.6)
    flor(m, B(.030, .035, -.150), es.ARCO @ V3(.9, .5, 0), .040, {"arco": 1}, .2)


def corda(m):
    B = es.arco_mundo
    pts = [(0, -.200, .700), (*es.CORDA0,), (0, -.200, -.700)]
    ws = [{"arco_cima": 1}, {"corda": 1}, {"arco_baixo": 1}]
    A = [anel(B(*p), es.XB, es.YB, .0052, .0052, 4) for p in pts]
    loft(m, A, "corda", lambda p, t, s: ws[int(round(t * 2))], "")


def flecha(m):
    B = es.arco_mundo
    F = {"flecha": 1}
    x, y0, z = es.CORDA0
    p = lambda d: B(x, y0 + d, z)
    loft(m, [anel(p(a), es.XB, es.ZBW, r, r, 6) for a, r in ((-.004, .009), (.02, .009), (.70, .009))], "madeira", F, "")
    petala(m, [p(.675), p(.725), p(.775), p(.860)], [.012, .034, .026, .001], es.ZBW, F, esp=.020, borda=.009, nerv=.004, kf="gema", kb="gema", kr="ouro", parte="ouro", fora=es.XB)
    for g in range(3):
        a = np.pi / 2 + g * 2 * np.pi / 3
        n = es.XB * np.cos(a) + es.ZBW * np.sin(a)
        petala(m, [p(.030) + n * .012, p(.075) + n * .024, p(.150) + n * .010], [.012, .022, .003], n, F, esp=.007, borda=0, kf="branco", parte="pena")


PARTES = {"Lyra_corpo": (tronco, bracos, pernas, cabeca), "Lyra_cabelo": (cabelo,), "Lyra_roupa": (saia, aljava),
          "Lyra_arco": (arco,), "Lyra_corda": (corda,), "Lyra_flecha": (flecha,)}
