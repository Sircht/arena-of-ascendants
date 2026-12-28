"""Pose do Mori: números -> rotação de cada osso. A arma manda: a pose diz onde está a pá (mão no cabo e para onde a
lâmina aponta) e onde está o caixão (alça e para onde a tampa olha); os braços vão atrás. Nada fura o chão.
Contas de rotação e IK são as mesmas da Vesper."""
import importlib.util
import os
import numpy as np
import modelo
from modelo import JUNTAS, J, PEGA, PA, ESCUDO

_s = importlib.util.spec_from_file_location("poses_vesper", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../vesper/poses.py"))
_m = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_m)
v, unit, rot, euler, quat, dequat, meio_giro, quadro, dois_ossos = (getattr(_m, k) for k in ("v", "unit", "rot", "euler", "quat", "dequat", "meio_giro", "quadro", "dois_ossos"))
PULSO = 68.0            # maior dobra do pulso em graus
# a Aurelia usa esta mesma pose com o pé e o osso da arma dela
PE = getattr(modelo, "PE", dict(meia=.15, tras=-.21, frente=.39, alto=.160))
OSSO_ARMA = getattr(modelo, "OSSO_ARMA", "pa")


def aponta(az, el):
    az, el = np.radians(az), np.radians(el)
    return v(np.sin(az) * np.cos(el), np.sin(el), np.cos(az) * np.cos(el))


def base_pa(az, el, giro):
    """colunas = (lado da lâmina, cabo para trás, face): a lâmina sai em -Y do osso."""
    d = aponta(az, el)
    ref = v(0, 1, 0) if abs(d[1]) < .80 else aponta(az, 0) * (1 if d[1] < 0 else -1)
    if .60 < abs(d[1]) < .80:                               # passagem macia entre as duas referências
        k = (abs(d[1]) - .60) / .20
        ref = unit(v(0, 1, 0) * (1 - k) + aponta(az, 0) * (1 if d[1] < 0 else -1) * k)
    n = rot(d, giro) @ unit(ref - d * (ref @ d))
    return np.stack([np.cross(-d, n), -d, n], 1)


def base_escudo(az, el, giro):
    """colunas = (largura, comprido para cima, tampa)."""
    n = aponta(az, el)
    ref = v(0, 1, 0) if abs(n[1]) < .92 else -aponta(az, 0) * np.sign(n[1])
    u = rot(n, giro) @ unit(ref - n * (ref @ n))
    return np.stack([np.cross(u, n), u, n], 1)


CANTOS_PA = [v(x * PA["meia_l"], -PA["centro"] - y * PA["meia_h"], 0) for x, y in ((-1, .4), (1, .4), (0, 1.10), (-1, -1), (1, -1))] + [v(0, -PA["pomo"], 0)]
CANTOS_CX = [v(x * ESCUDO["meia_l"], y * ESCUDO["meia_h"], ESCUDO["frente"]) for x, y in ((-.55, -1), (.55, -1), (-1, .46), (1, .46), (-.52, 1), (.52, 1))]


def mao(R, T, lado, base, pega, W, eixo, erros):
    """braço até o punho que segura o cabo (eixo) no ponto pega."""
    s = 1 if lado == "R" else -1
    U, Fo, H = J["upper_arm." + lado], J["forearm." + lado], J["hand." + lado]
    l1, l2 = np.linalg.norm(Fo - U), np.linalg.norm(H - Fo)
    pg = PEGA * v(s, 1, 1)
    ini = base
    baixo = unit(pega - base)
    for _ in range(4):                                      # a mão gira em volta do cabo até ficar na linha do antebraço
        y = baixo - eixo * (baixo @ eixo)
        y = -unit(y) if np.linalg.norm(y) > .05 else -unit(np.cross(eixo, R["chest"] @ v(1, 0, 0)))
        M = np.stack([np.cross(y, eixo), y, eixo], 1)
        alvo = pega - M @ pg
        base = ini
        exc = np.linalg.norm(alvo - base) - (l1 + l2) * .99
        if exc > 0:                                         # ombro acompanha o alcance, até 8 cm
            base = base + unit(alvo - base) * min(exc, .08)
        k, f = dois_ossos(l1, l2, alvo - base, W)
        baixo = unit(f - k)
    erro = np.linalg.norm(base + f - alvo)
    erros["mao"] = max(erros.get("mao", 0), erro)
    ang = np.degrees(np.arccos(np.clip(baixo @ -M[:, 1], -1, 1)))
    erros["pulso"] = max(erros.get("pulso", 0), ang)
    z0 = v(0, 0, 1)
    z1 = -unit(W - unit(f) * (W @ unit(f)))
    R["upper_arm." + lado], R["forearm." + lado] = quadro(k, z1) @ quadro(Fo - U, z0).T, quadro(f - k, z1) @ quadro(H - Fo, z0).T
    R["hand." + lado] = M
    T["upper_arm." + lado], T["forearm." + lado], T["hand." + lado] = base, base + k, base + f
    R["ombreira." + lado] = meio_giro(R["chest"], R["upper_arm." + lado], .30)
    T["ombreira." + lado] = base
    return base + f - alvo                                  # se faltou braço, a arma vem junto


def resolver(p, erros):
    R, T = {"Root": rot((0, 1, 0), p["gy"])}, {"Root": v(0, 0, 0)}
    Q = J
    hip = Q["hips"] + v(p["hx"], p["hy"], p["hz"])
    pes = {}
    for lado, k in (("R", "d"), ("L", "e")):
        b = "foot." + lado
        F = euler(p[k + "p"], p[k + "w"], 0)
        baixo = min((F @ v(sx * PE["meia"], -PE["alto"], z))[1] for sx in (-1, 1) for z in (PE["tras"], PE["frente"]))
        pes[lado] = (v(Q[b][0] + p[k + "x"], p[k + "y"] - baixo, Q[b][2] + p[k + "z"]), F)
    R["hips"] = euler(p["hp"], p["hw"], p["hr"])
    for _ in range(12):                                     # o quadril desce se a perna não alcança o pé
        falta = 0
        for lado in "RL":
            a = hip + R["hips"] @ (Q["thigh." + lado] - Q["hips"])
            L = np.linalg.norm(Q["shin." + lado] - Q["thigh." + lado]) + np.linalg.norm(Q["foot." + lado] - Q["shin." + lado])
            falta = max(falta, np.linalg.norm(pes[lado][0] - a) - L * .995)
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
    corpo = v(p["hx"], p["hy"] * .8, p["hz"])
    for lado in "RL":
        s = 1 if lado == "R" else -1
        A, B, C = Q["thigh." + lado], Q["shin." + lado], Q["foot." + lado]
        a = hip + R["hips"] @ (A - Q["hips"])
        polo = R["hips"] @ v(.35 * s, 0, 1) + pes[lado][1] @ v(0, 0, .8)
        k, f = dois_ossos(np.linalg.norm(B - A), np.linalg.norm(C - B), pes[lado][0] - a, polo)
        nf = unit(polo - unit(f) * (polo @ unit(f)))
        R["thigh." + lado], R["shin." + lado] = quadro(k, nf) @ quadro(B - A, z0).T, quadro(f - k, nf) @ quadro(C - B, z0).T
        R["foot." + lado] = pes[lado][1]
        T["thigh." + lado], T["shin." + lado], T["foot." + lado] = a, a + k, a + f
        erros["pe"] = max(erros.get("pe", 0), np.linalg.norm(a + f - pes[lado][0]))
        m = "r" if lado == "R" else "l"
        pega = v(p[m + "x"], p[m + "y"], p[m + "z"]) + (corpo if p[m + "solta"] < .5 else 0)
        M = (base_pa if m == "r" else base_escudo)(p[m + "az"], p[m + "el"], p[m + "r"])
        fundo = min((M @ c)[1] for c in (CANTOS_PA if m == "r" else CANTOS_CX)) + pega[1]
        chao = -p["enterra"] if m == "r" else .015
        if fundo < chao:                                    # ponta da arma nunca fura o chão (só quando a pose enterra)
            pega[1] += chao - fundo
        ombro = T["chest"] + R["chest"] @ (Q["upper_arm." + lado] - Q["chest"] + v(0, p["om"], 0))
        W = R["chest"] @ v(p[m + "c"] * s, -.55, -.55)
        eixo = -M[:, 1] if m == "r" else M[:, 0]
        falta = mao(R, T, lado, ombro, pega, W, eixo, erros)
        arma = OSSO_ARMA if m == "r" else "escudo"
        R[arma], T[arma] = M, pega + falta
    G = R["Root"]
    for b in T:
        T[b] = G @ T[b]
        if b != "Root":
            R[b] = G @ R[b]
    return R, T
