"""Animação da Vorana: poses-chave escritas à mão por clipe. Fantasia: pistoleira de fogo, solta e atrevida.
Peso nos quadris, braço estala reto no tiro e o coice joga a mão para cima; o cabelo e a cauda chegam depois.
Chave = (tempo, facilidade, mudanças). Facilidades: s suave, a acelera, d freia, l reta, x estala.
Letras: h quadril, s lombar, c peito, k cabeça (p inclina, w gira, r tomba); r/l pulso direito/esquerdo do modelo
(x y z, az el = para onde os dedos apontam, r = giro da mão, c = cotovelo aberto, g = gesto: 0 solta, 1 pistola,
2 aberta); d/e pé; gy = giro do corpo inteiro."""
import numpy as np
from modelo import JUNTAS, OSSOS, J, CORRENTES
from poses import resolver, quat, v
import tecido

FPS = 30
# guarda: de lado, joelho solto, pistola do lado do fogo pronta na altura do peito, outra mão na cintura
BASE = dict(hx=.02, hy=-.055, hz=0, hp=2, hw=20, hr=-3, sp=2, sw=-6, sr=2, cp=2, cw=-6, cr=2, kp=-6, kw=-8, kr=-3, gy=0, om=0,
            rx=.36, ry=1.30, rz=.26, raz=-8, rel=38, rr=0, rc=.9, rg=1, lx=-.30, ly=1.06, lz=.05, laz=70, lel=-34, lr=20, lc=1.5, lg=0,
            dx=.03, dy=0, dz=-.12, dw=36, dp=0, ex=-.04, ey=0, ez=.13, ew=-10, ep=0)
CORRE = dict(BASE, hx=0, hy=-.10, hp=12, hw=0, hr=0, sp=6, sw=0, sr=0, cp=7, cw=0, cr=0, kp=-22, kw=0, kr=0,
             rx=.34, ry=1.16, rz=.0, raz=0, rel=10, rg=1, rc=.8, lx=-.34, ly=1.16, lz=.0, laz=0, lel=10, lr=0, lg=1, lc=.8)
# mira: os dois braços prontos para atirar
MIRA = dict(BASE, hw=14, sw=-4, cw=-6, kw=-3, hp=4, cp=4, rx=.20, ry=1.44, rz=.50, raz=-6, rel=4, lx=-.24, ly=1.36, lz=.34, laz=8, lel=14, lr=0, lg=1, lc=.9)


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
    """O rosto fica no alvo: o pescoço desfaz o giro do tronco."""
    return dict(d, kw=np.clip(alvo - .92 * (d.get("hw", 0) + d.get("sw", 0) + d.get("cw", 0)), -65, 65))


def assar(poses, ciclo=False, vento=0.0):
    n, erros = len(poses), {}
    S = [resolver(p, erros) for p in poses]
    tecido.simular(S, 1 / FPS, vento, ciclo)
    out = {b: (np.zeros((n, 3)), np.zeros((n, 4))) for b in OSSOS}
    for i, (R, T) in enumerate(S):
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
    """Gingado: o quadril balança no ritmo, a pistola quica no pulso, a cabeça marca o tempo."""
    ps, n = [], round(dur * FPS)
    for i in range(n + 1):
        a = 2 * np.pi * i / n
        p = dict(base)
        p["hx"] += .026 * np.sin(a) * forte
        p["hy"] -= .016 * (1 - np.cos(2 * a - .5)) * .5 * forte
        p["hr"] += 3.2 * np.sin(a) * forte
        p["cp"] -= 2.0 * np.sin(2 * a - .3) * forte
        p["cw"] += 3.5 * np.sin(a - .4)
        p["cr"] -= 3.0 * np.sin(a)
        p["kw"] += 5.0 * np.sin(a + .9)
        p["kr"] += 3.5 * np.sin(a - .7)
        p["kp"] += 1.8 * np.sin(2 * a - .8)
        p["ry"] += .020 * np.sin(2 * a - .9) * forte
        p["rel"] += 7 * np.sin(2 * a - 1.5)
        p["raz"] += 5 * np.sin(a - 1)
        p["ly"] += .008 * np.sin(2 * a - .6)
        ps.append(p)
    return ps


def corrida(T=.5333, passada=.42, apoio=.29, alt=.27, base=CORRE, braco=1.0):
    """Corrida leve e quicada, joelho alto, tronco girando, as duas mãos em pistola."""
    ps, n = [], round(T * FPS)
    for i in range(n + 1):
        f = (i / n) % 1.0
        p = dict(base)
        for k, fase in (("d", 0.0), ("e", .5)):
            u, s = (f + fase) % 1.0, 1 if k == "d" else -1
            if u < apoio:
                t = u / apoio
                z, y, pit = passada * (1 - 2 * t), 0, -4 + 40 * max(0, (t - .45) / .55) ** 1.4
            else:
                t = (u - apoio) / (1 - apoio)
                z = -passada + 2 * passada * (t * t * (3 - 2 * t)) - .13 * np.sin(np.pi * min(1, t * 1.7)) * (t < .59)
                y = alt * np.sin(np.pi * t ** .85) * (1.12 - .45 * t)
                pit = 36 + 36 * np.sin(np.pi * t) if t < .5 else 72 + (-10 - 72) * ((t - .5) * 2) ** .8 + 6 * max(0, (t - .8) / .2)
            p[k + "z"], p[k + "y"], p[k + "p"], p[k + "w"], p[k + "x"] = z, y, pit, 7 * s, -.085 * s
        a = 2 * np.pi * f
        p["hy"] -= .034 * np.cos(2 * a - 2 * np.pi * .24)
        p["hw"] += -13 * np.cos(a)
        p["hr"] += 5 * np.sin(a + .4)
        p["sw"], p["cw"] = p["sw"] + 6 * np.cos(a), p["cw"] + (15 if braco else 8) * np.cos(a)
        p["cr"] += -4 * np.sin(a + .4)
        p["kw"] += -8 * np.cos(a) if braco else -1 * np.cos(a)
        p["kp"] += 2 * np.cos(2 * a - 1.6)
        c = np.cos(a - .25)
        if braco:
            for m, s in (("r", -1), ("l", 1)):              # braço oposto à perna
                p[m + "z"] += (.24 * c * s + .06) * braco
                p[m + "y"] += (.12 * c * s) * braco
                p[m + "x"] -= .08 * max(0, c * s) * (1 if m == "r" else -1)
                p[m + "el"] += (34 * c * s) * braco
        else:
            p["ry"] += .016 * np.sin(2 * a - .6)
            p["ly"] += .016 * np.sin(2 * a - .9)
        ps.append(p)
    return ps


def mirando():
    b = dict(CORRE, hp=8, sp=3, cp=3, kp=-12, hw=8, sw=-2, cw=-6)
    b.update({k: MIRA[k] for k in MIRA if k[0] in "rl" and k not in ("rr",)})
    return corrida(base=b, braco=0)


def tonta(dur=1.6):
    ps, n = [], round(dur * FPS)
    b = dict(BASE, hw=0, sw=0, cw=0, hy=-.12, hp=8, sp=6, cp=12, kp=12, kw=0, rx=.40, ry=1.00, rz=.16, raz=10, rel=-46, rg=0, lx=-.40, ly=1.00, lz=.14, laz=-10, lel=-46, lr=0, lc=.8, dx=.05, ex=-.06, dz=-.06, ez=.08)
    for i in range(n + 1):
        a = 2 * np.pi * i / n
        p = dict(b)
        p["hx"] += .055 * np.sin(a)
        p["hr"] += 5 * np.sin(a)
        p["cr"] += 6 * np.sin(a - .5)
        p["cp"] += 3 * np.sin(2 * a)
        p["kr"] += 15 * np.sin(a - 1)
        p["kw"] += 14 * np.cos(a - .8)
        p["rx"] += .04 * np.sin(a - .8)
        p["lx"] += .04 * np.sin(a - .8)
        ps.append(p)
    return ps


def giro_ult(voltas=1, T=.6):
    """Pião da ult: braços abertos em pistola, uma volta a cada .60 s. O mesmo relógio manda nos tiros da simulação."""
    ps, n = [], round(T * voltas * FPS)
    for i in range(n + 1):
        t = i / n
        a = 2 * np.pi * t * voltas
        p = dict(BASE, hw=0, sw=0, cw=0, kw=0, hr=0, sr=0, cr=0, kr=0, gy=-360 * voltas * t, hy=-.07 + .02 * np.sin(2 * a), hp=2, sp=-3, cp=-6, kp=-4)
        p.update(rx=.12, ry=1.46, rz=.56, raz=0, rel=2, rr=0, rc=.8, rg=1, lx=-.12, ly=1.44, lz=-.52, laz=180, lel=6, lr=0, lc=.8, lg=1)
        p["cw"], p["kw"] = 24, -24
        p["hx"], p["hz"] = 0, 0
        p["ry"] += .05 * np.sin(2 * a)
        p["ly"] -= .05 * np.sin(2 * a)
        p.update(dx=-.05, dz=-.08, dw=20, dp=26, ex=.05, ez=.08, ew=-20, ep=26, dy=.03 * max(0, np.sin(2 * a)), ey=.03 * max(0, -np.sin(2 * a)))
        ps.append(p)
    return ps


# ---- R: uma volta completa no dash (0,34 s), seguida de recuperação (0,14 s).
# A raiz só gira; o deslocamento horizontal é exclusivamente o da simulação.
# O giro da raiz é C1, separado das poses para que o corpo não pare em cada chave.
def giro_dash():
    ps = serie(GIRO_DASH)
    dur, entrada, saida = .34, .045, .065
    integral = dur - (entrada + saida) / 2
    for i, p in enumerate(ps):
        t = min(i / FPS, dur)
        if t < entrada:
            d = t*t / (2*entrada)
        elif t <= dur - saida:
            d = t - entrada/2
        else:
            d = integral - (dur-t)**2 / (2*saida)
        p["gy"] = -360 * d / integral
    return ps


# Antecipação baixa, pistolas abrem em diagonais opostas, perna livre recolhe,
# depois pisa e absorve a parada. Os braços e a cabeça chegam em tempos distintos.
GIRO_DASH = [
    (0, "s", dict(BASE, hy=-.13, hw=30, sw=7, cw=12, kw=-35, hp=12, sp=7, cp=6, kp=-15,
        rx=.23, ry=1.36, rz=.29, raz=18, rel=20, rc=1.1, lx=-.36, ly=1.26, lz=.32,
        laz=-90, lel=0, lg=1, lr=0, dx=.05, dz=-.16, ex=-.06, ez=.18)),
    (.067, "d", dict(hy=-.08, hw=14, sw=4, cw=-17, kw=-12, hp=6, sp=-3, cp=-5, kp=-5, hr=-8, cr=8,
        rx=.56, ry=1.44, rz=.29, raz=52, rel=8, lx=-.58, ly=1.34, lz=-.23, laz=-116, lel=-6,
        dx=-.05, dz=-.12, dp=24, ex=-.03, ez=.17, ey=.12, ep=28)),
    (.133, "s", dict(hy=-.025, hw=-8, sw=8, cw=19, kw=-18, hp=-3, sp=-5, cp=-8, kp=-3, hr=-11, cr=6,
        rx=.61, ry=1.37, rz=.19, raz=70, rel=0, lx=-.55, ly=1.50, lz=-.13, laz=-100, lel=19,
        dx=-.055, dz=-.10, dp=36, ex=.015, ez=.04, ey=.26, ep=43)),
    (.20, "s", dict(hy=-.05, hw=-15, sw=-4, cw=10, kw=12, hp=4, sp=0, cp=-6, kp=-5, hr=9, cr=-8,
        rx=.55, ry=1.51, rz=-.15, raz=105, rel=22, lx=-.58, ly=1.35, lz=.25, laz=-63, lel=0,
        dx=-.02, dz=-.05, dy=.13, dp=35, ex=-.02, ez=.13, ey=0, ep=20)),
    (.267, "s", dict(hy=-.085, hw=8, sw=5, cw=-15, kw=-9, hp=8, sp=4, cp=4, kp=-10, hr=5, cr=-4,
        rx=.57, ry=1.43, rz=.23, raz=65, rel=3, lx=-.56, ly=1.25, lz=-.19, laz=-110, lel=-10,
        dx=.04, dz=-.14, dy=.04, dp=21, ex=-.04, ez=.19, ep=0)),
    (.333, "d", dict(hy=-.17, hw=-8, sw=-5, cw=-8, kw=16, hp=15, sp=7, cp=9, kp=-18, hr=0, cr=0,
        rx=.33, ry=1.30, rz=.32, raz=30, rel=-6, lx=-.36, ly=1.25, lz=.34, laz=-20, lel=5,
        dx=.06, dz=-.19, dy=0, dp=0, ex=-.06, ez=.22, ep=0)),
    (.40, "s", dict(hy=-.095, hw=8, sw=-3, cw=-8, kw=-3, hp=6, sp=3, cp=1, kp=-9,
        rx=.30, ry=1.42, rz=.25, raz=7, rel=32, lx=-.29, ly=1.13, lz=.11, laz=35, lel=-18, lg=.45,
        dx=.035, dz=-.14, ex=-.045, ez=.15)),
    (.50, "s", None),
]


# ================================================================ GOLPES
# ---- M1: tiros alternados. A mão estala à frente (.067), o coice joga o cano para cima, volta à mira
def tiro(m, o, s):
    """m = mão que atira, o = outra, s = +1 lado do fogo."""
    k = lambda pref, **q: {pref + a: b for a, b in q.items()}
    frente = {**k(m, x=.10 * s, y=1.47, z=.63, az=-1 * s, el=0, r=0, c=.7, g=1), **k(o, x=-.27 * s, y=1.24, z=.18, az=0, el=34, r=0, c=.9, g=1)}
    ini = {**k(m, x=.24 * s, y=1.40, z=.30, az=-2 * s, el=16, r=0, c=.9, g=1), **k(o, x=-.26 * s, y=1.26, z=.24, az=0, el=26, r=0, c=.9, g=1)}
    coice = {**k(m, x=.17 * s, y=1.60, z=.40, az=0, el=58, r=0, c=1.0)}
    volta = {**k(m, x=.18 * s, y=1.45, z=.46, az=-3 * s, el=8, r=0, c=.9)}
    return [(0, "s", olhar(dict(ini, hw=6 * s, sw=0, cw=4 * s, hr=0, hp=3, cp=3, kp=-6))),
            (.067, "x", olhar(dict(frente, hw=-8 * s, sw=-6 * s, cw=-24 * s, hz=.05, hp=6, cp=5, kp=-9, hy=-.09))),
            (.133, "d", olhar(dict(coice, hw=-3 * s, sw=-2 * s, cw=-8 * s, hz=-.02, hp=0, cp=-4, kp=0, hy=-.06, om=.015))),
            (.27, "s", olhar(dict(volta, hw=-4 * s, sw=-3 * s, cw=-10 * s, hz=0, hp=3, cp=3, kp=-6, om=0))),
            (.42, "s", {}),
            (.70, "s", None)]


TIRO_D, TIRO_E = tiro("r", "l", 1), tiro("l", "r", -1)
# ---- Q Tiro Engatilhado: puxa o cão com o polegar junto ao rosto, junta as mãos e dispara a carga. Impacto .27
ENGATILHA = [(0, "s", olhar(dict(rx=.20, ry=1.52, rz=.26, raz=0, rel=40, lx=-.10, ly=1.40, lz=.30, laz=20, lel=30, lg=0, lr=0, lc=.9))),
             (.14, "d", olhar(dict(hw=26, sw=10, cw=22, hz=-.08, hy=-.13, hp=0, cp=-5, kp=-4, rx=.22, ry=1.55, rz=.16, raz=-4, rel=12, rc=1.2, lx=.04, ly=1.50, lz=.30, laz=30, lel=14, lg=.4, dz=-.26, dp=0, ez=.22))),
             (.21, "s", dict(hz=-.10, hy=-.15, rz=.12, ry=1.54)),
             (.27, "x", olhar(dict(hw=0, sw=-4, cw=-16, hz=.12, hy=-.13, hp=10, cp=8, kp=-16, rx=.06, ry=1.46, rz=.70, raz=0, rel=0, rc=.7, lx=-.05, ly=1.40, lz=.52, laz=8, lel=14, lg=.3, ez=.34, dp=26))),
             (.36, "d", olhar(dict(hw=10, sw=6, cw=14, hz=-.10, hy=-.05, hp=-6, sp=-5, cp=-12, kp=6, rx=.22, ry=1.78, rz=.22, raz=4, rel=74, rc=1.1, lx=-.34, ly=1.30, lz=.20, laz=-40, lel=20, lg=2, om=.03, ez=.26, dp=0))),
             (.50, "s", olhar(dict(hz=-.04, hy=-.07, cp=-4, hp=0, kp=-2, rx=.20, ry=1.62, rz=.30, rel=52, om=0))),
             (.85, "s", None)]
# ---- E Aro de Fogo: roda no calcanhar e varre o chão com o dedo, o fogo sobe em volta. Impacto .20
ARO = [(0, "s", dict(hw=0, sw=0, cw=0, kw=0)),
       (.08, "d", dict(gy=34, cw=22, kw=-30, hy=-.20, hp=12, cp=10, kp=-14, rx=.40, ry=1.04, rz=.06, raz=60, rel=-24, lx=-.10, ly=1.20, lz=.34, laz=40, lel=0, lg=1, lr=0, lc=.8, dz=-.10, ez=.12)),
       (.20, "a", dict(gy=-150, cw=0, kw=0, hy=-.24, hp=6, cp=4, rx=.60, ry=1.04, rz=.18, raz=74, rel=-22, lx=-.58, ly=1.22, lz=-.04, laz=-90, lel=8, dp=26, ep=20)),
       (.34, "l", dict(gy=-300, hy=-.16)),
       (.44, "d", dict(gy=-360, hy=-.05, hp=-4, cp=-10, kp=4, rx=.50, ry=1.66, rz=.12, raz=60, rel=58, rg=2, lx=-.50, ly=1.62, laz=-60, lel=56, lg=2, dp=0, ep=0, dz=-.12, ez=.13, om=.02)),
       (.56, "s", dict(cp=-7)),
       (.90, "s", None)]
# ---- R Pião de Fogo, entrada: encolhe, cruza as pistolas no peito e estoura para fora. Impacto .33
LIGA = [(0, "s", dict(hw=0, sw=0, cw=0, kw=0, hr=0, cr=0, kr=0)),
        (.22, "d", dict(hy=-.27, hp=20, sp=10, cp=20, kp=8, rx=-.08, ry=1.34, rz=.30, raz=-40, rel=54, lx=.08, ly=1.28, lz=.34, laz=40, lel=54, lg=1, lr=0, rc=1.0, lc=1.0, dz=-.08, ez=.08, dx=.02, ex=-.02)),
        (.27, "s", dict(hy=-.29)),
        (.33, "x", dict(hy=.08, dy=.12, ey=.16, dp=36, ep=30, hp=-6, sp=-6, cp=-16, kp=-10, rx=.62, ry=1.62, rz=.10, raz=86, rel=16, lx=-.62, ly=1.62, lz=.10, laz=-86, lel=16, om=.04)),
        (.45, "a", dict(hy=-.12, dy=0, ey=0, dp=10, ep=10, gy=-60, cp=-8)),
        (.60, "s", dict(giro_ult()[0], gy=-360))]
# ---- Shift Risca-Fósforo: mergulha rasante com o dedo de trás riscando o chão
RISCA = [(0, "s", dict(hw=-20, sw=-4, cw=-14, kw=36, hy=-.36, hz=.06, hp=32, sp=10, cp=12, kp=-44, rx=.40, ry=.66, rz=-.34, raz=160, rel=-26, rr=0, rc=.6, lx=-.16, ly=1.20, lz=.48, laz=0, lel=6, lg=1, lr=0, lc=.8, dz=-.52, dp=52, ez=.36, dx=.0, ew=0, dw=10)),
         (.12, "d", dict(hy=-.33, hz=.10, dz=-.46, dp=44, ry=.62)),
         (.24, "s", dict(hy=-.18, hp=12, sp=4, cp=2, kp=-18, hw=6, cw=-6, kw=0, rx=.32, ry=1.30, rz=.20, raz=0, rel=48, dz=-.26, dp=12, ez=.28)),
         (.50, "s", None)]
# ---- freada: o corpo passa do pé da frente e volta, o cabelo passa por cima do ombro
FREIA = [(0, "s", dict(CORRE, hy=-.14, hp=4, dz=-.20, ez=.32, ep=-14)),
         (.09, "d", dict(hy=-.17, hp=-7, sp=-4, cp=-3, kp=-6, hz=.05, ez=.34, ep=0, rx=.44, ry=1.24, rz=.10, rel=20, lx=-.44, ly=1.26, lz=.10, lel=20)),
         (.20, "s", dict(hy=-.10, hp=5, cp=5, hz=.02, ez=.24)),
         (.42, "s", None)]
VIRA = [(0, "s", {}),
        (.07, "d", dict(hy=-.03, ey=.07, ez=.05, ep=18, hr=3)),
        (.14, "s", dict(ey=0, ez=.12, ep=0, dy=.07, dz=-.04, dp=22, hr=-4, hy=-.08)),
        (.22, "s", dict(dy=0, dz=-.12, dp=0, hr=-3)),
        (.36, "s", None)]
DANO = [(0, "s", {}),
        (.06, "x", dict(hz=-.11, hy=-.09, hp=-6, sp=-6, cp=-14, kp=14, cw=16, kw=12, rx=.48, ry=1.36, rz=.10, rel=50, rg=2, lx=-.44, ly=1.30, lz=.20, laz=-20, lel=30, lg=2, dz=-.26, om=.03)),
        (.16, "s", dict(hz=-.07, hy=-.14, cp=12, kp=6, cw=4, ry=1.10, ly=1.08, rel=4, lel=0)),
        (.42, "s", None)]
# ---- morte: joelhos, a chama do dedo apaga, cai de lado para a frente
MORTE = [(0, "s", {}),
         (.12, "x", dict(hz=-.13, hy=-.06, hp=-12, sp=-8, cp=-16, kp=-8, rx=.54, ry=1.50, rz=.0, raz=70, rel=50, rg=2, lx=-.52, ly=1.46, lz=.05, laz=-70, lel=40, lg=2, lc=.8, dz=-.24, ez=.08)),
         (.46, "a", dict(hw=0, sw=0, cw=0, kw=0, hz=-.04, hy=-.54, hp=4, sp=6, cp=12, kp=16, rx=.40, ry=1.02, rz=.24, raz=20, rel=-30, rg=0, lx=-.38, ly=1.00, lz=.24, laz=-20, lel=-30, lg=0, dz=-.46, dp=66, ez=-.42, ep=66)),
         (.62, "s", dict(hy=-.51, cp=20, kp=22, cr=5)),
         (1.0, "a", dict(hy=-.84, hz=.10, hp=80, sp=3, cp=0, kp=-10, kw=40, cr=0, rx=.52, ry=.84, rz=.66, raz=40, rel=0, lx=-.46, ly=.84, lz=.86, laz=-10, lel=0, dz=-.68, dp=80, ez=-.64, ep=80)),
         (1.07, "d", dict(hy=-.81, hp=78)),
         (1.18, "s", dict(hy=-.84, hp=81)),
         (1.60, "s", {})]


# ---- seleção: sopra a fumaça do dedo e volta para a guarda
def selecao():
    b = dict(BASE, rx=.13, ry=1.56, rz=.30, raz=-32, rel=66, rc=1.0)
    ini, fim = parada(3.2, BASE, .9), parada(3.2, b, .9)
    out = []
    for i, (p, q) in enumerate(zip(ini, fim)):
        t = i / FPS
        u = facilita(np.clip((t - .7) / .35, 0, 1), "s") * (1 - facilita(np.clip((t - 2.2) / .4, 0, 1), "s"))
        out.append({k: p[k] + (q[k] - p[k]) * u for k in p})
        out[-1]["kp"] += 8 * u * np.sin(np.pi * np.clip((t - 1.1) / .7, 0, 1))
    return out


CONTINUOS = {"idle": (parada, 0.0), "run": (corrida, 6.0), "andar_mirando": (mirando, 5.0), "stun": (tonta, 0.0), "selecao": (selecao, 0.4)}
GOLPES = {"tiro_d": TIRO_D, "tiro_e": TIRO_E, "q_engatilha": ENGATILHA, "e_aro": ARO, "ult_liga": LIGA, "risca": RISCA, "freada": FREIA, "virada": VIRA, "hurt": DANO, "die": MORTE}


def todos():
    C = {}
    for nome in list(CONTINUOS) + list(GOLPES) + ["ult_giro"]:
        ciclo = nome in CONTINUOS
        ps = giro_dash() if nome == "ult_giro" else (CONTINUOS[nome][0]() if ciclo else serie(GOLPES[nome]))
        t, o, er = assar(ps, ciclo, CONTINUOS[nome][1] if ciclo else (3.0 if nome in ("freada", "risca") else 0.0))
        ruim = {k: round(float(x), 3) for k, x in er.items() if (k == "pulso" and x > 25) or (k in ("pe", "mao") and x > .02) or (k == "recuo" and x > .06)}
        print("%-14s %.2fs %s" % (nome, t[-1], ruim or "mãos e pés certos"))
        C[nome] = (t, o)
    return C
