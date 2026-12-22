"""BOREAS - UV e textura pintada a mao (por codigo): cor chapada, sombra fria nas dobras,
luz de cima e arestas claras, sem ruido fino. Cores tiradas da paleta do sheet.
Onde mudar: PALETA (cores) e as funcoes t_<tinta> (desenho de cada peca)."""
import math

import numpy as np
from PIL import Image, ImageFilter

TAM = 2048
MARGEM = 5


def hexa(h):
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float) / 255


PALETA = {k: hexa(v) for k, v in dict(
    noite="1d2f63", azul="2f5cb4", azul_claro="86b4ea", gelo="bfe3fb", branco="e4e6f0", cinza="a6abbd",
    prata="b9c2d6", prata_esc="6d7896", lilas="6f7fc0", couro="28345f", pele="f3cdb9", pele_som="d99c94",
    cabelo="8fbdf0", cabelo_luz="d3ebff", cabelo_som="4f7fcf", pelo="eceaf2", pelo_som="a9b0d2", olho="4c63c9",
    calca="2a3769", luva="26315c", sola="1b2244", cristal="4fb4f5", cristal_luz="d8f6ff", cristal_som="2468cf").items()}
C = PALETA


def rampa(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, m):
    m = np.asarray(m)[..., None]
    return a * (1 - m) + b * m


def cheio(d, c):
    return np.broadcast_to(c, d["u"].shape + (3,)).copy()


def faixa(x, c, l, s=.012):
    """1 dentro de |x - c| < l, borda macia s."""
    return 1 - rampa(np.abs(x - c), l - s, l + s)


def floco(x, y, r, gros=.085):
    """Floco de neve do sheet: 6 bracos, galhos e pontas em losango. x, y centrados, r raio."""
    d = np.hypot(x, y) / r
    a = np.arctan2(x, y)
    a = np.abs((a + math.pi / 6) % (math.pi / 3) - math.pi / 6)
    px, py = d * np.sin(a), d * np.cos(a)
    m = rampa(gros * 1.25 - px, 0, .03) * (py < .86)
    for c, l in ((.42, .26), (.66, .20)):          # galhos a 45 graus
        q = np.abs((py - c) - px)
        m = np.maximum(m, rampa(gros * 1.1 - q, 0, .03) * (px < l) * (py > c - .05))
    m = np.maximum(m, rampa(.13 - (np.abs(py - .88) * .75 + px), 0, .03))
    m = np.maximum(m, rampa(.22 - d, 0, .03))
    return np.clip(m, 0, 1)


def losango(x, y, rx, ry, s=.06):
    return rampa(1 - (np.abs(x) / rx + np.abs(y) / ry), 0, s)


def onda(d, fx=3.0, fy=2.0, f=0.0):
    """Pincelada larga e mansa, pelo espaco 3D para nao aparecer emenda de UV."""
    P = d["P"]
    return (np.sin(P[..., 0] * 11 * fx + P[..., 2] * 7 + f) * np.sin(P[..., 2] * 9 * fy + P[..., 1] * 8 * fx + f * 2) + 1) / 2


# ------------------------------------------------------------------ tintas
def t_colete(d):
    P, x, z = d["P"], np.abs(d["P"][..., 0]), d["P"][..., 2]
    fr = P[..., 1] < .02
    c = cheio(d, C["azul"] * .85)
    c = mix(c, C["branco"], fr * (1 - rampa(x, .058, .066)))
    c = mix(c, C["noite"], fr * faixa(x, .070, .009, .004))
    v = np.abs(x - (z - 1.18) * .30)
    c = mix(c, C["cinza"], fr * faixa(v, 0, .005, .003) * (z > 1.18) * (x < .06))
    return c


def t_gola(d):
    c = cheio(d, C["noite"])
    return mix(c, C["prata"], faixa(d["v"], .46, .05, .02))


def t_cinto(d):
    c = cheio(d, C["noite"])
    return mix(c, C["prata"], np.maximum(faixa(d["v"], .24, .055), faixa(d["v"], .77, .055)))


def t_faixa(d):
    c = cheio(d, C["branco"])
    return mix(c, C["cinza"], faixa(d["v"], .5, .05) * .8)


def t_bolsa(d):
    P = d["P"]
    n = np.array([-.622, -.783, 0])
    l = np.array([.783, -.622, 0])
    q = P - np.array([-.150, -.196, .905])
    c = cheio(d, C["couro"] * 1.15)
    f = floco((q * l).sum(-1), q[..., 2], .042, .10) * ((q * n).sum(-1) > .0)
    return mix(c, C["branco"], f)


def t_bolsa_aba(d):
    c = cheio(d, C["couro"] * 1.3)
    return mix(c, C["prata"], faixa(d["v"], .22, .05))


def t_couro(d):
    return cheio(d, C["couro"])


def _barra(d, base, larg_m=.040, lados=True, cor=None):
    """Barra e beiradas claras do tecido, em metros de verdade."""
    p = d["peca"]
    e = (1 - d["v"]) * p.alt
    m = 1 - rampa(e, larg_m - .003, larg_m + .003)
    if lados:
        l = np.minimum(d["u"], 1 - d["u"]) * p.larg * (.45 + .55 * d["v"])
        m = np.maximum(m, 1 - rampa(l, larg_m * .42 - .003, larg_m * .42 + .003))
    c = mix(base, C["branco"] if cor is None else cor, m)
    return mix(c, C["prata_esc"], faixa(e, larg_m + .004, .004, .003) * .55)


def _pregas(d, base, forca=.16, n=1):
    s = np.abs(np.sin(d["u"] * math.pi * n))
    k = 1 - forca * (1 - s) * rampa(d["v"], .05, .7)
    return base * k[..., None]


def t_costas(d):
    c = mix(C["azul"] * .88, C["azul"] * 1.18, d["v"])
    x = (d["u"] - .5) * d["peca"].larg * (.42 + .58 * d["v"])
    y = (d["v"] - .74) * d["peca"].alt
    # vinco central pintado
    c = c * (1 - .22 * faixa(x, 0, .006, .006) * (d["v"] < .5))[..., None]
    # floco grande subindo da barra, como no sheet
    f = np.maximum(floco(x, -(y + .01), .205, .075) * (y < .16), losango(x, y + .19, .030, .085))
    f = np.maximum(f, faixa(x, 0, .012, .004) * (y > -.15) * (y < .30))
    c = mix(c, mix(C["gelo"], C["branco"], rampa(y, -.2, .1)), f)
    return _barra(d, c, .046)


def t_branco_barra(d):
    c = mix(C["branco"], C["branco"] * np.array([.90, .93, 1.0]), d["v"])
    c = _pregas(d, c, .12)
    e = (1 - d["v"]) * d["peca"].alt
    return mix(c, C["azul_claro"], faixa(e, .040, .010, .003))


def t_azul_painel(d):
    return _pregas(d, mix(C["azul"] * .80, C["azul"] * 1.12, d["v"]), .22)


def t_azul_claro(d):
    c = _pregas(d, mix(C["azul"], C["azul_claro"], rampa(d["v"], .1, 1)), .16)
    x, y = (d["u"] - .5) * d["peca"].larg, (d["v"] - .80) * d["peca"].alt
    return mix(c, C["branco"], np.maximum(losango(x, y, .022, .036), faixa(x, 0, .004, .002) * (np.abs(y) < .07)))


def t_tabardo(d):
    x, v = (d["u"] - .5) * 2, d["v"]
    c = cheio(d, C["branco"])
    c = mix(c, C["azul"], faixa(np.abs(x), .72, .045, .02))
    for y0 in (.17, .42, .67, .87):
        k = 1.15 if y0 == .67 else .85
        c = mix(c, C["prata_esc"], losango(x, v - y0, .50 * k, .115 * k))
        c = mix(c, C["branco"], losango(x, v - y0, .38 * k, .086 * k))
        c = mix(c, C["azul_claro"], losango(x, v - y0, .24 * k, .055 * k))
    return c


def t_forro(d):
    return mix(C["lilas"] * .62, C["lilas"] * .95, d["v"])


def t_capa(d):
    P = d["P"]
    c = mix(C["azul"] * .80, C["azul"] * 1.10, rampa(d["v"], .1, .9))
    # floco nas costas e um em cada ombro, projetados no plano de cada um
    tras = P[..., 1] > .10
    c = mix(c, C["branco"], floco(P[..., 0], P[..., 2] - 1.285, .110, .085) * tras)
    for s in (1, -1):
        az = math.radians(76)
        t = np.array([math.cos(az) * s, math.sin(az), 0])
        q = P - np.array([.36 * s, -.06, 1.365])
        c = mix(c, C["branco"], floco((q * t).sum(-1), q[..., 2] * 1.25, .078, .09) * (P[..., 0] * s > .2))
    # costura pintada separando o bico das costas
    az = np.degrees(np.arctan2(P[..., 0], -P[..., 1])) % 360
    c = c * (1 - .20 * faixa(np.abs(az - 180), 41, 1.3, 1.0))[..., None]
    return _barra(d, c, .036, True)


def _tufo(d, raiz, meio, ponta):
    v, u = d["v"], d["u"]
    c = mix(mix(raiz, meio, rampa(v, .0, .40)), ponta, rampa(v, .45, .95))
    # nervura clara no dorso e sombra por baixo: u 0..0.4 = dorso da folha
    c = mix(c, ponta, faixa(u, .25, .055, .05) * rampa(v, .15, .5) * .8)
    return c * (1 - .16 * rampa(u, .55, .72))[..., None]


def t_pele(d):
    return _tufo(d, C["pelo_som"] * .92, C["pelo"] * .93, C["pelo"])


def t_pele_base(d):
    # tufos grandes pintados no rolo, sem fio individual
    v, u = d["v"] * 15, d["u"]
    onda_ = np.abs((v + np.sin(u * 12.6) * .35) % 1 - .5) * 2
    c = mix(C["pelo_som"], C["pelo"], rampa(d["N"][..., 2], -.5, .55))
    return mix(c, C["pelo_som"], (1 - rampa(onda_, .0, .30)) * .55)


def t_cabelo(d):
    k = (int(d["peca"].ilha[-1]) % 3 - 1) * .035
    return np.clip(_tufo(d, C["cabelo_som"], C["cabelo"], C["cabelo_luz"] * .96) + k, 0, 1)


def t_cabelo_base(d):
    return cheio(d, C["cabelo_som"] * .85)


def t_manga(d):
    v = d["v"]
    c = mix(C["branco"] * .92, C["branco"], v)
    # dobras largas perto do cotovelo e do punho
    for q, f in ((.45, .5), (.58, 2.1), (.80, 3.6)):
        x = v - q - .035 * np.sin(d["u"] * 2 * math.pi * 2 + f)
        c = mix(c, C["cinza"] * np.array([.93, .97, 1.1]), faixa(x, 0, .016, .016) * .62)
    return c


def t_punho(d):
    c = cheio(d, C["branco"])
    return mix(c, C["azul"], faixa(d["v"], .28, .045, .02))


def t_luva(d):
    return cheio(d, C["luva"])


def t_luva_mao(d):
    return mix(C["luva"], C["luva"] * 1.35, rampa(d["v"], .3, .9))


def t_luva_dedo(d):
    c = mix(C["luva"] * 1.45, C["luva"] * 1.1, d["v"])
    return c * (1 - .22 * (faixa(d["v"], .38, .03, .03) + faixa(d["v"], .68, .03, .03)))[..., None]


def t_calca(d):
    z = d["P"][..., 2]
    c = cheio(d, C["calca"])
    c = mix(c, C["noite"] * .8, 1 - rampa(z, .50, .54))
    return mix(c, C["lilas"] * .8, faixa(z, .33, .012, .006) * .7)


def _placa(d, fio=.06):
    c = mix(C["branco"], C["prata"], d["v"])
    return mix(c, C["prata_esc"], np.maximum(faixa(d["v"], .14, fio * .5), faixa(d["v"], .86, fio * .5)) * .8)


def t_joelheira(d):
    c = _placa(d)
    f = np.abs((d["u"] - .5 + .5) % 1 - .5)
    return mix(c, C["prata_esc"], faixa(np.abs(d["v"] - .5) - f * 1.2, 0, .035, .02) * .6)


def t_caneleira(d):
    return _placa(d)


def t_bota(d):
    y, z = d["P"][..., 1], d["P"][..., 2]
    c = cheio(d, C["noite"])
    c = mix(c, C["branco"], rampa(-y, .015, .020) * (z > .034))
    c = mix(c, C["prata_esc"], np.maximum(faixa(y, -.072, .006, .003), faixa(y, -.130, .006, .003)) * (z > .034))
    return mix(c, C["noite"] * 1.2, rampa(-y, .182, .188))


def t_sola(d):
    return cheio(d, C["sola"])


def t_orelha(d):
    return cheio(d, C["pele"] * .95)


def t_rosto(d):
    P = d["P"]
    x, z, fr = np.abs(P[..., 0]), P[..., 2], P[..., 1] < -.02
    c = cheio(d, C["pele"])
    c = mix(c, C["pele_som"], (1 - rampa(z, 1.615, 1.655)) * .75)                     # pescoco na sombra
    c = mix(c, C["pele_som"], rampa(x, .070, .104) * .45)                             # lateral
    c = mix(c, C["pele_som"], fr * rampa(z, 1.785, 1.80) * .55)                       # sombra da franja
    c = mix(c, np.array([.98, .72, .68]), fr * np.exp(-((x - .055) / .018) ** 2 - ((z - 1.712) / .012) ** 2) * .40)
    c = mix(c, C["pele_som"], fr * np.exp(-((x - .015) / .006) ** 2 - ((z - 1.722) / .022) ** 2) * .40)   # nariz
    c = mix(c, C["pele_som"] * .92, fr * np.exp(-(x / .011) ** 2 - ((z - 1.703) / .0035) ** 2) * .7)
    # olhos amendoados
    ex, ez = (x - .040), z - 1.752 - (x - .040) * .16
    abre = .0150 * np.sqrt(np.clip(1 - (ex / .024) ** 2, 0, 1))
    branco = fr * rampa(abre - np.abs(ez), -.0008, .0008) * (np.abs(ex) < .023)
    c = mix(c, C["branco"], branco)
    iris = rampa(1 - np.hypot(ex + .001, ez * .80) / .0128, -.05, .10) * branco
    c = mix(c, mix(C["olho"] * .62, C["olho"] * 1.35, 1 - rampa(ez, -.010, .008)), iris)
    c = mix(c, C["noite"] * .5, rampa(1 - np.hypot(ex + .001, ez) / .0056, -.1, .15) * branco)
    c = mix(c, np.ones(3), rampa(1 - np.hypot(ex + .0045, ez - .0045) / .0032, -.1, .2) * branco)
    cil = fr * faixa(ez - abre - .0008, 0, .0026, .0012) * (np.abs(ex) < .0255)
    c = mix(c, C["noite"] * .55, cil)
    c = mix(c, C["pele_som"] * .8, fr * faixa(ez + abre + .001, 0, .0012, .001) * (np.abs(ex) < .018) * .8)
    # sobrancelha
    sz = z - 1.7765 - (x - .040) * .22
    c = mix(c, C["cabelo_som"] * .85, fr * faixa(sz, 0, .0036, .0015) * (np.abs(x - .042) < .025))
    # boca
    bz = z - 1.6805 + x * x * 2.2 * -1
    c = mix(c, np.array([.62, .33, .36]), fr * faixa(bz, 0, .0018, .0012) * (x < .021))
    c = mix(c, C["pele_som"], fr * np.exp(-(x / .014) ** 2 - ((z - 1.6725) / .0035) ** 2) * .55)
    return c


def t_prata(d):
    c = mix(C["prata"] * 1.06, C["prata"] * .80, d["v"])
    return mix(c, C["prata_esc"], rampa(.5 - .5 * d["N"][..., 2], .55, .95) * .5)


def t_prata_haste(d):
    s = d["u"]
    c = mix(C["prata"], C["prata_esc"], rampa(np.abs(s - .5) * 2, .35, .9) * .7)
    return mix(c, np.ones(3), faixa(s, .30, .05, .04) * .5)


def t_azul_metal(d):
    return mix(C["azul"], C["noite"], d["v"])


def t_couro_cabo(d):
    """Couro trancado em losango: poucas voltas, grandes."""
    a = (d["v"] * 7 + d["u"]) % 1
    b = (d["v"] * 7 - d["u"]) % 1
    c = cheio(d, C["azul"] * .72)
    return mix(c, C["noite"], np.maximum(faixa(a, .5, .07, .04), faixa(b, .5, .07, .04)))


def t_gelo(d):
    """Cristal: cada faceta um tom, raiz funda e ponta quase branca."""
    v, u, n = d["v"], d["u"], 6
    fac = np.floor(u * n)
    tom = np.array([.10, .62, .30, .80, .20, .52])[(fac % 6).astype(int)]
    c = mix(C["cristal_som"], C["cristal"], np.clip(tom * .9 + v * .45, 0, 1))
    c = mix(c, C["cristal_luz"], np.clip(rampa(v, .45, 1.05) * .55 + (tom > .7) * .25, 0, 1))
    borda = np.minimum(u * n % 1, 1 - u * n % 1)
    return mix(c, C["cristal_luz"], (1 - rampa(borda, .02, .10)) * .75)


# ------------------------------------------------------------------ atlas
def empacotar(pecas):
    """Uma ilha por nome; prateleiras. Devolve {ilha: (x, y, w, h, girada)} em pixels."""
    tam = {}
    for p in pecas:
        if p.nome.endswith("_borda"):
            continue
        w, h = p.larg * p.dens, p.alt * p.dens
        a, b = tam.get(p.ilha, (0, 0))
        tam[p.ilha] = (max(a, w), max(b, h))

    def tenta(k):
        itens = []
        for n, (w, h) in tam.items():
            w, h = max(12, int(w * k)), max(12, int(h * k))
            itens.append((n, h, w, True) if h > w else (n, w, h, False))
        itens.sort(key=lambda q: (-q[2], -q[1]))
        x = y = MARGEM
        alt = 0
        out = {}
        for n, w, h, g in itens:
            if x + w + MARGEM > TAM:
                x, y, alt = MARGEM, y + alt + 2 * MARGEM, 0
            if w + 2 * MARGEM > TAM or y + h + MARGEM > TAM:
                return None
            out[n] = (x, y, w, h, g)
            x += w + 2 * MARGEM
            alt = max(alt, h)
        return out
    lo, hi, melhor = 50.0, 3000.0, None
    for _ in range(18):
        k = (lo + hi) / 2
        r = tenta(k)
        if r:
            lo, melhor = k, r
        else:
            hi = k
    print("UV: densidade %.0f px/m, %d ilhas" % (lo, len(melhor)))
    return melhor


def uv_px(p, ilhas, uv):
    x, y, w, h, g = ilhas[p.ilha]
    u, v = uv
    u = .5 + (u - .5) * float(np.interp(v, *p.linhas))
    return (x + v * w, y + u * h) if g else (x + u * w, y + v * h)


def pintar(pecas, ilhas, nor, ao, destino):
    """nor[i], ao[i] = normal e oclusao por vertice da peca i."""
    img = np.zeros((TAM, TAM, 3), np.float32)
    feito = np.zeros((TAM, TAM), bool)
    vistos = set()
    for ip, p in enumerate(pecas):
        if p.nome.endswith("_borda") or p.ilha in vistos:
            continue
        vistos.add(p.ilha)
        x0, y0, w, h, g = ilhas[p.ilha]
        x1, y1 = x0 + w, y0 + h
        X0, Y0 = x0 - MARGEM, y0 - MARGEM
        W, H = w + 2 * MARGEM, h + 2 * MARGEM
        buf = np.full((H, W, 9), np.nan, np.float32)
        for F, UV in zip(p.F, p.UV):
            q = [uv_px(p, ilhas, t) for t in UV]
            for tri in ((0, 1, 2), (0, 2, 3)) if len(F) == 4 else ((0, 1, 2),):
                a, b, c = (np.array(q[t]) - (X0, Y0) for t in tri)
                det = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
                if abs(det) < 1e-9:
                    continue
                lx, ly = np.floor(np.minimum(np.minimum(a, b), c)).astype(int) - 1
                hx, hy = np.ceil(np.maximum(np.maximum(a, b), c)).astype(int) + 1
                lx, ly, hx, hy = max(lx, 0), max(ly, 0), min(hx, W), min(hy, H)
                yy, xx = np.mgrid[ly:hy, lx:hx] + .5
                w1 = ((xx - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (yy - a[1])) / det
                w2 = ((b[0] - a[0]) * (yy - a[1]) - (xx - a[0]) * (b[1] - a[1])) / det
                w0 = 1 - w1 - w2
                m = (w0 > -.02) & (w1 > -.02) & (w2 > -.02)
                if not m.any():
                    continue
                dados = np.stack([np.r_[p.P0[F[t]], nor[ip][F[t]], ao[ip][F[t]], UV[t]] for t in tri])
                val = np.stack([w0, w1, w2], -1) @ dados
                buf[ly:hy, lx:hx][m] = val[m]
        ok = ~np.isnan(buf[..., 0])
        b = np.nan_to_num(buf)
        N = b[..., 3:6] / np.maximum(1e-6, np.linalg.norm(b[..., 3:6], axis=-1, keepdims=True))
        d = dict(P=b[..., :3], N=N, u=np.clip(b[..., 7], 0, 1), v=np.clip(b[..., 8], 0, 1), peca=p)
        c = np.clip(globals()["t_" + p.tinta](d), 0, 1)
        if p.material == 0:
            tufo = p.tinta in ("pele", "cabelo")
            rosto = p.tinta == "rosto"
            o = np.ones_like(d["u"]) if tufo else np.clip(b[..., 6], 0, 1)
            # sombra fria: multiplica puxando para o azul-violeta
            som = np.array([.50, .55, .80]) if not rosto else np.array([.93, .80, .84])
            c = c * mix(som, np.ones(3), rampa(o, .15, .92))
            if not tufo:
                luz = N[..., 2] * .5 + .5
                c = c * (.90 + .16 * luz)[..., None]
            if not rosto and not tufo:
                c = c * (.965 + .07 * onda(d))[..., None]      # pincelada larga
        img[Y0:Y0 + H, X0:X0 + W][ok] = c[ok]
        feito[Y0:Y0 + H, X0:X0 + W] |= ok
    # sangria: espalha a cor da ilha para a margem nao vazar no mipmap
    for _ in range(MARGEM + 3):
        falta = ~feito
        soma = np.zeros_like(img)
        n = np.zeros((TAM, TAM), np.float32)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            f = np.roll(feito, (dy, dx), (0, 1))
            soma += np.roll(img, (dy, dx), (0, 1)) * f[..., None]
            n += f
        g = falta & (n > 0)
        img[g] = soma[g] / n[g][:, None]
        feito |= g
    img[~feito] = C["azul"]
    im = Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8))
    im = im.filter(ImageFilter.UnsharpMask(1.2, 40, 2))
    im.save(destino)
    return im
