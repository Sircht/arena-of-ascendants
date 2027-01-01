"""Animação do Raijin: poses-chave por clipe. Fantasia: um trovão com patas; corre em galope esticado, planta o corpo para rugir
e alterna as patas para cortar. Letras em poses.py. Facilidades: s suave, a acelera, d freia, l reta, x estala.
Galope: patas de trás juntas embaixo do corpo, corpo que estica até as da frente pisarem longe, e a cauda sobe quando ele estica."""
import numpy as np
from modelo import JUNTAS, OSSOS, J
from poses import resolver, quat

FPS = 30
PATAS = ("fd", "fe", "td", "te")
BASE = dict(gy=0, hx=0, hy=-.03, hz=0, hp=0, hw=0, hr=0, sp=0, sw=0, sr=0, cp=0, cw=0, cr=0, np=0, nw=0, nr=0, kp=6, kw=0, kr=0, b=2, arco=0, rp=-6, rw=0, rc=-3, jp=0, ts=0, tl=0, tg=0, tf=0)
for _k in PATAS:
    BASE.update({_k + "x": 0, _k + "y": 0, _k + "z": 0, _k + "p": 0, _k + "a": 0})
BASE.update(fdz=.06, fez=-.05, tdz=-.10, tez=.07, tda=-4, fda=-4)
facilita = lambda t, e: {"s": t * t * (3 - 2 * t), "a": t ** 2.4, "d": 1 - (1 - t) ** 2.4, "l": t, "x": 1 - (1 - t) ** 4}[e]


def serie(lista, base=BASE):
    K, ant = [], dict(base)
    for t, e, d in lista:
        ant = dict(base) if d is None else {**ant, **d}
        K.append((t, e, ant))
    out = []
    for i in range(round(K[-1][0] * FPS) + 1):
        t, p = i / FPS, K[-1][2]
        for a, b in zip(K, K[1:]):
            if t <= b[0]:
                u = facilita((t - a[0]) / (b[0] - a[0]), b[1])
                p = {k: a[2][k] + (b[2][k] - a[2][k]) * u for k in a[2]}
                break
        p = dict(p)
        p["tf"] += 140 * t
        out.append(p)
    return out


def assar(poses):
    n, erros = len(poses), {}
    S = [resolver(p, erros) for p in poses]
    out = {b: (np.zeros((n, 3)), np.zeros((n, 4))) for b in OSSOS}
    for i, (R, T) in enumerate(S):
        for b in OSSOS:
            pai = JUNTAS[b][0]
            if pai:
                out[b][0][i] = R[pai].T @ (T[b] - T[pai])
            q = quat(R[pai].T @ R[b] if pai else R[b])
            out[b][1][i] = -q if i and q @ out[b][1][i - 1] < 0 else q
    return np.arange(n) / FPS, out, erros


def passo(p, k, u, apoio, frente_z, tras_z, alto):
    """uma pata no ciclo: u de 0 a 1, no chão até `apoio`, depois recolhe e alcança de novo"""
    fr = k[0] == "f"
    if u < apoio:
        t = u / apoio
        z, y = frente_z + (tras_z - frente_z) * t, 0
        solta = max(0, (t - .6) / .4)
        pd, a = 42 * solta ** 1.5, (-14 + 34 * t if fr else -16 + 44 * t)
    else:
        t = (u - apoio) / (1 - apoio)
        s = t * t * (3 - 2 * t)
        z, y = tras_z + (frente_z - tras_z) * s, alto * np.sin(np.pi * t) ** .8
        dobra = np.sin(np.pi * min(1, t * 1.15)) if t < .87 else 0
        pd = 42 + (0 - 42) * t + 50 * dobra
        a = (20 - 34 * t + 62 * dobra) if fr else (28 - 44 * t + 26 * dobra)
    p[k + "z"], p[k + "y"], p[k + "p"], p[k + "a"] = z, y, pd, a


def galope(T=.5333, base=BASE, forca=1.0):
    """encolhe (trás embaixo do corpo), empurra, estica no ar, pisa com as da frente e encolhe de novo"""
    ps, n = [], round(T * FPS)
    for i in range(n + 1):
        f = (i / n) % 1.0
        p = dict(base)
        a = 2 * np.pi * f
        passo(p, "td", (f - .00) % 1, .27, .62, -.50, .20)
        passo(p, "te", (f - .07) % 1, .27, .58, -.52, .20)
        passo(p, "fe", (f - .40) % 1, .27, .46, -.42, .26)
        passo(p, "fd", (f - .50) % 1, .27, .52, -.40, .26)
        p["arco"] = forca * (6 + 24 * np.cos(a - .20))              # encolhido no apoio de trás, esticado perto de .5
        cai = np.cos(a - 2 * np.pi * .62)                       # peito ergue no empurrão de trás e mergulha quando as da frente pisam
        p["hy"] = -.10 + .045 * np.cos(2 * a - 2.1) + .055 * cai
        p["hp"] = 9 * cai
        p["np"] = 14 + 6 * np.cos(a - .5) - 6 * cai
        p["kp"] = -8 - 8 * np.cos(a - .5)
        p["b"] = 9
        p["rp"] = 22 + 24 * -np.cos(a - .7)
        p["rc"] = 3 + 5 * -np.cos(a - 1.5)
        p["hr"], p["cr"] = 2.5 * np.sin(a), -2.5 * np.sin(a)
        p["jp"] = -10 + 8 * np.sin(a - .8)
        p["ts"], p["tl"], p["tf"] = .04 * np.sin(a - .9), .06, 360 * f
        ps.append(p)
    return ps


def andar(T=1.0):
    """passo de quatro tempos: trás direita, frente direita, trás esquerda, frente esquerda"""
    ps, n = [], round(T * FPS)
    for i in range(n + 1):
        f = (i / n) % 1.0
        p = dict(BASE)
        a = 2 * np.pi * f
        for k, fase in (("td", 0), ("fd", .22), ("te", .5), ("fe", .72)):
            passo(p, k, (f - fase) % 1, .62, .26, -.26, .12 if k[0] == "f" else .09)
        p["hy"] = -.05 + .014 * np.cos(2 * a)
        p["hr"], p["cr"] = 2.5 * np.sin(a), -2.0 * np.sin(a + .6)
        p["hw"], p["cw"] = 3 * np.cos(a), -4 * np.cos(a)
        p["np"], p["kp"] = 12 + 3 * np.cos(2 * a - .6), -4
        p["rw"], p["tf"] = 7 * np.sin(a - .6), 360 * f
        ps.append(p)
    return ps


def parada(dur=3.0):
    ps, n = [], round(dur * FPS)
    for i in range(n + 1):
        a = 2 * np.pi * i / n
        p = dict(BASE)
        p["hy"] += .010 * np.sin(a)
        p["cp"] += 1.2 * np.sin(a - .3)
        p["np"] += 3 * np.sin(a - .6)
        p["kw"] += 7 * np.sin(a)
        p["nw"] += 5 * np.sin(a + .4)
        p["b"] += 3 + 3 * np.sin(a)
        p["rw"], p["rc"] = 9 * np.sin(a - .9), -3 + 2 * np.sin(2 * a)
        p["jp"] = 4 * np.sin(2 * a - .5)
        p["tf"] = 360 * i / n
        ps.append(p)
    return ps


def tonto(dur=1.6):
    ps, n = [], round(dur * FPS)
    for i in range(n + 1):
        a = 2 * np.pi * i / n
        p = dict(BASE, hy=-.16, np=34, kp=14, b=12, rp=-26, ts=-.20)
        p["hx"], p["hr"] = .05 * np.sin(a), 6 * np.sin(a)
        p["nw"], p["kr"] = 14 * np.sin(a - .7), 16 * np.sin(a - 1.1)
        p["cr"], p["tf"] = 5 * np.sin(a - .4), 360 * i / n
        ps.append(p)
    return ps


FIRME = dict(BASE, hy=-.13, hz=-.05, fdz=.20, fez=.14, tdz=-.22, tez=-.06, fdx=.05, fex=-.05, tdx=.05, tex=-.05, fda=-10, fea=-8)
IRA = dict(FIRME, hy=-.19, hz=-.09, cp=4, np=20, kp=-16, b=40, jp=-24, rp=26, rc=6, tl=.18, ts=.06)


def feixe(dur=.4):
    ps, n = [], round(dur * FPS)
    for i in range(n + 1):
        a = 2 * np.pi * i / n
        p = dict(IRA)
        p["hz"] += .012 * np.sin(2 * a)
        p["kp"] += 1.5 * np.sin(3 * a)
        p["np"] += 1.2 * np.sin(2 * a + 1)
        p["b"] += 3 * np.sin(4 * a)
        p["jp"] += 6 * np.sin(2 * a)
        p["rc"] += 3 * np.sin(2 * a)
        p["tg"], p["tf"] = 0, 720 * i / n
        ps.append(p)
    return ps


# ---- M1 presas: joga o pescoço e abocanha o ar. Solta em .10
PRESAS = [(0, "s", dict(np=-16, kp=10, cp=-4, b=20, hz=-.04)), (.10, "x", dict(np=24, kp=-14, cp=6, b=34, hz=.06, hy=-.07, jp=-14)), (.20, "a", dict(b=2, kp=-8)), (.42, "s", None)]
# ---- Q rugido: senta o peso atrás, abre a boca e empurra a esfera. Solta em .18
RUGIDO = [(0, "s", dict(FIRME, hz=-.12, np=-18, kp=6, cp=-6, b=14, jp=8)), (.18, "x", dict(np=22, kp=-14, cp=6, hz=.05, b=44, jp=-22, tl=.14)), (.40, "s", dict(b=36, hz=.02)), (.75, "s", None)]
# ---- E caçada: uivo para o céu, os três lobos saem no fim do uivo. Solta em .20
UIVO = [(0, "s", dict(FIRME, np=18, kp=6)), (.20, "x", dict(np=-44, kp=-28, cp=-10, b=32, hy=-.10, jp=14, rp=-20, ts=.10, tl=.10)), (.42, "s", dict(b=28, np=-46)), (.85, "s", None)]
# ---- Shift salto: corpo todo esticado, patas da frente à frente e as de trás atrás; pousa encolhido
SALTO = [(0, "s", dict(arco=26, hy=-.12, fdz=-.10, fez=-.14, tdz=.40, tez=.34, np=10, b=20, rp=-10)),
         (.10, "x", dict(arco=-26, hy=.20, hp=-4, fdz=.62, fez=.52, fdy=.50, fey=.42, fda=-60, fea=-54, fdp=-20, fep=-16, tdz=-.66, tez=-.58, tdy=.42, tey=.36, tda=62, tea=56, tdp=80, tep=74, np=22, kp=-18, b=26, rp=40, jp=-22)),
         (.28, "s", dict(hy=.14)),
         (.38, "a", dict(arco=22, hy=-.16, hp=0, fdz=.20, fez=.10, fdy=0, fey=0, fda=0, fea=0, fdp=0, fep=0, tdz=.30, tez=.22, tdy=0, tey=0, tda=0, tea=0, tdp=0, tep=0, np=8, kp=0, rp=0, jp=0)),
         (.62, "s", None)]
IRA_INI = [(0, "s", dict(FIRME, np=24, kp=8, b=6)), (.45, "s", dict(FIRME, hz=-.16, hy=-.20, np=-14, kp=0, cp=-5, b=18, jp=10, tl=.20, ts=.12)), (.72, "s", dict(np=-18, b=24)), (.80, "a", dict(IRA))]
# ---- C virar lobo: nasce encolhido de dentro do raio e abre o corpo num uivo curto
VIRA = [(0, "s", dict(arco=40, hy=-.38, np=46, kp=30, fdz=-.16, fez=-.20, tdz=.36, tez=.30, rp=-40, tl=-.28, b=2)), (.20, "x", dict(FIRME, hy=-.02, arco=-8, np=-30, kp=-20, b=36, jp=16, tl=.20, ts=.10)), (.36, "s", dict(b=26)), (.62, "s", None)]
DANO = [(0, "s", {}), (.06, "x", dict(hz=-.09, np=-14, nw=14, kp=10, cp=-5, b=20, tl=.10)), (.18, "s", dict(hz=-.04, np=8, nw=0)), (.42, "s", None)]


def apresenta():
    ps = parada(4.0)
    u = serie([(0, "s", dict(b=2)), (.8, "s", {}), (1.2, "x", UIVO[1][2]), (2.4, "s", {}), (3.0, "s", dict(BASE)), (4.0, "s", {})])
    for i, (p, q) in enumerate(zip(ps, u)):
        t = i / FPS
        k = facilita(np.clip((t - .7) / .4, 0, 1), "s") * (1 - facilita(np.clip((t - 2.4) / .6, 0, 1), "s"))
        for c in p:
            if c != "tf":
                p[c] += (q[c] - p[c]) * k
    return ps


CONTINUOS = {"idle": parada, "run": galope, "walk": andar, "ira": feixe, "stun": tonto, "selecao": apresenta}
GOLPES = {"presas": PRESAS, "rugido": RUGIDO, "uivo": UIVO, "salto": SALTO, "ira_ini": IRA_INI, "vira": VIRA, "hurt": DANO}


def trote(j):
    """Apoios diagonais. Um ciclo de 12 quadros a 185 px/s, escala 1,5 e 24 px/m."""
    theta=j*np.pi/4
    dx,dz=np.sin(theta),np.cos(theta)
    ps=[]
    for i in range(13):
        f=(i%12)/12
        b=f*np.pi*2
        q=dict(BASE,hy=-.126-.035*np.sin(2*b-.5),hp=1.8*np.sin(2*b),hr=2.5*np.sin(b),cr=-2*np.sin(b),np=6+2*np.sin(2*b),kp=-2,b=7,rp=13+6*np.cos(2*b),rw=4*np.sin(b-.3)-dx*5,jp=-5+4*np.sin(2*b),tf=360*f,ts=.025*np.sin(2*b))
        for k,phase in [('fd',0),('te',0),('fe',.5),('td',.5)]:
            u=(f-phase)%1
            stance=.375
            span=185/36*.4*stance
            t=max(0,(u-stance)/(1-stance))
            z=span*(.5-u/stance) if u<stance else span*(t*t*(3-2*t)-.5)
            lift=np.sin(t*np.pi)
            side=1 if k[1]=='d' else -1
            q[k+'x']=dx*z+side*.045
            q[k+'z']=dz*z+side*dx*(.125 if k[0]=='f' else -.125)
            q[k+'y']=lift*(.195 if k[0]=='f' else .16)
            q[k+'p']=lift*(25+18*np.cos(t*np.pi))
            q[k+'a']=-32*z*dz+lift*20
        ps.append(q)
    return ps


CONTINUOS.update({"trote_%d" % j: (lambda j=j: trote(j)) for j in range(8)})


def garra(s):
    """Recolhe o ombro, varre de fora para dentro e recupera o apoio."""
    k = "fd" if s > 0 else "fe"

    def pata(x, y, z, punho, dedos, **tronco):
        for eixo, valor in zip("xyzap", (s*x, y, z, punho, dedos)):
            tronco[k + eixo] = valor
        return tronco

    return [
        (0, "s", None),
        (.10, "d", pata(.38, .69, .12, -24, 24, hy=-.13, hp=-6, cw=19*s, cr=12*s,
                         nw=-16*s, np=10, kp=2, jp=-15, rw=-15*s, b=11)),
        (.16, "l", pata(.09, .62, .86, -55, -26, hy=-.135, hz=.11, cp=8, cw=-5*s,
                         cr=-4*s, nw=7*s, np=4, b=24, rw=9*s, jp=-23)),
        (.235, "d", pata(-.53, .31, .48, -35, 8, hy=-.18, hz=.14, cp=10, cw=-22*s,
                          cr=-13*s, nw=16*s, np=-3, b=15, rw=24*s, jp=-10)),
        (.34, "s", pata(-.03, .01, .16, -7, 1, hy=-.14, cw=-6*s, nw=6*s, b=6, rw=14*s)),
        (.50, "s", None),
    ]


GOLPES.update({"garra_d": garra(1), "garra_e": garra(-1)})


def todos():
    C = {}
    for nome in list(CONTINUOS) + list(GOLPES):
        t, o, er = assar(CONTINUOS[nome]() if nome in CONTINUOS else serie(GOLPES[nome]))
        print("%-10s %.2fs %s" % (nome, t[-1], {k: round(float(x), 3) for k, x in er.items() if x > .02} or "patas certas"))
        C[nome] = (t, o)
    return C
