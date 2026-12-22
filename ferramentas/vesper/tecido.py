"""Pano da Vesper: a capa é simulada de verdade (peso, vento da corrida, corpo e chão empurrando) e
gravada nos ossos. O saiote abre o quanto a coxa pede. Números de pano: bloco PANO."""
import numpy as np
from modelo import J, SAIAS, CAPA_U, CAPA_T, capa_ponto, cintura
from poses import rot, unit, v

PANO = dict(gravidade=9.8, arrasto=2.1, forma=16.0, amortece=.985, passos=10, ondas=2.6,
            acompanha=.55, abre=.34, atrasa=.022)      # quanto o pano já vai junto do corpo; quanto o giro abre e atrasa a capa
NC, NP = len(CAPA_U), 4
REP = np.array([[capa_ponto(u, t) for t in CAPA_T] for u in CAPA_U])            # repouso [corrente, ponto]
COMP = np.linalg.norm(np.diff(REP, axis=1), axis=2)
LADO = np.linalg.norm(np.diff(REP, axis=0), axis=2)


def _capsulas(R, T):
    q = lambda *a: T["hips"] + R["hips"] @ v(*a)            # as placas de trás do saiote também empurram a capa
    c = [(q(.09, -.05, -.02), q(.13, -.34, -.07), .19), (q(-.09, -.05, -.02), q(-.13, -.34, -.07), .19), (T["hips"], T["chest"], .165), (T["chest"], T["head"], .150), (T["upper_arm.R"], T["upper_arm.L"], .125)]
    for l in "RL":
        c += [(T["thigh." + l], T["shin." + l], .125), (T["shin." + l], T["foot." + l], .115), (T["upper_arm." + l], T["forearm." + l], .085), (T["forearm." + l], T["hand." + l], .075)]
    return np.array([x[0] for x in c]), np.array([x[1] for x in c]), np.array([x[2] for x in c])


def capa(S, dt, vento, ciclo, giro=None):
    """S = lista de (R, T) por quadro; vento = velocidade do ar em m/s (para trás). Devolve pontos [quadro, corrente, ponto, 3]."""
    n = len(S)
    preso = lambda R, T: T["chest"] + (REP - J["chest"]) @ R["chest"].T
    x = preso(*S[0]).copy()
    ant = x.copy()
    h = dt / PANO["passos"]
    seq = [0] * 30 + list(range(n)) if not ciclo else list(range(n - 1)) * 5
    dur, saida, tempo = (n - 1) * dt, np.zeros((n, NC, NP, 3)), 0.0
    gira = np.radians(np.gradient(giro, dt)) if giro is not None and n > 2 else np.zeros(n)   # velocidade de giro do corpo (rad/s)
    acel = np.gradient(gira, dt) if n > 2 else gira
    caps = [_capsulas(R, T) for R, T in S]
    for q, i in enumerate(seq):
        i0 = seq[q - 1] if q else i
        for s in range(PANO["passos"]):
            f = (s + 1) / PANO["passos"]
            A, B, r = (a + (b - a) * f for a, b in zip(caps[i0], caps[i]))
            alvo = preso(*S[i0]) * (1 - f) + preso(*S[i]) * f
            tempo += h
            if s == 0 and q:                                # parte do deslocamento do peito já leva o pano junto
                leva = (S[i][1]["chest"] - S[i0][1]["chest"]) * PANO["acompanha"] / PANO["passos"]
            elif not q:
                leva = np.zeros(3)
            x, ant = x + leva, ant + leva
            fase = 2 * np.pi * tempo / max(dur, .1) if ciclo else tempo * 9
            vel = (x - ant) / h * PANO["amortece"]
            k = np.arange(NP)[None, :]
            forca = PANO["ondas"] * (.25 + abs(vento) / 6)
            onda = np.stack([forca * np.sin(2 * fase - k * 1.4 + np.arange(NC)[:, None] * .5), forca * .8 * np.sin((3 if ciclo else 2) * fase - k * 1.7 + np.arange(NC)[:, None] * 1.1), 0 * k + np.zeros((NC, 1))], -1)
            ac = np.array([0, -PANO["gravidade"], 0]) + PANO["arrasto"] * (np.array([0, 0, -vento]) - vel) + onda
            ac += PANO["forma"] * np.array([0, 1.0, .35, .12])[None, :, None] * (alvo - x) * 3
            wi, ai = gira[i0] + (gira[i] - gira[i0]) * f, acel[i0] + (acel[i] - acel[i0]) * f
            raio = (x - S[i][1]["chest"]) * np.array([1, 0, 1.0])
            tang = np.stack([raio[..., 2], 0 * raio[..., 1], -raio[..., 0]], -1)
            ac = ac + raio * min(wi * wi * PANO["abre"], 95) - tang * np.clip(wi * abs(wi) * PANO["atrasa"] * 8 + ai * .06, -45, 45)
            novo = x + vel * h + ac * h * h
            ant, x = x, novo
            x[:, 0] = alvo[:, 0]
            for _ in range(3):
                for j in range(1, NP):
                    d = x[:, j] - x[:, j - 1]
                    x[:, j] = x[:, j - 1] + d * (COMP[:, j - 1] / np.maximum(1e-6, np.linalg.norm(d, axis=1)))[:, None]
                d = x[1:, 1:] - x[:-1, 1:]                   # vizinhas: nem abrem demais nem se cruzam
                l = np.linalg.norm(d, axis=2)
                c = (np.clip(l, LADO[:, 1:] * .55, LADO[:, 1:] * 1.12) - l) / np.maximum(l, 1e-6)
                x[1:, 1:] += d * c[..., None] * .5
                x[:-1, 1:] -= d * c[..., None] * .5
                P = x[:, 1:].reshape(-1, 3)
                AB = B - A
                t = np.clip(((P[:, None] - A) * AB).sum(2) / np.maximum(1e-9, (AB * AB).sum(1)), 0, 1)
                w = P[:, None] - A - t[..., None] * AB
                dd = np.linalg.norm(w, axis=2)
                P = P + (w * (np.maximum(0, r - dd) / np.maximum(dd, 1e-6))[..., None]).sum(1) * .8
                P[:, 1] = np.maximum(P[:, 1], .035)
                x[:, 1:] = P.reshape(NC, NP - 1, 3)
            lim = np.linalg.norm(x - ant, axis=2, keepdims=True)
            ant = x - (x - ant) * np.minimum(1, 14 * h / np.maximum(lim, 1e-9))   # nada passa de 14 m/s
        saida[i] = x
    if ciclo:
        saida[-1] = saida[0]
    return saida


def ossos_capa(X, R, T):
    """Pontos simulados -> rotação de mundo de cada osso da capa."""
    def base(P, c, j):
        d = unit(P[c, j + 1] - P[c, j])
        a, b = max(0, c - 1), min(NC - 1, c + 1)
        s = (P[b, j] + P[b, j + 1] - P[a, j] - P[a, j + 1])
        e = unit(s - d * (s @ d))
        return np.stack([e, d, np.cross(e, d)], 1)
    for c in range(NC):
        for j in range(3):
            R["capa%d_%d" % (c + 1, j + 1)] = base(X, c, j) @ base(REP, c, j).T


def saiote(S, dt, ciclo):
    """Ângulo de abertura de cada placa: o menor que livra a coxa, com mola na volta."""
    n, graus = len(S), np.arange(-4, 112, 4)
    alvo = np.zeros((n, len(SAIAS)))
    fr = np.array([.35, .6, .8, 1.0])
    for i, (R, T) in enumerate(S):
        A = np.array([T["thigh." + l] for l in "RL"] + [T["shin." + l] for l in "RL"])
        B = np.array([T["shin." + l] for l in "RL"] + [T["foot." + l] for l in "RL"])
        AB = B - A
        for k, (b, ang) in enumerate(SAIAS.items()):
            a = np.radians(ang)
            fora = v(np.sin(a), 0, np.cos(a))
            eixo, o = np.cross(v(0, 1, 0), fora), T["hips"] + R["hips"] @ (J[b] - J["hips"])
            for g in graus:
                D = R["hips"] @ rot(eixo, -g)
                P = o + (fr[:, None] * (v(0, -.35, 0) + fora * .085)) @ D.T
                t = np.clip(((P[:, None] - A) * AB).sum(2) / (AB * AB).sum(1), 0, 1)
                if np.linalg.norm(P[:, None] - A - t[..., None] * AB, axis=2).min() > .118:
                    break
            alvo[i, k] = max(0, g)
    y, vel, sai = alvo[0].copy(), np.zeros(len(SAIAS)), alvo.copy()
    w = 2 * np.pi * 4.2
    for _ in range(3 if ciclo else 1):
        for i in range(n):
            for _s in range(4):
                h = dt / 4
                vel += (w * w * (alvo[i] - y) - 1.0 * w * vel) * h
                y = y + vel * h
            sai[i] = np.maximum(y, alvo[i] * .92)
    for _ in range(2):
        e = np.concatenate([sai[-2:-1], sai, sai[1:2]]) if ciclo else np.concatenate([sai[:1], sai, sai[-1:]])
        sai = .25 * e[:-2] + .5 * e[1:-1] + .25 * e[2:]
    return sai
