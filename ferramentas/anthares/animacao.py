"""Animação do Anthares: poses-chave escritas à mão por clipe. Fantasia: rei brutal que nunca tem pressa. A lança pesa: o
quadril puxa, os ombros seguem, a lâmina chega por último e o corpo demora a parar. Fora do golpe ela arrasta no chão.
Letras e facilidades iguais às do Mori (ferramentas/mori/animacao.py, de onde vêm as contas): rx ry rz = mão no cabo,
raz rel = para onde a lâmina aponta, rr = giro da lâmina; lx ly lz = mão livre; duas e pd = mão livre no cabo (poses.py)."""
import importlib.util
import os
import numpy as np

_s = importlib.util.spec_from_file_location("animacao_mori", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../mori/animacao.py"))
_m = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_m)
FPS, olhar, assar, facilita = _m.FPS, _m.olhar, _m.assar, _m.facilita
# guarda: peito aberto, queixo baixo, lança caída para o lado com a ponta quase no chão, braço nu solto
BASE = dict(hx=0, hy=-.045, hz=0, hp=3, hw=10, hr=0, sp=3, sw=-3, sr=0, cp=5, cw=-4, cr=0, kp=0, kw=-3, kr=0, gy=0, om=0, enterra=.02,
            rx=.60, ry=1.10, rz=.12, raz=62, rel=-37, rr=0, rc=.9, rsolta=0, lx=-.56, ly=1.06, lz=.14, laz=-72, lel=0, lr=62, lc=.9, lsolta=0, duas=0, pd=.42,
            dx=.045, dy=0, dz=-.12, dw=28, dp=0, ex=-.045, ey=0, ez=.14, ew=-14, ep=0)
CORRE = dict(BASE, hy=-.085, hp=13, hw=0, sp=6, sw=0, cp=8, cw=0, kp=-16, kw=0, enterra=.0,
             rx=.58, ry=1.10, rz=-.10, raz=154, rel=-33, rc=.8, lx=-.50, ly=1.14, lz=.20, laz=-80, lr=40)
MARCHA = dict(CORRE, hy=-.13, hp=19, sp=8, cp=10, kp=-28, hw=14, cw=6, kw=-18, rx=.40, ry=1.12, rz=.06, raz=-8, rel=-4, duas=1, pd=.44)
DUAS = dict(duas=1, pd=.42)


def serie(lista, base=BASE):
    return _m.serie(lista, base)


def parada(dur=3.4, base=BASE, forte=1.0):
    ps = _m.parada(dur, base, .8 * forte)
    n = len(ps) - 1
    for i, p in enumerate(ps):
        a = 2 * np.pi * i / n
        p["cp"] += 1.6 * np.sin(2 * a - .2)
        p["raz"] += 2.5 * np.sin(a - .6)
        p["lz"] += .015 * np.sin(a)
        p["lr"] += 4 * np.sin(2 * a - .8)
    return ps


def corrida(T=.7, passada=.42, apoio=.36, alt=.19, base=CORRE, braco=1.0):
    ps = _m.corrida(T, passada, apoio, alt, base, braco)
    n = len(ps) - 1
    for i, p in enumerate(ps):
        a = 2 * np.pi * i / n
        p["hx"] *= .7
        p["ry"] -= .02 * np.cos(2 * a - 2.4) * braco
        p["raz"] -= 4 * np.sin(a) * braco
        p["lz"] += .20 * np.cos(a - .25) * braco            # o braço nu balança com força
        p["ly"] += .05 * np.cos(a - .25) * braco
    return ps


def marcha():
    return corrida(T=.6, passada=.48, alt=.20, base=MARCHA, braco=0)


def tonta(dur=1.8):
    b = dict(BASE, hw=0, sw=0, cw=0, hy=-.14, hp=12, sp=8, cp=16, kp=14, kw=0, rx=.52, ry=1.02, rz=.24, raz=30, rel=-36, lx=-.52, ly=.98, lz=.22, laz=-60, lr=40, dx=.08, ex=-.08, dz=-.04, ez=.08)
    ps, n = [], round(dur * FPS)
    for i in range(n + 1):
        a = 2 * np.pi * i / n
        p = dict(b)
        p["hx"] += .055 * np.sin(a)
        p["hr"] += 5 * np.sin(a)
        p["cr"] += 5 * np.sin(a - .5)
        p["cp"] += 3 * np.sin(2 * a)
        p["kr"] += 13 * np.sin(a - 1)
        p["kw"] += 12 * np.cos(a - .8)
        p["lz"] += .05 * np.sin(a - .8)
        ps.append(p)
    return ps


# ================================================================ GOLPES
# ---- Corte Real 1: varre baixo e largo, do lado da lança para o outro. Impacto .18
CORTE_1 = [(0, "s", olhar(dict(DUAS, hw=30, sw=8, cw=20, hy=-.10, hp=4, cp=4, rx=.46, ry=1.26, rz=-.10, raz=118, rel=2))),
           (.09, "d", olhar(dict(hw=42, sw=12, cw=30, hy=-.12, hz=-.04, rx=.42, ry=1.32, rz=-.16, raz=140, rel=6, dz=-.20))),
           (.18, "x", olhar(dict(hw=-10, sw=-8, cw=-18, hy=-.16, hz=.12, hp=11, cp=9, rx=.24, ry=1.16, rz=.40, raz=4, rel=-10, ez=.32, dz=-.28, dp=20))),
           (.27, "d", olhar(dict(hw=-32, sw=-12, cw=-30, hz=.11, rx=-.02, ry=1.10, rz=.42, raz=-84, rel=-12))),
           (.40, "s", dict(hz=.08, hy=-.12, raz=-92)),
           (.78, "s", None)]
# ---- Corte Real 2: volta por cima do ombro, do outro lado para o da lança. Impacto .18
CORTE_2 = [(0, "s", olhar(dict(DUAS, hw=-28, sw=-10, cw=-28, hy=-.11, hp=6, cp=6, rx=-.02, ry=1.12, rz=.40, raz=-92, rel=-6, ez=.24, dz=-.20))),
           (.08, "d", olhar(dict(hw=-38, sw=-12, cw=-34, hy=-.13, rx=-.06, ry=1.22, rz=.36, raz=-116, rel=8))),
           (.18, "x", olhar(dict(hw=10, sw=4, cw=8, hy=-.10, hz=.12, hp=7, cp=3, rx=.26, ry=1.24, rz=.42, raz=2, rel=-6, ez=.32, dp=18))),
           (.27, "d", olhar(dict(hw=34, sw=10, cw=30, rx=.48, ry=1.22, rz=.10, raz=96, rel=-4))),
           (.40, "s", dict(hz=.07, raz=104)),
           (.78, "s", None)]
# ---- Corte Real 3: ergue a lança acima do elmo e racha o chão. Impacto .28
CORTE_3 = [(0, "s", olhar(dict(DUAS, hw=22, sw=6, cw=14, hy=-.08, rx=.36, ry=1.60, rz=.10, raz=60, rel=50))),
           (.15, "d", olhar(dict(hw=16, sw=4, cw=10, hy=.02, hz=-.08, hp=-9, sp=-6, cp=-12, rx=.20, ry=1.98, rz=.10, raz=178, rel=42, om=.05, dz=-.18, dp=12, pd=.30))),
           (.20, "s", dict(ry=2.0, rel=36)),
           (.28, "x", olhar(dict(hw=-6, sw=-4, cw=-8, hy=-.28, hz=.18, hp=24, sp=10, cp=16, rx=.12, ry=1.10, rz=.42, raz=0, rel=-36, om=-.01, enterra=.10, ez=.40, dz=-.32, dp=36))),
           (.36, "d", dict(hy=-.31, rel=-38)),
           (.54, "s", dict(hy=-.26, hz=.14)),
           (.98, "s", None)]
# ---- Q Maré de Fogo: a lâmina raspa o chão de trás para a frente e sobe jogando a onda. Impacto .30
MARE = [(0, "s", olhar(dict(DUAS, hw=36, sw=8, cw=24, hy=-.16, hp=10, cp=8, rx=.44, ry=1.06, rz=-.14, raz=146, rel=-30, enterra=.08, pd=.36))),
        (.18, "d", olhar(dict(hw=46, sw=12, cw=32, hy=-.24, hz=-.07, hp=14, rx=.42, ry=1.02, rz=-.18, raz=158, rel=-32, dz=-.24))),
        (.30, "x", olhar(dict(hw=0, sw=-4, cw=-10, hy=-.14, hz=.16, hp=8, cp=4, rx=.26, ry=1.12, rz=.40, raz=10, rel=-24, ez=.36, dz=-.30, dp=26))),
        (.40, "d", olhar(dict(hw=-22, sw=-10, cw=-24, hy=-.02, hz=.14, hp=-4, sp=-6, cp=-10, rx=.10, ry=1.62, rz=.34, raz=-34, rel=52, enterra=0))),
        (.56, "s", dict(ry=1.66, rel=58)),
        (.95, "s", None)]
# ---- E Exílio, primeira parte: estocada comprida que espeta. Impacto .20
ESPETA = [(0, "s", olhar(dict(DUAS, hw=34, sw=8, cw=22, hy=-.12, hp=6, cp=4, rx=.34, ry=1.28, rz=-.22, raz=6, rel=-2, pd=.46))),
          (.12, "d", olhar(dict(hw=46, sw=10, cw=30, hy=-.16, hz=-.10, rx=.30, ry=1.30, rz=-.30, raz=2, rel=0, dz=-.26, ez=.18))),
          (.20, "x", olhar(dict(hw=-14, sw=-4, cw=-8, hy=-.24, hz=.26, hp=17, sp=6, cp=8, rx=.18, ry=1.22, rz=.46, raz=0, rel=-4, pd=.24, ez=.56, dz=-.42, dp=46))),
          (.34, "s", dict(hy=-.25, rel=-2)),
          (.80, "s", None)]
# ---- E Exílio, segunda parte: gira o corpo e arremessa quem ficou na lâmina. Solta em .18
JOGA = [(0, "s", olhar(dict(DUAS, hw=-14, sw=-4, cw=-8, hy=-.24, hz=.20, hp=15, sp=6, cp=8, rx=.18, ry=1.22, rz=.42, raz=0, rel=-4, pd=.26, ez=.46, dz=-.36, dp=36))),
        (.08, "s", olhar(dict(hw=26, sw=8, cw=18, hy=-.20, hz=.04, hp=2, cp=-4, rx=.36, ry=1.44, rz=.16, raz=60, rel=34))),
        (.18, "x", olhar(dict(hw=-18, sw=-8, cw=-18, hy=-.14, hz=.16, hp=12, cp=8, rx=.12, ry=1.40, rz=.44, raz=-6, rel=12, ez=.36, dz=-.30, dp=24))),
        (.28, "d", olhar(dict(hw=-34, sw=-10, cw=-28, rx=-.02, ry=1.24, rz=.42, raz=-60, rel=-4))),
        (.70, "s", None)]
# ---- R Duelo Real: ergue a lança, crava na frente e a sala vira. Impacto .50
DUELO = [(0, "s", dict(hw=0, sw=0, cw=0, kw=0)),
         (.24, "d", dict(DUAS, hy=.02, hz=-.05, hp=-8, sp=-7, cp=-12, kp=-8, rx=.16, ry=1.72, rz=.34, raz=0, rel=-86, om=.05, pd=-.30, dz=-.14, ez=.08, dp=8)),
         (.40, "s", dict(ry=1.80, cp=-14)),
         (.50, "x", dict(hy=-.26, hz=.10, hp=18, sp=8, cp=12, kp=-6, rx=.12, ry=1.42, rz=.42, rel=-88, enterra=.30, om=0, ez=.30, dz=-.28, dp=30)),
         (.80, "s", dict(hy=-.24, kp=-14)),
         (1.10, "s", None)]
# ---- fim do duelo: gira a lança e desce com tudo. Impacto .40
SENTENCA = [(0, "s", olhar(dict(DUAS, hw=40, sw=10, cw=26, hy=-.18, hp=6, rx=.44, ry=1.14, rz=-.14, raz=150, rel=-14, pd=.36))),
            (.22, "d", olhar(dict(hw=20, sw=4, cw=10, hy=.05, hz=-.08, hp=-11, sp=-8, cp=-14, rx=.18, ry=2.02, rz=.08, raz=178, rel=36, om=.06, pd=.28, dz=-.20, dp=22))),
            (.31, "s", dict(ry=2.04, rel=30)),
            (.40, "x", olhar(dict(hw=-8, sw=-4, cw=-10, hy=-.36, hz=.24, hp=28, sp=12, cp=18, rx=.10, ry=1.04, rz=.42, raz=0, rel=-38, om=-.02, enterra=.18, ez=.50, dz=-.40, dp=50))),
            (.62, "s", dict(hy=-.38)),
            (1.15, "s", None)]
FREIA = [(0, "s", dict(CORRE, dz=-.16, ez=.32, ep=-8)),
         (.11, "d", dict(hy=-.15, hp=-5, sp=-3, cp=-4, kp=2, hz=.05, ez=.34, ep=0, rx=.60, ry=1.08, rz=.02, raz=110)),
         (.26, "s", dict(hy=-.09, hp=4, cp=4, hz=.02, ez=.22, raz=76)),
         (.52, "s", None)]
VIRA = [(0, "s", {}), (.10, "d", dict(hy=-.03, ey=.07, ez=.06, ep=16, hr=3)), (.20, "s", dict(ey=0, ez=.14, ep=0, dy=.07, dz=-.05, dp=18, hr=-3, hy=-.06)), (.30, "s", dict(dy=0, dz=-.12, dp=0, hr=-1)), (.42, "s", None)]
DANO = [(0, "s", {}),
        (.06, "x", dict(hz=-.06, hy=-.08, hp=-4, sp=-4, cp=-8, kp=6, cw=10, kw=8, lx=-.62, ly=1.16, lz=.06, dz=-.22, om=.02)),
        (.18, "s", dict(hz=-.03, hy=-.09, cp=9, kp=2, cw=2)),
        (.44, "s", None)]
# ---- morte: dobra os joelhos apoiado na lança, tenta ficar de pé e tomba para a frente
MORTE = [(0, "s", {}),
         (.14, "x", dict(hz=-.10, hy=-.06, hp=-10, sp=-8, cp=-12, kp=10, rx=.62, ry=1.20, rz=.04, lx=-.66, ly=1.24, lz=.02, dz=-.20, ez=.10)),
         (.55, "a", dict(hw=0, sw=0, cw=0, kw=0, hz=-.05, hy=-.52, hp=10, sp=10, cp=16, kp=18, rx=.44, ry=.82, rz=.38, raz=20, rel=-28, lx=-.44, ly=.66, lz=.24, laz=-40, lr=20, dz=-.44, dp=62, ez=-.40, ep=62)),
         (.85, "s", dict(hy=-.48, cp=11, kp=6, cr=4)),
         (1.25, "a", dict(hy=-.86, hz=.04, hp=78, sp=5, cp=4, kp=-6, kw=26, cr=0, rx=.62, ry=.16, rz=.70, raz=40, rel=-2, lx=-.60, ly=.14, lz=.66, laz=-20, lel=60, dz=-.56, dp=80, ez=-.52, ep=80)),
         (1.33, "d", dict(hy=-.835, hp=76)),
         (1.46, "s", dict(hy=-.86, hp=79)),
         (1.90, "s", {})]


def selecao():
    """ergue a lança na diagonal, com as duas mãos, e volta a baixar a ponta."""
    b = dict(BASE, hw=-6, cw=-6, sw=-2, hp=-2, cp=-4, kp=-4, kw=10, rx=.34, ry=1.22, rz=.36, raz=60, rel=44, **DUAS)
    ini, fim = parada(4.2, BASE, .9), parada(4.2, b, .7)
    out = []
    for i, (p, q) in enumerate(zip(ini, fim)):
        t = i / FPS
        u = facilita(np.clip((t - .5) / .7, 0, 1), "s") * (1 - facilita(np.clip((t - 2.9) / .8, 0, 1), "s"))
        out.append({k: p[k] + (q[k] - p[k]) * u for k in p})
    return out


CONTINUOS = {"idle": (parada, 0.3), "run": (corrida, 5.0), "marcha": (marcha, 7.0), "stun": (tonta, 0.0), "selecao": (selecao, 0.5)}
GOLPES = {"corte_1": CORTE_1, "corte_2": CORTE_2, "corte_3": CORTE_3, "q_mare": MARE, "e_espeta": ESPETA, "e_joga": JOGA, "ult_duelo": DUELO, "ult_sentenca": SENTENCA,
          "freada": FREIA, "virada": VIRA, "hurt": DANO, "die": MORTE}


def todos():
    C = {}
    for nome in list(CONTINUOS) + list(GOLPES):
        ciclo = nome in CONTINUOS
        ps = CONTINUOS[nome][0]() if ciclo else serie(GOLPES[nome])
        t, o, er = assar(ps, ciclo, CONTINUOS[nome][1] if ciclo else (3.0 if nome == "freada" else 0.0))
        ruim = {k: round(float(x), 3) for k, x in er.items() if (k == "pulso" and x > 85) or (k == "pe" and x > .02) or (k in ("mao", "mao2") and x > .05)}
        print("%-14s %.2fs %s" % (nome, t[-1], ruim or "mãos e pés certos"))
        C[nome] = (t, o)
    return C
