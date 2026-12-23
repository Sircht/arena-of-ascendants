"""Peças de modelagem. As formas básicas são as mesmas da Vesper (ferramentas/vesper/malha.py);
aqui entram as que faltavam: mecha de cabelo, aro, engrenagem, gema, mão aberta com dedos.
Coordenadas do jogo: Y para cima, frente em +Z, lado ".R" em +X (convenção do repositório)."""
import importlib.util
import os
import numpy as np

_esp = importlib.util.spec_from_file_location("malha_base", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../vesper/malha.py"))
_base = importlib.util.module_from_spec(_esp)
_esp.loader.exec_module(_base)
v3, unit, Peca, loft, eixos, membro, tubo, bulbo, pena, painel, pano, espelhar = (
    getattr(_base, n) for n in ("v3", "unit", "Peca", "loft", "eixos", "membro", "tubo", "bulbo", "pena", "painel", "pano", "espelhar"))
X, Y, Z = v3(1, 0, 0), v3(0, 1, 0), v3(0, 0, 1)


def suave(P, n):
    """Curva lisa (Catmull-Rom) passando pelos pontos P, com n amostras."""
    P = np.asarray(P, float)
    Q = np.vstack([2 * P[0] - P[1], P, 2 * P[-1] - P[-2]])
    s = np.linspace(0, len(P) - 1, n)
    i = np.minimum(s.astype(int), len(P) - 2)
    t = (s - i)[:, None]
    a, b, c, d = Q[i], Q[i + 1], Q[i + 2], Q[i + 3]
    return .5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3)


def mecha(nome, pontos, larg, esp, fora, n=8, perfil=None, mats="cabelo", pesos=None, n_seg=6):
    """Mecha de cabelo: fita grossa e gordinha que afina na ponta. fora = para onde a face larga olha
    (vetor fixo ou função do ponto). perfil = largura relativa ao longo do fio."""
    C = suave(pontos, n)
    T = np.gradient(C, axis=0)
    perfil = perfil or ((0, .55), (.15, .92), (.45, 1.0), (.75, .72), (1, .04))
    an, w = [], []
    for i, c in enumerate(C):
        t, k = unit(T[i]), np.interp(i / (n - 1), *zip(*perfil))
        f = np.asarray(fora(c) if callable(fora) else fora, float)
        f = unit(f - t * (f @ t))
        an.append((c, np.cross(t, f) * larg * k, f * esp * (.25 + .75 * k), 2.0))
        w.append(pesos(c, i / (n - 1)) if callable(pesos) else pesos)
    return loft(nome, an, n_seg=n_seg, mats=mats, pesos=w, tampa=(True, False))


def aro(nome, c, a, b, r, mats="ouro", pesos=None, n=20, n_seg=6, achata=(1, 1)):
    """Anel fechado: c centro, a e b semieixos, r grossura do fio (achata = no plano, para fora do plano)."""
    p, L = Peca(nome), n_seg + 1
    nz = unit(np.cross(a, b))
    per = 2 * np.pi * (np.linalg.norm(a) + np.linalg.norm(b)) / 2
    for i in range(n + 1):
        t = 2 * np.pi * i / n
        o = np.asarray(a) * np.cos(t) + np.asarray(b) * np.sin(t)
        for k in range(L):
            q = 2 * np.pi * k / n_seg + np.pi / n_seg
            p.V.append(c + o + unit(o) * np.cos(q) * r * achata[0] + nz * np.sin(q) * r * achata[1])
            p.UV.append((per * i / n, 2 * np.pi * r * k / n_seg))
            p.W.append(pesos)
            p.C.append(0)
    for i in range(n):
        for k in range(n_seg):
            p.F.append((i * L + k, (i + 1) * L + k, (i + 1) * L + k + 1, i * L + k + 1))
            p.M.append(mats)
    return p.fechar()


def chapa(nome, contorno, c, a, b, esp, mats="ouro", pesos=None, chanfro=.12, furo=None):
    """Placa grossa recortada: contorno em (u, v), a e b os eixos, esp a meia espessura. A frente é a x b.
    furo = contorno interno (mesmo número de pontos) para virar moldura ou engrenagem vazada."""
    p = Peca(nome)
    C = np.asarray(contorno, float)
    n, nz = len(C), unit(np.cross(a, b))
    s = (np.linalg.norm(a) + np.linalg.norm(b)) / 2
    cen = C.mean(0)

    def anel(D, h, cor, desl=0.0):
        i0 = len(p.V)
        for u, v in D:
            p.V.append(c + np.asarray(a) * u + np.asarray(b) * v + nz * h)
            p.UV.append((u * s + desl, v * s))
            p.W.append(pesos)
            p.C.append(cor)
        return i0

    def tira(i0, i1):
        for k in range(n):
            p.F.append((i0 + k, i0 + (k + 1) % n, i1 + (k + 1) % n, i1 + k))
            p.M.append(mats)
    D = cen + (C - cen) * (1 - chanfro)
    if furo is None:
        for lado in (1, -1):
            f0 = len(p.F)
            m, r, z = anel(C, 0, (1 - lado) // 2), anel(C, esp * .45 * lado, (1 - lado) // 2), anel(D, esp * lado, (1 - lado) // 2)
            o = anel([cen], esp * lado, (1 - lado) // 2)
            tira(m, r)
            tira(r, z)
            for k in range(n):
                p.F.append((z + k, z + (k + 1) % n, o))
                p.M.append(mats)
            if lado < 0:
                p.F[f0:] = [q[::-1] for q in p.F[f0:]]
    else:
        E = np.asarray(furo, float)
        for lado in (1, -1):
            f0 = len(p.F)
            cor = (1 - lado) // 2
            m, r, z, w, y = anel(C, 0, cor), anel(C, esp * .5 * lado, cor), anel(C + (E - C) * .14, esp * lado, cor), anel(E + (C - E) * .14, esp * lado, cor), anel(E, 0, cor)
            for q in ((m, r), (r, z), (z, w), (w, y)):
                tira(*q)
            if lado < 0:
                p.F[f0:] = [q[::-1] for q in p.F[f0:]]
    return p.fechar()


def circulo(n, r=1.0, fase=0.0):
    t = np.linspace(0, 2 * np.pi, n, endpoint=False) + fase
    return np.stack([np.cos(t), np.sin(t)], 1) * r


def dentes(n, fundo=.80, larg=.46):
    """Contorno de engrenagem com n dentes retos; ponta em raio 1."""
    P = []
    for i in range(n):
        for f, r in ((-.5 * larg - .10, fundo), (-.5 * larg, 1.0), (.5 * larg, 1.0), (.5 * larg + .10, fundo)):
            t = 2 * np.pi * (i + f) / n
            P.append((np.cos(t) * r, np.sin(t) * r))
    return np.array(P)


def estrela(n=8, dentro=.34, longa=(1.0, .66)):
    """Rosa dos ventos: pontas longas e curtas alternadas."""
    P = []
    for i in range(n):
        t = 2 * np.pi * i / n + np.pi / 2
        P.append((np.cos(t) * longa[i % 2], np.sin(t) * longa[i % 2]))
        t += np.pi / n
        P.append((np.cos(t) * dentro, np.sin(t) * dentro))
    return np.array(P)


def gema(nome, c, a, b, alto, mats="gema", pesos=None):
    """Losango lapidado em relevo (a, b = meios eixos; sobe na direção a x b)."""
    n = unit(np.cross(a, b))
    return loft(nome, [(c, np.asarray(a), np.asarray(b), 2), (c + n * alto * .45, np.asarray(a) * .95, np.asarray(b) * .95, 2), (c + n * alto, np.asarray(a) * .42, np.asarray(b) * .42, 2)],
                n_seg=4, mats=mats, pesos=pesos)


def mao(H, P1, P2, esc=1.0, luva="luva", dedo="pele", s=".R", grosso=1.0):
    """Mão aberta do lado +X, palma para dentro (-X), polegar para a frente (+Z).
    H = punho; ossos: hand, dedos_1 (nó), dedos_2 (meio) e polegar. Feche com os números rf/lf da pose."""
    P, w = [], {"hand" + s: 1}
    k = esc
    P.append(loft("palma", [(H + v3(dx, y, z) * k, X * rx * k * grosso, Z * rz * k, 3.0) for y, dx, rx, rz, z in
                            ((.012, 0, .026, .030, 0), (-.020, -.001, .024, .037, .002), (-.055, -.003, .022, .044, .003), (-.088, -.003, .019, .043, .001), (-.098, -.003, .014, .038, 0))],
                  n_seg=8, mats=luva, pesos=[{"forearm" + s: .4, "hand" + s: .6}] + [w] * 4))
    d1, d2 = {"dedos_1" + s: 1}, {"dedos_2" + s: 1}
    meio = {"dedos_1" + s: .5, "dedos_2" + s: .5}
    for i, (z, l, r) in enumerate(((.033, .92, .0125), (.011, 1.04, .0132), (-.012, .97, .0127), (-.033, .78, .0112))):
        r *= grosso
        a, b = P1 + v3(0, .010, z) * k, P2 + v3(0, 0, z * 1.10) * k
        b = a + (b - a) * (.94 + .06 * l)
        c = b + v3(-.006, -.044 * l, z * .08) * k
        P.append(loft("dedo%d" % i, [(a, X * r * k * 1.05, Z * r * k, 2.6), (a * .5 + b * .5, X * r * k * 1.05, Z * r * k, 2.6), (b, X * r * k * 1.02, Z * r * k * .98, 2.6),
                                     (b * .4 + c * .6, X * r * k * .92, Z * r * k * .92, 2.6), (c, X * r * k * .5, Z * r * k * .55, 2.4)],
                      n_seg=6, mats=[luva if luva == dedo else luva, dedo, dedo, dedo], pesos=[{"hand" + s: .5, "dedos_1" + s: .5}, d1, meio, d2, d2]))
    pw = {"polegar" + s: 1}
    P.append(tubo("polegar", [H + v3(*q) * k for q in ((-.004, -.018, .026), (-.012, -.044, .052), (-.018, -.072, .064), (-.022, -.094, .066))], [r * k * grosso for r in (.017, .0165, .0145, .008)],
                  n_seg=6, expo=2.5, cima=(1, 0, 0), mats=[luva, dedo, dedo], pesos=[w, pw, pw, pw]))
    return P


def pano_em_volta(nome, P, esp, mats, pesos):
    """Igual a pano(), para grades que dão a volta no corpo com o ângulo crescendo de +Z para +X: o lado de fora é o da frente."""
    P = np.asarray(P, float)
    n = len(P) - 1
    return pano(nome, P[::-1], esp, mats, lambda i, j: pesos(n - i, j))
