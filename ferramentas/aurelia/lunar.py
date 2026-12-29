"""Skin Guardiã Lunar da Aurelia: armadura de prata, pano azul da noite, crista e lâmina em lua crescente.
Usa o mesmo esqueleto, as mesmas poses e as peças de base da Aurelia; troca os sóis por luas, a maça pela lâmina de lua,
o cabelo e as bolsas saem, e o brilho passa de ouro para luz de lua.
Gerar: python ferramentas/aurelia/gerar.py --lunar. Onde mudar cor: PALETA e TROCA. Peças novas: montar()."""
import colorsys
import numpy as np
import modelo
from malha import v3, unit, loft, tubo, pena, espelhar
from modelo import J, PA, ESCUDO, GEMA, suave, losango, troca_lado

X, Y, Z = v3(1, 0, 0), v3(0, 1, 0), v3(0, 0, 1)
SAI = ("mecha", "bolsa", "tira", "sol_", "fivela_raios", "elmo_crista", "elmo_nervura", "elmo_ponta", "mc_aro", "mc_raios", "mc_braco", "mc_miolo", "es_sol", "es_losango")
SOBE_HALO = .20                                             # a auréola passa por cima da crista

PALETA = {
    "placa": ("bcc1d2", "565c80", "fbf8f0"), "pano": ("26326f", "10163c", "4a5cb0"), "pano_dentro": ("3a2f78", "191540", "6456b4"), "azul": ("1f2f74", "0e1540", "4866bc"),
    "ouro": ("b89f6c", "57466a", "ffeec2"), "ouro_claro": ("cdc6ba", "6b6780", "fffaf0"), "malha": ("1d2348", "0c0f24", "3b4680"), "couro": ("272a48", "10111f", "50567e"), "couro_claro": ("3a3f66", "181a30", "6a719e"),
    "aco": ("26356e", "10183c", "5a74bc"), "gema": ("4fa8ff", "1c3f9c", "e2f6ff"), "pena": ("b9d2ff", "5470c8", "f6faff"), "pena_meio": ("cfe0ff", "6e88d6", "fbfdff"), "pena_raiz": ("e4ecff", "8ea2dc", "ffffff"),
    "luz": ("a9ccff", "6f9cf4", "f4f9ff"), "brasa": ("9cc8ff", "4a7ce6", "f2f9ff"),
}
# cores fixas da pintura normal que são luz de sol, gema verde ou pano branco; o resto do ouro só perde saturação
TROCA = {
    "ffb038": "5c98ff", "ffd676": "cfe2ff", "ffcf5c": "a8d0ff", "fff8d8": "f6fbff", "f0b24a": "7f9cf0", "c98f3e": "6a82d0", "c48a3c": "6076c4", "fffef4": "ffffff", "fffbe6": "ffffff",
    "58e86a": "6cb4ff", "2ee04a": "3c84ff", "0f8a30": "2456c8", "4fe860": "7cc0ff", "d8ffcc": "f0faff",
    "fffcf2": "5468bc", "a79ca6": "121840", "b79c84": "2c2a68",
}


def preparar():
    """Chame antes de importar geometria e glb: eles leem o modelo na importação."""
    base = modelo.montar
    modelo.montar = lambda: montar(base())


def pintar(pintura, G):
    puro = pintura.HEX

    def cor(h):
        if h in TROCA:
            return puro(TROCA[h])
        c = puro(h)
        t, l, s = colorsys.rgb_to_hls(*c)
        return np.array(colorsys.hls_to_rgb(t, l, s * .30)) if .03 < t < .17 and s > .3 and l < .93 else c
    pintura.PALETA.update(PALETA)
    pintura.HEX = cor
    # asas: a normal corta o azul da luz para ela sair dourada
    return pintura.pintar(G, luz_pena=(.55, .74, 1.0))


def lua(nome, c, n, cima, r, larg, esp, peso, mats="ouro_claro", abre=145, passos=11, sup=None):
    """crescente em volta de c, aberto para `cima`. sup(x, y) -> ponto, para deitar a lua numa placa curva."""
    n = unit(n)
    b = unit(np.asarray(cima, float) - n * (np.asarray(cima, float) @ n))
    a = np.cross(b, n)
    an = []
    for g in np.linspace(-abre, abre, passos):
        t = np.radians(g)
        d = a * np.sin(t) - b * np.cos(t)
        q = max(.03, np.cos(np.pi / 2 * abs(g / abre) ** 1.35))
        p = c + d * (r + larg * (1 - q) * .9)               # o lado de fora fica redondo e o de dentro afina
        if sup:
            p = sup(p)
        an.append((p, d * larg * q, n * esp * (.35 + .65 * q), 2))
    return loft(nome, an, n_seg=4, mats=mats, pesos=peso, tampa=(False, False))


def cristal(nome, c, eixo, comp, r, peso, mats="gema"):
    e = unit(eixo)
    a = unit(np.cross(e, Z if abs(e[2]) < .9 else X))
    b = np.cross(e, a)
    return loft(nome, [(c + e * comp * t, a * r * q, b * r * q, 2) for t, q in ((-1, .04), (-.25, 1), (.25, .92), (1, .04))], n_seg=6, mats=mats, pesos=peso, tampa=(False, False))


def montar(P):
    P = [p for p in P if not p.nome.startswith(SAI)]
    for p in P:
        if p.nome.startswith(("braco", "dedo", "polegar", "pescoco")):
            p.M = ["malha" if m == "pele" and p.nome[0] == "b" else "couro" if m == "pele" else m for m in p.M]
        elif p.nome.startswith(("couraca", "busto")):
            p.M = ["azul" if m == "placa" else m for m in p.M]
        elif p.nome.startswith("tab_frente"):
            p.M = ["placa" if m == "pano" else m for m in p.M]
        elif p.nome.startswith("halo"):
            p.V[:, 1] += SOBE_HALO

    def add(p, par=False):
        P.append(p)
        if par:
            P.append(espelhar(p, troca_lado))
    head, chest, hips = {"head": 1}, {"chest": 1}, {"hips": 1}

    # elmo: crescente alto que nasce na têmpora do lado da lâmina e passa por cima, chifre curto do outro lado
    cur = suave([(.112, 1.780, .005), (.180, 1.880, .000), (.205, 2.010, -.010), (.155, 2.135, -.015), (.035, 2.205, -.015), (-.125, 2.185, -.010)], 13)
    larg = np.interp(np.linspace(0, 1, 13), (0, .3, .6, .85, 1), (.046, .066, .056, .030, .002))
    add(tubo("elmo_lua", cur, larg, n_seg=4, achata=(1.0, .42), cima=(0, 0, 1), expo=2, mats="placa", pesos=head))
    cur = suave([(-.120, 1.800, .0), (-.190, 1.880, -.005), (-.215, 2.010, -.010)], 6)
    add(tubo("elmo_chifre", cur, np.linspace(.040, .002, 6), n_seg=4, achata=(1.0, .5), cima=(0, 0, 1), expo=2, mats="placa", pesos=head))
    add(loft("elmo_testa", [(v3(0, y, z), X * w, Z * .022, 2) for y, z, w in ((1.835, .186, .006), (1.885, .172, .060), (1.950, .128, .040), (2.030, .070, .003))], n_seg=4, mats="ouro", pesos=head, tampa=(False, False)))
    add(cristal("elmo_gema", v3(0, 1.890, .196), (0, 1, -.35), .042, .020, head))
    # olhos e fenda acesos
    for s in (-1, 1):
        add(tubo("olho%d" % s, [(s * .030, 1.742, .200), (s * .062, 1.752, .180), (s * .096, 1.768, .150)], (.007, .012, .003), n_seg=4, mats="brasa", pesos=head, cima=(0, 1, 0)))
    add(tubo("olho_fenda", [(0, 1.728, .222), (0, 1.660, .212), (0, 1.590, .190)], (.005, .011, .003), n_seg=4, mats="brasa", pesos=head, cima=(1, 0, 0)))

    # gola aberta em ponta, lua no peito, espigão e lua nos ombros
    add(pena("gola", (.070, 1.520, .020), (.215, 1.690, .030), .070, (-.6, .5, .25), .02, "azul", {"chest": .9, "head": .1}), True)
    add(pena("gola_tras", (.062, 1.520, -.060), (.180, 1.680, -.110), .064, (-.5, .5, .5), .02, "azul", {"chest": .9, "head": .1}), True)
    add(lua("lua_peito", v3(0, 1.415, .158), (0, .1, 1), (.75, .65, 0), .058, .020, .014, chest))
    for l, s, e in (("R", 1, 1.0), ("L", -1, .84)):
        o, w = J["upper_arm." + l], {"ombreira." + l: 1}
        add(loft("ombro_ponta" + l, [(o + v3(x * s, y, 0) * e, Y * h * e, Z * z * e, 2) for x, y, h, z in ((.010, .105, .030, .110), (.120, .112, .036, .125), (.200, .098, .024, .070), (.285, .110, .003, .004))], n_seg=6, mats="placa", pesos=w))
        add(lua("ombro_lua" + l, o + v3(.055 * s, .040, .168) * e, (.30 * s, .20, 1), (s, .5, 0), .042 * e, .015, .012, w))

    # cinto: lua na fivela, corrente e cristal pendurado; lua no tabardo
    add(lua("lua_cinto", v3(.030, 1.085, .160), (.1, 0, 1), (0, 1, 0), .040, .014, .012, hips))
    aba = {"hips": .45, "aba_1": .55}
    add(tubo("corrente", suave([(.115, 1.075, .135), (.070, .985, .190), (-.010, .960, .205), (-.090, .995, .185), (-.130, 1.075, .125)], 13), [.010, .006] * 6 + [.010], n_seg=5, mats="ouro", pesos=aba))
    add(tubo("corrente_fio", [(-.010, .960, .207), (-.012, .915, .214), (-.012, .880, .220)], (.007, .005, .007), n_seg=4, mats="ouro", pesos=aba))
    add(cristal("corrente_cristal", v3(-.012, .825, .228), (0, 1, -.1), .062, .020, aba))
    add(lua("lua_tabardo", v3(.045, .745, .262), (0, .22, 1), (.7, .7, 0), .046, .016, .009, {"aba_1": .45, "aba_2": .55}, "ouro"))

    # lâmina de lua: crescente aberto para longe da mão, cristal aceso no meio
    wm, ce = {"maca": 1}, J["maca"] - Y * PA["centro"]
    add(lua("mc_lua", ce, Z, -Y, .205, .088, .044, wm, "placa", 152, 19))
    add(lua("mc_fio", ce, Z, -Y, .150, .018, .052, wm, "ouro", 100, 11))
    add(loft("mc_garra", [(ce + Y * y, X * w, Z * z, 2) for y, w, z in ((.300, .030, .050), (.190, .078, .060), (.075, .012, .030))], n_seg=4, mats="ouro", pesos=wm))
    add(cristal("mc_cristal", ce - Y * .015, Y, .125, .066, wm, "brasa"))
    for s in (-1, 1):
        add(cristal("mc_lasca%d" % s, ce + v3(s * .075, -.030, 0), (s * .35, -1, 0), .060, .022, wm, "brasa"))

    # escudo: lua em volta da gema, duas pontas no alto e três estrelas
    ew = {"escudo": 1}
    es = lambda x, y, h: J["escudo"] + v3(x, y, ESCUDO["frente"] + h - .085 * (x / ESCUDO["meia_l"]) ** 2 - .050 * (y / ESCUDO["meia_h"]) ** 2)
    deita = lambda p: es(p[0] - J["escudo"][0], p[1] - J["escudo"][1], .022)
    add(lua("es_lua", v3(GEMA[0], GEMA[1], 0), Z, Y, .165, .050, .020, ew, "ouro_claro", 150, 15, deita))
    for s in (-1, 1):
        cur = suave([es(s * .235, .270, .012), es(s * .235, .400, .012), es(s * .185, .520, .012), es(s * .110, .600, .012)], 7)
        add(tubo("es_ponta%d" % s, cur, np.interp(np.linspace(0, 1, 7), (0, .4, 1), (.018, .040, .002)), n_seg=4, achata=(1.0, .5), cima=(0, 0, 1), expo=2, mats="placa", pesos=ew))
    for i, (x, y, t) in enumerate(((0, .330, .055), (0, -.285, .075), (.105, -.215, .034), (-.105, -.215, .034))):
        q = losango("es_estrela%d" % i, es(x, y - t, .008), es(x, y + t, .008), t * .42, Z, .015, "ouro")
        q.W = [ew] * len(q.V)
        add(q)
    return P
