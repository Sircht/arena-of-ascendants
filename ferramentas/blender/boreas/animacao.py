"""BOREAS - rig em acao. Ritmo proprio: seco e preciso. Ele fica quieto, carrega curto,
estala no golpe em 1 ou 2 quadros, TRAVA a pose (o gelo quebrando) e so depois recolhe.

Cada clipe e uma lista de chaves de controles (quadril, tronco, pes, pegada do cajado, mao
esquerda, tecido). Um IK de dois ossos resolve pernas e bracos, entao o pe nao escorrega e
a mao direita nunca larga o cabo. O impacto de cada golpe esta em IMPACTO e e o mesmo numero
de data/herois_3d.json. Quem causa dano e a simulacao, nunca o clipe."""
import math

import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector

import malha

FPS = 30
IMPACTO = {"attack": .12, "q": .20, "wall": .10, "ult": .70}
R = math.radians
E = np.array


def V3(p):
    return Vector([float(x) for x in p])


OS = {n: (V3(h), V3(t), p) for n, h, t, p in malha.ossos_finais()}
H = {n: v[0] for n, v in OS.items()}
ORDEM = list(OS)
LADO = {"R": 1, "L": -1}

# ------------------------------------------------------------------ controles (padrao = de pe)
PADRAO = dict(
    hx=0., hy=0., hz=0., hp=0., hr=0., hyaw=0.,          # quadril: posicao e giro (pitch, roll, yaw)
    sp=0., sr=0., sy=0., cp=0., cr=0., cy=0.,            # coluna e peito
    np_=0., ny=0., nr=0.,                                # cabeca
    rx=.13, ry=.03, rz=0., ryaw=14., rp=0.,              # pe direito (+X): lugar, giro, ponta (+ = calcanhar sobe)
    lx=-.13, ly=-.03, lz=0., lyaw=-14., lp=0.,
    gx=.36, gy=-.20, gz=.95, sdx=.05, sdy=-.10, sdz=1.,  # pegada do cajado e direcao da cabeca dele
    rex=.6, rey=.7, rez=-.4,                             # para onde aponta o cotovelo direito
    mx=-.34, my=-.10, mz=.86, mfx=-.10, mfy=-.25, mfz=-1., mnx=.9, mny=.1, mnz=0.,   # punho esquerdo, dedos, palma
    lex=-.6, ley=.7, lez=-.3, dedos=28., junta=0.,       # junta=1: mao esquerda tambem no cabo
    abre=0., corre=0., vento=0., pende=1.,                         # tecido: roda, puxa para tras, lado
)
NOMES = list(PADRAO)


def curva(tipo, t):
    if tipo == "seco":                 # chega de estalo e trava
        return 1 - (1 - t) ** 4
    if tipo == "cai":                  # acelera ate bater
        return t ** 2.4
    if tipo == "lin":
        return t
    return t * t * (3 - 2 * t)


def tocar(chaves, t):
    """chaves = [(tempo, {controles}, curva)]: cada chave herda da anterior o que nao muda."""
    if t <= chaves[0][0]:
        return dict(chaves[0][1])
    for a, b in zip(chaves, chaves[1:]):
        if t <= b[0]:
            k = curva(b[2], (t - a[0]) / max(1e-6, b[0] - a[0]))
            return {n: a[1][n] + (b[1][n] - a[1][n]) * k for n in NOMES}
    return dict(chaves[-1][1])


def montar_chaves(base, lista):
    out, ant = [], dict(base)
    for item in lista:
        t, mud = item[0], item[1]
        c = item[2] if len(item) > 2 else "macio"
        ant = dict(base) if mud == "base" else {**ant, **mud}
        out.append((t, dict(ant), c))
    return out


# ------------------------------------------------------------------ solucionador
def eul(p, r, y):
    """Giro em eixos do mundo: pitch + = para frente, roll + = para +X, yaw + = vira para +X."""
    return Quaternion((0, 0, 1), R(y)) @ Quaternion((0, 1, 0), R(r)) @ Quaternion((1, 0, 0), R(p))


def quadro(f, s):
    """Rotacao que leva a base (F0,S0) do repouso para f, s ortogonalizados."""
    f = f.normalized()
    s = (s - f * s.dot(f)).normalized()
    n = f.cross(s)
    return Matrix((f, s, n)).transposed()


def dois_ossos(raiz, alvo, la, lb, polo):
    """IK analitico: devolve o ponto do meio (joelho, cotovelo) e o alvo alcancavel."""
    d = alvo - raiz
    dist = min(max(d.length, abs(la - lb) + 1e-3), (la + lb) * .9985)
    d.normalize()
    fim = raiz + d * dist
    x = (la * la - lb * lb + dist * dist) / (2 * dist)
    h = math.sqrt(max(0, la * la - x * x))
    p = polo - d * polo.dot(d)
    p = p.normalized() if p.length > 1e-5 else d.orthogonal().normalized()
    return raiz + d * x + p * h, fim


def mira(rep_a, rep_b, a, b, base):
    """Giro do osso: parte do giro do pai (base) e aponta de a para b sem torcer a toa."""
    v0 = base @ (rep_b - rep_a)
    return v0.rotation_difference(b - a) @ base


BOLA = Vector((0, -.115, .035))        # apoio da ponta do pe, em relacao ao tornozelo no chao
CALC = Vector((0, .085, .0))


def tornozelo(x, y, z, yaw, pitch, lado):
    q = Quaternion((0, 0, 1), R(yaw))
    p = q @ Quaternion((1, 0, 0), R(pitch))
    a0 = Vector((0, 0, H["foot.R"].z))
    piv = Vector((0, -.216, .0)) if pitch > 0 else Vector((0, .110, .0))
    return Vector((x, y, z)) + q @ piv + p @ (a0 - piv), p


CAD = malha.CADEIAS


def resolver(c):
    """Controles -> {osso: (giro do mundo, cabeca)}"""
    G = {"Root": (Quaternion(), Vector((0, 0, 0)))}

    def fk(n, q):
        pq, pp = G[OS[n][2]]
        G[n] = (q, pp + pq @ (H[n] - H[OS[n][2]]))
    qh = eul(c["hp"], c["hr"], c["hyaw"])
    G["hips"] = (qh, H["hips"] + Vector((c["hx"], c["hy"], c["hz"])))
    fk("spine", qh @ eul(c["sp"], c["sr"], c["sy"]))
    fk("chest", G["spine"][0] @ eul(c["cp"], c["cr"], c["cy"]))
    qn = eul(c["np_"], c["nr"], c["ny"])
    fk("neck", G["chest"][0] @ Quaternion().slerp(qn, .4))
    fk("head", G["chest"][0] @ qn)
    fk("hair_1", G["head"][0])
    # pernas
    for n, k in (("R", "r"), ("L", "l")):
        alvo, qp = tornozelo(c[k + "x"], c[k + "y"], c[k + "z"], c[k + "yaw"], c[k + "p"], n)
        raiz = G["hips"][1] + qh @ (H["thigh." + n] - H["hips"])
        la, lb = (H["shin." + n] - H["thigh." + n]).length, (H["foot." + n] - H["shin." + n]).length
        polo = (Quaternion((0, 0, 1), R(c[k + "yaw"] * .8)) @ Vector((0, -1, 0))) + qh @ Vector((0, -.5, 0)) + Vector((LADO[n] * .10, 0, 0))
        j, fim = dois_ossos(raiz, alvo, la, lb, polo)
        G["thigh." + n] = (mira(H["thigh." + n], H["shin." + n], raiz, j, qh), raiz)
        G["shin." + n] = (mira(H["shin." + n], H["foot." + n], j, fim, G["thigh." + n][0]), j)
        G["foot." + n] = (qp, fim)
    # braco direito: a palma manda, o cabo passa por dentro do punho
    F0, S0, N0 = V3(malha.MAO_F), V3(malha.MAO_S), V3(malha.MAO_N)
    B0 = quadro(F0, S0)
    pega = Vector((c["gx"], c["gy"], c["gz"]))
    S = Vector((c["sdx"], c["sdy"], c["sdz"])).normalized()

    def braco(n, resolve_mao, polo):
        raiz = G["chest"][1] + G["chest"][0] @ (H["upper_arm." + n] - H["chest"])
        la = (H["forearm." + n] - H["upper_arm." + n]).length
        lb = (H["hand." + n] - H["forearm." + n]).length
        punho = resolve_mao(None)[0]
        for _ in range(6):
            cot, fim = dois_ossos(raiz, punho, la, lb, polo)
            punho, qm = resolve_mao((punho - cot).normalized())
        cot, fim = dois_ossos(raiz, punho, la, lb, polo)
        qa = mira(H["upper_arm." + n], H["forearm." + n], raiz, cot, G["chest"][0])
        qb = mira(H["forearm." + n], H["hand." + n], cot, fim, qa)
        # o antebraco divide a torcao com a mao
        eixo = (fim - cot).normalized()
        dq = qm @ qb.inverted()
        w = 2 * math.atan2(Vector((dq.x, dq.y, dq.z)).dot(eixo), dq.w)
        w = (w + math.pi) % (2 * math.pi) - math.pi
        qb = Quaternion(eixo, w * .5) @ qb
        G["upper_arm." + n], G["forearm." + n], G["hand." + n] = (qa, raiz), (qb, cot), (qm, fim)
        return (fim - punho).length

    # em T a palma pode girar em volta do cabo: escolhe os dedos seguindo o antebraco
    off = V3(malha.PEGA - malha.PUNHO)

    def mao_dir(f):
        f = (pega - (G["chest"][1] + G["chest"][0] @ (H["upper_arm.R"] - H["chest"]))).normalized() if f is None else f
        q = (quadro_s(f, S) @ quadro_s(F0, S0).transposed()).to_quaternion()
        return pega - q @ off, q

    def quadro_s(f, s):
        s = s.normalized()
        f = f - s * f.dot(s)
        f = f.normalized() if f.length > .05 else s.orthogonal().normalized()
        return Matrix((f, s, f.cross(s))).transposed()

    erro = braco("R", mao_dir, Vector((c["rex"], c["rey"], c["rez"])))
    fk("staff", G["hand.R"][0])
    # mao esquerda: livre ou somada no cabo (repouso espelhado em X)
    Fl, Sl, Nl = (Vector((-v.x, v.y, v.z)) for v in (F0, S0, N0))
    offl = Vector((-off.x, off.y, off.z))
    livre_p = Vector((c["mx"], c["my"], c["mz"]))
    ff, nn = Vector((c["mfx"], c["mfy"], c["mfz"])).normalized(), Vector((c["mnx"], c["mny"], c["mnz"]))
    nn = (nn - ff * nn.dot(ff)).normalized()
    Bl = Matrix((Fl, Nl, Fl.cross(Nl))).transposed()
    ql = (Matrix((ff, nn, ff.cross(nn))).transposed() @ Bl.transposed()).to_quaternion()
    staff_q, staff_p = G["staff"]
    eixo = staff_q @ S0
    jun = c["junta"]

    def mao_esq(f):
        p1, q1 = livre_p, ql
        if jun > 0:
            pg = staff_p + eixo * c.get("_ju", -.30)
            f2 = (pg - (G["chest"][1] + G["chest"][0] @ (H["upper_arm.L"] - H["chest"]))).normalized() if f is None else f
            q2 = (quadro_s(f2, eixo) @ quadro_s(Fl, Sl).transposed()).to_quaternion()
            p2 = pg - q2 @ offl
            return p1.lerp(p2, jun), q1.slerp(q2, jun)
        return p1, q1
    braco("L", mao_esq, Vector((c["lex"], c["ley"], c["lez"])))
    # dedos: giram em volta do cabo (eixo S da mao), para dentro da palma
    qm = G["hand.L"][0]
    ex = qm @ Sl
    d = c["dedos"] * (1 - jun) + 88 * jun
    sinal = 1 if (Quaternion(Sl, .1) @ Fl).dot(Nl) > 0 else -1
    fk("fingers_a.L", Quaternion(ex, sinal * R(d)) @ qm)
    fk("fingers_b.L", Quaternion(ex, sinal * R(d * 2.05)) @ qm)
    fk("thumb.L", Quaternion(ex, sinal * R(min(d, 55) * .8)) @ qm)
    c["_erro"] = erro
    # tecido: cada cadeia abre o bastante para a perna caber dentro
    ih = qh.inverted()
    pts = []
    for n in "RL":
        a, b, f = (ih @ (G[o + n][1] - G["hips"][1]) for o in ("thigh.", "shin.", "foot."))
        for t in (.45, .75, 1.0):
            pts.append((a.lerp(b, t), .172))
        for t in (.3, .6, .9):
            pts.append((b.lerp(f, t), .115))
    ang = {}
    for nome, az in CAD.items():
        n1 = malha.nome_elo(nome, 1)
        topo, fim = H[n1] - H["hips"], H[malha.nome_elo(nome, 2)] - H["hips"]
        fora = V3(malha.dir_az(az))
        rep = math.atan2((fim - topo).dot(fora), -(fim - topo).z)
        lado = Vector((-fora.y, fora.x, 0))
        need = 0.0
        for p, folga in pts:
            v = p - topo
            desce = -v.z
            if desce < .10:
                continue
            alem = abs(v.dot(lado))
            peso = max(0.0, 1 - max(0.0, alem - .10) / .22)
            need = max(need, (math.atan2(v.dot(fora) + folga, desce) - rep) * peso)
        # gravidade: com o quadril inclinado o pano pende, nao fica duro no corpo
        cai = ih @ Vector((0, 0, -1))
        pende = math.atan2(cai.dot(fora), max(.2, -cai.z)) * .75 * c["pende"]
        frente = -fora.y
        solto = R(c["abre"]) + R(c["corre"]) * (-frente if frente < 0 else -frente * .55) + R(c["vento"]) * fora.x + pende
        ang[nome] = [max(need, solto), need, solto]
    # vizinhas ajudam: o pano entre duas cadeias tambem precisa passar por fora do joelho
    volta = sorted(CAD, key=CAD.get)
    nd = [ang[n][1] for n in volta]
    for i, n in enumerate(volta):
        viz = lambda j: nd[j % len(nd)] * (.95 if n[:5] == volta[j % len(nd)][:5] == "coatF" else .72)
        v = max(nd[i], viz(i - 1), viz(i + 1))
        ang[n][1] = v
        ang[n][0] = max(ang[n][0], v)
    c["_ang"] = ang
    return G


def aplicar_tecido(G, ang, no_chao=False):
    """no_chao: corpo caido, o pano deita no piso em vez de furar."""
    for nome, az in CAD.items():
        fora = V3(malha.dir_az(az))
        qh = G["hips"][0]
        eixo = qh @ Vector((fora.y, -fora.x, 0)) * -1       # gira a barra para fora
        # confere o sinal: a barra (para baixo) tem de ir para 'fora'
        if (Quaternion(eixo, .1) @ (qh @ Vector((0, 0, -1)))).dot(qh @ fora) < 0:
            eixo = -eixo
        a1, a2 = ang[nome]
        n = 3 if nome == "cape" else 2
        for i in range(1, n + 1):
            o = malha.nome_elo(nome, i)
            pq, pp = G[OS[o][2]]
            t = a1 if i == 1 else a1 + (a2 - a1) * (i - 1) / (n - 1)
            cab = pp + pq @ (H[o] - H[OS[o][2]])
            if no_chao:
                braco = OS[o][1] - H[o]
                deitado = (qh @ Vector((0, 0, 1))).z < .72
                passo = -.02 if deitado else .02         # ajoelhado: o pano se espalha; deitado: encosta na perna
                while abs(t) < 1.7 and (cab + Quaternion(eixo, t) @ qh @ braco).z < .035:
                    t += passo
            G[o] = (Quaternion(eixo, t) @ qh, cab)


# ------------------------------------------------------------------ poses do Boreas
# parado: peso numa perna, cajado em pe ao lado, queixo alto, mao esquerda pronta
GUARDA = dict(PADRAO, hx=.012, hz=-.030, hyaw=10, hr=-1.5, sy=-3, cy=-5, cr=1.5, np_=-2, ny=-3,
              rx=.150, ry=.085, ryaw=26, lx=-.115, ly=-.075, lyaw=-6,
              gx=.385, gy=-.150, gz=.985, sdx=.07, sdy=-.12, sdz=1.0,
              mx=-.315, my=-.175, mz=.865, mfx=.05, mfy=-.45, mfz=-.9, mnx=.75, mny=-.35, mnz=.2, dedos=30)


def ciclo_idle(t, T=2.4):
    c = dict(GUARDA)
    a = 2 * math.pi * t / T
    s, s2 = math.sin(a), math.sin(a - .9)
    c["hz"] += -.008 * (s * .5 + .5)
    c["cp"] = 1.4 * s
    c["sp"] = .6 * s
    c["np_"] += -1.2 * s2
    c["gz"] += .006 * s
    c["sdx"] += .010 * s2
    c["mz"] += .010 * s2
    c["my"] += -.006 * s
    c["dedos"] += 7 * s2
    c["abre"] = 1.5 + 1.2 * s2
    c["vento"] = 2.0 * math.sin(a + .6)
    return c


T_RUN, APOIO = .56, .42
PASSADA = 4.60                         # m/s do pe no chao (geometria do GLB)


def ciclo_run(t):
    """Corrida seca: corpo baixo e reto, cajado deitado para tras, pouca subida."""
    f = (t / T_RUN) % 1.0
    c = dict(PADRAO)
    meio = PASSADA * APOIO * T_RUN / 2

    def pe(fase):
        fase %= 1.0
        if fase < APOIO:
            k = fase / APOIO
            y = -meio + 2 * meio * k
            p = -4 * (1 - k / .10) if k < .10 else (0 if k < .74 else 28 * ((k - .74) / .26) ** 1.6)
            return y + .06, 0.0, p
        k = (fase - APOIO) / (1 - APOIO)
        # sai e chega no chao na MESMA velocidade do apoio (Hermite): o pe nao derrapa ao pousar
        m = PASSADA * (1 - APOIO) * T_RUN * .85
        y = meio * (4 * k ** 3 - 6 * k * k + 1) + m * (2 * k ** 3 - 3 * k * k + k)
        z = .17 * math.sin(math.pi * k ** .62) ** 1.1
        p = 28 + 44 * math.sin(math.pi * min(1, k * 1.7)) if k < .35 else None
        if p is None:
            q = (k - .35) / .65
            p = (28 + 44 * math.sin(math.pi * .595)) * (1 - q) ** 2.2 - 4 * q
        return y + .06, z, p
    yr, zr, pr = pe(f)
    yl, zl, pl = pe(f + .5)
    a = 2 * math.pi * f
    # apoio do pe direito comeca em f=0; meio do apoio em APOIO/2
    giro = math.cos(a - .15)
    sobe = -math.cos(2 * (a - 2 * math.pi * APOIO / 2))
    c.update(ry=yr, rz=zr, rp=pr, ly=yl, lz=zl, lp=pl, rx=.075, lx=-.075, ryaw=4, lyaw=-4)
    c.update(hz=-.100 + .020 * sobe, hp=11, hyaw=9 * giro, hr=2.2 * math.sin(a - .3), sp=7, sy=-7 * giro, cp=6, cy=-11 * giro,
             np_=-17, ny=8 * giro)
    # cajado firme do lado direito, cabeca para tras e para baixo do ombro: ponta nunca bate no chao
    c.update(gx=.400 - .012 * giro, gy=-.055 + .080 * giro, gz=.800 + .016 * sobe, sdx=.10, sdy=.88, sdz=.40 + .05 * giro, rex=.8, rey=.8, rez=.2)
    # braco esquerdo solta o contrabalanco, mao fechada
    c.update(mx=-.315 + .05 * max(0, -giro), my=-.10 + .24 * giro, mz=.86 - .10 * giro * giro * (1 if giro > 0 else -1.0),
             mfx=.25, mfy=-.75 + .5 * giro, mfz=-.45 - .4 * giro, mnx=.9, mny=.1, mnz=.2, dedos=62, lex=-.5, ley=.9, lez=-.2)
    c.update(corre=24, abre=3 + 3 * sobe, vento=4 * giro)
    return c


def ch(lista, base=GUARDA):
    return montar_chaves(base, lista)


# BASICO: estocada curta de pulso. Impacto 0,12 s, trava, recolhe.
ATTACK = ch([
    (0.00, "base"),
    (0.07, dict(hz=-.055, hyaw=26, sy=6, cy=13, hx=.02, gx=.40, gy=.03, gz=1.03, sdx=.16, sdy=-.30, sdz=.95, np_=-1, ny=-26, mx=-.26, my=-.33, mz=1.02, mfx=.1, mfy=-1, mfz=.1, dedos=12), "macio"),
    (0.12, dict(hz=-.075, hy=-.045, hyaw=-10, hp=5, sy=-8, cy=-20, cp=6, gx=.215, gy=-.440, gz=1.070, sdx=-.05, sdy=-1., sdz=.20, rex=.9, rey=.3, rez=-.5,
                np_=-4, ny=22, mx=-.40, my=.10, mz=.93, mfx=-.5, mfy=.4, mfz=-.8, dedos=48, ly=-.075, ry=.085, corre=10, abre=7), "seco"),
    (0.16, dict(gy=-.475, sdz=.16, hy=-.055, abre=11, corre=-6), "seco"),
    (0.25, dict(gy=-.465, sdz=.19, abre=6, corre=0), "macio"),
    (0.48, "base", "macio"),
])

# Q LANCA DE GELO: planta o passo, puxa as duas maos para tras e estoca de corpo inteiro.
Q = ch([
    (0.00, "base"),
    (0.12, dict(hz=-.115, hy=.070, hx=.03, hyaw=44, hp=-3, sy=9, cy=18, gx=.335, gy=.120, gz=.985, sdx=-.10, sdy=-1., sdz=.10, rex=.7, rey=.9, rez=.1,
                junta=0, mx=-.02, my=-.42, mz=1.06, mfx=-.1, mfy=-1, mfz=.15, mnx=.3, mny=0, mnz=-1, dedos=8, ny=-48, np_=-3, ly=-.12, lx=-.12, ryaw=48, ry=.20, rx=.13, lz=.035, lp=-12), "macio"),
    (0.20, dict(hz=-.150, hy=-.130, hx=-.01, hyaw=-20, hp=9, sy=-8, cy=-22, cp=5, gx=.130, gy=-.640, gz=1.020, sdx=-.02, sdy=-1., sdz=.03, rex=.9, rey=.2, rez=-.6,
                ny=36, np_=-8, mx=-.44, my=.20, mz=1.10, mfx=-.6, mfy=.7, mfz=.05, mnx=0, mny=-.2, mnz=-1, dedos=16, ly=-.34, lx=-.12, lz=0, lp=0, ry=.21, rp=26, abre=9, corre=26), "seco"),
    (0.26, dict(gy=-.670, hy=-.145, abre=14, corre=-8), "seco"),
    (0.40, dict(gy=-.655, hy=-.140, hz=-.145, abre=7, corre=0), "macio"),
    (0.54, dict(hz=-.090, hy=-.05, hyaw=2, hp=3, sy=-3, cy=-8, cp=2, gx=.30, gy=-.36, gz=1.00, sdx=.03, sdy=-.55, sdz=.75, ny=8, np_=-3, mx=-.38, my=-.02, mz=.95, mfx=-.2, mfy=-.2, mfz=-.9,
                ly=-.20, lz=.03, rp=6, ry=.15), "macio"),
    (0.70, "base", "macio"),
])

# E MURALHA: finca o pe do cajado no chao e levanta a mao: o gelo sobe junto. Impacto 0,10 s.
WALL = ch([
    (0.00, "base"),
    (0.05, dict(hz=.012, gx=.27, gy=-.31, gz=1.180, sdx=.02, sdy=-.05, sdz=1., cp=-6, np_=-6, hyaw=4, mx=-.24, my=-.34, mz=.80, mfx=.1, mfy=-1, mfz=-.2, mnx=0, mny=0, mnz=1, dedos=22, rp=14, lp=10), "macio"),
    (0.10, dict(hz=-.150, hp=11, cp=9, np_=-14, gx=.255, gy=-.345, gz=.892, sdx=.0, sdy=.02, sdz=1., rp=0, lp=0, mx=-.27, my=-.44, mz=.93, mfx=-.1, mfy=-1, mfz=.3, abre=12), "cai"),
    (0.20, dict(hz=-.135, hp=7, cp=-2, np_=-6, mx=-.25, my=-.40, mz=1.30, mfx=-.1, mfy=-.55, mfz=1., mnx=0, mny=-1, mnz=-.3, dedos=6, abre=6), "seco"),
    (0.34, dict(mz=1.315), "macio"),
    (0.56, "base", "macio"),
])

# R ZERO ABSOLUTO: ergue o cajado, segura o frio no alto e crava. Impacto 0,70 s (atraso real).
ULT = ch([
    (0.00, "base"),
    (0.10, dict(hz=-.130, hp=9, cp=11, np_=6, gx=.30, gy=-.27, gz=.86, sdx=.02, sdy=-.20, sdz=1., mx=-.20, my=-.36, mz=.78, mfx=.5, mfy=-.7, mfz=-.3, mnx=.3, mny=0, mnz=1, dedos=40, abre=-1), "macio"),
    (0.24, dict(hz=.022, hp=-5, sp=-4, cp=-13, np_=-15, hyaw=0, gx=.235, gy=-.170, gz=1.560, sdx=-.04, sdy=-.05, sdz=1., rex=.9, rey=.2, rez=-.5, mx=-.50, my=-.10, mz=1.40, mfx=-.6, mfy=-.2, mfz=.9, mnx=.2, mny=-1, mnz=0,
                lex=-.5, ley=.5, lez=-.8, dedos=4, rp=20, lp=20, abre=13), "seco"),
    (0.40, dict(hz=.030, gz=1.585, cp=-15, abre=17, vento=5, dedos=0), "macio"),
    (0.58, dict(hz=.034, gz=1.600, cp=-17, np_=-18, abre=15, vento=-5, gy=-.140), "macio"),
    (0.70, dict(hz=-.215, hy=-.05, hp=15, sp=8, cp=15, np_=-22, gx=.210, gy=-.440, gz=.892, sdx=0, sdy=.03, sdz=1., rp=22, ry=.17, ly=-.18, lp=0, mx=-.52, my=.05, mz=.80, mfx=-.7, mfy=.2, mfz=-.7, mnx=.2, mny=-.4, mnz=-1,
                dedos=10, abre=22, vento=0), "cai"),
    (0.78, dict(abre=9, hz=-.200), "seco"),
    (0.94, dict(hz=-.190, abre=5), "macio"),
    (1.22, "base", "macio"),
])

# SHIFT BLINK: some encolhido, sai em linha.
DASH = ch([
    (0.00, "base"),
    (0.07, dict(hz=-.190, hp=20, sp=8, cp=10, np_=-24, hyaw=0, gx=.300, gy=-.120, gz=.800, sdx=.22, sdy=.80, sdz=.55, rex=.8, rey=.8, rez=.2, mx=-.16, my=-.36, mz=1.00, mfx=.7, mfy=-.6, mfz=.3, mnx=0, mny=1, mnz=0,
                dedos=30, ry=.22, rp=34, ly=-.17, corre=16), "seco"),
    (0.16, dict(hy=-.06, hp=30, hz=-.150, mx=-.36, my=.18, mz=.90, mfx=-.3, mfy=.8, mfz=-.4, corre=46, abre=6, ry=.36, rp=58, ly=-.24), "seco"),
    (0.24, dict(corre=30, hz=-.140), "macio"),
    (0.36, "base", "macio"),
])

HURT = ch([
    (0.00, "base"),
    (0.05, dict(hy=.070, hz=-.055, hp=-9, sp=-6, cp=-12, cy=12, np_=16, ny=10, nr=8, gx=.41, gy=-.12, gz=.99, sdx=.22, sdy=-.05, mx=-.42, my=-.20, mz=1.02, mfx=-.6, mfy=-.6, mfz=.2, dedos=14, abre=9, corre=-14, lp=-10), "seco"),
    (0.14, dict(hy=.055, cp=-7, np_=8, abre=4, corre=6, lp=0), "macio"),
    (0.36, "base", "macio"),
])


def ciclo_stun(t, T=1.6):
    """Zonzo, pendurado no cajado."""
    c = dict(GUARDA)
    a = 2 * math.pi * t / T
    s, k = math.sin(a), math.cos(a)
    c.update(hz=-.115 + .008 * math.sin(2 * a), hx=.02 + .022 * s, hy=-.01, hp=7, hr=2.5 * s, sp=9, cp=11, cr=4 * s, np_=20, nr=11 * k, ny=9 * s,
             gx=.300, gy=-.310, gz=.895, sdx=.02 + .03 * s, sdy=.10, sdz=1., mx=-.29 + .02 * s, my=-.17, mz=.72, mfx=.05, mfy=-.15, mfz=-1, dedos=24, abre=2, vento=5 * k)
    return c


# MORTE: falha a perna, apoia no cajado, os joelhos batem, tomba de frente e o cajado cai junto.
DIE = ch([
    (0.00, "base"),
    (0.10, dict(hy=.06, hz=-.06, hp=-8, cp=-14, np_=-16, mx=-.12, my=-.26, mz=1.12, mfx=.8, mfy=.1, mfz=.3, mnx=0, mny=1, mnz=0, dedos=40, abre=8), "seco"),
    (0.34, dict(hy=.02, hz=-.24, hp=10, sp=10, cp=14, np_=18, gx=.29, gy=-.34, gz=.892, sdx=0, sdy=-.02, sdz=1., ry=.24, rp=42, ly=-.05, abre=4), "macio"),
    (0.52, dict(hy=.02, hz=-.430, hx=0, hyaw=0, hr=0, hp=8, sp=14, cp=18, np_=24, gz=.82, gy=-.36, sdx=.10, sdy=-.42, ry=.44, rp=78, rx=.13, ryaw=6, ly=.44, lp=78, lx=-.13, lyaw=-6, lz=0, abre=16), "cai"),
    (0.74, dict(hz=-.445, cp=22, np_=30, gz=.775, sdx=.15, sdy=-.60, abre=9, hr=3), "macio"),
    (1.02, dict(hy=-.12, hz=-.700, hp=74, hr=0, sp=6, cp=2, np_=-6, ny=38, gx=.44, gy=-.62, gz=.115, sdx=.30, sdy=-1., sdz=.02, rex=.9, rey=.3, rez=.3, ry=.93, rp=84, ly=.89, lp=80, rx=.13, lx=-.14,
                mx=-.40, my=-.58, mz=.085, mfx=-.3, mfy=-1, mfz=0, mnx=0, mny=0, mnz=-1, lex=-1, ley=.2, lez=.2, dedos=14, abre=2, pende=0), "cai"),
    (1.10, dict(hz=-.685, hp=76), "seco"),
    (1.30, dict(hz=-.700, dedos=34), "macio"),
])


CLIPES = {
    "idle": (2.4, ciclo_idle, True), "run": (T_RUN, ciclo_run, True),
    "attack": (.48, lambda t: tocar(ATTACK, t), False), "q": (.70, lambda t: tocar(Q, t), False),
    "wall": (.56, lambda t: tocar(WALL, t), False), "ult": (1.2333, lambda t: tocar(ULT, t), False),
    "dash": (.3667, lambda t: tocar(DASH, t), False), "hurt": (.3667, lambda t: tocar(HURT, t), False),
    "stun": (1.6, ciclo_stun, True), "die": (1.3, lambda t: tocar(DIE, t), False),
}


# ------------------------------------------------------------------ gravacao
def gravar_todos(rig, obs):
    dados = []
    for o in obs:
        me = o.data
        P = np.array([v.co[:] for v in me.vertices])
        nomes = [g.name for g in o.vertex_groups]
        W = [(nomes[g.group], i, g.weight) for i, v in enumerate(me.vertices) for g in v.groups]
        dados.append((o.name, P, W))
    pack = []
    for nome, P, W in dados:
        por = {}
        for o, i, w in W:
            por.setdefault(o, ([], []))
            por[o][0].append(i)
            por[o][1].append(w)
        pack.append((nome, P, {o: (np.array(i), np.array(w)) for o, (i, w) in por.items()}))

    def pele(G):
        """Menor z de cada malha na pose (confere o piso)."""
        out = {}
        for nome, P, por in pack:
            Q_ = np.zeros_like(P)
            for o, (i, w) in por.items():
                q, h = G[o]
                M = np.array(q.to_matrix())
                Q_[i] += w[:, None] * ((P[i] - np.array(H[o])) @ M.T + np.array(h))
            out[nome] = Q_[:, 2].min()
        return out

    rig.animation_data_create()
    rel = {}
    for nome, (dur, fn, ciclo) in CLIPES.items():
        nq = int(round(dur * FPS * (2 if nome == "run" else 1)))       # corrida com o dobro de amostras
        passo = dur / nq
        ctr, Gs = [], []
        for i in range(nq + 1):
            t = i * passo
            c = fn(0.0 if ciclo and i == nq else t)
            Gs.append(resolver(c))
            ctr.append(c)
        # tecido: suaviza no tempo e atrasa a barra
        k = len(ctr)
        ang = {}
        for cad in CAD:
            a = np.array([c["_ang"][cad][0] for c in ctr])
            nd = np.array([c["_ang"][cad][1] for c in ctr])
            so_ = np.array([c["_ang"][cad][2] for c in ctr])

            def suav(x, s):
                j = np.arange(-6, 7)
                g = np.exp(-(j / s) ** 2 / 2)
                g /= g.sum()
                idx = (np.arange(k)[:, None] + j)
                idx = idx % (k - 1) if ciclo else np.clip(idx, 0, k - 1)
                return (x[idx] * g).sum(1)
            s = 1.5 * (2 if nome == "run" else 1)
            a1 = np.maximum(suav(a, s), nd * .97)
            lag = np.roll(so_, 2) if ciclo else np.r_[so_[:1], so_[:1], so_[:-2]]
            a2 = np.maximum(suav(lag * .55 + a1 * .30, s * 1.2), nd * .88)
            ang[cad] = (a1, a2)
        act = bpy.data.actions.new(nome)
        act.use_fake_user = True
        rig.animation_data.action = act
        rot_ant = {}
        piso, erro, corr, onde = 9, 0, 0, None
        for i, G in enumerate(Gs):
            aplicar_tecido(G, {c: (ang[c][0][i], ang[c][1][i]) for c in CAD}, nome == "die")
            z = pele(G)
            m = min(z.values())
            if m < 0:                                  # sobe o minimo para nada furar o piso
                for o in G:
                    G[o] = (G[o][0], G[o][1] + Vector((0, 0, -m)))
                corr = max(corr, -m)
                m = 0
            if m < piso:
                piso, onde = m, (min(z, key=z.get), i)
            erro = max(erro, ctr[i]["_erro"])
            for o in ORDEM:
                pb = rig.pose.bones[o]
                pb.rotation_mode = "QUATERNION"
                q, h = G[o]
                rep = pb.bone.matrix_local
                glob = Matrix.Translation(h) @ (q.to_matrix() @ rep.to_3x3()).to_4x4()
                pai = pb.parent
                if pai:
                    qp, hp = G[pai.name]
                    gp = Matrix.Translation(hp) @ (qp.to_matrix() @ pai.bone.matrix_local.to_3x3()).to_4x4()
                    loc = (gp @ (pai.bone.matrix_local.inverted() @ rep)).inverted() @ glob
                else:
                    loc = rep.inverted() @ glob
                r = loc.to_quaternion()
                if o in rot_ant and r.dot(rot_ant[o]) < 0:
                    r = -r
                rot_ant[o] = r.copy()
                pb.rotation_quaternion = r
                fr = i * passo * FPS
                pb.keyframe_insert("rotation_quaternion", frame=fr)
                if o in ("hips", "Root"):
                    pb.location = loc.to_translation()
                    pb.keyframe_insert("location", frame=fr)
        rel[nome] = {"duracao_s": round(dur, 3), "impacto_s": IMPACTO.get(nome), "loop": ciclo, "menor_z_m": round(float(piso), 4), "folga_da_pegada_m": round(float(erro), 4)}
        print("clipe %-7s %.2fs piso %.3f folga da pegada %.4f correcao %.3f %s" % (nome, dur, piso, erro, corr, onde))
        rig.animation_data.action = None
    for pb in rig.pose.bones:
        pb.matrix_basis = Matrix()
    return rel
