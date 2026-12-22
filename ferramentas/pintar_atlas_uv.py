#!/usr/bin/env python3
# Pintura handpainted do Atlas por UV organico nomeado, sem procedural.
#
# Entrada: o atlas.glb aprovado (pacote morte em pedras, die de 1,6 s),
# 847 primitivas de cor chapada, sem UV e sem textura.
# Saida: mesmo modelo com TEXCOORD_0, uma textura 2048 pintada a mao
# (pintura_atlas.png, editavel trocando o arquivo) e dois materiais.
#
# Regras que este script obedece, na palavra do Christopher:
# - nada de pintura procedural: sem random, sem ruido, sem gradiente
#   algoritmico. Cada pincelada abaixo e autoral, com coordenada e cor
#   escolhidas forma a forma.
# - UV organico legivel: uma ilha nomeada por peca, frente e costas
#   separadas, rosto aberto reconhecivel no mapa, para ele corrigir e
#   pintar por cima depois.
# - Atlas e perfeito: posicao, normal, no, hierarquia e animacao nao
#   mudam um milimetro. Fissura com carving, selo em relevo extrudado e
#   quina chanfrada ja existem na forma e ficam intactos; a pintura so
#   reforca sombra, fio de luz e desgaste desenhado nas quinas.
#
# Uso: python3 pintar_atlas_uv.py [atlas_sem_uv.glb] [pasta_saida]
# ---- aviso: gerador antigo ----
# O Atlas atual sai de ferramentas/atlas/gerar.py. Este script é da versão anterior e
# escreveria por cima do modelo novo; só roda se for pedido com --antigo.
import sys as _sys
if "--antigo" not in _sys.argv:
    _sys.exit("Gerador antigo do Atlas. Use: python3 ferramentas/atlas/gerar.py (ou --antigo se for isso mesmo).")
_sys.argv.remove("--antigo")

import json, math, os, struct, sys
from PIL import Image, ImageDraw

AQUI = os.path.dirname(os.path.abspath(__file__))
ENTRADA = sys.argv[1] if len(sys.argv) > 1 else os.path.join(
    AQUI, "..", "assets", "atlas", "3d", "atlas.glb")
SAIDA = sys.argv[2] if len(sys.argv) > 2 else os.path.join(
    AQUI, "..", "assets", "atlas", "3d")
TAM = 2048
# Glow ciano das fissuras, numeros modulares em data/atlas_glow_fissuras.json
# para o Christopher ajustar sem mexer no codigo.
GLOW_PADRAO = {"intensidade_glow": 1.0, "intensidade_olhos": 1.0,
               "cor_nucleo": [220, 255, 255], "cor_halo": [64, 224, 255],
               "largura_halo_px": 14, "largura_nucleo_px": 3,
               "vazamento_juntas": 0.55, "vazamento_peito": 0.7}
_caminho_glow = os.path.join(SAIDA, "..", "..", "..", "data",
                             "atlas_glow_fissuras.json")
GLOW = dict(GLOW_PADRAO)
if os.path.exists(_caminho_glow):
    with open(_caminho_glow) as _f:
        GLOW.update({k: v for k, v in json.load(_f).items() if k in GLOW})
# Ouro metalico da moldura, do suporte e dos aneis da esfera, numeros
# modulares em data/atlas_ouro_metalico.json.
OURO_PADRAO = {"metalicidade": 1.0, "rugosidade_polido": 0.22,
               "rugosidade_desgaste_quina": 0.48,
               "cor_bronze_sombra": [116, 66, 16],
               "cor_ouro": [214, 154, 38],
               "cor_ouro_luz": [255, 216, 104],
               "cor_desgaste_quina": [255, 240, 182]}
_caminho_ouro = os.path.join(SAIDA, "..", "..", "..", "data",
                             "atlas_ouro_metalico.json")
OURO = dict(OURO_PADRAO)
if os.path.exists(_caminho_ouro):
    with open(_caminho_ouro) as _f:
        OURO.update({k: v for k, v in json.load(_f).items() if k in OURO})

# Layout das ilhas no mapa 2048: linhas com altura e pecas por linha.
# Cabeca, torso e esfera ganham a maior area; o resto divide igual.
LINHAS = [
    (520, ["cabeca", "torso", "esfera"]),
    (420, ["toga_torso", "ombro_esq", "ombro_dir", "suporte"]),
    (420, ["quadril", "toga_quadril", "punho_esq", "punho_dir"]),
    (344, ["cotovelo_esq", "cotovelo_dir", "coxa_esq", "coxa_dir"]),
    (344, ["joelho_esq", "joelho_dir", "pe_esq", "pe_dir"]),
]
NOME_PT = {
    "cabeca": "cabeca (rosto e barba)", "torso": "torso (selo dourado)",
    "esfera": "esfera azul do ceu", "toga_torso": "toga do torso",
    "ombro_esq": "ombro esquerdo", "ombro_dir": "ombro direito",
    "suporte": "suporte da esfera", "quadril": "quadril",
    "toga_quadril": "toga da cintura", "punho_esq": "punho esquerdo",
    "punho_dir": "punho direito", "cotovelo_esq": "cotovelo esquerdo",
    "cotovelo_dir": "cotovelo direito", "coxa_esq": "coxa esquerda",
    "coxa_dir": "coxa direita", "joelho_esq": "joelho esquerdo",
    "joelho_dir": "joelho direito", "pe_esq": "pe esquerdo",
    "pe_dir": "pe direito",
}
TOGA = {"toga_torso", "toga_quadril"}


def ler_glb(caminho):
    d = open(caminho, "rb").read()
    ln = struct.unpack("<I", d[12:16])[0]
    g = json.loads(d[20:20 + ln])
    resto = d[20 + ln:]
    binario = b""
    if resto:
        bln = struct.unpack("<I", resto[0:4])[0]
        binario = resto[8:8 + bln]
    return g, binario


def acessor(g, binario, idx):
    a = g["accessors"][idx]
    bv = g["bufferViews"][a["bufferView"]]
    ini = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    comp = {5126: ("f", 4), 5123: ("H", 2), 5125: ("I", 4)}[a["componentType"]]
    ncomp = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
    passo = bv.get("byteStride", comp[1] * ncomp)
    saida = []
    for i in range(a["count"]):
        off = ini + i * passo
        saida.append(struct.unpack_from("<" + comp[0] * ncomp, binario, off))
    return saida


def srgb(c):
    # baseColorFactor do GLB e linear; o PNG e sRGB.
    def f(v):
        v = max(0.0, min(1.0, v))
        return int(round(255 * (12.92 * v if v <= 0.0031308
                                else 1.055 * v ** (1 / 2.4) - 0.055)))
    return tuple(f(v) for v in c[:3])


def clarear(cor, f):
    return tuple(max(0, min(255, int(round(v * f)))) for v in cor)


def celulas():
    # nome -> (x, y, largura, altura) da celula no mapa
    saida, y = {}, 0
    for altura, pecas in LINHAS:
        larg = TAM // len(pecas)
        for i, nome in enumerate(pecas):
            saida[nome] = (i * larg, y, larg, altura)
        y += altura
    return saida


def main():
    g, binario = ler_glb(ENTRADA)
    nomes = [n["name"] for n in g["nodes"] if "mesh" in n]
    cel = celulas()
    assert set(nomes) == set(cel), (set(nomes) ^ set(cel))

    textura = Image.new("RGB", (TAM, TAM), (34, 30, 28))
    desenho = ImageDraw.Draw(textura, "RGBA")
    mascara = Image.new("L", (TAM, TAM), 0)
    dmasc = ImageDraw.Draw(mascara)
    layout = {}
    # triangulos por peca e lado: (pontos_uv_px, cor, brilho, centro_local)
    tris = {}

    for nome, malha in zip(nomes, g["meshes"]):
        # caixa da peca para projetar frente e costas na mesma escala
        todos = []
        prims = []
        for pr in malha["primitives"]:
            pos = acessor(g, binario, pr["attributes"]["POSITION"])
            nor = acessor(g, binario, pr["attributes"]["NORMAL"])
            idx = [t[0] for t in acessor(g, binario, pr["indices"])] if "indices" in pr else list(range(len(pos)))
            mat = g["materials"][pr["material"]]
            cor = srgb(mat["pbrMetallicRoughness"]["baseColorFactor"])
            brilho = "emissiveFactor" in mat
            prims.append((pos, nor, idx, cor, brilho))
            todos += pos
        xs = [p[0] for p in todos]; ys = [p[1] for p in todos]
        zs = [p[2] for p in todos]
        x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys)
        z0, z1 = min(zs), max(zs)
        cx, cy, cl, ca = cel[nome]
        layout[nome] = {"celula": [cx, cy, cl, ca], "nome": NOME_PT[nome]}
        for li, lado in enumerate(("frente", "lado", "costas")):
            # um terco da celula por lado: frente, lado e costas em ilhas
            # proprias, sem projetar a lateral espremida na frente
            hx = cx + li * cl // 3
            hw, hh = cl // 3 - 14, ca - 44
            larg_local = (z1 - z0) if lado == "lado" else (x1 - x0)
            escala = min(hw / max(larg_local, 1e-6), hh / max(y1 - y0, 1e-6))
            ox = hx + 7 + (hw - larg_local * escala) / 2
            oy = cy + 36 + (hh - (y1 - y0) * escala) / 2
            layout[nome][lado] = [round(ox), round(oy),
                                  round(larg_local * escala),
                                  round((y1 - y0) * escala)]
            tris[(nome, lado)] = []

            def proj(p, ox=ox, oy=oy, escala=escala, lado=lado):
                if lado == "frente":
                    u = ox + (p[0] - x0) * escala
                elif lado == "costas":
                    u = ox + (x1 - p[0]) * escala
                else:
                    u = ox + (p[2] - z0) * escala
                v = oy + (y1 - p[1]) * escala
                return (u, v)
            layout[nome][lado + "_proj"] = proj

        for pi, (pos, nor, idx, cor, brilho) in enumerate(prims):
            for t in range(0, len(idx), 3):
                ids = idx[t:t + 3]
                nz = sum(nor[i][2] for i in ids) / 3
                lado = "frente" if nz > 0.35 else \
                    ("costas" if nz < -0.35 else "lado")
                proj = layout[nome][lado + "_proj"]
                pontos = [proj(pos[i]) for i in ids]
                centro = tuple(sum(pos[i][k] for i in ids) / 3
                               for k in range(3))
                # fissura cavada: faceta escura e alongada na pedra
                lum = (cor[0] + cor[1] + cor[2]) / 3
                arestas = sorted(math.dist(pontos[a], pontos[b])
                                 for a, b in ((0, 1), (1, 2), (2, 0)))
                fissura = (nome not in TOGA and nome not in ("esfera", "cabeca")
                           and not brilho and lum <= 40
                           and arestas[-1] >= 18
                           and arestas[-1] >= 4 * max(arestas[0], 1))
                # superficie da esfera: azul, dentro do raio, sem moldura
                # nem aneis dourados, que ficam exatamente como estao
                raios = [math.sqrt(sum(v * v for v in pos[i])) for i in ids]
                esfera_lisa = (nome == "esfera" and cor[2] > cor[0] + 30
                               and max(raios) <= 0.47)
                # ouro metalico: suporte inteiro e moldura e aneis
                # dourados da esfera. A superficie lisa da esfera, os
                # orbes ciano e o resto do corpo nao entram.
                ouro_metalico = (not brilho and not esfera_lisa and
                                 (nome == "suporte" or
                                  (nome == "esfera" and cor[0] > 110
                                   and cor[0] > cor[1] > cor[2])))
                tris[(nome, lado)].append(
                    (pontos, cor, brilho, centro,
                     [pos[i] for i in ids], [nor[i] for i in ids],
                     fissura, esfera_lisa, ouro_metalico))

    # 1. base: a cor chapada aprovada de cada faceta, assada no mapa.
    #    A aparencia perfeita nao muda, ela so passa a morar na textura.
    for (nome, lado), lista in tris.items():
        for pontos, cor, brilho, centro, *_resto in lista:
            desenho.polygon(pontos, fill=cor + (255,))
            dmasc.polygon(pontos, fill=255)

    # 2. quinas pintadas com desgaste desenhado faceta a faceta:
    #    fio de luz na aresta de cima, sombra na aresta de baixo.
    #    Segue a forma chanfrada que ja existe, nao inventa volume.
    for (nome, lado), lista in tris.items():
        if nome in TOGA or nome in ("esfera", "cabeca"):
            continue
        for pontos, cor, brilho, centro, *_resto in lista:
            if brilho:
                continue
            for a, b in ((0, 1), (1, 2), (2, 0)):
                pa, pb = pontos[a], pontos[b]
                if abs(pa[0] - pb[0]) + abs(pa[1] - pb[1]) < 42:
                    continue
                if pa[1] < pb[1] - 2:
                    desenho.line([pa, pb], fill=clarear(cor, 1.34) + (78,),
                                 width=2)
                elif pa[1] > pb[1] + 2:
                    desenho.line([pa, pb], fill=clarear(cor, 0.68) + (72,),
                                 width=3)

    # 3. glow ciano das fissuras: o sulco cavado ja esta na forma.
    #    Nucleo claro dentro do sulco, halo suave vazando na pedra ao
    #    redor, sem estourar a pedra para branco. Vai na pintura e na
    #    textura emissiva propria (glow_atlas.png, editavel). Os veios
    #    ciano que ja brilhavam ganham o mesmo halo. Intensidade, cores
    #    e larguras vem de data/atlas_glow_fissuras.json.
    pincel = Image.new("RGBA", (TAM, TAM), (0, 0, 0, 0))
    dp = ImageDraw.Draw(pincel, "RGBA")
    glow = Image.new("RGB", (TAM, TAM), (0, 0, 0))
    dg = ImageDraw.Draw(glow, "RGBA")
    nucleo = tuple(GLOW["cor_nucleo"])
    halo = tuple(GLOW["cor_halo"])
    larg_halo = int(GLOW["largura_halo_px"])
    larg_nucleo = int(GLOW["largura_nucleo_px"])

    def ilha(nome, lado):
        x, y, w, h = layout[nome][lado]
        return x, y, w, h

    def traco(nome, lado, pontos_rel, cor, largura):
        x, y, w, h = ilha(nome, lado)
        pts = [(x + px * w, y + py * h) for px, py in pontos_rel]
        dp.line(pts, fill=cor, width=largura, joint="curve")

    def traco_glow(nome, lado, pontos_rel, alfa, largura):
        # vazamento de luz: pincelada na pintura e na emissiva juntas
        x, y, w, h = ilha(nome, lado)
        pts = [(x + px * w, y + py * h) for px, py in pontos_rel]
        dp.line(pts, fill=halo + (int(alfa * 255),), width=largura,
                joint="curve")
        dg.line(pts, fill=tuple(int(c * alfa) for c in halo) + (255,),
                width=largura, joint="curve")

    segmentos = []
    for (nome, lado), lista in tris.items():
        for pontos, cor, brilho, centro, _pos, _nor, fissura, _el, _ou in lista:
            veio = (brilho and nome not in ("esfera", "cabeca")
                    and cor[2] > cor[0] + 60)
            if not (fissura or veio):
                continue
            mx = sum(p[0] for p in pontos) / 3
            my = sum(p[1] for p in pontos) / 3
            for p in pontos:
                segmentos.append(((mx, my), p))
            if fissura:
                dg.polygon(pontos, fill=(28, 120, 140, 255))
    for a, b in segmentos:
        dp.line([a, b], fill=halo + (36,), width=larg_halo)
        dg.line([a, b], fill=(16, 74, 92, 255), width=larg_halo)
    for a, b in segmentos:
        dp.line([a, b], fill=halo + (88,), width=max(4, larg_halo // 2))
        dg.line([a, b], fill=(38, 150, 176, 255),
                width=max(4, larg_halo // 2))
    for a, b in segmentos:
        dp.line([a, b], fill=nucleo + (235,), width=larg_nucleo)
        dg.line([a, b], fill=nucleo + (255,), width=larg_nucleo)

    # luz vazando nas juntas: ombro, cotovelo, punho, quadril e joelho
    vj = float(GLOW["vazamento_juntas"])
    for nome in ("ombro_esq", "ombro_dir", "cotovelo_esq", "cotovelo_dir",
                 "punho_esq", "punho_dir", "quadril", "joelho_esq",
                 "joelho_dir"):
        for lado in ("frente", "lado", "costas"):
            traco_glow(nome, lado,
                       [(0.18, 0.52), (0.50, 0.44), (0.82, 0.52)],
                       0.20 * vj, 13)
            traco_glow(nome, lado,
                       [(0.30, 0.58), (0.52, 0.52), (0.74, 0.58)],
                       0.30 * vj, 6)
    # luz vazando no peito, em volta do selo dourado
    vp = float(GLOW["vazamento_peito"])
    for lado in ("frente", "costas"):
        traco_glow("torso", lado,
                   [(0.22, 0.30), (0.50, 0.22), (0.78, 0.30)],
                   0.22 * vp, 14)
        traco_glow("torso", lado,
                   [(0.26, 0.72), (0.50, 0.80), (0.74, 0.72)],
                   0.28 * vp, 10)

    # 4. pinceladas autorais por ilha, coordenadas escolhidas a mao.
    #    Entram recortadas pela silhueta da ilha, nunca fora dela.
    # pedra: luz quente descendo da esquerda, sombra fria embaixo
    for nome in nomes:
        if nome in TOGA or nome == "esfera":
            continue
        for lado in ("frente", "lado", "costas"):
            traco(nome, lado, [(0.08, 0.10), (0.34, 0.30), (0.30, 0.52)],
                  (232, 214, 182, 30), 17)
            traco(nome, lado, [(0.70, 0.16), (0.88, 0.42)],
                  (214, 200, 176, 24), 12)
            traco(nome, lado, [(0.16, 0.86), (0.52, 0.96), (0.86, 0.88)],
                  (52, 58, 78, 38), 20)
            traco(nome, lado, [(0.44, 0.62), (0.60, 0.78)],
                  (96, 88, 76, 28), 10)
    # toga azul royal: dobras desenhadas, barra dourada e luz no tecido
    for nome in TOGA:
        for lado in ("frente", "lado", "costas"):
            for fx, desvio, larg in ((0.20, -0.06, 11), (0.41, 0.03, 7), (0.59, -0.03, 13), (0.79, 0.05, 8)):
                traco(nome, lado,
                      [(fx, 0.06), (fx + desvio, 0.38), (fx - desvio, 0.70),
                       (fx - 0.02, 0.96)], (16, 30, 84, 105), larg)
                traco(nome, lado,
                      [(fx + 0.05, 0.06), (fx + 0.01, 0.38),
                       (fx + 0.08, 0.70), (fx + 0.03, 0.96)],
                      (120, 164, 240, 80), 7)
            traco(nome, lado, [(0.04, 0.93), (0.50, 0.97), (0.96, 0.93)],
                  (232, 186, 84, 190), 8)
            traco(nome, lado, [(0.04, 0.89), (0.50, 0.93), (0.96, 0.89)],
                  (150, 104, 34, 150), 4)
    # esfera do ceu: nuvens em arco, estrelas desenhadas uma a uma e
    # brilho de horizonte embaixo, so na frente; costas com veios de luz
    estrelas = [(0.24, 0.20), (0.38, 0.12), (0.55, 0.24), (0.68, 0.14),
                (0.80, 0.30), (0.30, 0.38), (0.62, 0.42), (0.46, 0.32),
                (0.74, 0.52), (0.20, 0.56), (0.52, 0.60), (0.84, 0.62)]
    for lado in ("frente", "lado", "costas"):
        x, y, w, h = ilha("esfera", lado)
        # ceu liso so na superficie da esfera, triangulo a triangulo,
        # sem tocar moldura, suporte nem aneis que dividem a ilha
        for pontos, cor, brilho, centro, _p, _n, _f, el, _ou in tris[("esfera", lado)]:
            if el:
                dp.polygon(pontos, fill=(40, 112, 204, 255))
        for ex, ey in estrelas:
            px, py = x + ex * w, y + ey * h
            dp.line([(px - 7, py), (px + 7, py)], fill=(220, 248, 255, 220),
                    width=3)
            dp.line([(px, py - 7), (px, py + 7)], fill=(220, 248, 255, 220),
                    width=3)
            dp.ellipse([px - 3, py - 3, px + 3, py + 3],
                       fill=(255, 255, 255, 255))
        for fy, larg in ((0.36, 13), (0.56, 16), (0.74, 18)):
            traco("esfera", lado,
                  [(0.12, fy), (0.36, fy - 0.05), (0.60, fy + 0.02),
                   (0.86, fy - 0.04)], (196, 232, 255, 64), larg)
        traco("esfera", lado, [(0.08, 0.92), (0.50, 0.98), (0.92, 0.92)],
              (140, 220, 255, 110), 22)
    # rosto: sombra da sobrancelha pesada e fios da barba desenhados
    traco("cabeca", "frente", [(0.26, 0.31), (0.44, 0.27)], (30, 28, 32, 95), 10)
    traco("cabeca", "frente", [(0.56, 0.27), (0.74, 0.31)], (30, 28, 32, 95), 10)
    for fx in (0.34, 0.44, 0.54, 0.64):
        traco("cabeca", "frente",
              [(fx, 0.62), (fx - 0.02, 0.80), (fx + 0.01, 0.97)],
              (226, 220, 206, 90), 8)
        traco("cabeca", "frente",
              [(fx + 0.04, 0.62), (fx + 0.02, 0.80), (fx + 0.05, 0.97)],
              (96, 92, 88, 80), 6)
    # olhos ciano fortes: nucleo claro, halo e emissiva no lugar exato
    for pontos, cor, brilho, centro, *_resto in tris[("cabeca", "frente")]:
        if not brilho:
            continue
        xs = [p[0] for p in pontos]; ys = [p[1] for p in pontos]
        ie = float(GLOW["intensidade_olhos"])
        dp.ellipse([min(xs) - 8, min(ys) - 6, max(xs) + 8, max(ys) + 6],
                   fill=(96, 230, 255, int(60 * ie)))
        dp.polygon(pontos, fill=(214, 255, 255, 255))
        dg.polygon(pontos, fill=(190, 255, 255, 255))
        dg.ellipse([min(xs) - 10, min(ys) - 8, max(xs) + 10, max(ys) + 8],
                   fill=(40, 150, 176, int(120 * ie)))
    # selo dourado do peito: anel de luz e raios desenhados sobre o relevo
    dourados = [p for pontos, cor, brilho, centro, *_r in tris[("torso", "frente")]
                if cor[0] > 150 and cor[1] > 100 and cor[2] < 110
                for p in pontos]
    if dourados:
        xs = [p[0] for p in dourados]; ys = [p[1] for p in dourados]
        cxm, cym = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
        r = max(max(xs) - min(xs), max(ys) - min(ys)) / 2
        dp.ellipse([cxm - r, cym - r, cxm + r, cym + r],
                   outline=(255, 226, 150, 200), width=7)
        dp.ellipse([cxm - r * 0.72, cym - r * 0.72,
                    cxm + r * 0.72, cym + r * 0.72],
                   outline=(146, 98, 28, 170), width=5)
        # halo ciano vazando do peito em volta do selo
        for rr, alfa in ((1.45, 34), (1.28, 52), (1.14, 74)):
            dp.ellipse([cxm - r * rr, cym - r * rr, cxm + r * rr,
                        cym + r * rr],
                       outline=halo + (int(alfa * 0.7 * vp),), width=9)
            dg.ellipse([cxm - r * rr, cym - r * rr, cxm + r * rr,
                        cym + r * rr],
                       outline=(20, 92, 112, int(90 * vp)), width=13)
        for ang in range(0, 360, 45):
            a = math.radians(ang)
            dp.line([(cxm + math.cos(a) * r * 0.30, cym + math.sin(a) * r * 0.30),
                     (cxm + math.cos(a) * r * 0.94, cym + math.sin(a) * r * 0.94)],
                    fill=(255, 214, 120, 130), width=5)

    # emissiva base do que ja brilhava, menos a esfera, que emite o ceu
    # liso inteiro sem banda de faceta
    for (nome, lado), lista in tris.items():
        if nome == "esfera":
            continue
        for pontos, cor, brilho, centro, *_resto in lista:
            if brilho:
                dg.polygon(pontos, fill=tuple(int(c * 0.55) for c in cor)
                           + (255,))
    for lado in ("frente", "lado", "costas"):
        x, y, w, h = ilha("esfera", lado)
        dg.ellipse([x - w * 0.08, y - h * 0.08, x + w * 1.08, y + h * 1.08],
                   fill=(16, 52, 108, 255))
        for ex, ey in estrelas:
            px, py = x + ex * w, y + ey * h
            dg.ellipse([px - 4, py - 4, px + 4, py + 4],
                       fill=(200, 244, 255, 255))

    textura.paste(Image.alpha_composite(textura.convert("RGBA"), pincel)
                  .convert("RGB"), (0, 0), mascara)

    # 4b. ouro metalico da moldura, do suporte e dos aneis: forma da
    #     moldura intacta, so material e pintura. Cada faceta ganha o
    #     tom escolhido pela direcao dela, bronze na sombra, ouro no
    #     meio e luz quente onde o polido pega a luz, com fio de
    #     desgaste claro desenhado na quina de cima e sombra bronze na
    #     quina de baixo. O mapa metalico proprio guarda metalicidade
    #     no azul e rugosidade no verde, polido no corpo da peca e
    #     mais fosco so no desgaste da quina.
    def mistura(c1, c2, f):
        return tuple(int(round(a + (b - a) * f)) for a, b in zip(c1, c2))

    bronze = tuple(OURO["cor_bronze_sombra"])
    ouro = tuple(OURO["cor_ouro"])
    ouro_luz = tuple(OURO["cor_ouro_luz"])
    desgaste = tuple(OURO["cor_desgaste_quina"])
    metal = Image.new("RGB", (TAM, TAM),
                      (0, int(round(0.85 * 255)), 0))
    d_metal = ImageDraw.Draw(metal, "RGBA")
    d_ouro = ImageDraw.Draw(textura, "RGBA")
    luz_ouro = (-0.45, 0.80, 0.55)
    comp_luz = math.sqrt(sum(v * v for v in luz_ouro))
    luz_ouro = tuple(v / comp_luz for v in luz_ouro)
    azul_metal = int(round(float(OURO["metalicidade"]) * 255))
    verde_polido = int(round(float(OURO["rugosidade_polido"]) * 255))
    verde_desgaste = int(round(float(OURO["rugosidade_desgaste_quina"]) * 255))
    total_ouro = 0
    for nome in ("suporte", "esfera"):
        for lado in ("frente", "lado", "costas"):
            for (pontos, cor, brilho, centro, _p, nor_tri, _f, el,
                 ouro_metalico) in tris[(nome, lado)]:
                if not ouro_metalico:
                    continue
                total_ouro += 1
                n = tuple(sum(nor_tri[i][k] for i in range(3)) / 3
                          for k in range(3))
                comp_n = math.sqrt(sum(v * v for v in n)) or 1
                dif = sum(n[k] / comp_n * luz_ouro[k] for k in range(3))
                tom = max(0.0, min(1.0, 0.52 + 0.62 * dif))
                cor_ouro = (mistura(bronze, ouro, tom / 0.62)
                            if tom < 0.62 else
                            mistura(ouro, ouro_luz, (tom - 0.62) / 0.38))
                d_ouro.polygon(pontos, fill=cor_ouro + (255,))
                d_metal.polygon(pontos,
                                fill=(0, verde_polido, azul_metal, 255))
                mx = sum(p[0] for p in pontos) / 3
                my = sum(p[1] for p in pontos) / 3
                for a, b in ((0, 1), (1, 2), (2, 0)):
                    pa, pb = pontos[a], pontos[b]
                    if abs(pa[0] - pb[0]) + abs(pa[1] - pb[1]) < 26:
                        continue
                    # brilho especular desenhado recuado da quina,
                    # seguindo a aresta longa da peca
                    qa = (pa[0] + (mx - pa[0]) * 0.30,
                          pa[1] + (my - pa[1]) * 0.30)
                    qb = (pb[0] + (mx - pb[0]) * 0.30,
                          pb[1] + (my - pb[1]) * 0.30)
                    if pa[1] < pb[1] - 2:
                        d_ouro.line([pa, pb], fill=desgaste + (215,),
                                    width=3)
                        d_ouro.line([qa, qb], fill=ouro_luz + (120,),
                                    width=4)
                        d_metal.line([pa, pb],
                                     fill=(0, verde_desgaste, azul_metal,
                                           255), width=1)
                    elif pa[1] > pb[1] + 2:
                        d_ouro.line([pa, pb], fill=bronze + (190,),
                                    width=3)
                        d_metal.line([pa, pb],
                                     fill=(0, verde_desgaste, azul_metal,
                                           255), width=1)

    # 5. grava GLB novo: geometria, nos e animacoes intactos, primitivas
    #    fundidas por peca em tres materiais com a textura.
    os.makedirs(SAIDA, exist_ok=True)
    caminho_png = os.path.join(SAIDA, "pintura_atlas.png")
    textura.save(caminho_png)
    png = open(caminho_png, "rb").read()
    caminho_glow = os.path.join(SAIDA, "glow_atlas.png")
    glow.save(caminho_glow)
    png_glow = open(caminho_glow, "rb").read()
    caminho_metal = os.path.join(SAIDA, "metal_ouro_atlas.png")
    metal.save(caminho_metal)
    png_metal = open(caminho_metal, "rb").read()

    novo_bin = bytearray()
    views, acessores = [], []

    def por_dados(dados, alvo=None):
        while len(novo_bin) % 4:
            novo_bin.append(0)
        ini = len(novo_bin)
        novo_bin.extend(dados)
        v = {"buffer": 0, "byteOffset": ini, "byteLength": len(dados)}
        if alvo:
            v["target"] = alvo
        views.append(v)
        return len(views) - 1

    def por_acessor(dados, tipo, comp, alvo):
        v = por_dados(dados, alvo)
        ncomp = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[tipo]
        tam = {5126: 4, 5125: 4}[comp]
        acessores.append({"bufferView": v, "componentType": comp,
                          "count": len(dados) // (tam * ncomp), "type": tipo})
        return len(acessores) - 1

    # copia acessores de animacao do original, byte a byte
    mapa_acessor = {}
    for anim in g.get("animations", []):
        for s in anim["samplers"]:
            for chave in ("input", "output"):
                velho = s[chave]
                if velho in mapa_acessor:
                    s[chave] = mapa_acessor[velho]
                    continue
                a = g["accessors"][velho]
                bv = g["bufferViews"][a["bufferView"]]
                ini = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
                dados = binario[ini:ini + bv["byteLength"]]
                v = por_dados(dados)
                novo = dict(a)
                novo["bufferView"] = v
                novo.pop("byteOffset", None)
                acessores.append(novo)
                mapa_acessor[velho] = len(acessores) - 1
                s[chave] = mapa_acessor[velho]

    malhas = []
    for nome in nomes:
        grupos = {False: ([], [], [], []), True: ([], [], [], []),
                  "ouro": ([], [], [], [])}

        def empurrar(brilho, pos_tri, nor_tri, uv_tri):
            gp, gn, gu, gi = grupos[brilho]
            base = len(gp)
            gp += pos_tri; gn += nor_tri
            gu += [(u / TAM, v / TAM) for u, v in uv_tri]
            gi += [base, base + 1, base + 2]

        for lado in ("frente", "lado", "costas"):
            for (pontos, cor, brilho, centro, pos_tri, nor_tri,
                 fissura, esfera_lisa, ouro_metalico) in tris[(nome, lado)]:
                if esfera_lisa:
                    # esfera lisa e redonda: subdivide uma vez projetando
                    # o meio no raio e normal radial suave. Moldura,
                    # suporte e aneis nao entram aqui e nao mudam.
                    def meio(i, j):
                        m = tuple((pos_tri[i][k] + pos_tri[j][k]) / 2
                                  for k in range(3))
                        r = (math.sqrt(sum(v * v for v in pos_tri[i]))
                             + math.sqrt(sum(v * v for v in pos_tri[j]))) / 2
                        comp = math.sqrt(sum(v * v for v in m)) or 1
                        return tuple(v / comp * r for v in m)

                    def radial(p):
                        comp = math.sqrt(sum(v * v for v in p)) or 1
                        return tuple(v / comp for v in p)

                    m01, m12, m20 = meio(0, 1), meio(1, 2), meio(2, 0)
                    u01 = tuple((pontos[0][k] + pontos[1][k]) / 2
                                for k in range(2))
                    u12 = tuple((pontos[1][k] + pontos[2][k]) / 2
                                for k in range(2))
                    u20 = tuple((pontos[2][k] + pontos[0][k]) / 2
                                for k in range(2))
                    for pp, uu in (((pos_tri[0], m01, m20),
                                    (pontos[0], u01, u20)),
                                   ((m01, pos_tri[1], m12),
                                    (u01, pontos[1], u12)),
                                   ((m20, m12, pos_tri[2]),
                                    (u20, u12, pontos[2])),
                                   ((m01, m12, m20), (u01, u12, u20))):
                        empurrar(brilho, list(pp),
                                 [radial(q) for q in pp], list(uu))
                elif ouro_metalico:
                    # moldura, suporte e aneis no material metalico
                    empurrar("ouro", pos_tri, nor_tri, pontos)
                else:
                    # fissura entra no material que brilha, com o glow
                    empurrar(brilho or fissura, pos_tri, nor_tri, pontos)
        prims = []
        for brilho in (False, True, "ouro"):
            gp, gn, gu, gi = grupos[brilho]
            if not gi:
                continue
            prims.append({
                "attributes": {
                    "POSITION": por_acessor(
                        b"".join(struct.pack("<3f", *p) for p in gp),
                        "VEC3", 5126, 34962),
                    "NORMAL": por_acessor(
                        b"".join(struct.pack("<3f", *p) for p in gn),
                        "VEC3", 5126, 34962),
                    "TEXCOORD_0": por_acessor(
                        b"".join(struct.pack("<2f", *p) for p in gu),
                        "VEC2", 5126, 34962),
                },
                "indices": por_acessor(
                    b"".join(struct.pack("<I", i) for i in gi),
                    "SCALAR", 5125, 34963),
                "material": 2 if brilho == "ouro" else (1 if brilho else 0),
            })
            a = acessores[prims[-1]["attributes"]["POSITION"]]
            a["min"] = [min(p[k] for p in gp) for k in range(3)]
            a["max"] = [max(p[k] for p in gp) for k in range(3)]
        malhas.append({"name": nome, "primitives": prims})

    vista_img = por_dados(png)
    vista_glow = por_dados(png_glow)
    vista_metal = por_dados(png_metal)
    intensidade = float(GLOW["intensidade_glow"])
    saida = {
        "asset": g["asset"], "scene": g.get("scene", 0),
        "scenes": g["scenes"], "nodes": g["nodes"], "meshes": malhas,
        "materials": [
            {"name": "pintura_atlas",
             "pbrMetallicRoughness": {
                 "baseColorTexture": {"index": 0},
                 "metallicFactor": 0.0, "roughnessFactor": 0.85}},
            {"name": "pintura_atlas_brilho",
             "pbrMetallicRoughness": {
                 "baseColorTexture": {"index": 0},
                 "metallicFactor": 0.0, "roughnessFactor": 0.4},
             "emissiveTexture": {"index": 1},
             "emissiveFactor": [intensidade, intensidade, intensidade]},
            {"name": "ouro_metalico_atlas",
             "pbrMetallicRoughness": {
                 "baseColorTexture": {"index": 0},
                 "metallicRoughnessTexture": {"index": 2},
                 "metallicFactor": 1.0, "roughnessFactor": 1.0}},
        ],
        "textures": [{"sampler": 0, "source": 0},
                     {"sampler": 0, "source": 1},
                     {"sampler": 0, "source": 2}],
        "samplers": [{"magFilter": 9729, "minFilter": 9987,
                      "wrapS": 33071, "wrapT": 33071}],
        "images": [{"name": "pintura_atlas", "mimeType": "image/png",
                    "bufferView": vista_img},
                   {"name": "glow_atlas", "mimeType": "image/png",
                    "bufferView": vista_glow},
                   {"name": "metal_ouro_atlas", "mimeType": "image/png",
                    "bufferView": vista_metal}],
        "animations": g.get("animations", []),
        "accessors": acessores, "bufferViews": views,
        "buffers": [{"byteLength": len(novo_bin)}],
    }
    js = json.dumps(saida, separators=(",", ":")).encode()
    while len(js) % 4:
        js += b" "
    while len(novo_bin) % 4:
        novo_bin.append(0)
    glb = (struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(novo_bin))
           + struct.pack("<II", len(js), 0x4E4F534A) + js
           + struct.pack("<II", len(novo_bin), 0x004E4942) + bytes(novo_bin))
    caminho_glb = os.path.join(SAIDA, "atlas.glb")
    open(caminho_glb, "wb").write(glb)

    # mapa nomeado para o Christopher pintar por cima sabendo onde esta
    nomeado = textura.copy()
    dn = ImageDraw.Draw(nomeado, "RGBA")
    try:
        from PIL import ImageFont
        fonte = ImageFont.truetype(
            "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 30)
        fonte_p = ImageFont.truetype(
            "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 24)
    except Exception:
        fonte = fonte_p = None
    for nome in nomes:
        cx, cy, cl, ca = cel[nome]
        dn.rectangle([cx + 2, cy + 2, cx + cl - 3, cy + ca - 3],
                     outline=(255, 214, 120, 255), width=3)
        for li in (1, 2):
            dn.line([(cx + li * cl // 3, cy + 34),
                     (cx + li * cl // 3, cy + ca - 4)],
                    fill=(255, 214, 120, 120), width=2)
        dn.rectangle([cx + 2, cy + 2, cx + cl - 3, cy + 34],
                     fill=(13, 18, 30, 235))
        dn.text((cx + 12, cy + 5), NOME_PT[nome].upper(),
                fill=(255, 226, 150), font=fonte)
        dn.text((cx + 12, cy + ca - 32), "FRENTE", fill=(255, 255, 255),
                font=fonte_p, stroke_width=2, stroke_fill=(0, 0, 0))
        dn.text((cx + cl // 3 + 12, cy + ca - 32), "LADO",
                fill=(255, 255, 255), font=fonte_p, stroke_width=2,
                stroke_fill=(0, 0, 0))
        dn.text((cx + 2 * cl // 3 + 12, cy + ca - 32), "COSTAS",
                fill=(255, 255, 255), font=fonte_p, stroke_width=2,
                stroke_fill=(0, 0, 0))
    caminho_mapa = os.path.join(SAIDA, "mapa_uv_atlas_nomeado.png")
    nomeado.save(caminho_mapa)

    limpo = {n: {"nome": v["nome"], "celula": v["celula"],
                 "frente": v["frente"], "lado": v["lado"],
                 "costas": v["costas"]}
             for n, v in layout.items()}
    os.makedirs(os.path.join(SAIDA, "..", "..", "..", "data"), exist_ok=True)
    with open(os.path.join(SAIDA, "..", "..", "..", "data",
                           "atlas_pintura_uv.json"), "w") as f:
        json.dump({"textura": "assets/atlas/3d/pintura_atlas.png",
                   "glow": "assets/atlas/3d/glow_atlas.png",
                   "metal_ouro": "assets/atlas/3d/metal_ouro_atlas.png",
                   "tamanho": TAM, "ilhas": limpo}, f,
                  ensure_ascii=False, indent=1)
    print("atlas pintado:", caminho_glb, len(glb), "bytes")
    print("textura editavel:", caminho_png, len(png), "bytes")
    print("mapa nomeado:", caminho_mapa)
    print("pecas:", len(nomes), "ilhas:", len(nomes) * 3)
    print("segmentos de glow nas fissuras:", len(segmentos))
    print("facetas de ouro metalico:", total_ouro)


if __name__ == "__main__":
    main()
