"""Animação da Solenne: poses-chave escritas à mão por clipe. Fantasia: soldada que cura no tiro. Pés plantados, coronha no ombro,
o coice sacode o corpo inteiro e ela não recua o olhar. Letras e facilidades iguais às da Vorana (ferramentas/vorana/animacao.py),
mais as da espingarda (poses.py): ax ay az aaz ael ar = mão do gatilho e mira; abre = canos caídos; pega, pz = a outra mão."""
import importlib.util
import os
import numpy as np

_s = importlib.util.spec_from_file_location("animacao_vorana", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../vorana/animacao.py"))
_m = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_m)
FPS, olhar, assar, facilita = _m.FPS, _m.olhar, _m.assar, _m.facilita
# guarda: arma atravessada na frente do corpo, boca para baixo e para o lado esquerdo dela, pronta para subir
BASE = dict(hx=0, hy=-.045, hz=0, hp=2, hw=-20, hr=0, sp=1, sw=0, sr=0, cp=3, cw=-4, cr=0, kp=-8, kw=22, kr=0, gy=0, om=0,
            ax=-.17, ay=1.17, az=.20, aaz=34, ael=-20, ar=-8, abre=0, pega=1, pz=.34, lc=1.0,
            rx=.30, ry=1.10, rz=.25, raz=0, rel=0, rr=0, rc=.8, rg=0, ly=0,
            dx=.05, dy=0, dz=.13, dw=10, dp=0, ex=-.05, ey=0, ez=-.13, ew=-34, ep=0)
# mira: coronha no ombro, cano reto para o alvo, ombro esquerdo na frente
MIRA = dict(BASE, hw=-30, sw=-4, cw=-6, hy=-.075, hp=5, cp=6, kp=-12, kw=36, kr=-5, ax=-.125, ay=1.395, az=.250, aaz=0, ael=0, ar=0, lc=1.5, dz=.20, ez=-.18)
CORRE = dict(BASE, hy=-.10, hp=12, hw=-6, sp=5, sw=0, cp=7, cw=-4, kp=-24, kw=8, ax=-.20, ay=1.18, az=.18, aaz=62, ael=24, ar=-14, lc=1.1)
CORRE_MIRA = dict(CORRE, hp=7, sp=3, cp=5, kp=-14, hw=-16, sw=-6, cw=-12, kw=32, kr=-4, ax=-.125, ay=1.385, az=.250, aaz=0, ael=0, ar=0, lc=1.5)
serie = lambda lista, base=BASE: _m.serie(lista, base)


def parada(dur=2.8, base=BASE, forte=1.0):
    ps, n = [], round(dur * FPS)
    for i in range(n + 1):
        a = 2 * np.pi * i / n
        p = dict(base)
        p["hx"] += .016 * np.sin(a) * forte
        p["hy"] -= .010 * (1 - np.cos(2 * a)) * .5 * forte
        p["hr"] += 1.8 * np.sin(a) * forte
        p["cp"] -= 2.0 * np.sin(2 * a - .4) * forte
        p["cr"] -= 1.6 * np.sin(a - .3)
        p["om"] += .008 * np.sin(2 * a - .5) * forte
        p["kp"] += 1.8 * np.sin(2 * a - 1.0)
        p["kw"] += 5 * np.sin(a - .6)
        p["ay"] += .010 * np.sin(2 * a - .8) * forte
        p["ael"] += 1.8 * np.sin(2 * a - 1.2)
        p["aaz"] += 1.5 * np.sin(a - .8)
        ps.append(p)
    return ps


def corrida(T=.60, base=CORRE):
    """corrida firme com a arma junto do peito: o tronco gira pouco, a boca do cano balança depois."""
    ps = _m.corrida(T, .41, .30, .22, base, 0)
    n = len(ps) - 1
    mira = base["aaz"] == 0
    for i, p in enumerate(ps):
        a = 2 * np.pi * i / n
        k = .45 if mira else 1.0
        p["ay"] += .018 * np.cos(2 * a - 2.2) * k
        p["ax"] += .012 * np.sin(a) * k
        p["ael"] += (1.2 if mira else 5) * np.cos(2 * a - 2.7)
        p["aaz"] += 0 if mira else 6 * np.sin(a - .4)
        p["ar"] += (0 if mira else 5) * np.sin(a - .2)
    return ps


def tonta(dur=1.6):
    b = dict(BASE, hw=0, sw=0, cw=0, kw=0, hy=-.11, hp=8, sp=6, cp=13, kp=10, ax=-.17, ay=1.10, az=.22, aaz=22, ael=-38, ar=0, pz=.24, dz=.06, ez=-.06)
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
        p["aaz"] += 7 * np.sin(a - .7)
        ps.append(p)
    return ps


# ---- M1 primeiro cano: sai em 0, o coice empurra o ombro e a boca sobe
COICE = dict(hz=-.045, hy=-.085, cp=-3, sp=-2, hp=3, cw=2, kp=-6, az=.170, ay=1.415, ael=13, om=.012)
TIRO_1 = [(0, "s", dict(MIRA)), (.05, "x", COICE), (.13, "s", dict(hz=-.030, ael=9, az=.195)),
          (.26, "s", dict(MIRA, hz=.010, ael=-2)), (.36, "s", dict(MIRA)), (.60, "s", None)]
# ---- M1 segundo cano e recarga: coice, canos caem, mão tira a luz do cinto, enfia na câmara e fecha com um tranco para cima
TIRO_2 = [(0, "s", dict(MIRA)), (.05, "x", COICE), (.12, "s", dict(ael=8, hz=-.03)),
          (.24, "s", dict(MIRA, hw=-22, kw=20, kp=4, ax=-.15, ay=1.22, az=.24, aaz=14, ael=6, ar=-22, abre=46, lc=1.2)),
          (.27, "l", dict(pega=.8, rx=.16, ry=1.10, rz=.42, raz=-20, rel=-30, rg=.6)),
          (.40, "s", dict(pega=0, rx=.02, ry=1.03, rz=.27, raz=-60, rel=-50, rg=0, rc=.9, cw=-14, kp=8)),
          (.56, "s", dict(rx=.03, ry=1.33, rz=.33, raz=-46, rel=-28, rg=.5, rc=1.0, cw=-6, kp=3)),
          (.62, "x", dict(ry=1.25, ael=2)),
          (.70, "s", dict(pega=1, ael=10)),
          (.78, "x", dict(abre=0, ael=22, ay=1.27, hy=-.060, ar=-8)),
          (1.0, "s", None)]
# ---- Q Luz Concentrada: firma a base, a boca junta luz e o tiro único atravessa. Impacto .22
Q_LUZ = [(0, "s", dict(MIRA, hy=-.09)),
         (.18, "d", dict(hy=-.15, hz=-.03, hp=8, cp=10, az=.225, ael=-2, dz=.28, ez=-.26, kr=-8)),
         (.22, "x", dict(hz=.02)),
         (.27, "x", dict(hz=-.12, hy=-.12, hp=-3, sp=-5, cp=-8, kp=2, az=.130, ay=1.44, ael=24, om=.02)),
         (.38, "s", dict(ael=17, hz=-.10)),
         (.54, "s", dict(MIRA, hz=0)),
         (.78, "s", None)]
# ---- E Essência do Alvorecer: tira um frasco do cinto e joga por cima. Solta em .12
FRASCO = [(0, "s", olhar(dict(hw=-26, sw=-8, cw=-20, hy=-.08, cp=5, pega=0, rx=.06, ry=1.06, rz=.24, raz=-70, rel=-40, rg=0, rc=1.0, ax=-.22, ay=1.16, az=.10, aaz=10, ael=-30))),
          (.05, "l", olhar(dict(hw=0, cw=0, rx=.44, ry=1.46, rz=-.02, raz=60, rel=50, rc=1.2, rg=.4))),
          (.12, "x", olhar(dict(hw=-26, sw=-8, cw=-22, hz=.09, hy=-.10, hp=9, cp=8, rx=.20, ry=1.50, rz=.52, raz=-4, rel=20, rg=2, rc=.7, ax=-.24, ay=1.12, az=.02, dz=.28))),
          (.24, "d", olhar(dict(rx=.10, ry=1.26, rz=.52, raz=-20, rel=-14))),
          (.44, "s", dict(BASE, pega=0, rx=.16, ry=1.04, rz=.44, raz=-30, rel=0, rg=1.2)),
          (.60, "s", None)]
# ---- Shift Propulsão Solar: o tiro joga ela para trás; pernas para a frente, capa engole o corpo; cai de joelho dobrado
RECUO = [(0, "x", dict(MIRA, hz=-.06, hy=-.05, hp=-22, sp=-8, cp=-12, kp=22, ax=-.13, ay=1.36, az=.17, ael=16, pz=.27, dy=.22, dz=.46, dp=-30, ey=.14, ez=.22, ep=-20)),
         (.10, "d", dict(hy=.02, ael=24, dy=.30, ey=.24, hp=-26)),
         (.24, "s", dict(hy=-.10, hp=-4, sp=0, cp=2, kp=-2, ael=12, dy=.02, dz=.34, dp=-8, ey=0, ez=-.22, ep=24)),
         (.32, "d", dict(hy=-.23, hp=12, cp=10, kp=-16, ael=0, ay=1.36, az=.24, pz=.34, dy=0, dp=0, dz=.32, ez=-.30, ep=30)),
         (.60, "s", None)]
# ---- R Nascer do Sol: abaixa, a câmara enche de luz (tremor), e o clarão abre em cone. Impacto .90
ULT = [(0, "s", dict(MIRA, hy=-.09)),
       (.22, "d", dict(hy=-.21, hz=-.05, hp=10, cp=12, kp=-20, hw=-34, dz=.36, ez=-.34, ep=22, az=.215, ay=1.36, ael=-3)),
       (.60, "s", dict(hy=-.235, cp=13)),
       (.84, "a", dict(hy=-.25, hz=-.08, az=.190)),
       (.90, "l", dict(hz=-.02, ael=0)),
       (.96, "x", dict(hz=-.22, hy=-.13, hp=-8, sp=-8, cp=-14, kp=4, az=.090, ay=1.48, ael=34, om=.03, ez=-.42)),
       (1.12, "s", dict(ael=27, hz=-.20)),
       (1.32, "s", dict(MIRA, hz=-.04, ael=4)),
       (1.62, "s", None)]


def _treme(ps):
    """a arma treme cada vez mais até o clarão."""
    for i, p in enumerate(ps):
        t = i / FPS
        k = np.clip((t - .25) / .6, 0, 1) * (t < .9)
        p["ax"] += .006 * k * np.sin(i * 2.6)
        p["ay"] += .005 * k * np.sin(i * 3.1 + 1)
        p["ael"] += 1.2 * k * np.sin(i * 2.9)
    return ps


FREIA = [(0, "s", dict(CORRE, dz=.34, ez=-.20, dp=-12)),
         (.10, "d", dict(hy=-.17, hp=-3, sp=0, cp=2, kp=-8, hz=.05, dz=.36, dp=0, aaz=44, ael=6)),
         (.24, "s", dict(hy=-.09, hp=5, cp=5, hz=.02, dz=.24, aaz=36, ael=-14)),
         (.46, "s", None)]
VIRA = [(0, "s", {}), (.08, "d", dict(hy=-.03, dy=.07, dz=.05, dp=18, hr=3)), (.16, "s", dict(dy=0, dz=.13, dp=0, ey=.07, ez=-.08, ep=20, hr=-3, hy=-.07)), (.24, "s", dict(ey=0, ez=-.13, ep=0, hr=-1)), (.38, "s", None)]
DANO = [(0, "s", {}),
        (.06, "x", dict(hz=-.09, hy=-.07, hp=-4, sp=-5, cp=-11, kp=8, cw=8, kw=10, ay=1.24, az=.16, ael=-4, ez=-.24, om=.03)),
        (.17, "s", dict(hz=-.05, hy=-.11, cp=10, kp=-4, cw=0, ay=1.14)),
        (.44, "s", None)]
# ---- morte: o joelho cede, ela se apoia na espingarda e tomba de lado sobre a capa
MORTE = [(0, "s", {}),
         (.12, "x", dict(hz=-.11, hy=-.06, hp=-10, sp=-7, cp=-14, kp=-6, ay=1.26, az=.14, ael=8, ez=-.26)),
         (.50, "a", dict(hw=0, sw=0, cw=0, kw=0, hz=-.03, hy=-.50, hp=6, sp=8, cp=16, kp=14, ax=-.16, ay=1.06, az=.28, aaz=16, ael=-44, ar=0, pega=1, pz=.22, dz=-.42, dp=64, ez=-.44, ep=66, dw=6, ew=-6)),
         (.72, "s", dict(hy=-.48, cp=21, kp=20, cr=5)),
         (1.12, "a", dict(hy=-.80, hz=.08, hp=78, sp=4, cp=2, kp=-10, kw=36, cr=0, pega=0, rx=.44, ry=.82, rz=.80, raz=20, rel=0, rg=1, ax=-.42, ay=.76, az=.62, aaz=30, ael=0, ar=70, dz=-.64, dp=80, ez=-.68, ep=80)),
         (1.20, "d", dict(hy=-.77, hp=76)),
         (1.32, "s", dict(hy=-.80, hp=79)),
         (1.75, "s", {})]


def selecao():
    """apoia a espingarda no ombro, olha para o lado e volta à guarda."""
    b = dict(BASE, hw=8, sw=0, cw=6, kw=-14, kp=-6, hr=4, hp=0, cp=-2, hx=.03, ax=-.27, ay=1.24, az=.17, aaz=172, ael=62, ar=0, lc=1.1, pega=0, rx=.27, ry=1.05, rz=.10, raz=-150, rel=-20, rr=0, rc=1.9, rg=.3, dz=.06, ez=-.06, dw=20, ew=-20)
    meio = dict(b, aaz=60, ael=74, ay=1.30, az=.28, pega=0)
    ini, fim = parada(4.0, BASE, .9), parada(4.0, b, .8)
    out = []
    for i, (p, q) in enumerate(zip(ini, fim)):
        t = i / FPS
        u = np.clip((t - .5) / .7, 0, 1) if t < 2 else 1 - np.clip((t - 3.0) / .7, 0, 1)
        k1, k2 = facilita(np.clip(u * 2, 0, 1), "s"), facilita(np.clip(u * 2 - 1, 0, 1), "s")
        o = {k: p[k] + (meio[k] - p[k]) * k1 for k in p}
        out.append({k: o[k] + (q[k] - o[k]) * k2 for k in p})
    return out


CONTINUOS = {"idle": (parada, 0.4), "run": (corrida, 5.0), "andar_mirando": (lambda: corrida(.66, CORRE_MIRA), 3.6), "stun": (tonta, 0.0), "selecao": (selecao, 0.6)}
GOLPES = {"tiro_1": TIRO_1, "tiro_2": TIRO_2, "q_luz": Q_LUZ, "e_frasco": FRASCO, "recuo": RECUO, "ult_sol": ULT, "freada": FREIA, "virada": VIRA, "hurt": DANO, "die": MORTE}


def poses_de(nome):
    ps = CONTINUOS[nome][0]() if nome in CONTINUOS else serie(GOLPES[nome])
    return _treme(ps) if nome == "ult_sol" else ps


def todos():
    C = {}
    for nome in list(CONTINUOS) + list(GOLPES):
        ciclo = nome in CONTINUOS
        t, o, er = assar(poses_de(nome), ciclo, CONTINUOS[nome][1] if ciclo else {"freada": 4.0, "recuo": -5.0}.get(nome, 0.0))
        ruim = {k: round(float(x), 3) for k, x in er.items() if (k.startswith("pulso") and x > 85) or (k in ("pe", "gatilho", "telha") and x > .02)}
        print("%-14s %.2fs %s" % (nome, t[-1], ruim or "mãos e pés certos"))
        C[nome] = (t, o)
    return C
