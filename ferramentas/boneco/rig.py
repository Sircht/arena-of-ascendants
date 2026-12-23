"""Esqueleto e pose: inclinação, IK de braço e perna, dedos, pé no chão. Vale para qualquer boneco.
Letras da pose: h quadril, s lombar, c peito, k cabeça (p inclina, w gira, r tomba); r/l punho +X / -X
(x y z; az el = para onde aponta o eixo do punho, que é o eixo da arma; r = dobra do punho; f = dedos
0 abertos, 1 fechados); d/e pé +X / -X; gy = giro do corpo inteiro; om = ombros sobem."""
import numpy as np

v = lambda *a: np.array(a, float)
unit = lambda a: a / max(1e-9, np.linalg.norm(a))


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


def meio_giro(A, B, t):
    a, b = quat(A), quat(B)
    return dequat(unit(a + ((b if a @ b >= 0 else -b) - a) * t))


def quadro(d, n):
    """Base com Y = d e Z o mais perto de n."""
    y = unit(d)
    x = unit(np.cross(y, n))
    return np.stack([x, y, np.cross(x, y)], 1)


def dois_ossos(l1, l2, alvo, polo):
    D = np.clip(np.linalg.norm(alvo), abs(l1 - l2) + .01, (l1 + l2) * .998)
    u = unit(alvo)
    x = (l1 * l1 - l2 * l2 + D * D) / (2 * D)
    p = unit(polo - u * (polo @ u))
    return u * x + p * np.sqrt(max(0, l1 * l1 - x * x)), u * D


def espelha_juntas(J):
    """Completa o lado .L a partir do .R (na ordem certa: pai antes do filho)."""
    for b in [b for b in J if b.endswith(".R")]:
        p, x = J[b]
        if b[:-1] + "L" not in J:
            J[b[:-1] + "L"] = (p.replace(".R", ".L"), (-x[0], x[1], x[2]))
    return J


class Boneco:
    """Tudo que a animação precisa saber do herói.
    juntas: osso -> (pai, posição); panos: lista de pano.Correntes; saias: osso -> ângulo;
    sola: (meia largura, altura do tornozelo, calcanhar z, bico z); ponta: até onde a arma vai a partir do punho;
    depois(R, T, p, S): acerta ossos próprios do herói (corda, flecha, pêndulo). S = escala de osso."""

    def __init__(self, nome, juntas, panos=(), saias=None, sola=(.07, .115, -.085, .235), ponta=(.05, .05), punho_min=34.0, depois=None, polo_braco=(.75, -.60, -.50)):
        self.nome, self.juntas, self.ossos = nome, juntas, list(juntas)
        self.J = {b: v(*juntas[b][1]) for b in juntas}
        self.panos, self.saias, self.sola, self.ponta = panos, saias or {}, sola, dict(R=ponta[0], L=ponta[1])
        self.punho_min, self.depois, self.polo_braco = punho_min, depois, polo_braco

    def resolver(self, p, erros):
        Q, JT = self.J, self.juntas
        R, T = {"Root": rot((0, 1, 0), p["gy"])}, {"Root": v(0, 0, 0)}
        hip = Q["hips"] + v(p["hx"], p["hy"], p["hz"])
        pes, (sl, sa, sc, sb) = {}, self.sola
        for lado, k in (("R", "d"), ("L", "e")):
            b = "foot." + lado
            F = euler(p[k + "p"], p[k + "w"], 0)
            baixo = min((F @ v(sx * sl, -sa, z))[1] for sx in (-1, 1) for z in (sc, sb))
            pes[lado] = (v(Q[b][0] + p[k + "x"], p[k + "y"] - baixo, Q[b][2] + p[k + "z"]), F)
        R["hips"] = euler(p["hp"], p["hw"], p["hr"])
        for _ in range(12):                                 # o quadril desce se a perna não alcança o pé
            falta = 0
            for lado in "RL":
                a = hip + R["hips"] @ (Q["thigh." + lado] - Q["hips"])
                L = np.linalg.norm(Q["shin." + lado] - Q["thigh." + lado]) + np.linalg.norm(Q["foot." + lado] - Q["shin." + lado])
                falta = max(falta, np.linalg.norm(pes[lado][0] - a) - L * .99)
            if falta <= 1e-4:
                break
            hip = hip - v(0, falta * 1.1, 0)
        T["hips"] = hip

        def filho(b, Rl=np.eye(3)):
            pai = JT[b][0]
            T[b], R[b] = T[pai] + R[pai] @ (Q[b] - Q[pai]), R[pai] @ Rl
        filho("spine", euler(p["sp"], p["sw"], p["sr"]))
        filho("chest", euler(p["cp"], p["cw"], p["cr"]))
        if "neck" in JT:                                    # o pescoço leva um terço do movimento da cabeça
            cab = euler(p["kp"], p["kw"], p["kr"])
            filho("neck", meio_giro(np.eye(3), cab, .38))
            filho("head", meio_giro(np.eye(3), cab, .38).T @ cab)
        else:
            filho("head", euler(p["kp"], p["kw"], p["kr"]))
        z0 = v(0, 0, 1)
        for lado in "RL":
            s = 1 if lado == "R" else -1
            A, B, C = Q["thigh." + lado], Q["shin." + lado], Q["foot." + lado]
            a = hip + R["hips"] @ (A - Q["hips"])
            polo = R["hips"] @ v(.22 * s, 0, 1) + pes[lado][1] @ v(0, 0, .8)
            k, f = dois_ossos(np.linalg.norm(B - A), np.linalg.norm(C - B), pes[lado][0] - a, polo)
            nf = unit(polo - unit(f) * (polo @ unit(f)))
            R["thigh." + lado], R["shin." + lado] = quadro(k, nf) @ quadro(B - A, z0).T, quadro(f - k, nf) @ quadro(C - B, z0).T
            R["foot." + lado] = pes[lado][1]
            T["thigh." + lado], T["shin." + lado], T["foot." + lado] = a, a + k, a + f
            erros["pe"] = max(erros.get("pe", 0), np.linalg.norm(a + f - pes[lado][0]))
            # ---- braço: o centro do punho vai ao alvo e a mão gira com o eixo da arma
            m = "r" if lado == "R" else "l"
            cen = v(p[m + "x"], p[m + "y"], p[m + "z"]) + v(p["hx"], p["hy"] * .8, p["hz"])
            cen[1] = max(cen[1], .09)
            az, el = np.radians(p[m + "az"]), np.radians(p[m + "el"])
            if self.ponta[lado] > .1:                       # a ponta da arma nunca fura o chão
                el = max(el, np.arcsin(np.clip((.05 - cen[1]) / self.ponta[lado], -1, 1)))
            g = v(np.sin(az) * np.cos(el), np.sin(el), np.cos(az) * np.cos(el))
            U, Fo, H = Q["upper_arm." + lado], Q["forearm." + lado], Q["hand." + lado]
            off = Q["punho." + lado] - H
            base = T["chest"] + R["chest"] @ (U - Q["chest"] + v(0, p["om"], 0))
            px, py, pz = self.polo_braco
            ini, polo = base, R["chest"] @ v((px + p[m + "c"]) * s, py + abs(p[m + "c"]) * .5, pz)
            l1, l2 = np.linalg.norm(Fo - U), np.linalg.norm(H - Fo)
            cot = base + (cen - base) * .5 + polo * .1
            for _ in range(40):
                ante = unit(cen - cot)
                ang = np.degrees(np.arccos(np.clip(ante @ g, -1, 1)))
                if ang < self.punho_min or ang > 180 - self.punho_min:   # abre o pulso só o que falta
                    n = np.cross(ante, g)
                    n = n if np.linalg.norm(n) > .05 else np.cross(ante, v(0, 1, 0))
                    g = rot(n, (self.punho_min - ang if ang < 90 else 180 - self.punho_min - ang) * .95) @ g
                up = cot - cen
                up = unit(up - g * (up @ g) + v(0, .02, 0))
                up = rot(g, p[m + "r"] * s) @ up
                up = unit(up - g * (up @ g))
                RH = np.stack([np.cross(up, g), up, g], 1)
                pul = cen - RH @ off
                exc = np.linalg.norm(pul - base) - (l1 + l2) * .985
                if exc > 0:                                 # ombro acompanha o alcance, até 9 cm
                    base = base + unit(pul - base) * min(exc, max(0, .09 - np.linalg.norm(base - ini)))
                sobra = np.linalg.norm(pul - base) - (l1 + l2) * .985
                if sobra > 0:                               # ainda longe: a mão recua até onde o braço chega
                    cen, pul = cen - unit(pul - base) * sobra, pul - unit(pul - base) * sobra
                    erros["recuo"] = max(erros.get("recuo", 0), sobra)
                k, f = dois_ossos(l1, l2, pul - base, polo)
                cot = base + k
            z1 = -unit(polo - unit(f) * (polo @ unit(f)))
            R["upper_arm." + lado] = quadro(k, z1) @ quadro(Fo - U, z0).T
            Rf = quadro(f - k, z1) @ quadro(H - Fo, z0).T
            # o antebraço acompanha metade da torção da mão: bracelete não quebra no pulso
            eixo = unit(f - k)
            a1, a2 = Rf @ z0, RH @ z0
            a1, a2 = a1 - eixo * (a1 @ eixo), a2 - eixo * (a2 @ eixo)
            if np.linalg.norm(a2) > .15:
                tor = np.degrees(np.arctan2(np.cross(a1, a2) @ eixo, a1 @ a2))
                Rf = rot(eixo, np.clip(tor * .55, -95, 95)) @ Rf
            R["forearm." + lado] = Rf
            R["hand." + lado] = R["punho." + lado] = RH
            T["upper_arm." + lado], T["forearm." + lado], T["hand." + lado] = base, cot, base + f
            T["punho." + lado] = T["hand." + lado] + RH @ off
            if "ombreira." + lado in JT:
                T["ombreira." + lado], R["ombreira." + lado] = base, meio_giro(R["chest"], R["upper_arm." + lado], .36)
            # ---- dedos: fecham em volta do eixo do punho
            fe = p[m + "f"]
            filho("dedos_1." + lado, rot((0, 0, 1), -s * (8 + 74 * fe)))
            filho("dedos_2." + lado, rot((0, 0, 1), -s * (12 + 88 * fe)))
            filho("polegar." + lado, rot((0, 0, 1), -s * (4 + 34 * fe)) @ rot((1, 0, 0), 8 + 34 * fe))
            erros["mao"] = max(erros.get("mao", 0), np.linalg.norm(base + f - pul))
        S = {}
        if self.depois:
            self.depois(R, T, p, S)
        for b in self.ossos:                                # osso sem regra própria segue o pai
            if b not in T and not any(b in q.todos for q in self.panos) and b not in self.saias:
                filho(b)
        G = R["Root"]
        for b in T:
            T[b] = G @ T[b]
            if b != "Root":
                R[b] = G @ R[b]
        return R, T, S
