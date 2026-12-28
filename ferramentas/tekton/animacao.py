"""Animação do Tekton: poses-chave escritas à mão por clipe. Fantasia: um arquiteto que rege o espaço; flutua, nunca pisa com
força, e as mãos chegam antes do corpo. Letras e facilidades iguais às da Vorana (ferramentas/vorana/animacao.py, de onde vêm as
contas), mais as do que flutua (poses.py): cy/cg cristal, a1 a a3 e at anéis, os/ol/oa/og/o1..o3 obeliscos."""
import importlib.util
import os
import numpy as np

_s = importlib.util.spec_from_file_location("animacao_vorana", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../vorana/animacao.py"))
_m = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_m)
FPS, olhar, assar, facilita = _m.FPS, _m.olhar, _m.assar, _m.facilita
SOLTOS = dict(cy=0, cg=0, a1=0, a2=0, a3=0, at=1, os=0, ol=0, oa=1, og=0, o1=0, o2=0, o3=0)
# guarda: no ar, pés de bailarino em ponta, uma palma oferecida e a outra regendo embaixo
BASE = dict(SOLTOS, hx=0, hy=.27, hz=0, hp=0, hw=8, hr=0, sp=0, sw=-3, sr=0, cp=-3, cw=-5, cr=0, kp=0, kw=0, kr=0, gy=0, om=0,
            rx=.56, ry=1.30, rz=.22, raz=42, rel=18, rr=60, rc=1.0, rg=1.7, lx=-.54, ly=1.10, lz=.16, laz=-48, lel=-12, lr=30, lc=1.0, lg=1.5,
            dx=-.05, dy=.21, dz=.02, dw=8, dp=64, ex=.06, ey=.13, ez=-.05, ew=-8, ep=72)
# voo: corpo deitado para a frente, pernas juntas atrás, braços abertos para as fitas correrem
CORRE = dict(BASE, hy=.22, hp=26, hw=0, sp=6, sw=0, cp=4, cw=0, kp=-30, rx=.58, ry=1.24, rz=-.10, raz=105, rel=-6, rr=20, rg=1.6, lx=-.58, ly=1.24, lz=-.10, laz=-105, lel=-6, lr=20, lg=1.6,
             dx=-.05, dy=.34, dz=-.42, dw=4, dp=84, ex=.05, ey=.26, ez=-.50, ew=-4, ep=88, os=-.05, ol=.08)
MIRA = dict(CORRE, hp=14, cp=0, kp=-14, dz=-.24, ez=-.32, dy=.28, ey=.20, rx=.34, ry=1.40, rz=.42, raz=6, rel=8, rr=0, lx=-.46, ly=1.26, lz=.20, laz=-30, lel=0)
serie = lambda lista, base=BASE: _m.serie(lista, base)


def _flutua(ps, forca=1.0, voltas=1):
    """anéis dão voltas inteiras no ciclo, o cristal um quarto, e cada obelisco sobe no seu tempo."""
    n = len(ps) - 1
    for i, p in enumerate(ps):
        f = i / n
        a = 2 * np.pi * f * voltas
        p["a1"] += 360 * f
        p["a2"] -= 360 * f
        p["a3"] += 360 * f
        p["cg"] += 90 * f
        p["cy"] += .012 * forca * np.sin(a - .8)
        for k in range(3):
            p["o%d" % (k + 1)] += .040 * forca * np.sin(a - k * 2.1)
    return ps


def parada(dur=3.6, base=BASE, forte=1.0):
    ps, n = [], round(dur * FPS)
    for i in range(n + 1):
        a = 2 * np.pi * i / n
        p = dict(base)
        sobe = .034 * np.sin(a) * forte
        p["hy"] += sobe
        p["dy"] += sobe * 1.0 + .010 * np.sin(a - 1.2)
        p["ey"] += sobe * 1.0 + .014 * np.sin(a - 1.6)
        p["hx"] += .012 * np.sin(a - .7)
        p["cp"] += 1.6 * np.sin(a - .5) * forte
        p["cw"] += 2.0 * np.sin(a - .9)
        p["kr"] += 2.5 * np.sin(a + .7)
        for m, d in (("l", 0), ("r", 1.3)):
            p[m + "y"] += .026 * np.sin(a - .9 - d) * forte
            p[m + "x"] += .012 * np.sin(a - .4 - d)
            p[m + "el"] += 9 * np.sin(a - 1.6 - d)
            p[m + "g"] -= .25 * (1 + np.sin(a - 1.8 - d))
        ps.append(p)
    return _flutua(ps)


def voo(dur=1.6, base=CORRE):
    ps, n = [], round(dur * FPS)
    for i in range(n + 1):
        a = 2 * np.pi * i / n
        p = dict(base)
        p["hy"] += .022 * np.sin(a)
        p["hr"] += 2.5 * np.sin(a)
        p["cr"] -= 2.0 * np.sin(a - .4)
        for k, d in (("d", 0), ("e", 2.2)):
            p[k + "y"] += .030 * np.sin(a - .8 - d)
            p[k + "z"] += .030 * np.sin(a - 1.4 - d)
        for m, d in (("l", 0), ("r", .9)):
            p[m + "y"] += .024 * np.sin(a - .9 - d)
            p[m + "el"] += 6 * np.sin(a - 1.5 - d)
        ps.append(p)
    return _flutua(ps, .8)


def tonta(dur=1.6):
    b = dict(BASE, hw=0, sw=0, cw=0, hy=.10, hp=10, sp=6, cp=12, kp=16, rx=.44, ry=1.00, rz=.14, raz=20, rel=-50, rr=0, rg=.3, lx=-.44, ly=1.00, lz=.14, laz=-20, lel=-50, lr=0, lg=.3, dy=.03, ey=.02, dp=40, ep=46, at=1.5, os=-.35)
    ps, n = [], round(dur * FPS)
    for i in range(n + 1):
        a = 2 * np.pi * i / n
        p = dict(b)
        p["hx"] += .055 * np.sin(a)
        p["hr"] += 6 * np.sin(a)
        p["cr"] += 6 * np.sin(a - .5)
        p["kr"] += 16 * np.sin(a - 1)
        ps.append(p)
    return _flutua(ps, 2.0)


# ---- M1 Prisma: a palma empurra o cristal, uma mão de cada vez. Solta em .14
def prisma(m, o, s):
    k = lambda pref, **q: {pref + a: b for a, b in q.items()}
    return [(0, "s", olhar(dict(k(m, x=.30 * s, y=1.50, z=.02, az=10 * s, el=44, r=0, c=1.1, g=1.8), **k(o, x=-.40 * s, y=1.20, z=.26, az=-30 * s, el=6, r=30, c=1.0, g=1.6), hw=16 * s, sw=5 * s, cw=16 * s, cp=-5))),
            (.14, "x", olhar(dict(k(m, x=.10 * s, y=1.42, z=.62, az=0, el=56, r=0, c=.8, g=2), **k(o, x=-.54 * s, y=1.12, z=-.10, az=-100 * s, el=-10), hw=-10 * s, sw=-6 * s, cw=-18 * s, hz=.05, hp=6, cp=5, cy=.02, a1=40, a2=-40, ol=.05))),
            (.28, "d", olhar(dict(k(m, x=.14 * s, y=1.44, z=.56, el=40), hw=-6 * s, cw=-12 * s, ol=0))),
            (.80, "s", None)]


PRISMA_D, PRISMA_E = prisma("r", "l", 1), prisma("l", "r", -1)
# ---- Q Erguer Obelisco: ergue o braço, aponta o céu e puxa a pedra para baixo. Puxa em .20
ERGUE = [(0, "s", olhar(dict(hw=14, cw=12, cp=-8, rx=.30, ry=1.56, rz=.10, raz=10, rel=70, rr=0, rg=2, lx=-.46, ly=1.10, lz=.10))),
         (.12, "x", olhar(dict(hy=.34, dy=.28, ey=.20, hw=18, cw=16, cp=-14, kp=-10, rx=.24, ry=1.96, rz=.06, raz=10, rel=80, os=.14, cy=.03))),
         (.24, "a", olhar(dict(hy=.17, dy=.12, ey=.06, hw=-10, cw=-14, hp=8, cp=10, kp=4, rx=.20, ry=1.02, rz=.56, raz=0, rel=-44, rg=1.8, lx=-.56, ly=1.30, lz=-.06, laz=-100, lel=10, os=-.06, cy=-.02))),
         (.40, "d", dict(hy=.19)),
         (.80, "s", None)]
# ---- E Fechar a Linha: abre os braços e junta as palmas, o ar vira parede. Fecha em .20
FECHA = [(0, "s", olhar(dict(hw=0, sw=0, cw=0, cp=-10, rx=.62, ry=1.40, rz=.14, raz=70, rel=6, rr=0, rg=2, lx=-.62, ly=1.40, lz=.14, laz=-70, lel=6, lr=0, lg=2, oa=1.2, ol=.10))),
         (.20, "x", olhar(dict(cp=9, hp=6, hz=.03, rx=.075, ry=1.36, rz=.50, raz=0, rel=50, lx=-.075, ly=1.36, lz=.50, laz=0, lel=50, a1=120, a2=-120, a3=120, oa=.7, ol=-.02))),
         (.44, "d", dict(cp=7)),
         (.62, "s", olhar(dict(cp=0, hp=2, rx=.34, ry=1.38, rz=.42, raz=30, rel=30, lx=-.34, ly=1.38, lz=.42, laz=-30, lel=30, oa=1, ol=0))),
         (.95, "s", None)]
# ---- Shift Trânsito Astral: encolhe em torno do cristal e voa esticado, como uma seta
TRANSITO = [(0, "s", dict(CORRE, hy=.16, hp=66, sp=4, cp=0, kp=-40, rx=.20, ry=1.40, rz=.62, raz=0, rel=6, rr=0, lx=-.20, ly=1.36, lz=.56, laz=0, lel=6, lr=0, dy=.52, dz=-.66, dp=88, ey=.46, ez=-.72, ep=88, a1=90, a2=-90, oa=.3, ol=.15)),
            (.20, "d", dict(a1=270, a2=-270)),
            (.32, "x", dict(BASE, hy=.34, dy=.27, ey=.20, hp=-6, cp=-10, rx=.64, ry=1.48, rz=.10, raz=80, rel=24, lx=-.64, ly=1.48, lz=.10, laz=-80, lel=24, a1=360, a2=-360, oa=1, ol=.10)),
            (.70, "s", None)]
# ---- R Pirâmide Celeste: os três cantos sobem com as mãos, que se unem em ponta sobre o cristal e descem no fim
PIRAMIDE = [(0, "s", dict(hw=0, sw=0, cw=0, kw=0, hp=6, cp=10, kp=8, hy=.18, dy=.12, ey=.06, rx=.40, ry=.98, rz=.36, raz=30, rel=-30, rr=0, rg=1.6, lx=-.40, ly=.98, lz=.36, laz=-30, lel=-30, lr=0, lg=1.6)),
            (.30, "x", dict(hy=.42, dy=.35, ey=.27, hp=-4, cp=-14, kp=-10, rx=.58, ry=1.86, rz=.06, raz=60, rel=64, rg=2, lx=-.58, ly=1.86, lz=.06, laz=-60, lel=64, lg=2, a1=180, a2=-180, a3=180, os=.30, ol=.20, cy=.05)),
            (.60, "s", dict(rx=.13, ry=2.02, rz=.18, raz=-30, rel=74, lx=-.13, ly=2.02, lz=.18, laz=30, lel=74, a1=360, a2=-360, a3=360, og=120)),
            (.95, "s", dict(hy=.38, dy=.31, ey=.23)),
            (1.40, "s", dict(BASE, a1=360, a2=-360, a3=360, og=360))]
# ---- desabamento: as duas mãos descem juntas. Bate em .14
DESABA = [(0, "s", dict(hw=0, sw=0, cw=0, hy=.36, dy=.29, ey=.21, cp=-10, rx=.16, ry=1.96, rz=.16, raz=0, rel=76, rr=0, lx=-.16, ly=1.96, lz=.16, laz=0, lel=76, lr=0)),
          (.14, "a", dict(hy=.12, dy=.06, ey=.02, hp=14, sp=6, cp=14, kp=-6, rx=.26, ry=.92, rz=.50, raz=0, rel=-50, lx=-.26, ly=.92, lz=.50, laz=0, lel=-50, cy=-.04)),
          (.34, "d", dict(cp=16)),
          (.80, "s", None)]
FREIA = [(0, "s", dict(CORRE)),
         (.12, "d", dict(hp=-8, cp=-6, kp=2, hy=.30, dz=.14, ez=.06, dy=.24, ey=.17, dp=60, ep=68, rz=.26, lz=.26, raz=40, laz=-40, ry=1.30, ly=1.26)),
         (.28, "s", dict(hp=2, cp=-1, hy=.25, dz=.05, ez=-.02)),
         (.55, "s", None)]
VIRA = [(0, "s", {}), (.12, "d", dict(hr=4, cr=-3, hy=.29)), (.24, "s", dict(hr=-2, cr=1)), (.40, "s", None)]
DANO = [(0, "s", {}),
        (.06, "x", dict(hz=-.10, hp=-6, sp=-5, cp=-12, cw=10, kp=12, rx=.60, ry=1.36, rz=.04, rel=36, lx=-.58, ly=1.30, lz=.10, lel=30, a1=-50, a2=50, cy=.03, os=.06, ol=.10)),
        (.18, "s", dict(hz=-.05, cp=6, hp=2, a1=-20, a2=20, ol=0)),
        (.44, "s", None)]
CAI = dict(o1=-1.0, o2=-1.0, o3=-1.36, ol=.12)
# morte: a luz falha, ele perde o voo, ajoelha e tomba; anéis fecham num plano só
MORTE = [(0, "s", {}),
         (.12, "x", dict(hz=-.10, hy=.30, hp=-12, sp=-8, cp=-16, kp=-8, rx=.64, ry=1.50, rz=.0, raz=80, rel=40, lx=-.62, ly=1.48, lz=.02, laz=-80, lel=40, a1=80, a2=-80, ol=.25)),
         (.50, "a", dict(CAI, hw=0, sw=0, cw=0, kw=0, hz=-.04, hy=-.54, hp=4, sp=6, cp=12, kp=16, rx=.42, ry=1.02, rz=.24, raz=20, rel=-30, rg=.3, lx=-.40, ly=1.00, lz=.24, laz=-20, lel=-30, lg=.3, dx=0, ex=0, dy=0, ey=0, dz=-.46, dp=66, ez=-.42, ep=66, at=.5)),
         (.66, "s", dict(hy=-.51, cp=20, kp=22, cr=5)),
         (1.04, "a", dict(hy=-.86, hz=.10, hp=80, sp=3, cp=0, kp=-4, kw=30, cr=0, rx=.54, ry=.84, rz=.66, raz=40, rel=0, lx=-.48, ly=.84, lz=.86, laz=-10, lel=0, dz=-.68, dp=80, ez=-.64, ep=80, at=.1, o1=-.76, o2=-.76, o3=-1.12, a1=180, a2=-180)),
         (1.12, "d", dict(hy=-.83, hp=78)),
         (1.22, "s", dict(hy=-.86, hp=81)),
         (1.60, "s", {})]


def selecao():
    """apresenta os obeliscos: ergue a palma e eles dão uma volta em torno dele."""
    b = dict(BASE, hw=0, cw=0, cp=-6, rx=.46, ry=1.52, rz=.30, raz=20, rel=60, rr=0, rg=1.8, lx=-.52, ly=1.12, lz=.18)
    ini, fim = parada(4.0, BASE, .9), parada(4.0, b, .8)
    out = []
    for i, (p, q) in enumerate(zip(ini, fim)):
        t = i / FPS
        u = facilita(np.clip((t - .5) / .5, 0, 1), "s") * (1 - facilita(np.clip((t - 3.1) / .6, 0, 1), "s"))
        o = {k: p[k] + (q[k] - p[k]) * u for k in p}
        o["og"] = 360 * facilita(np.clip((t - .6) / 2.8, 0, 1), "s")
        o["ol"] += .16 * u
        out.append(o)
    return out


CONTINUOS = {"idle": (parada, 0.3), "run": (voo, 4.5), "andar_mirando": (lambda: voo(base=MIRA), 3.0), "stun": (tonta, 0.0), "selecao": (selecao, 0.4)}
GOLPES = {"prisma_d": PRISMA_D, "prisma_e": PRISMA_E, "q_ergue": ERGUE, "e_fecha": FECHA, "transito": TRANSITO, "ult_piramide": PIRAMIDE, "ult_desaba": DESABA,
          "freada": FREIA, "virada": VIRA, "hurt": DANO, "die": MORTE}


def todos():
    C = {}
    for nome in list(CONTINUOS) + list(GOLPES):
        ciclo = nome in CONTINUOS
        ps = CONTINUOS[nome][0]() if ciclo else serie(GOLPES[nome])
        t, o, er = assar(ps, ciclo, CONTINUOS[nome][1] if ciclo else (3.5 if nome in ("freada", "transito") else 0.0))
        ruim = {k: round(float(x), 3) for k, x in er.items() if (k == "pulso" and x > 30) or (k in ("pe", "mao") and x > .02) or (k == "recuo" and x > .08)}
        print("%-14s %.2fs %s" % (nome, t[-1], ruim or "mãos e pés certos"))
        C[nome] = (t, o)
    return C
