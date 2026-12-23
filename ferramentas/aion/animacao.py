"""Animação do Aion: poses-chave escritas à mão, um jogo de clipes para cada forma.
Tecelão das Eras (distância): dono do tempo, calmo e pesado, mãos abertas regendo os círculos.
Ponteiro do Ocaso (corpo a corpo): esgrimista de lâmina comprida, giro de ombro largo e parada seca,
como um ponteiro que anda e trava no segundo. A espada fica na mão +X.
Letras da pose: ver boneco/rig.py. lam: espada 1 na mão, 0 longe (arremesso)."""
import numpy as np
from boneco.anima import FPS, serie, olhar, pernas_corrida, assar_todos
from .modelo import H

ZERO = dict(hx=0, hy=0, hz=0, hp=0, hw=0, hr=0, sp=0, sw=0, sr=0, cp=0, cw=0, cr=0, kp=0, kw=0, kr=0, gy=0, om=0, dx=0, dy=0, dz=0, dw=0, dp=0, ex=0, ey=0, ez=0, ew=0, ep=0, rc=0, lc=0, lam=1)
# mãos à frente, palma meio para cima, sustentando os círculos
BASE = dict(ZERO, hy=-.035, hp=1, hw=8, sw=-3, cp=-3, cw=-4, kp=4, kw=-1, rx=.40, ry=1.17, rz=.36, raz=62, rel=38, rr=12, rf=.12, rc=.05, lx=-.42, ly=1.10, lz=.32, laz=-62, lel=38, lr=12, lf=.12, lc=.05,
            dx=.03, dz=-.05, dw=22, ex=-.035, ez=.10, ew=-14)
# guarda de espada: lâmina subindo na diagonal da frente, mão livre no peito
GUARDA = dict(ZERO, hy=-.095, hp=5, hw=-24, sp=3, sw=-4, cp=5, cw=-6, kp=-9, kw=30, rx=.33, ry=1.10, rz=.34, raz=-18, rel=40, rr=18, rf=1, rc=.1, lx=-.27, ly=1.22, lz=.20, laz=10, lel=58, lr=0, lf=.55, lc=.25,
              dx=.03, dz=.20, dw=2, ex=-.05, ez=-.20, ew=-46)
CORRE = dict(ZERO, hy=-.095, hp=11, sp=5, cp=6, kp=-14, rx=.36, ry=1.12, rz=.10, raz=30, rel=40, rr=0, rf=.55, rc=.1, lx=-.36, ly=1.12, lz=.10, laz=-30, lel=40, lr=0, lf=.55, lc=.1)
CORRE_P = dict(CORRE, hy=-.12, hp=15, sp=7, cp=9, kp=-24, rx=.40, ry=.93, rz=-.27, raz=155, rel=2, rr=20, rf=1, lx=-.30, ly=1.16, lz=.20, lf=.8)
PALMA_R, PALMA_L = dict(raz=-80, rel=12, rr=72, rf=.03), dict(laz=80, lel=12, lr=72, lf=.03)     # palma empurrando para a frente
CHAO_R, CHAO_L = dict(raz=-80, rel=0, rr=20, rf=.03), dict(laz=80, lel=0, lr=20, lf=.03)          # palma para o chão


def parada(base, dur=2.8, forte=1.0, rege=0.0):
    """Respiração pesada e regular como pêndulo. rege: quanto as mãos giram em volta dos círculos."""
    ps, n = [], round(dur * FPS)
    for i in range(n + 1):
        a, p = 2 * np.pi * i / n, dict(base)
        p["hx"] += .014 * np.sin(a) * forte
        p["hy"] -= .009 * (1 - np.cos(2 * a - .5)) * .5 * forte
        p["hr"] += 1.1 * np.sin(a)
        p["cr"] -= 1.3 * np.sin(a - .2)
        p["cp"] -= 2.0 * np.sin(2 * a - .3) * forte
        p["cw"] += 2.2 * np.sin(a - .4)
        p["kw"] += 4.0 * np.sin(a + .9)
        p["kp"] += 1.4 * np.sin(2 * a - .8)
        p["om"] += .006 * np.sin(2 * a - .3)
        for m, f, s in (("r", 0, 1), ("l", np.pi * .7, -1)):
            p[m + "y"] += .012 * np.sin(2 * a - .9 - f) * forte + .032 * rege * np.sin(a - f)
            p[m + "x"] += .008 * np.sin(a - f) + s * .028 * rege * np.cos(a - f)
            p[m + "el"] += 3 * np.sin(2 * a - 1.4 - f) + 9 * rege * np.sin(a - f - .6)
            p[m + "az"] += 8 * rege * np.cos(a - f - .6)
        ps.append(p)
    return ps


def corrida(base, T, passada, alt=.27, arma=False):
    """Corrida de homem grande: passada larga, ombro contra quadril, casaco aberto atrás."""
    ps, n = [], round(T * FPS)
    for i in range(n + 1):
        f = (i / n) % 1.0
        p = dict(base)
        pernas_corrida(p, f, passada, .28, alt, .085)
        a = 2 * np.pi * f
        c = np.cos(a - .30)
        p["hy"] -= .028 * np.cos(2 * a - 2 * np.pi * .24)
        p["hw"], p["hr"] = -11 * np.cos(a), 3.5 * np.sin(a + .4)
        p["sw"], p["cw"], p["cr"] = 6 * np.cos(a), 15 * np.cos(a), -4 * np.sin(a + .4)
        p["kw"], p["kp"] = -9 * np.cos(a), p["kp"] + 2 * np.cos(2 * a - 1.6)
        k = .45 if arma else 1.0
        p["rz"] -= .22 * c * k
        p["ry"] += (-.07 * c + .02 * np.sin(2 * a)) * k
        p["rx"] -= .04 * max(0, -c) * k
        p["rel"] -= 20 * c * k
        p["lz"] += .22 * c
        p["ly"] += .07 * c + .02 * np.sin(2 * a)
        p["lx"] += .04 * max(0, c)
        p["lel"] += 20 * c
        ps.append(p)
    return ps


def tonta(base, dur=1.6):
    ps, n = [], round(dur * FPS)
    b = dict(base, hy=-.13, hp=11, sp=8, cp=14, kp=16, hw=0, sw=0, cw=0, kw=0, rx=.40, ry=.98, rz=.24, raz=40, rel=-14, lx=-.24, ly=1.50, lz=.24, laz=40, lel=40, lf=.4, lc=.6, dx=.07, ex=-.08, dz=-.08, ez=.08)
    for i in range(n + 1):
        a, p = 2 * np.pi * i / n, dict(b)
        p["hx"] += .055 * np.sin(a)
        p["hr"] += 5 * np.sin(a)
        p["cr"] += 6 * np.sin(a - .5)
        p["cp"] += 3 * np.sin(2 * a)
        p["kr"] += 13 * np.sin(a - 1)
        p["kw"] += 12 * np.cos(a - .8)
        p["rx"] += .035 * np.sin(a - .8)
        p["lx"] += .03 * np.sin(a - .8)
        ps.append(p)
    return ps


# ================================================================ TECELÃO DAS ERAS
# ---- básico: empurra a areia com a palma, a outra mão puxa de volta como corda de relógio. Sai em .11
BASICO = [(0, "s", olhar(dict(PALMA_R, hw=16, sw=8, cw=26, hz=-.03, rx=.34, ry=1.42, rz=.14, rc=.4, lx=-.30, ly=1.28, lz=.46))),
          (.07, "s", dict(cw=29, rz=.11)),
          (.11, "a", olhar(dict(PALMA_R, hw=-14, sw=-8, cw=-26, hz=.09, hp=6, cp=4, hy=-.09, rx=.08, ry=1.44, rz=.70, rc=.1, lx=-.44, ly=1.16, lz=.02, laz=-40, lel=20, lf=.7, ez=.26, dz=-.16, dp=12))),
          (.20, "d", dict(cw=-30, rz=.73, hz=.10)), (.30, "s", dict(cw=-26, rz=.68)), (.58, "s", None)]
# ---- Q Corte do Segundo: braços cruzados no peito abrem num risco só, na horizontal. Sai em .12
CORTE_SEG = [(0, "s", dict(CHAO_R, **CHAO_L, hw=0, sw=0, cw=0, kw=0, hz=-.05, hp=6, cp=14, kp=-14, hy=-.12, rx=-.14, ry=1.40, rz=.34, lx=.14, ly=1.32, lz=.36)),
             (.08, "s", dict(cp=17, hy=-.14)),
             (.12, "a", dict(hz=.09, hp=6, cp=2, kp=-6, rx=.30, ry=1.44, rz=.64, raz=-20, lx=-.30, ly=1.40, lz=.64, laz=20, ez=.28, dz=-.18, dp=14)),
             (.17, "l", dict(cp=-9, kp=2, rx=.68, ry=1.46, rz=.24, raz=50, lx=-.68, ly=1.44, lz=.24, laz=-50, hz=.11)),
             (.27, "d", dict(cp=-12, rx=.70, rz=.10, raz=70, lx=-.70, lz=.10, laz=-70)), (.38, "s", dict(cp=-9)), (.74, "s", None)]
# ---- E Bolha de Duração: colhe o tempo no alto e assenta no chão com as duas palmas. Assenta em .14
BOLHA = [(0, "s", dict(CHAO_R, **CHAO_L, hw=0, sw=0, cw=0, kw=0, hy=-.01, hp=-5, sp=-4, cp=-12, kp=-10, rx=.24, ry=1.86, rz=.26, lx=-.24, ly=1.86, lz=.26, rc=.3, lc=.3, dp=14, ep=6)),
         (.14, "a", dict(hy=-.30, hz=.06, hp=20, sp=10, cp=14, kp=-34, rx=.24, ry=.98, rz=.62, lx=-.24, ly=.98, lz=.62, dz=-.24, dp=26, ez=.26, ep=0, rc=.2, lc=.2)),
         (.24, "d", dict(hy=-.33, ry=.90, ly=.90, rx=.34, lx=-.34)), (.38, "s", dict(hy=-.30, ry=.95, ly=.95)), (.74, "s", None)]
# ---- R Fim das Eras: junta o tempo entre as mãos, sobe na ponta do pé e para tudo de braços abertos em .60
FIM = [(0, "s", dict(BASE, hw=0, sw=0, cw=0, kw=0)),
       (.16, "d", dict(hy=-.20, hp=12, sp=6, cp=14, kp=-6, rx=.13, ry=1.16, rz=.42, raz=10, rel=80, rr=0, lx=-.13, ly=1.16, lz=.42, laz=-10, lel=80, lr=0, rf=.25, lf=.25)),
       (.50, "s", dict(hy=-.03, hp=-4, sp=-5, cp=-10, kp=-14, rx=.15, ry=1.74, rz=.34, lx=-.15, ly=1.74, lz=.34, dp=30, ep=30, rf=.35, lf=.35, om=.03)),
       (.55, "s", dict(rx=.13, lx=-.13, ry=1.76, ly=1.76)),
       (.60, "a", dict(hy=-.10, hp=-6, cp=-20, kp=-4, rx=.70, ry=1.62, rz=.12, raz=60, rel=30, rr=40, lx=-.70, ly=1.62, lz=.12, laz=-60, lel=30, lr=40, rf=0, lf=0, dp=0, ep=0, dx=.10, ex=-.10)),
       (.72, "d", dict(cp=-23, hy=-.13)), (.92, "s", dict(cp=-18)), (1.30, "s", None)]
PASSO_T = [(0, "s", dict(CORRE, hy=-.24, hp=26, cp=12, kp=-30, dz=.34, ez=-.44, ep=44, rx=.42, rz=-.22, lx=-.42, lz=-.20)), (.16, "s", dict(hy=-.20, dz=.24, ez=-.36)), (.30, "s", dict(hy=-.14, hp=16, ep=24))]

# ================================================================ PONTEIRO DO OCASO
# ---- corte 1: do ombro +X ao quadril -X, corpo inteiro atrás da lâmina. Impacto .20
CORTE1 = [(0, "s", {}),
          (.11, "d", olhar(dict(hw=16, sw=9, cw=28, cr=-6, hz=-.05, hy=-.07, hp=3, cp=-2, rx=.50, ry=1.60, rz=-.06, raz=120, rel=48, rr=0, lx=-.24, ly=1.30, lz=.42, lf=.3, om=.02, dz=.10))),
          (.15, "s", dict(ry=1.63, cw=31)),
          (.20, "a", olhar(dict(hw=-8, sw=-4, cw=-10, cr=5, hz=.12, hy=-.16, hp=12, cp=11, rx=.18, ry=1.22, rz=.64, raz=6, rel=-6, lx=-.42, ly=1.10, lz=.08, dz=.40, ez=-.26, ep=16, om=0))),
          (.25, "l", olhar(dict(hw=-20, sw=-9, cw=-34, hz=.14, hy=-.19, rx=-.24, ry=.98, rz=.46, raz=-68, rel=-16))),
          (.31, "d", olhar(dict(hw=-24, sw=-11, cw=-42, rx=-.36, ry=.95, rz=.30, raz=-100, rel=-12))), (.42, "s", dict(cw=-39)), (.72, "s", None)]
# ---- corte 2: volta de revés, de baixo do quadril -X para o alto +X. Impacto .20
CORTE2 = [(0, "s", {}),
          (.11, "d", olhar(dict(hw=-26, sw=-11, cw=-42, cr=5, hy=-.20, hz=.03, hp=12, cp=13, rx=-.32, ry=1.00, rz=.34, raz=-104, rel=-18, rr=0, lx=-.44, ly=1.16, lz=.0, dz=.24))),
          (.15, "s", dict(cw=-46, rz=.30)),
          (.20, "a", olhar(dict(hw=-6, sw=-2, cw=-4, cr=-4, hz=.13, hy=-.13, hp=7, cp=4, rx=.16, ry=1.26, rz=.66, raz=0, rel=6, dz=.38, ez=-.24, ep=14))),
          (.25, "l", olhar(dict(hw=14, sw=9, cw=28, hy=-.09, cp=-4, rx=.52, ry=1.50, rz=.34, raz=66, rel=30))),
          (.31, "d", olhar(dict(hw=20, sw=11, cw=38, rx=.60, ry=1.60, rz=.12, raz=100, rel=42))), (.42, "s", dict(cw=35)), (.72, "s", None)]
# ---- Q investida: corre com a lâmina estendida na linha, corpo em flecha. O clipe acompanha o dash
INVESTIDA = [(0, "s", olhar(dict(GUARDA, hw=-30, sw=-12, cw=-30, hy=-.26, hz=.06, hp=20, cp=10, kp=-28, rx=.14, ry=1.24, rz=.56, raz=0, rel=2, rr=0, lx=-.40, ly=1.18, lz=-.26, laz=170, lel=0, lf=.2, dz=.42, ez=-.50, ep=46))),
             (.10, "d", dict(rz=.76, hz=.14, hy=-.28)), (.26, "s", dict(rz=.74, hy=-.26))]
CORTA_SAIDA = [(0, "s", olhar(dict(hw=-24, sw=-9, cw=-20, hy=-.24, hz=.12, hp=15, cp=9, rx=.14, ry=1.18, rz=.70, raz=-6, rel=0, rr=0, dz=.42, ez=-.40, ep=34, lx=-.42, ly=1.16, lz=-.16))),
               (.08, "a", olhar(dict(hw=6, sw=6, cw=24, hy=-.20, rx=.58, ry=1.24, rz=.36, raz=80, rel=8))), (.16, "d", olhar(dict(hw=14, sw=9, cw=36, rx=.62, ry=1.26, rz=.10, raz=112, rel=12))), (.28, "s", dict(cw=33)), (.62, "s", None)]
# ---- E arremesso: lâmina por cima do ombro e solta na linha; ela volta em areia para a mão. Sai em .13
ARREMESSO = [(0, "s", olhar(dict(hw=20, sw=10, cw=34, hz=-.09, hy=-.10, hp=-2, cp=-8, rx=.42, ry=1.72, rz=-.16, raz=4, rel=10, rr=0, rc=.4, lx=-.20, ly=1.44, lz=.52, laz=-10, lel=50, lf=.1, dz=.26))),
             (.08, "s", dict(cw=38, rz=-.20)),
             (.13, "a", olhar(dict(hw=-20, sw=-10, cw=-34, hz=.15, hp=14, cp=13, hy=-.18, rx=.10, ry=1.42, rz=.74, raz=0, rel=2, rf=.6, rc=.1, lx=-.46, ly=1.16, lz=-.10, dz=.42, ez=-.30, ep=26))),
             (.15, "l", dict(lam=0, rf=.05)), (.24, "d", dict(cw=-40, cp=16, ry=1.30, rz=.76)), (.42, "s", dict(cw=-20, rx=.30, ry=1.24, rz=.50, rf=.2, cp=6)), (.46, "s", dict(lam=.35, rf=.7)), (.56, "x", dict(lam=1, rf=1)), (.84, "s", None)]
# ---- R lanças do ocaso: aponta para o céu, chama os ponteiros e crava a lâmina para baixo. Crava em .60
LANCAS = [(0, "s", {}), (.16, "d", dict(hw=0, sw=0, cw=0, kw=0, hy=-.20, hp=10, cp=12, kp=-10, rx=.16, ry=1.10, rz=.42, raz=0, rel=70, rr=0, lx=-.06, ly=1.02, lz=.40, laz=0, lel=70, lf=1)),
          (.34, "s", dict(hy=-.01, hp=-5, sp=-6, cp=-14, kp=-20, rx=.12, ry=1.94, rz=.24, rel=86, lx=-.04, ly=1.84, lz=.26, dp=26, ep=26, om=.04)), (.50, "s", dict(ry=1.97, ly=1.87)),
          (.60, "a", dict(hy=-.34, hz=.10, hp=24, sp=12, cp=18, kp=-40, rx=.10, ry=.98, rz=.62, raz=0, rel=-46, lx=-.06, ly=1.06, lz=.56, lel=-46, dp=0, ep=34, dz=.36, ez=-.34, om=-.01)),
          (.68, "d", dict(hy=-.38, cp=22)), (.92, "s", dict(hy=-.35, cp=19)), (1.36, "s", None)]
CHEGA_P = [(0, "s", dict(GUARDA, hy=-.34, hp=22, cp=14, kp=-26, dz=.34, ez=-.34, ep=30, rx=.50, ry=1.00, rz=.10, raz=70, rel=10)), (.12, "d", dict(hy=-.26)), (.42, "s", None)]
CHEGA_T = [(0, "s", dict(BASE, hy=-.28, hp=16, cp=14, kp=-20, rx=.54, ry=1.00, rz=.16, lx=-.54, ly=1.00, lz=.16, dz=-.24, ez=.24, dp=20)), (.12, "d", dict(hy=-.22)), (.42, "s", None)]
# ---- troca de forma: puxa a espada do ar / solta a espada em areia
VIRA_PONTEIRO = [(0, "s", dict(BASE, lam=.001)), (.12, "d", olhar(dict(hw=-26, sw=-10, cw=-34, hy=-.14, rx=-.30, ry=1.12, rz=.34, raz=-80, rel=0, rr=0, rf=.8, lam=.05, lx=-.30, ly=1.20, lz=.24))),
                 (.24, "a", olhar(dict(hw=6, sw=6, cw=24, rx=.52, ry=1.46, rz=.36, raz=66, rel=34, rf=1, lam=1, lx=-.44, ly=1.18, lz=.0))), (.32, "d", olhar(dict(cw=32, rx=.56, rz=.18, raz=90))), (.62, "s", dict(GUARDA))]
VIRA_TECELAO = [(0, "s", dict(GUARDA)), (.12, "d", dict(hw=0, sw=0, cw=0, kw=0, hy=-.12, cp=10, kp=0, rx=.12, ry=1.24, rz=.46, raz=0, rel=80, rr=0, lx=-.12, ly=1.24, lz=.46, laz=0, lel=80, lf=.2)),
                (.24, "a", dict(rf=.03, lf=.03, rel=0, lel=0, cp=-10, hy=-.03, rx=.62, ry=1.40, rz=.26, raz=40, rr=40, lx=-.62, ly=1.40, lz=.26, laz=-40, lr=40)), (.34, "d", dict(cp=-12)), (.62, "s", dict(BASE))]


def comuns(base, corre):
    """Freada, virada, tranco e morte: a mesma ideia nas duas formas, saindo da guarda de cada uma."""
    freia = [(0, "s", dict(corre, hy=-.14, hp=3, dz=.32, ez=-.22, dp=-10, dx=-.05, ex=.05)), (.10, "d", dict(hy=-.20, hp=-5, sp=-3, cp=-2, kp=-4, hz=.06, dp=0, dz=.35, lx=-.46, ly=1.20, lz=.20)), (.24, "s", dict(hy=-.12, hp=8, cp=7, hz=.02, dz=.24)), (.52, "s", None)]
    vira = [(0, "s", {}), (.08, "d", dict(hy=base["hy"] + .02, dy=.06, dp=16, hr=3)), (.17, "s", dict(dy=0, dp=0, ey=.06, ep=20, hr=-3)), (.27, "s", dict(ey=0, ep=0, hr=0)), (.40, "s", None)]
    dano = [(0, "s", {}), (.06, "x", dict(hz=-.09, hy=base["hy"] - .04, hp=-4, sp=-5, cp=-13, kp=12, cw=base["cw"] + 16, rx=.50, ry=1.22, rz=.12, lx=-.48, ly=1.26, lz=.12, lf=.2)),
            (.17, "s", dict(hz=-.06, hy=base["hy"] - .08, cp=13, kp=4, cw=base["cw"] + 6, ry=1.04, ly=1.06)), (.46, "s", None)]
    morte = [(0, "s", {}), (.12, "x", dict(hz=-.12, hy=-.08, hp=-10, sp=-8, cp=-18, kp=-8, rx=.56, ry=1.36, rz=.06, raz=70, rel=30, lx=-.56, ly=1.40, lz=.05, lf=0, ez=-.26)),
             (.50, "a", dict(hz=-.04, hy=-.56, hp=6, hw=0, sw=0, cw=0, kw=0, sp=8, cp=16, kp=20, rx=.44, ry=.98, rz=.30, raz=40, rel=-16, lx=-.26, ly=1.10, lz=.26, dx=.04, ex=-.04, dz=-.44, dp=66, ez=-.48, ep=66)),
             (.68, "s", dict(hy=-.54, cp=24, kp=26, cr=5)),
             (1.06, "a", dict(hy=-.90, hz=.10, hp=82, sp=3, cp=0, kp=-8, kw=38, kr=0, cr=0, rx=.62, ry=.90, rz=.62, raz=60, rel=0, lx=-.50, ly=.90, lz=.80, dz=-.70, dp=80, ez=-.72, ep=80)),
             (1.14, "d", dict(hy=-.87, hp=80)), (1.24, "s", dict(hy=-.90, hp=83)), (1.60, "s", {})]
    return freia, vira, dano, morte


CONTINUOS = {"idle": (parada(BASE, 3.2, rege=1.0), 0.0), "run": (corrida(CORRE, .60, .455), 5.4), "stun": (tonta(BASE), 0.0),
             "ponteiro_idle": (parada(GUARDA), 0.0), "ponteiro_run": (corrida(CORRE_P, .5333, .44, .29, True), 6.2), "ponteiro_stun": (tonta(GUARDA), 0.0)}
GOLPES = {"basico": BASICO, "q_corte_segundo": CORTE_SEG, "e_bolha": BOLHA, "ult_fim": FIM, "dash": PASSO_T, "chegada": CHEGA_T, "troca_tecelao": (VIRA_TECELAO, BASE),
          "selecao": [(0, "s", {})] + [(t + .3, e, d) for t, e, d in FIM[1:]] + [(1.9, "s", None)],
          "ponteiro_corte1": (CORTE1, GUARDA), "ponteiro_corte2": (CORTE2, GUARDA), "ponteiro_dash": (INVESTIDA, GUARDA), "ponteiro_q": (CORTA_SAIDA, GUARDA), "ponteiro_e": (ARREMESSO, GUARDA),
          "ponteiro_ult": (LANCAS, GUARDA), "ponteiro_chegada": (CHEGA_P, GUARDA), "troca_ponteiro": (VIRA_PONTEIRO, GUARDA)}
for _p, _b, _c in (("", BASE, CORRE), ("ponteiro_", GUARDA, CORRE_P)):
    for _n, _k in zip(("freada", "virada", "hurt", "die"), comuns(_b, _c)):
        GOLPES[_p + _n] = (_k, _b)
GOLPES["ponteiro_selecao"] = (VIRA_PONTEIRO[:-1] + [(.70, "s", dict(GUARDA)), (1.5, "s", {})], GUARDA)


def todos(filtro=None):
    f = lambda d: {k: x for k, x in d.items() if not filtro or k in filtro}
    return assar_todos(H, BASE, f(CONTINUOS), f(GOLPES), {"freada": 2.4, "ponteiro_freada": 2.6, "dash": 5.0, "ponteiro_dash": 6.0, "ponteiro_q": 2.0})
