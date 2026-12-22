"""Animação do Atlas: poses-chave por clipe, IK de punho e de pé, tudo escrito para um golem pesado
(antecipação longa, golpe seco, corpo inteiro acompanha, recuperação que custa).
Lados pela anatomia: R = direita do Atlas (ossos *_esq do rig antigo, X negativo), L = esquerda.
Ângulos em graus, posições em metros do modelo. Onde mudar: a lista de chaves de cada clipe."""
import numpy as np
from malha import rot, unit
from modelo import JUNTAS, OSSOS, J

FPS = 30
v = lambda *a: np.array(a, float)
LADO = {"R": ("esq", -1), "L": ("dir", 1)}


def euler(p, w, r):
    """inclina (p, frente +), gira (w, para +X), tomba (r)."""
    return rot((0, 1, 0), w) @ rot((1, 0, 0), p) @ rot((0, 0, 1), r)


def quat(R):
    t = np.trace(R)
    if t > 0:
        s = np.sqrt(t + 1) * 2
        q = v((R[2, 1] - R[1, 2]) / s, (R[0, 2] - R[2, 0]) / s, (R[1, 0] - R[0, 1]) / s, s / 4)
    else:
        i = int(np.argmax(np.diag(R)))
        j, k = (i + 1) % 3, (i + 2) % 3
        s = np.sqrt(max(1e-12, 1 + R[i, i] - R[j, j] - R[k, k])) * 2
        q = np.zeros(4)
        q[i], q[j], q[k], q[3] = s / 4, (R[j, i] + R[i, j]) / s, (R[k, i] + R[i, k]) / s, (R[k, j] - R[j, k]) / s
    return q / np.linalg.norm(q)


def dequat(q):
    x, y, z, w = q
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


def slerp(A, B, t):
    a, b = quat(A), quat(B)
    if a @ b < 0:
        b = -b
    d = min(1, a @ b)
    if d > .9995:
        return dequat(unit(a + (b - a) * t))
    th = np.arccos(d)
    return dequat((np.sin((1 - t) * th) * a + np.sin(t * th) * b) / np.sin(th))


def quadro(d, z):
    """Base com Y = -d (osso desce por d) e Z o mais perto de z."""
    y = -unit(d)
    x = unit(np.cross(y, z))
    return np.stack([x, y, np.cross(x, y)], 1)


# ---------------------------------------------------------------- pose de guarda
def braco(l, x, y, z, t=None, b=None, px=None, py=None, pz=None):
    d = {l + "x": x, l + "y": y, l + "z": z}
    for k, a in (("t", t), ("b", b), ("px", px), ("py", py), ("pz", pz)):
        if a is not None:
            d[l + k] = a
    return d


BASE = dict(hx=0, hy=-.06, hz=0, hp=2, hw=-6, hr=0, sp=6, sw=2, sr=0, kp=-6, kw=4, kr=0,
            Rox=0, Roy=0, Roz=0, Lox=0, Loy=0, Loz=0,
            Rfx=.07, Rfz=-.10, Rfw=16, Rfp=0, Rfy=0, Lfx=.05, Lfz=.12, Lfw=12, Lfp=0, Lfy=0,
            **braco("R", .92, 1.03, .20, 26, -6, .7, -.2, -1), **braco("L", .94, 1.02, .10, 26, -6, .7, -.2, -1))


def facilita(t, e):
    return {"s": t * t * (3 - 2 * t), "a": t ** 2.4, "d": 1 - (1 - t) ** 2.4, "l": t, "x": 1 - (1 - t) ** 4}[e]


def chaves(lista, base):
    out, ant = [], dict(base)
    for t, e, d in lista:
        ant = dict(base) if d is None else {**ant, **d}
        out.append((t, e, ant))
    return out


def amostrar(K, t):
    if t <= K[0][0]:
        return dict(K[0][2])
    for a, b in zip(K, K[1:]):
        if t <= b[0]:
            u = facilita((t - a[0]) / (b[0] - a[0]), b[1])
            return {k: a[2][k] + (b[2][k] - a[2][k]) * u for k in a[2]}
    return dict(K[-1][2])


def serie(lista, base=BASE, dur=None):
    K = chaves(lista, base)
    n = round((dur or K[-1][0]) * FPS)
    return [amostrar(K, i / FPS) for i in range(n + 1)]


def tremer(ps, t0, t1, amp, canais=("hx", "sp", "kw")):
    for i, p in enumerate(ps):
        t = i / FPS
        if t0 <= t <= t1:
            k = amp * (1 - (t - t0) / (t1 - t0)) * (1 if i % 2 else -1)
            for c in canais:
                p[c] += k * (.012 if c in ("hx", "Ry", "Ly") else 1.4)
    return ps


# ---------------------------------------------------------------- resolve a pose
def dois(l1, l2, d, polo):
    D = np.clip(np.linalg.norm(d), abs(l1 - l2) + .01, (l1 + l2) * .998)
    u = unit(d)
    x = (l1 * l1 - l2 * l2 + D * D) / (2 * D)
    h = np.sqrt(max(0, l1 * l1 - x * x))
    return u * x + unit(polo - u * (polo @ u)) * h, u * D


class Corpo:
    """Pontos extremos de cada osso, para o chão e para a queda."""

    def __init__(self, G):
        from scipy.spatial import ConvexHull
        dono = G["W"].argmax(1)
        self.pts = {}
        for i, b in enumerate(OSSOS):
            q = G["V"][dono == i]
            self.pts[b] = q[ConvexHull(q).vertices] - J[b] if len(q) > 8 else np.zeros((1, 3))

    def fundo(self, b, R):
        return (self.pts[b] @ R[1]).min()


def resolver(p, C, erros):
    R, T = {"raiz": np.eye(3)}, {"raiz": v(0, 0, 0)}
    hip = J["quadril"] + v(p["hx"], p["hy"], p["hz"])
    R["quadril"] = euler(p["hp"], p["hw"], p["hr"])
    pes = {}
    for k, (l, s) in LADO.items():
        F = euler(p[k + "fp"], p[k + "fw"] * s, 0)
        q = J["pe_" + l]
        pes[k] = (v(q[0] + p[k + "fx"] * s, p[k + "fy"] - C.fundo("pe_" + l, F), q[2] + p[k + "fz"]), F)
    for _ in range(12):       # o quadril desce sozinho se a perna não alcança
        falta = 0
        for k, (l, s) in LADO.items():
            a = hip + R["quadril"] @ (J["coxa_" + l] - J["quadril"])
            L = np.linalg.norm(J["joelho_" + l] - J["coxa_" + l]) + np.linalg.norm(J["pe_" + l] - J["joelho_" + l])
            falta = max(falta, np.linalg.norm(pes[k][0] - a) - L * .992)
        if falta <= 1e-4:
            break
        hip = hip - v(0, falta * 1.15, 0)
    T["quadril"] = hip
    R["torso"] = R["quadril"] @ euler(p["sp"], p["sw"], p["sr"])
    T["torso"] = hip + R["quadril"] @ (J["torso"] - J["quadril"])
    R["cabeca"] = R["torso"] @ euler(p["kp"], p["kw"], p["kr"])
    T["cabeca"] = T["torso"] + R["torso"] @ (J["cabeca"] - J["torso"])
    for k, (l, s) in LADO.items():
        A, B, D = J["coxa_" + l], J["joelho_" + l], J["pe_" + l]
        a = hip + R["quadril"] @ (A - J["quadril"])
        polo = R["quadril"] @ v(.30 * s, 0, 1) + pes[k][1] @ v(0, 0, .8)
        kn, f = dois(np.linalg.norm(B - A), np.linalg.norm(D - B), pes[k][0] - a, polo)
        nf = unit(polo - unit(f) * (polo @ unit(f)))
        R["coxa_" + l] = quadro(kn, nf) @ quadro(B - A, v(0, 0, 1)).T
        R["joelho_" + l] = quadro(f - kn, nf) @ quadro(D - B, v(0, 0, 1)).T
        R["pe_" + l] = pes[k][1]
        T["coxa_" + l], T["joelho_" + l], T["pe_" + l] = a, a + kn, a + f
        erros["pe"] = max(erros.get("pe", 0), np.linalg.norm(a + f - pes[k][0]))
        # braço
        A, B, D = J["ombro_" + l], J["cotovelo_" + l], J["punho_" + l]
        a = T["torso"] + R["torso"] @ (A - J["torso"] + v(p[k + "ox"] * s, p[k + "oy"], p[k + "oz"]))
        alvo = v(p[k + "x"] * s, p[k + "y"], p[k + "z"]) + v(p["hx"], p["hy"], p["hz"])
        polo = euler(0, p["hw"] + p["sw"], 0) @ unit(v(p[k + "px"] * s, p[k + "py"], p[k + "pz"]))
        for _ in range(4):
            e, f = dois(np.linalg.norm(B - A), np.linalg.norm(D - B), alvo - a, polo)
            z1 = -unit(polo - unit(f) * (polo @ unit(f)))
            RU = quadro(e, z1) @ quadro(B - A, v(0, 0, 1)).T
            RF = quadro(f - e, z1) @ quadro(D - B, v(0, 0, 1)).T
            RH = RF @ rot((0, 1, 0), -p[k + "t"] * s) @ rot((1, 0, 0), p[k + "b"])
            ch = (a + f)[1] + C.fundo("punho_" + l, RH)
            if ch >= -.001:
                break
            alvo = a + f - v(0, ch, 0)
        erros["mao" + k] = max(erros.get("mao" + k, 0), np.linalg.norm(a + f - alvo))
        R["ombro_" + l], R["cotovelo_" + l], R["punho_" + l] = RU, RF, RH
        T["ombro_" + l], T["cotovelo_" + l], T["punho_" + l] = a, a + e, a + f
        T["ombreira_" + l] = a
        R["ombreira_" + l] = slerp(R["torso"], RU, .36)
    return R, T


def mola(alvos, dt, freq, amort, ciclo):
    y, vel = alvos[0].copy(), np.zeros_like(alvos[0])
    w = 2 * np.pi * freq
    for _ in range(3 if ciclo else 1):
        out = []
        for a in alvos:
            for _ in range(4):
                h = dt / 4
                vel += (w * w * (a - y) - 2 * amort * w * vel) * h
                y = y + vel * h
            out.append(y.copy())
    return np.array(out)


def abre(o, base, eixo, comp, segs, raio, passo, teto):
    """Menor ângulo que tira o pano de cima das pernas. passo = sinal do giro que abre."""
    for g in range(0, teto, 4):
        D = base @ rot(eixo, g * passo)
        if all(np.linalg.norm(x - A - np.clip((x - A) @ (B - A) / ((B - A) @ (B - A)), 0, 1) * (B - A)) >= raio
               for fr in (.4, .7, 1.0) for x in (o + D @ v(0, -comp * fr, 0),) for A, B in segs):
            return g
    return teto


def assar(poses, C, ciclo=False, vento=0.0):
    n, dt = len(poses), 1 / FPS
    erros = {}
    S = [resolver(p, C, erros) for p in poses]
    X = v(1, 0, 0)
    # globo: o suporte de metal atrasa atrás do tronco
    inc = np.array([[np.degrees(np.arcsin(np.clip(-R["torso"][1, 2], -1, 1))), np.degrees(np.arcsin(np.clip(R["torso"][1, 0], -1, 1)))] for R, _ in S])
    alt = np.array([[T["torso"][1] * 60, 0] for _, T in S])
    lag = np.clip((mola(inc, dt, 1.7, .32, ciclo) - inc) * .38, -6, 6)
    lag[:, 0] += np.clip((mola(alt, dt, 1.9, .30, ciclo) - alt)[:, 0] * .5, -4, 4)
    # tecido: distância das pernas
    ab, chao = np.zeros((n, 5)), np.zeros(n)
    for i, (R, T) in enumerate(S):
        co = [(T["coxa_" + l], T["joelho_" + l]) for l in ("dir", "esq")]
        ca = [(T["joelho_" + l], T["pe_" + l]) for l in ("dir", "esq")]
        o = T["torso"] + R["torso"] @ (J["capeC_2"] - J["torso"])
        ab[i, 0] = max(vento * .4, abre(o, R["torso"], X, .40, co, .29, 1, 60) * .6)
        o3 = o + R["torso"] @ rot(X, ab[i, 0]) @ (J["capeC_3"] - J["capeC_2"])
        # abaixo do quadril o pano pende na vertical
        queda = -np.degrees(np.arctan2(R["torso"][1, 2] * -1, R["torso"][1, 1])) - ab[i, 0]
        b3 = R["torso"] @ rot(X, ab[i, 0] + np.clip(queda, -70, 10) * .8)
        ab[i, 1] = np.clip(queda, -70, 10) * .8 + max(vento * .6, abre(o3, b3, X, .42, co + ca, .27, 1, 90))
        o1 = T["quadril"] + R["quadril"] @ (J["tunica_1"] - J["quadril"])
        g = abre(o1, R["quadril"], X, .42, co, .27, -1, 100)
        ab[i, 2] = max(g, vento * .1)
        b1 = R["quadril"] @ rot(X, -ab[i, 2])
        o2 = o1 + b1 @ (J["tunica_2"] - J["tunica_1"])
        dobra = min(ab[i, 2], 70) * .75
        ab[i, 3] = max(0, abre(o2, b1 @ rot(X, dobra), X, .36, co + ca, .25, -1, 80)) - dobra
        # agachado, a ponta do pano deita no chão em vez de atravessar
        while ab[i, 3] < 110 and (o2 + b1 @ rot(X, -ab[i, 3]) @ v(0, -.50, .06))[1] < .06:
            ab[i, 3] += 4
        chao[i] = ab[i, 3] if (o2 + b1 @ v(0, -.50, .06))[1] < .14 else -999
    m = mola(ab, dt, 3.6, .6, ciclo)
    ab[:, 2] = np.maximum(m[:, 2], ab[:, 2] * .92)
    ab[:, [0, 1, 3]] = ab[:, [0, 1, 3]] * .5 + m[:, [0, 1, 3]] * .5
    for _ in range(2):
        e = np.concatenate([ab[-2:-1], ab, ab[1:2]]) if ciclo else np.concatenate([ab[:1], ab, ab[-1:]])
        ab = e[:-2] * .25 + e[1:-1] * .5 + e[2:] * .25
    ab[:, 3] = np.maximum(ab[:, 3], chao)
    for i, (R, T) in enumerate(S):
        def filho(b, Rl):
            pai = JUNTAS[b][0]
            T[b] = T[pai] + R[pai] @ (J[b] - J[pai])
            R[b] = R[pai] @ Rl
        filho("suporte", rot(X, lag[i, 0]) @ rot((0, 0, 1), lag[i, 1]))
        filho("aneis", rot(X, -lag[i, 0] * 1.5 + (4 * np.sin(2 * np.pi * i / (n - 1)) if ciclo else 0)))
        filho("esfera", np.eye(3))
        filho("capeC_1", rot(X, ab[i, 0] * .2))
        filho("capeC_2", rot(X, ab[i, 0] * .8))
        filho("capeC_3", rot(X, ab[i, 1]))
        filho("tunica_1", rot(X, -ab[i, 2]))
        filho("tunica_2", rot(X, -ab[i, 3]))
    return S, erros


def gravar(S):
    n = len(S)
    out = {b: (np.zeros((n, 3)), np.zeros((n, 4))) for b in OSSOS}
    for i, (R, T) in enumerate(S):
        for b in OSSOS:
            pai = JUNTAS[b][0]
            if pai:
                out[b][0][i] = R[pai].T @ (T[b] - T[pai])
                q = quat(R[pai].T @ R[b])
            else:
                q = v(0, 0, 0, 1)
            if i and q @ out[b][1][i - 1] < 0:
                q = -q
            out[b][1][i] = q
    return np.arange(n) / FPS, out


# ================================================================ CLIPES
def respirar(dur):
    """Parado: respiração de montanha, peso passa de uma perna à outra, punhos pendem."""
    ps, n = [], round(dur * FPS)
    for i in range(n + 1):
        a = 2 * np.pi * i / n
        p = dict(BASE)
        p["hy"] += -.016 * (1 - np.cos(2 * a - .5)) / 2 - .006
        p["hx"] += .026 * np.sin(a)
        p["hr"] += -1.3 * np.sin(a)
        p["sr"] += 1.6 * np.sin(a - .3)
        p["sp"] += -2.2 * np.sin(2 * a - .3)
        for k in "RL":
            p[k + "oy"] += .016 * (np.sin(2 * a - .5) + 1)
            p[k + "ox"] += .010 * np.sin(2 * a - .5)
            p[k + "y"] += .018 * np.sin(2 * a - 1.0)
            p[k + "x"] += .012 * np.sin(2 * a - .8)
        p["kp"] += 1.8 * np.sin(2 * a - 1.1)
        p["kw"] += 5 * np.sin(a + .5)
        ps.append(p)
    return ps


def passo(p, f, passada, apoio, alt, solta=1.0):
    """Um quadro de corrida pesada na fase f: pé cravado no apoio, quadril afunda ao receber o peso."""
    for k, fase in (("R", 0.0), ("L", .5)):
        u = (f + fase) % 1.0
        if u < apoio:
            t = u / apoio
            z, y = passada * (1 - 2 * t), 0
            pit = -14 * max(0, 1 - t / .20) + 40 * max(0, (t - .60) / .40) ** 1.5
        else:
            t = (u - apoio) / (1 - apoio)
            z = -passada + 2 * passada * (t * t * (3 - 2 * t))
            y = alt * np.sin(np.pi * t) ** 1.1 * (1.15 - .4 * t)
            pit = 40 + 26 * np.sin(np.pi * t) if t < .5 else 66 - 80 * ((t - .5) * 2) ** .9
        p[k + "fz"], p[k + "fy"], p[k + "fp"] = z, y, pit
        p[k + "fw"], p[k + "fx"] = 6, -.05
    a = 2 * np.pi * f
    s = solta
    p["hy"] += -.045 * s * np.cos(2 * a - 2 * np.pi * .24)      # mais baixo logo depois do contato
    p["hw"] = 12 * s * np.cos(a)
    p["sw"] = -26 * s * np.cos(a)
    p["hr"] = 4.5 * s * np.sin(a + .4)
    p["sr"] = -8 * s * np.sin(a + .4)
    p["hx"] = -.045 * s * np.sin(a + .4)
    p["kw"], p["kr"] = 11 * s * np.cos(a), 4 * s * np.sin(a + .4)
    p["kp"] += 3 * np.cos(2 * a - 1.9)
    p["sp"] += 3.5 * np.cos(2 * a - 2.0)
    for k, sg in (("R", 1), ("L", -1)):
        c = -sg * np.cos(a - .40)            # braço oposto à perna, atrasado
        p[k + "z"] += .34 * s * c
        p[k + "y"] += .10 * abs(c) + (.12 * c if c > 0 else .02 * c) - .035 * np.cos(2 * a - 2.5)
        p[k + "x"] += -.10 * max(0, c)
        p[k + "oy"] += .035 * np.cos(2 * a - 2.4)
        p[k + "b"] += -14 * c
    return p


CORRE = dict(BASE, hp=9, sp=13, kp=-18, hy=-.13, **braco("R", .90, 1.02, .16), **braco("L", .92, 1.02, .16))
RUN = dict(T=.80, passada=.52, apoio=.42, alt=.24)


def corrida():
    n = round(RUN["T"] * FPS)
    return [passo(dict(CORRE), (i / n) % 1.0, RUN["passada"], RUN["apoio"], RUN["alt"]) for i in range(n + 1)]


def marcha():
    """Marcha do Colosso: 2,4 s. Abaixa a cabeça, ombro da frente vira aríete e a passada acelera com a velocidade."""
    n = round(2.4 * FPS)
    ps, fase = [], .0
    AR = dict(CORRE, hy=-.20, hp=20, sp=22, kp=-34, **braco("R", .62, 1.12, .62, 60, -10, .9, .1, -.4), **braco("L", .98, .98, -.10))
    for i in range(n + 1):
        t = i / FPS
        k = min(1, t / 2.0)
        u = min(1, t / .30)
        u = u * u * (3 - 2 * u)
        b = {c: CORRE[c] + (AR[c] - CORRE[c]) * (.35 + .65 * u) for c in BASE}
        p = passo(b, fase % 1.0, .50 + .12 * k, .42 - .08 * k, .22 + .06 * k, .85)
        p["sw"] = p["sw"] * .5 + 20 * u          # ombro direito aponta para a frente
        p["kw"] = -16 * u - p["sw"] * .2
        p["Rz"] = b["Rz"] + (p["Rz"] - b["Rz"]) * .25
        p["Ry"] = b["Ry"] + (p["Ry"] - b["Ry"]) * .4
        ps.append(p)
        fase += (1.35 + .75 * k) / FPS
    return ps


# ---- básico 1: soco direito, o tronco inteiro gira e o pé da frente crava. "direito" = braço da toga
def soco(k):
    o = "L" if k == "R" else "R"
    g = 1 if k == "R" else -1          # giro: R recua com w negativo
    f = lambda **d: d
    return [(0, "s", {}),
            (.13, "d", dict(hw=-30 * g, sw=-24 * g, kw=44 * g, hr=-3 * g, hp=-2, sp=2, hy=-.10, hz=-.07, hx=-.05 * g, **{o + "fz": .12, k + "fz": -.16},
                            **braco(k, .88, 1.52, -.34, 80, 0, .8, .1, -1), **{k + "oy": .05, k + "oz": -.05}, **braco(o, .62, 1.26, .52, 40, 0, .9, -.5, -.3))),
            (.19, "s", dict(hw=-33 * g, sw=-28 * g)),
            (.23, "a", dict(hw=4 * g, sw=6 * g, kw=0, hz=.08, **{o + "fz": .34, o + "fy": .05}, **braco(k, .60, 1.56, .52, 120, 0, .9, .1, -.5))),
            (.26, "l", dict(hw=28 * g, sw=26 * g, kw=-38 * g, hp=9, sp=9, hy=-.19, hz=.20, hx=.04 * g, **{o + "fz": .40, o + "fy": 0, k + "fz": -.20, k + "fp": 26},
                            **braco(k, .06, 1.48, 1.18, 160, 0, 1, -.3, -.2), **{k + "oz": .14, k + "ox": -.02, k + "oy": .02}, **braco(o, .98, 1.10, -.12, 20, 0, .8, -.1, -1))),
            (.33, "d", dict(hw=33 * g, sw=31 * g, kw=-44 * g, hy=-.21, hz=.23)),
            (.44, "s", dict(hw=29 * g, sw=26 * g, hz=.20)),
            (.62, "s", dict(hw=6 * g, sw=6 * g, kw=-6 * g, hp=4, sp=7, hy=-.13, hz=.08, **{k + "fp": 0, k + "fz": -.10, o + "fz": .22, k + "oz": .02}, **braco(k, .70, 1.10, .52, 50, 0, .8, -.2, -.8))),
            (.86, "s", None)]


# ---- básico 3: os dois punhos sobem juntos e o corpo todo desce com eles
MARRETA = [(0, "s", {}),
           (.12, "s", dict(hy=-.20, hp=10, sp=14, kp=-4, hw=0, sw=0, kw=0, Rfx=.12, Lfx=.12, Rfz=0, Lfz=.04, **braco("R", .60, 1.02, .46, 60), **braco("L", .60, 1.02, .46, 60))),
           (.34, "d", dict(hy=.02, hp=-7, sp=-17, kp=-6, hz=-.05, Roy=.10, Loy=.10, **braco("R", .36, 2.44, .20, 90, 0, 1, .2, .2), **braco("L", .36, 2.44, .20, 90, 0, 1, .2, .2))),
           (.41, "s", dict(sp=-20, hy=.03)),
           (.46, "a", dict(hy=-.10, hp=8, sp=6, kp=-14, **braco("R", .34, 2.05, .62, 90, 0, 1, .1, .0), **braco("L", .34, 2.05, .62, 90, 0, 1, .1, .0))),
           (.50, "l", dict(hy=-.40, hp=26, sp=34, kp=-48, hz=.02, Roy=-.02, Loy=-.02, Roz=.05, Loz=.05, **braco("R", .36, .62, .78, 90, 0, 1, .1, -.3), **braco("L", .36, .62, .78, 90, 0, 1, .1, -.3))),
           (.56, "d", dict(hy=-.44, sp=38, kp=-52)),
           (.64, "s", dict(hy=-.40, sp=33)),
           (.84, "s", dict(hy=-.42, sp=35)),
           (1.02, "s", dict(hy=-.22, hp=12, sp=16, kp=-20, Roz=0, Loz=0, Roy=0, Loy=0, **braco("R", .72, .98, .50, 50, 0, .8, -.2, -.8), **braco("L", .72, .98, .50, 50, 0, .8, -.2, -.8))),
           (1.30, "s", None)]
# ---- Q Órbita Celeste: estende os braços para a área e puxa o céu de volta contra o peito
ORBITA = [(0, "s", {}),
          (.16, "s", dict(hy=-.18, hp=6, sp=8, hw=0, sw=0, kw=0, kp=-8, Rfx=.13, Lfx=.13, Rfz=-.06, Lfz=.10, **braco("R", .56, 1.30, .46, 70, 0, 1, -.2, -.4), **braco("L", .56, 1.30, .46, 70, 0, 1, -.2, -.4))),
          (.34, "x", dict(hy=-.12, hp=10, sp=10, kp=-16, hz=.12, Roz=.10, Loz=.10, **braco("R", .72, 1.62, 1.00, 100, -20, 1, -.4, 0), **braco("L", .72, 1.62, 1.00, 100, -20, 1, -.4, 0))),
          (.40, "s", dict(sp=12)),
          (.46, "a", dict(hy=-.20, hp=2, sp=0, hz=-.02, **braco("R", .74, 1.42, .52, 90, 10, 1, -.2, -.6), **braco("L", .74, 1.42, .52, 90, 10, 1, -.2, -.6))),
          (.60, "d", dict(hy=-.28, hp=-2, sp=-12, kp=6, hz=-.12, Roz=-.05, Loz=-.05, Roy=.04, Loy=.04, **braco("R", .84, 1.24, .22, 70, 16, 1, .1, -1), **braco("L", .84, 1.24, .22, 70, 16, 1, .1, -1))),
          (.80, "s", dict(sp=-9, hy=-.25)),
          (1.15, "s", None)]
# ---- E Pilares: abre os braços e bate um punho no outro; o chão responde
PILAR = [(0, "s", {}),
         (.14, "s", dict(hy=-.14, hp=4, sp=10, hw=0, sw=0, kw=0, kp=2, Rfx=.14, Lfx=.14, Rfz=0, Lfz=.04, **braco("R", .72, 1.14, .46, 60), **braco("L", .72, 1.14, .46, 60))),
         (.32, "d", dict(hy=-.04, hp=-4, sp=-14, kp=-4, Roy=.05, Loy=.05, Roz=-.05, Loz=-.05, **braco("R", 1.34, 1.62, .22, 90, 0, .2, -1, -.5), **braco("L", 1.34, 1.62, .22, 90, 0, .2, -1, -.5))),
         (.37, "s", dict(sp=-16)),
         (.41, "a", dict(hy=-.12, hp=4, sp=0, **braco("R", .95, 1.52, .66, 90, 0, .8, -.6, -.2), **braco("L", .95, 1.52, .66, 90, 0, .8, -.6, -.2))),
         (.44, "l", dict(hy=-.28, hp=12, sp=14, kp=-22, Roz=.08, Loz=.08, Roy=.02, Loy=.02, **braco("R", .27, 1.42, .84, 90, 0, 1, -.35, 0), **braco("L", .27, 1.42, .84, 90, 0, 1, -.35, 0))),
         (.50, "d", dict(hy=-.33, sp=18)),
         (.58, "s", dict(hy=-.30, sp=15)),
         (.78, "s", dict(hy=-.31, sp=16)),
         (1.20, "s", None)]
# ---- R Queda do Firmamento: ergue o punho até o céu, segura o peso dele e arranca para baixo
QUEDA = [(0, "s", {}),
         (.24, "s", dict(hy=-.32, hp=14, sp=16, kp=10, hw=-14, sw=-10, kw=8, Rfx=.14, Lfx=.14, Rfz=-.10, Lfz=.16, **braco("R", .74, .86, .30, 60), **braco("L", .86, 1.0, .34, 40))),
         (.56, "s", dict(hy=0, hp=-6, sp=-13, kp=-26, hw=0, sw=6, kw=-4, sr=-7, hx=-.05, Roy=.12, **braco("R", .46, 2.66, .18, 150, 0, 1, .1, .3), **braco("L", 1.16, 1.24, .20, 60, 10, .6, -.4, -1))),
         (.84, "s", dict(hy=.03, sp=-16, kp=-30, Ry=2.72)),
         (.89, "a", dict(hy=-.08, hp=6, sp=6, sr=0, kp=-16, **braco("R", .40, 2.15, .66, 140, 0, 1, .1, 0))),
         (.95, "l", dict(hy=-.48, hp=24, sp=32, kp=-44, hw=6, sw=10, kw=-10, hx=.02, Roy=0, Roz=.08, Lfz=.28, **braco("R", .22, .62, .84, 90, 0, 1, .1, -.2), **braco("L", 1.08, 1.16, -.28, 30, 0, .6, .3, -1))),
         (1.02, "d", dict(hy=-.54, sp=36, kp=-48)),
         (1.12, "s", dict(hy=-.49, sp=31)),
         (1.45, "s", dict(hy=-.51, sp=33)),
         (1.68, "s", dict(hy=-.24, hp=12, sp=16, kp=-18, hw=0, sw=2, kw=0, Roz=0, Lfz=.18, **braco("R", .74, .98, .48, 50, 0, .8, -.2, -.8), **braco("L", .94, 1.02, .16))),
         (2.0, "s", None)]
DANO = [(0, "s", {}),
        (.07, "x", dict(hz=-.08, hy=-.10, hp=-5, sp=-14, sw=14, kp=14, kw=12, kr=8, Roy=.06, Loy=.05, **braco("R", 1.0, 1.14, .12), **braco("L", 1.04, 1.12, .02))),
        (.18, "s", dict(hz=-.05, hy=-.15, sp=12, sw=6, kp=4, Roy=0, Loy=0)),
        (.48, "s", None)]


# ---- parada da corrida: o pé da frente crava, o corpo passa do ponto e volta com o peso
PARADA = [(0, "s", dict(hy=-.15, hp=8, sp=13, kp=-14, hz=-.02, Rfz=-.34, Rfp=30, Lfz=.40, **braco("R", .80, 1.12, .42), **braco("L", .90, 1.02, -.10))),
          (.12, "d", dict(hy=-.24, hp=12, sp=23, kp=-24, hz=.10, hw=-9, Lfz=.42, Roz=.06, Loz=.06, **braco("R", .82, .96, .52), **braco("L", .90, .96, .36))),
          (.20, "s", dict(hy=-.26, sp=25)),
          (.38, "s", dict(hy=-.15, hp=2, sp=1, kp=-3, hz=.02, Roz=0, Loz=0, Rfz=-.12, Rfp=0, Rfy=.03, **braco("R", .94, 1.03, .10), **braco("L", .95, 1.02, .02))),
          (.46, "a", dict(Rfy=0, Rfz=-.10)),
          (.74, "s", None)]
# ---- fim da Marcha: para de uma vez e crava o punho direito no chão com o embalo inteiro
MARCHA_FIM = [(0, "s", dict(hy=-.24, hp=20, sp=26, sw=16, kp=-34, hz=.05, Lfz=.42, Rfz=-.42, Rfp=34, **braco("R", .55, 1.45, .55, 80, 0, 1, .1, -.3), **braco("L", .98, 1.05, -.12))),
              (.07, "a", dict(hy=-.46, hp=26, sp=33, sw=18, kp=-46, kw=-10, hz=.16, Roz=.08, **braco("R", .20, .62, .92, 90, 0, 1, .1, -.2), **braco("L", 1.10, 1.22, -.30, 30, 0, .6, .3, -1))),
              (.14, "d", dict(hy=-.52, sp=37, kp=-50)),
              (.24, "s", dict(hy=-.47, sp=32)),
              (.46, "s", dict(hy=-.48, sp=33)),
              (.70, "s", dict(hy=-.22, hp=10, sp=15, sw=4, kp=-16, kw=0, hz=.05, Roz=0, Rfz=-.14, Rfp=0, Lfz=.20, **braco("R", .74, 1.0, .46, 50, 0, .8, -.2, -.8), **braco("L", .94, 1.03, .14))),
              (1.0, "s", None)]


def tonto(dur=2.2):
    """Atordoado: tronco pesado roda, cabeça pende, punhos quase arrastam no chão."""
    ps, n = [], round(dur * FPS)
    for i in range(n + 1):
        a = 2 * np.pi * i / n
        p = dict(BASE, hy=-.24, hp=12, sp=26, kp=16, Rfx=.12, Lfx=.12, hw=0, sw=0, kw=0, **braco("R", .82, .74, .44, 20), **braco("L", .84, .74, .40, 20))
        p["hx"] += .06 * np.sin(a)
        p["hz"] += .03 * np.cos(a)
        p["hr"] += -3 * np.sin(a)
        p["sr"] += -7 * np.sin(a - .5)
        p["sp"] += 5 * np.cos(a - .4)
        p["kr"] += 13 * np.sin(a - 1.1)
        p["kw"] += 10 * np.cos(a - .9)
        p["kp"] += 5 * np.sin(2 * a)
        for k in "RL":
            p[k + "x"] += .07 * np.sin(a - .9) * (-1 if k == "R" else 1)
            p[k + "z"] += .06 * np.cos(a - .9)
        ps.append(p)
    return ps


# ---- morte: o joelho cede, a luz solta as pedras e cada bloco cai com o peso dele
CEDE = [(0, "s", {}),
        (.12, "x", dict(hz=-.08, hp=-6, sp=-16, kp=-14, hy=-.06, Roy=.06, Loy=.06, **braco("R", 1.10, 1.34, .16), **braco("L", 1.12, 1.30, .10))),
        (.46, "a", dict(hy=-.42, hz=.02, hp=12, sp=20, kp=20, hw=0, sw=0, kw=8, Roy=-.02, Loy=-.02, **braco("R", .90, .86, .34), **braco("L", .92, .86, .30)))]
# peça: (solta em s, para onde vai no chão x z, giro final pitch yaw roll, altura do pulo)
SOLTA = {
    "aneis": (.34, (.30, -1.32), (-150, 20, 14), .10), "suporte": (.40, (-.22, -.72), (-78, 14, 6), .04), "torso": (.52, (.05, .30), (66, -10, 8), .0),
    "cabeca": (.46, (.34, .98), (70, 40, 58), .16), "quadril": (.60, (-.04, -.12), (-14, 14, -8), .0),
    "ombreira_esq": (.44, (-.92, .10), (20, -30, 76), .12), "ombro_esq": (.48, (-1.02, .52), (84, 30, 20), .02), "cotovelo_esq": (.44, (-1.36, .28), (60, -24, 40), .0), "punho_esq": (.42, (-1.24, .92), (-70, 24, 14), .0),
    "ombreira_dir": (.48, (.98, -.06), (-24, 26, -82), .10), "ombro_dir": (.50, (.86, .46), (70, -40, -30), .02), "cotovelo_dir": (.46, (1.34, .14), (-50, 34, -36), .0), "punho_dir": (.44, (1.18, .74), (-84, -20, -10), .0),
    "coxa_esq": (.60, (-.46, .10), (70, 26, 18), .0), "joelho_esq": (.62, (-.60, -.36), (-80, 10, 20), .0), "pe_esq": (.66, (-.44, -.30), (0, 30, 0), .0),
    "coxa_dir": (.58, (.44, .04), (60, -30, -20), .0), "joelho_dir": (.60, (.66, -.42), (76, -22, -14), .0), "pe_dir": (.66, (.50, .28), (0, -18, 0), .0)}


def morrer(C, dur=1.6):
    n = round(dur * FPS)
    ps = serie(CEDE, dur=dur)
    S, erros = assar(ps, C)
    g = 11.0
    PANO = (("esfera", 0), ("capeC_1", -8), ("capeC_2", -10), ("capeC_3", -16), ("tunica_1", -62), ("tunica_2", -30))
    solto = round(.5 * FPS)
    preso = {b: S[solto][0][JUNTAS[b][0]].T @ S[solto][0][b] for b, _ in PANO}
    ini = {}
    for b, (t0, (x, z), gi, pulo) in SOLTA.items():
        k = round(t0 * FPS)
        R0, T0 = S[k][0][b], S[k][1][b]
        Rf = euler(*gi)
        meio = C.pts[b].mean(0) if b != "aneis" else np.zeros(3)
        c0 = T0 + R0 @ meio
        baixo = C.fundo(b, Rf) if b != "aneis" else min(C.fundo("aneis", Rf), C.fundo("esfera", Rf))
        cf = v(x, -baixo + (Rf @ meio)[1], z)
        v0 = np.sqrt(2 * g * pulo) if pulo else 0
        q = v0 + np.sqrt(v0 * v0 + 2 * g * max(.01, c0[1] - cf[1]))
        ini[b] = (k, R0, c0, Rf, cf, meio, v0, max(.12, q / g))
    for i in range(n + 1):
        R, T = S[i]
        for b, (k, R0, c0, Rf, cf, meio, v0, q) in ini.items():
            if i <= k:
                continue
            t = (i - k) / FPS
            u = min(1, t / q)
            Rn = slerp(R0, Rf, u ** 1.3)
            c = c0 + (cf - c0) * u
            c[1] = c0[1] + v0 * t - g * t * t / 2 if u < 1 else cf[1]
            if u >= 1:          # um quique curto e pesado, sem escorregar
                w = (t - q) / .16
                if w < 1:
                    h = .045 * 4 * w * (1 - w)
                    c[1] += h
                    Rn = rot((1, 0, .4), 26 * h / .045 * .12) @ Rf
            TT = c - Rn @ meio
            fu = min(C.fundo(b, Rn), C.fundo("esfera", Rn)) if b == "aneis" else C.fundo(b, Rn)
            if TT[1] + fu < 0:
                TT[1] = -fu
            R[b], T[b] = Rn, TT
        # filhos que não se soltam seguem o dono; o pano deita sobre as pedras
        w = np.clip((i / FPS - .55) / .55, 0, 1)
        w = w * w * (3 - 2 * w)
        for b, gx in PANO:
            pai = JUNTAS[b][0]
            if i > solto or b == "esfera":
                T[b] = T[pai] + R[pai] @ (J[b] - J[pai])
                R[b] = R[pai] @ slerp(preso[b], rot((1, 0, 0), gx), w)
    return S, erros


def todos(C):
    P = {
        "idle": (respirar(4.0), True, 0), "run": (corrida(), True, 26), "dash": (marcha(), False, 44),
        "attack_dir": (tremer(serie(soco("R")), .26, .38, .8), False, 0), "attack_esq": (tremer(serie(soco("L")), .26, .38, .8), False, 0),
        "attack_marretada": (tremer(serie(MARRETA), .50, .72, 1.3), False, 0), "q": (serie(ORBITA), False, 0),
        "e": (tremer(serie(PILAR), .44, .66, 1.1), False, 0), "ult": (tremer(tremer(serie(QUEDA), .60, .86, .5, ("hx", "Ry", "Ly")), .95, 1.25, 1.5), False, 0),
        "hurt": (serie(DANO), False, 0), "parar": (serie(PARADA), False, 8), "dash_fim": (tremer(serie(MARCHA_FIM), .07, .32, 1.6), False, 10), "stun": (tonto(), True, 0),
    }
    saida, medida = {}, {}
    for nome, (ps, ciclo, vento) in P.items():
        S, er = assar(ps, C, ciclo, vento)
        saida[nome] = gravar(S)
        medida[nome] = (S, {k: round(float(x), 3) for k, x in er.items() if x > .02})
    S, er = morrer(C)
    saida["die"], medida["die"] = gravar(S), (S, {})
    # o contrato do projeto pede walk e attack: Atlas nunca anda, então walk é a corrida; attack é o primeiro soco
    saida["walk"], saida["attack"] = saida["run"], saida["attack_dir"]
    return saida, medida
