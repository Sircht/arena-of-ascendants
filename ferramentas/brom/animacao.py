"""Animação do Brom e do Colosso: poses-chave por clipe, IK de mãos no cabo e pés no chão.
Tempo e pose são escritos à mão por golpe (peso: antecipação longa, golpe seco, recuperação longa).
Onde mudar: a lista de chaves de cada clipe em CLIPES. Ângulos em graus, posições em metros do Brom
(o Colosso recebe as mesmas ideias com chaves próprias e as medidas do corpo dele)."""
import numpy as np
from modelo import JUNTAS, OSSOS, J, SAIAS

FPS = 30
v = lambda *a: np.array(a, float)
unit = lambda a: a / max(1e-9, np.linalg.norm(a))
GRUPO = {b: ("mB" if any(b.startswith(x) for x in ("upper_arm", "forearm", "hand", "martelo", "ombreira")) else "mC") for b in OSSOS}


def rot(eixo, g):
    a = np.radians(g)
    x, y, z = unit(np.asarray(eixo, float))
    c, s, C = np.cos(a), np.sin(a), 1 - np.cos(a)
    return np.array([[c + x * x * C, x * y * C - z * s, x * z * C + y * s], [y * x * C + z * s, c + y * y * C, y * z * C - x * s], [z * x * C - y * s, z * y * C + x * s, c + z * z * C]])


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
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


def slerp(A, B, t):
    a, b = quat(A), quat(B)
    if a @ b < 0:
        b = -b
    d = min(1, a @ b)
    if d > .9995:
        return dequat(unit(a + (b - a) * t))
    th = np.arccos(d)
    return dequat((np.sin((1 - t) * th) * a + np.sin(t * th) * b) / np.sin(th))


def quadro(d, n):
    """Base ortonormal com Y = d e Z o mais perto de n."""
    y = unit(d)
    x = unit(np.cross(n - y * (n @ y), y) * -1)
    x = unit(np.cross(y, n))
    return np.stack([x, y, np.cross(x, y)], 1)


# ---------------------------------------------------------------- pose padrão (Brom em guarda)
BASE = dict(hx=0, hy=-.05, hz=0, hp=4, hw=8, hr=0, sp=3, sw=3, sr=0, cp=5, cw=3, cr=0, kp=-6, kw=-10, kr=0,
            mx=.70, my=1.00, mz=.20, maz=14, mel=40, mrol=0,
            lx=-.70, ly=1.02, lz=.20, laz=20, lel=10, lw=0, ls=.30,
            dx=.06, dz=-.10, dw=18, dp=0, dy=0, ex=-.06, ez=.12, ew=-10, ep=0, ey=0,
            mB=0, mC=0, mK=0, chao=0, omb=0)
# Colosso: curvado, martelo apoiado no chão à direita, punho esquerdo baixo
COL = dict(BASE, hy=-.10, hp=12, sp=8, cp=12, kp=-22, hw=6, cw=4, kw=-8,
           mx=.72, my=.84, mz=.18, maz=22, mel=-14, lx=-.70, ly=.82, lz=.26, laz=15, lel=-5,
           dx=.05, dz=-.08, ex=-.05, ez=.12, mB=1, mC=1, mK=1)


def facilita(t, e):
    return {"s": t * t * (3 - 2 * t), "a": t ** 2.4, "d": 1 - (1 - t) ** 2.4, "l": t, "x": 1 - (1 - t) ** 4}[e]


def chaves(lista, base):
    """lista de (tempo, facilidade, {mudanças}); None volta para a base; mudanças acumulam."""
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


# ---------------------------------------------------------------- resolve a pose
def ossos2(a, b, c, alvo, polo):
    """IK de dois ossos: devolve cotovelo e ponta."""
    l1, l2 = np.linalg.norm(b - a), np.linalg.norm(c - b)
    d = alvo - a
    D = np.clip(np.linalg.norm(d), abs(l1 - l2) + .01, (l1 + l2) * .998)
    u = unit(d)
    x = (l1 * l1 - l2 * l2 + D * D) / (2 * D)
    h = np.sqrt(max(0, l1 * l1 - x * x))
    p = unit(polo - u * (polo @ u))
    return u * x + p * h, u * D


def resolver(p, erros):
    wB, wC = p["mB"], p["mC"]
    g = lambda b: wB if GRUPO[b] == "mB" else wC
    Q = {b: J[0][b] + (J[1][b] - J[0][b]) * g(b) for b in OSSOS}
    m = lambda a, b: a + (b - a) * wB
    c_ = lambda a, b: a + (b - a) * wC
    R, T = {}, {}
    R["Root"], T["Root"] = np.eye(3), v(0, 0, 0)
    sc = c_(1, 1.3)
    hip = Q["hips"] + v(p["hx"], p["hy"], p["hz"]) * sc
    # pés primeiro: sola no chão, tornozelo sai do giro da sola
    pes = {}
    for lado, k in (("R", "d"), ("L", "e")):
        b = "foot." + lado
        F = euler(p[k + "p"], p[k + "w"], 0)
        e = c_(1, 1.62)
        sola = [v(sx * .15 * e, -.17, z * e) for sx in (-1, 1) for z in (-.18, .36)]
        baixo = min((F @ s)[1] for s in sola)
        pes[lado] = (v(Q[b][0] + p[k + "x"] * sc, p[k + "y"] * sc - baixo, Q[b][2] + p[k + "z"] * sc), F)
    R["hips"] = euler(p["hp"], p["hw"], p["hr"])
    # quadril desce sozinho se a perna não alcança o pé
    for _ in range(12):
        falta = 0
        for lado in "RL":
            a = hip + R["hips"] @ (Q["thigh." + lado] - Q["hips"])
            L = np.linalg.norm(Q["shin." + lado] - Q["thigh." + lado]) + np.linalg.norm(Q["foot." + lado] - Q["shin." + lado])
            falta = max(falta, np.linalg.norm(pes[lado][0] - a) - L * .985)
        if falta <= 1e-4:
            break
        hip = hip - v(0, falta * 1.15, 0)
    T["hips"] = hip

    def filho(b, Rl):
        pai = JUNTAS[b][0]
        T[b] = T[pai] + R[pai] @ (Q[b] - Q[pai])
        R[b] = R[pai] @ Rl
    filho("spine", euler(p["sp"], p["sw"], p["sr"]))
    filho("chest", euler(p["cp"], p["cw"], p["cr"]))
    filho("head", euler(p["kp"], p["kw"], p["kr"]))
    for lado in "RL":
        a = hip + R["hips"] @ (Q["thigh." + lado] - Q["hips"])
        A, B, C = Q["thigh." + lado], Q["shin." + lado], Q["foot." + lado]
        s = 1 if lado == "R" else -1
        polo = R["hips"] @ v(.28 * s, 0, 1) + pes[lado][1] @ v(0, 0, .8)
        k, f = ossos2(A, B, C, pes[lado][0] - a, polo)  # vetores a partir do quadril
        k, f = ossos2(v(0, 0, 0), B - A, C - A, pes[lado][0] - a, polo)
        nf = unit(polo - unit(f) * (polo @ unit(f)))
        z0 = v(0, 0, 1)
        R["thigh." + lado] = quadro(k, nf) @ quadro(B - A, z0).T
        R["shin." + lado] = quadro(f - k, nf) @ quadro(C - B, z0).T
        R["foot." + lado] = pes[lado][1]
        T["thigh." + lado], T["shin." + lado], T["foot." + lado] = a, a + k, a + f
        erros["pe"] = max(erros.get("pe", 0), np.linalg.norm(a + f - pes[lado][0]))
    # martelo no espaço do corpo
    ex = v(m(1, 1.62), m(1, 1.24), m(1, 1.5))
    desl = v(p["hx"], p["hy"] * .8, p["hz"]) * sc
    alvo = v(p["mx"], p["my"], p["mz"]) * ex + desl
    az, el, ro = np.radians(p["maz"]), np.radians(p["mel"]), np.radians(p["mrol"])
    d = v(np.sin(az) * np.cos(el), np.sin(el), np.cos(az) * np.cos(el))
    e1 = v(-np.sin(az) * np.sin(el), np.cos(el), -np.cos(az) * np.sin(el))
    e2 = v(np.cos(az), 0, -np.sin(az))
    face = np.cos(ro) * e1 + np.sin(ro) * e2
    RM = np.stack([np.cross(face, d), face, d], 1)
    zc, ly, lx, lz = m(.985, 1.60), m(.375, .68), m(.215, .39), m(.225, .40)
    cantos = [RM @ v(sx * lx, sy * ly, zc + sz * lz) for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)] + [RM @ v(0, 0, -m(.58, 1.1))]
    baixo = alvo[1] + min(x[1] for x in cantos)
    alvo[1] -= baixo * p["chao"] if baixo > 0 else baixo
    fist = {"R": (alvo, d)}
    al = v(p["lx"], p["ly"], p["lz"]) * ex + desl
    a2, l2 = np.radians(p["laz"]), np.radians(p["lel"])
    dl = v(np.sin(a2) * np.cos(l2), np.sin(l2), np.cos(a2) * np.cos(l2))
    w = p["lw"]
    fist["L"] = (al + (alvo - d * p["ls"] * m(1, 1.7) - al) * w, unit(dl + (d - dl) * w))
    for lado in "RL":
        s = 1 if lado == "R" else -1
        U, F, H, M = (Q[x + lado] for x in ("upper_arm.", "forearm.", "hand.", "hand."))
        off = (Q["martelo"] - Q["hand.R"]) * v(s, 1, 1)
        base = T["chest"] + R["chest"] @ (U - Q["chest"]) + R["chest"] @ v(0, p["omb"] * m(1, 1.6), 0)
        cen, g_ = fist[lado]
        polo = R["chest"] @ v(.75 * s, -.55, -.55)
        cot = base + (cen - base) * .5 + polo * .1
        L = np.linalg.norm(F - U) + np.linalg.norm(H - F)
        for _ in range(8):
            up = cot - cen
            up = unit(up - g_ * (up @ g_))
            x = np.cross(up, g_)
            RH = np.stack([x, up, g_], 1)
            pul = cen - RH @ off
            if lado == "R" or p["lw"] > .5 or True:
                exc = np.linalg.norm(pul - base) - L * .985
                if exc > 0:
                    lim = m(.26, .42)
                    ja = np.linalg.norm(base - (T["chest"] + R["chest"] @ (U - Q["chest"])))
                    base = base + unit(pul - base) * min(exc, max(0, lim - ja))
            k, f = ossos2(v(0, 0, 0), F - U, H - F + F - U, pul - base, polo)
            cot = base + k
        n1 = np.cross(k, f - k)
        z1 = -unit(polo - unit(f) * (polo @ unit(f)))     # lado de dentro do cotovelo
        R["upper_arm." + lado] = quadro(k, z1) @ quadro(F - U, v(0, 0, 1)).T
        R["forearm." + lado] = quadro(f - k, z1) @ quadro(H - F, v(0, 0, 1)).T
        R["hand." + lado] = RH
        T["upper_arm." + lado], T["forearm." + lado], T["hand." + lado] = base, cot, base + f
        T["ombreira." + lado] = base
        # ombreira acompanha meio braço e nunca vira de ponta-cabeça
        R["ombreira." + lado] = slerp(R["chest"], R["upper_arm." + lado], .38)
        er = np.linalg.norm(base + f - pul)
        if p["lw"] > .9 or lado == "R":
            erros["mao" + lado] = max(erros.get("mao" + lado, 0), er)
    # martelo preso no punho direito (osso filho da mão): nunca flutua
    T["martelo"] = T["hand.R"] + R["hand.R"] @ (Q["martelo"] - Q["hand.R"])
    R["martelo"] = RM
    return Q, R, T


def mola(alvos, dt, freq, amort, ciclo):
    """Atraso de tecido e barba: segue o alvo com inércia. Clipe em ciclo roda duas vezes."""
    y, vel = alvos[0].copy(), np.zeros_like(alvos[0])
    w = 2 * np.pi * freq
    for volta in range(3 if ciclo else 1):
        out = []
        for a in alvos:
            for _ in range(4):
                h = dt / 4
                vel += (w * w * (a - y) - 2 * amort * w * vel) * h
                y = y + vel * h
            out.append(y.copy())
    return np.array(out)


def assar(poses, ciclo=False):
    n, dt = len(poses), 1 / FPS
    erros = {}
    S = [resolver(p, erros) for p in poses]
    # ---- barba: cai na vertical e atrasa atrás da cabeça
    cab = np.array([T["head"] for _, _, T in S])
    ac = np.zeros((n, 3))
    if n > 3:
        vel = np.gradient(np.concatenate([cab[-3:-1], cab, cab[1:3]]) if ciclo else cab, dt, axis=0)
        a = np.gradient(vel, dt, axis=0)
        ac = a[2:-2] if ciclo else a
    alvo = []
    for i, (_, R, _) in enumerate(S):
        f = R["head"] @ v(0, 0, 1)
        inc = np.degrees(np.arcsin(np.clip(-f[1], -1, 1)))
        loc = R["head"].T @ np.clip(ac[i], -40, 40)
        alvo.append(v(np.clip(-inc * .75 + loc[2] * .55, -55, 30), np.clip(-loc[0] * .5, -18, 18)))
    barba = np.clip(mola(np.array(alvo), dt, 2.6, .38, ciclo), (-70, -25), (22, 25))
    # ---- saiote: abre o quanto a coxa pede, com atraso na volta
    saia = np.zeros((n, len(SAIAS)))
    for i, (Q, R, T) in enumerate(S):
        w = poses[i]["mC"]
        raio = .20 + .12 * w
        segs = [(T["thigh." + l], T["shin." + l]) for l in "RL"]
        for k, (b, ang) in enumerate(SAIAS.items()):
            a = np.radians(ang)
            fora = v(np.sin(a), 0, np.cos(a))
            eixo = np.cross(v(0, 1, 0), fora)
            o = T["hips"] + R["hips"] @ (Q[b] - Q["hips"])
            comp = (.44 + .10 * w)
            for g in range(-6, 112, 6):
                D = R["hips"] @ rot(eixo, -g if False else g * -1)
                ok = True
                for fr in (.55, .8, 1.0):
                    x = o + D @ (v(0, -comp * fr, 0) + fora * .10 * fr)
                    for A, B in segs:
                        t = np.clip((x - A) @ (B - A) / ((B - A) @ (B - A)), 0, 1.0)
                        if np.linalg.norm(x - A - t * (B - A)) < raio:
                            ok = False
                if ok:
                    break
            saia[i, k] = max(0, g)
    q = mola(saia, dt, 4.0, .55, ciclo)
    saia = np.maximum(q, saia * .9)
    ker = np.array([.25, .5, .25])
    for _ in range(2):
        ext = np.concatenate([saia[-2:-1], saia, saia[1:2]]) if ciclo else np.concatenate([saia[:1], saia, saia[-1:]])
        saia = sum(ker[j] * ext[j:j + n] for j in range(3))
    # ---- grava local
    out = {b: (np.zeros((n, 3)), np.zeros((n, 4))) for b in OSSOS}
    for i, (Q, R, T) in enumerate(S):
        for l in "CLR":
            for j in (1, 2):
                b = "beard%s_%d" % (l, j)
                pai = JUNTAS[b][0]
                T[b] = T[pai] + R[pai] @ (Q[b] - Q[pai])
                R[b] = R[pai] @ rot((1, 0, 0), barba[i, 0] * (.55, .45)[j - 1]) @ rot((0, 0, 1), barba[i, 1] * (.55, .45)[j - 1])
        for k, (b, ang) in enumerate(SAIAS.items()):
            a = np.radians(ang)
            T[b] = T["hips"] + R["hips"] @ (Q[b] - Q["hips"])
            R[b] = R["hips"] @ rot(np.cross(v(0, 1, 0), v(np.sin(a), 0, np.cos(a))), -saia[i, k])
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
    mor = np.array([[p["mC"], p["mB"], p["mK"]] for p in poses])
    return np.arange(n) / FPS, out, mor, erros, S


# ================================================================ CLIPES
def respirar(base, dur, forte):
    """Parado em guarda: peso troca de perna, peito enche devagar, martelo pesa."""
    ps = []
    n = round(dur * FPS)
    for i in range(n + 1):
        a = 2 * np.pi * i / n
        s, c = np.sin(a), np.cos(a)
        p = dict(base)
        p["hy"] += -.014 * forte * (1 - np.cos(a - .5)) / 2
        p["hx"] += .022 * forte * np.sin(a)
        p["hr"] += 1.2 * s
        p["cp"] += -2.4 * forte * np.sin(a - .3)
        p["sp"] += -1.0 * forte * np.sin(a - .1)
        p["cr"] += -1.4 * s
        p["omb"] += .012 * forte * (np.sin(a - .4) + 1)
        p["kp"] += 1.8 * np.sin(a - .9)
        p["kw"] += 3 * np.sin(a + .6)
        p["my"] += .016 * forte * np.sin(a - .8)
        p["mel"] += 2.2 * np.sin(a - 1.2) * (1 if base["mel"] > 0 else .0)
        p["ly"] += .016 * forte * np.sin(a - .7)
        ps.append(p)
    return ps


def corrida(base, T, passada, apoio, alt, extra):
    """Corrida pesada: pé plantado no apoio, quadril afunda ao receber o peso."""
    n = round(T * FPS)
    ps = []
    for i in range(n + 1):
        f = (i / n) % 1.0
        p = dict(base)
        for k, fase in (("d", 0.0), ("e", .5)):
            u = (f + fase) % 1.0
            if u < apoio:
                t = u / apoio
                z, y = passada * (1 - 2 * t), 0
                pit = -16 * max(0, 1 - t / .22) + 34 * max(0, (t - .62) / .38) ** 1.5
            else:
                t = (u - apoio) / (1 - apoio)
                z = -passada + 2 * passada * (t * t * (3 - 2 * t))
                y = alt * np.sin(np.pi * t) ** 1.1 * (1.15 - .4 * t)
                pit = 34 + 34 * np.sin(np.pi * min(1, t * 1.6)) if t < .5 else 34 * (1 - (t - .5) * 2) * 1.0 - 16 * (t - .5) * 2
                if t < .5:
                    pit = 34 + 30 * np.sin(np.pi * t)
                else:
                    pit = 64 + (-16 - 64) * ((t - .5) * 2) ** .9
            p[k + "z"], p[k + "y"], p[k + "p"] = z, y, pit
            p[k + "w"] = 8 if k == "d" else -8
            p[k + "x"] = -.09 if k == "d" else .09
        a = 2 * np.pi * f
        # contato em f=0 e .5: ponto mais baixo logo depois
        p["hy"] += extra["quique"] * (np.cos(2 * a - 2 * np.pi * .22) * -1)
        p["hw"] = -extra["gira"] * np.cos(a)
        p["hr"] = extra["tomba"] * np.sin(a + .5)
        p["sw"], p["cw"] = extra["gira"] * .5 * np.cos(a), extra["gira"] * 1.3 * np.cos(a)
        p["cr"] = -extra["tomba"] * .8 * np.sin(a + .5)
        p["hx"] = -.03 * np.sin(a + .5) * -1
        p["kw"], p["kr"] = -extra["gira"] * .8 * np.cos(a), 0
        p["kp"] += 3 * np.cos(2 * a - 1.9)
        p["omb"] = extra["quique"] * .35 * np.cos(2 * a - 2.4)
        # braço livre balança ao contrário da perna do mesmo lado
        s = np.cos(a - .25)
        p["lz"] = .12 + extra["braco"] * s
        p["ly"] += .10 * abs(s) + (.10 if s > 0 else 0) * s
        p["lel"] = 20 + 40 * s
        p["mz"] += -extra["martelo"] * np.cos(a - .35)
        p["my"] += extra["quique"] * .9 * np.cos(2 * a - 2.6)
        p["mel"] += extra["mel"] * np.cos(2 * a - 3.0)
        p["maz"] += -extra["mel"] * .7 * np.cos(a - .6)
        ps.append(p)
    return ps


def serie(lista, base, dur=None):
    K = chaves(lista, base)
    n = round((dur or K[-1][0]) * FPS)
    return [amostrar(K, i / FPS) for i in range(n + 1)]


def tremer(ps, t0, t1, amp, canais=("hx", "cp", "kw", "my"), freq=13):
    for i, p in enumerate(ps):
        t = i / FPS
        if t0 <= t <= t1:
            k = amp * (1 - (t - t0) / (t1 - t0)) * (1 if (i % 2) else -1)
            for c in canais:
                p[c] += k * (.012 if c in ("hx", "my") else 1.6)
    return ps


DUAS = dict(lw=1, ls=.31)
# ---- básico 1: varrida horizontal, tronco inteiro gira antes do martelo
ATK1 = [(0, "s", {}),
        (.16, "s", dict(DUAS, hw=22, sw=10, cw=20, kw=-34, hy=-.10, hx=.05, mx=.60, my=1.18, mz=.02, maz=78, mel=22, mrol=60)),
        (.34, "d", dict(hw=34, sw=16, cw=28, kw=-52, hp=2, cr=-6, hy=-.15, hx=.09, hz=-.06, mx=.58, my=1.32, mz=-.20, maz=128, mel=30, mrol=90, omb=.03)),
        (.38, "s", dict(hw=30, hx=.05)),
        (.42, "a", dict(hw=12, sw=5, cw=14, kw=-20, mx=.56, my=1.16, mz=.30, maz=62, mel=8, hz=.03, omb=0)),
        (.46, "l", dict(hw=-10, sw=-6, cw=-10, kw=14, hp=10, cp=10, hx=-.04, hz=.10, hy=-.17, mx=.22, my=1.04, mz=.60, maz=4, mel=-5, ez=.24, ew=-14)),
        (.54, "l", dict(hw=-28, sw=-14, cw=-26, kw=44, hx=-.09, mx=-.16, my=1.10, mz=.56, maz=-72, mel=2)),
        (.68, "d", dict(hw=-36, sw=-17, cw=-32, kw=58, cr=5, mx=-.30, my=1.20, mz=.42, maz=-112, mel=12, hy=-.14)),
        (.84, "s", dict(hw=-33, cw=-28, mx=-.28, my=1.14, maz=-106, mel=4, hy=-.17)),
        (1.06, "s", dict(hw=-6, sw=-2, cw=-4, kw=6, hx=0, lw=.4, mx=.30, my=1.02, mz=.46, maz=-20, mel=22, mrol=40, hy=-.12, ez=.18)),
        (1.30, "s", None)]
# ---- básico 2: martelada por cima, pesada, crava no chão e custa a sair
ATK2 = [(0, "s", {}),
        (.18, "s", dict(DUAS, hy=-.16, hp=8, mx=.24, my=1.14, mz=.42, maz=2, mel=62, hw=0, sw=0, cw=0, kw=0)),
        (.40, "d", dict(hy=.01, hp=-8, sp=-8, cp=-14, kp=8, mx=.16, my=2.02, mz=.10, maz=4, mel=128, omb=.10, ez=.05, hz=-.07, dp=0)),
        (.47, "s", dict(mel=136, cp=-16, my=2.05, hy=.02)),
        (.53, "a", dict(hp=8, sp=4, cp=4, kp=-6, mx=.13, my=2.0, mz=.42, mel=62, hz=.06, hy=-.06, omb=.06, ez=.30, ey=.05)),
        (.58, "l", dict(hp=24, sp=14, cp=18, kp=-34, mx=.10, my=.84, mz=.66, mel=-27, hz=.18, hy=-.30, omb=-.03, ez=.40, ey=0, chao=1, dp=22)),
        (.64, "d", dict(hy=-.34, cp=22, kp=-38)),
        (.71, "s", dict(hy=-.31, cp=17, omb=.01)),
        (.95, "s", dict(hy=-.32, cp=19, omb=0)),
        (1.14, "s", dict(hp=14, sp=6, cp=6, kp=-16, hy=-.20, hz=.08, my=.98, mz=.52, mx=.24, mel=4, chao=0, dp=6)),
        (1.50, "s", None)]
# ---- Q Terremoto: planta os dois pés, ergue o martelo na vertical e crava
Q_ = [(0, "s", {}),
      (.14, "s", dict(DUAS, hy=-.22, hp=16, cp=14, kp=-12, hw=0, sw=0, cw=0, kw=0, mx=.24, my=.94, mz=.46, maz=2, mel=30, dx=.14, ex=-.14, dz=-.02, ez=.02, dw=26, ew=-26)),
      (.40, "d", dict(hy=.05, hp=-7, sp=-9, cp=-13, kp=-2, mx=.10, my=2.18, mz=.20, mel=104, omb=.13, dp=14, ep=14)),
      (.50, "s", dict(hy=.06, mel=112, cp=-15, my=2.20, omb=.14)),
      (.57, "a", dict(hy=-.04, hp=10, sp=6, cp=6, my=1.92, mz=.44, mel=48, omb=.08, dp=4, ep=4)),
      (.62, "l", dict(hy=-.42, hp=30, sp=16, cp=20, kp=-42, mx=.08, my=.82, mz=.60, mel=-36, omb=-.05, chao=1, dp=0, ep=0, hz=-.02)),
      (.68, "d", dict(hy=-.46, cp=25, kp=-46)),
      (.78, "s", dict(hy=-.42, cp=18)),
      (1.10, "s", dict(hy=-.44, cp=20, kp=-40)),
      (1.32, "s", dict(hy=-.24, hp=14, sp=6, cp=6, kp=-18, mx=.24, my=.98, mz=.50, mel=2, omb=0, chao=0)),
      (1.72, "s", None)]
# ---- E Rugido: fecha o corpo num instante e abre peito, braços e martelo
RUG = [(0, "s", dict(hy=-.16, hp=16, cp=20, kp=18, lx=-.40, ly=1.12, lz=.42, mx=.46, my=1.10, mz=.42, mel=66, maz=-10, omb=.04)),
       (.10, "s", dict(hy=-.18, cp=24, kp=22)),
       (.24, "x", dict(hy=-.10, hp=-5, sp=-9, cp=-20, kp=-22, hw=0, sw=0, cw=0, kw=0, lx=-1.02, ly=1.40, lz=.16, laz=-40, lel=50, mx=1.00, my=1.46, mz=.16, maz=40, mel=70, omb=.09, dx=.14, ex=-.14)),
       (.62, "s", dict(cp=-22, kp=-26, omb=.10, hy=-.12, lx=-1.05, ly=1.36)),
       (.88, "s", dict(cp=-16, kp=-16, omb=.07)),
       (1.30, "s", None)]
# ---- Shift Avalanche: mergulha atrás da ombreira esquerda, martelo arrasta atrás
DASH = [(0, "s", dict(hy=-.20, hp=16, cp=14, hw=14, lx=-.34, ly=1.28, lz=.40, lel=60, mx=.72, my=1.0, mz=-.10, maz=70, mel=10)),
        (.10, "d", dict(hy=-.24, hp=30, sp=12, cp=16, kp=-40, hw=34, sw=8, cw=16, kw=-46, hz=.12, lx=-.28, ly=1.30, lz=.52, laz=60, lel=70, mx=.68, my=1.02, mz=-.34, maz=158, mel=-4, dz=-.46, dp=46, dy=.0, ez=.40, ep=-8, omb=.05)),
        (.26, "l", dict(hy=-.22, hz=.15, dz=-.40, dp=58, dy=.16, ez=.10, ep=0)),
        (.40, "l", dict(hy=-.26, dz=.26, dy=.10, dp=-8, ez=-.34, ep=34, hz=.10)),
        (.54, "d", dict(hy=-.30, hp=22, cp=10, kp=-28, dz=.34, dy=0, dp=0, ez=-.28, ep=20, mz=-.16, maz=110))]
# ---- dano: o tranco dobra o tronco, os pés não saem do chão
HURT = [(0, "s", {}),
        (.07, "x", dict(hz=-.10, hy=-.10, hp=-6, sp=-8, cp=-16, kp=20, cw=16, kw=10, omb=.06, lx=-.80, ly=1.16, lz=.10, my=1.10, mel=56)),
        (.17, "s", dict(hz=-.07, hy=-.15, cp=14, kp=10, cw=8, omb=0, my=.94, mel=30)),
        (.44, "s", None)]
# ---- morte: joelhos, um instante de resistência no cabo, desaba de frente
DIE = [(0, "s", {}),
       (.14, "x", dict(hz=-.14, hy=-.08, hp=-9, cp=-18, kp=-12, lx=-.86, ly=1.30, lz=.05, my=1.10, mel=60)),
       (.48, "a", dict(hy=-.54, hz=-.02, hp=10, sp=8, cp=14, kp=16, hw=0, cw=0, kw=0, sw=0, lx=-.50, ly=1.30, lz=.40, mx=.44, my=1.05, mz=.52, maz=10, mel=-50, chao=1, dz=-.52, dp=62, ez=-.46, ep=62)),
       (.56, "d", dict(hy=-.50, cp=18)),
       (.86, "s", dict(hy=-.52, hp=14, cp=22, kp=26, cw=-6)),
       (1.18, "a", dict(hy=-.70, hz=.16, hp=76, sp=6, cp=2, kp=-12, kw=32, cw=0, lx=-.78, ly=.98, lz=.84, lel=5, laz=30, mx=.80, my=.72, mz=.86, maz=34, mel=-2, mrol=90, chao=1, dz=-.62, dp=78, ez=-.60, ep=78, omb=0)),
       (1.25, "d", dict(hy=-.66, hp=74)),
       (1.36, "s", dict(hy=-.70, hp=77)),
       (1.80, "s", dict(cp=3))]
STUN = dict(hy=-.18, hp=12, sp=8, cp=14, kp=18, mx=.62, my=1.0, mz=.40, maz=20, mel=-42, chao=1, lx=-.62, ly=.96, lz=.34, dx=.10, ex=-.12)

# ================= Colosso: chaves próprias, mais baixo, mais lento, martelo arrasta
cDUAS = dict(lw=1, ls=.34)
cATK1 = [(0, "s", {}),
         (.20, "s", dict(cDUAS, hw=24, sw=12, cw=18, kw=-36, hy=-.16, hx=.07, mx=.54, my=1.02, mz=-.02, maz=86, mel=8, mrol=70)),
         (.42, "d", dict(hw=38, sw=18, cw=26, kw=-56, cr=-8, hy=-.22, hx=.12, hz=-.08, mx=.52, my=1.20, mz=-.24, maz=134, mel=24, mrol=90, omb=.05)),
         (.47, "s", dict(hw=34, hx=.08)),
         (.52, "a", dict(hw=12, sw=6, cw=12, kw=-18, mx=.50, my=1.04, mz=.30, maz=64, mel=4, hz=.04, omb=0)),
         (.56, "l", dict(hw=-12, sw=-7, cw=-10, kw=14, hp=16, cp=16, hx=-.05, hz=.12, hy=-.24, mx=.18, my=.96, mz=.58, maz=2, mel=-8, ez=.26)),
         (.66, "l", dict(hw=-30, sw=-16, cw=-26, kw=46, hx=-.11, mx=-.18, my=1.0, mz=.52, maz=-76, mel=0)),
         (.82, "d", dict(hw=-40, sw=-20, cw=-32, kw=62, cr=6, mx=-.30, my=1.10, mz=.36, maz=-120, mel=10, hy=-.20)),
         (1.04, "s", dict(hw=-37, mx=-.28, my=1.0, maz=-112, mel=-2, hy=-.25)),
         (1.30, "s", dict(hw=-6, sw=-2, cw=-4, kw=4, hx=0, mx=.36, my=.88, mz=.42, maz=-14, mel=-4, mrol=30, hy=-.18)),
         (1.62, "s", None)]
cATK2 = [(0, "s", {}),
         (.22, "s", dict(cDUAS, hy=-.24, mx=.34, my=1.0, mz=.34, maz=6, mel=48, hw=0, sw=0, cw=0, kw=0)),
         (.48, "d", dict(hy=.02, hp=-4, sp=-7, cp=-10, kp=-8, mx=.14, my=1.98, mz=.14, maz=3, mel=126, omb=.12, hz=-.08)),
         (.56, "s", dict(mel=136, cp=-13, my=2.02, hy=.03)),
         (.63, "a", dict(hp=10, sp=6, cp=8, kp=-16, mx=.12, my=1.94, mz=.44, mel=58, hz=.06, hy=-.08, omb=.06, ez=.30, ey=.07)),
         (.68, "l", dict(hp=30, sp=16, cp=22, kp=-50, mx=.09, my=.80, mz=.64, mel=-24, hz=.20, hy=-.38, omb=-.04, ez=.42, ey=0, chao=1, dp=22)),
         (.75, "d", dict(hy=-.43, cp=27)),
         (.85, "s", dict(hy=-.38, cp=20)),
         (1.18, "s", dict(hy=-.40, cp=23)),
         (1.42, "s", dict(hp=18, sp=9, cp=12, kp=-26, hy=-.26, hz=.08, my=.92, mz=.48, mx=.30, mel=-6, chao=0, dp=6)),
         (1.86, "s", None)]
cQ = [(0, "s", {}),
      (.16, "s", dict(cDUAS, hy=-.28, hp=20, cp=18, kp=-24, hw=0, sw=0, cw=0, kw=0, mx=.22, my=.88, mz=.44, maz=2, mel=26, dx=.12, ex=-.12, dz=0, ez=.02, dw=26, ew=-26)),
      (.46, "d", dict(hy=.05, hp=-5, sp=-9, cp=-12, kp=-10, mx=.09, my=2.12, mz=.22, mel=102, omb=.15, dp=10, ep=10)),
      (.58, "s", dict(hy=.06, mel=112, cp=-15, my=2.15)),
      (.66, "a", dict(hy=-.06, hp=12, sp=8, cp=8, my=1.86, mz=.44, mel=46, omb=.08, dp=2, ep=2)),
      (.71, "l", dict(hy=-.48, hp=34, sp=18, cp=24, kp=-56, mx=.07, my=.80, mz=.58, mel=-34, omb=-.06, chao=1, dp=0, ep=0)),
      (.78, "d", dict(hy=-.53, cp=29)),
      (.90, "s", dict(hy=-.47, cp=21)),
      (1.30, "s", dict(hy=-.50, cp=24)),
      (1.56, "s", dict(hy=-.28, hp=18, sp=9, cp=12, kp=-28, mx=.28, my=.92, mz=.46, mel=-6, omb=0, chao=0)),
      (2.0, "s", None)]
cRUG = [(0, "s", dict(hy=-.26, hp=22, cp=26, kp=6, lx=-.40, ly=.96, lz=.44, mx=.46, my=.98, mz=.40, mel=40, maz=0, omb=.04)),
        (.12, "s", dict(hy=-.28, cp=30)),
        (.30, "x", dict(hy=-.12, hp=0, sp=-8, cp=-16, kp=-28, hw=0, sw=0, cw=0, kw=0, lx=-.98, ly=1.34, lz=.18, laz=-40, lel=48, mx=.96, my=1.36, mz=.18, maz=42, mel=62, omb=.12, dx=.12, ex=-.12)),
        (.80, "s", dict(cp=-19, kp=-32, omb=.14, hy=-.15)),
        (1.10, "s", dict(cp=-12, kp=-24, omb=.09)),
        (1.60, "s", None)]
cDASH = [(t, e, dict(d, **({"hp": d["hp"] + 4} if "hp" in d else {}))) for t, e, d in DASH]
cHURT = [(0, "s", {}),
         (.09, "x", dict(hz=-.07, hy=-.14, hp=6, sp=0, cp=-2, kp=-6, cw=12, omb=.05, lx=-.78, ly=.96)),
         (.22, "s", dict(hz=-.05, hy=-.18, cp=20, kp=-14, cw=6, omb=0)),
         (.54, "s", None)]
cSTUN = dict(hy=-.26, hp=16, sp=10, cp=18, kp=0, mx=.62, my=.90, mz=.38, maz=20, mel=-38, chao=1, lx=-.60, ly=.70, lz=.44, dx=.08, ex=-.10)

# ---- R: transformação. Encolhe, salta, braços estouram, corpo alcança, crista rompe na queda
ULT = [(0, "s", {}),
       (.18, "s", dict(hy=-.34, hp=26, sp=14, cp=26, kp=26, hw=0, sw=0, cw=0, kw=0, lx=-.34, ly=1.06, lz=.42, lel=70, mx=.42, my=.98, mz=.40, maz=-6, mel=58, omb=-.03, dx=.12, ex=-.12, dz=0, ez=.02, mB=.05)),
       (.27, "a", dict(hy=-.10, hp=8, sp=0, cp=0, kp=-10, dp=30, ep=30, mB=.22, mC=.05, lx=-.66, ly=1.30, lz=.36, mx=.66, my=1.36, mz=.36, mel=80)),
       (.40, "d", dict(hy=.62, hp=-10, sp=-10, cp=-16, kp=-20, dy=.62, ey=.70, dz=-.24, ez=-.12, dp=46, ep=40, lx=-.80, ly=1.86, lz=.10, laz=-20, lel=80, mx=.40, my=1.96, mz=.10, maz=2, mel=112, omb=.10, mB=.85, mC=.35, mK=.05)),
       (.50, "s", dict(hy=.68, dy=.66, ey=.72, mB=1.10, mC=.72, mK=.25, lx=-.40, ly=2.0, lz=.12, mel=122, lw=.6, ls=.34)),
       (.57, "a", dict(hy=.22, hp=8, sp=4, cp=6, dy=.24, ey=.24, dz=-.04, ez=.06, dp=6, ep=6, mx=.12, my=1.84, mz=.42, mel=52, mB=1.04, mC=.92, mK=.55, lw=1)),
       (.62, "l", dict(hy=-.50, hp=34, sp=18, cp=24, kp=-54, dy=0, ey=0, dp=0, ep=0, mx=.08, my=.80, mz=.58, mel=-32, omb=-.06, chao=1, mB=1, mC=1.0, mK=1.15)),
       (.70, "d", dict(hy=-.55, cp=30, mC=1.03, mK=1.0)),
       (.84, "s", dict(hy=-.49, cp=22, mC=1.0)),
       (1.02, "s", dict(hy=-.50, cp=25)),
       (1.30, "s", dict(hy=-.12, hp=-2, sp=-8, cp=-16, kp=-28, lw=0, chao=0, lx=-.98, ly=1.30, lz=.20, laz=-35, lel=45, mx=.94, my=1.24, mz=.22, maz=40, mel=54, omb=.13, mK=1.10)),
       (1.62, "s", dict(cp=-18, kp=-31, hy=-.14, omb=.14, mK=1.0)),
       (2.10, "s", dict(COL))]
# ---- fim do R: a brasa apaga, ele ajoelha no cabo e o corpo murcha em camadas
VOLTA = [(0, "s", {}),
         (.16, "s", dict(hy=-.22, hp=16, cp=24, kp=4, mK=.72, hw=0, sw=0, cw=0, kw=0, mx=.52, my=.96, mz=.44, maz=10, mel=-30, chao=1)),
         (.40, "s", dict(hy=-.36, hp=20, sp=12, cp=26, kp=14, mK=.10, mB=.62, mC=.86, lx=-.44, ly=.96, lz=.44)),
         (.62, "s", dict(hy=-.38, mK=0, mB=.05, mC=.34, kp=20)),
         (.76, "d", dict(hy=-.34, mB=-.05, mC=-.02, cp=20)),
         (.90, "s", dict(hy=-.28, mB=0, mC=0, kp=10)),
         (1.30, "s", dict(BASE))]


def todos():
    C = {}
    P = {
        "idle": (respirar(BASE, 2.8, 1.0), True),
        "run": (corrida(dict(BASE, hp=12, sp=5, cp=8, kp=-22, hy=-.15, mx=.72, my=1.02, mz=.12, maz=20, mel=44, ly=1.02), .60, .46, .34, .26,
                        dict(quique=.035, gira=13, tomba=4, braco=.30, martelo=.07, mel=7)), True),
        "dash": (serie(DASH, BASE), False), "attack": (serie(ATK1, BASE), False), "attack2": (tremer(serie(ATK2, BASE), .58, .80, 1.0), False),
        "q_terremoto": (tremer(serie(Q_, BASE), .62, .95, 1.4), False), "rugido": (tremer(serie(RUG, BASE), .24, .90, 1.1, ("kw", "cp", "hx")), False),
        "ult_colosso": (tremer(serie(ULT, BASE), .62, .95, 1.6), False), "hurt": (serie(HURT, BASE), False), "die": (serie(DIE, BASE), False),
        "colosso_idle": (respirar(COL, 3.4, 1.7), True),
        "colosso_run": (corrida(dict(COL, hp=20, sp=8, cp=12, kp=-34, hy=-.17, mx=.74, my=.92, mz=-.06, maz=140, mel=-4, ly=.86), .70, .50, .34, .22,
                                dict(quique=.05, gira=15, tomba=6, braco=.34, martelo=.09, mel=6)), True),
        "colosso_dash": (serie(cDASH, COL), False), "colosso_attack": (serie(cATK1, COL), False), "colosso_attack2": (tremer(serie(cATK2, COL), .68, .95, 1.4), False),
        "colosso_q_terremoto": (tremer(serie(cQ, COL), .71, 1.1, 1.8), False), "colosso_rugido": (tremer(serie(cRUG, COL), .30, 1.1, 1.4, ("kw", "cp", "hx")), False),
        "colosso_hurt": (serie(cHURT, COL), False), "colosso_volta": (tremer(serie(VOLTA, COL), .10, .60, 1.0, ("hx", "kw", "cp")), False),
    }
    for nome, b, st, dur in (("stun", BASE, STUN, 1.6), ("colosso_stun", COL, cSTUN, 2.0)):
        ps = []
        n = round(dur * FPS)
        for i in range(n + 1):
            a = 2 * np.pi * i / n
            p = dict(b, **st)
            p["hx"] += .05 * np.sin(a)
            p["hr"] += 4 * np.sin(a)
            p["cr"] += 5 * np.sin(a - .5)
            p["kr"] += 14 * np.sin(a - 1.0)
            p["kw"] += 10 * np.cos(a - .8)
            p["kp"] += 5 * np.sin(2 * a)
            p["lz"] += .05 * np.sin(a - .9)
            ps.append(p)
        P[nome] = (ps, True)
    # morte do Colosso: murcha enquanto cai de joelhos e desaba já como Brom
    cd = [(0, "s", {}), (.14, "x", dict(hz=-.12, hy=-.12, hp=0, cp=-8, kp=-20, mK=.9))]
    for t, e, d in DIE[2:]:
        d = dict(d)
        w = np.clip(1 - (t - .14) / .72, 0, 1)
        d.update(mK=float(max(0, w * 1.6 - .6)), mB=float(w), mC=float(w))
        cd.append((t + .10, e, d))
    P["colosso_die"] = (serie(cd, COL), False)
    for nome, (ps, ciclo) in P.items():
        t, o, mor, er, S = assar(ps, ciclo)
        ruins = {k: round(float(x), 3) for k, x in er.items() if x > .02}
        print("%-20s %.2fs %s" % (nome, t[-1], ruins or "mãos e pés no alvo"))
        C[nome] = (t, o, mor)
    return C
