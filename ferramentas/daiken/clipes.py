"""Clipes do Daiken, escritos à mão por golpe: antecipação, golpe seco e recuperação.
Onde mudar: a lista de chaves de cada clipe. (tempo s, facilidade, {o que muda}). Nomes das letras em pose.py.
IMPACTO é o segundo do clipe em que a palma chega: data/herois_3d.json usa o mesmo número para casar com o dano."""
import numpy as np
from pose import BASE, amostra, chaves, facilita, v

VEL_JOGO = 140 / 24          # m/s de cruzeiro do Daiken na partida (balance.json velocidade / 24 px por m)
IMPACTO = {}


def espelhar(d):
    """troca esquerda por direita (chaves com nome de lado e sinais de giro e x)."""
    o = {}
    for k, x in d.items():
        if k[0] in "LR" and len(k) > 1:
            o[("R" if k[0] == "L" else "L") + k[1:]] = -x if k[1:] in ("x", "fx", "nx", "ex") else x
        elif k[0] in "lr" and k[1:] in ("x", "y", "z", "w", "p"):
            o[("r" if k[0] == "l" else "l") + k[1:]] = -x if k[1:] in ("x", "w") else x
        elif k in ("kl", "kr"):
            o["kr" if k == "kl" else "kl"] = x
        else:
            o[k] = -x if k in ("px", "pw", "pr", "sw", "sr", "cw", "cr", "gy", "gz") else x
    return o


mist = lambda a, b, t: {k: a[k] + (b[k] - a[k]) * t for k in a}
PALMA = lambda s, x, y, z, **k: {s + "x": x, s + "y": y, s + "z": z, s + "fx": 0, s + "fy": .96, s + "fz": .18, s + "nx": 0, s + "ny": -.16, s + "nz": .98, s + "c": .0, **{s + a: b for a, b in k.items()}}
GUARDA = dict(BASE)
CORPO = [k for k in BASE if k[0] in "LR" or k[0] in "sc"]           # tronco, cabeça e braços
AEREO = dict(alto=1)


# ------------------------------------------------------------------ parado
def idle(t, dur=2.4):
    a = 2 * np.pi * t / dur
    p = dict(BASE)
    r, l = np.sin(a), np.sin(a - .7)
    p.update(py=BASE["py"] - .022 + .022 * r, px=.018 * np.sin(a + .6), sp=3 - 2.0 * r, pw=BASE["pw"] + 1.5 * l, cw=2.5 * np.sin(a - 1.1), cp=4 + 1.5 * l,
             Ly=BASE["Ly"] + .030 * l, Lz=BASE["Lz"] + .025 * np.cos(a), Ry=BASE["Ry"] + .028 * np.sin(a - 1.0), Rx=BASE["Rx"] - .02 * r,
             Lc=.25 + .12 * l, Rc=.45 + .12 * r, Lk=1.05 + .05 * l, Rk=1.05 + .05 * r)
    return p


# ------------------------------------------------------------------ corrida nas oito direções
NINJA = dict(BASE, py=-.27, pp=25, pw=0, sp=37, sw=0, cp=12, cw=0,
             Lx=.52, Ly=1.78, Lz=-.56, Lfx=.20, Lfy=.10, Lfz=-.97, Lnx=-.30, Lny=.95, Lnz=.10, Lex=.7, Ley=.8, Lez=-.2, Lc=.12, Lk=1.18, La=.03,
             Rx=-.52, Ry=1.78, Rz=-.56, Rfx=-.20, Rfy=.10, Rfz=-.97, Rnx=.30, Rny=.95, Rnz=.10, Rex=-.7, Rey=.8, Rez=-.2, Rc=.12, Rk=1.18, Ra=.03)
LADO = dict(BASE, py=-.16, pp=8, sp=10, cp=5, Lz=.58, Ly=1.88)


def passada(p, u, graus, L, s, larg=.17, joelho=.50, chute=.54):
    """Um ciclo: pé apoiado anda para trás na velocidade do chão (não desliza) e volta pelo ar.
    u fase 0..1, graus = direção do movimento (0 frente, + direita dele), L = chão percorrido no apoio, s = fração de apoio."""
    a = np.radians(graus)
    d = v(-np.sin(a), 0, np.cos(a))
    tras = abs(graus) > 100
    q = np.radians(p["pw"])
    frente = v(np.sin(q), 0, np.cos(q))
    lat = v(np.cos(q), 0, -np.sin(q))
    for lado, k, fase in ((1, "l", 0), (-1, "r", .5)):
        w = (u + fase) % 1
        if w < s:
            x = L * (.46 - w / s)
            y, pit = 0, facilita(np.clip((w / s - .35) / .65, 0, 1), "s") * 34
            if tras:
                pit = 26 * (1 - facilita(w / s, "d"))
        else:
            h = (w - s) / (1 - s)
            m0, m1 = -L / s * (1 - s), -L / s * (1 - s)      # sai e chega na velocidade do chão
            a0, a1 = -L * .54, L * .46
            x = (2 * h ** 3 - 3 * h * h + 1) * a0 + (h ** 3 - 2 * h * h + h) * m0 * .55 + (-2 * h ** 3 + 3 * h * h) * a1 + (h ** 3 - h * h) * m1 * .55
            c = np.exp(-((h - .30) / .20) ** 2)                # calcanhar sobe atrás
            j = np.exp(-((h - .68) / .20) ** 2)                # joelho sobe na frente
            y = (chute * c + joelho * j) * np.sin(np.pi * h) ** .6
            pit = 34 + 58 * c - 44 * facilita(h, "s")
            if tras:
                y, pit = .30 * np.sin(np.pi * h), 26 * np.sin(np.pi * h * .5)
        pos = lat * lado * larg + d * x + frente * .06
        p.update({k + "x": pos[0], k + "y": y, k + "z": pos[2], k + "w": p["pw"] * .9 + lado * 5, k + "p": pit})
    return p


def correr(graus, T, L, s, peso_ninja=None):
    """Clipe de corrida numa direção; o tronco fica para a mira e o quadril vira para onde anda."""
    n = {0: 1.0, 45: .583}.get(abs(graus), 0) if peso_ninja is None else peso_ninja
    quad = graus * .55 if abs(graus) <= 90 else (abs(graus) - 180) * np.sign(graus) * .55
    b0 = mist(LADO, NINJA, n)

    def f(t):
        u = t / T
        a = 2 * np.pi * u
        p = dict(b0)
        p["pw"] = -quad
        p["sw"] = quad * .85 + (1 - n) * -8
        voo = np.cos(2 * a - 2 * np.pi * 2 * s * .55)           # dois pulsos por ciclo: afunda no apoio, sobe no voo
        p["py"] = b0["py"] + .055 - .075 * voo
        p["pr"] = 5 * np.sin(a) - np.sin(np.radians(graus)) * -5
        p["pw"] += 9 * np.sin(a) * max(0, np.cos(np.radians(graus)))
        p["sw"] -= 13 * np.sin(a) * max(.3, np.cos(np.radians(graus)))
        p["sr"] = -5 * np.sin(a)
        p["cp"] = b0["cp"] + 1.5 * voo
        if abs(graus) > 90:
            p["pp"], p["sp"] = -4, 12
        for k, sg in (("L", 1), ("R", -1)):
            p[k + "y"] += .035 * np.cos(2 * a - 1.3) + .05 * sg * np.sin(a) * n
            p[k + "z"] += .06 * sg * np.sin(a) * (1 if n > .5 else .7)
            p[k + "x"] += .03 * np.sin(a + 1) * n
        return passada(p, u, graus, L, s)
    return f


# ------------------------------------------------------------------ básico: três palmas
def basico(ult=False):
    m = 1.75 if ult else 1.0
    k = lambda x: x * m
    a = .22 if ult else .02
    P1 = [(0, "s", dict(pw=-26, sw=-16, py=-.10, Rx=-.40, Ry=1.86, Rz=.10, Rk=k(1.35), Rc=.5, rz=-.16, rx=-.24, lz=.36, rp=10)),
          (.16, "x", dict(pw=22, sw=26, sp=12, py=-.17, pz=.12, cp=8, **PALMA("R", -.02, 2.06, 1.16, k=k(1.75), a=a, ex=-1, ey=-.6), Lx=.40, Ly=1.62, Lz=.22, Lc=1.3, rp=32, rz=-.22, lz=.46)),
          (.27, "l", dict(sw=28, Rz=1.19)),
          (.60, "s", None)]
    P2 = [(0, "s", dict(pw=20, sw=24, py=-.12, Lx=-.30, Ly=1.98, Lz=.52, Lfx=-.9, Lfy=.3, Lfz=.3, Lnx=.2, Lny=-.3, Lnz=-.9, Lc=.3, Lk=k(1.35), Rx=-.45, Ry=1.6, Rz=.1)),
          (.09, "a", dict(Lx=.05, Lz=.86, sw=4, pw=4)),
          (.16, "x", dict(pw=-24, sw=-34, sp=6, pz=.08, py=-.15, Lx=.74, Ly=2.12, Lz=.78, Lfx=.72, Lfy=.35, Lfz=.62, Lnx=.62, Lny=-.1, Lnz=-.75, Lc=.0, Lk=k(1.75), La=a, Lex=.3, Ley=-1, Lez=-.2, lw=22, rp=18, cw=-6)),
          (.27, "d", dict(Lx=.92, Lz=.52, sw=-40)),
          (.62, "s", None)]
    P3 = [(0, "s", dict(py=-.42, pp=14, sp=20, pw=-30, sw=-22, Rx=-.42, Ry=1.12, Rz=.05, Rfx=.1, Rfy=-.5, Rfz=.86, Rnx=.2, Rny=.3, Rnz=.9, Rk=k(1.4), Rc=.4, lz=.42, rz=-.20, rp=14)),
          (.10, "a", dict(Ry=1.35, Rz=.60, pw=0, sw=2, py=-.30)),
          (.20, "x", dict(py=.10, pp=-4, sp=-8, pw=28, sw=26, pz=.16, Rx=-.05, Ry=2.62, Rz=.86, Rfx=0, Rfy=.80, Rfz=.60, Rnx=0, Rny=.55, Rnz=.85, Rc=0, Rk=k(2.1), Ra=a, Rex=-1, Rey=-.7, Lx=.52, Ly=1.42, Lz=-.02, Lc=1.4, rp=52, rz=-.02, ry=.05, lp=26, lz=.34, cp=-10)),
          (.34, "l", dict(py=.06, Ry=2.70)),
          (.72, "s", None)]
    return [chaves(x, GUARDA) for x in (P1, P2, P3)]


# ------------------------------------------------------------------ Q: três badaladas
# Q1 linha reta (estocada), Q2 círculo (pirueta com o braço aberto), Q3 vertical (salto e martelada no chão)
def badaladas(ult=False):
    m, a = (1.45, .30) if ult else (1.0, 0)
    q1 = chaves([
        (0, "s", dict(py=-.36, pw=36, sw=26, sp=16, pp=8, Lx=.38, Ly=1.62, Lz=-.02, Lfx=0, Lfy=.8, Lfz=.6, Lnx=-.1, Lny=-.5, Lnz=.8, Lk=1.5 * m, Lc=.3, Rx=-.14, Ry=1.95, Rz=.62, lz=.32, rz=-.30, rp=16)),
        (.09, "a", dict(pz=.12, Lz=.45, Ly=1.80, sw=6, pw=6, lz=.70, ly=.10)),
        (.16, "x", dict(py=-.52, pz=.42, pp=12, sp=16, pw=-40, sw=-34, cp=2, **PALMA("L", .06, 1.96, 1.62, k=2.7 * m, a=.16 + a, ex=1, ey=-.7), Rx=-.44, Ry=2.02, Rz=-.62, Rfx=-.3, Rfy=.1, Rfz=-.95, Rnx=-.3, Rny=-.9, Rnz=0, Rc=1.5, Rk=1.0,
                        lx=.14, lz=1.12, ly=0, lw=0, rx=-.20, rz=-.74, rw=-46, rp=46, kr=.0)),
        (.31, "l", dict(pz=.46, Lz=1.66, Lk=2.9 * m)),
        (.66, "s", None)], GUARDA)
    q2 = chaves([
        (0, "s", dict(gy=-70, py=-.26, sp=10, sw=-24, pw=0, Rx=-.62, Ry=1.92, Rz=-.10, Rfx=-.9, Rfy=.1, Rfz=-.3, Rnx=-.2, Rny=0, Rnz=1, Rk=1.5 * m, Rc=.2, Lx=.18, Ly=1.96, Lz=.46, lx=.16, lz=.06, rx=-.22, rz=.02, rw=-10, lw=10)),
        (.16, "a", dict(gy=88, py=.02, sw=8, sp=-2, sr=-12, Rx=-1.18, Ry=2.16, Rz=.16, Rfx=-1, Rfy=.12, Rfz=.05, Rnx=0, Rny=0, Rnz=1, Rc=0, Rk=2.6 * m, Ra=.12 + a, Rex=0, Rey=-1, Rez=-.3, Lx=1.04, Ly=2.24, Lz=-.05, Lfx=1, Lfy=.15, Lfz=0, Lnx=0, Lny=-.2, Lnz=-1, Lc=.1, Lk=1.3 * m, Lex=0, Ley=-1, Lez=-.3,
                        lx=.40, ly=.78, lz=.24, lw=30, lp=40, rx=-.05, rz=0, rp=38, kl=1.2)),
        (.33, "l", dict(gy=262, Rk=2.5 * m)),
        (.45, "d", dict(gy=352, py=-.26, sr=0, Rx=-.96, Ry=1.86, Rz=.34, Rk=1.7 * m, Lx=.80, Ly=1.80, Lz=.26, lx=.34, ly=0, lz=.36, lp=0, lw=12, rx=-.32, rz=-.12, rp=8)),
        (.72, "s", None)], GUARDA)
    q3 = chaves([
        (0, "s", dict(py=-.40, sp=18, pp=10, pw=0, sw=0, Rx=-.40, Ry=1.30, Rz=-.10, Lx=.40, Ly=1.30, Lz=-.10, Rk=1.4 * m, lx=.26, rx=-.26, lz=.14, rz=-.06, rw=-12, lp=16, rp=22)),
        (.15, "d", dict(AEREO, py=.62, pz=.10, pp=-14, sp=-26, sw=-12, cp=6, Rx=-.20, Ry=3.02, Rz=-.42, Rfx=0, Rfy=.55, Rfz=-.83, Rnx=0, Rny=.8, Rnz=.55, Rex=-1, Rey=.5, Rez=.4, Rc=.1, Rk=2.7 * m, Ra=.05, Lx=.50, Ly=2.72, Lz=.42, Lfx=.2, Lfy=.9, Lfz=.3, Lc=.2, lx=.24, ly=.98, lz=.30, lp=36, rx=-.22, ry=.72, rz=-.42, rp=74)),
        (.24, "s", dict(py=.66, pp=-6, sp=-22, Rz=-.36, ry=.80)),
        (.34, "a", dict(alto=0, py=-.98, pz=.16, pp=46, sp=52, sw=16, pw=8, cp=26, Rx=-.10, Ry=.26, Rz=.98, Rfx=.1, Rfy=.02, Rfz=.98, Rnx=0, Rny=-1, Rnz=.12, Rex=-1, Rey=.5, Rez=0, Rc=0, Rk=3.0 * m, Ra=.05 + a * .5, Lx=.72, Ly=1.98, Lz=-.42, Lfx=.5, Lfy=.5, Lfz=-.7, Lnx=.3, Lny=-.6, Lnz=-.7, Lk=1.2,
                        lx=.40, ly=0, lz=.62, lp=0, lw=18, rx=-.24, ry=0, rz=-.42, rp=58, rw=-6, kl=.7)),
        (.56, "l", dict(py=-1.0, Ry=.25, sp=54)),
        (1.0, "s", None)], GUARDA)
    return q1, q2, q3


def montanha():
    """Q3 com a aura: as duas mãos espirituais descem juntas, base aberta de sumô."""
    par = lambda **k: {s + a: (b * (1 if s == "L" else -1) if a in ("x", "fx", "nx", "ex") else b) for s in "LR" for a, b in k.items()}
    return chaves([
        (0, "s", dict(py=-.46, sp=22, pw=0, sw=0, **par(x=.46, y=1.2, z=-.25, k=1.8), lx=.32, rx=-.32, lz=.05, rz=.05, lw=20, rw=-20, lp=18, rp=18)),
        (.15, "d", dict(AEREO, py=.86, pp=-16, sp=-30, cp=8, **par(x=.36, y=3.26, z=-.34, fx=.1, fy=.55, fz=-.83, nx=0, ny=.8, nz=.55, ex=1, ey=.5, ez=.4, c=.1, k=3.1, a=.05), lx=.36, ly=1.16, lz=.26, lp=30, rx=-.36, ry=1.16, rz=.26, rp=30, kl=1, kr=1)),
        (.24, "s", dict(py=.92)),
        (.34, "a", dict(alto=0, py=-1.0, pz=.14, pp=42, sp=50, cp=20, **par(x=.42, y=.30, z=.94, fx=.15, fy=.02, fz=.98, nx=0, ny=-1, nz=.12, ex=1, ey=.6, ez=0, c=0, k=3.7, a=.15), lx=.62, ly=0, lz=.20, lp=0, lw=38, rx=-.62, ry=0, rz=.20, rp=0, rw=-38, kl=1.3, kr=1.3)),
        (.60, "l", dict(py=-1.02, sp=52)),
        (1.05, "s", None)], GUARDA)


# ------------------------------------------------------------------ E, R e Shift
def giro_e():
    """Toque que Para o Ar: agachado, duas voltas com a perna varrendo e as palmas abertas em cruz."""
    return chaves([
        (0, "s", dict(gy=-40, py=-.42, sp=16, sw=-26, pw=0, Rx=-.50, Ry=1.55, Rz=.20, Lx=.10, Ly=1.75, Lz=.55, Lk=1.4, Rk=1.4, lx=.26, rx=-.24, lz=.12, rz=.02)),
        (.10, "a", dict(gy=30, py=-.78, sp=24, Rx=-1.0, Ry=1.45, Lx=.95, Ly=1.45, Rk=2.2, Lk=2.2, lx=.80)),
        (.30, "l", dict(gy=380, py=-.86, sp=20, pr=-8, sr=6, cp=6, Rx=-1.10, Ry=1.36, Rz=.12, Rfx=-1, Rfy=.12, Rfz=0, Rnx=0, Rny=-.25, Rnz=.97, Rex=0, Rey=1, Rez=-.6, Rc=0, Rk=2.6, Ra=.14, Lx=1.10, Ly=1.36, Lz=-.12, Lfx=1, Lfy=.12, Lfz=0, Lnx=0, Lny=-.25, Lnz=-.97, Lex=0, Ley=1, Lez=-.6, Lc=0, Lk=2.6, La=.14,
                        lx=1.02, ly=0, lz=.10, lw=60, lp=-12, rx=-.12, rz=-.04, rp=48, rw=-20, kr=1.0, kl=.1)),
        (.44, "l", dict(gy=600)),
        (.56, "d", dict(gy=712, py=-.40, pr=0, sr=0, sp=6, lx=.34, lz=.32, lp=0, lw=10, rx=-.30, rz=-.10, rp=10, rw=-30, Rx=-.92, Ry=1.80, Rz=.30, Lx=.92, Ly=1.80, Lz=.30, Rk=1.6, Lk=1.6, cp=2)),
        (.85, "s", None)], GUARDA)


def ativar_r():
    """Grande Badalada: junta as palmas como um sino, segura o fôlego e abre os braços soltando a aura."""
    return chaves([
        (0, "s", dict(pw=0, sw=0, lx=.30, rx=-.30, lz=.10, rz=.06, rw=-20, lw=20)),
        (.20, "d", dict(py=-.36, pp=8, sp=22, cp=22, Lx=.055, Ly=1.98, Lz=.52, Lfx=0, Lfy=1, Lfz=.05, Lnx=-1, Lny=0, Lnz=0, Lc=0, Lk=1.15, Lex=1, Ley=-.3, Lez=0, Rx=-.055, Ry=1.98, Rz=.52, Rfx=0, Rfy=1, Rfz=.05, Rnx=1, Rny=0, Rnz=0, Rc=0, Rk=1.15, Rex=-1, Rey=-.3, Rez=0, lx=.42, rx=-.42, lw=30, rw=-30, kl=.9, kr=.9)),
        (.34, "l", dict(py=-.40, sp=25)),
        (.46, "x", dict(py=.07, pp=-6, sp=-22, cp=-16, Lx=.92, Ly=2.62, Lz=.10, Lfx=.5, Lfy=.85, Lfz=.1, Lnx=.2, Lny=-.1, Lnz=1, Lk=2.7, La=.15, Ley=-1, Rx=-.92, Ry=2.62, Rz=.10, Rfx=-.5, Rfy=.85, Rfz=.1, Rnx=-.2, Rny=-.1, Rnz=1, Rk=2.7, Ra=.15, Rey=-1, lp=28, rp=28)),
        (.68, "l", dict(py=.05, Ly=2.58, Ry=2.58)),
        (1.05, "s", None)], GUARDA)


def onda_cone():
    """Segundo R: recolhe as duas palmas no quadril e empurra juntas; o coice joga o corpo para trás."""
    return chaves([
        (0, "s", dict(py=-.30, pw=-30, sw=-20, sp=10, Rx=-.36, Ry=1.62, Rz=.12, Lx=-.02, Ly=1.72, Lz=.36, Rk=1.5, Lk=1.5, lz=.40, rz=-.26)),
        (.15, "d", dict(py=-.52, pz=-.14, pw=-44, sw=-40, sp=18, cw=0, Rx=-.56, Ry=1.46, Rz=-.12, Rfx=0, Rfy=-.7, Rfz=.7, Rnx=.5, Rny=.2, Rnz=.8, Rk=2.0, Lx=-.34, Ly=1.66, Lz=.22, Lfx=-.3, Lfy=.8, Lfz=.3, Lnx=-.3, Lny=-.3, Lnz=.8, Lk=2.0, Lc=.3, Rc=.3)),
        (.28, "x", dict(py=-.50, pz=.40, pw=0, sw=0, pp=14, sp=20, cp=2, Rx=-.13, Ry=1.86, Rz=1.36, Rfx=-.25, Rfy=-.93, Rfz=.25, Rnx=0, Rny=.24, Rnz=.97, Rc=0, Rk=3.1, Ra=.22, Rex=-1, Rey=-.4, Rez=0, Lx=.13, Ly=2.02, Lz=1.36, Lfx=.15, Lfy=.96, Lfz=.2, Lnx=0, Lny=-.2, Lnz=.98, Lc=0, Lk=3.1, La=.22, Lex=1, Ley=-.4, Lez=0,
                        lx=.20, lz=1.00, lw=4, rx=-.24, rz=-.72, rw=-40, rp=44)),
        (.40, "l", dict(pz=.36, Rk=3.5, Lk=3.5)),
        (.58, "d", dict(pz=.06, py=-.36, sp=2, pp=4, Rz=.98, Lz=.98, lz=.66, rz=-.70, Rk=2.2, Lk=2.2)),
        (1.05, "s", None)], GUARDA)


def mortal():
    """Passo do Sino: mortal para a frente grupado. O jogo sobe o corpo em arco por cima disto."""
    par = lambda **k: {s + a: (b * (1 if s == "L" else -1) if a in ("x", "fx", "nx", "ex") else b) for s in "LR" for a, b in k.items()}
    return chaves([
        (0, "s", dict(AEREO, gx=-8, py=-.34, pw=0, sw=0, sp=22, pp=12, cp=18, **par(x=.40, y=2.35, z=.40, k=1.5), lx=.20, rx=-.20, lz=.10, rz=-.06, lp=20, rp=30, rw=-8)),
        (.07, "a", dict(gx=40, py=.12, sp=8, **par(x=.30, y=2.95, z=.40), ly=.12, ry=.16, rz=-.20, rp=60, lp=50)),
        (.16, "l", dict(gx=150, py=.02, pp=24, sp=52, cp=66, **par(x=.34, y=1.36, z=.62, fx=-.5, fy=-.3, fz=.4, k=1.6, c=1), lx=.17, ly=.92, lz=.52, rx=-.17, ry=.92, rz=.52, lp=30, rp=30)),
        (.27, "l", dict(gx=292)),
        (.35, "d", dict(gx=352, py=.0, sp=22, pp=8, cp=16, lx=.26, ly=.18, lz=.34, rx=-.26, ry=.22, rz=-.02, lp=10, rp=16, **par(x=.66, y=1.86, z=.10))),
        (.40, "a", dict(gx=360, py=-.50, sp=26, ly=0, ry=0, lp=0, alto=0, **par(x=.78, y=1.62, z=.16)))], GUARDA)


def pouso():
    par = lambda **k: {s + a: (b * (1 if s == "L" else -1) if a in ("x", "fx", "nx", "ex") else b) for s in "LR" for a, b in k.items()}
    return chaves([
        (0, "s", dict(py=-.62, pw=0, sw=0, sp=32, pp=12, cp=12, **par(x=.80, y=1.50, z=.10, k=1.4), lx=.28, lz=.36, rx=-.28, rz=-.06, rp=20)),
        (.10, "d", dict(py=-.70, sp=36)),
        (.42, "o", None)], GUARDA)


# ------------------------------------------------------------------ parada, giro no lugar e reações
def parada():
    """Freio da corrida: pé da frente crava, o corpo ainda vai, os braços voltam de trás para a guarda."""
    ini = dict(NINJA)
    return chaves([
        (0, "s", dict(ini, py=-.34, pp=2, sp=8, pz=-.16, pw=-26, lx=.20, lz=.66, lp=-16, rx=-.24, rz=-.24, rw=-60, cp=4)),
        (.11, "d", dict(py=-.44, sp=20, pz=-.02, lp=0, Lx=.60, Ly=1.74, Lz=.02, Rx=-.60, Ry=1.70, Rz=-.06, Lex=.8, Ley=-.4, Rex=-.8, Rey=-.4)),
        (.44, "o", dict(BASE))], ini)


def girar(sinal):
    """Giro no lugar: o corpo vira na frente e os pés acompanham em dois passinhos."""
    k = [(0, "s", {}),
         (.10, "s", dict(py=-.12, sw=-6 + 14, pw=-14 + 10, lx=.24, ly=.14, lz=.30, lw=26, lp=20, Lx=.32, Lz=.54)),
         (.18, "s", dict(ly=0, lp=0, lw=20, ry=.14, rp=28, rx=-.22, rz=.08, rw=-20)),
         (.34, "s", None)]
    K = chaves(k, GUARDA)
    if sinal > 0:
        return K
    K = [(t, e, dict(p)) for t, e, p in K]
    for i in (1, 2):
        d = K[i][2]
        d["sw"], d["pw"] = -20, -26
        d["lw"], d["rw"] = (-8, -38) if i == 1 else (0, -58)
    return K


def dano():
    return chaves([
        (0, "s", {}),
        (.06, "x", dict(pz=-.14, py=-.16, pp=-8, sp=-22, sw=-22, cp=-20, cr=10, Lx=.52, Ly=1.98, Lz=.42, Rx=-.56, Ry=1.76, Rz=.20, Lc=.6, Rc=.6, rz=-.24, rp=16)),
        (.16, "d", dict(pz=-.10, sp=-8, cp=8)),
        (.42, "s", None)], GUARDA)


def atordoado(t, dur=1.4):
    a = 2 * np.pi * t / dur
    p = dict(BASE, py=-.24, pw=0, sw=0, lx=.30, rx=-.30, lz=.12, rz=.04, lw=22, rw=-22, kl=.0, kr=.0)
    p.update(px=.07 * np.sin(a), pz=.04 * np.cos(a), pr=-6 * np.sin(a), sp=20 + 6 * np.cos(a), sr=-9 * np.sin(a - .5), cp=24 + 8 * np.cos(a - .9), cr=-15 * np.sin(a - .9), cw=9 * np.cos(a),
             Lx=.52 + .05 * np.sin(a), Ly=1.52, Lz=.26 + .08 * np.cos(a - .8), Lfx=.1, Lfy=-.9, Lfz=.4, Lnx=-.6, Lny=-.1, Lnz=-.6, Lc=.9, Lk=.9, Lex=1, Ley=0, Lez=-1,
             Rx=-.52 + .05 * np.sin(a), Ry=1.52, Rz=.26 - .08 * np.cos(a - .8), Rfx=-.1, Rfy=-.9, Rfz=.4, Rnx=.6, Rny=-.1, Rnz=-.6, Rc=.9, Rk=.9, Rex=-1, Rey=0, Rez=-1)
    return p


def morte():
    """Joelhos cedem, gira e cai de lado; a energia das mãos apaga antes de tocar o chão."""
    return chaves([
        (0, "s", {}),
        (.10, "x", dict(pz=-.16, pp=-12, sp=-26, cp=-24, sw=20, Lx=.66, Ly=2.10, Lz=.30, Rx=-.66, Ry=1.96, Rz=.20, Lk=1.4, Rk=1.4, Lc=.4, Rc=.4)),
        (.42, "s", dict(py=-.92, pp=6, sp=18, cp=34, sw=6, pz=-.04, lx=.26, lz=.20, lp=64, rx=-.26, rz=-.24, rp=70, Lx=.46, Ly=1.02, Lz=.24, Rx=-.46, Ry=1.02, Rz=.18, Lfy=-.8, Lfz=.5, Rfy=-.8, Rfz=.5, Lny=0, Lnz=-.8, Rny=0, Rnz=-.8, Lk=.7, Rk=.7, Lex=1, Rex=-1, Lez=-.6, Rez=-.6, Ley=0, Rey=0)),
        (.56, "l", dict(sp=22, cp=40)),
        (.86, "a", dict(AEREO, gz=84, px=.42, py=-.36, pp=14, sp=22, cp=20, cr=-12, sw=0, pw=0, Lx=.62, Ly=1.30, Lz=.50, Rx=.12, Ry=1.95, Rz=.62, Rfx=0, Rfy=.6, Rfz=.8, Lk=.3, Rk=.3, lx=.74, ly=-.22, lz=.34, rx=.30, ry=-.20, rz=-.22, lp=30, rp=40, kl=0, kr=0)),
        (.96, "d", dict(gz=80)),
        (1.20, "s", dict(gz=84, Lk=.02, Rk=.02))], GUARDA)


# ------------------------------------------------------------------ lista final
DIRECOES = [("Frente", 0), ("FrenteDireita", 45), ("Direita", 90), ("TrasDireita", 135), ("Tras", 180), ("TrasEsquerda", -135), ("Esquerda", -90), ("FrenteEsquerda", -45)]
T_CORRIDA, APOIO = .48, .24
T_BASICO, APOIO_BASICO = .75, .36


def todos(k):
    """k = metros do jogo por metro do modelo. Devolve nome -> dict(f, dur, loop, vento)."""
    C = {}

    def clip(nome, K, imp=None, vento=None):
        C[nome] = dict(f=lambda t, K=K: amostra(K, t), dur=K[-1][0], loop=False, vento=vento)
        if imp is not None:
            IMPACTO[nome] = imp
    C["Pernas_Idle_Neutro"] = dict(f=idle, dur=2.4, loop=True, vento=None)
    vel = VEL_JOGO / k
    for nome, g in DIRECOES:
        a = np.radians(g)
        d = v(-np.sin(a), 0, np.cos(a))
        C["Corrida_" + nome] = dict(f=correr(g, T_CORRIDA, vel * T_CORRIDA * APOIO, APOIO), dur=T_CORRIDA, loop=True, vento=lambda t, d=d: -d)
    C["Trote_Frente"] = dict(f=correr(0, .56, 2.5 / k * .56 * .34, .34, 0.0), dur=.56, loop=True, vento=lambda t: v(0, 0, -.5))
    a1, a2, a3 = basico()
    clip("A1_Reto", a1, .16)
    clip("A2_Reverso", a2, .16)
    clip("A3_Palma", a3, .20)
    r1, r2, r3 = basico(True)
    clip("R_A1_Reto", r1, .16)
    clip("R_A2_Reverso", r2, .16)
    clip("R_A3_Palma", r3, .20)
    for pre, u in (("", False), ("R_", True)):
        q1, q2, q3 = badaladas(u)
        clip(pre + "Q1_Badalada", q1, .16, lambda t: v(0, 0, -1.5 if t < .24 else 0))
        clip(pre + "Q2_Badalada", q2, .16, lambda t: v(0, 0, -.8 if t < .24 else 0))
        if not u:
            clip("Q3_Badalada", q3, .34)
    clip("R_Q_Montanha", montanha(), .34)
    clip("E_Giro_Abaixado", giro_e(), .30)
    clip("R_Ativar", ativar_r(), .46)
    clip("R_Onda_Cone", onda_cone(), .28)
    clip("Shift_Mortal", mortal(), None, lambda t: v(0, 0, -1.2))
    clip("Pouso", pouso())
    clip("Parada", parada(), None, lambda t: v(0, 0, .8 if t < .15 else 0))
    clip("Giro_Esquerda", girar(1))
    clip("Giro_Direita", girar(-1))
    clip("Dano", dano())
    C["Atordoado"] = dict(f=atordoado, dur=1.4, loop=True, vento=None)
    clip("Morte", morte())
    # básico andando: as pernas correm na direção real, tronco e palmas são os mesmos do golpe parado
    vb = VEL_JOGO * .35 / k

    def andando(g):
        leg = correr(g, T_BASICO, vb * T_BASICO * APOIO_BASICO, APOIO_BASICO, 0.0)

        def f(t):
            seg, K = (t, a1) if t < T_BASICO / 2 else (t - T_BASICO / 2, a2)
            s = seg / .09 * .16 if seg < .09 else .16 + (seg - .09) * 1.45
            c, p = amostra(K, s), leg(t)
            for b in CORPO:
                p[b] = c[b]
            p["sw"] = c["sw"] + c["pw"] - p["pw"]
            return p
        return f
    for nome, g in DIRECOES:
        C["Basico_Andando_" + nome] = dict(f=andando(g), dur=T_BASICO, loop=False, vento=None)
    return C
