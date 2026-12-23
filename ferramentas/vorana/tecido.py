"""Cabelo, capelete e cauda do quadril: cada corrente é simulada com peso, vento, corpo empurrando e o giro do corpo.
O capelete dos ombros não é simulado: acompanha metade do giro do braço (OMBRO), para nunca atravessar a manga.
Números por corrente em PANO: abre = maior desvio em graus de cada elo; forma = quanto quer voltar ao desenho; peso = gravidade; ar = quanto o vento carrega."""
import numpy as np
from modelo import J, CORRENTES
from poses import rot, unit, v, meio_giro

PANO = {"hair": dict(forma=120.0, peso=3.0, ar=2.6, abre=(16, 34, 46, 56)), "cape_c": dict(forma=80.0, peso=7.0, ar=2.4, abre=(22, 48)),
        "skirt_r": dict(forma=60.0, peso=6.0, ar=2.8, abre=(26, 50, 70))}
OMBRO = {"cape_r": "upper_arm.R", "cape_l": "upper_arm.L"}
PASSOS = 12


def _capsulas(R, T, nome):
    q = lambda b, *a: T[b] + R[b] @ (v(*a) - J[b])
    c = [(T["hips"], T["chest"], .165), (T["chest"], q("head", 0, 1.60, 0), .150)]
    if nome == "hair":
        c += [(q("head", 0, 1.76, 0), q("head", 0, 1.84, -.01), .19), (T["upper_arm.R"], T["upper_arm.L"], .13)]
    for l in "RL":
        c += [(T["thigh." + l], T["shin." + l], .165), (T["shin." + l], T["foot." + l], .10)]
    return np.array([x[0] for x in c]), np.array([x[1] for x in c]), np.array([x[2] for x in c])


def simular(S, dt, vento, ciclo):
    """S = lista de (R, T). Grava em R a rotação de mundo de cada elo de cada corrente."""
    n = len(S)
    seq = [0] * 30 + list(range(n)) if not ciclo else list(range(n - 1)) * 5
    h = dt / PASSOS
    for nome, braco in OMBRO.items():
        for R, _ in S:
            R[nome + "_1"], R[nome + "_2"] = meio_giro(R["chest"], R[braco], .22), meio_giro(R["chest"], R[braco], .34)
    for nome, (pai, pts) in CORRENTES.items():
        if nome in OMBRO:
            continue
        c, rep = PANO[nome], np.array(pts, float)
        comp = np.linalg.norm(np.diff(rep, axis=0), axis=1)
        alvo_de = lambda i: S[i][1][pai] + (rep - J[pai]) @ S[i][0][pai].T
        A_ = [alvo_de(i) for i in range(n)]
        K_ = [_capsulas(*S[i], nome) for i in range(n)]
        x = A_[seq[0]].copy()
        ant = x.copy()
        sai, tempo = np.zeros((n, len(rep), 3)), 0.0
        j = np.arange(len(rep))
        solto = np.clip(j / (len(rep) - 1), 0, 1)[:, None]
        dur = max((n - 1) * dt, .1)
        for q, i in enumerate(seq):
            i0 = seq[q - 1] if q else i
            for s in range(PASSOS):
                f = (s + 1) / PASSOS
                alvo = A_[i0] * (1 - f) + A_[i] * f
                A, B, r = (a + (b - a) * f for a, b in zip(K_[i0], K_[i]))
                tempo += h
                vel = (x - ant) / h * .988
                fase = 2 * np.pi * tempo / dur * (2 if ciclo else 1) if ciclo else tempo * 9
                forca = .35 + abs(vento) * .55
                onda = np.stack([np.sin(fase - j * 1.3) * forca * .8, np.sin(fase * (1 if ciclo else 1.3) - j * 1.1 + 1) * forca, 0 * j], 1)
                ac = v(0, -c["peso"], 0) + c["ar"] * (v(0, 0, -vento) * (.6 if nome == "hair" else 1) - vel) + onda * c["ar"] * .5 + (alvo - x) * c["forma"] * (1.25 - .75 * solto)
                novo = x + vel * h + ac * h * h
                ant, x = x, novo
                x[0] = alvo[0]
                x[1] = x[1] * .45 + alvo[1] * .55                # o primeiro elo é preso no laço, na gola e no cinto
                for _ in range(3):
                    for m in range(1, len(rep)):
                        d = x[m] - x[m - 1]
                        t0, t1 = unit(alvo[m] - alvo[m - 1]), unit(d)
                        ang = np.degrees(np.arccos(np.clip(t0 @ t1, -1, 1)))
                        if ang > c["abre"][m - 1]:
                            e = np.cross(t0, t1)
                            d = rot(e if np.linalg.norm(e) > 1e-4 else v(0, 1, 0), c["abre"][m - 1]) @ t0 * comp[m - 1]
                        x[m] = x[m - 1] + d * comp[m - 1] / max(1e-6, np.linalg.norm(d))
                    P = x[1:]
                    AB = B - A
                    t = np.clip(((P[:, None] - A) * AB).sum(2) / np.maximum(1e-9, (AB * AB).sum(1)), 0, 1)
                    w = P[:, None] - A - t[..., None] * AB
                    dd = np.linalg.norm(w, axis=2)
                    x[1:] = P + (w * (np.maximum(0, r - dd) / np.maximum(dd, 1e-6))[..., None]).sum(1) * .6
                    x[1:, 1] = np.maximum(x[1:, 1], .05)
                passo = np.linalg.norm(x - ant, axis=1, keepdims=True)
                ant = x - (x - ant) * np.minimum(1, 16 * h / np.maximum(passo, 1e-9))
            sai[i] = x
        if ciclo:
            sai[-1] = sai[0]
        for i, (R, T) in enumerate(S):
            Rp = R[pai]
            for m in range(len(rep) - 1):
                d0, d1 = unit(Rp @ (rep[m + 1] - rep[m])), unit(sai[i][m + 1] - sai[i][m])
                e = np.cross(d0, d1)
                a = np.degrees(np.arctan2(np.linalg.norm(e), d0 @ d1))
                Rp = rot(e, a) @ Rp if a > .01 else Rp
                R["%s_%d" % (nome, m + 1)] = Rp
