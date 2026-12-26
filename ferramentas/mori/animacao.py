"""Animação do Mori: poses-chave escritas à mão por clipe. Fantasia: coveiro enorme e gentil. Tudo nele tem peso:
antecipa com o corpo inteiro, a pá chega antes do quadril parar, e a barba, a capa e a lanterna chegam depois.
Chave = (tempo, facilidade, mudanças). Facilidades: s suave, a acelera, d freia, l reta, x estala.
Letras: h quadril, s lombar, c peito, k cabeça (p inclina, w gira, r tomba); d/e pé; gy = giro do corpo inteiro.
Pá:     rx ry rz = mão no cabo, raz rel = para onde a lâmina aponta, rr = giro da lâmina, rc = cotovelo aberto.
Caixão: lx ly lz = alça, laz lel = para onde a tampa olha, lr = tomba o caixão, lc = cotovelo aberto.
rsolta/lsolta = 1: a arma fica no lugar do mundo e não acompanha o quadril; enterra = quanto a lâmina pode entrar no chão."""
import numpy as np
from modelo import JUNTAS, OSSOS, J
from poses import resolver, quat
import tecido

FPS = 30
# guarda: pés largos, pá fincada do lado da vela, caixão meio aberto do outro lado, queixo erguido
BASE = dict(hx=0, hy=-.035, hz=0, hp=1, hw=8, hr=0, sp=2, sw=-3, sr=0, cp=4, cw=-3, cr=0, kp=-16, kw=-2, kr=0, gy=0, om=0, enterra=.03,
            rx=.88, ry=1.13, rz=.32, raz=20, rel=-78, rr=0, rc=.9, rsolta=0, lx=-.80, ly=.92, lz=.46, laz=-22, lel=8, lr=0, lc=.8, lsolta=0,
            dx=.03, dy=0, dz=-.08, dw=24, dp=0, ex=-.03, ey=0, ez=.12, ew=-12, ep=0)
CORRE = dict(BASE, hy=-.07, hp=9, hw=0, sp=5, sw=0, cp=6, cw=0, kp=-30, kw=0, enterra=0,
             rx=.94, ry=1.16, rz=-.02, raz=150, rel=-24, rr=0, rc=.8, lx=-.74, ly=1.02, lz=.46, laz=-26, lel=10, lr=4, lc=.8)
# caixão na frente do corpo: escudo levantado da Marcha Fúnebre
GUARDA = dict(CORRE, hy=-.15, hp=10, sp=6, cp=8, kp=-34, hw=22, sw=0, cw=0, kw=-20,
              rx=.86, ry=1.18, rz=-.16, raz=140, rel=-6, lx=-.17, ly=1.02, lz=.86, laz=0, lel=4, lr=0, lc=1.0)


def facilita(t, e):
    return {"s": t * t * (3 - 2 * t), "a": t ** 2.4, "d": 1 - (1 - t) ** 2.4, "l": t, "x": 1 - (1 - t) ** 4}[e]


def serie(lista, base=BASE):
    """Chaves -> uma pose por quadro. None volta para a base; as mudanças acumulam."""
    K, ant = [], dict(base)
    for t, e, d in lista:
        ant = dict(base, gy=round(ant["gy"] / 360) * 360) if d is None else {**ant, **d}
        K.append((t, e, ant))
    out = []
    for i in range(round(K[-1][0] * FPS) + 1):
        t = i / FPS
        p = K[-1][2]
        for a, b in zip(K, K[1:]):
            if t <= b[0]:
                u = facilita((t - a[0]) / (b[0] - a[0]), b[1])
                p = {k: a[2][k] + (b[2][k] - a[2][k]) * u for k in a[2]}
                break
        out.append(dict(p))
    return out


def olhar(d, alvo=0):
    """O rosto fica no alvo: o pescoço desfaz o giro do tronco."""
    return dict(d, kw=np.clip(alvo - .92 * (d.get("hw", 0) + d.get("sw", 0) + d.get("cw", 0)), -60, 60))


def assar(poses, ciclo=False, vento=0.0):
    n, erros = len(poses), {}
    S = [resolver(p, erros) for p in poses]
    tecido.simular(S, 1 / FPS, vento, ciclo)
    out = {b: (np.zeros((n, 3)), np.zeros((n, 4))) for b in OSSOS}
    for i, (R, T) in enumerate(S):
        for b in OSSOS:
            pai = JUNTAS[b][0]
            if pai is None:
                q = quat(R[b])
            else:
                out[b][0][i] = R[pai].T @ (T[b] - T[pai]) if b in T else J[b] - J[pai]
                q = quat(R[pai].T @ R[b])
            out[b][1][i] = -q if i and q @ out[b][1][i - 1] < 0 else q
    return np.arange(n) / FPS, out, erros


# ================================================================ CLIPES CONTÍNUOS
def parada(dur=3.2, base=BASE, forte=1.0):
    """Respira fundo e devagar, muda o peso de perna; a pá fica fincada no chão."""
    ps, n = [], round(dur * FPS)
    for i in range(n + 1):
        a = 2 * np.pi * i / n
        p = dict(base)
        p["hx"] += .020 * np.sin(a) * forte
        p["hy"] -= .013 * (1 - np.cos(2 * a)) * .5 * forte
        p["hr"] += 1.6 * np.sin(a) * forte
        p["cp"] -= 2.6 * np.sin(2 * a - .4) * forte
        p["cr"] -= 1.6 * np.sin(a - .3)
        p["om"] += .012 * np.sin(2 * a - .5) * forte
        p["kp"] += 2.4 * np.sin(2 * a - 1.0)
        p["kw"] += 5.0 * np.sin(a - .6)
        p["kr"] += 3.0 * np.sin(a + .5)
        p["rx"] -= .020 * np.sin(a) * forte
        p["ly"] += .014 * np.sin(2 * a - .7)
        p["lel"] += 2.0 * np.sin(2 * a - .9)
        ps.append(p)
    return ps


def corrida(T=.7333, passada=.36, apoio=.36, alt=.17, base=CORRE, braco=1.0):
    """Trote de armadura: passo curto e pesado, o corpo cai em cada pé e balança de lado, a pá arrasta atrás."""
    ps, n = [], round(T * FPS)
    for i in range(n + 1):
        f = (i / n) % 1.0
        p = dict(base)
        for k, fase in (("d", 0.0), ("e", .5)):
            u, s = (f + fase) % 1.0, 1 if k == "d" else -1
            if u < apoio:
                t = u / apoio
                z, y, pit = passada * (1 - 2 * t), 0, -8 + 38 * max(0, (t - .5) / .5) ** 1.4 + 8 * min(1, t * 4)
            else:
                t = (u - apoio) / (1 - apoio)
                z = -passada + 2 * passada * (t * t * (3 - 2 * t))
                y = alt * np.sin(np.pi * t ** .85) * (1.10 - .35 * t)
                pit = 30 + 22 * np.sin(np.pi * t) if t < .5 else 52 + (-8 - 52) * ((t - .5) * 2) ** .8
            p[k + "z"], p[k + "y"], p[k + "p"], p[k + "w"], p[k + "x"] = z, y, pit, 10 * s, -.05 * s
        a = 2 * np.pi * f
        p["hy"] -= .040 * np.cos(2 * a - 2 * np.pi * .30)
        p["hx"] += .045 * np.sin(a + .5)
        p["hw"] += -9 * np.cos(a)
        p["hr"] += 5.5 * np.sin(a + .5)
        p["sw"], p["cw"] = p["sw"] + 4 * np.cos(a), p["cw"] + 9 * np.cos(a) * braco
        p["cr"] += -6 * np.sin(a + .3)
        p["kr"] += 3 * np.sin(a - .2)
        p["kw"] += -5 * np.cos(a) * braco
        p["kp"] += 3 * np.cos(2 * a - 1.2)
        p["om"] += .020 * np.cos(2 * a - 2.6)
        p["rz"] -= .12 * np.cos(a - .25) * braco
        p["ry"] += .030 * np.cos(2 * a - 2.4)
        p["rel"] += 6 * np.cos(2 * a - 2.8)
        p["raz"] += 8 * np.sin(a) * braco
        p["lz"] += .07 * np.cos(a - .25) * braco
        p["ly"] += .030 * np.cos(2 * a - 2.6)
        p["lr"] += 4 * np.sin(a - .4) * braco
        ps.append(p)
    return ps


def guardando():
    return corrida(T=.8, passada=.26, alt=.10, base=GUARDA, braco=0)


def tonta(dur=1.8):
    ps, n = [], round(dur * FPS)
    b = dict(BASE, hw=0, sw=0, cw=0, hy=-.13, hp=10, sp=6, cp=14, kp=-6, kw=0, rx=.62, ry=1.10, rz=.62, raz=10, rel=-84, rc=.8, lx=-.84, ly=.78, lz=.30, laz=-46, lel=-6, lr=10, dx=.08, ex=-.08, dz=-.04, ez=.08)
    for i in range(n + 1):
        a = 2 * np.pi * i / n
        p = dict(b)
        p["hx"] += .060 * np.sin(a)
        p["hr"] += 5 * np.sin(a)
        p["cr"] += 5 * np.sin(a - .5)
        p["cp"] += 3 * np.sin(2 * a)
        p["kr"] += 15 * np.sin(a - 1)
        p["kw"] += 13 * np.cos(a - .8)
        p["rx"] -= .055 * np.sin(a)
        p["lr"] += 8 * np.sin(a - .8)
        ps.append(p)
    return ps


# ================================================================ GOLPES
# ---- M1, primeira: varre com a pá deitada, do lado da vela para o do lírio. Impacto .17
PA_1 = [(0, "s", olhar(dict(hw=26, sw=8, cw=18, hy=-.07, hp=3, cp=4, kp=-18, rx=.92, ry=1.30, rz=-.02, raz=112, rel=-2, rr=0, enterra=0))),
        (.08, "d", olhar(dict(hw=34, sw=12, cw=26, hy=-.10, hz=-.05, rx=.90, ry=1.36, rz=-.14, raz=138, rel=4))),
        (.17, "x", olhar(dict(hw=-10, sw=-8, cw=-22, hy=-.13, hz=.10, hp=9, cp=8, kp=-24, rx=.38, ry=1.16, rz=.86, raz=8, rel=-10, ez=.30, dz=-.20, dp=14, lx=-.92, ly=1.06, lz=.12, laz=-62))),
        (.26, "d", olhar(dict(hw=-26, sw=-10, cw=-30, hz=.08, rx=-.14, ry=1.14, rz=.84, raz=-74, rel=-4))),
        (.40, "s", dict(hz=.05, hy=-.10)),
        (.80, "s", None)]
# ---- M1, segunda: volta por cima e desce de cutelo. Impacto .25
PA_2 = [(0, "s", olhar(dict(hw=-22, sw=-8, cw=-20, hy=-.08, hp=4, cp=5, kp=-18, rx=.02, ry=1.30, rz=.82, raz=-66, rel=6, enterra=0, lx=-.90, ly=1.04, lz=.16, laz=-58))),
        (.13, "d", olhar(dict(hw=22, sw=6, cw=14, hy=.0, hz=-.08, hp=-6, sp=-5, cp=-12, kp=-6, rx=.66, ry=2.02, rz=.08, raz=24, rel=74, rr=0, om=.05, dz=-.16))),
        (.18, "s", dict(hz=-.10, ry=2.05, rel=80)),
        (.25, "x", olhar(dict(hw=-8, sw=-4, cw=-12, hy=-.24, hz=.16, hp=20, sp=8, cp=16, kp=-40, rx=.30, ry=1.02, rz=.92, raz=0, rel=-34, om=-.01, ez=.36, dz=-.26, dp=26, enterra=.12))),
        (.32, "d", dict(hy=-.27, rel=-37)),
        (.48, "s", dict(hy=-.22, hz=.12)),
        (.95, "s", None)]
# ---- Q Jazigo de Lírios: crava a pá no chão com as duas pernas, o jardim abre em volta. Impacto .30
JAZIGO = [(0, "s", dict(hw=0, sw=0, cw=0, kw=0, enterra=0)),
          (.18, "d", dict(hy=.0, hz=-.05, hp=-7, sp=-6, cp=-12, kp=-8, rx=.42, ry=2.00, rz=.44, raz=0, rel=-88, rr=0, rc=1.2, om=.06, lx=-.90, ly=1.20, lz=.20, laz=-50, lel=18, lr=-8, dz=-.05, ez=.05, dx=.10, ex=-.10, dw=26, ew=-26)),
          (.22, "s", dict(ry=2.05)),
          (.30, "x", dict(hy=-.30, hz=.05, hp=18, sp=8, cp=16, kp=-34, rx=.30, ry=1.06, rz=.78, rel=-86, enterra=.34, om=-.02, lx=-.98, ly=.92, lz=.10, laz=-64, lel=4, lr=6)),
          (.38, "d", dict(hy=-.33)),
          (.62, "s", dict(hy=-.26, cp=12)),
          (.78, "a", dict(hy=-.14, ry=1.30, enterra=.10, hp=6, cp=4)),
          (1.10, "s", None)]
# ---- E Elo da Lanterna: gira o quadril, a lanterna balança para a frente e a pá aponta o caminho da luz. Impacto .18
ELO = [(0, "s", olhar(dict(hw=16, sw=4, cw=10, enterra=0))),
       (.09, "d", olhar(dict(hw=30, sw=8, cw=16, hy=-.10, hz=-.06, hp=0, cp=-2, kp=-14, rx=.84, ry=1.36, rz=.05, raz=60, rel=30, rr=0))),
       (.18, "x", olhar(dict(hw=-14, sw=-6, cw=-16, hy=-.11, hz=.10, hp=8, cp=6, kp=-24, rx=.42, ry=1.52, rz=.86, raz=0, rel=24, lx=-.96, ly=1.04, lz=.05, laz=-70, ez=.28, dz=-.18, dp=14))),
       (.36, "s", dict(rel=30, ry=1.56)),
       (.80, "s", None)]
# ---- R Vigília Eterna: ergue a pá com a luz inteira, ajoelha e finca. Impacto .60
VIGILIA = [(0, "s", dict(hw=0, sw=0, cw=0, kw=0, enterra=0)),
           (.26, "d", dict(hy=.0, hz=-.04, hp=-8, sp=-8, cp=-14, kp=-16, rx=.40, ry=2.10, rz=.38, raz=0, rel=-90, rc=1.3, om=.07, lx=-.92, ly=1.36, lz=.24, laz=-40, lel=26, lr=-10, dx=.10, ex=-.10, dz=-.04, ez=.06, dw=28, ew=-28)),
           (.48, "s", dict(hy=.03, ry=2.16, cp=-17, kp=-22)),
           (.60, "x", dict(hy=-.42, hz=.02, hp=20, sp=8, cp=14, kp=-26, rx=.20, ry=1.02, rz=.80, rel=-88, enterra=.40, om=-.02, lx=-.92, ly=.72, lz=.34, laz=-34, lel=4, lr=0, dz=-.44, dp=52, ez=.34)),
           (.72, "d", dict(hy=-.45)),
           (1.10, "s", dict(hy=-.43, kp=-34)),
           (1.35, "a", dict(hy=-.18, hp=8, cp=6, ry=1.24, enterra=.10, dz=-.20, dp=14)),
           (1.70, "s", None)]
# ---- passiva Chama Teimosa: cai num joelho e se recusa. A vela estoura e ele levanta de peito aberto
TEIMA = [(0, "s", dict(hy=-.40, hz=-.02, hw=0, sw=0, cw=0, hp=24, sp=10, cp=22, kp=10, rx=.50, ry=1.00, rz=.66, raz=6, rel=-84, lx=-.84, ly=.70, lz=.30, laz=-40, dz=-.44, dp=54, ez=.30)),
         (.12, "d", dict(hy=-.46, cp=26, kp=16)),
         (.34, "x", dict(hy=.0, hz=.04, hp=-8, sp=-8, cp=-18, kp=-30, om=.05, rx=.98, ry=1.62, rz=.20, raz=60, rel=36, enterra=0, lx=-1.0, ly=1.30, lz=.10, laz=-60, lel=20, dz=-.14, dp=0, ez=.14)),
         (.55, "s", dict(cp=-15)),
         (.95, "s", None)]
# ---- Shift Marcha Fúnebre: um passo só, enorme, com o caixão na frente
MARCHA = [(0, "s", dict(GUARDA, hy=-.20, hz=.10, hp=16, cp=12, dz=-.42, dp=40, ez=.36, ep=-6)),
          (.10, "d", dict(hy=-.22, lz=.96, ez=.40, ep=0)),
          (.22, "s", dict(hy=-.16, hp=11, cp=9, dz=-.24, dp=10, lz=.88)),
          (.50, "s", dict(GUARDA, dz=-.16, ez=.22))]
FREIA = [(0, "s", dict(CORRE, dz=-.16, ez=.30, ep=-8)),
         (.10, "d", dict(hy=-.15, hp=-5, sp=-3, cp=-4, kp=-14, hz=.05, ez=.32, ep=0, rx=.92, ry=1.18, rz=.18, raz=60, rel=-50, lz=.56)),
         (.24, "s", dict(hy=-.08, hp=4, cp=6, hz=.02, ez=.22, raz=30, rel=-70)),
         (.52, "s", None)]
VIRA = [(0, "s", dict(enterra=0)),
        (.10, "d", dict(hy=-.02, ey=.06, ez=.05, ep=14, hr=3, ry=1.22)),
        (.20, "s", dict(ey=0, ez=.12, ep=0, dy=.06, dz=-.04, dp=16, hr=-3, hy=-.06)),
        (.30, "s", dict(dy=0, dz=-.08, dp=0, hr=-1)),
        (.44, "s", None)]
DANO = [(0, "s", {}),
        (.06, "x", dict(hz=-.07, hy=-.07, hp=-4, sp=-4, cp=-9, kp=-4, cw=10, kw=8, lx=-.66, ly=1.02, lz=.52, laz=-14, dz=-.18, om=.02)),
        (.18, "s", dict(hz=-.04, hy=-.10, cp=9, kp=-18, cw=2)),
        (.46, "s", None)]
# ---- morte: solta o ar, ajoelha apoiado na pá e tomba para a frente em cima do caixão
MORTE = [(0, "s", {}),
         (.14, "x", dict(hz=-.10, hy=-.05, hp=-8, sp=-6, cp=-12, kp=-10, rx=.92, ry=1.30, rz=.20, lx=-.90, ly=1.10, lz=.20, laz=-50, dz=-.18, ez=.10)),
         (.55, "a", dict(hw=0, sw=0, cw=0, kw=0, hz=-.05, hy=-.46, hp=8, sp=8, cp=14, kp=6, rx=.46, ry=1.02, rz=.72, raz=4, rel=-84, lx=-.82, ly=.62, lz=.36, laz=-30, lel=30, dz=-.44, dp=60, ez=-.40, ep=60)),
         (.80, "s", dict(hy=-.44, cp=20, kp=14, cr=4)),
         (1.25, "a", dict(hy=-.62, hz=.04, hp=66, sp=8, cp=6, kp=-8, kw=26, cr=0, rx=1.02, ry=.34, rz=.86, raz=70, rel=-4, enterra=0, lx=-.94, ly=.16, lz=.90, laz=-20, lel=82, dz=-.62, dp=78, ez=-.58, ep=78)),
         (1.33, "d", dict(hy=-.59, hp=64)),
         (1.45, "s", dict(hy=-.62, hp=67)),
         (1.90, "s", {})]


# ---- seleção: ergue a pá deitada, olha o lírio e finca de novo
def selecao():
    b = dict(BASE, hw=2, cw=2, rx=.56, ry=1.30, rz=.78, raz=-30, rel=4, rr=-18, kp=2, kw=14, cp=6, enterra=0)
    ini, fim = parada(4.0, BASE, .9), parada(4.0, b, .8)
    out = []
    for i, (p, q) in enumerate(zip(ini, fim)):
        t = i / FPS
        u = facilita(np.clip((t - .6) / .6, 0, 1), "s") * (1 - facilita(np.clip((t - 2.8) / .6, 0, 1), "s"))
        out.append({k: p[k] + (q[k] - p[k]) * u for k in p})
        out[-1]["ry"] += .10 * np.sin(np.pi * u) * (1 if u < 1 else 0)
    return out


CONTINUOS = {"idle": (parada, 0.0), "run": (corrida, 5.0), "guarda": (guardando, 2.5), "stun": (tonta, 0.0), "selecao": (selecao, 0.3)}
GOLPES = {"pa_1": PA_1, "pa_2": PA_2, "q_jazigo": JAZIGO, "e_elo": ELO, "ult_vigilia": VIGILIA, "teima": TEIMA, "marcha": MARCHA, "freada": FREIA, "virada": VIRA, "hurt": DANO, "die": MORTE}


def todos():
    C = {}
    for nome in list(CONTINUOS) + list(GOLPES):
        ciclo = nome in CONTINUOS
        ps = CONTINUOS[nome][0]() if ciclo else serie(GOLPES[nome])
        t, o, er = assar(ps, ciclo, CONTINUOS[nome][1] if ciclo else (3.0 if nome in ("freada", "marcha") else 0.0))
        ruim = {k: round(float(x), 3) for k, x in er.items() if (k == "pulso" and x > 85) or (k == "pe" and x > .02) or (k == "mao" and x > .06)}
        print("%-14s %.2fs %s" % (nome, t[-1], ruim or "mãos e pés certos"))
        C[nome] = (t, o)
    return C
