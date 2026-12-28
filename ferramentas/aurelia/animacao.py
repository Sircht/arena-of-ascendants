"""Animação da Aurelia: poses-chave escritas à mão por clipe. Fantasia: paladina leve e firme, a maça puxa o corpo e o escudo
sempre volta para a frente. Letras e facilidades iguais às do Mori (ferramentas/mori/animacao.py, de onde vêm as contas):
rx ry rz = mão no cabo, raz rel = para onde a maça aponta; lx ly lz = alça do escudo, laz lel = para onde ele olha.
asa, asa2, varre = asas (só aparecem na ult, mas batem em todos os clipes)."""
import importlib.util
import os
import numpy as np

_s = importlib.util.spec_from_file_location("animacao_mori", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../mori/animacao.py"))
_m = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_m)
FPS, olhar, assar, facilita = _m.FPS, _m.olhar, _m.assar, _m.facilita
# guarda: maça erguida como cetro ao lado do corpo, com o sol virado para a câmera (rr), escudo na frente do outro ombro, peito aberto
BASE = dict(hx=0, hy=-.035, hz=0, hp=2, hw=14, hr=0, sp=1, sw=-4, sr=0, cp=2, cw=-4, cr=0, kp=-6, kw=-5, kr=0, gy=0, om=0, enterra=0, asa=0, asa2=0, varre=4,
            rx=.41, ry=1.12, rz=.28, raz=95, rel=68, rr=60, rc=.75, rsolta=0, lx=-.36, ly=1.10, lz=.28, laz=-34, lel=2, lr=0, lc=.8, lsolta=0,
            dx=.035, dy=0, dz=-.09, dw=26, dp=0, ex=-.03, ey=0, ez=.11, ew=-10, ep=0)
CORRE = dict(BASE, hy=-.060, hp=11, hw=0, sp=5, sw=0, cp=5, cw=0, kp=-19, kw=0, asa=-6, varre=16,
             rx=.44, ry=1.14, rz=.28, raz=95, rel=62, rr=60, rc=.7, lx=-.35, ly=1.13, lz=.27, laz=-30, lel=4, lr=6)
SOLTA = lambda **k: dict(k)


def serie(lista, base=BASE):
    """O giro do cetro (rr) é só da guarda: a chave que aponta a maça para outro lugar (raz) desfaz o giro, se não disser outro."""
    return _m.serie([(t, e, dict({"rr": 0}, **d) if d and "raz" in d else d) for t, e, d in lista], base)


def _bate(ps, forca=7.0, voltas=1):
    """asas batendo devagar: a ponta chega depois da raiz."""
    n = len(ps) - 1
    for i, p in enumerate(ps):
        a = 2 * np.pi * i / n * voltas
        p["asa"] += forca * np.sin(a)
        p["asa2"] += forca * 1.3 * np.sin(a - 1.0)
        p["varre"] += forca * .5 * np.cos(a)
    return ps


def parada(dur=2.8, base=BASE, forte=1.0):
    ps = _m.parada(dur, base, .8 * forte)
    n = len(ps) - 1
    for i, p in enumerate(ps):
        a = 2 * np.pi * i / n
        p["rel"] += 3.0 * np.sin(a - .8)
        p["raz"] += 4.0 * np.sin(a - .5)
        p["kr"] -= 1.5 * np.sin(a + .5)
    return _bate(ps, 7.0)


def corrida(T=.6, passada=.36, apoio=.34, alt=.17, base=CORRE):
    ps = _m.corrida(T, passada, apoio, alt, base, .8)
    for p in ps:                                            # pernas leves: menos balanço de lado que o coveiro
        p["hx"] *= .4
        p["dx"], p["ex"] = -.045, .045
        p["dw"], p["ew"] = 5, -5
        p["hr"] *= .6
    return _bate(ps, 9.0)


def tonta(dur=1.6):
    b = dict(BASE, hw=0, sw=0, cw=0, hy=-.09, hp=8, sp=6, cp=12, kp=6, kw=0, rx=.40, ry=.92, rz=.20, raz=30, rel=-62, rr=0, lx=-.42, ly=.95, lz=.16, laz=-60, lel=-10, lr=12, dx=.05, ex=-.05, dz=-.03, ez=.05, asa=-22, asa2=-14)
    ps, n = [], round(dur * FPS)
    for i in range(n + 1):
        a = 2 * np.pi * i / n
        p = dict(b)
        p["hx"] += .045 * np.sin(a)
        p["hr"] += 5 * np.sin(a)
        p["cr"] += 5 * np.sin(a - .5)
        p["cp"] += 3 * np.sin(2 * a)
        p["kr"] += 13 * np.sin(a - 1)
        p["kw"] += 12 * np.cos(a - .8)
        p["lr"] += 8 * np.sin(a - .8)
        ps.append(p)
    return _bate(ps, 4.0)


# ================================================================ GOLPES
# ---- básico 1: varre de fora para dentro. Impacto .16
MACA_1 = [(0, "s", olhar(dict(hw=26, sw=8, cw=18, hy=-.05, hp=2, cp=2, rx=.52, ry=1.30, rz=-.04, raz=118, rel=16))),
          (.08, "d", olhar(dict(hw=34, sw=12, cw=28, hy=-.07, hz=-.04, rx=.52, ry=1.38, rz=-.14, raz=150, rel=26, lx=-.30, ly=1.14, lz=.32))),
          (.16, "x", olhar(dict(hw=-14, sw=-8, cw=-22, hy=-.11, hz=.10, hp=9, cp=8, rx=.20, ry=1.20, rz=.50, raz=8, rel=-10, ez=.28, dz=-.20, dp=18, lx=-.46, ly=1.06, lz=.06, laz=-74))),
          (.24, "d", olhar(dict(hw=-28, sw=-10, cw=-30, hz=.09, rx=-.10, ry=1.10, rz=.46, raz=-72, rel=-16))),
          (.36, "s", dict(hz=.06, hy=-.08)),
          (.66, "s", None)]
# ---- básico 2: volta de baixo para cima, de dentro para fora. Impacto .16
MACA_2 = [(0, "s", olhar(dict(hw=-24, sw=-8, cw=-26, hy=-.07, hp=5, cp=6, rx=-.06, ry=1.06, rz=.44, raz=-78, rel=-22, lx=-.46, ly=1.06, lz=.04, laz=-72, ez=.22, dz=-.16))),
          (.07, "d", olhar(dict(hw=-32, sw=-10, cw=-32, hy=-.10, rx=-.10, ry=1.00, rz=.40, raz=-96, rel=-28))),
          (.16, "x", olhar(dict(hw=8, sw=4, cw=10, hy=-.05, hz=.10, hp=4, cp=0, rx=.24, ry=1.26, rz=.54, raz=6, rel=8, lx=-.44, ly=1.10, lz=.10, laz=-60, ez=.28, dp=16))),
          (.24, "d", olhar(dict(hw=30, sw=10, cw=28, rx=.62, ry=1.46, rz=.24, raz=78, rel=30))),
          (.36, "s", dict(hz=.05)),
          (.66, "s", None)]
# ---- básico 3: por cima da cabeça, desce com o corpo inteiro; o golpe que cura. Impacto .24
MACA_3 = [(0, "s", olhar(dict(hw=20, sw=6, cw=14, hy=-.05, rx=.46, ry=1.52, rz=.10, raz=60, rel=50))),
          (.12, "d", olhar(dict(hw=20, sw=5, cw=14, hy=.03, hz=-.05, hp=-7, sp=-5, cp=-12, rx=.28, ry=1.86, rz=-.04, raz=172, rel=48, om=.04, dz=-.13, dp=8, lx=-.34, ly=1.26, lz=.28, asa=16, asa2=10))),
          (.17, "s", dict(ry=1.88, rel=40)),
          (.24, "x", olhar(dict(hw=-8, sw=-4, cw=-12, hy=-.20, hz=.15, hp=20, sp=8, cp=16, rx=.14, ry=1.02, rz=.50, raz=0, rel=-30, om=-.01, ez=.34, dz=-.24, dp=30, lx=-.46, ly=1.02, lz=-.02, laz=-80, asa=-16, asa2=-12))),
          (.31, "d", dict(hy=-.23, rel=-36)),
          (.46, "s", dict(hy=-.18, hz=.11)),
          (.82, "s", None)]
# ---- Q Golpe Solar: ergue a maça para o céu chamando a luz e aponta o lugar. A luz cai em .45
SMITE = [(0, "s", olhar(dict(hw=16, sw=4, cw=10, hy=-.05, rx=.46, ry=1.34, rz=.12, raz=60, rel=30))),
         (.20, "d", dict(hw=6, sw=0, cw=0, kw=0, hy=.03, hz=-.03, hp=-5, sp=-6, cp=-12, kp=-12, rx=.30, ry=1.93, rz=.06, raz=0, rel=86, om=.05, lx=-.44, ly=1.16, lz=.08, laz=-70, lel=14, asa=20, asa2=12, dz=-.05, ez=.06)),
         (.34, "s", dict(ry=1.95, rel=90, cp=-14)),
         (.45, "x", olhar(dict(hw=-6, sw=-4, cw=-12, hy=-.13, hz=.09, hp=11, sp=5, cp=9, rx=.20, ry=1.30, rz=.56, raz=0, rel=2, om=0, ez=.28, dz=-.18, dp=18, lx=-.46, ly=1.08, lz=.04, laz=-74, lel=2, asa=-12, asa2=-10))),
         (.60, "s", dict(rel=-4)),
         (.90, "s", None)]
# ---- E Égide da Aurora: planta o escudo na frente e ergue; a luz sai dele. Impacto .12
EGIDE = [(0, "s", dict(hw=-6, sw=0, cw=-4, kw=4, hy=-.10, hp=6, cp=6, lx=-.16, ly=1.02, lz=.38, laz=-8, lel=-4, rx=.46, ry=1.06, rz=.16)),
         (.12, "x", dict(hw=-16, sw=-4, cw=-14, kw=22, hy=-.04, hz=.08, hp=2, sp=-2, cp=-5, kp=-10, lx=-.12, ly=1.40, lz=.44, laz=0, lel=16, lr=0, rx=.52, ry=1.12, rz=.08, ez=.24, dz=-.14, dp=10, asa=18, asa2=12, varre=-12)),
         (.38, "s", dict(ly=1.42, lel=20)),
         (.70, "s", None)]
# ---- Shift Queda do Julgamento: salta com a maça atrás da cabeça (dura .36) e crava no chão
SALTO = [(0, "s", dict(hw=0, sw=0, cw=0, kw=0, hy=-.16, hp=16, sp=6, cp=10, kp=-20, rx=.42, ry=1.10, rz=-.10, raz=150, rel=-10, lx=-.40, ly=1.06, lz=.20, laz=-46, asa=26, asa2=20, dz=-.14, ez=.14, dp=20)),
         (.09, "d", dict(hy=.42, hp=2, sp=-4, cp=-10, kp=-14, rx=.30, ry=1.80, rz=.0, raz=178, rel=42, dy=.46, dz=-.24, dp=62, ey=.52, ez=.16, ep=20, om=.04, asa=34, asa2=20)),
         (.20, "s", dict(hy=.56, hp=6, cp=-14, ry=1.86, rel=30, dy=.62, dz=-.30, dp=74, ey=.66, ez=.12, ep=30, asa=10, asa2=4)),
         (.32, "a", dict(hy=.16, hp=20, sp=8, cp=10, kp=-30, rx=.20, ry=1.50, rz=.46, raz=0, rel=30, dy=.18, dz=-.24, dp=40, ey=.16, ez=.26, ep=0, asa=30)),
         (.36, "l", dict(hy=-.10, hp=26, cp=18, rx=.16, ry=1.02, rz=.52, rel=-40, dy=.02, ey=0))]
CRAVA = [(0, "s", dict(hw=0, sw=0, cw=0, kw=0, hy=-.34, hz=.06, hp=28, sp=10, cp=18, kp=-34, rx=.14, ry=.74, rz=.52, raz=0, rel=-52, enterra=.06, lx=-.52, ly=.92, lz=-.06, laz=-86, lel=6, dz=-.34, dp=54, ez=.32, om=-.02, asa=40, asa2=22, varre=20)),
         (.07, "d", dict(hy=-.38, cp=21, asa=30)),
         (.24, "s", dict(hy=-.33, kp=-38, asa=6)),
         (.40, "a", dict(hy=-.18, hp=12, cp=8, ry=.98, rel=-40, enterra=0, dz=-.18, dp=14, ez=.20)),
         (.64, "s", None)]
# ---- R Ascensão Seráfica: ajoelha com a maça no peito, abre os braços e sobe; as asas abrem em .80
ASCENSAO = [(0, "s", dict(hw=0, sw=0, cw=0, kw=0)),
            (.24, "d", dict(hy=-.30, hp=18, sp=8, cp=18, kp=14, rx=.16, ry=1.16, rz=.40, raz=0, rel=70, lx=-.20, ly=1.06, lz=.40, laz=-6, lel=-6, dz=-.36, dp=50, ez=.24, asa=-50, asa2=-30, varre=30)),
            (.56, "s", dict(hy=-.33, cp=21, kp=18)),
            (.80, "x", dict(hy=.16, hp=-6, sp=-8, cp=-18, kp=-20, rx=.60, ry=1.68, rz=.10, raz=64, rel=52, lx=-.56, ly=1.56, lz=.12, laz=-62, lel=26, lr=-10, dy=.20, dz=-.10, dp=44, ey=.22, ez=.06, ep=34, om=.04, asa=22, asa2=16, varre=-14)),
            (1.10, "s", dict(hy=.20, dy=.24, ey=.26, cp=-20, asa=8, asa2=2)),
            (1.32, "a", dict(hy=-.10, hp=6, sp=0, cp=4, kp=-8, dy=0, dp=6, ey=0, ep=0, rx=.50, ry=1.20, rz=.14, rel=-6, lx=-.42, ly=1.18, lz=.26, laz=-44, lel=6, lr=0, asa=18)),
            (1.60, "s", None)]
# ---- fim da ult: solta o que juntou num golpe de asa
SOLTA_LUZ = [(0, "s", dict(hw=0, sw=0, cw=0, kw=0, hy=-.12, hp=10, sp=6, cp=12, kp=0, rx=.26, ry=1.16, rz=.36, raz=0, rel=60, lx=-.22, ly=1.10, lz=.38, laz=-8, asa=34, asa2=24)),
             (.12, "x", dict(hy=.0, hz=.04, hp=-4, sp=-6, cp=-14, kp=-14, rx=.60, ry=1.52, rz=.18, raz=60, rel=34, lx=-.54, ly=1.44, lz=.18, laz=-56, lel=18, ez=.20, dz=-.14, asa=-30, asa2=-24, varre=-24)),
             (.30, "s", dict(cp=-12, asa=-20)),
             (.60, "s", None)]
FREIA = [(0, "s", dict(CORRE, dz=-.14, ez=.28, ep=-8)),
         (.09, "d", dict(hy=-.12, hp=-5, sp=-3, cp=-4, kp=-4, hz=.04, ez=.30, ep=0, rx=.46, ry=1.10, rz=.22, lz=.34)),
         (.22, "s", dict(hy=-.07, hp=3, cp=3, hz=.02, ez=.20)),
         (.44, "s", None)]
VIRA = [(0, "s", {}), (.09, "d", dict(hy=-.02, ey=.07, ez=.05, ep=16, hr=3)), (.18, "s", dict(ey=0, ez=.11, ep=0, dy=.07, dz=-.04, dp=18, hr=-3, hy=-.05)), (.27, "s", dict(dy=0, dz=-.09, dp=0, hr=-1)), (.38, "s", None)]
DANO = [(0, "s", {}),
        (.06, "x", dict(hz=-.08, hy=-.08, hp=-6, sp=-5, cp=-10, kp=6, cw=10, kw=8, lx=-.24, ly=1.16, lz=.32, laz=-16, dz=-.20, om=.02)),
        (.17, "s", dict(hz=-.04, hy=-.09, cp=8, kp=-6, cw=2)),
        (.42, "s", None)]
# ---- morte: cai de joelhos, a maça escapa para o lado, e tomba em cima do escudo
MORTE = [(0, "s", {}),
         (.13, "x", dict(hz=-.10, hy=-.05, hp=-10, sp=-8, cp=-14, kp=10, rx=.56, ry=1.22, rz=.04, lx=-.52, ly=1.20, lz=.10, laz=-66, dz=-.18, ez=.08)),
         (.50, "a", dict(hw=0, sw=0, cw=0, kw=0, hz=-.05, hy=-.50, hp=8, sp=8, cp=14, kp=16, rx=.36, ry=.62, rz=.28, raz=30, rel=-20, lx=-.34, ly=.60, lz=.32, laz=-24, lel=22, dz=-.42, dp=62, ez=-.38, ep=62, asa=-30, asa2=-30)),
         (.72, "s", dict(hy=-.48, cp=20, kp=22, cr=4)),
         (1.10, "a", dict(hy=-.80, hz=.04, hp=76, sp=6, cp=4, kp=-6, kw=26, cr=0, rx=.52, ry=.16, rz=.72, raz=50, rel=-2, lx=-.44, ly=.14, lz=.66, laz=-20, lel=84, dz=-.52, dp=80, ez=-.48, ep=80, asa=-10, asa2=-20)),
         (1.18, "d", dict(hy=-.775, hp=74)),
         (1.30, "s", dict(hy=-.80, hp=77)),
         (1.70, "s", {})]


def selecao():
    """apresenta a maça e o escudo, depois volta à guarda."""
    b = dict(BASE, hw=4, cw=0, sw=0, rx=.46, ry=1.50, rz=.26, raz=95, rel=74, lx=-.34, ly=1.18, lz=.34, laz=-20, lel=6, kp=-10, kw=6, cp=-3)
    ini, fim = parada(4.0, BASE, .9), parada(4.0, b, .8)
    out = []
    for i, (p, q) in enumerate(zip(ini, fim)):
        t = i / FPS
        u = facilita(np.clip((t - .6) / .5, 0, 1), "s") * (1 - facilita(np.clip((t - 2.8) / .6, 0, 1), "s"))
        out.append({k: p[k] + (q[k] - p[k]) * u for k in p})
    return out


CONTINUOS = {"idle": (parada, 0.3), "run": (corrida, 5.0), "stun": (tonta, 0.0), "selecao": (selecao, 0.5)}
GOLPES = {"maca_1": MACA_1, "maca_2": MACA_2, "maca_3": MACA_3, "q_golpe_solar": SMITE, "e_egide": EGIDE, "salto": SALTO, "crava": CRAVA, "ult_ascensao": ASCENSAO, "ult_solta": SOLTA_LUZ,
          "freada": FREIA, "virada": VIRA, "hurt": DANO, "die": MORTE}


def todos():
    C = {}
    for nome in list(CONTINUOS) + list(GOLPES):
        ciclo = nome in CONTINUOS
        ps = CONTINUOS[nome][0]() if ciclo else serie(GOLPES[nome])
        t, o, er = assar(ps, ciclo, CONTINUOS[nome][1] if ciclo else (3.0 if nome in ("freada", "salto") else 0.0))
        ruim = {k: round(float(x), 3) for k, x in er.items() if (k == "pulso" and x > 85) or (k == "pe" and x > .02) or (k == "mao" and x > .05)}
        print("%-14s %.2fs %s" % (nome, t[-1], ruim or "mãos e pés certos"))
        C[nome] = (t, o)
    return C
