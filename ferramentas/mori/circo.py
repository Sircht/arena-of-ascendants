"""Skin Grand Circus do Mori: mestre de cerimônias de cartola, bigodão, casaca vermelha de cauda, colete creme, bengala de
bola de ouro no lugar da pá, escudo de alvo no lugar do caixão e lanterna de estrelas no cinto.
Mesmos ossos, mesmos clipes e mesmos tempos do normal. Muda só a corrente da capa, que vira cauda da casaca e sai da cintura.
Gerar: python ferramentas/mori/gerar.py --circo. Cores: PALETA (as da linha vêm de ferramentas/grand_circus/linha.py). Peças: montar()."""
import os
import sys
import numpy as np
from scipy import ndimage
sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../grand_circus"))
import linha
import modelo
from linha import mistura, lapidar, listra, estrela4
from malha import Peca, v3, unit, loft, membro, tubo, bulbo, painel, pano, espelhar
from modelo import J, CORRENTES, CAVEIRA, OLHO, CHAMA_LANTERNA, suave, raios, clonar, troca_lado, peso_corrente, base_de, losango

X, Y, Z = v3(1, 0, 0), v3(0, 1, 0), v3(0, 0, 1)
PALETA = dict(linha.PALETA, calca=("8c1018", "3c0610", "c62c2c"), preto=("29242e", "0e0c14", "544a5c"), bota=("1f1a1b", "0b090c", "4e4240"), sola=("1a1412", "0a0808", "3a2e2a"), noite=("1c1a34", "0a0a18", "3c3a62"),
              forro=("3c1746", "180a22", "6c3080"), osso=("cdb58c", "7c5a42", "f2e2bc"), barba=("cfc8be", "857c8a", "f4eee4"), vidro=("ffb040", "e0661a", "ffe890"), prata=("8a8c98", "3e3a4a", "dcdde4"), creme=("d8bd8e", "8e6a4c", "f4e2ba"), alvo=("dcc498", "8e6a4c", "f6e8c6"))
MATS = list(PALETA)
PRIOR = {"caveira": 1.7, "barba": 1.0, "bigode": 1.3, "barriga": 1.0, "casaca": 1.0, "lapela": 1.3, "capa": .85, "cx_disco": 1.15, "cx_": 1.0, "chapeu": 1.35, "lant": 1.7, "pa_orbe": 1.5, "pa_": 1.0, "estrela": 1.6, "relogio": 1.8, "laco": 1.2,
         "coxa": .6, "canela": .6, "quadril": .4, "dedo": .6, "manga": .8, "bota": .8, "colete": 1.2}
# caudas da casaca: saem da cintura, com os mesmos ossos da capa
CAUDAS = {"capa_c": [(0, 1.00, -.42), (0, .80, -.50), (0, .60, -.56), (0, .41, -.62), (0, .22, -.68)],
          "capa_r": [(.44, 1.00, -.20), (.53, .80, -.26), (.59, .60, -.30), (.64, .41, -.34), (.69, .22, -.39)]}
CHAPEU, TOMBA = v3(0, 2.235, .105), 9                       # aba da cartola e quantos graus ela cai para trás: mostra os olhos
DISCO = .60                                                 # raio do escudo


def preparar():
    """Chame antes de importar geometria, glb e animacao."""
    normal = modelo.montar
    CAUDAS["capa_l"] = [(-x, y, z) for x, y, z in CAUDAS["capa_r"]]
    for nome, pts in CAUDAS.items():
        CORRENTES[nome] = ("hips", pts)
        for i, q in enumerate(pts[:-1]):
            b = "%s_%d" % (nome, i + 1)
            modelo.JUNTAS[b] = ("hips" if i == 0 else "%s_%d" % (nome, i), q)
            J[b] = v3(*q)
    modelo.PA.update(centro=.99, meia_l=.15, meia_h=.15, pomo=-.58)
    modelo.ESCUDO.update(meia_l=DISCO, meia_h=DISCO, frente=.16)
    modelo.montar = lambda: montar(normal())


TRONCO = np.array([(.93, .30, .27, .00), (.99, .415, .385, .020), (1.08, .49, .47, .050), (1.20, .53, .525, .075), (1.34, .545, .535, .080), (1.48, .53, .50, .060), (1.62, .49, .43, .030), (1.74, .42, .34, 0), (1.83, .31, .26, -.010), (1.88, .20, .18, 0)])
CASACA = np.array([(.96, .455, .425, .005), (1.08, .525, .505, .035), (1.20, .568, .560, .060), (1.34, .585, .570, .065), (1.48, .582, .535, .045), (1.62, .570, .470, .015), (1.74, .510, .390, -.010), (1.84, .365, .300, -.020), (1.90, .265, .235, -.010)])
ABRE = lambda y: np.interp(y, (.96, 1.20, 1.40, 1.60, 1.75, 1.90), (70, 60, 50, 36, 31, 40))      # meia abertura da casaca, em graus


def casco(t, g, y, folga=0.0):
    """ponto do tronco (ou da casaca) no ângulo g (0 = frente, + = lado da bengala) e na altura y"""
    rx, rz, cz = (np.interp(y, t[:, 0], t[:, k]) for k in (1, 2, 3))
    s, c = np.sin(np.radians(g)), np.cos(np.radians(g))
    return v3(np.sign(s) * abs(s) ** .91 * (rx + folga), y, cz + np.sign(c) * abs(c) ** .91 * (rz + folga))


def _peso(y):
    for a, b, oa, ob in ((1.02, 1.20, "hips", "spine"), (1.28, 1.56, "spine", "chest")):
        if y < a:
            return {oa: 1}
        if y < b:
            k = (y - a) / (b - a)
            return {oa: 1 - k, ob: k}
    return {"chest": 1}


def estrela3d(nome, n, R, r, e, mat="ouro"):
    """estrela de n pontas em relevo, de frente para +Z, com a aresta no meio de cada ponta"""
    p = Peca(nome)
    a = np.pi / 2 + np.pi * np.arange(2 * n) / n
    C = np.stack([np.cos(a), np.sin(a), 0 * a], 1) * np.where(np.arange(2 * n) % 2, r, R)[:, None]
    for lado in (1, -1):
        b = len(p.V)
        p.V += list(C) + [v3(0, 0, e * lado)]
        p.UV += [(x + (0 if lado > 0 else 2.3 * R), y) for x, y, _ in C] + [(0 if lado > 0 else 2.3 * R, 0)]
        for k in range(2 * n):
            q = (b + k, b + (k + 1) % (2 * n), b + 2 * n)
            p.F.append(q if lado > 0 else q[::-1])
            p.M.append(mat)
    p.C, p.W = [0] * len(p.V), [{}] * len(p.V)
    p.liso = 12
    return p.fechar()


def montar(base):
    P = [p for p in base if p.nome.startswith(("dorso_mao", "dedo", "polegar", "bigode", "cx_alca")) or p.nome == "caveira"]
    for p in P:
        if p.nome.startswith(("dorso_mao", "dedo", "polegar")):
            p.M = ["branco"] * len(p.M)
        elif p.nome.startswith("cx_alca"):
            p.M = ["ouro_escuro"] * len(p.M)

    def add(p, par=False, troca=troca_lado):
        P.append(p)
        if par:
            P.append(espelhar(p, troca))
        return p

    def vestir(nome, G, esp, mats, w, fora, par=False, troca=troca_lado):
        """pano com o lado de fora virado para `fora` (direção, ou None = para longe do eixo do corpo)"""
        p = pano(nome, G, esp, mats, w)
        f = p.F[2 * (len(G[0]) // 2)]
        o = p.V[f[0]] * (1, 0, 1) if fora is None else np.array(fora, float)
        if np.cross(p.V[f[1]] - p.V[f[0]], p.V[f[2]] - p.V[f[0]]) @ o < 0:
            n = len(G) - 1
            p = pano(nome, G[::-1], esp, mats, lambda i, j: w(n - i, j))
        return add(p, par, troca)
    hips, chest, head = {"hips": 1}, {"chest": 1}, {"head": 1}
    moldes, dono = {"e8": estrela3d("estrela8", 8, 1, .48, .30), "e6": estrela3d("estrela6", 6, 1, .46, .32), "e5": estrela3d("estrela5", 5, 1, .44, .30)}, {}

    def estrela(tipo, R, t, tam, w, pref=""):
        c = clonar(moldes[tipo], "%sestrela_%d" % (pref, len(P)), R, t, tam, w)
        c.liso = 12
        if tipo in dono:
            c.espelho_de = dono[tipo]
        else:
            del c.espelho_de
            dono[tipo] = c
        add(c)

    def corrente(nome, pts, n, w, r=.013):
        """corrente de ouro: contas que alternam grossura, lidas como elos"""
        cur = suave(pts, n)
        add(tubo(nome, cur, [r * (1.35 if k % 2 else .62) for k in range(n)], n_seg=4, mats="ouro", pesos=w if isinstance(w, dict) else [w(c) for c in cur], cima=(.3, .2, 1)))

    # ------------------------------------------------------------ colete, camisa e laço
    anel = lambda t, ys, f=0.0: [(v3(0, y, np.interp(y, t[:, 0], t[:, 3])), X * (np.interp(y, t[:, 0], t[:, 1]) + f), Z * (np.interp(y, t[:, 0], t[:, 2]) + f), 2.2) for y in ys]
    ys = TRONCO[:, 0]
    add(loft("barriga", anel(TRONCO, ys), n_seg=26, mats="creme", pesos=[_peso(y) for y in ys], fase=np.pi / 2))
    for s in (-1, 1):                                                                       # o colete acaba em dois bicos
        add(painel("colete_bico%d" % s, [(-1, .9), (0, 1), (1, .9), (1, .25), (-.15 * s, -1), (-1, .25)], lambda u, v, h, s=s: casco(TRONCO, s * 14.5 + u * 14, 1.045 + v * .105, .022 + h + (1 - v) * .030), mats=("creme", "ouro"),
                   pesos=hips, moldura=.16, relevo=.008, fundo=.014, pico=.006))
    for y in (1.47, 1.36, 1.25, 1.14):
        add(bulbo("botao%d" % (y * 100), casco(TRONCO, 0, y, .008), (.024, .024, .016), 7, 3, mats="ouro", pesos=_peso(y)))
    m = casco(TRONCO, 0, 1.595, .040)
    for s in (-1, 1):
        add(loft("laco%d" % s, [(m + X * s * x + Y * dy, Y * ry, Z * rz, 3) for x, dy, ry, rz in ((.015, 0, .030, .026), (.075, .006, .066, .044), (.150, .014, .096, .046), (.198, .016, .088, .030), (.206, .016, .060, .008))], n_seg=10, mats="vermelho", pesos=chest))
        q = losango("laco_ponta%d" % s, m + v3(s * .012, -.01, 0), casco(TRONCO, s * 11, 1.43, .020), .050, (0, 0, 1), .018, "vermelho")
        q.W = [chest] * len(q.V)
        add(q)
    add(bulbo("laco_no", m + Z * .012, (.036, .044, .034), 8, 4, mats="vermelho", pesos=chest))
    # relógio preso na corrente que sai da lapela do lado do escudo
    R = casco(TRONCO, -27, 1.30, .045)
    w = lambda c: _peso(c[1])
    corrente("corrente_relogio", [casco(TRONCO, -20, 1.60, .05), casco(TRONCO, -15, 1.50, .04), casco(TRONCO, -18, 1.42, .04), R + Y * .095], 17, w, .012)
    n = unit(R * (1, 0, 1)) * .96 + Y * .28
    B = base_de(n)
    add(loft("relogio", [(R + n * h, B[:, 0] * r, B[:, 1] * r, 2) for h, r in ((-.016, .070), (-.010, .088), (.016, .088), (.022, .076), (.014, .068))], n_seg=14, mats=["ouro_escuro", "ouro", "ouro", "ouro"], pesos=_peso(1.3), tampa=(True, False)))
    add(loft("relogio_face", [(R + n * .012, B[:, 0] * .070, B[:, 1] * .070, 2), (R + n * .016, B[:, 0] * .010, B[:, 1] * .010, 2)], n_seg=14, mats="prata", pesos=_peso(1.3), tampa=(False, True)))
    estrela("e8", base_de(casco(TRONCO, -17, 1.47) * (1, 0, 1)), casco(TRONCO, -17, 1.47, .060), .046, chest)

    # ------------------------------------------------------------ casaca aberta, lapela, gola e dragona
    nu, nv = 25, 11
    ys = np.linspace(.965, 1.895, nv)
    G = np.array([[casco(CASACA, ABRE(y) + (360 - 2 * ABRE(y)) * i / (nu - 1), y) for y in ys] for i in range(nu)])
    wy = lambda i, j: _peso(ys[j])
    vestir("casaca", G, .020, ("vermelho", "forro"), wy, None)
    for k in (0, nu - 1):
        add(tubo("casaca_fio%d" % k, G[k] + Z * .004, [.016] * nv, n_seg=5, mats="ouro", pesos=[wy(0, j) for j in range(nv)], cima=(0, 0, 1)))
    yl = np.linspace(1.14, 1.88, 10)
    larg = np.interp(yl, (1.14, 1.36, 1.60, 1.655, 1.68, 1.76, 1.88), (1.0, 11, 23, 25, 17, 20, 12))
    L = np.array([[casco(CASACA, ABRE(y) - 1 + l * u, y, .018 + .026 * np.sin(np.pi * min(1, u * .9 + .1))) for y, l in zip(yl, larg)] for u in np.linspace(0, 1, 4)])
    wl = lambda i, j: _peso(yl[j])
    vestir("lapela", L, .014, ("vermelho", "vermelho"), wl, None, True)
    add(tubo("lapela_fio", L[-1], [.006] + [.013] * 8 + [.008], n_seg=5, mats="ouro", pesos=[wl(0, j) for j in range(10)], cima=(0, 0, 1)), True)
    nu2, nv2 = 15, 4
    G2 = np.zeros((nu2, nv2, 3))
    for i, a in enumerate(np.linspace(-132, 132, nu2)):
        g, k = np.radians(180 + a), abs(a) / 132
        for j, t in enumerate(np.linspace(0, 1, nv2)):
            r = .250 + .085 * t ** 1.3 + .03 * k * t
            G2[i, j] = v3(np.sin(g) * r, 1.835 + t * (.175 - .05 * k), -.005 + np.cos(g) * r * .92)
    vestir("gola", G2, .016, ("vermelho", "vermelho"), lambda i, j: chest, None)
    add(tubo("gola_fio", G2[:, -1], [.013] * nu2, n_seg=5, mats="ouro", pesos=chest, cima=(0, 1, .1)))
    so, inc = v3(.545, 1.915, -.03), .42
    eixo, sobe = unit(v3(1, -inc, 0)), unit(v3(inc, 1, 0))
    wo = {"chest": .45, "upper_arm.R": .55}
    add(loft("dragona", [(so + sobe * h - eixo * .03, eixo * .165 * q, Z * .170 * q, 2.6) for h, q in ((-.035, .92), (-.030, 1.04), (-.004, 1.06), (.004, .90), (.022, .60), (.030, .10))], n_seg=14, mats=["ouro_escuro", "ouro", "ouro", "vermelho", "ouro"], pesos=wo, tampa=(False, True)), True)
    for k, g in enumerate(np.linspace(-100, 100, 9)):
        a = np.radians(g)
        d = eixo * np.cos(a) * .168 + Z * np.sin(a) * .172
        q = so - eixo * .03 + d - sobe * .02
        add(loft("dragona_franja%d" % k, [(q, X * .024, Z * .024, 2), (q + unit(d) * .018 - Y * .05, X * .026, Z * .026, 2), (q + unit(d) * .016 - Y * .105, X * .006, Z * .006, 2)], n_seg=4, mats="ouro", pesos=wo, tampa=(False, True)), True)
    # caudas: um lado inteiro, do meio das costas até a frente do quadril, com duas pontas; o outro é espelhado
    nu3, nv3 = 15, 9
    an = np.linspace(184, 66, nu3)
    comp = np.interp(an[::-1], (66, 76, 93, 112, 128, 152, 172, 184), (.16, .42, .80, .58, .56, .86, .62, .40))[::-1]
    G3 = np.zeros((nu3, nv3, 3))
    for i, g in enumerate(an):
        d = v3(np.sin(np.radians(g)), 0, np.cos(np.radians(g)))
        for j, t in enumerate(np.linspace(0, 1, nv3)):
            dobra = .030 * np.sin(np.radians(g) * 9) * t
            G3[i, j] = casco(CASACA, g, .995, .004) + d * (.03 * np.sin(t * 2) + .25 * t * comp[i] / .8 + dobra) - Y * comp[i] * t
    lado = np.clip((180 - an) / 62, 0, 1)

    def wc(i, j):
        if j == 0:
            return hips
        o, t = {}, comp[i] * (j / (nv3 - 1)) / .80
        for nome, f in (("capa_c", 1 - lado[i]), ("capa_r", lado[i])):
            for b, x in peso_corrente(nome, min(1, t)).items():
                if x * f > .01:
                    o[b] = x * f
        return o
    troca = lambda b: b.replace("capa_r", "capa_l") if b.startswith("capa_r") else troca_lado(b)
    vestir("capa_cauda", G3, .016, ("vermelho", "forro"), wc, None, True, troca)
    add(tubo("capa_fio", G3[:, -1], [.014] * nu3, n_seg=5, mats="ouro", pesos=[wc(i, nv3 - 1) for i in range(nu3)], cima=(0, .3, 1)), True, troca)
    add(tubo("capa_fio_f", G3[-1], [.014] * nv3, n_seg=5, mats="ouro", pesos=[wc(nu3 - 1, j) for j in range(nv3)], cima=(0, 0, 1)), True, troca)

    # ------------------------------------------------------------ mangas, punhos e luvas
    ua, fa, ha = J["upper_arm.R"], J["forearm.R"], J["hand.R"]
    add(membro("manga", ua + (-.12, .045, 0), fa, [(-.10, .13, .15), (.02, .190, .205), (.18, .220, .228), (.42, .215, .222), (.72, .192, .202), (1.0, .180, .190), (1.10, .160, .170)], n_seg=14, mats="vermelho",
               pesos=[{"chest": .8, "upper_arm.R": .2}, {"chest": .6, "upper_arm.R": .4}, {"chest": .25, "upper_arm.R": .75}, {"upper_arm.R": 1}, {"upper_arm.R": .9, "forearm.R": .1}, {"upper_arm.R": .5, "forearm.R": .5}, {"upper_arm.R": .2, "forearm.R": .8}], expo=2.1), True)
    add(membro("manga_punho", fa, ha, [(-.12, .160, .170), (.10, .182, .192), (.45, .176, .186), (.62, .172, .182), (.625, .198, .208), (.66, .204, .214), (.84, .212, .222), (.845, .222, .232), (.89, .222, .232), (.895, .18, .19), (.70, .10, .11)], n_seg=14,
               mats=["vermelho", "vermelho", "vermelho", "ouro", "ouro", "vermelho", "ouro", "ouro", "ouro", "forro"], pesos=[{"upper_arm.R": .4, "forearm.R": .6}] + [{"forearm.R": 1}] * 10, tampa=(False, False), expo=2.1), True)
    add(membro("luva_punho", fa, ha, [(.74, .10, .11), (.90, .150, .160), (.98, .156, .166), (1.06, .125, .135), (1.04, .07, .08)], n_seg=12, mats="branco", pesos=[{"forearm.R": 1}] * 2 + [{"forearm.R": .6, "hand.R": .4}] * 3, tampa=(False, False), expo=2), True)

    # ------------------------------------------------------------ faixa da cintura, correntes, calça fofa e botas
    add(loft("cinto", anel(TRONCO, (.945, .955, 1.03, 1.04), .012), n_seg=22, mats="noite", pesos=hips, tampa=(False, False), fase=np.pi / 2))
    for s in (-1, 1):
        for k, (g0, g1, cai) in enumerate(((3, 66, .10), (6, 44, .19))):
            corrente("corrente_cinto%d%d" % (s, k), [casco(TRONCO, s * (g0 + (g1 - g0) * t), .985, .035 + .05 * np.sin(np.pi * t)) - Y * cai * np.sin(np.pi * t) for t in (0, .25, .5, .75, 1)], 21, hips, .014)
    wf = {"faixa_1": .5, "faixa_2": .5}
    corrente("corrente_faixa", [(.05, .975, .455), (.055, .86, .475), (.055, .76, .475)], 9, lambda c: {"hips": 1} if c[1] > .95 else peso_corrente("faixa", np.clip((1.02 - c[1]) / .68, 0, 1)), .012)
    estrela("e8", np.eye(3), v3(.055, .715, .480), .070, wf)
    estrela("e8", base_de((.5, .1, 1)), casco(TRONCO, 27, .865, .085), .060, hips)
    estrela("e8", base_de((0, .1, 1)), casco(TRONCO, 0, 1.0, .050), .062, hips)
    q, k, ft = J["thigh.R"], J["shin.R"], J["foot.R"]
    add(loft("quadril", [(v3(0, y, cz), X * rx, Z * rz, 2.3) for y, rx, rz, cz in ((.70, .20, .20, 0), (.79, .36, .29, 0), (.90, .425, .36, .005), (.99, .41, .36, .01))], n_seg=18, mats="calca", pesos=hips))
    add(membro("coxa", q + (0, .03, 0), k, [(0, .205, .225), (.22, .250, .262), (.55, .268, .275), (.85, .252, .262), (1.04, .238, .250), (1.16, .17, .18)], n_seg=14, mats="calca", pesos=[{"hips": .6, "thigh.R": .4}, {"hips": .2, "thigh.R": .8}, {"thigh.R": 1}, {"thigh.R": .8, "shin.R": .2}, {"thigh.R": .5, "shin.R": .5}, {"shin.R": 1}], tampa=(False, False), expo=2.15), True)
    add(membro("canela", k, ft, [(-.22, .17, .18), (-.06, .236, .248), (.12, .242, .254), (.34, .228, .240), (.47, .190, .205), (.50, .170, .185), (.55, .192, .206), (.62, .186, .200), (.63, .15, .16)], n_seg=14, mats="calca", pesos=[{"thigh.R": 1}, {"thigh.R": .55, "shin.R": .45}, {"thigh.R": .25, "shin.R": .75}] + [{"shin.R": 1}] * 6, tampa=(False, False), expo=2.15), True)
    fw, bx = {"foot.R": 1}, ft[0] + .010
    add(membro("bota_cano", k, ft, [(.50, .13, .14), (.56, .168, .184), (.70, .166, .184), (.90, .176, .196), (1.05, .165, .185)], n_seg=14, mats="bota", pesos=[{"shin.R": 1}] * 3 + [{"shin.R": .6, "foot.R": .4}, fw], expo=2.2), True)
    an = [(v3(bx, y0 + h / 2, ft[2] + z), X * rx, Y * h / 2, e) for z, rx, h, y0, e in ((-.215, .10, .13, .05, 2.5), (-.190, .155, .20, .04, 2.6), (-.06, .182, .26, .03, 2.6), (.06, .186, .235, .03, 2.5), (.15, .196, .185, .03, 2.4), (.25, .212, .205, .03, 2.3), (.34, .200, .185, .03, 2.3), (.395, .140, .115, .035, 2.2), (.410, .05, .05, .06, 2))]
    add(loft("bota", an, n_seg=14, mats="bota", pesos=fw, fase=np.pi / 14), True)
    add(loft("bota_sola", [(v3(bx, .025, ft[2] + z), X * rx, Y * .025, 4) for z, rx in ((-.225, .12), (-.200, .175), (.05, .195), (.25, .226), (.36, .205), (.420, .11))], n_seg=8, mats="sola", pesos=fw, fase=np.pi / 8), True)
    add(loft("bota_tira", [(v3(bx, .030 + h / 2, ft[2] + z), X * r, Y * h / 2, 2.6) for z, r, h in ((.205, .185, .17), (.206, .220, .212), (.285, .222, .206), (.286, .19, .17))], n_seg=14, mats="sola", pesos=fw, tampa=(False, False), fase=np.pi / 14), True)
    c0, e1, e2 = v3(bx, .246, ft[2] + .246), X, unit(v3(0, -.10, 1))
    for s, (a, b) in enumerate((((-1, -1), (1, -1)), ((1, -1), (1, 1)), ((1, 1), (-1, 1)), ((-1, 1), (-1, -1)))):
        add(tubo("bota_fivela%d" % s, [c0 + e1 * a[0] * .078 + e2 * a[1] * .050, c0 + e1 * b[0] * .078 + e2 * b[1] * .050], (.015, .015), n_seg=4, mats="ouro", pesos=fw, cima=(0, 1, .1)), True)

    # ------------------------------------------------------------ cabeça: pescoço, barba curta e cartola
    add(loft("pescoco", [(v3(0, y, z), X * r, Z * r, 2) for y, r, z in ((1.78, .17, .02), (1.88, .15, .06), (1.96, .13, .09))], n_seg=12, mats="branco", pesos=[chest, {"chest": .5, "head": .5}, head]))
    add(loft("barba_gota", [(v3(0, y, z), X * rx, unit(v3(0, .35, 1)) * rz, 2.1) for y, z, rx, rz in ((1.985, .215, .190, .085), (1.91, .285, .240, .135), (1.83, .350, .228, .150), (1.765, .395, .180, .128), (1.71, .425, .110, .085), (1.675, .440, .030, .025))], n_seg=18, mats="barba", pesos=head))
    for i, (x, r) in enumerate(((.10, .056), (.19, .050))):
        cur = suave([(x * .9, 1.94, .30), (x * 1.20, 1.84, .38), (x * 1.05, 1.75, .445), (x * .70, 1.66 + .05 * i, .475)], 7)
        add(tubo("barba_mecha%d" % i, cur, raios((r * .6, r, r * .85, .005), 7), n_seg=6, achata=(1, .8), mats="barba", pesos=head), True)
    u = v3(0, np.cos(np.radians(TOMBA)), -np.sin(np.radians(TOMBA)))
    fr = np.cross(X, u)
    aro = lambda lst: [(CHAPEU + u * h, X * r, fr * r, 2) for h, r in lst]
    p = loft("chapeu_aba", aro(((.030, .21), (.020, .30), (.014, .395), (.012, .420), (-.014, .420), (-.016, .395), (-.010, .28), (-.004, .17))), n_seg=22, mats=["preto", "preto", "ouro", "ouro", "ouro", "preto", "preto"], pesos=head, tampa=(False, False), fase=np.pi / 2)
    d = p.V - CHAPEU
    p.V = p.V + u * (.115 * (d[:, 0] / .42) ** 2 - .030 * ((d @ fr) / .42) ** 2)[:, None]                       # aba enrolada dos lados
    add(p)
    add(loft("chapeu", aro(((-.01, .225), (.014, .240), (.040, .246), (.042, .238), (.125, .242), (.127, .252), (.150, .254), (.152, .243), (.30, .258), (.430, .280), (.432, .294), (.462, .298), (.464, .282), (.448, .272))), n_seg=22,
             mats=["ouro", "ouro", "ouro", "vermelho", "ouro", "ouro", "ouro", "preto", "preto", "ouro", "ouro", "ouro", "preto"], pesos=head, tampa=(False, True), fase=np.pi / 2))
    B = np.stack([X, u, fr], 1)
    estrela("e8", B, CHAPEU + u * .280 + fr * .268, .068, head)
    estrela("e8", B, CHAPEU + u * .445 + fr * .302, .085, head)

    # ------------------------------------------------------------ lanterna de estrelas no cinto
    lw = {"lanterna_1": 1}
    lx, lz = CHAMA_LANTERNA[0], CHAMA_LANTERNA[2]
    anl = lambda nome, lst, mt, t=(True, True): add(loft(nome, [(v3(lx, y, lz), X * r, Z * r, 2) for y, r in lst], n_seg=12, mats=mt, pesos=lw, tampa=t))
    add(tubo("lant_gancho", [(lx, .985, lz - .06), (lx, 1.010, lz - .01), (lx, .990, lz + .018), (lx, .965, lz)], (.016, .016, .016, .013), n_seg=5, mats="ouro", pesos=hips, cima=(1, 0, 0)))
    add(tubo("lant_argola", [v3(lx + np.cos(a) * .034, .945 + np.sin(a) * .034, lz) for a in np.linspace(0, 2 * np.pi, 9)], [.010] * 9, n_seg=5, mats="ouro", pesos=lw, cima=(0, 0, 1)))
    anl("lant_topo", ((.925, .014), (.910, .036), (.896, .036), (.892, .060), (.872, .108), (.858, .128), (.850, .148), (.834, .148), (.832, .10)), "ouro")
    anl("lant_vidro", ((.840, .116), (.745, .126), (.646, .116)), "vidro", (False, False))
    anl("lant_base", ((.652, .09), (.652, .136), (.638, .146), (.620, .140), (.604, .098), (.584, .052), (.570, .058), (.552, .036), (.515, .004)), "ouro")
    for i in range(6):
        a = np.radians(60 * i + 30)
        add(tubo("lant_haste%d" % i, [v3(lx + np.cos(a) * r, y, lz + np.sin(a) * r) for y, r in ((.845, .122), (.745, .132), (.642, .122))], (.013, .010, .013), n_seg=4, mats="ouro", pesos=lw, cima=(1, 0, .2)))

    # ------------------------------------------------------------ bengala: bola de ouro em cima, estrela embaixo (-Y é a ponta que bate)
    g, pw = J["pa"], {"pa": 1}
    vara = lambda nome, lst, mt, n=10: add(loft("pa_" + nome, [(g - Y * s, X * r, Z * r, 2) for s, r in lst], n_seg=n, mats=mt, pesos=pw))
    p = bulbo("pa_orbe", g + Y * .465, (.120, .120, .120), 10, 7, mats="ouro", pesos=pw)
    p.liso = 20
    add(p)
    vara("gola", ((-.365, .030), (-.362, .072), (-.335, .076), (-.325, .050), (-.300, .048), (-.290, .064), (-.262, .064), (-.250, .046), (-.160, .042), (-.155, .052), (-.135, .052), (-.130, .036)), "ouro")
    vara("haste", ((-.14, .036), (.20, .034), (.76, .030)), "preto", 8)
    vara("ponteira", ((.735, .030), (.738, .044), (.760, .046), (.775, .038), (.870, .036), (.876, .050), (.900, .050), (.915, .030)), "ouro")
    estrela("e6", np.eye(3), g - Y * .99, .165, pw, "pa_")
    estrela("e6", base_de(X), g - Y * .99, .130, pw, "pa_")

    # ------------------------------------------------------------ escudo de alvo: disco abaulado, aro cravejado, estrela no meio
    e0, ew = J["escudo"], {"escudo": 1}
    D = DISCO
    add(loft("cx_disco", [(e0 + Z * z, X * r, Y * r, 2) for z, r in ((.045, .535), (.030, D - .03), (.050, D), (.085, D), (.105, D - .025), (.104, .530), (.092, .522), (.112, .42), (.132, .30), (.145, .188), (.146, .180), (.168, .176), (.176, .155), (.168, .140), (.172, .06))], n_seg=32,
             mats=["noite"] + ["ouro"] * 5 + ["alvo"] * 3 + ["ouro"] * 5, pesos=ew))
    estrela("e5", np.eye(3), e0 + Z * .172, .125, ew, "cx_")
    molde = bulbo("cx_cravo", e0 + v3(0, D - .045, .104), (.022, .022, .014), 6, 2, mats="ouro", pesos=ew)
    P.append(molde)
    for i in range(1, 10):
        a = 2 * np.pi * i / 10
        M = np.array([[np.cos(a), -np.sin(a), 0], [np.sin(a), np.cos(a), 0], [0, 0, 1]])
        P.append(clonar(molde, "cx_cravo%d" % i, M, e0 - M @ e0, 1.0, ew))
    return P


def vinha(a, b, passo=.11, alto=.020, fio=.0045):
    """bordado de ouro: ramo que ondula ao longo de a, com uma folha em cada volta. b = distância até o meio. 1 no fio, 0 fora"""
    o = b - alto * np.sin(a * 2 * np.pi / passo)
    m = np.clip((fio - np.abs(o)) / .003 + .5, 0, 1)
    c = (a / passo * 2 - .5)
    k = np.round(c)
    fx, fy = (c - k) * passo / 2, b + alto * .55 * np.where(k % 2 == 0, 1, -1)
    q = fx * .8 + fy * .6, -fx * .6 + fy * .8
    return np.maximum(m, np.clip((1 - np.hypot(q[0] / .017, q[1] / .0075)) * 4, 0, 1))


def pintar(G):
    from geometria import TAM
    from pintura_base import HEX, Ruido, rasterizar, risco
    B, ID, PC = rasterizar(G, MATS)
    m = ID >= 0
    P, N = B[m][:, :3].astype(float), B[m][:, 3:6].astype(float)
    N = N / np.maximum(1e-6, np.linalg.norm(N, axis=1))[:, None]
    ao, bo, uvm, id_ = B[m][:, 6], np.clip(B[m][:, 7], -1, 1), B[m][:, 8:10].astype(float), ID[m]
    nomes = G["nomes"][PC[m]].astype(str)
    eh = lambda *n: np.isin(id_, [MATS.index(x) for x in n])
    peca = lambda *n: np.any([np.char.startswith(nomes, x) for x in n], axis=0)
    r1, r2 = Ruido(23), Ruido(41)
    larga = r1(P, 5.0) * .6 + r1(P, 11.0) * .4 - .5
    pinc = r2(P * np.array([1, .35, 1]), 44.0) - .5
    cor, emi = np.zeros((len(P), 3)), np.zeros((len(P), 3))

    def sombrear(s, nome):
        base, esc, luz = (np.tile(HEX(h), (s.sum(), 1)) for h in PALETA[nome])
        v = .54 + .28 * N[s][:, 1] + .08 * N[s][:, 2] + .22 * larga[s] + .11 * pinc[s] + .75 * (ao[s] - .80)
        c = np.where((v < .5)[:, None], mistura(esc, base, v * 2), mistura(base, luz, (v - .5) * 1.5))
        c = mistura(c, luz, np.clip(bo[s] * 1.1 - .16 + pinc[s] * .30, 0, .35 if nome in ("osso", "barba") else .7))
        return mistura(c, esc, np.clip(-bo[s] * 1.1, 0, .5))
    for k, nome in enumerate(MATS):
        s = id_ == k
        if s.any():
            cor[s] = sombrear(s, nome)

    def trocar(s, nome, quanto):
        cor[s] = mistura(cor[s], sombrear(s, nome), quanto)
    x, y, z = P.T
    ang = np.degrees(np.arctan2(x, z))

    # colete: camisa em cima, calça embaixo, risco do meio e bordado
    s = peca("barriga")
    trocar(s, "branco", np.clip(((y[s] - 1.50) * .55 - np.abs(x[s])) / .004, 0, 1))
    trocar(s, "calca", np.clip((.985 - y[s]) / .006, 0, 1))
    col = np.clip((1.52 - y[s]) * 12, 0, 1) * (z[s] > 0)
    cor[s] *= (1 - .5 * np.clip((.0035 - np.abs(x[s] - .034)) / .002, 0, 1) * col)[:, None]
    a = np.abs(ang[s]) * .0092
    bord = np.maximum.reduce([vinha(y[s], a - .095), vinha(y[s] + .05, a - .215, .15, .034), vinha(a, y[s] - 1.10, .13, .020)])
    trocar(s, "ouro", bord * col * .80)

    # pano em movimento: dobras largas na casaca, nas mangas, na calça e nas caudas
    for nome, f, forca in (("capa", 46, .42), ("manga", 30, .30), ("coxa", 26, .40), ("canela", 34, .46), ("casaca", 17, .22)):
        s = peca(nome) & eh("vermelho", "calca", "forro")
        d = np.sin((uvm[s][:, 0] + uvm[s][:, 1] * (.9 if nome in ("coxa", "canela", "manga") else .12)) * f + larga[s] * 7)
        cor[s] = mistura(cor[s], HEX("3a0610"), np.clip(d - .10, 0, 1) * forca)
        cor[s] = mistura(cor[s], HEX("ee4a36"), np.clip(-d - .45, 0, 1) * forca * .8)
    # casaca: costura no meio das costas e bordados de ouro
    s = peca("casaca") & eh("vermelho")
    costas = z[s] < 0
    cor[s] *= (1 - .55 * np.clip((.004 - np.abs(x[s])) / .002, 0, 1) * costas)[:, None]
    bord = np.maximum(vinha(y[s], np.abs(x[s]) - .20, .17, .030) * costas * (y[s] < 1.80), vinha(ang[s] * .0095, y[s] - 1.015, .13, .018))
    trocar(s, "ouro", bord * .92)
    s = peca("lapela") & eh("vermelho") & ~peca("lapela_fio")
    trocar(s, "ouro", vinha(y[s], np.abs(ang[s]) * .0085 - (ABRE(y[s]) + np.interp(y[s], (1.14, 1.36, 1.60, 1.76, 1.88), (0, 5, 12, 10, 6))) * .0085, .12, .018) * .9)
    s = peca("capa_cauda") & eh("vermelho")
    u0, u1 = uvm[s][:, 0].min(), uvm[s][:, 0].max()
    for f in (.20, .80):
        trocar(s, "ouro", vinha(uvm[s][:, 1], uvm[s][:, 0] - u0 - (u1 - u0) * f, .15, .028) * .9)
    s = peca("manga_punho") & eh("vermelho")
    t = uvm[s][:, 1] / uvm[s][:, 1].max()
    eixo = (J["hand.R"] - J["forearm.R"])
    t = ((P[s] * np.sign(x[s])[:, None] ** np.array([1, 0, 0]) - J["forearm.R"]) @ eixo) / (eixo @ eixo)
    trocar(s, "ouro", vinha(uvm[s][:, 0], (t - .75) * np.linalg.norm(eixo), .11, .018) * .92)

    # escudo de alvo: cinco faixas, emendas das tábuas
    e0 = J["escudo"]
    s = eh("alvo")
    r, a = np.hypot(x[s] - e0[0], y[s] - e0[1]) + larga[s] * .003, np.arctan2(y[s] - e0[1], x[s] - e0[0])
    lim = np.array([.18, .262, .348, .435, .54])
    faixa = np.searchsorted(lim, r)
    dist = np.min(np.abs(r[:, None] - lim), 1)
    trocar(s, "vermelho", (faixa % 2 == 0).astype(float))
    gomo = (a / (2 * np.pi) * 14 + faixa * .37) % 1
    em = np.minimum(np.minimum(gomo, 1 - gomo) * 2 * np.pi * r / 14, dist)
    cor[s] *= (1 - .50 * np.clip((.0055 - em) / .003, 0, 1))[:, None]
    cor[s] *= (1 + .12 * (np.sin(np.floor(a / (2 * np.pi) * 14 + faixa * .37) * 12.9 + faixa * 4.1)))[:, None]

    # cartola: losangos vermelhos com fio de ouro, faixa bordada, estrela no tampo (é o que a câmera mais vê)
    s = peca("chapeu") & ~peca("chapeu_aba")
    t = np.radians(TOMBA)
    d = P[s] - CHAPEU
    alt, fz = d @ v3(0, np.cos(t), -np.sin(t)), d @ v3(0, np.sin(t), np.cos(t))
    a = np.degrees(np.arctan2(d[:, 0], fz))
    preto = eh("preto")[s]
    lo = np.abs((a + 30) % 60 - 30) * .0046 / .088 + np.abs(alt - .292) / .125
    lo = np.where(np.abs(a) < 29, 9, lo)
    lado = preto & (alt < .44) & (np.hypot(d[:, 0], fz) > .235)
    trocar(s, "ouro", np.clip((1.10 - lo) * 14, 0, 1) * lado)
    trocar(s, "vermelho", np.clip((.97 - lo) * 14, 0, 1) * lado)
    topo = preto & ~lado
    raio, g = np.hypot(d[:, 0], fz), np.arctan2(d[:, 0], fz)
    ponta = np.abs(((g / (2 * np.pi) * 8) % 1) - .5) * 2
    forma = .085 + .135 * ponta ** 1.6
    trocar(s, "vermelho", np.clip((raio - .235) / .004, 0, 1) * topo)
    trocar(s, "ouro", np.clip((forma - raio) / .004, 0, 1) * topo)
    fx = eh("vermelho")[s] & (alt < .14)
    trocar(s, "ouro", vinha(a * .0042, alt - .083, .10, .016) * fx * .95)
    s = peca("chapeu_aba") & eh("preto")
    cor[s] = mistura(cor[s], HEX("6a3a30"), np.clip(larga[s] * 1.6, 0, .3))

    # relógio: mostrador de prata com ponteiros
    s = peca("relogio_face")
    q = uvm[s]
    cen = P[s].mean(0)
    d = P[s] - cen
    rr, gg = np.linalg.norm(d, axis=1), np.arctan2(d[:, 1], d[:, 0])
    cor[s] = mistura(cor[s], HEX("2a2630"), ((np.abs(((gg / (2 * np.pi) * 12) % 1) - .5) > .40) & (rr > .047) & (rr < .062)) * .85)
    cor[s] = mistura(cor[s], HEX("2a2630"), ((risco(d[:, 0], d[:, 1], [(0, .042), (0, 0), (.026, -.014)])[0] < .005)) * .95)

    # barba e bigode em fios
    s = eh("barba")
    fio = np.sin(uvm[s][:, 0] * 140 + larga[s] * 8) * .55 + np.sin(uvm[s][:, 0] * 67 + 1 + larga[s] * 4) * .45
    cor[s] = mistura(cor[s], HEX("8a7f8c"), np.clip(fio - .22, 0, 1) * .65)
    cor[s] = mistura(cor[s], HEX("fbf6ee"), np.clip(-fio - .30, 0, 1) * .60)

    # lapidado: cada pedaço do pano e do metal pega um tom
    for mat, passo, forca in (("vermelho", .085, .16), ("calca", .095, .17), ("creme", .080, .09), ("branco", .050, .09), ("bota", .070, .24), ("preto", .075, .20), ("ouro", .040, .15), ("ouro_escuro", .04, .12), ("forro", .08, .18), ("alvo", .07, .07), ("osso", .06, .07)):
        lapidar(cor, eh(mat), P, passo, forca)
    s = eh("ouro", "ouro_escuro")
    fx = np.exp(-((N[s][:, 1] - .32 - larga[s] * .7) / .22) ** 2)
    cor[s] = mistura(cor[s], HEX("fff0b0"), fx * .36)
    cor[s] = mistura(cor[s], HEX("7c4420"), np.clip(-N[s][:, 1] - .12 + larga[s] * .6, 0, .5))
    s = eh("vermelho", "calca", "ouro", "bota", "preto")
    cor[s] = mistura(cor[s], HEX("5030d0"), np.clip(-N[s][:, 1] * .9 - .15 + larga[s] * .5, 0, 1) * .22)

    # caveira: órbita acesa com a estrela de quatro pontas dentro
    s = nomes == "caveira"
    q = P[s] - CAVEIRA
    qx, qy, fr = q[:, 0], q[:, 1], np.clip(q[:, 2] / .04, 0, 1)
    ax = np.abs(qx)
    ex, ey = ax - OLHO[0], qy + .018
    d = np.hypot(ex / .066, (ey + .10 * ex) / .066)
    cor[s] = mistura(cor[s], HEX("8a5c3c"), np.exp(-((d - 1.12) / .16) ** 2) * fr * .6)
    k = np.clip((1.06 - d) * 9, 0, 1) * fr
    fundo = mistura(np.tile(HEX("6a2a08"), (len(d), 1)), HEX("ff9a1c"), np.clip(1.06 - d, 0, 1) * 1.6)
    e = np.maximum(estrela4(ex, ey, .074, .55), np.clip((.016 - np.hypot(ex, ey)) * 120, 0, 1))
    fundo = mistura(mistura(fundo, HEX("ffdc70"), np.exp(-(d / .55) ** 2)), HEX("fffbe6"), e)
    cor[s] = mistura(cor[s], fundo, k)
    emi[s] = fundo * (k * (.45 + .55 * e))[:, None]
    d = np.maximum(ax / .019 - .1, 0) + np.abs(qy + .092) / .030 + np.where(qy > -.092, ax / .03, 0)
    cor[s] = mistura(cor[s], HEX("3a1f18"), np.clip((1.05 - d) * 5, 0, 1) * fr)
    cor[s] = mistura(cor[s], HEX("9a7458"), np.clip((-qy - .09) / .10, 0, 1) * .5)

    # vidro da lanterna: luz por dentro e uma estrela escura em cada janela, com o miolo aceso
    s = eh("vidro")
    a = np.arctan2(x[s] - CHAMA_LANTERNA[0], z[s] - CHAMA_LANTERNA[2])
    a = ((a + np.pi / 6) % (np.pi / 3) - np.pi / 6) * .122
    h = y[s] - .745
    c = mistura(np.tile(HEX("fff0b0"), (s.sum(), 1)), HEX("f08a1e"), np.hypot(a / .07, h / .10) * 1.05 - .15)
    e1, e2 = estrela4(a, h * .72, .064, .62), estrela4(a, h * .72, .040, .62)
    c = mistura(mistura(c, HEX("a85c14"), e1), HEX("fffbe0"), e2)
    cor[s], emi[s] = c, c * (.85 - .45 * (e1 - e2).clip(0, 1))[:, None]
    # banho quente da lanterna e dos olhos em volta
    sem = eh("vidro")
    for c0, rai, fo in ((CHAMA_LANTERNA + (0, 0, .02), .42, .70), (OLHO * (1, 1, 1) + Z * .05, .16, .45), (OLHO * (-1, 1, 1) + Z * .05, .16, .45)):
        v = c0 - P
        d = np.linalg.norm(v, axis=1)
        k = np.clip(1 - d / rai, 0, 1) ** 1.6 * np.clip((N * v).sum(1) / np.maximum(d, 1e-6) * .7 + .35, 0, 1) * fo * ~sem
        cor = mistura(cor, HEX("ffa844"), k * (.55 - .25 * cor.mean(1)))
        emi += HEX("ff8c2c") * (k * .22)[:, None]

    # o sol da arena bate de cima e lava a cor: segura o que é claro
    for nomes_, peso in (("branco creme alvo barba", .80), ("ouro", .84), ("osso", .90), ("vermelho calca", .92)):
        s = eh(*nomes_.split())
        cor[s] *= (1 - (1 - peso) * (.45 + .55 * np.clip(N[s][:, 1], 0, 1)))[:, None]
    img, im2 = np.zeros((TAM, TAM, 3), np.float32), np.zeros((TAM, TAM, 3), np.float32)
    img[m], im2[m] = np.clip(cor, 0, 1), np.clip(emi, 0, 1)
    ij = ndimage.distance_transform_edt(~m, return_distances=False, return_indices=True)
    img, im2 = img[ij[0], ij[1]], im2[ij[0], ij[1]]
    return (img * 255).astype(np.uint8), (im2 * 255).astype(np.uint8)
