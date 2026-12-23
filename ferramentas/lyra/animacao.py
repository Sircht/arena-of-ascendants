"""Animação da Lyra: poses-chave escritas à mão. Fantasia: arqueira leve de floresta, corpo comprido e
elegante; toda skill lê como arco (puxa, segura, solta, a corda treme e o corpo acompanha a flecha).
O arco fica na mão +X (rx.. raz rel = para onde aponta a lâmina de cima); a mão -X puxa a corda.
Letras da pose: ver boneco/rig.py. puxa 0 corda solta, 1 corda na mão; flecha 0 some, 1 aparece."""
import numpy as np
from boneco.anima import FPS, serie, olhar, pernas_corrida, assar_todos
from .modelo import H

BASE = dict(hx=.015, hy=-.028, hz=0, hp=3, hw=-14, hr=2, sp=1, sw=3, sr=-2, cp=2, cw=5, cr=-2, kp=2, kw=6, kr=2, gy=0, om=0,
            rx=.38, ry=1.03, rz=.17, raz=38, rel=46, rr=0, rf=1, rc=0, lx=-.33, ly=1.02, lz=.09, laz=14, lel=-8, lr=0, lf=.28, lc=.15,
            dx=.02, dy=0, dz=.09, dw=12, dp=0, ex=-.045, ey=0, ez=-.10, ew=-34, ep=0, puxa=0, flecha=0)
CORRE = dict(BASE, hx=0, hy=-.085, hp=11, hw=0, hr=0, sp=5, sw=0, sr=0, cp=7, cw=0, cr=0, kp=-15, kw=0, kr=0,
             rx=.40, ry=1.04, rz=.02, raz=14, rel=14, rr=0, lx=-.27, ly=1.10, lz=.10, laz=20, lel=20, lf=.55, lc=.1, dx=0, ex=0, dw=0, ew=0)
# arco armado: ombro do arco na frente, mão da corda no queixo, cotovelo alto atrás
PUXA = olhar(dict(hx=0, hy=-.075, hz=-.01, hp=2, hw=-34, hr=0, sp=0, sw=-12, sr=0, cp=-1, cw=-22, cr=-2, kp=0, kr=-3, om=0,
                  rx=.075, ry=1.525, rz=.66, raz=-90, rel=68, rr=0, rf=1, rc=.2, lx=-.055, ly=1.560, lz=.085, laz=-90, lel=68, lr=0, lf=.78, lc=.95,
                  dx=-.02, dy=0, dz=.23, dw=6, dp=0, ex=-.05, ey=0, ez=-.24, ew=-62, ep=0, puxa=1, flecha=1))
ENCAIXA = dict(PUXA, cw=-14, sw=-8, rz=.60, ry=1.47, lz=.40, lx=.02, ly=1.47, lc=.5)       # dedos na corda, ainda sem força
SOLTA = dict(PUXA, puxa=0, flecha=0, cw=-30, cp=-4, lx=-.20, ly=1.56, lz=-.10, lf=.15, rz=.67)  # a mão da corda voa para trás


def parada(dur=2.8, base=BASE, forte=1.0):
    """Parada: peso no quadril, respiração no peito, arco balança leve, a cabeça escuta a floresta."""
    ps, n = [], round(dur * FPS)
    for i in range(n + 1):
        a, p = 2 * np.pi * i / n, dict(base)
        p["hx"] += .016 * np.sin(a) * forte
        p["hy"] -= .008 * (1 - np.cos(2 * a - .5)) * .5 * forte
        p["hr"] += 1.6 * np.sin(a)
        p["cr"] -= 1.8 * np.sin(a - .2)
        p["cp"] -= 1.9 * np.sin(2 * a - .3) * forte
        p["cw"] += 2.4 * np.sin(a - .4)
        p["kw"] += 7.0 * np.sin(a + .9)
        p["kp"] += 1.4 * np.sin(2 * a - .8)
        p["kr"] += 2.2 * np.sin(a - .7)
        p["om"] += .005 * np.sin(2 * a - .3)
        for m, f in (("r", 0), ("l", 1.1)):
            p[m + "y"] += .012 * np.sin(2 * a - .9 - f) * forte
            p[m + "x"] += .008 * np.sin(a - f)
            p[m + "el"] += 3 * np.sin(2 * a - 1.4 - f)
        p["lf"] += .10 * np.sin(2 * a - 2)
        ps.append(p)
    return ps


def corrida(T=.5667, passada=.44, mira=False):
    """Corrida de corça: passada comprida e elástica, joelho alto, arco baixo ao lado do corpo.
    mira=True: mesmas pernas curtas com o arco armado e o peito firme no alvo."""
    ps, n = [], round(T * FPS)
    for i in range(n + 1):
        f = (i / n) % 1.0
        p = dict(CORRE)
        if mira:
            p.update({k: PUXA[k] for k in ("rx", "ry", "rz", "raz", "rel", "rr", "rf", "rc", "lx", "ly", "lz", "laz", "lel", "lr", "lf", "lc", "puxa", "flecha", "kr")})
        pernas_corrida(p, f, passada, .28, .30 if not mira else .20, .070)
        a = 2 * np.pi * f
        p["hy"] -= .030 * np.cos(2 * a - 2 * np.pi * .24) * (.5 if mira else 1)
        c = np.cos(a - .30)
        if mira:
            p.update(hp=5, sp=1, cp=0, hw=-16 - 6 * np.cos(a), sw=-18 + 3 * np.cos(a), cw=-34 + 3 * np.cos(a), hy=p["hy"] - .01, kp=-3)
            p["kw"] = .92 * 68
            p["ry"] += .010 * np.cos(2 * a - 1)
            p["ly"] += .010 * np.cos(2 * a - 1)
        else:
            p["hw"], p["hr"] = -12 * np.cos(a), 4 * np.sin(a + .4)
            p["sw"], p["cw"], p["cr"] = 6 * np.cos(a), 14 * np.cos(a), -4 * np.sin(a + .4)
            p["kw"], p["kp"] = -8 * np.cos(a), p["kp"] + 2 * np.cos(2 * a - 1.6)
            p["rz"] -= .11 * c
            p["ry"] += .03 * c * c
            p["rel"] += 8 * c
            p["raz"] += 5 * c
            p["lz"] += .21 * c
            p["ly"] += .08 * c + .02 * np.sin(2 * a)
            p["lx"] += .05 * max(0, c)
            p["lel"] += 18 * c
        ps.append(p)
    return ps


def carga(dur=1.2):
    """Arco cheio, parada: a força aparece no tremor da corda e no peito que segura o ar."""
    ps, n = [], round(dur * FPS)
    for i in range(n + 1):
        a, p = 2 * np.pi * i / n, dict(BASE, **PUXA)
        p["lz"] += -.018 + .006 * np.sin(6 * a)
        p["lx"] += .003 * np.sin(9 * a)
        p["ry"] += .006 * np.sin(a)
        p["ly"] += .006 * np.sin(a)
        p["cp"] -= 1.5 * np.sin(a)
        p["hy"] -= .010 + .006 * np.sin(a)
        p["rx"] += .003 * np.sin(8 * a + 1)
        ps.append(p)
    return ps


def tonta(dur=1.6):
    ps, n = [], round(dur * FPS)
    b = dict(BASE, hy=-.10, hp=10, sp=8, cp=14, kp=16, rx=.36, ry=.90, rz=.20, raz=50, rel=20, lx=-.22, ly=1.42, lz=.24, laz=30, lel=50, lf=.4, lc=.6, dx=.06, ex=-.08)
    for i in range(n + 1):
        a, p = 2 * np.pi * i / n, dict(b)
        p["hx"] += .05 * np.sin(a)
        p["hr"] += 5 * np.sin(a)
        p["cr"] += 6 * np.sin(a - .5)
        p["cp"] += 3 * np.sin(2 * a)
        p["kr"] += 14 * np.sin(a - 1)
        p["kw"] += 12 * np.cos(a - .8)
        p["rx"] += .03 * np.sin(a - .8)
        p["lx"] += .03 * np.sin(a - .8)
        ps.append(p)
    return ps


TREME = dict(puxa=.10)
# ---- clique: puxada curta e solta na hora. Flecha sai em .14
TIRO = [(0, "s", ENCAIXA), (.10, "a", dict(PUXA, lz=.13)), (.14, "s", dict(lz=.12)), (.17, "x", dict(SOLTA, lz=0, lx=-.15)), (.23, "s", dict(TREME, lz=-.08, lx=-.19, ry=1.51)), (.34, "s", dict(puxa=0, ry=1.47)), (.60, "s", None)]
# ---- clique carregado: já está cheio, solta e o corpo inteiro recua. Flecha sai em .10
TIRO_CARREGADO = [(0, "s", dict(PUXA, lz=.065, hy=-.085)), (.10, "s", dict(lz=.045)), (.13, "x", dict(SOLTA, hz=-.05, hp=-4, cp=-9, rel=78, ry=1.56, lx=-.36, lz=-.20, ly=1.50)),
                  (.22, "d", dict(puxa=.12, hz=-.08, hy=-.10, cp=-11, cw=-36, lx=-.46, lz=-.24, ly=1.40, lf=.05, ez=-.32, rz=.62)), (.36, "s", dict(puxa=0, hz=-.05, rel=60, ry=1.46, cp=-3)), (.72, "s", None)]
# ---- Q flecha perfurante: afunda o corpo, arco quase deitado, solta e estoca junto com a flecha. Sai em .14
Q = [(0, "s", dict(PUXA, hy=-.20, hz=-.08, hp=8, cp=4, ry=1.38, ly=1.40, lz=.02, rz=.58, rel=28, lel=28, raz=-90, laz=-90, dz=.34, ez=-.34, kp=-8)),
     (.10, "s", dict(hy=-.23, lz=-.01)), (.14, "s", dict(lz=-.02)),
     (.18, "x", dict(SOLTA, hy=-.17, hz=.10, hp=10, cp=6, kp=-12, ry=1.40, rz=.80, rel=16, dz=.40, ez=-.36, ep=22, lx=-.40, ly=1.42, lz=-.26, lel=20)),
     (.30, "d", dict(puxa=.12, hz=.12, lx=-.48, ly=1.46, lz=-.30, lf=0)), (.44, "s", dict(puxa=0, hy=-.12, hz=.05)), (.80, "s", None)]
# ---- E armadilha: ajoelha e joga a semente no chão com a mão livre. Solta em .16
E_ = [(0, "s", {}), (.07, "d", olhar(dict(hw=16, sw=8, cw=26, hy=-.10, hp=6, cp=2, lx=-.44, ly=1.40, lz=-.18, laz=-30, lel=30, lf=.95, lc=.5, rx=.44, ry=1.12, rz=.06, raz=70, rel=40))),
      (.16, "a", olhar(dict(hw=-18, sw=-8, cw=-24, hy=-.34, hz=.10, hp=26, sp=10, cp=12, kp=-24, lx=-.04, ly=.92, lz=.62, laz=-20, lel=-10, lf=.10, lr=-30, lc=.2, dz=.32, ez=-.30, ep=38, rx=.48, ry=1.16, rz=-.06, raz=100, rel=34))),
      (.26, "d", dict(hy=-.38, ly=.80, lz=.66, lf=0, cp=15)), (.38, "s", dict(hy=-.33, ly=.90)), (.70, "s", None)]
# ---- R chuva de flechas: arma para o céu, segura e solta para cima. Flecha sai em .42
CEU = dict(PUXA, hp=-6, sp=-7, cp=-16, kp=-30, hy=-.10, ry=1.90, rz=.40, rx=.08, raz=180, rel=36, laz=180, lel=36, lx=-.06, ly=1.50, lz=.02, lc=1.0)
R_ = [(0, "s", dict(ENCAIXA, hy=-.16, hp=10, cp=8, ry=1.20, ly=1.20, lz=.36, rz=.54)), (.22, "s", CEU), (.36, "s", dict(hy=-.13, lz=-.01, ly=1.475, cp=-19)), (.42, "s", dict(lz=-.02)),
      (.45, "x", dict(puxa=0, flecha=0, hy=.02, dp=24, ep=34, cp=-12, ry=1.96, rz=.42, lx=-.36, ly=1.36, lz=-.20, lf=0)), (.58, "d", dict(puxa=.10, hy=.0, lx=-.46, ly=1.28, lz=-.16)),
      (.74, "s", dict(puxa=0, hy=-.06, dp=0, ep=0, cp=-4, kp=-10, sp=-2, hp=0, ry=1.60, rz=.50, raz=60, rel=50)), (1.10, "s", None)]
# ---- Shift: salta para trás de frente para o alvo, joelhos no peito, e atira no ar. O clipe acompanha o dash
SALTO = [(0, "s", dict(ENCAIXA, hy=-.22, hp=14, cp=8, kp=-14, dz=.16, ez=-.14)), (.07, "d", dict(PUXA, hy=.16, hp=-10, sp=-4, cp=-6, kp=10, dy=.30, dz=.30, dp=-14, ey=.36, ez=.10, ep=20, lz=.16)),
         (.14, "s", dict(hy=.20, dy=.38, ey=.30, ez=.16)), (.18, "x", dict(SOLTA, hy=.17, hp=-12, cp=-10, dy=.34, dz=.36, dp=-20, ey=.22, ez=-.06, ep=30)), (.27, "s", dict(hy=.0, dy=.12, ey=.04, ez=-.26, puxa=.05))]
POUSA = [(0, "s", dict(SOLTA, hy=-.10, hp=6, cp=2, dy=.06, dz=.34, ez=-.30, ep=26, lx=-.44, ly=1.30, lz=-.20)), (.07, "d", dict(hy=-.27, hp=18, cp=10, kp=-18, dy=0, dz=.32, ez=-.36, ep=34, ry=1.30, rz=.58, raz=-60, rel=50)),
         (.18, "s", dict(hy=-.22)), (.48, "s", None)]
FREIA = [(0, "s", dict(CORRE, hy=-.12, hp=2, dz=.32, ez=-.20, dp=-12, dx=-.05, ex=.05)), (.09, "d", dict(hy=-.17, hp=-5, sp=-3, cp=-2, kp=-2, hz=.05, dp=0, dz=.34, rx=.44, rz=.18, ry=1.10, lx=-.40, ly=1.16, lz=.16, lf=.1)),
         (.21, "s", dict(hy=-.09, hp=7, cp=6, hz=.02, dz=.24)), (.46, "s", None)]
VIRA = [(0, "s", {}), (.08, "d", dict(hy=-.01, dy=.07, dz=.02, dp=18, hr=4)), (.16, "s", dict(dy=0, dz=.09, dp=0, ey=.07, ez=-.02, ep=22, hr=-2, hy=-.04)), (.25, "s", dict(ey=0, ez=-.10, ep=0, hr=2)), (.38, "s", None)]
DANO = [(0, "s", {}), (.06, "x", dict(hz=-.10, hy=-.07, hp=-5, sp=-6, cp=-14, kp=14, cw=20, kw=10, rx=.46, ry=1.20, rz=.14, rel=60, lx=-.40, ly=1.26, lz=.16, lf=0, ez=-.24)),
        (.17, "s", dict(hz=-.07, hy=-.12, cp=14, kp=6, cw=8, ry=1.0, ly=1.10, lx=-.24, lz=.22)), (.44, "s", None)]
MORTE = [(0, "s", {}), (.12, "x", dict(hz=-.12, hy=-.06, hp=-10, sp=-8, cp=-18, kp=-8, rx=.52, ry=1.36, rz=.10, rel=70, lx=-.48, ly=1.44, lz=.05, lf=0, ez=-.26)),
         (.48, "a", dict(hz=-.04, hy=-.56, hp=6, sp=8, cp=14, kp=20, rx=.46, ry=1.00, rz=.26, raz=60, rel=16, lx=-.30, ly=1.02, lz=.24, dz=-.44, dp=66, ez=-.50, ep=66)),
         (.64, "s", dict(hy=-.54, cp=22, kp=26, cr=6)),
         (1.02, "a", dict(hy=-.92, hz=.08, hp=82, sp=3, cp=0, kp=-8, kw=40, kr=0, cr=0, rx=.62, ry=.96, rz=.52, raz=70, rel=0, lx=-.42, ly=.94, lz=.78, dz=-.70, dp=80, ez=-.74, ep=80)),
         (1.10, "d", dict(hy=-.89, hp=80)), (1.20, "s", dict(hy=-.92, hp=83)), (1.60, "s", {})]


def selecao():
    """Tela de seleção: ergue o arco, testa a corda e volta para a guarda com um meio sorriso de lado."""
    k = [(0, "s", {}), (.7, "s", dict(ENCAIXA, kp=2)), (1.15, "s", dict(PUXA)), (1.75, "s", dict(lz=.075, cp=-3)), (2.15, "s", dict(ENCAIXA)), (2.9, "s", None), (3.3, "s", {})]
    return serie(k, BASE)


CONTINUOS = {"idle": (parada(), 0.0), "run": (corrida(), 5.8), "andar_mirando": (corrida(mira=True), 3.6), "charge": (carga(), 0.0), "stun": (tonta(), 0.0), "selecao": (selecao(), 0.0)}
GOLPES = {"tiro": TIRO, "tiro_carregado": TIRO_CARREGADO, "q_perfurante": Q, "e_armadilha": E_, "ult_chuva": R_, "salto_tras": SALTO, "pouso": POUSA,
          "freada": FREIA, "virada": VIRA, "hurt": DANO, "die": MORTE}


def todos(filtro=None):
    f = lambda d: {k: x for k, x in d.items() if not filtro or k in filtro}
    return assar_todos(H, BASE, f(CONTINUOS), f(GOLPES), {"freada": 2.6, "salto_tras": -1.5, "pouso": -.8})
