"""Animação do Valeron: poses-chave por clipe, IK de mãos e pés, capa e saia com física gravada.
Fantasia: duelista imperial. Postura ereta, golpe limpo de quadril, espada longa que nunca gira na mão.
Onde mudar: as listas de chaves em CLIPES. Ângulos em graus, posições em metros.

Chaves de pose
  hx hy hz        quadril (desvio em metros)      hp hw hr   quadril: inclina, gira (+ = para a direita dele), tomba
  sp sw sr / cp cw cr   coluna e peito            kp kw kr   cabeça, em relação ao mundo (olhar)
  ma mr my        mão da espada: ângulo em volta do corpo (0 = frente, + = direita), raio, altura
  maz mel         para onde a lâmina aponta: azimute e elevação (pode passar de 90 para ir para trás)
  la lr ly laz lel   o mesmo para a mão esquerda livre
  lw ls           mão esquerda presa na espada (0 a 1) e a que distância atrás do punho (negativo = na lâmina)
  dx dy dz dp dw / ex ey ez ep ew   pé direito e esquerdo: desvio, altura, ponta para baixo (+), giro
  crava           1 = ponta da lâmina enterrada `fundo` metros no chão
  om / oe         ombro direito / esquerdo sobe
"""
import numpy as np
from scipy.interpolate import PchipInterpolator
from modelo import JUNTAS, OSSOS, J, SAIAS, COMP_SAIA, COLS, ELOS, PONTA_CAPA, osso_capa, LAMINA

FPS = 60
v = lambda *a: np.array(a, float)
unit = lambda a: a / max(1e-9, np.linalg.norm(a))
PONTA = LAMINA[-1][0]


# ---------------------------------------------------------------- contas de rotação
def rot(eixo, g):
    a = np.radians(g)
    x, y, z = unit(np.asarray(eixo, float))
    c, s, C = np.cos(a), np.sin(a), 1 - np.cos(a)
    return np.array([[c + x * x * C, x * y * C - z * s, x * z * C + y * s], [y * x * C + z * s, c + y * y * C, y * z * C - x * s], [z * x * C - y * s, z * y * C + x * s, c + z * z * C]])


def euler(p, w, r):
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
    b = -b if a @ b < 0 else b
    d = min(1, a @ b)
    if d > .9995:
        return dequat(unit(a + (b - a) * t))
    th = np.arccos(d)
    return dequat((np.sin((1 - t) * th) * a + np.sin(t * th) * b) / np.sin(th))


def quadro(d, n):
    """Base com Y = d e Z o mais perto de n."""
    y = unit(d)
    x = unit(np.cross(y, n))
    return np.stack([x, y, np.cross(x, y)], 1)


def direcao(az, el):
    a, e = np.radians(az), np.radians(el)
    return v(np.sin(a) * np.cos(e), np.sin(e), np.cos(a) * np.cos(e))


def ossos2(l1, l2, d, polo):
    """IK de dois ossos a partir da origem: devolve o meio e a ponta."""
    D = np.clip(np.linalg.norm(d), abs(l1 - l2) + .01, (l1 + l2) * .998)
    u = unit(d)
    x = (l1 * l1 - l2 * l2 + D * D) / (2 * D)
    p = unit(polo - u * (polo @ u))
    return u * x + p * np.sqrt(max(0, l1 * l1 - x * x)), u * D


# ---------------------------------------------------------------- guarda de repouso
BASE = dict(hx=0, hy=-.065, hz=0, hp=5, hw=24, hr=0, sp=3, sw=2, sr=0, cp=4, cw=2, cr=0, kp=2, kw=2, kr=0,
            ma=54, mr=.56, my=1.02, maz=30, mel=-14, la=-68, lr=.47, ly=1.00, laz=-10, lel=18, lw=0, ls=.135,
            dx=.05, dy=0, dz=-.20, dp=0, dw=48, ex=-.02, ey=0, ez=.17, ep=0, ew=4, crava=0, fundo=.10, om=0, oe=0, cot=0, cote=0)


def serie(lista, base=BASE, dur=None):
    """lista de (tempo, {mudanças}); None volta para a guarda; mudanças acumulam. Curva sem passar do ponto (pchip)."""
    T, K, ant = [], [], dict(base)
    for t, d in lista:
        ant = dict(BASE) if d is None else {**ant, **d}
        T.append(t)
        K.append(ant)
    ch = list(BASE)
    f = PchipInterpolator(T, np.array([[k[c] for c in ch] for k in K]))
    n = round((dur or T[-1]) * FPS)
    return [dict(zip(ch, f(min(T[-1], i / FPS)))) for i in range(n + 1)]


# ---------------------------------------------------------------- resolve a pose
def resolver(p, med):
    R, T = {"Root": np.eye(3)}, {"Root": v(0, 0, 0)}
    hip = J["hips"] + v(p["hx"], p["hy"], p["hz"])
    pes = {}
    for lado, k in (("R", "d"), ("L", "e")):
        F = euler(p[k + "p"], p[k + "w"], 0)
        b = J["foot." + lado]
        baixo = min((F @ v(sx * .09, -b[1], z))[1] for sx in (-1, 1) for z in (-.095, .31))
        pes[lado] = (v(b[0] + p[k + "x"], p[k + "y"] - baixo, b[2] + p[k + "z"]), F)
    R["hips"] = euler(p["hp"], p["hw"], p["hr"])
    for _ in range(12):                     # quadril desce sozinho se a perna não alcança o pé
        falta = 0
        for l in "RL":
            a = hip + R["hips"] @ (J["thigh." + l] - J["hips"])
            L = np.linalg.norm(J["shin." + l] - J["thigh." + l]) + np.linalg.norm(J["foot." + l] - J["shin." + l])
            falta = max(falta, np.linalg.norm(pes[l][0] - a) - L * .985)
        if falta <= 1e-4:
            break
        hip = hip - v(0, falta * 1.15, 0)
    T["hips"] = hip

    def filho(b, Rl=None, Rw=None):
        pai = JUNTAS[b][0]
        T[b] = T[pai] + R[pai] @ (J[b] - J[pai])
        R[b] = R[pai] @ Rl if Rw is None else Rw
    filho("spine", euler(p["sp"], p["sw"], p["sr"]))
    filho("chest", euler(p["cp"], p["cw"], p["cr"]))
    RH = euler(p["kp"], p["kw"], p["kr"])
    filho("neck", Rw=slerp(R["chest"], RH, .45))
    filho("head", Rw=RH)
    for l in "RL":
        s = 1 if l == "R" else -1
        A, B, C = J["thigh." + l], J["shin." + l], J["foot." + l]
        a = hip + R["hips"] @ (A - J["hips"])
        polo = R["hips"] @ v(.22 * s, 0, .8) + pes[l][1] @ v(0, 0, 1.0)
        k, f = ossos2(np.linalg.norm(B - A), np.linalg.norm(C - B), pes[l][0] - a, polo)
        nf = unit(polo - unit(f) * (polo @ unit(f)))
        R["thigh." + l] = quadro(k, nf) @ quadro(B - A, v(0, 0, 1)).T
        R["shin." + l] = quadro(f - k, nf) @ quadro(C - B, v(0, 0, 1)).T
        R["foot." + l], T["thigh." + l], T["shin." + l], T["foot." + l] = pes[l][1], a, a + k, a + f
        med["pe"] = max(med.get("pe", 0), np.linalg.norm(a + f - pes[l][0]))
    # espada e mãos
    desl = v(p["hx"], hip[1] - J["hips"][1], p["hz"])
    pol = lambda a, r, y: v(np.sin(np.radians(a)) * r, y, np.cos(np.radians(a)) * r) + desl
    d = direcao(p["maz"], p["mel"])
    alvo = pol(p["ma"], p["mr"], p["my"])
    alvo[1] += (-d[1] * PONTA - p["fundo"] - alvo[1]) * p["crava"]
    if p["crava"] < .02:                    # ponta nunca entra no chão sem querer
        alvo[1] += max(0, .05 - (alvo[1] + d[1] * PONTA))
    dl = direcao(p["laz"], p["lel"])
    livre = pol(p["la"], p["lr"], p["ly"])
    # se um braço não alcança, a espada inteira vem para perto: a mão nunca solta nem escorrega no cabo
    for _ in range(14):
        falta_mao = {}
        punho = {"R": (alvo, d), "L": (livre + (alvo - d * p["ls"] - livre) * p["lw"], unit(dl + (d - dl) * p["lw"]))}
        for l in "RL":
            s = 1 if l == "R" else -1
            U, F, H = (J[x + l] for x in ("upper_arm.", "forearm.", "hand."))
            off = (J["espada"] - J["hand.R"]) * v(s, 1, 1)
            origem = T["chest"] + R["chest"] @ (U + v(0, p["om" if l == "R" else "oe"], 0) - J["chest"])
            base = origem.copy()
            cen, g = punho[l]
            polo = R["chest"] @ v(.62 * s, -.62 + p["cot" if l == "R" else "cote"], -.48)
            l1, l2 = np.linalg.norm(F - U), np.linalg.norm(H - F)
            cot = base + (cen - base) * .5 + polo * .12
            for _ in range(10):
                up = cot - cen
                up = unit(up - g * (up @ g))
                Rm = np.stack([np.cross(up, g), up, g], 1)
                pul = cen - Rm @ off
                exc = np.linalg.norm(pul - base) - (l1 + l2) * .985
                if exc > 0:                     # a clavícula acompanha até 12 cm
                    base = base + unit(pul - base) * min(exc, max(0, .12 - np.linalg.norm(base - origem)))
                k, f = ossos2(l1, l2, pul - base, polo)
                cot = base + k
            dentro = -unit(polo - unit(f) * (polo @ unit(f)))
            R["upper_arm." + l] = quadro(k, dentro) @ quadro(F - U, v(0, 0, 1)).T
            R["forearm." + l] = quadro(f - k, dentro) @ quadro(H - F, v(0, 0, 1)).T
            R["hand." + l] = Rm
            T["upper_arm." + l], T["forearm." + l], T["hand." + l], T["ombro." + l] = base, cot, base + f, base
            R["ombro." + l] = slerp(R["chest"], R["upper_arm." + l], .30)
            falta_mao[l] = base + f - pul
            if l == "R":
                pulso = np.degrees(np.arccos(np.clip(-Rm[:, 1] @ unit(f - k), -1, 1)))
        puxa = falta_mao["R"] + falta_mao["L"] * (p["lw"] > .95)
        if np.linalg.norm(puxa) < 5e-4:
            break
        alvo = alvo + puxa
    med["pulso"] = max(med.get("pulso", 0), pulso)
    for l in "RL":
        if l == "R" or p["lw"] > .95:
            med["mao" + l] = max(med.get("mao" + l, 0), np.linalg.norm(falta_mao[l]))
    # espada soldada ao punho direito: mesma rotação da mão, sempre
    T["espada"] = T["hand.R"] + R["hand.R"] @ (J["espada"] - J["hand.R"])
    R["espada"] = R["hand.R"]
    # distância da lâmina ao corpo (negativo = atravessa)
    for A, B, r in capsulas(T, R, espada=False)[:7]:
        for z in np.linspace(.25, PONTA, 9):
            q = T["espada"] + d * z
            med["lamina"] = min(med.get("lamina", 9), dist_seg(q, A, B) - r)
    return R, T


def dist_seg(q, A, B):
    t = np.clip((q - A) @ (B - A) / max(1e-9, (B - A) @ (B - A)), 0, 1)
    return np.linalg.norm(q - A - t * (B - A))


def capsulas(T, R, espada=True):
    """Corpo simplificado para a capa: (início, fim, raio)."""
    c = [(T["hips"], T["spine"], .19), (T["spine"], T["chest"] + R["chest"] @ v(0, .20, 0), .215), (T["head"] + R["head"] @ v(0, .13, 0), T["head"] + R["head"] @ v(0, .22, 0), .16)]
    for l in "RL":
        c.append((T["thigh." + l], T["shin." + l], .150))
        c.append((T["shin." + l], T["foot." + l] + R["foot." + l] @ v(0, -.04, -.05), .125))
    for l in "RL":
        c.append((T["upper_arm." + l], T["forearm." + l], .12))
    if espada:
        d = R["espada"][:, 2]
        c.append((T["espada"] + d * .15, T["espada"] + d * PONTA, .045))
    return c


# ---------------------------------------------------------------- capa: corda com peso, vento e corpo sólido
NOS = [[J[osso_capa(c, i + 1)] for i in range(ELOS)] + [PONTA_CAPA[c]] for c in COLS]
NOS = np.array(NOS)                       # 3 colunas (r, c, l) x 5 nós
COMP = np.linalg.norm(np.diff(NOS, axis=1), axis=2)
FRENTE = np.array([-.08, -.16, -.22, -.26])     # limite por elo: o quanto fica atrás do ombro
TETO = np.array([-.02, -.02, .0, .04])
LADO = np.array([.12, .24, .34, .42])
LARG = np.linalg.norm(np.diff(NOS, axis=0), axis=2)


def simular_capa(S, ciclo, vento, abas, dt=1 / FPS):
    """vento(t) -> velocidade do ar (m/s) no espaço do boneco. Devolve os nós por quadro."""
    n = len(S)
    caps = []
    for i, (R, T) in enumerate(S):        # os panos de trás da saia também empurram a capa
        c = capsulas(T, R)
        for k, b in enumerate(SAIAS):
            if b[-2] == "T":
                o = T["hips"] + R["hips"] @ (J[b] - J["hips"])
                ex, fora = eixo_de(SAIAS[b])
                c.append((o, o + R["hips"] @ rot(ex, -abas[i, k]) @ (v(0, -COMP_SAIA[b], 0) + fora * .05), .075))
        caps.append(c)
    prende = [np.array([T["chest"] + R["chest"] @ (NOS[c, 0] - J["chest"]) for c in range(3)]) for R, T in S]
    forma, giro = [], []
    for R, T in S:                        # forma de repouso, só com o giro do peito
        f = R["chest"] @ v(0, 0, 1)
        Y_ = rot((0, 1, 0), np.degrees(np.arctan2(f[0], f[2])))
        giro.append(Y_)
        forma.append(np.array([[Y_ @ (NOS[c, i] - NOS[c, 0]) for i in range(5)] for c in range(3)]))
    x = prende[0][:, None] + forma[0]
    vel = np.zeros_like(x)
    seq = [0] * 60 + (list(range(n - 1)) * 4 + [n - 1] if ciclo else list(range(n)))
    saida, sub = [], 3
    h = dt / sub
    ant_i = 0
    for passo, i in enumerate(seq):
        for s in range(sub):
            a = (s + 1) / sub
            i0 = ant_i if abs(i - ant_i) <= 1 else i
            topo = prende[i0] * (1 - a) + prende[i] * a
            t = i * dt
            ar = vento(t)
            fase = np.arange(5)[None] * 1.25 + np.array([0, .9, 1.8])[:, None]
            w = 2 * np.pi * t / ((n - 1) * dt) * (2 if ciclo else 1) if ciclo else t * 13
            forca = np.linalg.norm(ar)
            ac = np.zeros_like(x)
            ac[..., 1] -= 9.8
            ac += 2.7 * (ar - vel)
            ac[..., 0] += forca * 1.0 * np.sin(w - fase)
            ac[..., 1] += forca * 1.5 * np.sin(w - fase * 1.1 + .6)
            ac += (topo[:, None] + forma[i] - x) * np.array([0, 34, 22, 15, 11])[None, :, None]
            vel = vel + ac * h
            y = x + vel * h
            y[:, 0] = topo
            for _ in range(5):
                for e in range(4):
                    dlt = y[:, e + 1] - y[:, e]
                    L = np.linalg.norm(dlt, axis=1, keepdims=True)
                    c_ = dlt * (1 - COMP[:, e:e + 1] / np.maximum(L, 1e-6))
                    y[:, e + 1] -= c_ * (1 if e == 0 else .6)
                    if e:
                        y[:, e] += c_ * .4
                for c in range(2):
                    dlt = y[c + 1, 1:] - y[c, 1:]
                    L = np.linalg.norm(dlt, axis=1, keepdims=True)
                    alvo_l = np.clip(L, LARG[c, 1:, None] * .72, LARG[c, 1:, None] * 1.04)
                    c_ = dlt * (1 - alvo_l / np.maximum(L, 1e-6)) * .5
                    y[c, 1:] += c_
                    y[c + 1, 1:] -= c_
                for A, B, r in caps[i]:
                    AB = B - A
                    q = y[:, 1:]
                    tt = np.clip(((q - A) @ AB) / max(1e-9, AB @ AB), 0, 1)[..., None]
                    dd = q - A - tt * AB
                    L = np.linalg.norm(dd, axis=2, keepdims=True)
                    y[:, 1:] += np.where(L < r + .03, dd / np.maximum(L, 1e-6) * (r + .03 - L), 0)
                # a capa voa alto nas quedas, mas nunca vira por cima da cabeça nem passa para a frente
                rel = (y[:, 1:] - topo[:, None]) @ giro[i]
                rel[..., 2] = np.minimum(rel[..., 2], FRENTE)
                rel[..., 1] = np.minimum(rel[..., 1], TETO)
                meio = (NOS[:, 1:] - NOS[:, :1])[..., 0]
                rel[..., 0] = np.clip(rel[..., 0], meio - LADO, meio + LADO)
                y[:, 1:] = topo[:, None] + rel @ giro[i].T
                y[..., 1] = np.maximum(y[..., 1], .035)
            vel = np.clip((y - x) / h, -14, 14) * .995
            x = y
        ant_i = i
        saida.append(x.copy())
    out = np.array(saida[-n:])
    if ciclo:                             # fecha o laço sem salto
        k = np.linspace(0, 1, n)[:, None, None, None]
        out = out - (out[-1] - out[0]) * (k - .5)
    return out


def ossos_capa(nos, R, T):
    for i in range(ELOS):
        for ci, c in enumerate(COLS):
            b = osso_capa(c, i + 1)
            pai = JUNTAS[b][0]
            lado = lambda N: N[max(0, ci - 1), i + 1] - N[min(2, ci + 1), i + 1]
            d0, d1 = NOS[ci, i + 1] - NOS[ci, i], nos[ci, i + 1] - nos[ci, i]
            z0, z1 = np.cross(d0, lado(NOS)), np.cross(d1, lado(nos))
            T[b] = T[pai] + R[pai] @ (J[b] - J[pai])
            R[b] = quadro(d1, z1) @ quadro(d0, z0).T


# ---------------------------------------------------------------- saia e tabardo: abrem o que a coxa pede
def mola(alvos, freq, amort, ciclo):
    y, vel, w = alvos[0].copy(), np.zeros_like(alvos[0]), 2 * np.pi * freq
    for _ in range(3 if ciclo else 1):
        out = []
        for a in alvos:
            for _ in range(4):
                h = 1 / FPS / 4
                vel += (w * w * (a - y) - 2 * amort * w * vel) * h
                y = y + vel * h
            out.append(y.copy())
    return np.array(out)


GR = np.arange(-4, 118, 4)


def abertura(o, base, eixo, comp, fora, segs, raio):
    """Menor ângulo em que o pano não entra na perna."""
    ds = np.array([base @ rot(eixo, -g) for g in GR])
    ruim = np.zeros(len(GR), bool)
    for fr in (.5, .75, 1.0):
        q = o + ds @ (v(0, -comp * fr, 0) + fora * .06 * fr)
        for A, B in segs:
            t = np.clip((q - A) @ (B - A) / ((B - A) @ (B - A)), 0, 1)[:, None]
            ruim |= np.linalg.norm(q - A - t * (B - A), axis=1) < raio
    bons = np.where(~ruim)[0]
    return max(0, GR[bons[0]]) if len(bons) else GR[-1]


def eixo_de(ang):
    a = np.radians(ang)
    fora = v(np.sin(a), 0, np.cos(a))
    return np.cross(v(0, 1, 0), fora), fora


def saias(S, ciclo, vento):
    n = len(S)
    nomes = list(SAIAS)
    A = np.zeros((n, len(nomes) + 2))
    for i, (R, T) in enumerate(S):
        coxas = [(T["thigh." + l], T["shin." + l]) for l in "RL"]
        pernas = coxas + [(T["shin." + l], T["foot." + l]) for l in "RL"]
        ar = np.clip(-vento(i / FPS)[2], 0, 6)
        for k, b in enumerate(nomes):
            ex, fora = eixo_de(SAIAS[b])
            o = T["hips"] + R["hips"] @ (J[b] - J["hips"])
            A[i, k] = max(abertura(o, R["hips"], ex, COMP_SAIA[b], fora, coxas, .145), ar * 5.0 * max(0, -fora[2] + .25) + ar * 1.6 * np.sin(2 * np.pi * i / max(1, n - 1) * 2 + k))
        ex, fora = eixo_de(0)
        o = T["hips"] + R["hips"] @ (J["aba_1"] - J["hips"])
        A[i, -2] = abertura(o, R["hips"], ex, .31, fora, coxas, .125)
        R1 = R["hips"] @ rot(ex, -A[i, -2])
        o2 = o + R1 @ (J["aba_2"] - J["aba_1"])
        cai = np.degrees(np.arctan2((R1 @ v(0, -1, 0))[2], -(R1 @ v(0, -1, 0))[1]))
        A[i, -1] = max(-cai * .75, abertura(o2, R1, ex, .40, fora, pernas, .115) if cai < 20 else -cai * .75)
    q = mola(A, 4.2, .55, ciclo)
    q[:, :-1] = np.maximum(q[:, :-1], A[:, :-1] * .92)
    ker = np.array([.06, .24, .40, .24, .06])
    for _ in range(3):
        e = np.concatenate([q[-3:-1], q, q[1:3]]) if ciclo else np.concatenate([q[:1]] * 2 + [q] + [q[-1:]] * 2)
        q = sum(ker[j] * e[j:j + n] for j in range(5))
    return nomes, q


def assar(poses, ciclo=False, vento=None):
    med = {}
    vento = vento or (lambda t: v(0, 0, -.25))
    S = [resolver(p, med) for p in poses]
    nomes, q = saias(S, ciclo, vento)
    nos = simular_capa(S, ciclo, vento, q)
    n = len(S)
    out = {b: (np.zeros((n, 3)), np.zeros((n, 4))) for b in OSSOS}
    for i, (R, T) in enumerate(S):
        ossos_capa(nos[i], R, T)
        for k, b in enumerate(nomes):
            T[b] = T["hips"] + R["hips"] @ (J[b] - J["hips"])
            R[b] = R["hips"] @ rot(eixo_de(SAIAS[b])[0], -q[i, k])
        T["aba_1"] = T["hips"] + R["hips"] @ (J["aba_1"] - J["hips"])
        R["aba_1"] = R["hips"] @ rot((1, 0, 0), -q[i, -2])
        T["aba_2"] = T["aba_1"] + R["aba_1"] @ (J["aba_2"] - J["aba_1"])
        R["aba_2"] = R["aba_1"] @ rot((1, 0, 0), -q[i, -1])
        for b in OSSOS:
            pai = JUNTAS[b][0]
            if not pai:
                out[b][1][i] = (0, 0, 0, 1)
                continue
            out[b][0][i] = R[pai].T @ (T[b] - T[pai])
            k = quat(R[pai].T @ R[b])
            out[b][1][i] = -k if i and k @ out[b][1][i - 1] < 0 else k
    return np.arange(n) / FPS, out, med, S


# ================================================================ CLIPES
def parado(dur=3.2):
    """Guarda viva: respira fundo, o peso troca de perna, a ponta da espada desenha um oito lento."""
    n, ps = round(dur * FPS), []
    for i in range(n + 1):
        a = 2 * np.pi * i / n
        p = dict(BASE)
        p["hy"] += -.012 * (1 - np.cos(a)) / 2
        p["hx"] += .016 * np.sin(a)
        p["hr"] += 1.0 * np.sin(a)
        p["hw"] += 1.5 * np.sin(a + .4)
        p["sp"] += -.8 * np.sin(a - .2)
        p["cp"] += -2.2 * np.sin(a - .4)
        p["cr"] += -1.2 * np.sin(a)
        p["om"] = p["oe"] = .008 * (1 + np.sin(a - .5))
        p["kw"] += 4 * np.sin(a + .9)
        p["kp"] += 1.2 * np.sin(a - .8)
        p["my"] += .016 * np.sin(a - .7)
        p["maz"] += 3.5 * np.sin(a - 1.1)
        p["mel"] += 3.0 * np.sin(2 * a - .8)
        p["ly"] += .014 * np.sin(a - .7)
        p["lel"] += 4 * np.sin(a - 1.0)
        ps.append(p)
    return ps


CORRE = dict(T=.60, passo=.47, apoio=.36, alt=.30)
VEL_CORRIDA = 2 * CORRE["passo"] / (CORRE["T"] * CORRE["apoio"])


def corrida():
    """Corrida de duelista: tronco alto e inclinado, passada longa, espada baixa atrás, braço esquerdo marca o ritmo."""
    c = CORRE
    n, ps = round(c["T"] * FPS), []
    for i in range(n + 1):
        f = (i / n) % 1.0
        p = dict(BASE, hp=13, sp=5, cp=5, kp=3, hy=-.085, hz=.02)
        for k, fase in (("d", 0.0), ("e", .5)):
            u = (f + fase) % 1.0
            if u < c["apoio"]:
                t = u / c["apoio"]
                z, y = c["passo"] * (1 - 2 * t), 0
                pit = -14 * max(0, 1 - t / .25) + 38 * max(0, (t - .55) / .45) ** 1.4
            else:
                t = (u - c["apoio"]) / (1 - c["apoio"])
                z = -c["passo"] + 2 * c["passo"] * (t * t * (3 - 2 * t)) + .05 * np.sin(2 * np.pi * t)
                y = c["alt"] * np.sin(np.pi * t) ** 1.15 * (1.35 - .7 * t)
                pit = 38 + 42 * np.sin(np.pi * t) if t < .5 else 80 - 94 * ((t - .5) * 2) ** 1.0
            p[k + "z"], p[k + "y"], p[k + "p"] = z, y, pit
            p[k + "w"] = 5 if k == "d" else -5
            p[k + "x"] = -.085 if k == "d" else .085
        a = 2 * np.pi * f
        p["hy"] += .038 * -np.cos(2 * a - 2 * np.pi * .36)       # voa entre os apoios, afunda ao receber o peso
        p["hw"] = -13 * np.cos(a - .1)
        p["hr"] = 3.5 * np.sin(a + .4)
        p["sw"], p["cw"] = 6 * np.cos(a - .1), 17 * np.cos(a - .2) + 4
        p["cr"] = -3 * np.sin(a + .4)
        p["kw"], p["kr"] = 0, 1.5 * np.sin(a)
        p["om"] = p["oe"] = .010 * np.cos(2 * a - 2.4)
        s = np.cos(a - .25)                                        # + = perna direita na frente
        p.update(la=-62 + 34 * s, lr=.40 + .05 * abs(s), ly=1.06 + .10 * s, laz=-5 + 15 * s, lel=28 + 38 * s, cote=.10)
        p.update(ma=104 + 9 * s, mr=.50, my=1.00 + .020 * np.cos(2 * a - 2.6), maz=158 + 7 * np.cos(a - .7), mel=3 + 4 * np.cos(2 * a - 3.1), cot=.05)
        ps.append(p)
    return ps


DUAS = dict(lw=1, ls=.135)
# ---- parada: freia no pé esquerdo, o tronco joga para trás e a espada volta para a guarda
PARAR = [(0, dict(hp=9, sp=3, cp=2, hw=-4, hy=-.10, hz=.06, ma=100, mr=.5, my=1.0, maz=150, mel=2, la=-70, lr=.46, ly=1.10, ez=.34, ew=0, ep=-12, dz=-.34, dp=34, dw=16)),
         (.10, dict(hp=-7, sp=-3, cp=-3, hy=-.19, hz=-.05, hw=12, ep=0, maz=132, mel=-6, ma=92, la=-86, lr=.52, ly=1.16)),
         (.24, dict(hp=1, sp=2, cp=4, hy=-.13, hz=-.01, hw=26, maz=62, ma=66, dz=-.24, dp=8, dw=42)),
         (.48, None)]
# ---- básico 1: corte de entrada, da direita para a esquerda, na linha do peito
ATK1 = [(0, dict(hw=38, sw=10, cw=24, kw=0, hp=3, hy=-.10, ma=104, mr=.50, my=1.34, maz=128, mel=20, la=-30, lr=.48, ly=1.24, ez=.22, dz=-.26, dw=55)),
        (.07, dict(hw=36, cw=26, ma=100, maz=122, mel=17)),
        (.12, dict(hw=14, sw=4, cw=8, ma=58, mr=.62, my=1.26, maz=62, mel=4, ez=.32)),
        (.16, dict(hw=-2, sw=-4, cw=-10, hp=10, cp=8, hy=-.17, hz=.08, ma=14, mr=.68, my=1.18, maz=6, mel=-5, la=-80, lr=.50, ez=.38, dp=16, dw=40)),
        (.21, dict(hw=-14, sw=-9, cw=-24, ma=-24, mr=.62, maz=-50, mel=-4)),
        (.29, dict(hw=-22, sw=-12, cw=-32, ma=-46, mr=.54, my=1.16, maz=-86, mel=4, la=-104, lr=.48, ly=1.10, dp=28, dw=26)),
        (.44, dict(hw=-23, cw=-33, my=1.13, maz=-90, mel=2)),
        (.64, dict(hw=2, sw=-2, cw=-8, ma=16, mr=.52, my=1.06, maz=-30, mel=8, hz=.03, hy=-.11, ez=.26, dp=8, la=-80)),
        (.86, None)]
# ---- básico 2: reverso ascendente, da esquerda baixa para a direita alta; a perna direita entra
ATK2 = [(0, dict(hw=-26, sw=-12, cw=-32, kw=0, hp=12, cp=8, hy=-.20, hz=.02, ma=-44, mr=.50, my=1.00, maz=-122, mel=-10, la=-100, lr=.46, ly=1.10, ez=.22, dz=-.16, dw=20)),
        (.07, dict(cw=-34, maz=-126, mel=-13, my=.97)),
        (.12, dict(hw=-8, cw=-14, ma=-14, mr=.62, my=1.08, maz=-58, mel=-6, dz=.12, dy=.05, dp=-6)),
        (.16, dict(hw=8, sw=3, cw=6, hp=4, cp=2, hy=-.12, hz=.10, ma=16, mr=.70, my=1.26, maz=8, mel=8, dz=.32, dy=0, dp=0, dw=10, ez=-.14, ep=24, ew=-20)),
        (.21, dict(hw=22, sw=8, cw=20, ma=50, mr=.66, my=1.48, maz=64, mel=26)),
        (.29, dict(hw=30, sw=10, cw=28, cp=-5, hp=-2, hy=-.06, ma=74, mr=.58, my=1.68, maz=108, mel=44, la=-60, lr=.54, ly=1.02, om=.03, ep=34)),
        (.44, dict(cw=30, my=1.66, maz=114, mel=46)),
        (.66, dict(hw=26, sw=4, cw=10, ma=62, my=1.22, maz=62, mel=10, dz=.10, dy=.03, ez=.02, ep=8, ew=0, om=0)),
        (.90, None)]
# ---- básico 3: talho de duas mãos, do alto do ombro direito até o joelho esquerdo, passo fundo
ATK3 = [(0, dict(DUAS, hw=26, sw=8, cw=16, kw=0, hp=-6, sp=-5, cp=-10, hy=-.03, hz=-.05, ma=48, mr=.30, my=1.90, maz=20, mel=122, om=.05, oe=.04, ez=.10, ey=.10, ep=-8, dz=-.24, dw=50, cot=.35)),
        (.07, dict(my=1.95, mel=130, cp=-12, ey=.13)),
        (.12, dict(hw=10, sw=3, cw=4, hp=8, cp=6, hy=-.12, hz=.08, ma=22, mr=.52, my=1.72, maz=6, mel=58, ez=.34, ey=.03, cot=.15)),
        (.16, dict(hw=-8, sw=-5, cw=-12, hp=20, sp=9, cp=13, kp=8, hy=-.27, hz=.17, ma=2, mr=.66, my=1.26, maz=-6, mel=0, om=0, oe=0, ez=.52, ey=0, ep=0, dp=30, dz=-.34, dw=36, cot=0)),
        (.22, dict(hw=-18, sw=-8, cw=-20, hp=25, cp=17, hy=-.33, ma=-14, mr=.60, my=.98, maz=-28, mel=-20)),
        (.30, dict(hw=-22, cw=-24, ma=-24, mr=.54, my=.92, maz=-44, mel=-23)),
        (.56, dict(hw=-21, cw=-22, hy=-.31, maz=-46, mel=-22)),
        (.80, dict(hw=8, sw=0, cw=-2, hp=11, sp=4, cp=6, hy=-.16, hz=.05, lw=.3, ma=26, mr=.55, my=1.00, maz=6, mel=-10, ez=.28, dp=10, dz=-.24)),
        (1.05, None)]
# ---- Q Golpe Sísmico: enrola atrás, sobe na ponta do pé com o joelho alto e desaba a lâmina no chão
Q_ = [(0, dict(DUAS, lw=.6)),
      (.14, dict(DUAS, hw=44, sw=12, cw=22, kw=0, hp=14, cp=10, hy=-.24, hz=-.06, ma=88, mr=.40, my=1.00, maz=150, mel=-8, ez=.20, dz=-.26, dw=60)),
      (.24, dict(hw=42, my=1.10, maz=152, mel=4, hy=-.20)),
      (.40, dict(hw=4, sw=2, cw=2, hp=-8, sp=-7, cp=-13, kp=6, hy=.035, hz=-.04, ma=6, mr=.26, my=2.02, maz=2, mel=106, om=.08, oe=.08, dx=-.02, dz=.18, dy=.44, dp=18, dw=6, ez=-.04, ep=16, ew=-14, cot=.35, cote=.35)),
      (.48, dict(mel=118, my=2.06, cp=-15, dy=.48)),
      (.52, dict(hp=8, sp=4, cp=6, hy=-.12, hz=.06, mr=.45, my=1.70, mel=52, dy=.20, dz=.32, dp=0, ep=26, cot=.1, cote=.1)),
      (.55, dict(hp=27, sp=13, cp=20, kp=14, hy=-.46, hz=.10, ma=3, mr=.62, my=.95, maz=0, mel=-29, crava=1, fundo=.07, om=0, oe=0, dy=0, dz=.40, ez=-.42, ep=58, ew=-8, cot=0, cote=0)),
      (.60, dict(hy=-.49, cp=23)),
      (.72, dict(hy=-.46, cp=18)),
      (.92, dict(hy=-.47, cp=20, crava=1, mel=-29)),
      (1.08, dict(crava=0, hp=16, sp=6, cp=8, kp=6, hy=-.26, hz=.05, my=1.12, mel=-22, ma=20, mr=.56, dz=.22, ez=-.24, ep=26)),
      (1.24, dict(hp=9, cp=5, hy=-.13, lw=.3, dz=-.02, dy=.05, dw=26, ez=.06, ep=0, ma=40, maz=18, mel=-14)),
      (1.42, None)]
# ---- E Guarda de Ferro: lâmina atravessada na frente, mão esquerda no aço, corpo baixo atrás dela
MURO = dict(hw=6, sw=0, cw=-2, kw=0, hp=9, sp=5, cp=6, kp=4, hy=-.20, hz=.02, ma=42, mr=.56, my=1.42, maz=-86, mel=5, lw=1, ls=-.70, om=.02, oe=.02, dx=.10, dz=-.24, dw=42, ex=-.08, ez=.24, ew=-8, cot=.12, cote=.12)
GUARDA = [(0, {}), (.05, dict(MURO, hy=-.12, lw=.7, my=1.34, maz=-60, mr=.52)), (.10, dict(MURO, hy=-.24, mr=.60)), (.18, MURO)] + \
         [(.18 + .52 * i, dict(hy=-.20 - .010 * (i % 2), cp=6 + 1.6 * (i % 2), my=1.42 - .010 * (i % 2), mel=5 - 1.5 * (i % 2))) for i in range(1, 5)]
# ---- R Quebra-Terra: agacha, salta com a espada em pêndulo, crava de cima para baixo e fica de joelho
ULT = [(0, dict(DUAS, hp=14, sp=6, cp=8, hw=12, kw=0, hy=-.20, ma=84, mr=.44, my=1.02, maz=0, mel=-172, dz=-.12, dw=24, ez=.10)),
       (.10, dict(DUAS, hp=26, sp=10, cp=14, kp=-6, hw=6, sw=0, cw=4, kw=0, hy=-.38, hz=-.02, ma=78, mr=.40, my=1.00, maz=0, mel=-168, dz=-.10, dw=14, ez=.08, dx=.02)),
       (.18, dict(hp=6, sp=0, cp=0, hy=.18, my=1.26, ma=62, mr=.62, maz=-14, mel=-142, dy=.10, dp=52, dz=-.22, ey=.12, ep=48, ez=-.14)),
       (.32, dict(hp=-8, sp=-8, cp=-14, kp=16, hy=.92, ma=12, mr=.60, my=1.74, maz=0, mel=-92, om=.06, oe=.06, dy=.98, dz=-.30, dp=50, ey=1.18, ez=.12, ep=20, cot=.45, cote=.45)),
       (.44, dict(hp=-10, cp=-17, hy=1.04, ma=6, mr=.50, my=1.96, mel=-76, dy=1.10, dz=-.34, dp=56, ey=1.34, ez=.16, ep=18, cot=.55, cote=.55)),
       (.54, dict(hp=6, sp=2, cp=4, hy=.52, my=1.80, mr=.52, mel=-76, dy=.50, dz=-.26, dp=40, ey=.62, ez=.22, ep=6)),
       (.62, dict(hp=24, sp=12, cp=18, kp=16, hy=-.46, hz=-.02, ma=4, mr=.60, my=1.30, mel=-78, crava=1, fundo=.20, om=.02, oe=.02, dy=0, dz=-.44, dp=60, dw=10, ey=0, ez=.30, ep=0, cot=.30, cote=.30)),
       (.68, dict(hy=-.50, cp=22, kp=22)),
       (.82, dict(hy=-.47, cp=18, kp=16)),
       (1.02, dict(hy=-.47, cp=16, kp=6)),
       (1.22, dict(crava=0, hy=-.26, hp=14, sp=5, cp=6, kp=2, my=1.20, ma=26, mr=.52, mel=-48, maz=14, dz=-.30, dp=26, dw=30, cot=.05, cote=.05, om=0, oe=0)),
       (1.40, dict(lw=.2, hy=-.13, hp=8, cp=4, mel=-20, maz=26, ma=46)),
       (1.58, None)]
# ---- Shift Investida: ombro esquerdo na frente, espada esticada para trás, capa reta
INV = [(0, dict(hp=20, sp=6, cp=8, hw=26, cw=12, kw=0, hy=-.20, hz=.04, ma=112, mr=.50, my=1.06, maz=162, mel=4, la=-14, lr=.36, ly=1.30, lel=70, ez=.30, dz=-.36, dp=36, dw=20)),
       (.07, dict(hp=36, sp=10, cp=10, kp=-2, hw=44, sw=12, cw=20, hy=-.30, hz=.16, ma=128, mr=.56, my=1.14, maz=172, mel=8, la=-4, lr=.34, ly=1.34, lel=78, laz=30, oe=.05, dz=-.56, dy=.02, dp=56, ez=.42, ep=-6)),
       (.20, dict(hz=.18, dz=-.40, dy=.16, dp=64, ez=.08, ep=10, mel=6)),
       (.32, dict(hy=-.28, dz=.24, dy=.10, dp=0, ez=-.36, ep=42)),
       (.42, dict(hp=24, sp=6, cp=6, hw=24, sw=4, cw=10, hy=-.20, hz=.08, dz=.34, dy=0, dp=0, ez=-.36, ep=46, ma=112, my=1.02, maz=160, oe=0))]
# ---- tranco de dano: um lado do corpo cede, a guarda volta rápido
DANO = [(0, {}), (.06, dict(hz=-.09, hy=-.09, hp=-7, sp=-6, cp=-14, cw=-18, kp=-10, kw=-14, kr=6, ma=66, my=1.16, mel=10, la=-84, lr=.54, ly=1.20, oe=.03)),
        (.16, dict(hz=-.06, hy=-.13, hp=6, cp=10, cw=-6, kp=10, kw=-4, my=.98, mel=-14, la=-72, ly=1.02, oe=0)), (.40, None)]
# ---- morte: recua, apoia na espada, um último fôlego, solta o corpo para trás sobre a capa
MORTE = [(0, {}), (.12, dict(hz=-.14, hy=-.10, hp=-10, sp=-6, cp=-16, kp=-16, kw=-10, ma=62, my=1.18, mel=6, la=-90, lr=.58, ly=1.28, dz=-.30)),
         (.40, dict(hz=.02, hy=-.52, hp=14, sp=10, cp=20, kp=26, kw=0, hw=8, ma=24, mr=.52, my=1.1, maz=6, mel=-76, crava=1, fundo=.10, la=-60, lr=.40, ly=1.02, dz=-.44, dp=60, dw=10, ez=.24)),
         (.66, dict(hy=-.50, cp=14, kp=12)), (.80, dict(hy=-.51, cp=10, kp=-4)),
         (1.02, dict(crava=0, hy=-.66, hz=-.16, hp=-34, sp=-10, cp=-8, kp=-38, hr=8, ma=74, mr=.52, my=1.06, maz=60, mel=-14, la=-82, lr=.62, ly=1.10, dz=-.10, dp=20, dy=.03, ez=.40, ep=-10)),
         (1.22, dict(hy=-.875, hz=-.34, hp=-84, sp=-4, cp=2, kp=-82, kr=16, hr=0, hw=6, ma=82, mr=.66, my=1.00, maz=74, mel=-2, la=-86, lr=.68, ly=.98, dz=.22, dp=-30, dw=30, dy=0, dx=.06, ez=.52, ep=-60, ew=-22)),
         (1.30, dict(hy=-.855, hp=-82)), (1.40, dict(hy=-.88, hp=-86, kr=20)), (1.80, dict(kr=22))]


def tonto(dur=1.6):
    n, ps = round(dur * FPS), []
    for i in range(n + 1):
        a = 2 * np.pi * i / n
        p = dict(BASE, hy=-.17, hp=13, sp=9, cp=14, kp=22, hw=10, ma=58, mr=.50, my=1.02, maz=34, mel=-44, la=-62, lr=.38, ly=.98, lel=-10, dx=.08, dz=-.10, ex=-.09, ez=.12)
        p["hx"] += .055 * np.sin(a)
        p["hz"] += .025 * np.sin(2 * a)
        p["hr"] += 4 * np.sin(a)
        p["cr"] += 5 * np.sin(a - .5)
        p["cw"] += 7 * np.sin(a - .9)
        p["kr"] += 15 * np.sin(a - 1.0)
        p["kw"] += 12 * np.cos(a - .8)
        p["kp"] += 5 * np.sin(2 * a)
        p["la"] += 8 * np.sin(a - .9)
        ps.append(p)
    return ps


def tremer(ps, t0, t1, amp):
    for i, p in enumerate(ps):
        t = i / FPS
        if t0 <= t <= t1:
            k = amp * (1 - (t - t0) / (t1 - t0)) * (1 if (i // 2) % 2 else -1)
            p["hx"] += k * .008
            p["cp"] += k * 1.2
            p["kw"] += k * 1.6
    return ps


# instante do impacto em cada clipe (s): vai para data/herois_3d.json
IMPACTO = dict(attack=.16, attack2=.16, attack3=.16, q_sismico=.55, ult_quebra=.62)


def todos():
    ar = lambda z, y=0.0: (lambda t: v(0, y, z))
    salto = lambda t: v(0, 0, -5.0) if t < .55 else v(0, 0, -5.0 * max(0, 1 - (t - .55) / .12) - .2)
    P = {
        "idle": (parado(), True, ar(-.45)),
        "run": (corrida(), True, ar(-VEL_CORRIDA * 1.02)),
        "parar": (serie(PARAR), False, lambda t: v(0, 0, -4.4 * max(0, 1 - t / .16) + (1.4 if .12 < t < .30 else -.2))),
        "attack": (serie(ATK1), False, None), "attack2": (serie(ATK2), False, None), "attack3": (tremer(serie(ATK3), .16, .34, .8), False, None),
        "q_sismico": (tremer(serie(Q_), .55, .86, 1.5), False, None), "guarda": (serie(GUARDA), False, None),
        "ult_quebra": (tremer(serie(ULT), .62, .95, 1.6), False, salto), "dash": (serie(INV), False, ar(-8.5)),
        "hurt": (serie(DANO), False, None), "die": (serie(MORTE), False, None), "stun": (tonto(), True, None),
    }
    C = {}
    for nome, (ps, ciclo, vt) in P.items():
        t, o, med, S = assar(ps, ciclo, vt)
        print("%-11s %.2fs  pé %.3f  mãoD %.3f  mãoE %.3f  pulso %3.0f  lâmina-corpo %+.3f" % (nome, t[-1], med["pe"], med["maoR"], med.get("maoL", 0), med["pulso"], med["lamina"]))
        C[nome] = (t, o)
    return C
