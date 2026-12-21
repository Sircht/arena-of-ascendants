"""Animacoes do Nocthar. Ritmo proprio: lento, elegante e pesado, como um eclipse fechando.

Uma pose e um dicionario (ver BASE). Maos sao alvos no espaco do peito, pes sao alvos no chao:
o braco e a perna se resolvem sozinhos (IK de dois ossos), entao pe plantado nao escorrega.
Capa e saia saem de uma mola calculada em cima do corpo; a saia abre onde a perna empurra.

Onde mudar o ritmo: funcao clipes(). IMPACTO precisa bater com data/herois_3d.json.
"""
import math
import numpy as np
import esqueleto as E

FPS = 30
sen, cos, pi = math.sin, math.cos, math.pi
IMPACTO = dict(attack=.20, q_corrente=.26, q_puxao=.10, e_marca=.13, e_chegada=.16, ult_eclipse=.78)

# ------------------------------------------------------------------ pose base
# mao: posicao (x para fora do corpo), dedos (direcao), palma (normal), cotovelo (para onde aponta)
BASE = dict(
    quadril=(0, 0, 0), quadril_r=(0, 0, 0), espinha=(0, 0, 0), peito=(0, 0, 0), pescoco=(0, 0, 0), cabeca=(0, 0, 0),
    ombroL=(0, 0, 0), ombroR=(0, 0, 0),
    maoL=(.40, 1.06, .27), dedosL=(.30, .10, .95), palmaL=(-.05, 1, .05), cotL=(.75, -.65, -.45),
    maoR=(.34, .97, .04), dedosR=(.28, -.93, .22), palmaR=(-.88, -.12, .25), cotR=(.75, -.05, -.75),
    garraL=(62, 82, 52), garraR=(20, 26, 12),          # dobra dos dedos 1, 2 e do polegar
    peL=(.03, 0, .10), peR=(.05, 0, -.10), peL_r=(0, 12, 0), peR_r=(0, 24, 0), dedaoL=(0,), dedaoR=(0,),
    joelhoL=(.18, 0, 1), joelhoR=(.32, 0, 1),
    orbe=(1.0,), giro=(0.0,), capa=(0, 0), solto=(1.0,),   # capa: ergue, abre. solto: 1 cai pela gravidade, 0 cola no corpo
)
CHAVES = list(BASE)


def com(base=None, **k):
    p = dict(base or BASE)
    p.update(k)
    return p


def vetor(p):
    return np.concatenate([np.array(p[k], float).ravel() for k in CHAVES])


def desvetor(v):
    out, i = {}, 0
    for k in CHAVES:
        n = len(BASE[k])
        out[k] = v[i:i + n]
        i += n
    return out


EASE = {
    "io": lambda t: t * t * (3 - 2 * t), "lin": lambda t: t, "in": lambda t: t ** 2.2, "out": lambda t: 1 - (1 - t) ** 2.6,
    "pesa": lambda t: t ** 3 * (10 - 15 * t + 6 * t * t), "estala": lambda t: 1 - (1 - t) ** 4,
}
# arrasto: tronco lidera, cabeca e braco livre chegam depois
ATRASO = dict(peito=.012, pescoco=.03, cabeca=.05, maoR=.035, dedosR=.05, palmaR=.05, garraR=.04, capa=.03)


def trilha(chaves):
    """chaves = [(tempo, pose, ease ate aqui)] -> funcao(t)."""
    ts = [c[0] for c in chaves]
    vs = [vetor(c[1]) for c in chaves]
    def em(t):
        t = min(max(t, ts[0]), ts[-1])
        i = max(1, next((k for k, x in enumerate(ts) if x >= t), len(ts) - 1))
        f = EASE[chaves[i][2]]((t - ts[i - 1]) / (ts[i] - ts[i - 1]))
        return desvetor(vs[i - 1] + (vs[i] - vs[i - 1]) * f)
    def pose(t):
        p = em(t)
        for k, a in ATRASO.items():
            p[k] = em(t - a if t < ts[-1] - 1e-6 else t)[k]
        return p
    return pose


# ------------------------------------------------------------------ matematica
def rot(e):
    """Graus (x inclina para a frente, y gira, z tomba) -> matriz."""
    x, y, z = np.radians(e)
    cx, sx, cy, sy, cz, sz = cos(x), sen(x), cos(y), sen(y), cos(z), sen(z)
    X = np.array(((1, 0, 0), (0, cx, -sx), (0, sx, cx)))
    Y = np.array(((cy, 0, sy), (0, 1, 0), (-sy, 0, cy)))
    Z = np.array(((cz, -sz, 0), (sz, cz, 0), (0, 0, 1)))
    return Y @ X @ Z


def eixo_ang(a, g):
    a = np.array(a, float)
    a /= np.linalg.norm(a)
    g = math.radians(g)
    K = np.array(((0, -a[2], a[1]), (a[2], 0, -a[0]), (-a[1], a[0], 0)))
    return np.eye(3) + sen(g) * K + (1 - cos(g)) * K @ K


def norm(v):
    return v / max(np.linalg.norm(v), 1e-9)


def quadro(a, b):
    """Base ortonormal com x = a e y perto de b."""
    a = norm(np.array(a, float))
    c = norm(np.cross(a, b))
    return np.stack([a, np.cross(c, a), c], 1)


def leva(a0, b0, a1, b1):
    return quadro(a1, b1) @ quadro(a0, b0).T


REP = {n: E.R[n][0] for n in E.ORDEM}
PONTA = {n: E.R[n][1] for n in E.ORDEM}


class Corpo:
    """Transformacoes de todos os ossos num instante: rotacao relativa ao repouso + posicao."""

    def __init__(self):
        self.r, self.p = {"root": np.eye(3)}, {"root": np.zeros(3)}

    def por(self, n, r_local=None, r_mundo=None, pos=None):
        pai = E.R[n][2]
        self.p[n] = pos if pos is not None else self.p[pai] + self.r[pai] @ (REP[n] - REP[pai])
        self.r[n] = r_mundo if r_mundo is not None else self.r[pai] @ (np.eye(3) if r_local is None else r_local)

    def ponta(self, n):
        return self.p[n] + self.r[n] @ (PONTA[n] - REP[n])


def dois_ossos(c, a, b, fim, alvo, polo):
    """IK: osso a (ombro/quadril), b (cotovelo/joelho), fim = articulacao final em repouso."""
    pai = E.R[a][2]
    A = c.p[pai] + c.r[pai] @ (REP[a] - REP[pai])
    d1, d2 = REP[b] - REP[a], REP[fim] - REP[b]
    l1, l2 = np.linalg.norm(d1), np.linalg.norm(d2)
    v = alvo - A
    dist = np.clip(np.linalg.norm(v), abs(l1 - l2) + .02, (l1 + l2) * .999)
    v = norm(v)
    polo = norm(polo - v * (polo @ v))
    x = (l1 * l1 - l2 * l2 + dist * dist) / (2 * dist)
    y = math.sqrt(max(0, l1 * l1 - x * x))
    J = A + v * x + polo * y
    F = A + v * dist
    h0 = norm(np.cross(d1, d2))
    h1 = norm(np.cross(polo, v))
    c.por(a, r_mundo=leva(d1, h0, J - A, h1))
    c.por(b, r_mundo=leva(d2, h0, F - J, h1))
    return np.linalg.norm(alvo - F)


def montar(p, ergue=None):
    """Pose -> Corpo (sem tecido)."""
    c = Corpo()
    c.por("hips", r_mundo=rot(p["quadril_r"]), pos=REP["hips"] + p["quadril"])
    c.por("spine", rot(p["espinha"]))
    c.por("chest", rot(p["peito"]))
    c.por("neck", rot(p["pescoco"]))
    c.por("head", rot(p["cabeca"]))
    for lado, s in (("R", 1), ("L", -1)):
        esp = np.array((s, 1, 1.0))
        rx, ry, rz = p["ombro" + lado]
        c.por("clavicula." + lado, rot((rx, ry * s, rz * s)))
        Rp, Pp = c.r["chest"], c.p["chest"]
        alvo = Pp + Rp @ (p["mao" + lado] * esp - REP["chest"])
        f, n = Rp @ norm(p["dedos" + lado] * esp), Rp @ norm(p["palma" + lado] * esp)
        dois_ossos(c, "upper_arm." + lado, "forearm." + lado, "hand." + lado, alvo, Rp @ (p["cot" + lado] * esp))
        _, d, w, nr = E.MAO[lado]
        rm = leva(d, nr, f, n - f * (n @ f))
        # parte da torcao do punho vai para o antebraco: a manga gira junto
        fa = "forearm." + lado
        ax = c.r[fa] @ norm(REP["hand." + lado] - REP[fa])
        a0 = c.r[fa] @ nr
        a1 = rm @ nr
        a0, a1 = norm(a0 - ax * (a0 @ ax)), norm(a1 - ax * (a1 @ ax))
        tor = math.degrees(math.atan2(np.cross(a0, a1) @ ax, a0 @ a1))
        c.r[fa] = eixo_ang(ax, tor * .45) @ c.r[fa]
        c.por("hand." + lado, r_mundo=rm)
        g1, g2, gp = p["garra" + lado]
        eixo = np.cross(d, nr)
        for i, nome in enumerate(("indicador", "medio", "anelar", "minimo")):
            k = 1 + (.10 * (i - 1.2) if lado == "R" else 0)
            c.por("dedo_%s_1.%s" % (nome, lado), eixo_ang(eixo, g1 * k))
            c.por("dedo_%s_2.%s" % (nome, lado), eixo_ang(eixo, g2 * k))
        dp = norm(PONTA["polegar_1." + lado] - REP["polegar_1." + lado])
        ep = np.cross(dp, norm(nr - d * .2 + w * 1.8 * (gp > 30)))
        c.por("polegar_1." + lado, eixo_ang(ep, gp * .55))
        c.por("polegar_2." + lado, eixo_ang(ep, gp))
        # perna
        re = rot(p["pe%s_r" % lado] * np.array((1, s, s)))
        calc = REP["foot." + lado] + p["pe" + lado] * esp
        dois_ossos(c, "thigh." + lado, "shin." + lado, "foot." + lado, calc, rot((0, p["quadril_r"][1], 0)) @ (p["joelho" + lado] * esp))
        c.por("foot." + lado, r_mundo=re)
        c.por("toe." + lado, rot((-p["dedao" + lado][0], 0, 0)))
    c.por("cetro")
    c.por("orbe", eixo_ang(PONTA["orbe"] - REP["orbe"], p["giro"][0]))
    return c


# ------------------------------------------------------------------ tecido e cabelo por mola
class Mola:
    def __init__(self, k, a):
        self.k, self.a, self.x, self.v = k, a, None, 0.0

    def passo(self, alvo, dt):
        if self.x is None:
            self.x = alvo
        self.v += ((alvo - self.x) * self.k - self.v * self.a) * dt
        self.x += self.v * dt
        return self.x


def tecido(pose, dur, laco, avanco):
    """Percorre o clipe a 120 Hz e devolve, por quadro, os angulos do tecido."""
    sub = 4
    dt = 1 / FPS / sub
    quadros = int(round(dur * FPS))
    voltas = 3 if laco else 1
    molas = {}
    def m(nome, alvo, k, a):
        if nome not in molas:
            molas[nome] = Mola(k, a)
        return molas[nome].passo(alvo, dt)
    saida = []
    ant, vel = None, np.zeros(3)
    yaw_ant = None
    for i in range(-0 if not laco else -(voltas - 1) * quadros * sub, quadros * sub + 1):
        t = i * dt
        tt = t % dur if laco and i != quadros * sub else t
        p = pose(tt)
        c = montar(p)
        pc = c.p["chest"] + c.r["chest"] @ np.array((0, .2, 0))
        v = (pc - ant) / dt if ant is not None else np.zeros(3)
        ant = pc
        vel = vel * .9 + v * .1
        frente = c.r["chest"] @ np.array((0, 0, 1.0))
        yaw = math.degrees(math.atan2(frente[0], frente[2]))
        dy = 0 if yaw_ant is None else ((yaw - yaw_ant + 180) % 360 - 180) / dt
        yaw_ant = yaw
        loc = rot((0, yaw, 0)).T @ vel
        ergue = np.clip((loc[2] + avanco(tt)) * 13 - vel[1] * 9, -5, 62) + p["capa"][0]
        lado = np.clip(-loc[0] * 14 + dy * .035, -26, 26)
        a = {"yaw": yaw, "abre": m("abre", p["capa"][1], 60, 12), "solto": p["solto"][0]}
        for n, (k, am) in enumerate(((70, 11), (46, 8.5), (30, 6.5))):
            for q, col in enumerate("LCR"):
                onda = (1.6 + 1.6 * n) * sen(2 * pi * (t / (dur if laco else 1.3)) * (2 if laco and dur < 1 else 1) - n * 1.0 + q * .9)
                a["e%s%d" % (col, n)] = m("e%s%d" % (col, n), ergue * (1, .92, .80)[n], k, am) + onda
            a["l%d" % n] = m("l%d" % n, lado, k * .8, am * .8)
        a["saia"] = m("saia", np.clip((loc[2] + avanco(tt)) * 7, -8, 26), 60, 10)
        a["saial"] = m("saial", np.clip(-loc[0] * 9 + dy * .02, -14, 14), 60, 10)
        a["cab"] = m("cab", np.clip((loc[2] + avanco(tt)) * 7 - vel[1] * 6, -8, 30), 90, 10)
        a["cabl"] = m("cabl", lado * .7, 90, 10)
        if i >= 0 and i % sub == 0:
            saida.append((t, p, c, a))
    return saida


def vestir(c, a):
    """Aplica capa, saia e cabelo ao Corpo ja montado."""
    Y = rot((0, a["yaw"], 0))
    solto = a["solto"]
    def mistura(livre, preso):
        """Interpola duas rotacoes pelo eixo-angulo."""
        d = preso.T @ livre
        ang = math.degrees(math.acos(np.clip((np.trace(d) - 1) / 2, -1, 1)))
        if ang < .01 or solto >= .999:
            return livre if solto > .5 else preso
        ax = np.array((d[2, 1] - d[1, 2], d[0, 2] - d[2, 0], d[1, 0] - d[0, 1]))
        if np.linalg.norm(ax) < 1e-6:
            return preso
        return preso @ eixo_ang(ax, ang * solto)
    incl = math.degrees(math.asin(np.clip((c.r["chest"] @ np.array((0, 1.0, 0))) @ (Y @ np.array((0, 0, 1.0))), -1, 1)))
    for col, s in (("L", -1), ("C", 0), ("R", 1)):
        for n in range(3):
            e = a["e%s%d" % (col, n)]
            if n == 0:
                e = max(e, -incl * .5 - 2)               # inclinado para tras, a capa apoia nas costas
            livre = Y @ rot((e, 0, a["l%d" % n] + s * (a["abre"] * (1 - .2 * n))))
            nome = "cape%s_%d" % (col, n + 1)
            preso = c.r[E.R[nome][2]]
            c.por(nome, r_mundo=mistura(livre, preso))
    # saia: cada coluna abre o quanto a perna daquele lado empurra
    H = c.r["hips"]
    pernas = {}
    for l in "LR":
        q = H.T @ (c.p["shin." + l] - c.p["thigh." + l])
        k = H.T @ (c.p["foot." + l] - c.p["shin." + l])
        pernas[l] = (q, k)
    incl_h = H.T @ np.array((0, 1.0, 0))
    for nome, g in E.AZIMUTE.items():
        u = np.array((sen(math.radians(g)), 0, cos(math.radians(g))))
        e1 = e2 = -90
        for l, (q, k) in pernas.items():
            peso = 1 if (u[0] > .3) == (l == "R") or abs(u[0]) < .3 else .35
            i1 = math.degrees(math.atan2(q @ u, max(.05, -q[1])))
            i2 = math.degrees(math.atan2(k @ u, max(.05, -k[1])))
            e1, e2 = max(e1, i1 * peso - 7), max(e2, i2 * peso * .8 - 9)
        vento = -a["saia"] * u[2] - a["saial"] * -u[0] - math.degrees(math.asin(np.clip(incl_h @ u, -1, 1))) * .6 * solto
        o1 = np.clip(max(e1, vento), -9, 78)
        o2 = np.clip(max(e2 - o1, vento * .5), -34, 34)
        ax = np.cross(np.array((0, -1.0, 0)), u)
        c.por("coat%s_1" % nome, eixo_ang(ax, o1))
        c.por("coat%s_2" % nome, eixo_ang(ax, o2))
    f1 = max(math.degrees(math.atan2(q[2], max(.05, -q[1]))) for q, _ in pernas.values())
    o1 = np.clip(max(f1 * .92 - 6, -a["saia"]), -8, 78)
    c.por("tunicaF_1", rot((-o1, 0, a["saial"] * .5)))
    c.por("tunicaF_2", rot((np.clip(o1 * .55, -4, 40), 0, 0)))
    for n in ("hairB_1", "hairL_1", "hairR_1"):
        e = a["cab"] * (1 if n == "hairB_1" else .6)
        c.por(n, rot((e, 0, a["cabl"])))
    return c


# ------------------------------------------------------------------ clipes
def clipes():
    """nome -> (duracao, laco, pose(t), avanco(t) em m/s para o vento do tecido)."""
    parado = lambda t: 0.0
    out = {}

    # IDLE: respira devagar, o orbe paira na palma, peso trocando de perna
    D = 3.6
    def idle(t, D=D):
        w = 2 * pi * t / D
        r = sen(w)
        r2 = sen(w - .7)
        return {k: np.array(v, float) for k, v in com(
            quadril=(-.018 + .012 * sen(w), -.022 + .006 * r, 0), quadril_r=(0, -7, 1.6), espinha=(1.2 + .8 * r, 2, -1), peito=(-1.5 - 1.6 * r, 3, -1),
            pescoco=(2, 2, 0), cabeca=(3 + 1.0 * r2, 4 + 2.5 * sen(w), -2.0 - .8 * r2), ombroL=(0, 0, 1.5 * r), ombroR=(0, 0, 1.5 * r),
            maoL=(.40, 1.065 + .018 * r2, .285), palmaL=(-.08, 1, .02 + .05 * r2),
            maoR=(.335 + .006 * r, .955 + .008 * r, .015), giro=(120 * t / D * 3,), orbe=(1.0 + .035 * r2,)).items()}
    out["idle"] = (D, True, idle, parado)

    # CORRIDA: desliza inclinado, orbe recolhido ao lado, mao livre para tras, capa aberta atras
    D = .80
    VEL = 4.3
    AP = .30                                            # fracao do ciclo com o pe no chao
    def pe(f, D=D):
        """Posicao (y, z), inclinacao do pe e dobra dos dedos na fase f (0 = toque)."""
        f %= 1
        alc = VEL * D * AP
        z0 = alc * .42
        if f < AP:
            k = f / AP
            z = z0 - alc * k
            sobe = max(0, k - .52) / .48
            ang = -13 * max(0, 1 - k * 5) + 52 * sobe ** 1.6
            # gira em cima da ponta do pe: o calcanhar sobe
            a = math.radians(max(0, ang))
            return .125 * sen(a) * 1.02, z + .137 * (1 - cos(a)), ang, 46 * sobe ** 1.6
        k = (f - AP) / (1 - AP)
        s = k * k * (3 - 2 * k)
        ini_y = .125 * sen(math.radians(52)) * 1.02
        z = (z0 - alc) + .137 * (1 - cos(math.radians(52))) * (1 - s) + alc * (s * 1.06 - .06 * sen(k * pi))
        y = ini_y * (1 - k) ** 2 + .30 * sen(pi * min(1, k * 1.12)) ** 1.2 * (1 - .45 * k)
        ang = np.interp(k, (0, .25, .6, .88, 1), (52, 66, 18, -16, -13))
        return max(y, 0 if k > .97 else .012), z, ang, 46 * max(0, 1 - k * 3)
    def corre(t, D=D):
        f = t / D
        w = 2 * pi * f
        yr, zr, ar, dr = pe(f)
        yl, zl, al, dl = pe(f + .5)
        q = cos(w - .35)                                # +1: perna R na frente
        bob = -cos(2 * w - 1.3)
        return {k: np.array(v, float) for k, v in com(
            quadril=(-.018 * sen(w), -.082 + .024 * bob, .0), quadril_r=(9, -9 * q, 2.5 * sen(w)), espinha=(6, 5 * q, 0), peito=(6 - 1.2 * bob, 9 * q, -1.5 * sen(w)),
            pescoco=(-7, -4 * q, 0), cabeca=(-7 + 1.5 * bob, -3 * q, 1 * sen(w)),
            maoL=(.43, 1.02 + .018 * bob, .10 + .055 * q), dedosL=(.62, .05, .78), palmaL=(.10, 1, .02), cotL=(.75, -.45, -.8),
            maoR=(.43, .985 + .015 * bob, -.21 - .070 * q), dedosR=(.40, -.62, -.66), palmaR=(-.45, .1, .75), cotR=(.7, .15, -.7),
            ombroR=(0, 12, 0), garraR=(16, 20, 8), garraL=(62, 82, 52),
            peR=(-.045, yr, zr), peL=(-.045, yl, zl), peR_r=(ar, 4, 0), peL_r=(al, 4, 0), dedaoR=(dr,), dedaoL=(dl,),
            joelhoL=(.10, 0, 1), joelhoR=(.10, 0, 1), giro=(120 * f * 2,), capa=(4, 7)).items()}
    out["run"] = (D, True, corre, lambda t: 2.3)

    P = com(quadril=(-.018, -.022, 0), quadril_r=(0, -7, 1.6), espinha=(1.2, 2, -1), peito=(-1.5, 3, -1), pescoco=(2, 2, 0), cabeca=(3, 4, -2),
            maoL=(.40, 1.065, .285), palmaL=(-.08, 1, .02), maoR=(.335, .955, .015))

    # BASICO: recolhe o orbe ao peito e empurra a sombra para a frente com o corpo inteiro
    recolhe = com(P, quadril=(-.03, -.045, -.05), quadril_r=(-2, -20, 1), espinha=(-3, -10, 0), peito=(-5, -14, 2), cabeca=(4, 24, 0),
                  maoL=(.24, 1.30, .17), dedosL=(.35, .45, .82), palmaL=(.1, .86, .5), cotL=(1, -.3, -.4),
                  maoR=(.26, 1.18, .34), dedosR=(-.25, .35, .9), palmaR=(-.6, -.2, .7), garraR=(26, 32, 12), orbe=(.88,))
    empurra = com(P, quadril=(.0, -.085, .095), quadril_r=(7, 12, -1), espinha=(6, 12, 0), peito=(7, 20, -2), pescoco=(-4, -10, 0), cabeca=(-5, -20, 0),
                  ombroL=(0, 14, 2), maoL=(.055, 1.335, .52), dedosL=(.05, .42, .90), palmaL=(.0, .92, -.40), cotL=(.9, -.6, -.1),
                  maoR=(.44, 1.06, -.20), dedosR=(.6, -.5, -.6), palmaR=(-.3, -.5, .8), garraR=(6, 8, 0),
                  peL=(.0, 0, .30), peL_r=(0, 4, 0), peR=(.06, 0, -.16), orbe=(1.42,), giro=(150,), capa=(8, 10))
    assenta = com(empurra, quadril=(-.005, -.070, .075), peito=(4, 15, -2), maoL=(.09, 1.300, .49), orbe=(1.10,), giro=(230,), capa=(3, 6))
    out["attack"] = (.84, False, trilha([(0, P, "io"), (.12, recolhe, "io"), (.215, empurra, "in"), (.40, assenta, "out"), (.84, com(P, giro=(360,)), "pesa")]),
                     lambda t: 1.4 * max(0, 1 - abs(t - .2) / .1))

    # Q, LANCAMENTO: planta a perna da frente, joga o peso e larga o orbe-lanca. Fica plantado vendo voar.
    arma = com(P, quadril=(-.02, -.10, -.10), quadril_r=(-5, -34, 2), espinha=(-4, -14, 0), peito=(-7, -20, 3), pescoco=(2, 20, 0), cabeca=(3, 34, 0),
               maoL=(.44, 1.36, -.14), dedosL=(.7, .55, .1), palmaL=(-.2, .75, .62), cotL=(.7, -.4, -.8),
               maoR=(.16, 1.24, .46), dedosR=(-.05, .25, 1), palmaR=(-.3, -.9, .2), garraR=(4, 6, 0),
               peL=(.02, .02, .22), peR=(.10, 0, -.24), peR_r=(0, 44, 0), orbe=(.80,), capa=(0, 4))
    lanca = com(P, quadril=(.01, -.165, .16), quadril_r=(11, 16, -2), espinha=(9, 14, 0), peito=(10, 24, -3), pescoco=(-7, -14, 0), cabeca=(-9, -24, 0),
                ombroL=(0, 18, 0), maoL=(.045, 1.345, .545), dedosL=(.0, .25, .97), palmaL=(.0, .97, -.25), cotL=(.9, -.5, -.1),
                maoR=(.46, 1.14, -.26), dedosR=(.75, -.15, -.6), palmaR=(-.2, -.7, .6), garraR=(4, 6, 0),
                peL=(.0, 0, .44), peL_r=(0, 2, 0), peR=(.10, .035, -.30), peR_r=(16, 40, 0), dedaoR=(16,), orbe=(.62,), giro=(200,), capa=(14, 12))
    vigia = com(lanca, quadril=(.005, -.150, .145), peito=(7, 20, -3), maoL=(.06, 1.330, .53), orbe=(.74,), giro=(300,), capa=(2, 7),
                peR=(.10, 0, -.30), peR_r=(0, 40, 0), dedaoR=(0,))
    out["q_corrente"] = (1.45, False, trilha([(0, P, "io"), (.17, arma, "io"), (.27, lanca, "in"), (.42, vigia, "out"), (.90, com(vigia, giro=(420,), orbe=(.82,)), "lin"),
                                             (1.45, com(P, giro=(480,)), "pesa")]), lambda t: 2.0 * max(0, 1 - abs(t - .25) / .12))

    # Q, PUXAO: a corrente fisga, ele crava os pes, senta no quadril e arranca com as duas maos
    fisga = com(vigia, quadril=(.0, -.150, .175), espinha=(13, 12, 0), peito=(13, 22, -2), maoL=(.03, 1.335, .555), maoR=(.06, 1.265, .42),
                dedosR=(-.35, .1, .93), palmaR=(-.15, -.98, .0), garraR=(38, 46, 20), orbe=(1.15,), capa=(-2, 4))
    crava = com(fisga, quadril=(-.01, -.205, .05), quadril_r=(-4, -4, 0), espinha=(-3, -4, 0), peito=(2, 2, 0), cabeca=(2, 0, 0), pescoco=(0, 0, 0), orbe=(1.25,),
                maoL=(.10, 1.28, .50), maoR=(.02, 1.215, .42))
    arranca = com(P, quadril=(-.02, -.245, -.115), quadril_r=(-13, -32, 3), espinha=(-9, -14, 0), peito=(-10, -22, 4), pescoco=(8, 20, 0), cabeca=(10, 34, 0),
                  ombroL=(0, -14, 4), maoL=(.40, 1.13, .02), dedosL=(.75, .1, .55), palmaL=(-.2, .95, .1), cotL=(.5, -.2, -1),
                  maoR=(.04, 1.16, .28), dedosR=(-.8, .1, .55), palmaR=(-.3, -.9, -.2), garraR=(40, 48, 20),
                  peL=(.0, 0, .44), peL_r=(0, 2, 0), peR=(.12, 0, -.30), peR_r=(0, 46, 0), orbe=(1.35,), giro=(-200,), capa=(16, 16))
    segura = com(arranca, quadril=(-.02, -.220, -.095), peito=(-7, -19, 3), orbe=(1.15,), giro=(-240,), capa=(2, 8))
    out["q_puxao"] = (1.20, False, trilha([(0, vigia, "lin"), (.05, fisga, "estala"), (.16, crava, "io"), (.36, arranca, "in"), (.58, segura, "out"), (1.20, com(P, giro=(-360,)), "pesa")]),
                      lambda t: -1.8 * max(0, 1 - abs(t - .32) / .12))

    # E, MARCA: a mao livre baixa e cobre o ponto escolhido com sombra
    sobe = com(P, quadril_r=(0, 4, 0), peito=(-4, 12, -2), cabeca=(2, -8, 0), maoR=(.27, 1.43, .24), dedosR=(.1, .75, .65), palmaR=(-.1, -.5, .85), garraR=(10, 12, 0))
    cobre = com(P, quadril=(0, -.075, .04), quadril_r=(6, -14, 0), espinha=(7, -8, 0), peito=(8, -14, 2), cabeca=(6, 14, 0),
                ombroR=(0, -12, 0), maoR=(.13, 1.10, .50), dedosR=(.05, .12, .99), palmaR=(0, -1, .1), garraR=(-6, 4, -6), cotR=(.9, .3, -.2),
                maoL=(.40, 1.22, .10), dedosL=(.6, .2, .75), orbe=(1.22,), giro=(80,), capa=(4, 8))
    out["e_marca"] = (.80, False, trilha([(0, P, "io"), (.07, sobe, "io"), (.14, cobre, "in"), (.32, com(cobre, orbe=(1.05,), giro=(150,)), "out"), (.80, com(P, giro=(240,)), "pesa")]), parado)

    # E, CHEGADA: sai da sombra agachado e se abre inteiro: o corpo e a explosao
    fecha = com(P, quadril=(0, -.40, -.02), quadril_r=(16, 0, 0), espinha=(18, 0, 0), peito=(16, 0, 0), pescoco=(8, 0, 0), cabeca=(12, 0, 0),
                maoL=(.16, 1.16, .34), dedosL=(-.4, .3, .85), palmaL=(-.2, .9, .3), maoR=(.14, 1.06, .34), dedosR=(-.8, .1, .55), palmaR=(-.2, .2, -.95), garraR=(34, 40, 16),
                peL=(.05, 0, .16), peR=(.07, .05, -.20), peR_r=(24, 20, 0), dedaoR=(24,), orbe=(.55,), capa=(-6, -10), joelhoL=(.35, 0, 1), joelhoR=(.45, 0, 1))
    abre = com(P, quadril=(0, -.075, .03), quadril_r=(-5, 0, 0), espinha=(-7, 0, 0), peito=(-12, 0, 0), pescoco=(3, 0, 0), cabeca=(8, 0, 0),
               ombroL=(0, -8, 6), ombroR=(0, -8, 6), maoL=(.56, 1.40, .14), dedosL=(.9, .35, .3), palmaL=(-.1, .95, .2), cotL=(.5, -.9, -.4),
               maoR=(.56, 1.34, .12), dedosR=(.85, .45, .25), palmaR=(.1, .5, .85), cotR=(.5, -.9, -.4), garraR=(2, 4, -4),
               peL=(.09, 0, .16), peR=(.11, 0, -.16), orbe=(1.55,), giro=(200,), capa=(34, 34))
    out["e_chegada"] = (.95, False, trilha([(0, fecha, "lin"), (.05, com(fecha, quadril=(0, -.42, -.02)), "io"), (.16, abre, "in"), (.36, com(abre, quadril=(0, -.06, .02), orbe=(1.2,), giro=(280,), capa=(10, 18)), "out"),
                                            (.95, com(P, giro=(360,)), "pesa")]), parado)

    # R, ECLIPSE: ergue o orbe devagar acima da cabeca, segura o ceu e fecha a mao livre
    junta = com(P, quadril=(0, -.13, -.02), quadril_r=(6, 0, 0), espinha=(8, 0, 0), peito=(8, 0, 0), cabeca=(10, 0, 0),
                maoL=(.17, 1.10, .34), dedosL=(-.25, .2, .95), palmaL=(-.1, .98, .1), maoR=(.13, 1.20, .43), dedosR=(-.6, .2, .75), palmaR=(-.2, -.95, .1), garraR=(12, 16, 4),
                peL=(.08, 0, .12), peR=(.10, 0, -.12), orbe=(.75,), capa=(-3, 0))
    ergue = com(P, quadril=(0, .0, .02), quadril_r=(-5, 4, 0), espinha=(-8, 0, 0), peito=(-13, 4, 0), pescoco=(-9, 0, 0), cabeca=(-14, 0, 0),
                ombroL=(0, 0, 16), ombroR=(0, -6, 8), maoL=(.13, 1.905, .13), dedosL=(.35, .15, .92), palmaL=(.06, 1, .04), cotL=(1, -.1, .15),
                maoR=(.50, 1.56, .20), dedosR=(.62, .70, .35), palmaR=(-.45, .1, .88), cotR=(.8, -.7, -.1), garraR=(-2, 4, -8),
                peL=(.09, 0, .13), peR=(.11, .028, -.13), peR_r=(12, 24, 0), dedaoR=(12,), orbe=(2.1,), giro=(420,), capa=(20, 30))
    tensao = com(ergue, quadril=(0, .005, .02), orbe=(2.35,), giro=(560,), capa=(26, 36), maoL=(.13, 1.92, .12))
    fechou = com(P, quadril=(0, -.19, .05), quadril_r=(10, 6, 0), espinha=(9, 4, 0), peito=(10, 8, 0), pescoco=(-6, -4, 0), cabeca=(-6, -8, 0),
                 maoL=(.24, 1.50, .43), dedosL=(.15, .15, .97), palmaL=(.0, 1, -.05), cotL=(1, -.4, .0),
                 maoR=(.20, 1.24, .48), dedosR=(-.2, .55, .8), palmaR=(-.2, .5, -.8), cotR=(1, -.3, -.1), garraR=(82, 92, 48),
                 peL=(.05, 0, .30), peL_r=(0, 6, 0), peR=(.11, 0, -.20), peR_r=(0, 30, 0), orbe=(1.0,), giro=(760,), capa=(30, 26))
    out["ult_eclipse"] = (2.0, False, trilha([(0, P, "io"), (.16, junta, "io"), (.52, ergue, "io"), (.68, tensao, "lin"), (.79, fechou, "in"),
                                              (1.25, com(fechou, quadril=(0, -.175, .045), giro=(900,), capa=(4, 10)), "out"), (2.0, com(P, giro=(1080,)), "pesa")]), parado)

    # SHIFT, NEVOA: mergulha de lado, capa fechando atras como fumaca
    voa = com(P, quadril=(0, -.20, .06), quadril_r=(30, 14, 0), espinha=(12, 6, 0), peito=(8, 10, 0), pescoco=(-16, -8, 0), cabeca=(-20, -14, 0),
              maoL=(.26, 1.10, .20), dedosL=(.4, .1, .9), maoR=(.40, 1.12, -.30), dedosR=(.35, -.3, -.88), palmaR=(-.5, -.2, .8), garraR=(10, 12, 0),
              peL=(.0, .06, .34), peL_r=(-8, 0, 0), peR=(.04, .16, -.52), peR_r=(62, 10, 0), dedaoR=(20,), orbe=(1.2,), giro=(120,), capa=(40, -4))
    out["dash"] = (.36, False, trilha([(0, P, "io"), (.07, voa, "out"), (.22, com(voa, giro=(240,)), "lin"), (.36, com(P, giro=(360,)), "io")]), lambda t: 3.4 * max(0, 1 - max(0, t - .10) / .16))

    # DANO: tranco curto, protege o orbe
    tranco = com(P, quadril=(.03, -.07, -.09), quadril_r=(-10, 16, -3), espinha=(-9, 12, -4), peito=(-12, 14, -5), pescoco=(10, -6, 0), cabeca=(14, -10, 6),
                 maoL=(.24, 1.20, .24), maoR=(.44, 1.20, .16), dedosR=(.7, .45, .5), palmaR=(-.3, -.1, .9), garraR=(8, 10, 0),
                 peR=(.08, 0, -.24), orbe=(.72,), giro=(-60,), capa=(-6, 10))
    out["hurt"] = (.46, False, trilha([(0, P, "io"), (.06, tranco, "estala"), (.15, com(tranco, quadril=(.02, -.085, -.07), giro=(-90,)), "io"), (.46, com(P, giro=(-120,)), "pesa")]),
                   lambda t: -1.6 if t < .1 else 0)

    # ATORDOADO: cambaleia, orbe quase apagado
    D = 1.6
    def tonto(t, D=D):
        w = 2 * pi * t / D
        return {k: np.array(v, float) for k, v in com(
            P, quadril=(.028 * sen(w), -.105 + .010 * cos(2 * w), -.01 + .012 * cos(w)), quadril_r=(4, 4 * cos(w), 3 * sen(w)), espinha=(6, 4 * cos(w), 3 * sen(w - .3)), peito=(7, 5 * cos(w), 4 * sen(w - .5)),
            pescoco=(4, 0, 4 * sen(w - .8)), cabeca=(6 + 3 * cos(2 * w), 7 * cos(w - .8), 8 * sen(w - 1)),
            maoL=(.36, 1.03 + .01 * cos(w), .24), maoR=(.30, .94, .17 + .03 * sen(w)), dedosR=(.1, -.9, .4), garraR=(30, 36, 14), orbe=(.66 + .05 * cos(2 * w),), giro=(120 * t / D,)).items()}
    out["stun"] = (D, True, tonto, parado)

    # MORTE: o eclipse apaga. Ajoelha, o orbe morre na mao e ele tomba para a frente sob a capa
    baque = com(tranco, orbe=(.80,), giro=(-40,))
    joelho = com(P, quadril=(0, -.475, -.02), quadril_r=(4, 0, 0), espinha=(12, 0, 0), peito=(14, 0, 0), pescoco=(10, 0, 0), cabeca=(18, 0, 0),
                 maoL=(.30, .98, .30), dedosL=(.2, -.1, .95), maoR=(.26, 1.20, .19), dedosR=(-.85, .35, .3), palmaR=(-.3, 0, -.95), garraR=(26, 30, 12), cotR=(1, -.4, 0),
                 peL=(.02, .03, -.27), peL_r=(62, 6, 0), dedaoL=(56,), peR=(.03, .03, -.30), peR_r=(62, 6, 0), dedaoR=(56,), joelhoL=(.22, -.3, 1), joelhoR=(.22, -.3, 1),
                 orbe=(.50,), giro=(-80,), capa=(0, 4), solto=(.85,))
    cai = com(joelho, quadril=(0, -.60, .10), quadril_r=(48, 4, 2), espinha=(10, 2, 0), peito=(8, 4, 2), pescoco=(-6, 4, 0), cabeca=(-8, 10, 0),
              maoL=(.42, 1.30, .28), dedosL=(.3, .3, .9), palmaL=(-.1, -.2, 1), maoR=(.34, 1.36, .28), dedosR=(.2, .8, .5), palmaR=(0, -.6, .8), garraR=(4, 6, 0),
              peL=(.02, .0, -.30), peR=(.04, .0, -.36), peL_r=(80, 6, 0), peR_r=(80, 6, 0), dedaoL=(10,), dedaoR=(10,), orbe=(.25,), solto=(.35,))
    chao = com(cai, quadril=(0, -.775, .22), quadril_r=(86, 5, 0), espinha=(-2, 2, 0), peito=(-2, 4, 0), pescoco=(-8, 14, 0), cabeca=(-10, 42, 0),
               maoL=(.46, 1.62, .115), dedosL=(.35, .93, -.05), palmaL=(-.1, -.15, 1), cotL=(1, .1, -.2), garraL=(14, 18, 4), maoR=(.40, 1.50, .095), dedosR=(.35, .93, .0), palmaR=(0, 0, 1), cotR=(1, -.1, -.3), garraR=(10, 12, 0),
               peL=(.05, -.03, -.62), peR=(.08, -.03, -.58), peL_r=(96, 14, 0), peR_r=(96, 18, 0), dedaoL=(-6,), dedaoR=(-6,), orbe=(.05,), giro=(-120,), capa=(0, 0), solto=(0,))
    out["die"] = (1.9, False, trilha([(0, P, "io"), (.08, baque, "estala"), (.50, joelho, "in"), (.86, com(joelho, quadril=(0, -.485, .0), cabeca=(26, 0, 0), orbe=(.38,)), "io"),
                                      (1.24, cai, "in"), (1.44, chao, "lin"), (1.52, com(chao, quadril=(0, -.768, .22)), "out"), (1.9, chao, "io")]), parado)
    return out


# ------------------------------------------------------------------ gravar no Blender
def assentar(c):
    """Nada atravessa o piso: devolve o ponto mais baixo das solas (diagnostico)."""
    y = 9
    for l in "LR":
        for n, pts in (("foot." + l, ((0, 0, -.10), (0, 0, .11))), ("toe." + l, ((0, 0, .20),))):
            for q in pts:
                base = np.array((REP["foot." + l][0], 0, 0)) + np.array(q)
                y = min(y, (c.p[n] + c.r[n] @ (base - REP[n]))[1])
    return y


TECIDO = ("cape", "coat", "tunica", "hair")


class Casco:
    """Malha com pesos, para medir o ponto mais baixo de verdade em cada quadro (corpo, sem o pano)."""

    def __init__(self, ob):
        v = np.array([x.co for x in ob.data.vertices])
        self.v = np.stack([v[:, 0], v[:, 2], -v[:, 1]], 1)
        nomes = [g.name for g in ob.vertex_groups]
        self.w = np.zeros((len(v), len(nomes)))
        for x in ob.data.vertices:
            for g in x.groups:
                self.w[x.index, g.group] = g.weight
        self.w /= np.maximum(self.w.sum(1, keepdims=True), 1e-9)
        self.nomes = nomes
        pano = [i for i, n in enumerate(nomes) if n.startswith(TECIDO)]
        arma = [i for i, n in enumerate(nomes) if n in ("cetro", "orbe")]
        self.arma = self.w[:, arma].sum(1) > .5
        self.corpo = (self.w[:, pano].sum(1) < .2) & ~self.arma
        # plano da lua dourada em repouso: a normal e o eixo mais fino
        lua = self.v[self.w[:, nomes.index("cetro")] > .5]
        self.meio = lua.mean(0)
        self.normal = np.linalg.svd(lua - self.meio, full_matrices=False)[2][2]

    def baixo(self, c, escala_orbe=1.0, quem=None):
        y = np.zeros(len(self.v))
        for i, n in enumerate(self.nomes):
            if self.w[:, i].any():
                k = escala_orbe if n == "orbe" else 1.0
                y += self.w[:, i] * ((self.v - REP[n]) * k @ c.r[n][1] + c.p[n][1])
        return y[self.corpo if quem is None else quem].min()


def largar(c, casco, k, orbe, sobe):
    """Morte: a mao abre e a lua com o orbe apagado cai deitada no chao ao lado dela. k = 0 na mao, 1 no chao."""
    r0, p0 = c.r["cetro"], c.p["cetro"].copy()
    n0 = r0 @ casco.normal
    if n0[1] < 0:
        n0 = -n0
    eixo = np.cross(n0, (0, 1.0, 0))
    ang = math.degrees(math.acos(np.clip(n0[1], -1, 1)))
    r = eixo_ang(eixo, ang * k) @ r0 if ang > .1 else r0
    c.r["cetro"], c.r["orbe"] = r, r @ r0.T @ c.r["orbe"]
    def por(p):
        c.p["cetro"] = p
        c.p["orbe"] = p + r @ (REP["orbe"] - REP["cetro"])
    por(p0)
    piso = casco.baixo(c, orbe, casco.arma) + sobe
    por(p0 - np.array((0, max(piso * k, piso if piso < 0 else 0), 0)))


def calcular():
    """nome -> [(tempo, Corpo)] ja vestido; usado aqui e nas medicoes."""
    out = {}
    for nome, (dur, laco, pose, avanco) in clipes().items():
        out[nome] = [(t, p, vestir(c, a)) for t, p, c, a in tecido(pose, dur, laco, avanco)]
    return out


def gravar(rig, malha):
    import bpy
    from mathutils import Matrix
    C = np.array(((1, 0, 0), (0, 0, -1), (0, 1, 0.0)))     # jogo -> Blender
    sc = bpy.context.scene
    sc.render.fps = FPS
    rig.animation_data_create()
    rb = {n: np.array(rig.data.bones[n].matrix_local.to_3x3()) for n in E.ORDEM}
    for pb in rig.pose.bones:
        pb.rotation_mode = "QUATERNION"
    casco = Casco(malha)
    for nome, quadros in calcular().items():
        act = bpy.data.actions.new(nome)
        rig.animation_data.action = act
        ant = {}
        baixo = 9
        for f, (t, p, c) in enumerate(quadros):
            sobe = -casco.baixo(c, float(p["orbe"][0]))       # nada atravessa o piso: o corpo inteiro sobe o que faltar
            baixo = min(baixo, -sobe)
            sobe = max(0, sobe)
            if nome == "die":
                k = np.clip((t - 1.02) / .40, 0, 1)
                largar(c, casco, k * k * (3 - 2 * k), float(p["orbe"][0]), sobe)
            for n in E.ORDEM[1:]:
                pai = E.R[n][2]
                pb = rig.pose.bones[n]
                L = C @ (c.r[pai].T @ c.r[n]) @ C.T
                q = Matrix((rb[n].T @ L @ rb[n]).tolist()).to_quaternion()
                if n in ant and ant[n].dot(q) < 0:
                    q.negate()
                ant[n] = q
                pb.rotation_quaternion = q
                pb.keyframe_insert("rotation_quaternion", frame=f)
                if n == "hips":
                    d = c.p[n] - (c.p[pai] + REP[n] - REP[pai]) + np.array((0, sobe, 0))
                    pb.location = rb[n].T @ C @ d
                    pb.keyframe_insert("location", frame=f)
                if n == "cetro":
                    d = c.r[pai].T @ (c.p[n] - c.p[pai]) - (REP[n] - REP[pai])
                    pb.location = rb[n].T @ C @ d
                    pb.keyframe_insert("location", frame=f)
                if n == "orbe":
                    pb.scale = [float(p["orbe"][0])] * 3
                    pb.keyframe_insert("scale", frame=f)
        act.use_frame_range = True
        act.frame_start, act.frame_end = 0, len(quadros) - 1
        print("clipe %-12s %.2f s  ponto mais baixo antes do ajuste %+.3f m" % (nome, (len(quadros) - 1) / FPS, baixo))
    rig.animation_data.action = None
    for pb in rig.pose.bones:
        pb.matrix_basis.identity()
