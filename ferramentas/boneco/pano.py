"""Pano e cabelo simulados e gravados nos ossos: correntes de pontos com peso, vento da corrida,
corpo e chão empurrando. Mesma ideia da capa da Vesper, agora para qualquer peça e quantas forem."""
import numpy as np
from .rig import rot, unit, v

PADRAO = dict(gravidade=9.8, arrasto=2.1, forma=16.0, perfil=(0, 1.0, .35, .12), amortece=.985, passos=8, ondas=2.6,
              acompanha=.55, abre=.34, atrasa=.022, folga=(.55, 1.12), chao=.035, raio=1.0)


class Correntes:
    """rep[corrente, ponto] = repouso; ossos[corrente][gomo]; pai = osso que segura a primeira linha.
    capsulas = lista de (osso, ponto local A, osso, ponto local B, raio). vizinhas = correntes ligadas lado a lado."""

    def __init__(self, nome, rep, pai, capsulas, vizinhas=True, vira=1, **num):
        self.nome, self.rep, self.pai, self.caps, self.viz = nome, np.asarray(rep, float), pai, capsulas, vizinhas
        self.num = dict(PADRAO, **num)
        self.nc, self.np = self.rep.shape[:2]
        self.ossos = [["%s%d_%d" % (nome, c + 1, j + 1) for j in range(self.np - 1)] for c in range(self.nc)]
        self.todos = {b for l in self.ossos for b in l}
        self.comp = np.linalg.norm(np.diff(self.rep, axis=1), axis=2)
        self.lado = np.linalg.norm(np.diff(self.rep, axis=0), axis=2) if self.nc > 1 else None

    def juntas(self, J):
        for c, l in enumerate(self.ossos):
            for j, b in enumerate(l):
                J[b] = (self.pai if j == 0 else l[j - 1], tuple(self.rep[c, j]))

    def _caps(self, J, R, T):
        q = lambda b, l: T[b] + R[b] @ v(*l)
        return (np.array([q(a, x) for a, x, *_ in self.caps]), np.array([q(c[2], c[3]) for c in self.caps]), np.array([c[4] for c in self.caps]) * self.num["raio"])

    def simular(self, J, S, dt, vento, ciclo, giro):
        N, n = self.num, len(S)
        NC, NP = self.nc, self.np
        preso = lambda R, T: T[self.pai] + (self.rep - J[self.pai]) @ R[self.pai].T
        x = preso(*S[0]).copy()
        ant, h = x.copy(), dt / N["passos"]
        seq = [0] * 30 + list(range(n)) if not ciclo else list(range(n - 1)) * 5
        dur, saida, tempo = (n - 1) * dt, np.zeros((n, NC, NP, 3)), 0.0
        gira = np.radians(np.gradient(giro, dt)) if n > 2 else np.zeros(n)
        acel = np.gradient(gira, dt) if n > 2 else gira
        caps = [self._caps(J, R, T) for R, T in S]
        fo = np.interp(np.linspace(0, 1, NP), np.linspace(0, 1, len(N["perfil"])), N["perfil"])[None, :, None]
        for q, i in enumerate(seq):
            i0 = seq[q - 1] if q else i
            leva = (S[i][1][self.pai] - S[i0][1][self.pai]) * N["acompanha"] / N["passos"]
            for s in range(N["passos"]):
                f = (s + 1) / N["passos"]
                A, B, r = (a + (b - a) * f for a, b in zip(caps[i0], caps[i]))
                alvo = preso(*S[i0]) * (1 - f) + preso(*S[i]) * f
                tempo += h
                x, ant = x + leva, ant + leva
                fase = 2 * np.pi * tempo / max(dur, .1) if ciclo else tempo * 9
                vel = (x - ant) / h * N["amortece"]
                k, c = np.arange(NP)[None, :], np.arange(NC)[:, None]
                forca = N["ondas"] * (.25 + abs(vento) / 6)
                onda = np.stack([forca * np.sin(2 * fase - k * 1.4 + c * .5), forca * .8 * np.sin((3 if ciclo else 2) * fase - k * 1.7 + c * 1.1), 0 * k + 0 * c + 0.0], -1)
                ac = np.array([0, -N["gravidade"], 0]) + N["arrasto"] * (np.array([0, 0, -vento]) - vel) + onda
                ac += N["forma"] * fo * (alvo - x) * 3
                wi, ai = gira[i0] + (gira[i] - gira[i0]) * f, acel[i0] + (acel[i] - acel[i0]) * f
                raio = (x - S[i][1]["chest"]) * np.array([1, 0, 1.0])
                tang = np.stack([raio[..., 2], 0 * raio[..., 1], -raio[..., 0]], -1)
                ac = ac + raio * min(wi * wi * N["abre"], 95) - tang * np.clip(wi * abs(wi) * N["atrasa"] * 8 + ai * .06, -45, 45)
                ant, x = x, x + vel * h + ac * h * h
                x[:, 0] = alvo[:, 0]
                for _ in range(3):
                    for j in range(1, NP):
                        d = x[:, j] - x[:, j - 1]
                        x[:, j] = x[:, j - 1] + d * (self.comp[:, j - 1] / np.maximum(1e-6, np.linalg.norm(d, axis=1)))[:, None]
                    if self.viz and NC > 1:
                        d = x[1:, 1:] - x[:-1, 1:]
                        l = np.linalg.norm(d, axis=2)
                        e = (np.clip(l, self.lado[:, 1:] * N["folga"][0], self.lado[:, 1:] * N["folga"][1]) - l) / np.maximum(l, 1e-6)
                        x[1:, 1:] += d * e[..., None] * .5
                        x[:-1, 1:] -= d * e[..., None] * .5
                    P = x[:, 1:].reshape(-1, 3)
                    if len(A):
                        AB = B - A
                        t = np.clip(((P[:, None] - A) * AB).sum(2) / np.maximum(1e-9, (AB * AB).sum(1)), 0, 1)
                        w = P[:, None] - A - t[..., None] * AB
                        dd = np.linalg.norm(w, axis=2)
                        P = P + (w * (np.maximum(0, r - dd) / np.maximum(dd, 1e-6))[..., None]).sum(1) * .8
                    P[:, 1] = np.maximum(P[:, 1], N["chao"])
                    x[:, 1:] = P.reshape(NC, NP - 1, 3)
                lim = np.linalg.norm(x - ant, axis=2, keepdims=True)
                ant = x - (x - ant) * np.minimum(1, 14 * h / np.maximum(lim, 1e-9))
            saida[i] = x
        if ciclo:
            saida[-1] = saida[0]
        return saida

    def girar(self, X, R):
        """Pontos simulados -> rotação de mundo de cada osso."""
        def base(P, c, j):
            d = unit(P[c, j + 1] - P[c, j])
            if self.nc > 1:
                a, b = max(0, c - 1), min(self.nc - 1, c + 1)
                s = P[b, j] + P[b, j + 1] - P[a, j] - P[a, j + 1]
            else:
                s = v(1, 0, 0) if P is self.rep else R[self.pai] @ v(1, 0, 0)
            e = unit(s - d * (s @ d))
            return np.stack([e, d, np.cross(e, d)], 1)
        for c in range(self.nc):
            for j in range(self.np - 1):
                R[self.ossos[c][j]] = base(X, c, j) @ base(self.rep, c, j).T


def saiote(H, S, dt, ciclo, folga=.118, comp=.35):
    """Abertura de cada placa curta da saia: o menor ângulo que livra a coxa, com mola na volta."""
    n, graus = len(S), np.arange(-4, 112, 4)
    alvo, fr = np.zeros((n, len(H.saias))), np.array([.35, .6, .8, 1.0])
    for i, (R, T) in enumerate(S):
        A = np.array([T["thigh." + l] for l in "RL"] + [T["shin." + l] for l in "RL"])
        B = np.array([T["shin." + l] for l in "RL"] + [T["foot." + l] for l in "RL"])
        AB = B - A
        for k, (b, ang) in enumerate(H.saias.items()):
            fora = v(np.sin(np.radians(ang)), 0, np.cos(np.radians(ang)))
            eixo, o = np.cross(v(0, 1, 0), fora), T["hips"] + R["hips"] @ (H.J[b] - H.J["hips"])
            for g in graus:
                P = o + (fr[:, None] * (v(0, -comp, 0) + fora * .085)) @ (R["hips"] @ rot(eixo, -g)).T
                t = np.clip(((P[:, None] - A) * AB).sum(2) / (AB * AB).sum(1), 0, 1)
                if np.linalg.norm(P[:, None] - A - t[..., None] * AB, axis=2).min() > folga:
                    break
            alvo[i, k] = max(0, g)
    y, vel, sai, w = alvo[0].copy(), np.zeros(len(H.saias)), alvo.copy(), 2 * np.pi * 4.2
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
