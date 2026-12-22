"""Pose do Daiken: IK de braço e perna no corpo inteiro, dedos, mão espiritual e tecido simulado.
Espaço do corpo: +Z frente, +X esquerda dele, +Y cima, em metros do modelo (o jogo multiplica por ~0,69).
Ângulos em graus. Quem escreve os golpes é clipes.py; aqui não há tempo nem número de golpe."""
import numpy as np
from corpo import DEDOS, FITAS, ELOS

FPS = 30
v = lambda *a: np.array(a, float)
unit = lambda a: a / max(1e-9, np.linalg.norm(a))


def rot(eixo, g):
    a = np.radians(g)
    x, y, z = unit(np.asarray(eixo, float))
    c, s, C = np.cos(a), np.sin(a), 1 - np.cos(a)
    return np.array([[c + x * x * C, x * y * C - z * s, x * z * C + y * s], [y * x * C + z * s, c + y * y * C, y * z * C - x * s], [z * x * C - y * s, z * y * C + x * s, c + z * z * C]])


def euler(p, w, r=0):
    """inclina para a frente (p), gira para a esquerda dele (w), tomba para a direita dele (r)."""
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


def base(d, n):
    """Base ortonormal: primeiro eixo d, segundo o mais perto de n."""
    x = unit(d)
    y = n - x * (n @ x)
    y = unit(y) if np.linalg.norm(y) > 1e-4 else unit(np.cross(x, v(.3, .5, .8)))
    return np.stack([x, y, np.cross(x, y)], 1)


def gira(d0, n0, d, n):
    return base(d, n) @ base(d0, n0).T


# ------------------------------------------------------------------ pose padrão (guarda em pé)
# p* quadril; s* tronco; c* cabeça (absoluta no corpo); mão: posição do pulso (hx,hy,hz), direção dos
# dedos (f), palma (n), cotovelo (e), dedos (c: 0 aberta, 1 solta, 1.7 punho), espírito (k: tamanho, a: avanço)
# pé: ponta do pé no chão (x,z), altura (y), giro (w), calcanhar (p: + sobe)
BASE = dict(px=0, py=-.12, pz=0, pp=2, pw=-14, pr=0, sp=3, sw=-6, sr=0, cp=4, cw=0, cr=0,
            Lx=.34, Ly=1.90, Lz=.62, Lfx=-.12, Lfy=.86, Lfz=.50, Lnx=-.25, Lny=-.42, Lnz=.87, Lex=.75, Ley=-1, Lez=-.1, Lc=.25, Lk=1.0, La=0,
            Rx=-.44, Ry=1.58, Rz=.30, Rfx=.22, Rfy=.30, Rfz=.90, Rnx=.60, Rny=-.75, Rnz=.12, Rex=-.8, Rey=-1, Rez=-.5, Rc=.45, Rk=1.0, Ra=0,
            lx=.30, ly=0, lz=.42, lw=10, lp=0, rx=-.34, ry=0, rz=-.10, rw=-42, rp=0,
            gx=0, gy=0, gz=0, alto=0, kl=.25, kr=.35)


def facilita(t, e):
    """s suave, a acelera, d desacelera, l reto, x estala (golpe), o passa do ponto e volta."""
    if e == "o":
        return 1 + 2.4 * (t - 1) ** 3 + 1.4 * (t - 1) ** 2
    return {"s": t * t * (3 - 2 * t), "a": t ** 2.4, "d": 1 - (1 - t) ** 2.4, "l": t, "x": 1 - (1 - t) ** 4}[e]


def chaves(lista, ini):
    """(tempo, facilidade, {mudanças}); None volta para a pose inicial; as mudanças acumulam."""
    out, ant = [], dict(ini)
    for t, e, d in lista:
        ant = dict(ini, gx=round(ant["gx"] / 360) * 360, gy=round(ant["gy"] / 360) * 360) if d is None else {**ant, **d}
        out.append((t, e, ant))
    return out


def amostra(K, t):
    if t <= K[0][0]:
        return dict(K[0][2])
    for a, b in zip(K, K[1:]):
        if t <= b[0] + 1e-9:
            u = facilita((t - a[0]) / (b[0] - a[0]), b[1])
            return {k: a[2][k] + (b[2][k] - a[2][k]) * u for k in a[2]}
    return dict(K[-1][2])


class Rig:
    def __init__(self, E):
        self.E = E
        P = E.P
        self.m0 = E.mao      # dedos e palma no descanso
        self.alc_perna = np.linalg.norm(P["Canela.L"] - P["Coxa.L"]) + np.linalg.norm(P["Pe.L"] - P["Canela.L"])
        self.erros = []

    def ik(self, a, l1, l2, alvo, polo):
        d = alvo - a
        D = np.clip(np.linalg.norm(d), abs(l1 - l2) + .02, (l1 + l2) * .997)
        u = unit(d)
        x = (l1 * l1 - l2 * l2 + D * D) / (2 * D)
        h = np.sqrt(max(0, l1 * l1 - x * x))
        p = polo - u * (polo @ u)
        p = unit(p) if np.linalg.norm(p) > 1e-3 else unit(np.cross(u, v(1, 0, 0)))
        return a + u * x + p * h, a + u * D

    def resolver(self, p):
        """devolve (rot mundo delta, posição mundo, escala) por osso, antes do giro do corpo inteiro."""
        P0, R, P, S = self.E.P, {}, {}, {}
        R["Raiz"], P["Raiz"] = np.eye(3), v(0, 0, 0)
        seg = lambda b, pai: P[pai] + R[pai] @ (P0[b] - P0[pai])
        # pés
        pes = {}
        for s, k in (("L", "l"), ("R", "r")):
            bola0 = P0["DedosPe." + s] * v(1, 0, 1)
            G = rot((0, 1, 0), p[k + "w"])
            F = G @ rot((1, 0, 0), p[k + "p"])
            bola = v(p[k + "x"], p[k + "y"], p[k + "z"])
            if p[k + "p"] < 0:     # apoiado no calcanhar: gira em volta dele
                calc = v(0, 0, -.30)
                bola = bola + G @ calc - F @ calc
            pes[s] = [bola + F @ (P0["Pe." + s] - bola0), F, G, bola + F @ (P0["DedosPe." + s] - bola0), p[k + "y"]]
        # quadril: desce se a perna de apoio não alcança
        R["Quadril"] = euler(p["pp"], p["pw"], p["pr"])
        q = P0["Quadril"] + v(p["px"], p["py"], p["pz"])
        for _ in range(25):
            falta = 0
            for s in "LR":
                if pes[s][4] < .06 and p["alto"] < .5:
                    a = q + R["Quadril"] @ (P0["Coxa." + s] - P0["Quadril"])
                    falta = max(falta, np.linalg.norm(pes[s][0] - a) - self.alc_perna * .992)
            if falta < 1e-3:
                break
            q = q - v(0, falta * 1.05, 0)
        P["Quadril"] = q
        for s, k in (("L", "l"), ("R", "r")):
            cx, cn, pe = "Coxa." + s, "Canela." + s, "Pe." + s
            P[cx] = seg(cx, "Quadril")
            fr = unit(pes[s][2] @ v(0, 0, 1) * .75 + R["Quadril"] @ v(0, 0, 1) * .5)
            lado = R["Quadril"] @ v(1 if s == "L" else -1, 0, 0)
            polo = fr + lado * p["k" + k] + v(0, .25, 0)
            l1, l2 = np.linalg.norm(P0[cn] - P0[cx]), np.linalg.norm(P0[pe] - P0[cn])
            J, T = self.ik(P[cx], l1, l2, pes[s][0], polo)
            self.erros.append(np.linalg.norm(T - pes[s][0]) if pes[s][4] < .06 and p["alto"] < .5 else 0)
            u0, w0 = P0[cn] - P0[cx], P0[pe] - P0[cn]
            n0 = v(0, 0, 1)
            pn = unit(J - (P[cx] + T) / 2) if np.linalg.norm(J - (P[cx] + T) / 2) > .01 else polo
            R[cx], R[cn] = gira(u0, n0, J - P[cx], pn), gira(w0, n0, T - J, pn)
            P[cn], P[pe] = J, T
            R[pe] = pes[s][1]
            d = "DedosPe." + s
            P[d] = T + R[pe] @ (P0[d] - P0[pe])
            R[d] = pes[s][2] if p[k + "p"] > 0 and pes[s][4] < .10 else slerp(pes[s][2], pes[s][1], .7)
        # tronco
        P["Coluna"] = seg("Coluna", "Quadril")
        R["Coluna"] = R["Quadril"] @ euler(p["sp"] * .45, p["sw"] * .4, p["sr"] * .5)
        P["Peito"] = seg("Peito", "Coluna")
        R["Peito"] = R["Coluna"] @ euler(p["sp"] * .55, p["sw"] * .6, p["sr"] * .5)
        cab = euler(p["cp"], p["cw"], p["cr"])
        P["Pescoco"] = seg("Pescoco", "Peito")
        R["Pescoco"] = slerp(R["Peito"], cab, .5)
        P["Cabeca"] = seg("Cabeca", "Pescoco")
        R["Cabeca"] = cab
        # braços
        for s in "LR":
            cl, br, an, pu, pa = [x + "." + s for x in ("Clavicula", "Braco", "Antebraco", "Pulso", "Palma")]
            alvo = v(p[s + "x"], p[s + "y"], p[s + "z"])
            P[cl] = seg(cl, "Peito")
            c0 = R["Peito"] @ (P0[br] - P0[cl])
            quer = unit(alvo - (P[cl] + c0))
            k = np.clip(np.linalg.norm(alvo - P[cl] - c0) / .8, 0, 1) * .30
            c1 = unit(unit(c0) + quer * k)
            eixo = np.cross(unit(c0), c1)
            R[cl] = (rot(eixo, np.degrees(np.arcsin(np.clip(np.linalg.norm(eixo), 0, 1)))) if np.linalg.norm(eixo) > 1e-5 else np.eye(3)) @ R["Peito"]
            P[br] = P[cl] + R[cl] @ (P0[br] - P0[cl])
            polo = v(p[s + "ex"], p[s + "ey"], p[s + "ez"])
            l1, l2 = np.linalg.norm(P0[an] - P0[br]), np.linalg.norm(P0[pu] - P0[an])
            J, T = self.ik(P[br], l1, l2, alvo, polo)
            meio0 = P0[an] - (P0[br] + P0[pu]) / 2
            meio = J - (P[br] + T) / 2
            meio = meio if np.linalg.norm(meio) > .012 else polo
            R[br], R[an] = gira(P0[an] - P0[br], meio0, J - P[br], meio), gira(P0[pu] - P0[an], meio0, T - J, meio)
            P[an], P[pu] = J, T
            f, n = v(p[s + "fx"], p[s + "fy"], p[s + "fz"]), v(p[s + "nx"], p[s + "ny"], p[s + "nz"])
            M = gira(*self.m0[s], f, n)
            # torção dividida: antebraço leva um terço, pulso dois, mão inteira
            R[pu] = slerp(R[an], M, .6)
            R[an] = slerp(R[an], M, .12) if np.trace(R[an].T @ M) > -.5 else R[an]
            P[pu] = T
            P[pa] = P[pu] + R[pu] @ (P0[pa] - P0[pu])
            R[pa] = M
            fx = ("FX_Pulso." + s, "FX_Palma." + s)
            esc = max(.02, p[s + "k"])
            P[fx[0]] = T + unit(M @ self.m0[s][0]) * p[s + "a"]
            R[fx[0]], S[fx[0]] = M, esc
            P[fx[1]], R[fx[1]] = P[fx[0]] + M @ (P0[fx[1]] - P0[fx[0]]) * esc, M
            eixo = np.cross(*self.m0[s])
            c = p[s + "c"]
            for pre, e in (("", 1), ("FX_", esc)):             # as duas mãos descansam abertas e fazem o mesmo gesto
                for d in DEDOS:
                    ant = f"{pre}Palma.{s}"
                    for i, a in enumerate((52, 58, 44) if d != "Polegar" else (16, 30, 26)):
                        b = f"{pre}{d}.{i + 1}.{s}"
                        P[b] = P[ant] + R[ant] @ (P0[b] - P0[ant]) * e
                        R[b] = R[ant] @ rot(eixo, c * a)
                        ant = b
        # corpo inteiro: mortal (gx) e giro (gy) em volta do centro do corpo
        if p["gx"] or p["gy"] or p["gz"]:
            c = P["Quadril"] + v(0, .12, 0) if p["gx"] else v(0, 0, 0)
            G = rot((0, 1, 0), p["gy"]) @ rot((1, 0, 0), p["gx"]) @ rot((0, 0, 1), p["gz"])
            for b in P:
                if b != "Raiz":
                    P[b], R[b] = c + G @ (P[b] - c), G @ R[b]
        return R, P, S


# ------------------------------------------------------------------ tecido
class Tecido:
    """Cada faixa é uma corrente de pontos com inércia, gravidade, vento e volta para a forma de repouso."""
    CFG = {"cape_bandana": dict(rig=15, amo=3.2, grav=4.2, vento=1.0, onda=2.6), "skirt_faixa": dict(rig=20, amo=4.2, grav=7.5, vento=.55, onda=1.1)}

    def __init__(self, E):
        self.E, self.x, self.u = E, {}, {}

    def passo(self, R, P, vento, t, dt, ciclo=0):
        E = self.E
        out = {}
        for nome, c in FITAS.items():
            k = self.CFG[nome.rsplit("_", 1)[0]]
            pai = c["pai"]
            L = c["comp"] / ELOS
            ini = P[pai] + R[pai] @ (E.P[nome + "_1"] - E.P[pai])
            d = R[pai] @ unit(c["dir"])
            rep = [ini + d * L * (i + 1) for i in range(ELOS)]
            if nome not in self.x:
                self.x[nome], self.u[nome] = [r.copy() for r in rep], [v(0, 0, 0) for _ in rep]
            X, U = self.x[nome], self.u[nome]
            f = 2 * np.pi * (round(k["onda"] * ciclo) / ciclo if ciclo else k["onda"])
            fase = {"a": 0, "b": 1.7, "l": .4, "r": 2.2}[nome[-1]]
            ant = ini
            lat = R[pai] @ unit(c["lado"])
            forca = np.linalg.norm(vento)
            for i in range(ELOS):
                q = 1 / (1 + i * .55)
                onda = lat * np.sin(f * t + fase - i * 1.5) * (.9 + .55 * forca) * (i + 1) * .5
                onda += np.cross(lat, d) * np.cos(f * t * 1.0 + fase - i * 1.2) * (.6 + .35 * forca) * (i + 1) * .5
                a = (rep[i] - X[i]) * k["rig"] * q + (vento * k["vento"] * 6 - U[i]) * k["amo"] * .5 - U[i] * k["amo"] * .5 + v(0, -k["grav"], 0) + onda * 4
                U[i] = U[i] + a * dt
                X[i] = X[i] + U[i] * dt
                # não entra no corpo
                if nome.startswith("skirt"):
                    for s in "LR":
                        for a_, b_, r in (("Coxa.", "Canela.", .24), ("Canela.", "Pe.", .20)):
                            A, B = P[a_ + s], P[b_ + s]
                            h = np.clip((X[i] - A) @ (B - A) / ((B - A) @ (B - A)), 0, 1)
                            w = X[i] - (A + (B - A) * h)
                            m = np.linalg.norm(w)
                            if m < r:
                                fr = R["Quadril"] @ v(0, 0, 1)
                                w = unit(w + fr * .12)
                                X[i] = A + (B - A) * h + w * r
                else:
                    for A, r in ((P["Cabeca"] + R["Cabeca"] @ v(0, .28, 0), .36), (P["Peito"] + R["Peito"] @ v(0, .12, 0), .42)):
                        w = X[i] - A
                        m = np.linalg.norm(w)
                        if m < r:
                            X[i] = A + w / m * r
                X[i][1] = max(X[i][1], .05)
                X[i] = ant + unit(X[i] - ant) * L       # comprimento fixo
                ant = X[i]
            ant = ini
            for i in range(ELOS):
                b = f"{nome}_{i + 1}"
                dd = unit(X[i] - ant)
                R[b] = gira(unit(c["dir"]), unit(c["lado"]), dd, lat)
                P[b] = ant
                ant = X[i]
        return out


def assar(rig, func, dur, loop=False, vento=None, passo_sim=4):
    """func(t) -> pose. Devolve tempos, rotação local e posição local por osso, escala dos ossos espirituais."""
    E = rig.E
    n = max(2, int(round(dur * FPS)) + 1)
    ts = np.linspace(0, dur, n)
    vento = vento or (lambda t: v(0, 0, 0))
    tec = Tecido(E)
    h = dur / (n - 1) / passo_sim
    quadros = []
    voltas = 3 if loop else 1
    if not loop:
        R, P, S = rig.resolver(func(0))
        for i in range(90):                 # tecido já assentado na primeira pose
            tec.passo(R, P, vento(0), i / 60, 1 / 60)
    for volta in range(voltas):
        quadros = []
        for i in range(n):
            R, P, S = rig.resolver(func(ts[i] % dur if loop else ts[i]))
            for j in range(passo_sim if i or volta else 1):
                tec.passo(R, P, vento(ts[i]), ts[i] + volta * dur - (passo_sim - 1 - j) * h, h if i else 1e-4, dur if loop else 0)
            quadros.append(({b: R[b].copy() for b in R}, {b: P[b].copy() for b in P}, S))
    if loop:                                # costura do laço: o fim cai exatamente no começo
        quadros[-1] = quadros[0]
    q = {b: np.zeros((n, 4)) for b in E.nomes}
    t = {b: np.zeros((n, 3)) for b in E.nomes}
    s = {b: np.ones(n) for b in E.nomes if b.startswith("FX_Pulso")}
    for i, (R, P, S) in enumerate(quadros):
        for b in E.nomes:
            pai = E.pai[b]
            G = R[b] @ E.R[b]
            Gp = R[pai] @ E.R[pai] if pai else np.eye(3)
            e = 1.0
            if b.startswith("FX_") and not b.startswith("FX_Pulso"):
                e = S["FX_Pulso." + b[-1]]
            q[b][i] = quat(Gp.T @ G)
            if i and q[b][i] @ q[b][i - 1] < 0:
                q[b][i] *= -1
            t[b][i] = Gp.T @ (P[b] - (P[pai] if pai else 0)) / e
            if b in s:
                s[b][i] = S[b]
    return ts, q, t, s, quadros
