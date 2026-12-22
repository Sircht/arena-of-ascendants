"""Animação da Vesper: poses-chave escritas à mão por clipe. Fantasia: caçadora leve e baixa, lâmina
trai a direção do golpe, ataque seco e saída limpa. Tempo em segundos, ângulo em graus, medida em metros.
Chave = (tempo, facilidade, mudanças). Facilidades: s suave, a acelera, d freia, l reta, x estala.
Letras: h quadril, s lombar, c peito, k cabeça (p inclina, w gira, r tomba); r/l punho direito/esquerdo
(x y z, az el = para onde a lâmina aponta, r = giro do punho); d/e pé direito/esquerdo; gy = giro do corpo."""
import numpy as np
from modelo import JUNTAS, OSSOS, J, SAIAS
from poses import resolver, quat, rot, v
import tecido

FPS = 30
BASE = dict(hx=0, hy=-.085, hz=0, hp=9, hw=-16, hr=0, sp=5, sw=4, sr=0, cp=7, cw=6, cr=0, kp=-24, kw=6, kr=0, gy=0, om=0,
            rx=.45, ry=.95, rz=.10, raz=42, rel=-12, rr=48, lx=-.40, ly=1.05, lz=.32, laz=-14, lel=4, lr=48,
            dx=.05, dy=0, dz=-.20, dw=34, dp=0, ex=-.03, ey=0, ez=.20, ew=-4, ep=0)
CORRE = dict(BASE, hp=17, sp=8, cp=10, kp=-34, hy=-.13, hw=0, sw=0, cw=0, kw=0, rx=.47, ry=.93, rz=-.20, raz=140, rel=-6, rr=30,
             lx=-.20, ly=1.17, lz=.40, laz=52, lel=12, lr=30)


def facilita(t, e):
    return {"s": t * t * (3 - 2 * t), "a": t ** 2.4, "d": 1 - (1 - t) ** 2.4, "l": t, "x": 1 - (1 - t) ** 4}[e]


def serie(lista, base=BASE):
    """Chaves -> uma pose por quadro. None volta para a base; as mudanças acumulam."""
    K, ant = [], dict(base)
    for t, e, d in lista:
        ant = dict(base, gy=round(ant["gy"] / 360) * 360) if d is None else {**ant, **d}
        K.append((t, e, ant))
    out = []
    for i in range(round(K[-1][0] * FPS) + 1):
        t = i / FPS
        p = K[-1][2]
        for a, b in zip(K, K[1:]):
            if t <= b[0]:
                u = facilita((t - a[0]) / (b[0] - a[0]), b[1])
                p = {k: a[2][k] + (b[2][k] - a[2][k]) * u for k in a[2]}
                break
        out.append(dict(p))
    return out


def olhar(d, alvo=0):
    """A máscara fica no alvo: o pescoço desfaz o giro do tronco."""
    return dict(d, kw=np.clip(alvo - .92 * (d.get("hw", 0) + d.get("sw", 0) + d.get("cw", 0)), -68, 68))


def assar(poses, ciclo=False, vento=0.0):
    n, dt, erros = len(poses), 1 / FPS, {}
    S = [resolver(p, erros) for p in poses]
    # o pano é simulado sem o giro do corpo inteiro; o giro entra como força que abre e atrasa a capa
    giro = np.array([p["gy"] for p in poses], float)
    parado = [resolver(dict(p, gy=0), {}) for p in poses] if np.ptp(giro) > 1 else S
    X, saia = tecido.capa(parado, dt, vento, ciclo, giro), tecido.saiote(parado, dt, ciclo)
    if parado is not S:
        for i in range(n):
            X[i] = X[i] @ rot((0, 1, 0), giro[i]).T
    out = {b: (np.zeros((n, 3)), np.zeros((n, 4))) for b in OSSOS}
    for i, (R, T) in enumerate(S):
        tecido.ossos_capa(X[i], R, T)
        for k, (b, ang) in enumerate(SAIAS.items()):
            a = np.radians(ang)
            R[b] = R["hips"] @ rot(np.cross(v(0, 1, 0), v(np.sin(a), 0, np.cos(a))), -saia[i, k])
        for b in OSSOS:
            pai = JUNTAS[b][0]
            if pai is None:
                q = quat(R[b])
            else:
                out[b][0][i] = R[pai].T @ (T[b] - T[pai]) if b in T else J[b] - J[pai]
                q = quat(R[pai].T @ R[b])
            out[b][1][i] = -q if i and q @ out[b][1][i - 1] < 0 else q
    return np.arange(n) / FPS, out, erros


# ================================================================ CLIPES CONTÍNUOS
def parada(dur=2.4, base=BASE, forte=1.0):
    """Parada de caçadora: peso troca de perna devagar, lâminas respiram fora de fase, a máscara varre."""
    ps, n = [], round(dur * FPS)
    for i in range(n + 1):
        a = 2 * np.pi * i / n
        p = dict(base)
        p["hx"] += .020 * np.sin(a) * forte
        p["hy"] -= .012 * (1 - np.cos(2 * a - .5)) * .5 * forte
        p["hr"] += 1.4 * np.sin(a)
        p["cp"] -= 2.0 * np.sin(2 * a - .3) * forte
        p["cw"] += 3.0 * np.sin(a - .4)
        p["cr"] -= 1.6 * np.sin(a)
        p["kw"] += 5.0 * np.sin(a + .9)
        p["kp"] += 1.6 * np.sin(2 * a - .8)
        p["kr"] += 2.5 * np.sin(a - .7)
        p["om"] += .005 * np.sin(2 * a - .3)
        for m, f in (("r", 0), ("l", 1.3)):
            p[m + "y"] += .016 * np.sin(2 * a - .9 - f) * forte
            p[m + "x"] += .008 * np.sin(a - f)
            p[m + "el"] += 5 * np.sin(2 * a - 1.4 - f)
            p[m + "az"] += 4 * np.sin(a - 1 - f)
        ps.append(p)
    return ps


def corrida(T=.5333, passada=.44, apoio=.28, alt=.30):
    """Corrida rasante: tronco comprido para a frente, quase sem subir e descer, uma lâmina na guarda e a outra
    arrastando atrás. O pé toca com a frente da sola e sai rápido."""
    ps, n = [], round(T * FPS)
    for i in range(n + 1):
        f = (i / n) % 1.0
        p = dict(CORRE)
        for k, fase in (("d", 0.0), ("e", .5)):
            u, s = (f + fase) % 1.0, 1 if k == "d" else -1
            if u < apoio:
                t = u / apoio
                z, y, pit = passada * (1 - 2 * t), 0, 6 + 34 * max(0, (t - .45) / .55) ** 1.4
            else:
                t = (u - apoio) / (1 - apoio)
                z = -passada + 2 * passada * (t * t * (3 - 2 * t)) - .16 * np.sin(np.pi * min(1, t * 1.7)) * (t < .59)
                y = alt * np.sin(np.pi * t ** .85) * (1.12 - .45 * t)
                pit = 40 + 42 * np.sin(np.pi * t) if t < .5 else 82 + (-6 - 82) * ((t - .5) * 2) ** .8 + 12 * max(0, (t - .8) / .2)
            p[k + "z"], p[k + "y"], p[k + "p"], p[k + "w"], p[k + "x"] = z, y, pit, 5 * s, -.075 * s
        a = 2 * np.pi * f
        p["hy"] -= .022 * np.cos(2 * a - 2 * np.pi * .24)
        p["hw"] = -13 * np.cos(a)
        p["hr"] = 4 * np.sin(a + .4)
        p["sw"], p["cw"] = 6 * np.cos(a), 15 * np.cos(a)
        p["cr"] = -4 * np.sin(a + .4)
        p["kw"], p["kp"] = -8 * np.cos(a), p["kp"] + 2 * np.cos(2 * a - 1.6)
        c = np.cos(a - .35)
        p["rz"] += -.10 * c
        p["ry"] += .05 * c * c
        p["rx"] += .02 * c
        p["raz"] += 10 * c
        p["rel"] += 6 * np.sin(2 * a)
        p["lz"] += .05 * c
        p["lx"] -= .05 * c
        p["ly"] += .03 * np.sin(2 * a - .6)
        p["laz"] -= 8 * c
        ps.append(p)
    return ps


def tonta(dur=1.6):
    ps, n = [], round(dur * FPS)
    b = dict(BASE, hy=-.15, hp=12, sp=8, cp=16, kp=14, rx=.42, ry=.86, rz=.16, raz=24, rel=-34, lx=-.42, ly=.88, lz=.20, laz=-24, lel=-34, dx=.09, ex=-.10, dz=-.08, ez=.10)
    for i in range(n + 1):
        a = 2 * np.pi * i / n
        p = dict(b)
        p["hx"] += .055 * np.sin(a)
        p["hr"] += 5 * np.sin(a)
        p["cr"] += 6 * np.sin(a - .5)
        p["cp"] += 3 * np.sin(2 * a)
        p["kr"] += 15 * np.sin(a - 1)
        p["kw"] += 12 * np.cos(a - .8)
        p["rx"] += .04 * np.sin(a - .8)
        p["lx"] += .04 * np.sin(a - .8)
        ps.append(p)
    return ps


# ================================================================ GOLPES
# ---- M1 corte 1: lâmina direita desce do ombro direito para o quadril esquerdo. Impacto .20
CORTE1 = [(0, "s", {}),
          (.11, "d", olhar(dict(hw=14, sw=9, cw=26, cr=-6, hz=-.04, hy=-.09, hp=4, cp=0, rx=.52, ry=1.50, rz=-.08, raz=112, rel=46, rr=0, lx=-.30, ly=1.16, lz=.36, laz=30, lel=20, om=.02))),
          (.15, "s", dict(ry=1.53, rz=-.12, raz=122, cw=30)),
          (.20, "a", olhar(dict(hw=-8, sw=-3, cw=-8, cr=4, hz=.10, hy=-.15, hp=13, cp=12, rx=.16, ry=1.20, rz=.60, raz=12, rel=-4, ez=.36, dz=-.24, om=0))),
          (.25, "l", olhar(dict(hw=-16, sw=-8, cw=-30, hz=.13, hy=-.17, rx=-.28, ry=.98, rz=.46, raz=-64, rel=-16, lx=-.44, ly=1.10, lz=.02, laz=-70, lel=0))),
          (.31, "d", olhar(dict(hw=-20, sw=-10, cw=-38, rx=-.42, ry=.96, rz=.28, raz=-100, rel=-12, lx=-.50, ly=1.02, lz=-.12, laz=-100))),
          (.40, "s", dict(cw=-34, ry=.98)),
          (.66, "s", None)]
# ---- M1 corte 2: lâmina esquerda sobe do quadril esquerdo para o ombro direito. Impacto .20
CORTE2 = [(0, "s", {}),
          (.11, "d", olhar(dict(hw=-20, sw=-10, cw=-36, cr=5, hy=-.19, hz=.05, hp=14, cp=14, lx=-.54, ly=.86, lz=-.10, laz=-118, lel=-26, lr=0, rx=.02, ry=1.06, rz=.42, raz=-40, rel=6, ez=.24))),
          (.15, "s", dict(lz=-.14, laz=-128, cw=-39)),
          (.20, "a", olhar(dict(hw=-2, sw=2, cw=4, cr=-3, hz=.12, hy=-.12, hp=8, cp=6, lx=-.14, ly=1.20, lz=.60, laz=-8, lel=6, rx=.34, ry=1.0, rz=.24, raz=20, dz=.02, dy=.05))),
          (.25, "l", olhar(dict(hw=14, sw=8, cw=28, hz=.14, hy=-.08, cp=-2, lx=.26, ly=1.46, lz=.48, laz=58, lel=30, rx=.52, ry=.98, rz=-.06, raz=80, rel=-8, dy=0, dz=.10))),
          (.31, "d", olhar(dict(hw=20, sw=10, cw=36, lx=.38, ly=1.58, lz=.30, laz=92, lel=42, rx=.54, rz=-.16, raz=104))),
          (.40, "s", dict(cw=32)),
          (.66, "s", None)]
# ---- M1 giro final: agacha, abre as duas lâminas e roda uma volta inteira. Impacto .22
GIRO = [(0, "s", {}),
        (.10, "d", olhar(dict(gy=16, hw=8, sw=8, cw=26, hy=-.24, hp=10, cp=12, rx=.40, ry=1.14, rz=.18, raz=100, rel=4, rr=0, lx=.10, ly=1.02, lz=.42, laz=80, lel=0, lr=0, dx=.03, ex=-.03, dz=-.10, ez=.14))),
        (.16, "a", dict(gy=-10, hw=0, sw=-4, cw=0, kw=-20, rx=.60, ry=1.20, rz=.12, raz=84, rel=2, lx=-.56, ly=1.10, lz=.10, laz=-70, lel=0, hy=-.20)),
        (.22, "l", dict(gy=-100, cw=-12, sw=-6, kw=-26, rx=.62, raz=72, lx=-.62, laz=-104, hp=6, cp=4, dp=20, ep=10)),
        (.34, "l", dict(gy=-292, hy=-.16, dz=-.04, ez=.06, dp=24, ep=24)),
        (.42, "d", dict(gy=-352, kw=0, cw=-20, dp=0, ep=0, dz=-.22, ez=.24, hy=-.22)),
        (.50, "s", dict(gy=-362, cw=-14, hy=-.23, hp=12, cp=12, kp=-26)),
        (.80, "s", None)]
# ---- Q Corte em X: abre no alto, cruza as duas para baixo (.24) e descruza estourando para fora (.38)
ALTO = dict(hw=0, sw=0, cw=0, kw=0, rr=0, lr=0)
CORTEX = [(0, "s", {}),
          (.17, "d", dict(ALTO, hy=-.02, hz=-.06, hp=-4, sp=-6, cp=-14, kp=-2, rx=.44, ry=1.74, rz=.02, raz=38, rel=70, lx=-.44, ly=1.70, lz=.06, laz=-38, lel=70, om=.04, dp=18)),
          (.24, "a", dict(hy=-.18, hz=.15, hp=16, sp=8, cp=16, kp=-34, rx=.09, ry=1.24, rz=.62, raz=-32, rel=-2, lx=-.09, ly=1.13, lz=.58, laz=32, lel=-6, om=-.01, ez=.44, dz=-.26, dp=24)),
          (.28, "l", dict(hy=-.24, cp=24, kp=-42, rx=-.27, ry=1.04, rz=.42, raz=-72, rel=-10, lx=.27, ly=.88, lz=.40, laz=72, lel=-14)),
          (.33, "s", dict(hy=-.27, cp=26, rx=-.30, lx=.30, hz=.13)),
          (.38, "a", dict(hy=-.15, hz=.20, hp=8, sp=0, cp=2, kp=-22, rx=.34, ry=1.24, rz=.54, raz=26, rel=10, lx=-.34, ly=1.20, lz=.54, laz=-26, lel=10, ez=.48)),
          (.43, "d", dict(hy=-.10, hp=2, sp=-5, cp=-12, kp=-10, rx=.66, ry=1.42, rz=.06, raz=100, rel=22, lx=-.66, ly=1.40, lz=.06, laz=-100, lel=22, om=.03)),
          (.56, "s", dict(cp=-9, hy=-.12)),
          (.90, "s", None)]
# ---- E Marca da Morte: de lado, braço esquerdo estica e ergue a lâmina em pé na linha do alvo. Impacto .16
MARCA = [(0, "s", {}),
         (.07, "d", olhar(dict(hw=14, sw=6, cw=16, hy=-.12, lx=-.10, ly=1.34, lz=.30, laz=60, lel=50, lr=0, rx=.40, ry=1.0, rz=.0, raz=70))),
         (.16, "x", olhar(dict(hw=26, sw=12, cw=30, hz=.05, hy=-.10, hp=2, sp=0, cp=-3, kp=-14, lx=-.24, ly=1.44, lz=.64, laz=-14, lel=84, rx=.46, ry=1.08, rz=-.34, raz=140, rel=16, rr=0, ez=.32))),
         (.30, "s", dict(lel=78, ly=1.48, lz=.67)),
         (.42, "s", dict(lel=80)),
         (.70, "s", None)]
# ---- R some: fecha o corpo, lâminas cruzadas no peito, enrola na capa e afunda. Fim em .60
SOME = [(0, "s", {}),
        (.14, "d", dict(ALTO, hy=-.30, hp=22, sp=12, cp=24, kp=-8, rx=-.10, ry=1.20, rz=.32, raz=-40, rel=50, lx=.10, ly=1.12, lz=.36, laz=40, lel=50, dz=-.12, ez=.12)),
        (.34, "s", dict(gy=-180, hy=-.26, dp=16, ep=16)),
        (.52, "d", dict(gy=-360, hy=-.36, hp=26, cp=26, dp=0, ep=0)),
        (.60, "s", dict(hy=-.38))]
# ---- R corte 1: surge aberto e varre as duas lâminas da direita para a esquerda. Impacto .10
DANCA1 = [(0, "s", dict(ALTO, hw=22, sw=12, cw=32, kw=-60, hy=-.20, hp=10, cp=8, rx=.58, ry=1.34, rz=-.06, raz=110, rel=16, lx=.12, ly=1.22, lz=.46, laz=84, lel=10, ez=.30, dz=-.24)),
          (.05, "s", dict(cw=36, rz=-.10)),
          (.10, "a", dict(hw=0, sw=0, cw=-4, kw=4, hz=.12, rx=.26, ry=1.18, rz=.58, raz=16, rel=0, lx=-.26, ly=1.10, lz=.56, laz=-18, lel=0)),
          (.16, "l", dict(hw=-20, sw=-10, cw=-34, kw=56, hz=.14, rx=-.26, ry=1.10, rz=.48, raz=-66, rel=-4, lx=-.60, ly=1.02, lz=.06, laz=-100, lel=-4)),
          (.30, "d", dict(cw=-40, rx=-.34, rz=.38, raz=-86)),
          (.60, "s", None)]
# ---- R corte 2: gira para o lado, rasteira com a perna aberta e as lâminas baixas. Impacto .09
DANCA2 = [(0, "s", dict(ALTO, gy=-10, hy=-.30, hp=16, cp=14, kp=-30, rx=.50, ry=.86, rz=.10, raz=90, rel=-4, lx=-.46, ly=.80, lz=.18, laz=-50, lel=-4)),
          (.09, "a", dict(gy=-120, hy=-.42, hp=20, sp=8, cp=14, kp=-34, dx=.34, dz=-.10, dw=60, ex=.0, ez=.12, rx=.56, ry=.80, rz=.30, raz=50, rel=0, lx=-.40, ly=.76, lz=.44, laz=-30, lel=0)),
          (.17, "l", dict(gy=-196, rx=.50, raz=70, lx=-.58, lz=.10, laz=-90)),
          (.28, "d", dict(gy=-214, hy=-.40)),
          (.62, "s", dict(BASE, gy=-360))]
# ---- R corte 3, execução: salta e crava as duas lâminas juntas para baixo. Impacto .13
DANCA3 = [(0, "s", dict(ALTO, gy=-130, hy=-.10, hp=-4, cp=-10, kp=-10, rx=.30, ry=1.70, rz=.10, raz=10, rel=84, lx=-.30, ly=1.70, lz=.10, laz=-10, lel=84)),
          (.07, "d", dict(gy=-220, hy=.20, dy=.24, ey=.34, dz=-.24, ez=-.04, dp=50, ep=40, hp=-8, sp=-8, cp=-18, kp=-4, rx=.16, ry=1.90, rz=.06, rel=112, lx=-.16, ly=1.90, lz=.06, lel=112, om=.06)),
          (.13, "a", dict(gy=-240, hy=-.36, hz=.14, dy=0, ey=0, dz=-.40, ez=.34, dp=34, ep=0, hp=28, sp=14, cp=22, kp=-50, rx=.12, ry=.92, rz=.62, raz=-3, rel=-34, lx=-.12, ly=.92, lz=.62, laz=3, lel=-34, om=-.02)),
          (.19, "d", dict(hy=-.41, cp=27, kp=-54)),
          (.36, "s", dict(hy=-.39, cp=24)),
          (.86, "s", dict(BASE, gy=-360))]
# ---- Shift Passo Sombrio: sai da sombra rasante, mão esquerda quase no chão, a capa chega depois
PASSO = [(0, "s", dict(ALTO, hy=-.44, hz=.06, hp=36, sp=12, cp=16, kp=-52, rx=.40, ry=1.06, rz=-.42, raz=150, rel=24, lx=-.30, ly=.70, lz=.52, laz=-60, lel=8, dz=-.50, dp=44, ez=.36, dx=.04)),
         (.12, "d", dict(hy=-.40, hz=.10, dz=-.44, dp=36)),
         (.26, "s", dict(hy=-.24, hp=20, cp=12, kp=-34, rx=.48, ry=1.0, rz=-.20, raz=110, rel=6, lx=-.40, ly=.92, lz=.40, laz=-30, dz=-.30, dp=12)),
         (.50, "s", None)]
# ---- freada: a corrida morre no pé da frente, o tronco volta e a capa passa adiante
FREIA = [(0, "s", dict(CORRE, hy=-.17, hp=6, dz=-.22, ez=.34, ep=-10, hz=.0)),
         (.09, "d", dict(hy=-.20, hp=-4, sp=-3, cp=2, kp=-16, hz=.07, ez=.36, ep=0, rx=.52, rz=-.02, raz=80, lx=-.34, lz=.38, laz=10)),
         (.20, "s", dict(hy=-.13, hp=12, cp=9, hz=.03, ez=.28, rz=.10, raz=46)),
         (.42, "s", None)]
# ---- virada parada: dois passinhos rápidos na ponta do pé
VIRA = [(0, "s", {}),
        (.07, "d", dict(hy=-.05, ey=.07, ez=.06, ep=18, hr=3)),
        (.14, "s", dict(ey=0, ez=.16, ep=0, dy=.07, dz=-.06, dp=22, hr=-3, hy=-.10)),
        (.22, "s", dict(dy=0, dz=-.20, dp=0, hr=0)),
        (.36, "s", None)]
DANO = [(0, "s", {}),
        (.06, "x", dict(hz=-.11, hy=-.12, hp=-4, sp=-6, cp=-14, kp=16, cw=22, kw=12, rx=.54, ry=1.12, rz=.06, rel=20, lx=-.44, ly=1.22, lz=.20, lel=30, dz=-.30, om=.03)),
        (.16, "s", dict(hz=-.08, hy=-.17, cp=16, kp=6, cw=10, ry=.92, ly=.98, rel=-6, lel=0)),
        (.42, "s", None)]
MORTE = [(0, "s", {}),
         (.12, "x", dict(hz=-.14, hy=-.08, hp=-12, sp=-8, cp=-18, kp=-8, rx=.58, ry=1.30, rz=.0, raz=90, rel=30, lx=-.56, ly=1.36, lz=.05, laz=-90, lel=30, dz=-.30, ez=.10)),
         (.46, "a", dict(ALTO, hz=-.04, hy=-.56, hp=6, sp=8, cp=16, kp=18, rx=.42, ry=.96, rz=.26, raz=40, rel=-20, lx=-.40, ly=.92, lz=.28, laz=-40, lel=-20, dz=-.50, dp=66, ez=-.44, ep=66, om=0)),
         (.62, "s", dict(hy=-.53, cp=24, kp=24, cr=5)),
         (1.0, "a", dict(hy=-.87, hz=.10, hp=82, sp=3, cp=0, kp=-10, kw=36, cr=0, rx=.58, ry=.80, rz=.62, raz=50, rel=0, lx=-.52, ly=.80, lz=.84, laz=-20, lel=0, dz=-.70, dp=80, ez=-.68, ep=80)),
         (1.07, "d", dict(hy=-.84, hp=80)),
         (1.18, "s", dict(hy=-.87, hp=83)),
         (1.60, "s", {})]
# ---- seleção: gira as adagas para a guarda alta e assenta
def selecao():
    ps = parada(3.2, dict(BASE, hw=-6, hy=-.06, rx=.44, ry=1.02, rz=.24, raz=30, rel=10, lx=-.38, ly=1.14, lz=.36, laz=-10, lel=24), .9)
    return ps


CONTINUOS = {"idle": (parada, 0.0), "run": (corrida, 6.6), "stun": (tonta, 0.0), "selecao": (selecao, 0.0)}
GOLPES = {"corte1": CORTE1, "corte2": CORTE2, "giro_final": GIRO, "q_corte_x": CORTEX, "e_marca": MARCA, "ult_some": SOME, "ult_corte1": DANCA1, "ult_corte2": DANCA2,
          "ult_corte3": DANCA3, "passo_sombrio": PASSO, "freada": FREIA, "virada": VIRA, "hurt": DANO, "die": MORTE}


def todos():
    C = {}
    for nome in list(CONTINUOS) + list(GOLPES):
        ciclo = nome in CONTINUOS
        ps = CONTINUOS[nome][0]() if ciclo else serie(GOLPES[nome])
        t, o, er = assar(ps, ciclo, CONTINUOS[nome][1] if ciclo else (3.0 if nome == "freada" else 0.0))
        ruim = {k: round(float(x), 3) for k, x in er.items() if (k == "punho" and x < 19) or (k not in ("punho", "recuo") and x > .02) or (k == "recuo" and x > .12)}
        print("%-14s %.2fs %s" % (nome, t[-1], ruim or "mãos, punhos e pés certos"))
        C[nome] = (t, o)
    return C
