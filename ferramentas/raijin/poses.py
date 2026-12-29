"""Pose do Raijin: números -> rotação de cada osso. A pose diz onde cada pata pisa; escápula, cotovelo, joelho e jarrete vão atrás.
Letras: h quadril (x y z, p inclina, w gira, r tomba), s lombar, c peito, n pescoço, k cabeça (p w r), b boca aberta em graus;
arco = curva da coluna (positivo encolhe o corpo, negativo estica). Patas: fd fe frente direita e esquerda, td te trás; x y z em
volta do repouso, p = dobra da pata, a = ângulo do punho ou do jarrete. rp rw = cauda, rc = curva dela, jp = juba levantada.
Tambores: ts sobe, tl abre, tg gira."""
import importlib.util
import os
import numpy as np
from modelo import JUNTAS, J, N_TAMB

_s = importlib.util.spec_from_file_location("poses_vesper", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../vesper/poses.py"))
_m = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_m)
v, unit, rot, euler, quat, dequat, quadro, dois_ossos = (getattr(_m, k) for k in ("v", "unit", "rot", "euler", "quat", "dequat", "quadro", "dois_ossos"))
Z0 = v(0, 0, 1)


def resolver(p, erros):
    R, T = {"Root": rot((0, 1, 0), p["gy"])}, {"Root": v(0, 0, 0)}
    Q = J

    def filho(b, Rl):
        pai = JUNTAS[b][0]
        T[b], R[b] = T[pai] + R[pai] @ (Q[b] - Q[pai]), R[pai] @ Rl
    a = p["arco"]
    # o corpo gira em volta do meio: a coluna curva sem jogar o peito para longe
    R["hips"] = euler(p["hp"] - a * .55, p["hw"], p["hr"])
    T["hips"] = Q["hips"] + v(p["hx"], p["hy"] - .0030 * a, p["hz"] + .0022 * a)
    filho("spine", euler(p["sp"] + a * .55, p["sw"], p["sr"]))
    filho("chest", euler(p["cp"] + a * .55, p["cw"], p["cr"]))
    filho("neck", euler(p["np"] - a * .30, p["nw"], p["nr"]))
    filho("head", euler(p["kp"] - a * .20, p["kw"], p["kr"]))
    filho("jaw", rot((1, 0, 0), p["b"]))
    filho("juba_1", rot((1, 0, 0), p["jp"]))
    filho("juba_2", rot((1, 0, 0), p["jp"] * .8))
    for i in range(4):
        filho("cauda_%d" % (i + 1), euler(p["rp"] * (1.0 if i == 0 else .35) + p["rc"] * i, p["rw"] * (.5 + .4 * i), 0))
    for lado, s in (("R", 1), ("L", -1)):
        m = "d" if s > 0 else "e"
        for frente in (True, False):
            k = ("f" if frente else "t") + m
            b0, b1, b2, b3 = ["%s.%s" % (x, lado) for x in (("braco", "ante", "punho", "pata") if frente else ("coxa", "perna", "jarrete", "pe"))]
            pe = Q[b3] + v(p[k + "x"], p[k + "y"], p[k + "z"])
            Rp = euler(p[k + "p"], 0, 0)
            base_y = min((Rp @ v(0, -.085, z))[1] for z in (-.05, .12))
            pe[1] = max(pe[1], -base_y)
            Rm = euler(p[k + "a"], 0, 0)
            topo = pe - Rm @ (Q[b3] - Q[b2])
            if frente:                                      # a escápula desliza para a frente e para trás com a passada
                esc = "escapula." + lado
                filho(esc, euler(np.clip(-(p[k + "z"]) * 38, -26, 26), 0, 0))
                ini = T[esc] + R[esc] @ (Q[b0] - Q[esc])
                polo = R["chest"] @ v(.10 * s, -.1, -1)
            else:
                ini = T["hips"] + R["hips"] @ (Q[b0] - Q["hips"])
                polo = R["hips"] @ v(.10 * s, .1, 1)
            l1, l2 = np.linalg.norm(Q[b1] - Q[b0]), np.linalg.norm(Q[b2] - Q[b1])
            sobra = np.linalg.norm(topo - ini) - (l1 + l2) * .985
            if sobra > 0:                                   # pata longe demais: a canela deita até alcançar
                d = unit(topo - ini) * sobra
                topo, pe = topo - d, pe - d
                erros["recuo"] = max(erros.get("recuo", 0), sobra)
            kk, f = dois_ossos(l1, l2, topo - ini, polo)
            nf = unit(polo - unit(f) * (polo @ unit(f)))
            z1 = nf if not frente else -nf
            R[b0], R[b1] = quadro(kk, z1) @ quadro(Q[b1] - Q[b0], Z0).T, quadro(f - kk, z1) @ quadro(Q[b2] - Q[b1], Z0).T
            T[b0], T[b1], T[b2], T[b3] = ini, ini + kk, ini + f, pe
            R[b2], R[b3] = Rm, Rp
    q = v(p["hx"], p["hy"], p["hz"])
    for i in range(N_TAMB):
        s, t = (1, -1, 1, -1)[i], i // 2
        g = np.radians(p["tg"])
        c = v(s * (.46 + p["tl"]), 1.28 - .30 * t + p["ts"] + .030 * np.sin(np.radians(p["tf"]) + i * 1.7), -.02 - .26 * t)
        T["tamb_%d" % (i + 1)] = rot((0, 0, 1), np.degrees(g)) @ (c - v(0, 1.1, 0)) + v(0, 1.1, 0) + q
        R["tamb_%d" % (i + 1)] = rot((0, 0, 1), -s * 62) @ rot((1, 0, 0), 14)
    G = R["Root"]
    for b in list(T):
        T[b] = G @ T[b]
        if b != "Root":
            R[b] = G @ R[b]
    return R, T
