"""Ossos do Nocthar em repouso (pose A), no espaco do jogo: x lado, y altura, z frente.
Convencao do repo: o lado +x chama ".R" e o lado -x chama ".L" (arena3d/kaykit_retarget.gd).
O orbe fica na mao ".L", que e a mao direita de quem olha pelo personagem, igual ao sheet.
"""
import numpy as np

R = {}          # nome -> (cabeca, ponta, pai)


def osso(nome, cabeca, ponta, pai):
    R[nome] = (np.array(cabeca, float), np.array(ponta, float), pai)


osso("root", (0, 0, 0), (0, .2, 0), None)
osso("hips", (0, .93, 0), (0, 1.05, 0), "root")
osso("spine", (0, 1.05, 0), (0, 1.22, 0), "hips")
osso("chest", (0, 1.22, 0), (0, 1.47, 0), "spine")
osso("neck", (0, 1.47, -.01), (0, 1.56, 0), "chest")
osso("head", (0, 1.56, 0), (0, 1.86, 0), "neck")
osso("hairB_1", (0, 1.76, -.10), (0, 1.64, -.17), "head")
osso("hairL_1", (-.10, 1.76, -.02), (-.15, 1.64, -.03), "head")
osso("hairR_1", (.10, 1.76, -.02), (.15, 1.64, -.03), "head")

# mao: eixo do braco, eixo da largura (polegar para a frente) e normal da palma
MAO = {}
ESC_MAO = 1.22
for lado, s in (("R", 1), ("L", -1)):
    ombro = np.array((s * .215, 1.425, -.012))
    cot = ombro + np.array((s * .185, -.200, -.012))
    pulso = cot + np.array((s * .150, -.185, .040))
    d = (pulso - cot) / np.linalg.norm(pulso - cot)
    osso("clavicula." + lado, (s * .05, 1.43, 0), ombro, "chest")
    osso("upper_arm." + lado, ombro, cot, "clavicula." + lado)
    osso("forearm." + lado, cot, pulso, "upper_arm." + lado)
    larg = np.array((0, 0, 1.0))
    larg -= d * (larg @ d)
    larg /= np.linalg.norm(larg)
    normal = np.cross(d, larg) * s           # aponta para o corpo / para baixo
    if normal[1] > 0:
        normal = -normal
    osso("hand." + lado, pulso, pulso + d * .10 * ESC_MAO, "forearm." + lado)
    MAO[lado] = (pulso, d, larg, normal)
    e = ESC_MAO
    for nome, w, c in (("indicador", .036, 1.0), ("medio", .012, 1.08), ("anelar", -.012, 1.0), ("minimo", -.036, .84)):
        b = pulso + d * .092 * e + larg * w * e
        m = b + d * .044 * c * e
        osso("dedo_%s_1.%s" % (nome, lado), b, m, "hand." + lado)
        osso("dedo_%s_2.%s" % (nome, lado), m, m + d * .042 * c * e, "dedo_%s_1.%s" % (nome, lado))
    b = pulso + d * .030 * e + larg * .040 * e + normal * .010 * e
    dp = d * .62 + larg * .62 + normal * .30
    dp /= np.linalg.norm(dp)
    osso("polegar_1." + lado, b, b + dp * .042 * e, "hand." + lado)
    osso("polegar_2." + lado, b + dp * .042 * e, b + dp * .082 * e, "polegar_1." + lado)

    osso("thigh." + lado, (s * .098, .91, 0), (s * .108, .50, .012), "hips")
    osso("shin." + lado, (s * .108, .50, .012), (s * .112, .105, -.022), "thigh." + lado)
    osso("foot." + lado, (s * .112, .105, -.022), (s * .125, .035, .115), "shin." + lado)
    osso("toe." + lado, (s * .125, .035, .115), (s * .130, .03, .205), "foot." + lado)

# cetro do eclipse: barra do crescente atravessa a palma da mao ".L"
BARRA_R = .021
RC = .205                                     # raio da linha do crescente
ORBE_R = .132
p, d, larg, nrm = MAO["L"]
SOQUETE = p + d * .058 * ESC_MAO + nrm * (.019 * ESC_MAO + BARRA_R)
CENTRO_ORBE = SOQUETE + nrm * RC
osso("cetro", SOQUETE, SOQUETE + nrm * .10, "hand.L")
osso("orbe", CENTRO_ORBE, CENTRO_ORBE + nrm * .10, "cetro")

# capa: tres colunas presas nas costas, tres elos cada
CAPA_Y = (1.40, 1.06, .72, .24)
CAPA_Z = (-.15, -.235, -.31, -.41)
for nome, x in (("L", -.24), ("C", 0), ("R", .24)):
    for i in range(3):
        ab = 1 + .28 * i
        osso("cape%s_%d" % (nome, i + 1), (x * ab, CAPA_Y[i], CAPA_Z[i]), (x * (ab + .28), CAPA_Y[i + 1], CAPA_Z[i + 1]),
             "chest" if i == 0 else "cape%s_%d" % (nome, i))

# saia do casaco: seis colunas em volta do quadril e o tabardo na frente
SAIA_Y = (1.03, .74, .43)
SAIA_RX = (.165, .265, .350)
SAIA_RZ = (.130, .225, .305)
AZIMUTE = dict(FR=38, R=90, BR=145, BL=-145, L=-90, FL=-38)
for nome, g in AZIMUTE.items():
    s, c = np.sin(np.radians(g)), np.cos(np.radians(g))
    for i in range(2):
        osso("coat%s_%d" % (nome, i + 1), (s * SAIA_RX[i], SAIA_Y[i], c * SAIA_RZ[i]),
             (s * SAIA_RX[i + 1], SAIA_Y[i + 1], c * SAIA_RZ[i + 1]), "hips" if i == 0 else "coat%s_1" % nome)
for i in range(2):
    osso("tunicaF_%d" % (i + 1), (0, SAIA_Y[i], SAIA_RZ[i] + .02), (0, SAIA_Y[i + 1], SAIA_RZ[i + 1] + .02),
         "hips" if i == 0 else "tunicaF_1")

ORDEM = list(R)
