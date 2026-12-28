"""Animação do Gravion: poses-chave escritas à mão por clipe. Fantasia: assassino que caça baixo e solto; as mãos mandam e as
lâminas obedecem meio tempo depois. Letras e facilidades iguais às da Vorana (ferramentas/vorana/animacao.py, de onde vêm as contas),
mais as da formação das lâminas (poses.py): f 0 leque nas costas, 1 anel na cintura; abre, sobe, longe, gira, aponta; l1x..l6z."""
import importlib.util
import os
import numpy as np

_s = importlib.util.spec_from_file_location("animacao_vorana", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../vorana/animacao.py"))
_m = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_m)
FPS, olhar, assar, facilita = _m.FPS, _m.olhar, _m.assar, _m.facilita
SOLTAS = dict({"l%d%s" % (i, e): 0.0 for i in range(1, 7) for e in "xyz"}, f=0, abre=0, sobe=0, longe=0, gira=0, aponta=0)
# guarda: bote armado. Pé da frente longe, tronco baixo, uma garra à frente e a outra aberta atrás
BASE = dict(SOLTAS, hx=0, hy=-.105, hz=0, hp=9, hw=24, hr=0, sp=5, sw=-5, sr=0, cp=7, cw=-8, cr=0, kp=-17, kw=-10, kr=0, gy=0, om=0,
            rx=.50, ry=1.02, rz=-.06, raz=52, rel=-24, rr=-60, rc=1.2, rg=1.75, lx=-.26, ly=1.22, lz=.42, laz=6, lel=8, lr=-52, lc=1.0, lg=1.8,
            dx=.06, dy=0, dz=-.20, dw=40, dp=0, ex=-.05, ey=0, ez=.20, ew=-6, ep=0)
CORRE = dict(BASE, hy=-.13, hp=17, hw=0, sp=8, sw=0, cp=10, cw=0, kp=-34, kw=0, rx=.44, ry=1.06, rz=-.30, raz=150, rel=-26, rr=0, rc=.9, rg=1.8,
             lx=-.44, ly=1.06, lz=-.30, laz=-150, lel=-26, lr=0, lc=.9, lg=1.8, sobe=-12, aponta=-.40, abre=-6)
MIRA = dict(CORRE, hp=11, sp=5, cp=5, kp=-20, rx=.26, ry=1.36, rz=.40, raz=0, rel=8, rr=-60, lx=-.26, ly=1.30, lz=.36, laz=0, lel=8, lr=-60, sobe=0, aponta=0)
serie = lambda lista, base=BASE: _m.serie(lista, base)


def _flutua(ps, forca=1.0, voltas=1):
    """cada lâmina sobe e desce no seu tempo."""
    n = len(ps) - 1
    for i, p in enumerate(ps):
        a = 2 * np.pi * i / n * voltas
        for k in range(6):
            p["l%dy" % (k + 1)] += .030 * forca * np.sin(a - k * .9)
            p["l%dx" % (k + 1)] += .014 * forca * np.sin(a - k * .9 + 1.2) * (1 if k % 2 == 0 else -1)
        p["abre"] += 3.0 * forca * np.sin(a - .6)
    return ps


def parada(dur=2.8, base=BASE, forte=1.0):
    ps, n = [], round(dur * FPS)
    for i in range(n + 1):
        a = 2 * np.pi * i / n
        p = dict(base)
        p["hy"] -= .014 * (1 - np.cos(a)) * forte
        p["cp"] += 1.8 * np.sin(a - .5) * forte
        p["cw"] += 2.0 * np.sin(a - .9)
        p["kp"] -= 1.4 * np.sin(a - .8)
        p["kw"] += 2.4 * np.sin(a + .7)
        p["om"] += .006 * np.sin(a - .4)
        for m, d in (("l", 0), ("r", 1.1)):
            p[m + "y"] += .014 * np.sin(a - .7 - d) * forte
            p[m + "el"] += 5 * np.sin(a - 1.2 - d)
            p[m + "g"] -= .16 * (1 + np.sin(a - 1.5 - d))
        ps.append(p)
    return _flutua(ps)


def corrida(T=.5333, base=CORRE):
    """corrida de caçador: tronco na frente, braços soltos para trás, passada comprida."""
    ps = _m.corrida(T, .47, .28, .24, base, 0)
    n = len(ps) - 1
    for i, p in enumerate(ps):
        a = 2 * np.pi * i / n
        p["rz"] += .05 * np.sin(a)
        p["lz"] -= .05 * np.sin(a)
        p["rel"] += 6 * np.sin(2 * a - 1)
        p["lel"] += 6 * np.sin(2 * a - 1)
    return _flutua(ps, .8)


def tonta(dur=1.6):
    b = dict(BASE, hw=0, sw=0, cw=0, hy=-.12, hp=8, sp=6, cp=14, kp=12, kw=0, rx=.40, ry=.98, rz=.14, raz=10, rel=-50, rr=0, rg=.4, lx=-.40, ly=.98, lz=.14, laz=-10, lel=-50, lr=0, lg=.4,
             dx=.05, ex=-.06, dz=-.06, ez=.08, abre=-18, sobe=-44)
    ps, n = [], round(dur * FPS)
    for i in range(n + 1):
        a = 2 * np.pi * i / n
        p = dict(b)
        p["hx"] += .050 * np.sin(a)
        p["hr"] += 5 * np.sin(a)
        p["cr"] += 6 * np.sin(a - .5)
        p["cp"] += 3 * np.sin(2 * a)
        p["kr"] += 14 * np.sin(a - 1)
        p["kw"] += 12 * np.cos(a - .8)
        ps.append(p)
    return _flutua(ps, 2.0)


# ---- M1 Lâmina Cravada: o braço chicoteia e a lâmina do lado dele sai por cima do ombro. Solta em .08
def lanca(m, o, s, lam):
    k = lambda pref, **q: {pref + a: b for a, b in q.items()}
    L = lambda x, y, z: {"l%dx" % lam: x, "l%dy" % lam: y, "l%dz" % lam: z}
    return [(0, "s", olhar(dict(k(m, x=.30 * s, y=1.62, z=-.08, az=20 * s, el=50, r=0, c=1.1, g=1.9), **k(o, x=-.30 * s, y=1.10, z=.22, az=-20 * s, el=-6, r=-40, c=1.1, g=1.7), **L(-.10 * s, .16, .10), hw=22 * s, sw=6 * s, cw=20 * s, hp=4, cp=0, hy=-.09))),
            (.08, "x", olhar(dict(k(m, x=.02 * s, y=1.30, z=.66, az=-8 * s, el=-8, r=-70 * s * s, c=.8, g=2), **k(o, x=-.42 * s, y=1.04, z=-.14, az=-120 * s, el=-10), **L(-.45 * s, -.10, 1.05), hw=-16 * s, sw=-8 * s, cw=-26 * s, hz=.08, hp=13, cp=12, kp=-18, hy=-.13, longe=.05))),
            (.17, "d", olhar(dict(k(m, x=-.18 * s, y=1.12, z=.54, az=-40 * s, el=-20), **L(0, .10, -.10), hw=-22 * s, cw=-28 * s, longe=0))),
            (.30, "s", olhar(dict(k(m, x=.10 * s, y=1.14, z=.40, az=-6 * s, el=0), **L(0, 0, 0), hw=-6 * s, sw=-2 * s, cw=-8 * s, hz=.02))),
            (.62, "s", None)]


LANCA_D, LANCA_E = lanca("r", "l", 1, 1), lanca("l", "r", -1, 2)
# ---- Q Desvio: junta a esfera entre as garras e empurra com a palma. Solta em .16; a mão de trás rege a curva
DESVIO = [(0, "s", olhar(dict(hw=28, sw=8, cw=20, hy=-.16, hp=6, cp=4, rx=.24, ry=1.16, rz=.12, raz=-20, rel=20, rr=20, rg=1.6, rc=1.2, lx=.04, ly=1.20, lz=.30, laz=60, lel=0, lr=20, lg=1.6, longe=-.06, aponta=.5))),
          (.09, "s", olhar(dict(hw=36, sw=10, cw=26, hy=-.19, rz=.02, lz=.22, longe=-.09))),
          (.16, "x", olhar(dict(hw=-10, sw=-6, cw=-20, hz=.12, hy=-.15, hp=13, cp=10, rx=.05, ry=1.38, rz=.68, raz=0, rel=40, rr=0, rg=2, rc=.8, lx=-.40, ly=1.24, lz=-.10, laz=-120, lel=10, lg=1.8, longe=.14, aponta=0, ez=.32, dp=20))),
          (.34, "s", olhar(dict(rx=.10, ry=1.42, rz=.60, rel=36, longe=.04))),
          (.52, "s", olhar(dict(rx=.30, ry=1.44, rz=.52, raz=24, rel=32, hw=0, cw=-6, dp=0))),
          (.80, "s", None)]
# ---- E Retorno: abre os braços, fecha os punhos e puxa tudo contra o peito. Puxa em .12
RETORNO = [(0, "s", olhar(dict(hw=0, sw=0, cw=0, hy=-.08, hp=2, cp=-4, kp=-8, rx=.52, ry=1.40, rz=.44, raz=30, rel=12, rr=0, rg=2, rc=1.0, lx=-.52, ly=1.40, lz=.44, laz=-30, lel=12, lr=0, lg=2, longe=.12))),
           (.12, "x", olhar(dict(hy=-.20, hz=-.07, hp=10, sp=6, cp=14, kp=-20, rx=.20, ry=1.22, rz=.16, raz=-30, rel=40, rg=0, rc=1.7, lx=-.20, ly=1.22, lz=.16, laz=30, lel=40, lg=0, lc=1.7, longe=-.14, abre=-16, dz=-.26))),
           (.26, "d", dict(hy=-.22, cp=17)),
           (.40, "x", olhar(dict(hy=-.09, hz=.02, hp=3, sp=0, cp=-6, kp=-6, rx=.60, ry=1.28, rz=.04, raz=80, rel=0, rg=2, rc=1.0, lx=-.60, ly=1.28, lz=.04, laz=-80, lel=0, lg=2, lc=1.0, longe=.16, abre=10))),
           (.80, "s", None)]
# ---- Shift Atração: voa rasante com a mão na frente, puxado pela lâmina; as outras viram cauda
ATRACAO = [(0, "s", dict(hw=-10, sw=-4, cw=-12, kw=22, hy=-.24, hz=.04, hp=44, sp=10, cp=8, kp=-52, rx=.06, ry=1.36, rz=.74, raz=0, rel=4, rr=-60, rg=1.9, rc=.6, lx=-.40, ly=1.00, lz=-.42, laz=-165, lel=-10, lg=1.7, lr=0,
                         dx=0, ex=0, dy=.26, dz=-.62, dp=78, dw=4, ey=.20, ez=-.30, ep=66, ew=-4, sobe=-20, aponta=-1.1, abre=-14, longe=.06)),
           (.12, "d", dict(hy=-.20, dy=.30, longe=.10)),
           (.22, "s", dict(hy=-.22, hp=22, sp=6, cp=8, kp=-26, hw=0, cw=0, kw=0, dy=.02, dz=-.42, dp=36, ey=0, ez=.32, ep=-6, aponta=-.3, rx=.20, rz=.50, ry=1.20)),
           (.32, "d", dict(hy=-.25, hz=.04, hp=16, dy=0, dz=-.36, dp=24, ez=.34, ep=0, aponta=.3, longe=.02)),
           (.56, "s", None)]
# ---- R Suspensão, lançamento: varre a onda para a frente com os dois braços. Solta em .22
SUSPENDE = [(0, "s", dict(hw=30, sw=8, cw=20, kw=-50, hy=-.16, hp=6, cp=6, rx=.42, ry=1.00, rz=-.34, raz=130, rel=-20, rr=0, rg=1.8, lx=.02, ly=1.06, lz=.10, laz=80, lel=-20, lg=1.8, lr=0, f=.5, gira=0, longe=-.10)),
            (.12, "d", dict(hw=40, cw=28, kw=-60, hy=-.22, f=1, gira=60)),
            (.22, "x", olhar(dict(hw=-8, sw=-6, cw=-14, hy=-.10, hz=.12, hp=12, cp=8, rx=.22, ry=1.30, rz=.66, raz=6, rel=20, rg=2, rr=-60, lx=-.26, ly=1.28, lz=.60, laz=-6, lel=20, lg=2, lr=-60, gira=170, longe=.16, ez=.34, dp=26))),
            (.40, "s", dict(gira=240, longe=.04)),
            (.72, "s", dict(BASE, gira=240, f=0))]
# ---- R Suspensão, ergue e derruba: 1,1 s com os braços no alto e as lâminas girando; os punhos descem em 1.10
DERRUBA = [(0, "s", dict(hw=0, sw=0, cw=0, kw=0, hy=-.18, hp=10, cp=10, rx=.34, ry=1.02, rz=.40, raz=0, rel=10, rr=60, rg=1.2, lx=-.34, ly=1.02, lz=.40, laz=0, lel=10, lr=60, lg=1.2, f=.6, gira=0)),
           (.24, "x", dict(hy=.02, hp=-5, sp=-6, cp=-12, kp=-8, rx=.42, ry=1.90, rz=.16, raz=20, rel=66, rr=0, rg=1.9, lx=-.42, ly=1.90, lz=.16, laz=-20, lel=66, lr=0, lg=1.9, f=1, gira=150, longe=.16, dy=.14, dp=40, ey=.18, ep=36, l1y=.5, l2y=.5, l3y=.5, l4y=.5, l5y=.5, l6y=.5)),
           (.90, "l", dict(hy=.06, dy=.18, ey=.22, gira=640, longe=.26)),
           (1.00, "s", dict(cp=-17, ry=1.96, ly=1.96, gira=690)),
           (1.10, "a", olhar(dict(hy=-.34, hz=.08, hp=28, sp=10, cp=18, kp=-34, rx=.26, ry=.62, rz=.46, raz=0, rel=-50, rg=0, lx=-.26, ly=.62, lz=.46, laz=0, lel=-50, lg=0, dy=0, dp=52, dz=-.34, ey=0, ep=0, ez=.32, gira=720, longe=-.05, l1y=-.3, l2y=-.3, l3y=-.3, l4y=-.3, l5y=-.3, l6y=-.3))),
           (1.24, "d", dict(hy=-.36, cp=20)),
           (1.60, "s", dict(BASE, gira=720))]
FREIA = [(0, "s", dict(CORRE, dz=-.20, ez=.34, ep=-14)),
         (.09, "d", dict(hy=-.21, hp=-3, sp=0, cp=2, kp=-8, hz=.05, ez=.36, ep=0, rx=.50, ry=1.20, rz=.10, raz=40, rel=0, lx=-.50, ly=1.20, lz=.14, laz=-40, lel=0, aponta=.4)),
         (.22, "s", dict(hy=-.15, hp=8, cp=7, hz=.02, ez=.26, aponta=0)),
         (.44, "s", None)]
VIRA = [(0, "s", {}), (.07, "d", dict(hy=-.09, ey=.07, ez=.08, ep=18, hr=3)), (.14, "s", dict(ey=0, ez=.20, ep=0, dy=.07, dz=-.10, dp=22, hr=-4, hy=-.13)), (.22, "s", dict(dy=0, dz=-.20, dp=0, hr=-2)), (.36, "s", None)]
DANO = [(0, "s", {}),
        (.06, "x", dict(hz=-.11, hy=-.12, hp=-4, sp=-6, cp=-12, kp=10, cw=12, kw=12, rx=.52, ry=1.28, rz=.04, rel=30, lx=-.42, ly=1.26, lz=.22, laz=-20, lel=30, dz=-.30, om=.03, longe=.10, abre=12)),
        (.16, "s", dict(hz=-.06, hy=-.17, cp=12, kp=-2, cw=2, longe=0, abre=0)),
        (.42, "s", None)]
CAI = {"l%dy" % i: -1.05 - .10 * i for i in range(1, 7)}
MORTE = [(0, "s", {}),
         (.12, "x", dict(hz=-.13, hy=-.08, hp=-12, sp=-8, cp=-16, kp=-8, rx=.54, ry=1.44, rz=.0, raz=70, rel=40, rg=2, lx=-.52, ly=1.42, lz=.05, laz=-70, lel=40, lg=2, lc=.8, dz=-.24, ez=.08, longe=.20)),
         (.46, "a", dict(hw=0, sw=0, cw=0, kw=0, hz=-.04, hy=-.54, hp=4, sp=6, cp=12, kp=16, rx=.40, ry=1.02, rz=.24, raz=20, rel=-30, rg=0, lx=-.38, ly=1.00, lz=.24, laz=-20, lel=-30, lg=0, dz=-.46, dp=66, ez=-.42, ep=66, sobe=-30)),
         (.62, "s", dict(hy=-.51, cp=20, kp=22, cr=5)),
         (1.0, "a", dict(CAI, hy=-.84, hz=.10, hp=80, sp=3, cp=0, kp=-10, kw=40, cr=0, rx=.52, ry=.84, rz=.66, raz=40, rel=0, lx=-.46, ly=.84, lz=.86, laz=-10, lel=0, dz=-.68, dp=80, ez=-.64, ep=80)),
         (1.07, "d", dict(hy=-.81, hp=78)),
         (1.18, "s", dict(hy=-.84, hp=81)),
         (1.60, "s", {})]


def selecao():
    """apresenta as lâminas: abre a mão, elas giram em volta dele e voltam ao leque."""
    b = dict(BASE, hw=6, sw=0, cw=-2, kw=2, hp=0, sp=0, cp=-3, kp=-4, hy=-.04, rx=.36, ry=1.36, rz=.36, raz=10, rel=60, rr=0, rg=1.7, lx=-.42, ly=1.00, lz=.10, laz=-30, lel=-40, lr=0, lg=1.0)
    ini, fim = parada(4.0, BASE, .9), parada(4.0, b, .8)
    out = []
    for i, (p, q) in enumerate(zip(ini, fim)):
        t = i / FPS
        u = facilita(np.clip((t - .5) / .5, 0, 1), "s") * (1 - facilita(np.clip((t - 3.1) / .6, 0, 1), "s"))
        o = {k: p[k] + (q[k] - p[k]) * u for k in p}
        o["f"] = facilita(np.clip((t - .8) / .5, 0, 1), "s") * (1 - facilita(np.clip((t - 2.6) / .6, 0, 1), "s"))
        o["gira"] = 360 * facilita(np.clip((t - .7) / 2.5, 0, 1), "s")
        out.append(o)
    return out


CONTINUOS = {"idle": (parada, 0.4), "run": (corrida, 6.0), "andar_mirando": (lambda: corrida(base=MIRA), 5.0), "stun": (tonta, 0.0), "selecao": (selecao, 0.6)}
GOLPES = {"lanca_d": LANCA_D, "lanca_e": LANCA_E, "q_desvio": DESVIO, "e_retorno": RETORNO, "atracao": ATRACAO, "ult_onda": SUSPENDE, "ult_derruba": DERRUBA,
          "freada": FREIA, "virada": VIRA, "hurt": DANO, "die": MORTE}


def todos():
    C = {}
    for nome in list(CONTINUOS) + list(GOLPES):
        ciclo = nome in CONTINUOS
        ps = CONTINUOS[nome][0]() if ciclo else serie(GOLPES[nome])
        t, o, er = assar(ps, ciclo, CONTINUOS[nome][1] if ciclo else (4.0 if nome in ("freada", "atracao") else 0.0))
        ruim = {k: round(float(x), 3) for k, x in er.items() if (k == "pulso" and x > 30) or (k in ("pe", "mao") and x > .02) or (k == "recuo" and x > .08)}
        print("%-14s %.2fs %s" % (nome, t[-1], ruim or "mãos e pés certos"))
        C[nome] = (t, o)
    return C
