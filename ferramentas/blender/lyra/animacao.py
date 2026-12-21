"""Animações da Lyra. Poses-chave escritas à mão + IK exata + tecido simulado, tudo a 30 q/s.

Referencial: frente = -Y, cima = +Z, metros. O arco fica SEMPRE rígido na mão .R; a mão .L segue o
ponto de encaixe quando `pega` = 1, então flecha, corda e dedos nunca se separam.
Tempo: poses fortes, antecipação curta, disparo em 1 quadro e pose de saída segurada.
Cada tempo de impacto daqui está em data/herois_3d.json -> arc -> golpes.
"""
import numpy as np
import bpy
from mathutils import Matrix
import esqueleto as es

FPS = 30
V = lambda *a: np.array(a, float)
norm = lambda v: np.asarray(v, float) / max(np.linalg.norm(v), 1e-9)
R0 = {}          # orientação de repouso (3x3) de cada osso, lida do rig
P0 = {b[0]: b[2] for b in es.OSSOS}
PONTA = {b[0]: b[3] for b in es.OSSOS}
PAI = {b[0]: b[1] for b in es.OSSOS}
CORDA_SOLTA, CORDA_CHEIA = es.CORDA0, es.CORDA0 + V(0, -.300, 0)
MAO_R0 = np.column_stack([V(0, -1, 0), V(1, 0, 0), V(0, 0, -1)])    # polegar, dedos, palma no repouso
MAO_L0 = np.column_stack([V(0, -1, 0), V(-1, 0, 0), V(0, 0, -1)])
PINCA = V(.034, .112, .030)      # onde a corda encosta nos dedos .L (polegar, dedos, palma)


def rot(eixo, g):
    a, (x, y, z) = np.radians(g), norm(eixo)
    K = np.array([[0, -z, y], [z, 0, -x], [-y, x, 0]])
    return np.eye(3) + np.sin(a) * K + (1 - np.cos(a)) * K @ K


def eul(e):
    """(giro, inclinação para frente, tombo para +X) em graus."""
    return rot((0, 0, 1), e[0]) @ rot((1, 0, 0), e[1]) @ rot((0, 1, 0), e[2])


def menor(a, b):
    a, b = norm(a), norm(b)
    v, c = np.cross(a, b), a @ b
    if c > 1 - 1e-9:
        return np.eye(3)
    if c < -1 + 1e-6:
        return rot(np.cross(a, V(1, .3, .2)), 180)
    K = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
    return np.eye(3) + K + K @ K / (1 + c)


def quat(M):
    return np.array(Matrix(M.tolist()).to_quaternion())


def slerp(a, b, t):
    qa, qb = Matrix(a.tolist()).to_quaternion(), Matrix(b.tolist()).to_quaternion()
    if qa.dot(qb) < 0:
        qb.negate()
    return np.array(qa.slerp(qb, t).to_matrix())


def quadro(y, z):
    """Base (X, Y, Z) com Y na direção pedida e Z o mais perto possível da pedida."""
    y = norm(y)
    z = norm(np.asarray(z, float) - (np.asarray(z, float) @ y) * y)
    return np.column_stack([np.cross(y, z), y, z])


def mira(giro=0, sobe=0, tomba=38):
    """Quadro do arco apontado: tomba = arco inclinado para a direita dela, lê melhor a 60 graus."""
    R = rot((0, 0, 1), giro) @ rot((1, 0, 0), -sobe)
    y, z = R @ V(0, -1, 0), R @ V(0, 0, 1)
    return quadro(y, rot(y, tomba) @ z)


def mao(dedos, polegar):
    d = norm(dedos)
    p = norm(np.asarray(polegar, float) - (np.asarray(polegar, float) @ d) * d)
    return np.column_stack([p, d, np.cross(p, d)])          # .L: palma = polegar x dedos


# ------------------------------------------------------------------ poses
PARADO = dict(
    h=V(0, 0, -.012), hr=V(-8, 2, 0), ch=V(-4, 3, 0), hd=V(4, 0, 0),
    ag=V(.365, -.075, .735), af=quadro((.86, -.10, -.62), (-.06, -1, .16)), puxa=0., pega=0., fl=0.,
    ml=V(-.268, -.030, .765), mf=mao((-.10, -.12, -1), (.30, -1, 0)), curl=.40,
    pr=V(.112, -.030, .105), pl=V(-.118, .050, .105), gr=V(10, 0), gl=V(-26, 0),
    cr=V(.55, .8, .1), cl=V(-.75, .75, .1), vento=V(0, 0, 0), rel=0.)


def pose(base=None, **k):
    p = dict(base or PARADO)
    p.update({a: (np.asarray(b, float) if isinstance(b, (tuple, list)) else b) for a, b in k.items()})
    return p


# mira: ombro .R na frente, linha da flecha passa ao lado do peito, arco grande e inclinado
MIRA = pose(h=(0, .015, -.050), hr=(-44, 4, 0), ch=(-68, 4, -3), hd=(-6, 3, -4), ag=(-.150, -.480, 1.060), af=mira(), pega=1., fl=1.,
            pr=(.060, -.170, .105), pl=(-.095, .180, .108), gr=(-8, 0), gl=(-62, 4), cr=(.5, .3, -1), cl=(-.25, 1, .35), curl=1.)
ENCAIXE = pose(MIRA, puxa=.06, h=(0, .0, -.035), ch=(-52, 6, 0), ag=(-.140, -.430, .985), af=mira(4, -12, 44))
CHEIA = pose(MIRA, puxa=1., h=(0, .025, -.062))
SOLTA = pose(CHEIA, puxa=0., pega=0., fl=0., h=(0, -.005, -.050), ch=(-74, 1, -4), ag=(-.150, -.492, 1.066), af=mira(0, 4, 46),
             ml=(-.300, .190, 1.110), mf=mao((-.35, -.55, .45), (.2, .3, 1)), curl=.15)
SAIDA = pose(SOLTA, h=(0, .010, -.045), ch=(-66, 2, -3), af=mira(0, -4, 42), ag=(-.140, -.478, 1.045), ml=(-.310, .150, 1.020),
             mf=mao((-.35, -.75, .15), (.2, .2, 1)), curl=.3)


def ease(t, e):
    return {"l": t, "e": t * t * (3 - 2 * t), "r": 1 - (1 - t) ** 3, "a": t ** 2.4, "x": 1 - (1 - t) ** 5, "h": 0. if t < 1 else 1.}[e]


def entre(a, b, t):
    o = {}
    for k in a:
        if k in ("af", "mf"):
            o[k] = slerp(a[k], b[k], t)
        elif k == "fl":
            o[k] = a[k] if t < 1 else b[k]
        else:
            o[k] = a[k] * (1 - t) + b[k] * t
    return o


def chaves(ks):
    def f(q):
        if q <= ks[0][0]:
            return dict(ks[0][1])
        for (q0, a, e), (q1, b, _) in zip(ks[:-1], ks[1:]):
            if q0 <= q <= q1:
                return entre(a, b, ease((q - q0) / (q1 - q0), e))
        return dict(ks[-1][1])
    return f


# ------------------------------------------------------------------ passadas
def passada(T, base, frente, tras, apoio, altura, quica, corpo, quadril=.62, giro=9, balanco=None):
    """Pernas em ciclo: pé de apoio anda para trás em velocidade constante, sem escorregar."""
    def f(q):
        p = dict(base)
        u = (q / T) % 1
        w = 2 * np.pi * u
        for lado, s, fase in (("r", 1, 0.), ("l", -1, .5)):
            k = (u + fase) % 1
            if k < apoio:
                a = k / apoio
                y, z = -frente + (frente + tras) * a, 0.
                ponta = -10 * (1 - a) ** 2 + 48 * max(0, a - .55) / .45
                z = .055 * max(0, a - .55) / .45
            else:
                a = (k - apoio) / (1 - apoio)
                y = tras - (frente + tras) * (a * a * (3 - 2 * a))
                z = altura * np.sin(np.pi * a) ** .85 + .055 * (1 - a) ** 2
                ponta = 48 * (1 - a) ** 1.5 - 10 * a
            p["p" + lado] = V(s * quadril * .1, y, .105 + z)
            p["g" + lado] = V(s * 4, ponta)
        # sobe no voo, desce no contato
        p["h"] = base["h"] + V(0, 0, quica * np.sin(2 * w - 2 * np.pi * apoio * .9))
        c = np.cos(w)
        p["hr"] = base["hr"] + V(-giro * c, 0, 2.5 * np.sin(w))
        p["ch"] = base["ch"] + V(giro * 1.3 * c * corpo, 0, -1.5 * np.sin(w) * corpo)
        if balanco:
            balanco(p, c, w)
        return p
    return f


def bracos_corrida(amp):
    def f(p, c, w):
        # braço oposto à perna; o arco fica firme do lado de fora, balança pouco
        p["ag"] = p["ag"] + V(0, amp * .45 * c, .012 * np.sin(2 * w))
        p["ml"] = p["ml"] + V(.03 * max(0, -c * -1), amp * -c * -1 * -1, amp * .45 * abs(c))
        d = norm(V(.12, -.55 - .55 * c * -1 * -1, -.75 + .5 * c))
        p["mf"] = mao(d, (.35, -.3, 1))
    return f


CORRE = pose(h=(0, -.010, -.050), hr=(0, 13, 0), ch=(0, 19, 0), hd=(0, 6, 0), ag=(.375, .010, .800), af=quadro((.86, .12, -.62), (-.04, -1, .05)),
             ml=(-.225, -.060, .900), curl=.9, cr=(.55, 1, .1), cl=(-.45, 1, .05), vento=(0, 11, 1.5))
ANDA = pose(h=(0, 0, -.022), hr=(0, 4, 0), ch=(0, 5, 0), hd=(0, 1, 0), ml=(-.250, -.030, .790), curl=.5, vento=(0, 3, 0))
ANDA_MIRA = pose(CHEIA, puxa=.88, h=(0, 0, -.045), hr=(-24, 7, 0), ch=(-66, 7, -3), vento=(0, 8, 1))


# ------------------------------------------------------------------ clipes
def clipes():
    P = PARADO
    C = {}

    def respira(q):
        w = 2 * np.pi * q / 72
        s, s2 = np.sin(w), np.sin(w - .7)
        return pose(P, h=P["h"] + V(.006 * np.sin(w), 0, .006 * s), ch=P["ch"] + V(1.2 * np.sin(w), -1.6 * s, 0), hd=P["hd"] + V(-1.5 * np.sin(w), 1.4 * s2, 1.2 * np.sin(w)),
                    ag=P["ag"] + V(.002, 0, .008 * s2), ml=P["ml"] + V(-.004 * s, 0, .008 * s2), vento=V(1.0 * np.sin(w), .8 + .8 * s2, 0))
    C["idle"] = (72, True, respira)
    C["run"] = (13, True, passada(13, CORRE, .235, .255, .36, .185, .020, 1, balanco=bracos_corrida(.165)))
    C["walk"] = (26, True, passada(26, ANDA, .150, .160, .56, .075, .008, 1, giro=6, balanco=bracos_corrida(.075)))
    C["andar_mirando"] = (13, True, passada(13, ANDA_MIRA, .215, .235, .36, .150, .010, .12, giro=5))

    # carga: puxa em 1,0 s (carga_max do balance) em dois tempos, segura firme, alivia e recomeça aos 4 s
    tensa = pose(CHEIA, ch=(-70, 5, -3), h=(0, .028, -.068))
    C["charge"] = (120, True, chaves([(0, ENCAIXE, "x"), (7, pose(MIRA, puxa=.62), "e"), (29, pose(CHEIA, puxa=.97), "r"), (31, tensa, "e"), (70, CHEIA, "e"),
                                      (106, tensa, "e"), (120, ENCAIXE, "e")]))
    # toque: sai no quadro 4
    C["attack"] = (15, False, chaves([(0, pose(MIRA, puxa=.45), "r"), (3, pose(CHEIA, puxa=.86), "l"), (4, SOLTA, "r"), (7, SAIDA, "e"), (10, SAIDA, "e"), (15, pose(ENCAIXE, fl=0., pega=0., ml=(-.23, .02, .86), puxa=0., mf=mao((-.1, -.7, -.5), (.2, 0, 1)), curl=.5), "e")]))
    forte = pose(SOLTA, h=(0, .055, -.070), hr=(-48, -3, 0), ch=(-80, -7, -5), hd=(-6, -2, -4), ag=(-.150, -.455, 1.125), af=mira(0, 15, 50), ml=(-.310, .225, 1.150),
                 pl=(-.095, .215, .108))
    forte2 = pose(forte, h=(0, .040, -.062), ch=(-74, -3, -4), af=mira(0, 5, 46), ag=(-.148, -.462, 1.085), ml=(-.320, .190, 1.050))
    C["attack_carregado"] = (18, False, chaves([(0, CHEIA, "l"), (3, tensa, "l"), (4, forte, "r"), (8, forte2, "e"), (12, SAIDA, "e"), (18, P, "e")]))
    # Q: antecipa afundando, solta no quadro 5 com o corpo inteiro na linha do tiro e segura a pose
    q0 = pose(CHEIA, h=(0, .060, -.120), ch=(-72, 0, -6), pr=(.045, -.230, .105), pl=(-.110, .235, .112), ag=(-.150, -.425, 1.030))
    q1 = pose(SOLTA, h=(0, -.070, -.135), hr=(-56, 10, 0), ch=(-84, 13, 2), hd=(-6, 8, -4), ag=(-.140, -.555, 1.010), af=mira(0, -3, 62), ml=(-.300, .260, 1.090),
              mf=mao((-.1, .75, .25), (.1, -.2, 1)), pr=(.045, -.255, .105), pl=(-.110, .290, .135), gl=(-66, 30), curl=0.)
    q2 = pose(q1, h=(0, -.050, -.120), af=mira(0, -8, 56), ml=(-.310, .235, 1.030))
    C["q_perfurante"] = (20, False, chaves([(0, CHEIA, "r"), (4, q0, "l"), (5, q1, "l"), (10, q2, "e"), (13, q2, "e"), (20, P, "e")]))
    # E: recolhe a semente no quadril, agacha e arremessa rente ao chão (quadro 6)
    e0 = pose(P, h=(0, .03, -.110), hr=(-30, 8, 0), ch=(-46, 14, 0), hd=(4, 14, 0), ml=(-.300, .200, .800), mf=mao((-.2, .5, -.8), (.4, .6, .3)), curl=1.,
              ag=(.300, -.200, .840), af=quadro((.7, -.6, -.45), (-.35, -.75, .5)), pr=(.100, -.170, .105), pl=(-.125, .150, .110), cl=(-.8, .6, .4))
    e1 = pose(e0, h=(0, -.075, -.215), hr=(18, 22, 0), ch=(38, 34, 4), hd=(6, 20, 0), ml=(-.045, -.445, .700), mf=mao((.15, -1, -.35), (.9, .2, .1)), curl=.0,
              ag=(.420, .100, .800), af=quadro((.8, .3, -.5), (.25, -.7, .45)), pr=(.110, -.215, .105), pl=(-.120, .235, .135), gl=(-20, 36), cl=(-1, .1, .2), cr=(.6, .9, .1))
    C["trap"] = (18, False, chaves([(0, P, "r"), (3, e0, "a"), (6, e1, "l"), (10, pose(e1, h=(0, -.070, -.200), ml=(-.055, -.430, .690)), "e"), (18, P, "e")]))
    # R: mergulha, sobe mirando o céu, solta no 13 e segura olhando a chuva cair (dano entra em 0,70 s = quadro 21)
    sobe = lambda g, t=30: mira(-4, g, t)
    r0 = pose(ENCAIXE, h=(0, .02, -.155), hr=(-40, 14, 0), ch=(-56, 24, 0), hd=(-6, 16, 0), ag=(-.170, -.500, .880), af=mira(0, -30, 46), puxa=.1)
    r1 = pose(CHEIA, h=(0, .030, -.030), hr=(-44, -8, 0), ch=(-66, -20, -8), hd=(-10, -30, -6), ag=(-.240, -.355, 1.420), af=sobe(60), cr=(.8, -.2, -.6), cl=(-.6, .8, -.45),
              pr=(.075, -.150, .105), pl=(-.105, .195, .115), gl=(-62, 8))
    r2 = pose(r1, puxa=0., pega=0., fl=0., h=(0, .015, .010), ch=(-70, -24, -8), ag=(-.235, -.350, 1.470), af=sobe(68, 38), ml=(-.300, .210, .930), mf=mao((-.5, .2, -.75), (.1, -.8, .3)),
              curl=0., gl=(-62, 22), pl=(-.105, .195, .130))
    C["ult"] = (30, False, chaves([(0, ENCAIXE, "r"), (4, r0, "r"), (9, r1, "l"), (12, pose(r1, h=(0, .034, -.040)), "l"), (13, r2, "r"), (16, pose(r2, h=(0, .02, -.005)), "l"),
                                   (21, pose(r2, h=(0, .02, -.010), af=sobe(62, 36)), "e"), (30, P, "e")]))

    # SHIFT: solta a flecha saltando e dá o mortal para trás encolhida (0,2 s em partida)
    def mortal(q):
        t = q / 12
        g = -360 * (t * t * (3 - 2 * t))
        enc = np.sin(np.pi * np.clip(t, 0, 1)) ** .7
        p = pose(SOLTA, rel=1., af=mira(0, 0, 30))
        p["hr"] = V(-20 * (1 - t), g + 10 * enc, 0)
        p["ch"] = V(-50 * (1 - t) ** 2, g + 46 * enc, 0)
        p["hd"] = V(0, g + 62 * enc, 0)
        eixo = V(0, 0, .22)                                    # gira em torno da cintura, não do quadril
        alt = .32 * np.sin(np.pi * t) - .10 * t
        p["h"] = V(0, 0, alt) + eixo - rot((1, 0, 0), g) @ eixo
        for l, s in (("r", 1), ("l", -1)):
            p["p" + l] = V(s * .095, -.02 - .20 * enc + .1 * (s < 0) * (1 - enc), .13 + .26 * enc + .085 * t)
            p["g" + l] = V(s * 6, 40 * enc)
        p["ag"] = V(.05 + .27 * min(1, t * 2.2), -.44 + .26 * min(1, t * 2.2), 1.04 - .22 * min(1, t * 2))
        p["af"] = slerp(mira(0, 4, 40), quadro((.75, -.45, -.5), (-.1, -.9, .5)), min(1, t * 2.4))
        p["ml"] = V(-.27, .16 - .24 * enc, 1.03 - .25 * enc)
        p["mf"] = mao((-.1, -.8, -.4), (.4, 0, 1))
        p["curl"], p["cr"] = .6, V(.9, .6, 0)
        return p
    C["dash"] = (12, False, mortal)
    a0 = pose(P, h=(0, .02, -.190), hr=(-24, 20, 0), ch=(-34, 26, 0), hd=(0, 8, 0), ag=(.330, -.220, .800), af=quadro((.75, -.45, -.5), (-.1, -.9, .5)),
              ml=(-.285, -.02, .690), mf=mao((-.2, -.5, -.8), (.5, -.5, 0)), pr=(.115, -.170, .105), pl=(-.130, .180, .120), gl=(-30, 16), vento=(0, -6, 0))
    a1 = pose(a0, h=(0, .05, -.215), ch=(-38, 30, 0))
    C["land"] = (15, False, chaves([(0, a0, "e"), (6, a0, "r"), (8, a1, "e"), (15, P, "e")]))

    # dano, atordoada, morte
    d1 = pose(P, h=(0, .055, -.060), hr=(-16, -8, 3), ch=(-26, -17, 6), hd=(-14, -20, 8), ml=(-.330, -.130, .900), mf=mao((-.5, -.8, .2), (.3, 0, 1)), curl=.1, ag=(.375, -.10, .760),
              pl=(-.120, .120, .110))
    C["hurt"] = (10, False, chaves([(0, P, "x"), (2, d1, "l"), (4, d1, "e"), (10, P, "e")]))

    def tonta(q):
        w = 2 * np.pi * q / 36
        return pose(P, h=V(.022 * np.sin(w), .01 * np.cos(w), -.055), hr=V(-8, 5, -3 * np.sin(w)), ch=V(-6 + 5 * np.cos(w), 15 + 3 * np.sin(2 * w), 7 * np.sin(w)),
                    hd=V(-4 + 9 * np.cos(w), 22 + 5 * np.sin(w), 13 * np.sin(w + .6)), ag=P["ag"] + V(.0, -.03, -.020), ml=V(-.250, -.10, .740), curl=.2)
    C["stun"] = (36, True, tonta)
    m1 = pose(d1, h=(0, .06, -.05), ch=(-20, -20, 8), hd=(-10, -26, 8))
    m2 = pose(P, h=(0, .02, -.330), hr=(-10, 8, 4), ch=(-14, 22, 8), hd=(-10, 34, 12), pr=(.120, .020, .105), pl=(-.125, .185, .130), gr=(12, 0), gl=(-16, 40),
              ag=(.345, -.10, .860), af=quadro((.6, -.35, -.72), (.1, -1, .25)), ml=(-.270, -.12, .930))
    m3 = pose(P, h=(0, .060, -.540), hr=(0, -84, 0), ch=(4, -86, 0), hd=(22, -80, 0), pr=(.135, -.560, .100), pl=(-.150, -.500, .110), gr=(24, -50), gl=(-28, -46),
              ag=(.470, .300, .690), af=quadro((.85, .5, -.14), (.5, -.85, .12)), ml=(-.430, .330, .690), mf=mao((-.9, .45, -.1), (.3, .9, .2)), curl=.35,
              cr=(.6, .3, -.3), cl=(-.6, .2, -.3))
    m3b = pose(m3, h=(0, .060, -.518), ch=(4, -80, 0), hd=(20, -72, 0))
    C["die"] = (120, False, chaves([(0, P, "x"), (3, m1, "l"), (5, m1, "e"), (13, m2, "l"), (17, m2, "a"), (26, m3, "r"), (29, m3b, "a"), (33, m3, "l"), (120, m3, "l")]))
    return C


# ------------------------------------------------------------------ resolver o corpo
def ik(a, alvo, l1, l2, polo):
    d = alvo - a
    D = np.linalg.norm(d)
    D2 = np.clip(D, abs(l1 - l2) + .01, (l1 + l2) * .998)
    u = d / max(D, 1e-9)
    alvo = a + u * D2
    x = (l1 * l1 - l2 * l2 + D2 * D2) / (2 * D2)
    h = np.sqrt(max(0, l1 * l1 - x * x))
    p = np.asarray(polo, float)
    p = norm(p - (p @ u) * u)
    return a + u * x + p * h, alvo


def membro(M, osso, a, b, base_delta):
    """Matriz do osso que sai de a e aponta para b, com o menor giro a partir do pai."""
    d0 = norm(PONTA[osso] - P0[osso])
    M[osso] = (menor(base_delta @ d0, b - a) @ base_delta, a)


def proporcao(p):
    """As poses são escritas na proporção original; aqui viram a nova (es.zmap e es.PERNA)."""
    p = dict(p)
    for k in ("ag", "ml"):
        p[k] = V(p[k][0], p[k][1], es.zmap(p[k][2]))
    for k in ("pr", "pl"):
        x, y, z = p[k]
        p[k] = V(x, y * 1.12, .105 + (z - .105) * es.PERNA)
    if p["rel"] < .5:
        p["h"] = V(p["h"][0], p["h"][1], p["h"][2] * es.PERNA)
    return p


def resolver(p):
    """pose -> {osso: (delta de rotação em relação ao repouso, posição da cabeça)}"""
    M = {}
    p = proporcao(p)
    h = P0["hips"] + p["h"]
    Rh, Rc, Rd = eul(p["hr"]), eul(p["ch"]), eul(p["hd"])
    rel = p["rel"] > .5
    base = lambda v: h + (Rh @ (v - P0["hips"]) if rel else v - P0["hips"] - V(0, 0, 0))
    chao = (lambda v: base(v)) if rel else (lambda v: v)
    gira = Rh if rel else np.eye(3)
    M["hips"] = (Rh, h)
    s = h + Rh @ (P0["spine"] - P0["hips"])
    Rs = slerp(Rh, Rc, .5)
    M["spine"] = (Rs, s)
    c = s + Rs @ (P0["chest"] - P0["spine"])
    M["chest"] = (Rc, c)
    k = c + Rc @ (P0["head"] - P0["chest"])
    M["head"] = (Rd, k)
    # mão do arco
    Fa = gira @ p["af"]
    g = base(p["ag"])
    dR = Fa @ es.ARCO.T
    pulso = g - dR @ (es.PEGA - P0["hand.R"])
    omb = c + Rc @ (P0["upper_arm.R"] - P0["chest"])
    cot, pulso2 = ik(omb, pulso, es.COTOVELO - es.OMBRO, es.PULSO - es.COTOVELO, gira @ p["cr"])
    membro(M, "upper_arm.R", omb, cot, Rc)
    membro(M, "forearm.R", cot, pulso2, M["upper_arm.R"][0])
    # antebraço acompanha metade da torção do punho
    M["forearm.R"] = (torce(M["forearm.R"][0], dR, V(1, 0, 0), .5), cot)
    M["hand.R"] = (dR, pulso2)
    g = g + (pulso2 - pulso)
    M["arco"] = (dR, g)
    # corda e flecha no referencial do arco
    n = CORDA_SOLTA + (CORDA_CHEIA - CORDA_SOLTA) * p["puxa"]
    n = n + V(-.012, 0, 0) * max(p["puxa"], 0)
    for l, sg in (("arco_cima", 1), ("arco_baixo", -1)):
        flex = rot((1, 0, 0), sg * -13 * p["puxa"])
        M[l] = (dR @ es.ARCO @ flex @ es.ARCO.T, g + dR @ (P0[l] - es.PEGA))
    M["corda"] = (dR, g + Fa @ n)
    dirf = es.APOIO - n
    M["flecha"] = (dR @ es.ARCO @ menor(V(0, 1, 0), dirf) @ es.ARCO.T, g + Fa @ n, p["fl"])
    # mão da flecha: presa ao encaixe (pega = 1) ou livre
    Zb = rot(Fa[:, 1], -12) @ Fa[:, 2]
    Fl = mao(rot(Fa[:, 0], -6) @ Fa[:, 1], Zb)
    livre = gira @ p["mf"]
    pul_l = base(p["ml"])
    Fm = slerp(livre, Fl, p["pega"])
    preso = g + Fa @ n - Fl @ PINCA
    pul_l = pul_l * (1 - p["pega"]) + preso * p["pega"]
    dL = Fm @ MAO_L0.T
    ombl = c + Rc @ (P0["upper_arm.L"] - P0["chest"])
    cotl, pul2 = ik(ombl, pul_l, es.COTOVELO - es.OMBRO, es.PULSO - es.COTOVELO, gira @ p["cl"])
    membro(M, "upper_arm.L", ombl, cotl, Rc)
    membro(M, "forearm.L", cotl, pul2, M["upper_arm.L"][0])
    M["forearm.L"] = (torce(M["forearm.L"][0], dL, V(-1, 0, 0), .5), cotl)
    M["hand.L"] = (dL, pul2)
    M["_erro"] = (np.linalg.norm(pulso2 - pulso), np.linalg.norm(pul2 - pul_l) * p["pega"])
    dedos(M, "R", 1.0, True)
    dedos(M, "L", p["curl"], False, p["pega"])
    # pernas
    for l, s_ in (("R", 1), ("L", -1)):
        a = h + Rh @ (P0["thigh." + l] - P0["hips"])
        q, (gy, gp) = chao(p["p" + l.lower()]), p["g" + l.lower()]
        Rf = gira @ rot((0, 0, 1), gy) @ rot((1, 0, 0), gp)
        if not rel:                                             # sola nunca entra no chão: bico e salto levantam o tornozelo
            q = q + V(0, 0, max(0, -min((q + Rf @ v)[2] for v in (V(0, -.212, -.080), V(0, -.165, -.103), V(0, .060, -.103)))))
        polo = Rf @ V(s_ * .16, -1, .1)
        j, q2 = ik(a, q, np.linalg.norm(PONTA["thigh." + l] - P0["thigh." + l]), np.linalg.norm(PONTA["shin." + l] - P0["shin." + l]), polo)
        base_c = slerp(Rh, gira @ rot((0, 0, 1), gy), .5)
        membro(M, "thigh." + l, a, j, base_c)
        membro(M, "shin." + l, j, q2, M["thigh." + l][0])
        M["foot." + l] = (Rf, q2)
    return M


def torce(R, alvo, eixo0, t):
    """Soma a R uma fração da torção de `alvo` em volta do próprio eixo do osso."""
    e = R @ eixo0
    A = menor(alvo @ eixo0, e) @ alvo
    q = Matrix((A @ R.T).tolist()).to_quaternion()
    ang = 2 * np.arctan2(np.dot([q.x, q.y, q.z], e), q.w)
    ang = (ang + np.pi) % (2 * np.pi) - np.pi
    return rot(e, np.degrees(ang) * t) @ R


def dedos(M, l, c, punho, pega=0.):
    s = 1 if l == "R" else -1
    dH, pH = M["hand." + l]
    eixo = V(0, 1, 0) * s                    # dobra na direção da palma (-Z no repouso)
    if punho:
        graus = {"indicador": (74, 96), "dedos": (76, 98)}
        pol = (34, 46)
    else:
        graus = {"indicador": (12 + 58 * c, 14 + 62 * c), "dedos": (18 + 62 * c, 18 + 66 * c)}
        g2 = {"indicador": (36, 78), "dedos": (46, 84)}
        graus = {k: tuple(a * (1 - pega) + b * pega for a, b in zip(graus[k], g2[k])) for k in graus}
        pol = (10 + 26 * c, 10 + 30 * c)
    for n, (a, b) in graus.items():
        pai, pp = dH, pH
        a0 = P0["hand." + l]
        for i, g in enumerate((a, b)):
            o = f"{n}_{i + 1}.{l}"
            pos = pp + pai @ (P0[o] - a0)
            R = pai @ rot(eixo, g)
            M[o] = (R, pos)
            pai, pp, a0 = R, pos, P0[o]
    pai, pp, a0 = dH, pH, P0["hand." + l]
    for i, g in enumerate(pol):
        o = f"polegar_{i + 1}.{l}"
        pos = pp + pai @ (P0[o] - a0)
        R = pai @ rot(V(s * .35, .25, -1.) if i == 0 else V(s * .1, s * .9 * s, -.8), g * s * -1 if i == 0 else g * .6 * s)
        M[o] = (R, pos)
        pai, pp, a0 = R, pos, P0[o]


# ------------------------------------------------------------------ tecido e cabelo
CADEIAS = [("capeCabeloC", 3, "head", .10), ("capeCabeloL", 3, "head", .10), ("capeCabeloR", 3, "head", .10), ("mechaL", 2, "head", .24), ("mechaR", 2, "head", .24),
           ("capeFita", 2, "head", .10), ("skirtC", 3, "hips", .13), ("skirtTL", 3, "hips", .13), ("skirtTR", 3, "hips", .13), ("skirtSL", 3, "hips", .15),
           ("skirtSR", 3, "hips", .15), ("aba.L", 1, "hips", .34), ("aba.R", 1, "hips", .34), ("aba.C", 1, "hips", .34)]


def nomes(c, n):
    return [c] if c.startswith("aba") else [f"{c}_{i + 1}" for i in range(n)]


class Tecido:
    """Pontos com massa presos ao osso-pai: atraso, onda e batida contra pernas, tronco, cabeça e chão."""

    def __init__(self):
        self.p, self.v = {}, {}

    def capsulas(self, M):
        j = lambda o: M[o][1]
        cab = M["head"][1] + M["head"][0] @ (V(0, .012, 1.47) - P0["head"])
        c = [(j("thigh.R"), j("shin.R"), .112), (j("shin.R"), j("foot.R"), .092), (j("thigh.L"), j("shin.L"), .112), (j("shin.L"), j("foot.L"), .092),
             (j("hips") + V(0, 0, .0), j("spine"), .150), (j("spine"), j("chest") + M["chest"][0] @ V(0, 0, .12), .135), (cab, cab + V(0, 0, 1e-4), .205)]
        for l in "RL":
            c.append((j("upper_arm." + l), j("forearm." + l), .058))
        return c

    def passo(self, M, vento, dt, sub=6):
        caps = self.capsulas(M)
        for c, n, pai, k in CADEIAS:
            os_ = nomes(c, n)
            R, o = M[pai]
            rest = [o + R @ (P0[x] - P0[pai]) for x in os_] + [o + R @ (PONTA[os_[-1]] - P0[pai])]
            comp = [np.linalg.norm(PONTA[x] - P0[x]) for x in os_]
            if c not in self.p:
                self.p[c] = [r.copy() for r in rest]
                self.v[c] = [V(0, 0, 0) for _ in rest]
                self.ant = {}
            P, S = self.p[c], self.v[c]
            P0c = P[0].copy()
            saia = c.startswith("skirt") or c.startswith("aba")
            for it in range(sub):
                h = dt / sub
                P[0] = P0c + (rest[0] - P0c) * (it + 1) / sub
                for i in range(1, n + 1):
                    # alvo: a forma esculpida, levada pelo elo de cima
                    ref = rest[i] - rest[i - 1]
                    if i > 1:
                        ref = menor(rest[i - 1] - rest[i - 2], P[i - 1] - P[i - 2]) @ ref
                    alvo = P[i - 1] + ref
                    rig = (420 * k / .13) / (1 + .7 * (i - 1))
                    a = (alvo - P[i]) * rig - S[i] * ((9.5 if saia else 15.0) - 1.2 * i) + vento * (.55 + .30 * i) + V(0, 0, -2.2)
                    S[i] = S[i] + a * h
                    novo = P[i] + S[i] * h
                    for A, B, r in caps:
                        if c.startswith("cape") and i == 1 and r > .2:
                            continue
                        r = r + (.018 if saia else .030)
                        ab = B - A
                        t = np.clip((novo - A) @ ab / max(ab @ ab, 1e-9), 0, 1)
                        q = A + ab * t
                        dd = novo - q
                        D = np.linalg.norm(dd)
                        # não empurra o que já nasce dentro na forma de repouso
                        if D < r:
                            r0 = min(r, np.linalg.norm(rest[i] - q) if i == 1 and saia else r)
                            if D < r0:
                                novo = q + dd / max(D, 1e-6) * r0
                    novo[2] = max(novo[2], .035 if saia else .085)
                    d = norm(novo - P[i - 1])
                    if not saia:
                        # o cabelo é massa esculpida: cada mecha abre no máximo 26° a 42° da forma, nunca chicoteia
                        g = norm(rest[i] - rest[i - 1])
                        cs = np.clip(d @ g, -1, 1)
                        lim = np.deg2rad(26 + 8 * (i - 1))
                        if np.arccos(cs) > lim:
                            d = g * np.cos(lim) + norm(d - g * cs) * np.sin(lim)
                    novo = P[i - 1] + d * comp[i - 1]
                    S[i] = (novo - P[i]) / h * .98
                    m = np.linalg.norm(S[i])
                    if m > 3.2:
                        S[i] *= 3.2 / m
                    P[i] = novo
        return {c: [q.copy() for q in self.p[c]] for c, *_ in CADEIAS}

    def ossos(self, M, est):
        for c, n, pai, _ in CADEIAS:
            R = M[pai][0]
            for i, o in enumerate(nomes(c, n)):
                M[o] = (menor(R @ (PONTA[o] - P0[o]), est[c][i + 1] - est[c][i]) @ R, est[c][i])


# ------------------------------------------------------------------ gravação
def assar(nome, dur, loop, f):
    n = dur + 1
    corpos = [resolver(f(q)) for q in range(n)]
    ventos = [f(q)["vento"] for q in range(n)]
    t = Tecido()
    ests = []
    if loop:
        for volta in range(max(2, int(np.ceil(100 / dur)) + 1)):
            ests = [t.passo(corpos[q], ventos[q], 1 / FPS) for q in range(dur)]
        prox = [t.passo(corpos[q], ventos[q], 1 / FPS) for q in range(1)]
        # fecha o ciclo sem salto: o resto da última volta é diluído
        dif = {c: [a - b for a, b in zip(prox[0][c], ests[0][c])] for c in prox[0]}
        for q in range(dur):
            for c in dif:
                ests[q][c] = [a - d * (q / dur) for a, d in zip(ests[q][c], dif[c])]
        ests.append({c: [a.copy() for a in ests[0][c]] for c in ests[0]})
    else:
        for _ in range(45):
            t.passo(corpos[0], ventos[0], 1 / FPS)
        ests = [t.passo(corpos[q], ventos[q], 1 / FPS) for q in range(n)]
    for q in range(n):
        t.ossos(corpos[q], ests[q])
    return corpos


def criar(rig, so=None):
    for b in rig.data.bones:
        R0[b.name] = np.array(b.matrix_local.to_3x3())
    sc = bpy.context.scene
    sc.render.fps = FPS
    rig.animation_data_create()
    for pb in rig.pose.bones:
        pb.rotation_mode = "QUATERNION"
    ordem = [b[0] for b in es.OSSOS]
    erros = {}
    for nome, (dur, loop, f) in clipes().items():
        if so and nome not in so:
            continue
        ac = bpy.data.actions.new(nome)
        ac.use_fake_user = True
        rig.animation_data.action = ac
        corpos = assar(nome, dur, loop, f)
        ant = {}
        for q, M in enumerate(corpos):
            mundo = {}
            erros[nome] = max(erros.get(nome, (0, 0)), tuple(round(float(e), 4) for e in M["_erro"]))
            for o in ordem:
                D, pos = M[o][:2]
                A = np.eye(4)
                A[:3, :3], A[:3, 3] = D @ R0[o], pos
                mundo[o] = A
                L0 = np.eye(4)
                L0[:3, :3], L0[:3, 3] = R0[o], P0[o]
                if PAI[o]:
                    LP = np.eye(4)
                    LP[:3, :3], LP[:3, 3] = R0[PAI[o]], P0[PAI[o]]
                    local = np.linalg.inv(mundo[PAI[o]] @ np.linalg.inv(LP) @ L0) @ A
                else:
                    local = np.linalg.inv(L0) @ A
                pb = rig.pose.bones[o]
                u, _, vt = np.linalg.svd(local[:3, :3])
                qn = Matrix((u @ vt).tolist()).to_quaternion()
                if o in ant and ant[o].dot(qn) < 0:
                    qn.negate()
                ant[o] = qn
                pb.rotation_quaternion = qn
                pb.keyframe_insert("rotation_quaternion", frame=q)
                if o in ("hips", "corda", "flecha"):
                    pb.location = local[:3, 3].tolist()
                    pb.keyframe_insert("location", frame=q)
                if o == "flecha":
                    k = 1.0 if M[o][2] > .5 else .001
                    pb.scale = (k, k, k)
                    pb.keyframe_insert("scale", frame=q)
    print("erro de alcance do braço (arco, flecha) em m:", {k: v for k, v in erros.items() if max(v) > .003})
    rig.animation_data.action = None
    for pb in rig.pose.bones:
        pb.matrix_basis = Matrix()
