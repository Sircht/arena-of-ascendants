"""Animação do Sirius: poses-chave escritas à mão por clipe. Fantasia: um rei do trovão, pesado e seguro; o cajado chega antes
do corpo e é dele que sai toda a magia, a mão esquerda só rege. Letras e facilidades iguais às da Vorana
(ferramentas/vorana/animacao.py), mais as do cajado e dos tambores (poses.py): ca ce, cy cg cristal, ts tl tg tz tf tambores."""
import importlib.util
import os
import numpy as np

_s = importlib.util.spec_from_file_location("animacao_vorana", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../vorana/animacao.py"))
_m = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_m)
FPS, olhar, assar, facilita = _m.FPS, _m.olhar, _m.assar, _m.facilita
SOLTOS = dict(cy=0, cg=0, ts=0, tl=0, tg=0, tz=0, tf=0, ca=0, ce=86)
BASE = dict(_m.BASE, **SOLTOS)
BASE.update(hx=0, hy=-.020, hz=0, hp=0, hw=-10, hr=0, sp=0, sw=3, sr=0, cp=-3, cw=5, cr=0, kp=0, kw=2, kr=0,
            rx=.50, ry=1.22, rz=.30, rc=1.1, rg=1, lx=-.42, ly=1.02, lz=.12, laz=20, lel=-62, lr=10, lc=1.1, lg=0,
            dx=.03, dy=0, dz=.06, dw=14, dp=0, ex=-.05, ey=0, ez=-.09, ew=-26, ep=0)
CORRE = dict(BASE, hy=-.075, hp=10, hw=0, sp=5, sw=0, cp=5, cw=0, kp=-16, kw=0, rx=.44, ry=1.12, rz=.12, ca=10, ce=52, lx=-.36, ly=1.14, lz=.02, laz=0, lel=0, lr=0, lg=.2, tz=.08)
MIRA = dict(CORRE, hp=5, sp=2, cp=1, kp=-6, hw=-14, cw=8, kw=6, rx=.34, ry=1.30, rz=.44, ca=0, ce=58, lx=-.40, ly=1.18, lz=.22, laz=0, lel=20, lg=1.8)
serie = lambda lista, base=BASE: _m.serie(lista, base)


def _solto(ps, forca=1.0):
    n = len(ps) - 1
    for i, p in enumerate(ps):
        f = i / n
        p["cg"] += 120 * f                                   # cristal de seis lados: um terço de volta fecha o ciclo
        p["cy"] += .008 * forca * np.sin(2 * np.pi * f)
        p["tf"] += 360 * f
    return ps


def parada(dur=3.2, base=BASE, forte=1.0):
    ps, n = [], round(dur * FPS)
    for i in range(n + 1):
        a = 2 * np.pi * i / n
        p = dict(base)
        p["hy"] -= .008 * (1 - np.cos(a)) * forte
        p["cp"] -= 1.8 * np.sin(a - .3) * forte
        p["cw"] += 1.6 * np.sin(a - .9)
        p["kw"] += 3.0 * np.sin(a + .7)
        p["kp"] += 1.2 * np.sin(a - 1.0)
        p["ry"] += .008 * np.sin(a - .5)
        p["ly"] += .012 * np.sin(a - .7)
        p["lel"] += 5 * np.sin(a - 1.4)
        p["ts"] += .015 * np.sin(a - .6)
        ps.append(p)
    return _solto(ps)


def corrida(base=CORRE, T=.6, braco=1.0):
    ps = _m.corrida(T, .40, .32, .21, base, 0)
    n = len(ps) - 1
    for i, p in enumerate(ps):
        c = np.cos(2 * np.pi * i / n - .25)
        p["lz"] += .22 * c * braco
        p["ly"] += .08 * c * braco
        p["lel"] += 26 * c * braco
        p["rz"] -= .06 * c * braco
        p["ry"] += .020 * np.sin(4 * np.pi * i / n)
        p["ce"] += 3 * np.sin(4 * np.pi * i / n - .8)
    return _solto(ps)


def tonta(dur=1.6):
    ps = _m.tonta(dur)
    b = dict(hy=-.13, rx=.42, ry=1.10, rz=.34, ca=20, ce=70, rg=1, rc=1.0)
    for i, p in enumerate(ps):
        a = 2 * np.pi * i / (len(ps) - 1)
        p.update(SOLTOS)
        p.update(b)
        p["ca"] += 14 * np.sin(a)
        p["ts"], p["tl"] = -.20 + .05 * np.sin(a), .04
    return _solto(ps, 2.0)


# ---- M1 Centelha: estocada curta com o cajado, alternando o lado de onde vem. Solta em .12
CENT1 = [(0, "s", olhar(dict(hw=-20, sw=-4, cw=-14, rx=.44, ry=1.30, rz=.10, ca=30, ce=74, lx=-.34, ly=1.20, lz=.24, laz=10, lel=10, lg=1.6))),
         (.12, "x", olhar(dict(hw=8, sw=4, cw=16, hp=5, cp=4, hz=.04, rx=.20, ry=1.36, rz=.56, ca=0, ce=46, lx=-.44, ly=1.10, lz=-.06, tl=.04))),
         (.24, "d", olhar(dict(rx=.23, ry=1.34, rz=.52, ce=52, tl=0))),
         (.70, "s", None)]
CENT2 = [(0, "s", olhar(dict(hw=12, sw=5, cw=18, rx=.10, ry=1.32, rz=.30, ca=-40, ce=70, lx=-.40, ly=1.16, lz=.10, laz=10, lel=0, lg=1.4))),
         (.12, "x", olhar(dict(hw=-10, sw=-4, cw=-10, hp=5, cp=3, hz=.04, rx=.36, ry=1.40, rz=.52, ca=8, ce=48, lx=-.46, ly=1.14, lz=.04, tl=.04))),
         (.24, "d", olhar(dict(rx=.36, ry=1.36, rz=.48, ce=54, tl=0))),
         (.70, "s", None)]
# ---- Q Lança: puxa o cajado para trás na carga (charge), estoca com o corpo todo. Solta em .10
CARGA = dict(BASE, hw=-34, sw=-6, cw=-20, kw=52, hy=-.10, hp=4, cp=2, rx=.42, ry=1.22, rz=.16, ca=0, ce=60, rc=1.4, lx=-.16, ly=1.42, lz=.54, laz=6, lel=20, lr=0, lg=2, dz=-.24, dx=.06, dw=40, ez=.26, ew=-6, tl=.10, ts=.05)
LANCA = [(0, "s", dict(CARGA)),
         (.10, "x", olhar(dict(hw=18, sw=8, cw=22, hz=.14, hy=-.13, hp=10, cp=8, rx=.10, ry=1.36, rz=.66, ca=0, ce=30, rc=.8, lx=-.52, ly=1.12, lz=-.20, laz=-120, lel=-10, lg=1.6, tl=.22, tz=.10))),
         (.30, "d", olhar(dict(hz=.10, hw=14, rx=.13, ry=1.33, rz=.60, ce=36, tl=.05))),
         (.75, "s", None)]
# ---- E Julgamento: ergue o cajado e o raio sobe; bate o pé do cajado no chão. Sobe em .20
JULGA = [(0, "s", olhar(dict(hw=0, sw=0, cw=0, cp=6, hy=-.08, rx=.40, ry=1.08, rz=.34, ca=0, ce=80))),
         (.20, "x", dict(hy=.0, hw=-4, cp=-14, kp=-22, rx=.36, ry=1.78, rz=.26, ca=0, ce=86, lx=-.50, ly=1.66, lz=.16, laz=-40, lel=50, lg=2, ts=.16, tl=.10, cy=.02)),
         (.42, "s", dict(ry=1.82)),
         (.62, "a", dict(hy=-.10, hp=8, cp=10, kp=4, rx=.42, ry=1.20, rz=.40, ce=88, lx=-.50, ly=1.04, lz=.20, laz=-20, lel=-40, ts=-.03, tl=0, cy=0)),
         (1.05, "s", None)]
# ---- Shift: encolhe, some na esfera e volta abrindo a capa
ESFERA = [(0, "s", dict(CORRE, hy=-.18, hp=36, cp=14, kp=-20, rx=.30, ry=1.20, rz=.36, ca=0, ce=14, lx=-.26, ly=1.20, lz=.30, tl=-.30, tz=.10, dz=-.40, dp=40, ez=.10)),
          (.35, "l", dict(tg=180, hp=30)),
          (.50, "x", dict(BASE, hy=-.12, hp=2, cp=-6, rx=.56, ry=1.30, rz=.26, ca=40, ce=70, lx=-.58, ly=1.24, lz=.10, laz=-80, lel=10, lg=2, tg=360, tl=.14)),
          (.85, "s", dict(BASE, tg=360))]
# ---- C voltar a humano: a luz desce e ele se ergue já com o cajado na mão
VOLTA = [(0, "s", dict(hy=-.36, hp=30, cp=22, kp=20, rx=.34, ry=.96, rz=.46, ca=0, ce=84, lx=-.36, ly=.76, lz=.36, laz=0, lel=-50, tl=-.45, ts=-.30, dz=.26, ez=-.26, ep=34)),
         (.30, "x", dict(hy=-.02, hp=-3, cp=-10, kp=-6, rx=.50, ry=1.32, rz=.30, lx=-.52, ly=1.20, lz=.14, laz=-40, lel=0, lg=2, tl=.12, ts=.05, dz=.06, ez=-.09, ep=0)),
         (.70, "s", None)]
FREIA = [(0, "s", dict(CORRE)),
         (.12, "d", dict(hp=-7, cp=-5, kp=2, hy=-.10, dz=.22, ez=-.16, rz=.36, ce=76)),
         (.28, "s", dict(hp=2, cp=0, hy=-.04)),
         (.55, "s", None)]
VIRA = [(0, "s", {}), (.12, "d", dict(hr=3, cr=-3, hy=-.04)), (.24, "s", dict(hr=-1, cr=1)), (.40, "s", None)]
DANO = [(0, "s", {}),
        (.06, "x", dict(hz=-.08, hp=-6, sp=-4, cp=-10, cw=12, kp=10, rx=.54, ry=1.26, rz=.20, ce=74, lx=-.54, ly=1.20, lz=.10, lel=10, tl=.12, ts=.05)),
        (.18, "s", dict(hz=-.04, cp=5, hp=2, tl=0)),
        (.44, "s", None)]
# morte: ajoelha apoiado no cajado, os tambores caem, tomba de frente
MORTE = [(0, "s", {}),
         (.12, "x", dict(hz=-.10, hy=-.05, hp=-10, sp=-6, cp=-14, kp=-8, rx=.58, ry=1.40, rz=.16, ce=70, lx=-.58, ly=1.36, lz=.06, laz=-60, lel=30, tl=.20)),
         (.50, "a", dict(hz=-.02, hw=0, sw=0, cw=0, kw=0, hy=-.50, hp=8, sp=6, cp=12, kp=18, rx=.36, ry=1.06, rz=.44, ca=0, ce=84, lx=-.38, ly=.80, lz=.26, laz=-10, lel=-50, dx=0, ex=0, dz=.10, ez=-.44, ep=60, ts=-1.05, tl=.10)),
         (.80, "s", dict(hy=-.53, cp=20, kp=26, ts=-1.35)),
         (1.20, "a", dict(hy=-.86, hz=.12, hp=80, sp=3, cp=0, kp=-4, kw=30, rx=.62, ry=.30, rz=.70, ca=70, ce=2, lx=-.48, ly=.26, lz=.80, laz=-10, lel=0, dz=-.62, dp=80, ez=-.64, ep=80, ts=-1.42)),
         (1.28, "d", dict(hy=-.83, hp=78)),
         (1.38, "s", dict(hy=-.86, hp=81)),
         (1.70, "s", {})]


def carregando(dur=.6):
    ps, n = [], round(dur * FPS)
    for i in range(n + 1):
        a = 2 * np.pi * i / n
        p = dict(CARGA)
        p["rx"] += .006 * np.sin(2 * a)
        p["ry"] += .008 * np.sin(3 * a)
        p["cp"] += 1.0 * np.sin(a)
        p["tl"] += .03 * np.sin(a)
        ps.append(p)
    return _solto(ps, 1.5)


def selecao():
    """ergue o cajado, os tambores dão a volta e respondem."""
    b = dict(BASE, hw=-4, cp=-8, kp=-8, rx=.44, ry=1.62, rz=.30, ca=0, ce=84, lx=-.52, ly=1.30, lz=.22, laz=-30, lel=30, lg=2)
    ini, fim = parada(4.0, BASE, .9), parada(4.0, b, .8)
    out = []
    for i, (p, q) in enumerate(zip(ini, fim)):
        t = i / FPS
        u = facilita(np.clip((t - .5) / .4, 0, 1), "s") * (1 - facilita(np.clip((t - 2.9) / .6, 0, 1), "s"))
        o = {k: p[k] + (q[k] - p[k]) * u for k in p}
        o["tl"] += .16 * u
        out.append(o)
    return out


CONTINUOS = {"idle": (parada, .35), "run": (corrida, 4.0), "andar_mirando": (lambda: corrida(MIRA, .7, 0), 2.6), "charge": (carregando, .6), "stun": (tonta, 0.0), "selecao": (selecao, .5)}
GOLPES = {"centelha_a": CENT1, "centelha_b": CENT2, "q_lanca": LANCA, "e_julga": JULGA, "esfera": ESFERA, "volta": VOLTA, "freada": FREIA, "virada": VIRA, "hurt": DANO, "die": MORTE}


def todos():
    C = {}
    for nome in list(CONTINUOS) + list(GOLPES):
        ciclo = nome in CONTINUOS
        ps = CONTINUOS[nome][0]() if ciclo else serie(GOLPES[nome])
        t, o, er = assar(ps, ciclo, CONTINUOS[nome][1] if ciclo else (3.0 if nome in ("freada", "esfera") else .3))
        ruim = {k: round(float(x), 3) for k, x in er.items() if (k == "pulso" and x > 30) or (k in ("pe", "mao") and x > .02) or (k == "recuo" and x > .08)}
        print("%-14s %.2fs %s" % (nome, t[-1], ruim or "mãos e pés certos"))
        C[nome] = (t, o)
    return C
