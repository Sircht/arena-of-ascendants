"""Pose da Solenne: corpo com as contas da Vorana (IK de braço e perna, dedos) e a espingarda mandando nas duas mãos.
Espingarda: ax ay az = mão do gatilho (metros), aaz ael = para onde o cano aponta, ar = tomba de lado, abre = graus com que os
canos caem para recarregar. pega = quanto a outra mão segura os canos (0 solta e livre em rx..rg, 1 agarrada), pz = onde ela pega."""
import importlib.util
import os
import numpy as np
from modelo import J, F0, R0, mao

_s = importlib.util.spec_from_file_location("poses_vorana", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../vorana/poses.py"))
_m = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_m)
v, unit, rot, euler, quat, dequat, meio_giro, quadro, dois_ossos = (getattr(_m, k) for k in ("v", "unit", "rot", "euler", "quat", "dequat", "meio_giro", "quadro", "dois_ossos"))
LIVRE = {k: dict(x) for k, x in _m.GESTO.items()}
GATILHO = {"indicador": (30, 48), "medio": (58, 72), "anelar": (62, 74), "minimo": (64, 74), "polegar": (34, 30)}
TELHA = {"indicador": (34, 46), "medio": (38, 50), "anelar": (40, 52), "minimo": (42, 52), "polegar": (-24, 0)}
CABO, FORA_CABO = v(0, -.004, -.050), .046                  # onde a mão do gatilho fecha, na espingarda, e do meio da palma ao cabo
FORA_TELHA = .052


def dedos(R, T, lado, alvo, g=0.0, k=1.0):
    a = int(np.clip(np.floor(g), 0, 1))
    u = np.clip(g - a, 0, 1)
    tab = {d: tuple((LIVRE[a][d][i] * (1 - u) + LIVRE[a + 1][d][i] * u) * (1 - k) + alvo[d][i] * k for i in (0, 1)) for d in alvo}
    _m.GESTO = {0: tab, 1: tab, 2: tab}
    _m.dedos(R, T, lado, 0)
    _m.GESTO = LIVRE


def braco(R, T, lado, alvo, Rm, polo, om, erros, nome):
    """ombro, cotovelo e pulso até o alvo, com a mão já orientada em Rm."""
    Q, z0 = J, v(0, 0, 1)
    U, Fo, H = Q["upper_arm." + lado], Q["forearm." + lado], Q["hand." + lado]
    base = T["chest"] + R["chest"] @ (U - Q["chest"] + v(0, om, 0))
    l1, l2 = np.linalg.norm(Fo - U), np.linalg.norm(H - Fo)
    exc = np.linalg.norm(alvo - base) - (l1 + l2) * .99
    if exc > 0:                                             # ombro acompanha o alcance, até 8 cm
        base = base + unit(alvo - base) * min(exc, .08)
    k, f = dois_ossos(l1, l2, alvo - base, polo)
    z1 = -unit(polo - unit(f) * (polo @ unit(f)))
    R["upper_arm." + lado], R["forearm." + lado] = quadro(k, z1) @ quadro(Fo - U, z0).T, quadro(f - k, z1) @ quadro(H - Fo, z0).T
    R["hand." + lado] = Rm
    T["upper_arm." + lado], T["forearm." + lado], T["hand." + lado] = base, base + k, base + f
    s = v(1 if lado == "R" else -1, 1, 1)
    erros[nome] = max(erros.get(nome, 0), np.linalg.norm(base + f - alvo))
    erros["pulso_" + nome] = max(erros.get("pulso_" + nome, 0), np.degrees(np.arccos(np.clip(unit(f - k) @ (Rm @ (F0 * s)), -1, 1))))


def resolver(p, erros):
    er = {}
    R, T = _m.resolver(dict(p, gy=0, lx=-.3, ly=1.1, lz=.2, laz=0, lel=0, lr=0, lc=1, lg=0), er)
    erros["pe"] = max(erros.get("pe", 0), er["pe"])
    quadril = v(p["hx"], p["hy"] * .8, p["hz"])
    az, el = np.radians(p["aaz"]), np.radians(p["ael"])
    d = v(np.sin(az) * np.cos(el), np.sin(el), np.cos(az) * np.cos(el))
    ref = v(0, 1, 0) if abs(d[1]) < .95 else v(0, 0, -1)
    cima = rot(d, p["ar"]) @ unit(ref - d * (ref @ d))
    A = np.stack([np.cross(cima, d), cima, d], 1)
    pos = v(p["ax"], p["ay"], p["az"]) + quadril
    R["arma"], T["arma"] = A, pos - A @ CABO
    C = A @ rot((1, 0, 0), p["abre"])
    R["canos"], T["canos"] = C, T["arma"] + A @ (J["canos"] - J["arma"])
    R["boca"], T["boca"] = C, T["canos"] + C @ (J["boca"] - J["canos"])
    # mão do gatilho: dedos para a frente e para baixo, palma no lado do cabo
    e = v(-1, 1, 1)
    H = J["hand.L"]
    Rm = A @ quadro(v(0, -.60, .80), v(0, .80, .60)) @ quadro(F0 * e, R0).T
    toca = mao(.060, .002, FORA_CABO) * e
    braco(R, T, "L", pos - Rm @ (toca - H), Rm, R["chest"] @ v(-p["lc"], -.65, -.45), p["om"], erros, "gatilho")
    dedos(R, T, "L", GATILHO)
    # a outra mão: por baixo dos canos, palma para cima
    k = p["pega"]
    if k > .001:
        solta, Rs = T["hand.R"].copy(), R["hand.R"].copy()
        Rm = C @ quadro(v(-.62, .10, .78), v(.78, 0, .62)) @ quadro(F0, R0).T
        alvo = T["canos"] + C @ (v(0, -.026, p["pz"]) - v(0, .010, .175)) - Rm @ (mao(.062, 0, FORA_TELHA) - J["hand.R"])
        polo = R["chest"] @ v(p["rc"], -.65, -.45) * (1 - k) + R["chest"] @ v(.35, -1, -.10) * k
        braco(R, T, "R", solta + (alvo - solta) * k, meio_giro(Rs, Rm, k), polo, p["om"], erros if k > .99 else {}, "telha")
        dedos(R, T, "R", TELHA, p["rg"], k)
    for l in "RL":                                          # a ombreira acompanha só parte do braço
        R["ombreira." + l], T["ombreira." + l] = meio_giro(R["chest"], R["upper_arm." + l], .38), T["upper_arm." + l]
    G = rot((0, 1, 0), p["gy"])
    for b in T:
        T[b] = G @ T[b]
        R[b] = G @ R[b]
    R["Root"] = G
    return R, T
