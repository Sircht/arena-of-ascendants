#!/usr/bin/env python3
# Peito do Atlas da arte padronizada aprovada por Christopher em
# 16/12/2026: selo dourado concentrico extrudado no peito, estrela
# ciano brilhando no centro, barra horizontal atravessando o selo e
# broche dourado com gema ciano prendendo a toga no ombro.
#
# Forma com extrusao e carving de verdade: aneis em relevo, sulco
# cavado entre eles, barra chanfrada, broche em moldura losango.
# Pintura handpainted em ilhas UV proprias e nomeadas (selo do peito,
# barra do selo, broche da toga) para ele pintar por cima trocando o
# PNG. Ouro no material metalico, estrela e gema no material que
# brilha com glow proprio. Nada do resto do Atlas muda: nos,
# hierarquia, animacoes, esfera lisa, moldura e glow das fissuras
# ficam intactos. O selo antigo pequeno e coberto pelo novo e a
# pintura dourada dele vira pedra.
#
# Uso: python3 aplicar_peito_atlas.py [pasta_do_pacote]
# Numeros em data/atlas_peito.json. Rodar de novo nao duplica: as
# pecas do peito sao removidas e refeitas.
# ---- aviso: gerador antigo ----
# O Atlas atual sai de ferramentas/atlas/gerar.py. Este script é da versão anterior e
# escreveria por cima do modelo novo; só roda se for pedido com --antigo.
import sys as _sys
if "--antigo" not in _sys.argv:
    _sys.exit("Gerador antigo do Atlas. Use: python3 ferramentas/atlas/gerar.py (ou --antigo se for isso mesmo).")
_sys.argv.remove("--antigo")

import json, math, os, struct, sys
from PIL import Image, ImageDraw, ImageFont

AQUI = os.path.dirname(os.path.abspath(__file__))
PACOTE = sys.argv[1] if len(sys.argv) > 1 else os.path.join(AQUI, "..")
D3 = os.path.join(PACOTE, "assets", "atlas", "3d")
TAM = 2048

PEITO = {"selo_centro_x": 0.09, "selo_centro_y": 0.31, "selo_raio": 0.218,
         "selo_relevo_z": 0.40, "estrela_altura": 0.164,
         "estrela_largura": 0.124, "barra_y": 0.31,
         "barra_x_esquerda": -0.30, "barra_x_direita": 0.385,
         "barra_espessura": 0.032, "broche_centro_x": -0.19,
         "broche_centro_y": 0.63, "broche_largura": 0.19,
         "broche_altura": 0.16, "intensidade_glow_estrela": 1.0,
         "cor_ouro": [214, 154, 38], "cor_ouro_luz": [255, 216, 104],
         "cor_bronze_sombra": [116, 66, 16], "cor_sulco": [52, 44, 40],
         "cor_disco": [36, 52, 68], "cor_barra": [176, 184, 192],
         "cor_ciano": [64, 224, 255], "cor_ciano_nucleo": [225, 255, 255]}
_caminho = os.path.join(PACOTE, "data", "atlas_peito.json")
if os.path.exists(_caminho):
    with open(_caminho) as _f:
        PEITO.update({k: v for k, v in json.load(_f).items() if k in PEITO})

# Ilhas UV proprias em espaco livre do mapa, acima da ilha frente do
# torso e da toga. (x, y, largura, altura) em pixels do mapa 2048.
ILHA_SELO = (706, 2, 184, 184)
ILHA_BARRA = (930, 36, 410, 44)
ILHA_BROCHE = (18, 524, 124, 120)
PECAS = {"selo_peito", "barra_selo", "broche_toga"}


def ler_glb(caminho):
    d = open(caminho, "rb").read()
    ln = struct.unpack("<I", d[12:16])[0]
    g = json.loads(d[20:20 + ln])
    resto = d[20 + ln:]
    bln = struct.unpack("<I", resto[0:4])[0]
    return g, resto[8:8 + bln]


# ---------- geometria: triangulos por (malha, material) ----------
# malha "torso" recebe selo, barra e estrela; "toga_torso" recebe o
# broche, para ele acompanhar a toga ate na morte em pedras.
# material 0 pintura, 1 brilho (glow), 2 ouro metalico.
TRIS = {}


def tri(malha, mat, p0, p1, p2, uv0, uv1, uv2):
    ux, uy, uz = (p1[i] - p0[i] for i in range(3))
    vx, vy, vz = (p2[i] - p0[i] for i in range(3))
    nx, ny, nz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
    comp = math.sqrt(nx * nx + ny * ny + nz * nz) or 1.0
    n = (nx / comp, ny / comp, nz / comp)
    TRIS.setdefault((malha, mat), []).append(
        (p0, p1, p2, n, uv0, uv1, uv2))


def quad(malha, mat, p0, p1, p2, p3, uv0, uv1, uv2, uv3):
    tri(malha, mat, p0, p1, p2, uv0, uv1, uv2)
    tri(malha, mat, p0, p2, p3, uv0, uv2, uv3)


def uv_ilha(ilha, cx, cy, escala, x, y):
    ix, iy, iw, ih = ilha
    u = ix + iw / 2 + (x - cx) * escala
    v = iy + ih / 2 - (y - cy) * escala
    return (u / TAM, v / TAM)


def construir():
    cx = PEITO["selo_centro_x"]; cy = PEITO["selo_centro_y"]
    raio = PEITO["selo_raio"]; ztopo = PEITO["selo_relevo_z"]
    esc_selo = ILHA_SELO[2] / (2 * raio)

    def uv_selo(x, y):
        return uv_ilha(ILHA_SELO, cx, cy, esc_selo, x, y)

    # Selo concentrico: perfil torneado em volta do eixo z. Aneis em
    # relevo, sulco cavado entre eles, disco fundo no centro.
    # (raio_relativo, z, material_do_trecho_ate_o_proximo)
    perfil = [
        (0.000, ztopo - 0.050, 0),   # disco central fundo
        (0.275, ztopo - 0.048, 0),
        (0.385, ztopo - 0.040, 2),   # parede do anel interno
        (0.422, ztopo - 0.016, 2),
        (0.505, ztopo - 0.006, 2),   # topo do anel interno
        (0.596, ztopo - 0.006, 0),   # parede do sulco
        (0.633, ztopo - 0.034, 0),
        (0.688, ztopo - 0.042, 0),   # fundo do sulco cavado
        (0.734, ztopo - 0.034, 2),   # parede do anel externo
        (0.771, ztopo - 0.008, 2),
        (0.890, ztopo, 2),           # topo do anel externo
        (0.963, ztopo - 0.016, 2),   # chanfro de fora
        (1.000, ztopo - 0.054, 2),
        (1.000, 0.285, 0),           # lateral embutida no peito
        (0.000, 0.285, 0),           # costas
    ]
    seg = 48
    for i in range(len(perfil) - 1):
        r0, z0, mat = perfil[i]
        r1, z1, _ = perfil[i + 1]
        for s in range(seg):
            a0 = 2 * math.pi * s / seg
            a1 = 2 * math.pi * (s + 1) / seg
            def ponto(r, z, a):
                return (cx + r * raio * math.cos(a),
                        cy + r * raio * math.sin(a), z)
            p00, p01 = ponto(r0, z0, a0), ponto(r0, z0, a1)
            p10, p11 = ponto(r1, z1, a0), ponto(r1, z1, a1)
            quad("torso", mat, p00, p10, p11, p01,
                 uv_selo(p00[0], p00[1]), uv_selo(p10[0], p10[1]),
                 uv_selo(p11[0], p11[1]), uv_selo(p01[0], p01[1]))

    # Estrela ciano de quatro pontas extrudada no centro, na frente
    # da barra, com miolo levantado.
    ea = PEITO["estrela_altura"] / 2; el = PEITO["estrela_largura"] / 2
    cintura = 0.30
    contorno = [(0, ea), (el * cintura, ea * cintura), (el, 0),
                (el * cintura, -ea * cintura), (0, -ea),
                (-el * cintura, -ea * cintura), (-el, 0),
                (-el * cintura, ea * cintura)]
    z_frente, z_miolo, z_costas = ztopo + 0.022, ztopo + 0.040, ztopo - 0.018
    centro_f = (cx, cy, z_miolo)
    for i in range(len(contorno)):
        x0, y0 = contorno[i]
        x1, y1 = contorno[(i + 1) % len(contorno)]
        pf0 = (cx + x0, cy + y0, z_frente)
        pf1 = (cx + x1, cy + y1, z_frente)
        pc0 = (cx + x0, cy + y0, z_costas)
        pc1 = (cx + x1, cy + y1, z_costas)
        tri("torso", 1, centro_f, pf0, pf1, uv_selo(cx, cy),
            uv_selo(pf0[0], pf0[1]), uv_selo(pf1[0], pf1[1]))
        quad("torso", 1, pf0, pc0, pc1, pf1,
             uv_selo(pf0[0], pf0[1]), uv_selo(pc0[0], pc0[1]),
             uv_selo(pc1[0], pc1[1]), uv_selo(pf1[0], pf1[1]))

    # Barra horizontal atravessando o selo, chanfrada nas pontas e
    # com placa da frente levantada. A ponta esquerda some atras da
    # toga, como na arte.
    by = PEITO["barra_y"]; esp = PEITO["barra_espessura"] / 2
    bx0 = PEITO["barra_x_esquerda"]; bx1 = PEITO["barra_x_direita"]
    esc_barra_x = ILHA_BARRA[2] / (bx1 - bx0)
    esc_barra_y = ILHA_BARRA[3] / (2 * esp)

    def uv_barra(x, y):
        u = ILHA_BARRA[0] + (x - bx0) * esc_barra_x
        v = ILHA_BARRA[1] + ILHA_BARRA[3] / 2 - (y - by) * esc_barra_y
        return (u / TAM, v / TAM)

    plano = [(bx0, by - esp * 0.65), (bx0 + 0.018, by - esp),
             (bx1 - 0.022, by - esp), (bx1, by),
             (bx1 - 0.022, by + esp), (bx0 + 0.018, by + esp),
             (bx0, by + esp * 0.65)]
    z_bf, z_bc = ztopo + 0.004, ztopo - 0.045
    meio = ((bx0 + bx1) / 2, by, z_bf + 0.006)
    for i in range(len(plano)):
        x0, y0 = plano[i]
        x1, y1 = plano[(i + 1) % len(plano)]
        pf0, pf1 = (x0, y0, z_bf), (x1, y1, z_bf)
        pc0, pc1 = (x0, y0, z_bc), (x1, y1, z_bc)
        tri("torso", 2, meio, pf0, pf1, uv_barra(meio[0], by),
            uv_barra(x0, y0), uv_barra(x1, y1))
        quad("torso", 2, pf0, pc0, pc1, pf1, uv_barra(x0, y0),
             uv_barra(x0, y0), uv_barra(x1, y1), uv_barra(x1, y1))

    # Broche da toga: moldura losango dourada extrudada com gema
    # ciano losango levantada e cravos nas quatro pontas. Coordenada
    # da malha toga_torso, que fica 0,70 abaixo do torso.
    bcx = PEITO["broche_centro_x"]; bcy = PEITO["broche_centro_y"] - 0.70
    bl = PEITO["broche_largura"] / 2; ba = PEITO["broche_altura"] / 2
    esc_broche = min(ILHA_BROCHE[2] / (2 * bl), ILHA_BROCHE[3] / (2 * ba))

    def uv_broche(x, y):
        return uv_ilha(ILHA_BROCHE, bcx, bcy, esc_broche, x, y)

    def losango(larg, alt):
        return [(bcx, bcy + alt), (bcx + larg, bcy),
                (bcx, bcy - alt), (bcx - larg, bcy)]

    fora = losango(bl, ba)
    dentro = losango(bl * 0.58, ba * 0.58)
    z_mf, z_mc = 0.485, 0.405
    for i in range(4):
        j = (i + 1) % 4
        fo0 = (fora[i][0], fora[i][1], z_mf)
        fo1 = (fora[j][0], fora[j][1], z_mf)
        fi0 = (dentro[i][0], dentro[i][1], z_mf)
        fi1 = (dentro[j][0], dentro[j][1], z_mf)
        co0 = (fora[i][0], fora[i][1], z_mc)
        co1 = (fora[j][0], fora[j][1], z_mc)
        ci0 = (dentro[i][0], dentro[i][1], z_mc)
        ci1 = (dentro[j][0], dentro[j][1], z_mc)
        quad("toga_torso", 2, fo0, fo1, fi1, fi0,
             uv_broche(*fora[i]), uv_broche(*fora[j]),
             uv_broche(*dentro[j]), uv_broche(*dentro[i]))
        quad("toga_torso", 2, fo1, fo0, co0, co1,
             uv_broche(*fora[j]), uv_broche(*fora[i]),
             uv_broche(*fora[i]), uv_broche(*fora[j]))
        quad("toga_torso", 2, fi0, fi1, ci1, ci0,
             uv_broche(*dentro[i]), uv_broche(*dentro[j]),
             uv_broche(*dentro[j]), uv_broche(*dentro[i]))
    # gema ciano levantada dentro da moldura
    gema = losango(bl * 0.52, ba * 0.52)
    centro_g = (bcx, bcy, 0.505)
    for i in range(4):
        j = (i + 1) % 4
        pf0 = (gema[i][0], gema[i][1], 0.478)
        pf1 = (gema[j][0], gema[j][1], 0.478)
        pc0 = (gema[i][0], gema[i][1], 0.430)
        pc1 = (gema[j][0], gema[j][1], 0.430)
        tri("toga_torso", 1, centro_g, pf0, pf1, uv_broche(bcx, bcy),
            uv_broche(*gema[i]), uv_broche(*gema[j]))
        quad("toga_torso", 1, pf0, pc0, pc1, pf1, uv_broche(*gema[i]),
             uv_broche(*gema[i]), uv_broche(*gema[j]),
             uv_broche(*gema[j]))
    # cravos dourados nas pontas da moldura
    for px, py in fora:
        r = 0.016
        topo = (px, py, z_mf + 0.020)
        base = [(px + r, py, z_mf - 0.004), (px, py + r, z_mf - 0.004),
                (px - r, py, z_mf - 0.004), (px, py - r, z_mf - 0.004)]
        for i in range(4):
            j = (i + 1) % 4
            tri("toga_torso", 2, topo, base[i], base[j],
                uv_broche(px, py), uv_broche(base[i][0], base[i][1]),
                uv_broche(base[j][0], base[j][1]))


# ---------- pintura handpainted das ilhas novas ----------
def pintar():
    pintura = Image.open(os.path.join(D3, "pintura_atlas.png")).convert("RGB")
    glow = Image.open(os.path.join(D3, "glow_atlas.png")).convert("RGB")
    metal = Image.open(os.path.join(D3, "metal_ouro_atlas.png")).convert("RGB")
    d = ImageDraw.Draw(pintura, "RGBA")
    dg = ImageDraw.Draw(glow, "RGBA")
    dm = ImageDraw.Draw(metal, "RGBA")
    ouro = tuple(PEITO["cor_ouro"]); luz = tuple(PEITO["cor_ouro_luz"])
    bronze = tuple(PEITO["cor_bronze_sombra"])
    sulco = tuple(PEITO["cor_sulco"]); disco = tuple(PEITO["cor_disco"])
    barra = tuple(PEITO["cor_barra"])
    ciano = tuple(PEITO["cor_ciano"]); nucleo = tuple(PEITO["cor_ciano_nucleo"])
    fundo = (34, 30, 28)

    def circulo(desenho, cx, cy, r, cor):
        desenho.ellipse([cx - r, cy - r, cx + r, cy + r], fill=cor)

    # Selo: aneis pintados forma a forma sobre a ilha propria.
    ix, iy, iw, ih = ILHA_SELO
    cx, cy = ix + iw / 2, iy + ih / 2
    esc = iw / (2 * PEITO["selo_raio"])
    d.rectangle([ix, iy, ix + iw, iy + ih], fill=fundo)
    dg.rectangle([ix, iy, ix + iw, iy + ih], fill=(0, 0, 0))
    dm.rectangle([ix, iy, ix + iw, iy + ih], fill=(0, 56, 255))
    raio = PEITO["selo_raio"]
    circulo(d, cx, cy, raio * esc, bronze)
    circulo(d, cx, cy, raio * 0.963 * esc, ouro)
    circulo(d, cx, cy, raio * 0.890 * esc, (232, 176, 62))
    circulo(d, cx, cy, raio * 0.771 * esc, ouro)
    circulo(d, cx, cy, raio * 0.734 * esc, bronze)
    circulo(d, cx, cy, raio * 0.688 * esc, sulco)
    circulo(d, cx, cy, raio * 0.633 * esc, (38, 32, 30))
    circulo(d, cx, cy, raio * 0.596 * esc, bronze)
    circulo(d, cx, cy, raio * 0.505 * esc, (232, 176, 62))
    circulo(d, cx, cy, raio * 0.422 * esc, ouro)
    circulo(d, cx, cy, raio * 0.385 * esc, bronze)
    circulo(d, cx, cy, raio * 0.275 * esc, disco)
    # sulco e disco nao sao metal: rugoso e sem metalicidade
    circulo(dm, cx, cy, raio * 0.734 * esc, (0, 150, 30))
    circulo(dm, cx, cy, raio * 0.596 * esc, (0, 56, 255))
    circulo(dm, cx, cy, raio * 0.385 * esc, (0, 150, 30))
    # pinceladas de luz e sombra escolhidas a mao nos aneis
    for r_rel, ini, fim, cor, larg in [
            (0.925, 195, 330, luz + (210,), 7),
            (0.925, 15, 150, bronze + (190,), 8),
            (0.550, 200, 325, luz + (200,), 6),
            (0.550, 20, 145, bronze + (180,), 6),
            (0.660, 205, 320, (120, 100, 80, 160), 4),
            (0.660, 25, 140, (12, 10, 10, 200), 5)]:
        r = raio * r_rel * esc
        d.arc([cx - r, cy - r, cx + r, cy + r], ini, fim, fill=cor,
              width=larg)
    # desgaste desenhado no fio dos aneis, ponto a ponto
    for ang in (18, 64, 121, 168, 224, 279, 326):
        a = math.radians(ang)
        for r_rel in (0.925, 0.550):
            r = raio * r_rel * esc
            x0, y0 = cx + r * math.cos(a), cy + r * math.sin(a)
            x1 = cx + (r - 7) * math.cos(a + 0.10)
            y1 = cy + (r - 7) * math.sin(a + 0.10)
            d.line([x0, y0, x1, y1], fill=(255, 240, 182, 220), width=3)
    # estrela ciano pintada no disco, com halo vazando no selo
    ea = PEITO["estrela_altura"] / 2 * esc
    el = PEITO["estrela_largura"] / 2 * esc
    estrela = [(cx, cy - ea), (cx + el * 0.30, cy - ea * 0.30),
               (cx + el, cy), (cx + el * 0.30, cy + ea * 0.30),
               (cx, cy + ea), (cx - el * 0.30, cy + ea * 0.30),
               (cx - el, cy), (cx - el * 0.30, cy - ea * 0.30)]
    for desenho, cor, escala in [(d, ciano, 1.0), (dg, ciano, 1.0)]:
        desenho.polygon([(cx + (x - cx) * escala, cy + (y - cy) * escala)
                         for x, y in estrela], fill=cor)
    miolo = [(cx + (x - cx) * 0.45, cy + (y - cy) * 0.45)
             for x, y in estrela]
    d.polygon(miolo, fill=nucleo)
    dg.polygon(miolo, fill=nucleo)
    for r, alfa, larg in [(ea * 0.85, 110, 7), (ea * 1.25, 60, 9),
                          (ea * 1.70, 30, 11)]:
        dg.ellipse([cx - r, cy - r, cx + r, cy + r],
                   outline=ciano + (alfa,), width=larg)
        d.ellipse([cx - r, cy - r, cx + r, cy + r],
                  outline=ciano + (alfa // 2,), width=larg)

    # Barra: prata pintada com luz em cima, sombra embaixo e pontas
    # marcadas. Metal polido no mapa metalico.
    bx, by, bw, bh = ILHA_BARRA
    d.rectangle([bx, by, bx + bw, by + bh], fill=fundo)
    dg.rectangle([bx, by, bx + bw, by + bh], fill=(0, 0, 0))
    dm.rectangle([bx, by, bx + bw, by + bh], fill=(0, 70, 255))
    d.rectangle([bx + 4, by + 5, bx + bw - 4, by + bh - 5], fill=barra)
    d.rectangle([bx + 4, by + 5, bx + bw - 4, by + 13],
                fill=(226, 232, 238))
    d.rectangle([bx + 4, by + bh - 13, bx + bw - 4, by + bh - 5],
                fill=(104, 112, 122))
    for x in (bx + 26, bx + bw - 26):
        d.line([x, by + 7, x, by + bh - 7], fill=(90, 98, 108), width=3)
        d.ellipse([x - 4, by + bh / 2 - 4, x + 4, by + bh / 2 + 4],
                  fill=ouro)

    # Broche: moldura losango dourada pintada e gema ciano facetada.
    ix, iy, iw, ih = ILHA_BROCHE
    cx, cy = ix + iw / 2, iy + ih / 2
    d.rectangle([ix, iy, ix + iw, iy + ih], fill=fundo)
    dg.rectangle([ix, iy, ix + iw, iy + ih], fill=(0, 0, 0))
    dm.rectangle([ix, iy, ix + iw, iy + ih], fill=(0, 56, 255))
    hl, ha = iw / 2 - 4, ih / 2 - 6

    def losango_px(larg, alt):
        return [(cx, cy - alt), (cx + larg, cy), (cx, cy + alt),
                (cx - larg, cy)]

    d.polygon(losango_px(hl, ha), fill=bronze)
    d.polygon(losango_px(hl * 0.92, ha * 0.92), fill=ouro)
    d.polygon(losango_px(hl * 0.74, ha * 0.74), fill=(232, 176, 62))
    d.polygon(losango_px(hl * 0.58, ha * 0.58), fill=bronze)
    d.line([(cx - hl * 0.92, cy), (cx, cy - ha * 0.92)],
           fill=luz, width=6)
    d.line([(cx, cy - ha * 0.92), (cx + hl * 0.92, cy)],
           fill=luz + (170,), width=5)
    d.line([(cx - hl * 0.92, cy), (cx, cy + ha * 0.92)],
           fill=bronze, width=6)
    d.polygon(losango_px(hl * 0.52, ha * 0.52), fill=ciano)
    d.polygon([(cx, cy - ha * 0.52), (cx + hl * 0.52, cy), (cx, cy)],
              fill=(150, 245, 255))
    d.polygon([(cx, cy), (cx - hl * 0.52, cy), (cx, cy + ha * 0.52)],
              fill=(28, 170, 205))
    dg.polygon(losango_px(hl * 0.52, ha * 0.52), fill=ciano)
    dg.polygon(losango_px(hl * 0.26, ha * 0.26), fill=nucleo)
    for r, alfa in [(ha * 0.62, 90), (ha * 0.85, 45)]:
        dg.ellipse([cx - r, cy - r, cx + r, cy + r],
                   outline=ciano + (alfa,), width=7)

    # Selo antigo pequeno: a pintura dourada e ciano dele vira pedra,
    # para nao sobrar resto aparecendo em volta do selo novo.
    px = pintura.load()
    for yy in range(188, 188 + 172):
        for xx in range(689, 689 + 213):
            r, g, b = px[xx, yy]
            dourado = r > 130 and g > 80 and b < 125 and r > b + 45
            ciano_velho = b > 140 and g > 140 and r < 130
            if dourado or ciano_velho:
                lum = (r + g + b) // 3
                px[xx, yy] = (138 + lum // 5, 142 + lum // 5,
                              150 + lum // 5)
    dg.ellipse([800 - 46, 282 - 46, 800 + 46, 282 + 46], fill=(0, 0, 0))
    # Broche redondo antigo: pintura e glow dele viram tecido da toga,
    # para nao aparecer atras do broche losango novo. Pontos medidos
    # no UV das ilhas frente, lado e costas da toga do torso.
    for bx_px, by_px in [(63, 656), (329, 640), (447, 656)]:
        d.ellipse([bx_px - 10, by_px - 10, bx_px + 10, by_px + 10],
                  fill=(43, 74, 160))
        dg.ellipse([bx_px - 11, by_px - 11, bx_px + 11, by_px + 11],
                   fill=(0, 0, 0))

    pintura.save(os.path.join(D3, "pintura_atlas.png"))
    glow.save(os.path.join(D3, "glow_atlas.png"))
    metal.save(os.path.join(D3, "metal_ouro_atlas.png"))

    # Mapa UV nomeado: cola as ilhas novas e nomeia cada uma.
    mapa = Image.open(os.path.join(D3, "mapa_uv_atlas_nomeado.png")).convert("RGB")
    for ilha, rotulo in [(ILHA_SELO, "PEITO: SELO"), (ILHA_BARRA, "BARRA"),
                         (ILHA_BROCHE, "BROCHE")]:
        x, y, w, h = ilha
        mapa.paste(pintura.crop((x, y, x + w, y + h)), (x, y))
        dm2 = ImageDraw.Draw(mapa)
        dm2.rectangle([x, y, x + w, y + h], outline=(255, 214, 120),
                      width=2)
        fonte = ImageFont.truetype(
            "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 17)
        dm2.rectangle([x, y, x + dm2.textlength(rotulo, font=fonte) + 10,
                       y + 24], fill=(13, 18, 30))
        dm2.text((x + 5, y + 3), rotulo, fill=(255, 214, 120), font=fonte)
    mapa.paste(pintura.crop((689, 188, 689 + 213, 188 + 172)), (689, 188))
    mapa.save(os.path.join(D3, "mapa_uv_atlas_nomeado.png"))


# ---------- GLB: acrescenta as pecas e troca as imagens ----------
def aplicar_glb():
    caminho = os.path.join(D3, "atlas.glb")
    g, binario = ler_glb(caminho)
    # remove pecas do peito de uma rodada anterior, sem duplicar
    for malha in g["meshes"]:
        malha["primitives"] = [
            pr for pr in malha["primitives"]
            if pr.get("extras", {}).get("peca") not in PECAS]
    # poda acessores orfaos de rodadas anteriores, remapeando indices
    usados_ac = []
    for malha in g["meshes"]:
        for pr in malha["primitives"]:
            for idx in list(pr["attributes"].values()) + \
                    ([pr["indices"]] if "indices" in pr else []):
                if idx not in usados_ac:
                    usados_ac.append(idx)
    for anim in g.get("animations", []):
        for s in anim["samplers"]:
            for idx in (s["input"], s["output"]):
                if idx not in usados_ac:
                    usados_ac.append(idx)
    mapa_ac = {velho: novo for novo, velho in enumerate(usados_ac)}
    g["accessors"] = [g["accessors"][i] for i in usados_ac]
    for malha in g["meshes"]:
        for pr in malha["primitives"]:
            pr["attributes"] = {k: mapa_ac[v]
                                for k, v in pr["attributes"].items()}
            if "indices" in pr:
                pr["indices"] = mapa_ac[pr["indices"]]
    for anim in g.get("animations", []):
        for s in anim["samplers"]:
            s["input"] = mapa_ac[s["input"]]
            s["output"] = mapa_ac[s["output"]]
    nomes_malha = [n["name"] for n in g["nodes"] if "mesh" in n]
    indice_malha = {nome: g["nodes"][i]["mesh"]
                    for i, nome in enumerate(
                        [n.get("name") for n in g["nodes"]])
                    if "mesh" in g["nodes"][i]}

    # novo binario: copia so as vistas ainda usadas, depois geometria
    # nova e imagens novas, tudo alinhado em 4 bytes
    usadas = []
    for ac in g["accessors"]:
        if "bufferView" in ac and ac["bufferView"] not in usadas:
            usadas.append(ac["bufferView"])
    novo_bin = bytearray()
    mapa_vista = {}

    def empurrar(dados, alvo=None):
        while len(novo_bin) % 4:
            novo_bin.append(0)
        ini = len(novo_bin)
        novo_bin.extend(dados)
        vista = {"buffer": 0, "byteOffset": ini, "byteLength": len(dados)}
        if alvo:
            vista["target"] = alvo
        return vista

    vistas_novas = []
    for velha in usadas:
        bv = g["bufferViews"][velha]
        dados = binario[bv.get("byteOffset", 0):
                        bv.get("byteOffset", 0) + bv["byteLength"]]
        mapa_vista[velha] = len(vistas_novas)
        vistas_novas.append(empurrar(dados, bv.get("target")))
    for ac in g["accessors"]:
        if "bufferView" in ac:
            ac["bufferView"] = mapa_vista[ac["bufferView"]]

    def acessor(dados, tipo, comp, minimo=None, maximo=None):
        vistas_novas.append(empurrar(dados, 34962))
        ac = {"bufferView": len(vistas_novas) - 1, "componentType": comp,
              "count": len(dados) // {"SCALAR": 4, "VEC2": 8,
                                      "VEC3": 12}[tipo],
              "type": tipo}
        if minimo is not None:
            ac["min"] = minimo; ac["max"] = maximo
        g["accessors"].append(ac)
        return len(g["accessors"]) - 1

    rotulo_peca = {("torso", 0): "selo_peito", ("torso", 1): "selo_peito",
                   ("torso", 2): "selo_peito",
                   ("toga_torso", 1): "broche_toga",
                   ("toga_torso", 2): "broche_toga"}
    # barra e selo dividem o material ouro do torso; a barra entra
    # junto no mesmo primitivo, nomeada pelo conjunto do peito
    for (malha, mat), lista in sorted(TRIS.items()):
        pos, nor, uv, idx = [], [], [], []
        for p0, p1, p2, n, uv0, uv1, uv2 in lista:
            base = len(pos)
            pos += [p0, p1, p2]; nor += [n, n, n]; uv += [uv0, uv1, uv2]
            idx += [base, base + 1, base + 2]
        dados_pos = b"".join(struct.pack("<3f", *p) for p in pos)
        dados_nor = b"".join(struct.pack("<3f", *n) for n in nor)
        dados_uv = b"".join(struct.pack("<2f", *u) for u in uv)
        dados_idx = b"".join(struct.pack("<I", i) for i in idx)
        prim = {"attributes": {
                    "POSITION": acessor(
                        dados_pos, "VEC3", 5126,
                        [min(p[k] for p in pos) for k in range(3)],
                        [max(p[k] for p in pos) for k in range(3)]),
                    "NORMAL": acessor(dados_nor, "VEC3", 5126),
                    "TEXCOORD_0": acessor(dados_uv, "VEC2", 5126)},
                "indices": acessor(dados_idx, "SCALAR", 5125),
                "material": mat,
                "extras": {"peca": rotulo_peca[(malha, mat)]}}
        g["meshes"][indice_malha[malha]]["primitives"].append(prim)

    arquivos_imagem = ["pintura_atlas.png", "glow_atlas.png",
                       "metal_ouro_atlas.png"]
    for imagem, arquivo in zip(g["images"], arquivos_imagem):
        dados = open(os.path.join(D3, arquivo), "rb").read()
        vistas_novas.append(empurrar(dados))
        imagem["bufferView"] = len(vistas_novas) - 1
    g["bufferViews"] = vistas_novas
    g["buffers"] = [{"byteLength": len(novo_bin)}]

    texto = json.dumps(g, separators=(",", ":")).encode()
    while len(texto) % 4:
        texto += b" "
    while len(novo_bin) % 4:
        novo_bin.append(0)
    total = 12 + 8 + len(texto) + 8 + len(novo_bin)
    with open(caminho, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, total))
        f.write(struct.pack("<II", len(texto), 0x4E4F534A))
        f.write(texto)
        f.write(struct.pack("<II", len(novo_bin), 0x004E4942))
        f.write(novo_bin)
    print("peito aplicado:", {k: len(v) for k, v in sorted(TRIS.items())},
          "triangulos novos")


def registrar_layout():
    caminho = os.path.join(PACOTE, "data", "atlas_pintura_uv.json")
    if not os.path.exists(caminho):
        return
    with open(caminho) as f:
        layout = json.load(f)
    layout["ilhas_peito"] = {
        "selo_peito": {"nome": "peito: selo dourado concentrico",
                       "retangulo": list(ILHA_SELO)},
        "barra_selo": {"nome": "peito: barra horizontal do selo",
                       "retangulo": list(ILHA_BARRA)},
        "broche_toga": {"nome": "broche da toga com gema ciano",
                        "retangulo": list(ILHA_BROCHE)}}
    with open(caminho, "w") as f:
        json.dump(layout, f, ensure_ascii=False, indent=1)


if __name__ == "__main__":
    construir()
    pintar()
    aplicar_glb()
    registrar_layout()
