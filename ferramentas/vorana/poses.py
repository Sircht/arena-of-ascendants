"""Pose da Vorana: números -> rotação de cada osso. Braço vai até o pulso pedido, a mão aponta (az, el) e os dedos
fazem o gesto (pistola, aberta, punho). Contas de rotação e IK são as mesmas da Vesper."""
import importlib.util
import os
import numpy as np
from modelo import JUNTAS, J, F0, R0, DEDOS

_s = importlib.util.spec_from_file_location("poses_vesper", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../vesper/poses.py"))
_m = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_m)
v, unit, rot, euler, quat, dequat, meio_giro, quadro, dois_ossos = (getattr(_m, k) for k in ("v", "unit", "rot", "euler", "quat", "dequat", "meio_giro", "quadro", "dois_ossos"))
PULSO = 62.0            # maior dobra do pulso em graus

# gesto: dobra (1ª falange, 2ª falange) de cada dedo com o parâmetro g de 0 a 2
#        0 = mão solta     1 = pistola (indicador esticado, polegar em pé)     2 = mão aberta
GESTO = {
    0: {"indicador": (24, 34), "medio": (32, 42), "anelar": (38, 48), "minimo": (42, 50), "polegar": (18, 14)},
    1: {"indicador": (0, 0), "medio": (84, 88), "anelar": (88, 90), "minimo": (90, 90), "polegar": (-38, -8)},
    2: {"indicador": (-6, 6), "medio": (-2, 8), "anelar": (2, 10), "minimo": (4, 12), "polegar": (-22, 0)},
}


def dedos(R, T, lado, g):
    s = v(1 if lado == "R" else -1, 1, 1)
    F, N = F0 * s, np.cross(F0, R0) * s                     # N = para onde a palma olha
    N = N if N[0] * s[0] < 0 else -N
    dobra, abre = np.cross(F, N), np.cross(F, R0)
    a = int(np.clip(np.floor(g), 0, 1))
    k = np.clip(g - a, 0, 1)
    mao = "hand." + lado
    for d in list(DEDOS) + ["polegar"]:
        g1, g2 = (x + (y - x) * k for x, y in zip(GESTO[a][d], GESTO[a + 1][d]))
        b1, b2 = d + "_1." + lado, d + "_2." + lado
        if d == "polegar":
            # positivo fecha sobre a palma; negativo levanta como o cão da pistola
            Q1 = rot(dobra, g1) if g1 >= 0 else rot(abre, -g1)
            Q2 = rot(dobra, g2) if g2 >= 0 else rot(abre, -g2)
        else:
            Q1, Q2 = rot(dobra, g1), rot(dobra, g2)
        T[b1], R[b1] = T[mao] + R[mao] @ (J[b1] - J[mao]), R[mao] @ Q1
        T[b2], R[b2] = T[b1] + R[b1] @ (J[b2] - J[b1]), R[b1] @ Q2


def resolver(p, erros):
    R, T = {"Root": rot((0, 1, 0), p["gy"])}, {"Root": v(0, 0, 0)}
    Q = J
    hip = Q["hips"] + v(p["hx"], p["hy"], p["hz"])
    pes = {}
    for lado, k in (("R", "d"), ("L", "e")):
        b = "foot." + lado
        F = euler(p[k + "p"], p[k + "w"], 0)
        baixo = min((F @ v(sx * .07, -.140, z))[1] for sx in (-1, 1) for z in (-.12, .22))
        pes[lado] = (v(Q[b][0] + p[k + "x"], p[k + "y"] - baixo, Q[b][2] + p[k + "z"]), F)
    R["hips"] = euler(p["hp"], p["hw"], p["hr"])
    for _ in range(12):                                     # o quadril desce se a perna não alcança o pé
        falta = 0
        for lado in "RL":
            a = hip + R["hips"] @ (Q["thigh." + lado] - Q["hips"])
            L = np.linalg.norm(Q["shin." + lado] - Q["thigh." + lado]) + np.linalg.norm(Q["foot." + lado] - Q["shin." + lado])
            falta = max(falta, np.linalg.norm(pes[lado][0] - a) - L * .992)
        if falta <= 1e-4:
            break
        hip = hip - v(0, falta * 1.1, 0)
    T["hips"] = hip

    def filho(b, Rl):
        pai = JUNTAS[b][0]
        T[b], R[b] = T[pai] + R[pai] @ (Q[b] - Q[pai]), R[pai] @ Rl
    filho("spine", euler(p["sp"], p["sw"], p["sr"]))
    filho("chest", euler(p["cp"], p["cw"], p["cr"]))
    filho("head", euler(p["kp"], p["kw"], p["kr"]))
    z0 = v(0, 0, 1)
    for lado in "RL":
        s = 1 if lado == "R" else -1
        A, B, C = Q["thigh." + lado], Q["shin." + lado], Q["foot." + lado]
        a = hip + R["hips"] @ (A - Q["hips"])
        polo = R["hips"] @ v(.25 * s, 0, 1) + pes[lado][1] @ v(0, 0, .8)
        k, f = dois_ossos(np.linalg.norm(B - A), np.linalg.norm(C - B), pes[lado][0] - a, polo)
        nf = unit(polo - unit(f) * (polo @ unit(f)))
        R["thigh." + lado], R["shin." + lado] = quadro(k, nf) @ quadro(B - A, z0).T, quadro(f - k, nf) @ quadro(C - B, z0).T
        R["foot." + lado] = pes[lado][1]
        T["thigh." + lado], T["shin." + lado], T["foot." + lado] = a, a + k, a + f
        erros["pe"] = max(erros.get("pe", 0), np.linalg.norm(a + f - pes[lado][0]))
        # braço: pulso no alvo, mão na direção pedida, r = giro da mão (0 = polegar para cima)
        m = "r" if lado == "R" else "l"
        alvo = v(p[m + "x"], p[m + "y"], p[m + "z"]) + v(p["hx"], p["hy"] * .8, p["hz"])
        alvo[1] = max(alvo[1], .10)
        az, el = np.radians(p[m + "az"]), np.radians(p[m + "el"])
        g = v(np.sin(az) * np.cos(el), np.sin(el), np.cos(az) * np.cos(el))
        U, Fo, H = Q["upper_arm." + lado], Q["forearm." + lado], Q["hand." + lado]
        base = T["chest"] + R["chest"] @ (U - Q["chest"] + v(0, p["om"], 0))
        ini = base
        polo = R["chest"] @ v(p[m + "c"] * s, -.65, -.45)      # c = quanto o cotovelo abre para o lado
        l1, l2 = np.linalg.norm(Fo - U), np.linalg.norm(H - Fo)
        exc = np.linalg.norm(alvo - base) - (l1 + l2) * .99
        if exc > 0:                                         # ombro acompanha o alcance, até 7 cm
            base = base + unit(alvo - base) * min(exc, .07)
        sobra = np.linalg.norm(alvo - base) - (l1 + l2) * .99
        if sobra > 0:
            alvo = alvo - unit(alvo - base) * sobra
            erros["recuo"] = max(erros.get("recuo", 0), sobra)
        k, f = dois_ossos(l1, l2, alvo - base, polo)
        ante = unit(f - k)
        ang = np.degrees(np.arccos(np.clip(ante @ g, -1, 1)))
        if ang > PULSO:
            n = np.cross(ante, g)
            g = rot(n if np.linalg.norm(n) > .03 else v(0, 1, 0), PULSO) @ ante
            erros["pulso"] = max(erros.get("pulso", 0), ang - PULSO)
        z1 = -unit(polo - unit(f) * (polo @ unit(f)))
        R["upper_arm." + lado], R["forearm." + lado] = quadro(k, z1) @ quadro(Fo - U, z0).T, quadro(f - k, z1) @ quadro(H - Fo, z0).T
        ref = v(0, 1, 0) if abs(g[1]) < .93 else unit(R["chest"] @ v(0, .2, -1))
        up = unit(ref - g * (ref @ g))
        up = rot(g, p[m + "r"] * s) @ up
        F = F0 * v(s, 1, 1)
        R["hand." + lado] = quadro(g, up) @ quadro(F, R0).T
        # metade do giro da mão vai para o antebraço: a manga não torce no pulso
        T["upper_arm." + lado], T["forearm." + lado], T["hand." + lado] = base, base + k, base + f
        dedos(R, T, lado, p[m + "g"])
        erros["mao"] = max(erros.get("mao", 0), np.linalg.norm(base + f - alvo))
    G = R["Root"]
    for b in T:
        T[b] = G @ T[b]
        if b != "Root":
            R[b] = G @ R[b]
    return R, T
