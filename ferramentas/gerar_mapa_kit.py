#!/usr/bin/env python3
"""Gera data/mapa_ilha_kit.json: kit modular do mapa (pecas reutilizaveis +
instancias), dirigido por dados. Quem monta no jogo e arena3d/mapa_kit.gd,
que agrupa as subpartes por geometria/material em MultiMesh.

Uso: python3 ferramentas/gerar_mapa_kit.py
Editar o layout: mexer nas listas de instancias aqui e rodar de novo, ou
editar o JSON direto (o jogo so le o JSON). Pecas novas: adicionar em PECAS
com subpartes {geo, mat, pos, tam, rot} e instanciar.

Regra desta fatia (mapa definitivo parte 1): peca de cenario fica FORA da
area jogavel (66 x 54 m) ou sobre "vazio" ja bloqueado, para nao criar
colisao invisivel nem parede falsa. Excecao: moita, que e andavel e esconde
(gameplay le as posicoes daqui). Colisao dos solidos segue em mapa_ilha.gd.
"""
import json
import math
import os

# ---------------------------------------------------------------- pecas
# Origem no chao, centro da base. Frente para +Z (sul, lado da camera).
# geo: caixa | cilindro | cone | esfera (unidade 1 m, tam = escala em metros)
# mat: nome resolvido por mapa_ilha._mat()
def sub(geo, mat, pos, tam, rot=(0, 0, 0)):
    return {"geo": geo, "mat": mat, "pos": list(pos), "tam": list(tam),
            "rot": list(rot)}

PECAS = {
    "casa": {"descricao": "Casa terracota do distrito (concept: reboco creme, telha vermelha, filete dourado)", "subpartes": [
        sub("caixa", "pedra_mural", (0, 0.25, 0), (4.6, 0.5, 3.8)),
        sub("caixa", "reboco_ilha", (0, 1.6, 0), (4.2, 2.2, 3.4)),
        sub("caixa", "madeira", (-2.05, 1.6, 1.65), (0.24, 2.2, 0.24)),
        sub("caixa", "madeira", (2.05, 1.6, 1.65), (0.24, 2.2, 0.24)),
        sub("caixa", "madeira", (-2.05, 1.6, -1.65), (0.24, 2.2, 0.24)),
        sub("caixa", "madeira", (2.05, 1.6, -1.65), (0.24, 2.2, 0.24)),
        sub("caixa", "madeira", (0, 1.3, 1.72), (0.95, 1.7, 0.1)),
        sub("caixa", "vitral", (-1.35, 1.85, 1.72), (0.75, 0.85, 0.08)),
        sub("caixa", "vitral", (1.35, 1.85, 1.72), (0.75, 0.85, 0.08)),
        sub("caixa", "telha_ilha", (0, 3.32, -0.92), (5.0, 0.18, 2.35), (-32, 0, 0)),
        sub("caixa", "telha_ilha", (0, 3.32, 0.92), (5.0, 0.18, 2.35), (32, 0, 0)),
        sub("caixa", "bronze", (0, 3.95, 0), (5.1, 0.22, 0.36)),
        sub("caixa", "pedra_mural", (1.45, 3.85, -0.6), (0.5, 1.0, 0.5)),
    ]},
    "templo": {"descricao": "Templo de esquina: plataforma, colunas, frontao terracota, estandarte carmesim e sol dourado", "subpartes": [
        sub("caixa", "pedra_mural", (0, 0.3, 0), (6.2, 0.6, 5.2)),
        sub("caixa", "marmore_ilha", (0, 0.68, 0), (5.6, 0.18, 4.6)),
        sub("caixa", "pedra_mural", (0, 0.18, 3.0), (2.6, 0.36, 0.9)),
        sub("cilindro", "marmore_ilha", (-2.4, 2.35, 1.7), (0.64, 3.2, 0.64)),
        sub("cilindro", "marmore_ilha", (2.4, 2.35, 1.7), (0.64, 3.2, 0.64)),
        sub("cilindro", "marmore_ilha", (-2.4, 2.35, -1.7), (0.64, 3.2, 0.64)),
        sub("cilindro", "marmore_ilha", (2.4, 2.35, -1.7), (0.64, 3.2, 0.64)),
        sub("caixa", "bronze", (-2.4, 4.02, 1.7), (0.85, 0.18, 0.85)),
        sub("caixa", "bronze", (2.4, 4.02, 1.7), (0.85, 0.18, 0.85)),
        sub("caixa", "bronze", (-2.4, 4.02, -1.7), (0.85, 0.18, 0.85)),
        sub("caixa", "bronze", (2.4, 4.02, -1.7), (0.85, 0.18, 0.85)),
        sub("caixa", "reboco_ilha", (0, 2.2, -0.6), (4.4, 2.9, 2.6)),
        sub("caixa", "pedra_mural", (0, 4.32, 0), (6.5, 0.45, 5.5)),
        sub("caixa", "telha_ilha", (0, 4.95, -1.25), (6.7, 0.18, 3.1), (-30, 0, 0)),
        sub("caixa", "telha_ilha", (0, 4.95, 1.25), (6.7, 0.18, 3.1), (30, 0, 0)),
        sub("caixa", "bronze", (0, 5.72, 0), (6.8, 0.24, 0.4)),
        sub("caixa", "carmesim", (0, 2.6, 2.62), (1.05, 1.9, 0.07)),
        sub("esfera", "bronze", (0, 4.32, 2.82), (0.62, 0.62, 0.2)),
    ]},
    "portao": {"descricao": "Portao carmesim de borda (concept: pilares de pedra, lintel, estandarte e sol)", "subpartes": [
        sub("caixa", "pedra_mural", (-1.95, 1.7, 0), (0.75, 3.4, 0.75)),
        sub("caixa", "pedra_mural", (1.95, 1.7, 0), (0.75, 3.4, 0.75)),
        sub("caixa", "bronze", (-1.95, 3.5, 0), (0.95, 0.2, 0.95)),
        sub("caixa", "bronze", (1.95, 3.5, 0), (0.95, 0.2, 0.95)),
        sub("caixa", "pedra_mural", (0, 3.85, 0), (5.0, 0.55, 0.9)),
        sub("caixa", "telha_ilha", (0, 4.3, 0), (5.3, 0.2, 1.5)),
        sub("caixa", "bronze", (0, 4.48, 0), (5.35, 0.14, 0.34)),
        sub("caixa", "carmesim", (0, 2.45, 0.5), (1.15, 2.1, 0.07)),
        sub("esfera", "bronze", (0, 3.85, 0.52), (0.66, 0.66, 0.2)),
        sub("esfera", "bronze", (-1.95, 3.85, 0), (0.44, 0.44, 0.44)),
        sub("esfera", "bronze", (1.95, 3.85, 0), (0.44, 0.44, 0.44)),
    ]},
    "muro_baixo": {"descricao": "Trecho de muralha baixa perimetral com topo claro (3 m)", "subpartes": [
        sub("caixa", "pedra_mural", (0, 0.5, 0), (3.0, 1.0, 0.55)),
        sub("caixa", "marmore_ilha", (0, 1.08, 0), (3.16, 0.17, 0.72)),
    ]},
    "poste_dourado": {"descricao": "Poste de pedra com esfera dourada (concept: bolas de ouro na muralha)", "subpartes": [
        sub("caixa", "pedra_mural", (0, 0.62, 0), (0.44, 1.25, 0.44)),
        sub("caixa", "marmore_ilha", (0, 1.32, 0), (0.58, 0.16, 0.58)),
        sub("esfera", "bronze", (0, 1.66, 0), (0.5, 0.5, 0.5)),
    ]},
    "arvore": {"descricao": "Arvore de copa redonda em massas (concept: verde vivo agrupado)", "subpartes": [
        sub("cilindro", "madeira", (0, 1.1, 0), (0.56, 2.2, 0.56)),
        sub("esfera", "copa_ilha", (0, 3.1, 0), (3.1, 2.3, 3.1)),
        sub("esfera", "copa_ilha", (-0.95, 2.55, 0.35), (2.0, 1.6, 2.0)),
        sub("esfera", "copa_ilha", (0.95, 2.6, -0.3), (2.1, 1.7, 2.1)),
        sub("esfera", "moita_clara", (0.25, 3.75, 0.55), (1.7, 1.3, 1.7)),
    ]},
    "pinheiro": {"descricao": "Pinheiro de borda (concept: coniferas nos cantos da ilha)", "subpartes": [
        sub("cilindro", "madeira", (0, 0.8, 0), (0.44, 1.6, 0.44)),
        sub("cone", "moita", (0, 2.3, 0), (2.5, 2.4, 2.5)),
        sub("cone", "moita", (0, 3.6, 0), (1.9, 2.2, 1.9)),
        sub("cone", "moita_clara", (0, 4.8, 0), (1.25, 1.9, 1.25)),
    ]},
    "moita": {"descricao": "Moita andavel que esconde (gameplay le posicao e tamanho da instancia; unidade 1x1 m)", "subpartes": [
        sub("esfera", "moita", (0, 0.42, 0), (0.72, 0.62, 0.72)),
        sub("esfera", "moita_clara", (-0.28, 0.36, 0.14), (0.52, 0.46, 0.52)),
        sub("esfera", "moita", (0.28, 0.38, -0.12), (0.56, 0.5, 0.56)),
        sub("esfera", "moita", (-0.14, 0.34, -0.26), (0.48, 0.42, 0.48)),
        sub("esfera", "moita_clara", (0.16, 0.55, 0.2), (0.46, 0.42, 0.46)),
        sub("esfera", "moita", (0.02, 0.3, 0.3), (0.44, 0.38, 0.44)),
        sub("esfera", "moita_clara", (-0.3, 0.5, -0.2), (0.4, 0.38, 0.4)),
    ]},
    "sebe": {"descricao": "Sebe de jardim (caixa verde com topo em massas)", "subpartes": [
        sub("caixa", "moita", (0, 0.45, 0), (2.7, 0.9, 0.75)),
        sub("esfera", "moita_clara", (-0.8, 0.95, 0), (1.1, 0.7, 0.85)),
        sub("esfera", "moita", (0.15, 1.0, 0), (1.2, 0.75, 0.9)),
        sub("esfera", "moita_clara", (0.95, 0.92, 0), (1.0, 0.65, 0.8)),
    ]},
    "pedra_jardim": {"descricao": "Pedra de jardim com topo claro", "subpartes": [
        sub("esfera", "pedra_mural", (0, 0.32, 0), (1.35, 0.75, 1.1)),
        sub("caixa", "marmore_ilha", (0, 0.68, 0), (0.95, 0.16, 0.8)),
    ]},
}

# pecas de modelo: GLB livre (CC0) transformado para a paleta solar,
# ver docs/assets-livres-manifesto.md e ferramentas/transformar_assets_livres.py
PECAS["arvore_solar"] = {"descricao": "Arvore de modelo CC0 recolorida (base Kenney tree_default)", "modelo": "res://assets/arena3d/kit_livre/arvore_solar.glb", "subpartes": []}
PECAS["pinheiro_solar"] = {"descricao": "Pinheiro de modelo CC0 recolorido (base Kenney tree_cone)", "modelo": "res://assets/arena3d/kit_livre/pinheiro_solar.glb", "subpartes": []}
PECAS["rocha_solar"] = {"descricao": "Rocha de pedra marfim de modelo CC0 recolorido (base Kenney rock_largeA)", "modelo": "res://assets/arena3d/kit_livre/rocha_solar.glb", "subpartes": []}
PECAS["arbusto_solar"] = {"descricao": "Arbusto de modelo CC0 recolorido (base Kenney plant_bushLarge)", "modelo": "res://assets/arena3d/kit_livre/arbusto_solar.glb", "subpartes": []}

# ------------------------------------------------------------- instancias
INST = []
def inst(peca, x, z, rot=0.0, escala=1.0):
    INST.append({"peca": peca, "x": round(x, 2), "z": round(z, 2),
                 "rot": round(rot, 1), "escala": escala})

LARG, PROF = 66.0, 54.0          # area jogavel atual (colisao congelada)
MX, MZ = LARG / 2 + 1.2, PROF / 2 + 1.2   # linha da muralha perimetral

# muralha baixa em volta, com vaos nos portoes (centros) e nas bocas dos
# canais norte/sul (x perto de +-9,4, onde a agua sai da ilha)
def vao(x, z):
    if abs(z) > MZ - 0.1 and (abs(x) < 2.9 or abs(abs(x) - 9.4) < 2.7):
        return True
    if abs(x) > MX - 0.1 and abs(z) < 2.9:
        return True
    return False

passo = 3.05
x = -MX + 1.6
while x <= MX - 1.5:
    for z in (-MZ, MZ):
        if not vao(x, z):
            inst("muro_baixo", x, z)
    x += passo
z = -MZ + 1.6
while z <= MZ - 1.5:
    for x in (-MX, MX):
        if not vao(x, z):
            inst("muro_baixo", x, z, rot=90)
    z += passo
# postes dourados a cada 3 trechos e nos cantos
for sx in (-1, 1):
    for sz in (-1, 1):
        inst("poste_dourado", sx * MX, sz * MZ)
x = -MX + 1.6 + passo * 3
while x <= MX - 1.5:
    for z in (-MZ, MZ):
        if not vao(x, z):
            inst("poste_dourado", x, z)
    x += passo * 3
z = -MZ + 1.6 + passo * 3
while z <= MZ - 1.5:
    for x in (-MX, MX):
        if not vao(x, z):
            inst("poste_dourado", x, z)
    z += passo * 3

# portoes nos 4 centros, frente para dentro
inst("portao", 0, -MZ, rot=0)
inst("portao", 0, MZ, rot=180)
inst("portao", -MX, 0, rot=90)
inst("portao", MX, 0, rot=-90)

# casas do distrito externo, frente para a arena
for i, x in enumerate((-26, -19.5, 19.5, 26)):
    inst("casa", x, -31.8, rot=0, escala=[1.05, 1.0, 0.95, 1.12][i])
    inst("casa", x, 31.8, rot=180, escala=[0.95, 1.1, 1.05, 1.0][i])
for i, z in enumerate((-16.5, 16.5)):
    inst("casa", -38.0, z, rot=90, escala=[1.0, 1.12][i])
    inst("casa", 38.0, z, rot=-90, escala=[1.12, 0.95][i])

# templos nos cantos, frente para o centro
for sx in (-1, 1):
    for sz in (-1, 1):
        rot = math.degrees(math.atan2(-sx * 36.5, -sz * 30.5))
        inst("templo", sx * 36.5, sz * 30.5, rot=rot, escala=1.05)

# vegetacao de borda: anel eliptico fora da muralha, sem tapar portoes/casas
semente = 7
def ruido():
    global semente
    semente = (semente * 1103515245 + 12345) % 2147483648
    return semente / 2147483648

for k in range(44):
    ang = k / 44 * math.tau + (ruido() - 0.5) * 0.09
    rx, rz = 41.5 + ruido() * 3.5, 35.0 + ruido() * 3.0
    x, z = math.cos(ang) * rx, math.sin(ang) * rz
    if abs(x) < 4.5 or abs(z) < 4.5:
        continue  # eixo dos portoes livre
    esc = round(0.85 + ruido() * 0.5, 2)
    if k % 3 == 0:
        inst("pinheiro_solar", x, z, rot=ruido() * 360, escala=round(esc * 3.1, 2))
    elif k % 2 == 0:
        inst("arvore_solar", x, z, rot=ruido() * 360, escala=round(esc * 2.7, 2))
    else:
        inst("arvore", x, z, rot=ruido() * 360, escala=esc)
# arvores entre casas e muralha
for x, z in [(-22.7, -30.2), (22.7, -30.2), (-22.7, 30.2), (22.7, 30.2),
             (-36.4, -8), (-36.4, 8), (36.4, -8), (36.4, 8),
             (-13, -30.4), (13, -30.4), (-13, 30.4), (13, 30.4)]:
    inst("arvore_solar", x, z, rot=ruido() * 360, escala=round((0.8 + ruido() * 0.35) * 2.7, 2))
# cantos "vazio" dentro do retangulo: ja bloqueados, vegetacao honesta
for sx in (-1, 1):
    for sz in (-1, 1):
        inst("pinheiro_solar", sx * 30.8, sz * 24.8, escala=3.3)
        inst("arvore", sx * 28.6, sz * 25.6, escala=0.85)
        inst("pedra_jardim", sx * 31.6, sz * 22.6, rot=sx * 20)
        inst("arbusto_solar", sx * 29.8, sz * 22.7, rot=90 if sx * sz > 0 else 0, escala=4.6)
inst("arvore_solar", -32.0, -13.5, escala=2.6)   # vazio oeste
inst("arvore_solar", 32.0, 13.5, escala=2.6)     # vazio leste
inst("sebe", -32.0, -10.8, rot=90)
inst("sebe", 32.0, 10.8, rot=90)
# pedras e sebes de jardim fora da muralha, perto dos portoes
for x, z, r in [(-4.6, -29.6, 15), (4.6, -29.6, -20), (-4.6, 29.6, -10),
                (4.6, 29.6, 25), (-35.6, -4.6, 40), (-35.6, 4.6, -30),
                (35.6, -4.6, -15), (35.6, 4.6, 35)]:
    inst("rocha_solar", x, z, rot=r, escala=3.4)

# moitas de gameplay: mesmas posicoes/tamanhos de ILHA_MOITAS (mapa_ilha.gd)
for x, z, l, p in [(-24.0, -22.5, 3.6, 2.6), (-20.0, -13.0, 3.4, 2.6),
                   (-27.0, -9.5, 3.6, 2.6), (-12.5, 9.0, 3.0, 2.4),
                   (12.0, -9.5, 3.0, 2.4), (29.0, 4.0, 3.0, 2.4),
                   (-29.0, -1.5, 3.0, 2.4)]:
    inst("moita", x, z, escala=[l, 1.0, p])

# ------------------------------------------------- chao 3D modular
# Jogo 3D: o chao e feito de pecas modulares (lajes, disco, aneis, raios),
# imagem so entra como textura dos materiais. Zoneamento do concept:
# praca solar, faixa do muro, rua anel 1, jardins, rua anel 2, distrito e
# avenidas radiais ate as pontes (posicoes de CANAIS/PONTES de mapa_ilha.gd).
PECAS["laje_pedra"] = {"descricao": "Laje de rua/praca 2x2 m, textura de marmore", "subpartes": [
    sub("caixa", "marmore_ilha", (0, -0.03, 0), (1.97, 0.14, 1.97))]}
PECAS["laje_pedra_quente"] = {"descricao": "Laje de pedra quente 2x2 m (anel 2 e distrito)", "subpartes": [
    sub("caixa", "arenito", (0, -0.03, 0), (1.97, 0.14, 1.97))]}
PECAS["laje_grama"] = {"descricao": "Laje de grama 2x2 m (jardins e distrito)", "subpartes": [
    sub("caixa", "grama_ilha", (0, -0.03, 0), (1.97, 0.14, 1.97))]}
PECAS["laje_grama_clara"] = {"descricao": "Laje de grama clara 2x2 m (variacao dos jardins)", "subpartes": [
    sub("caixa", "grama_clara", (0, -0.03, 0), (1.97, 0.14, 1.97))]}
PECAS["laje_terra"] = {"descricao": "Laje de terra batida 2x2 m (manchas do distrito)", "subpartes": [
    sub("caixa", "terra_ilha", (0, -0.03, 0), (1.97, 0.14, 1.97))]}
PECAS["praca_solar"] = {"descricao": "Disco da praca solar com faixa do muro baixo e aneis de bronze (simbolo em 3D)", "subpartes": [
    sub("cilindro", "pedra_mural", (0, -0.02, 0), (17.9, 0.14, 17.9)),
    sub("anel", "bronze", (0, 0.06, 0), (17.7, 1.6, 17.7)),
    sub("cilindro", "marmore_ilha", (0, 0.01, 0), (16.4, 0.18, 16.4)),
    sub("anel", "bronze", (0, 0.11, 0), (15.7, 1.6, 15.7)),
    sub("anel", "bronze", (0, 0.11, 0), (11.3, 1.6, 11.3)),
    sub("anel", "bronze", (0, 0.11, 0), (4.6, 1.6, 4.6)),
]}
PECAS["raio_solar"] = {"descricao": "Raio do simbolo solar em bronze, peca radial da praca", "subpartes": [
    sub("caixa", "bronze", (0, 0.11, 0), (2.7, 0.05, 0.3))]}

CANAIS = [
    [[-9.4, -27.5], [-12.7, -18.7], [-14.1, -11.7], [-13.8, -3.1], [-13.0, 0.0], [-9.2, 12.1], [-7.7, 18.9], [-9.4, 27.5]],
    [[9.4, -27.5], [13.3, -16.7], [15.5, -7.8], [13.3, 0.0], [11.8, 4.7], [7.8, 20.6], [8.3, 27.5]],
]
PONTES = [[0, -18.7], [0, -3.1], [0, 18.9], [1, -16.7], [1, 4.7], [1, 20.6]]
def x_canal(pts, z):
    for a, b in zip(pts, pts[1:]):
        if a[1] <= z <= b[1]:
            t = (z - a[1]) / max(0.001, b[1] - a[1])
            return a[0] + (b[0] - a[0]) * t
    return pts[-1][0] if z > 0 else pts[0][0]
RADIAIS = []
for ci, z in PONTES:
    bx = x_canal(CANAIS[ci], z)
    comp = math.hypot(bx, z)
    RADIAIS.append((bx / comp, z / comp))
VAZIOS = [(28, 22, 33, 27), (-33, 22, -28, 27), (28, -27, 33, -22), (-33, -27, -28, -22),
          (16.5, -27, 23.5, -25), (-23.5, 25, -16.5, 27), (-33, -16.5, -31, -10.5), (31, 10.5, 33, 16.5)]

def ruido2(x, z):
    v = math.sin(x * 12.9898 + z * 78.233) * 43758.5453
    return v - math.floor(v)

inst("praca_solar", 0, 0)
for k in range(12):
    ang = k / 12 * math.tau
    inst("raio_solar", math.cos(ang) * 3.95, math.sin(ang) * 3.95,
         rot=-math.degrees(ang))
for gx in range(-32, 33, 2):
    for gz in range(-26, 27, 2):
        x, z = gx + 1.0, gz + 1.0   # centro da laje 2x2
        d = math.hypot(x, z)
        if d < 8.8:
            continue                 # disco da praca cobre
        if any(abs(x - x_canal(c, z)) < 2.9 for c in CANAIS):
            continue                 # canal e pontes sao pecas proprias
        if any(a <= x <= b and c <= z <= e for a, c, b, e in VAZIOS):
            continue                 # vazio da ilha, sem chao
        re = math.hypot(x / 33.0, z / 27.0) + (ruido2(x, z) - 0.5) * 0.03
        avenida = any(x * ux + z * uz > 0 and abs(x * uz - z * ux) < 2.3
                      for ux, uz in RADIAIS)
        n = ruido2(x * 0.7, z * 0.7)
        if avenida or re < 0.44:
            peca = "laje_pedra"
        elif re < 0.63:
            peca = "laje_grama_clara" if n > 0.72 else "laje_grama"
        elif re < 0.75:
            peca = "laje_pedra_quente"
        elif n > 0.88:
            peca = "laje_terra"
        else:
            peca = "laje_grama_clara" if n < 0.25 else "laje_grama"
        inst(peca, x, z, rot=90 if ruido2(z, x) > 0.5 else 0)


dados = {
    "_LEIA": "Kit modular do mapa Ilha-Templo (mapa definitivo parte 1, concept Art Master 12/12/2026). pecas: definicoes reutilizaveis em subpartes {geo: caixa|cilindro|cone|esfera, mat: nome em mapa_ilha._mat, pos/tam em metros, rot em graus}. instancias: {peca, x, z, rot (graus, frente +Z), escala (numero ou [x,y,z])}. arena3d/mapa_kit.gd monta tudo em MultiMesh agrupado por geometria+material. Cenario fica fora da area jogavel 66x54 ou sobre vazio bloqueado; moita e a excecao andavel e o gameplay le posicao/tamanho daqui. Gerado por ferramentas/gerar_mapa_kit.py, pode editar a mao.",
    "versao": 2,
    "pecas": PECAS,
    "instancias": INST,
}

destino = os.path.join(os.path.dirname(__file__), "..", "data", "mapa_ilha_kit.json")
with open(destino, "w", encoding="utf-8") as f:
    json.dump(dados, f, ensure_ascii=False, indent=1)
contagem = {}
for i in INST:
    contagem[i["peca"]] = contagem.get(i["peca"], 0) + 1
print("gravado", os.path.normpath(destino), len(INST), "instancias", contagem)
