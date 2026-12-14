"""Gera as PEÇAS de interface das telas de Seleção, Carregamento Versus e Fim de Partida.

Cada peça é um PNG separado, sem texto escrito dentro (menos a peça VS, que É o emblema VS).
Os textos, posições e tamanhos ficam em data/*_layout.json e data/textos_*.json.
Estas peças são só um ponto de partida: o Christopher pode trocar qualquer PNG por outro com o
mesmo nome (ou mudar o "arquivo" no layout) sem rodar este script.

Uso (precisa de Python 3 + Pillow):
    python ferramentas/gerar_pecas_telas.py
Grava em assets/interface/selecao/, assets/interface/versus/ e assets/interface/fim_partida/.
"""
import math
import os
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageChops

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SS = 3  # superamostragem: desenha 3x maior e reduz (bordas lisas)

AZUL_NOITE = (7, 16, 44)
AZUL = (16, 42, 108)
AZUL_REAL = (28, 72, 178)
AZUL_CLARO = (96, 170, 255)
OURO = (217, 180, 95)
OURO_CLARO = (246, 223, 166)
OURO_ESCURO = (128, 90, 34)
CARMESIM = (122, 16, 34)
CARMESIM_VIVO = (214, 58, 74)
CARMESIM_ESCURO = (52, 6, 16)
VERDE = (52, 168, 92)


def pasta(nome):
    p = os.path.join(RAIZ, "assets", "interface", nome)
    os.makedirs(p, exist_ok=True)
    return p


def nova(w, h):
    return Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))


def salvar(img, w, h, caminho):
    img.resize((w, h), Image.LANCZOS).save(caminho)
    print("peça:", os.path.relpath(caminho, RAIZ))


def grad_v(w, h, topo, baixo):
    """degradê vertical RGBA (tamanho real em pixels de img)"""
    g = Image.new("RGBA", (1, h))
    for y in range(h):
        t = y / max(1, h - 1)
        g.putpixel((0, y), tuple(int(topo[i] + (baixo[i] - topo[i]) * t) for i in range(4)))
    return g.resize((w, h))


def grad_h(w, h, esq, dir_):
    g = Image.new("RGBA", (w, 1))
    for x in range(w):
        t = x / max(1, w - 1)
        g.putpixel((x, 0), tuple(int(esq[i] + (dir_[i] - esq[i]) * t) for i in range(4)))
    return g.resize((w, h))


def mascara_poligono(size, pts):
    m = Image.new("L", size, 0)
    ImageDraw.Draw(m).polygon(pts, fill=255)
    return m


def preencher(img, mascara, cor_img):
    img.alpha_composite(Image.composite(cor_img, Image.new("RGBA", img.size, (0, 0, 0, 0)), mascara))


def contorno(img, pts, cor, larg):
    d = ImageDraw.Draw(img)
    d.line(pts + [pts[0]], fill=cor, width=larg, joint="curve")


def brilho(img, raio):
    """brilho suave ao redor do que já está desenhado"""
    b = img.filter(ImageFilter.GaussianBlur(raio))
    return Image.alpha_composite(b, img)


def gema(d, cx, cy, r, cor_fora=OURO_CLARO, cor_dentro=AZUL_CLARO):
    d.polygon([(cx, cy - r), (cx + r * 0.7, cy), (cx, cy + r), (cx - r * 0.7, cy)], fill=cor_fora + (255,))
    r2 = r * 0.55
    d.polygon([(cx, cy - r2), (cx + r2 * 0.7, cy), (cx, cy + r2), (cx - r2 * 0.7, cy)], fill=cor_dentro + (255,))


def painel(w, h, corte, topo, baixo, borda, borda2=None, larg=2, gemas=True, textura=True):
    """painel de cantos cortados (o estilo dos cartões do jogo)"""
    W, H, c = w * SS, h * SS, corte * SS
    img = nova(w, h)
    pts = [(c, 0), (W - c, 0), (W - 1, c), (W - 1, H - c), (W - c, H - 1), (c, H - 1), (0, H - c), (0, c)]
    preencher(img, mascara_poligono(img.size, pts), grad_v(W, H, topo, baixo))
    if textura:
        # riscas diagonais bem leves (dá "tecido" ao painel sem virar desenho)
        r = Image.new("RGBA", img.size, (0, 0, 0, 0))
        dr = ImageDraw.Draw(r)
        for x in range(-H, W, 22 * SS):
            dr.line([(x, H), (x + H, 0)], fill=(255, 255, 255, 7), width=6 * SS)
        img.alpha_composite(Image.composite(r, Image.new("RGBA", img.size, (0, 0, 0, 0)), mascara_poligono(img.size, pts)))
    contorno(img, pts, borda + (255,), larg * SS)
    if borda2 is not None:
        m = 6 * SS
        pts2 = [(c + m * 0.4, m), (W - c - m * 0.4, m), (W - m, c + m * 0.4), (W - m, H - c - m * 0.4), (W - c - m * 0.4, H - m), (c + m * 0.4, H - m), (m, H - c - m * 0.4), (m, c + m * 0.4)]
        contorno(img, pts2, borda2, max(1, SS))
    if gemas:
        d = ImageDraw.Draw(img)
        gema(d, W / 2, 0 + 5 * SS, 5 * SS)
        gema(d, W / 2, H - 5 * SS, 5 * SS)
    return img


def anel(diam, cor_anel=OURO, cor_brilho=OURO_CLARO, cor_dentro=None, gemas_lado=True, grossura=0.07, cor_gema=AZUL_CLARO):
    """moldura redonda de retrato (miolo transparente: o retrato do herói fica por baixo)"""
    D = diam * SS
    img = nova(diam, diam)
    d = ImageDraw.Draw(img)
    m = int(D * 0.06)
    g = int(D * grossura)
    if cor_dentro is not None:
        d.ellipse([m, m, D - m, D - m], fill=cor_dentro)
    d.ellipse([m, m, D - m, D - m], outline=OURO_ESCURO + (255,), width=g + 2 * SS)
    d.ellipse([m + SS, m + SS, D - m - SS, D - m - SS], outline=cor_anel + (255,), width=g)
    d.ellipse([m + g * 0.35, m + g * 0.35, D - m - g * 0.35, D - m - g * 0.35], outline=cor_brilho + (200,), width=max(1, SS))
    d.ellipse([m + g, m + g, D - m - g, D - m - g], outline=(0, 0, 0, 160), width=max(1, SS))
    if gemas_lado:
        for cx in (m + g * 0.5, D - m - g * 0.5):
            gema(d, cx, D / 2, D * 0.07, OURO_CLARO, cor_gema)
    return img


def pilula(w, h, topo, baixo, borda):
    W, H = w * SS, h * SS
    img = nova(w, h)
    m = Image.new("L", img.size, 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, W - 1, H - 1], radius=H // 2, fill=255)
    preencher(img, m, grad_v(W, H, topo, baixo))
    ImageDraw.Draw(img).rounded_rectangle([SS, SS, W - SS, H - SS], radius=H // 2, outline=borda + (255,), width=2 * SS)
    return img


def botao_ouro(w, h, base=(214, 166, 72), claro=(255, 232, 160), escuro=(120, 78, 22)):
    W, H, c = w * SS, h * SS, int(h * SS * 0.32)
    img = nova(w, h)
    pts = [(c, 0), (W - c, 0), (W - 1, H / 2), (W - c, H - 1), (c, H - 1), (0, H / 2)]
    preencher(img, mascara_poligono(img.size, pts), grad_v(W, H, claro + (255,), escuro + (255,)))
    # faixa de brilho no meio
    meio = grad_v(W, H, (255, 255, 255, 0), (255, 255, 255, 0))
    ImageDraw.Draw(meio).rectangle([0, int(H * 0.08), W, int(H * 0.42)], fill=(255, 250, 220, 50))
    img.alpha_composite(Image.composite(meio, Image.new("RGBA", img.size, (0, 0, 0, 0)), mascara_poligono(img.size, pts)))
    contorno(img, pts, (90, 56, 14, 255), 3 * SS)
    m = 7 * SS
    pts2 = [(c + m * 0.5, m), (W - c - m * 0.5, m), (W - m * 1.6, H / 2), (W - c - m * 0.5, H - m), (c + m * 0.5, H - m), (m * 1.6, H / 2)]
    contorno(img, pts2, (255, 240, 190, 170), max(1, SS))
    return img


def faixa_equipe(w, h, cor_a, cor_b, borda, espelhar=False):
    """faixa horizontal do carregamento versus: retrato numa ponta, banner do jogador no resto"""
    W, H = w * SS, h * SS
    img = nova(w, h)
    inc = int(H * 0.18)
    pts = [(0, 0), (W - 1, 0), (W - 1 - inc, H - 1), (0, H - 1)]
    m = mascara_poligono(img.size, pts)
    preencher(img, m, grad_h(W, H, cor_a + (240,), cor_b + (225,)))
    # penas/riscas diagonais de "estandarte"
    r = Image.new("RGBA", img.size, (0, 0, 0, 0))
    dr = ImageDraw.Draw(r)
    for i, x in enumerate(range(int(W * 0.45), W + H, 26 * SS)):
        dr.line([(x, -10), (x - H * 0.9, H + 10)], fill=(255, 255, 255, 10 + (i % 3) * 5), width=(9 + (i % 2) * 6) * SS)
    img.alpha_composite(Image.composite(r, Image.new("RGBA", img.size, (0, 0, 0, 0)), m))
    # luz na borda de cima
    luz = grad_v(W, H, (255, 255, 255, 34), (255, 255, 255, 0))
    img.alpha_composite(Image.composite(luz, Image.new("RGBA", img.size, (0, 0, 0, 0)), m))
    contorno(img, pts, borda + (255,), 2 * SS)
    d = ImageDraw.Draw(img)
    d.line([(0, 4 * SS), (W - 1, 4 * SS)], fill=OURO_CLARO + (90,), width=SS)
    if espelhar:
        img = img.transpose(Image.FLIP_LEFT_RIGHT)
    return img


def moldura_quadrada(lado, cor, cor2):
    L = lado * SS
    img = nova(lado, lado)
    d = ImageDraw.Draw(img)
    g = 5 * SS
    d.rectangle([0, 0, L - 1, L - 1], outline=OURO_ESCURO + (255,), width=g + 2 * SS)
    d.rectangle([SS, SS, L - 1 - SS, L - 1 - SS], outline=cor + (255,), width=g)
    d.rectangle([g + SS, g + SS, L - g - SS, L - g - SS], outline=cor2 + (200,), width=SS)
    for (x, y) in [(0, 0), (L, 0), (0, L), (L, L)]:
        gema(d, min(max(x, 7 * SS), L - 7 * SS), min(max(y, 7 * SS), L - 7 * SS), 7 * SS)
    return img


def barra(w, h, topo, baixo, borda=None, raio=None):
    W, H = w * SS, h * SS
    img = nova(w, h)
    m = Image.new("L", img.size, 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, W - 1, H - 1], radius=raio * SS if raio else H // 2, fill=255)
    preencher(img, m, grad_v(W, H, topo, baixo))
    if borda:
        ImageDraw.Draw(img).rounded_rectangle([0, 0, W - 1, H - 1], radius=raio * SS if raio else H // 2, outline=borda, width=SS)
    return img


def linha_titulo(w, h, cor):
    W, H = w * SS, h * SS
    img = nova(w, h)
    d = ImageDraw.Draw(img)
    for x in range(W):
        t = 1.0 - abs(x - W / 2) / (W / 2)
        d.line([(x, H // 2 - SS), (x, H // 2 + SS)], fill=cor + (int(255 * min(1, t * 1.6)),))
    img2 = img
    d2 = ImageDraw.Draw(img2)
    gema(d2, W / 2, H / 2, H * 0.42, OURO_CLARO, cor)
    gema(d2, W / 2 - H * 0.8, H / 2, H * 0.22, OURO_CLARO, cor)
    gema(d2, W / 2 + H * 0.8, H / 2, H * 0.22, OURO_CLARO, cor)
    return img2


def emblema_vs(w, h):
    """o emblema VS (peça própria): letras douradas com contorno azul e uma gema no meio"""
    W, H = w * SS, h * SS
    img = nova(w, h)
    fonte = ImageFont.truetype(os.path.join(RAIZ, "assets", "fontes", "Oswald.ttf"), int(H * 0.86))
    mask = Image.new("L", img.size, 0)
    dm = ImageDraw.Draw(mask)
    bb = dm.textbbox((0, 0), "VS", font=fonte)
    tx = (W - (bb[2] - bb[0])) / 2 - bb[0]
    ty = (H - (bb[3] - bb[1])) / 2 - bb[1]
    dm.text((tx, ty), "VS", font=fonte, fill=255)
    # contorno grosso azul escuro + brilho azul
    grosso = mask.filter(ImageFilter.MaxFilter(15 * SS // 3 * 2 + 1))
    sombra = Image.new("RGBA", img.size, AZUL_NOITE + (255,))
    img.alpha_composite(Image.composite(sombra, Image.new("RGBA", img.size, (0, 0, 0, 0)), grosso))
    luz = Image.new("RGBA", img.size, AZUL_CLARO + (150,))
    brilho_m = grosso.filter(ImageFilter.GaussianBlur(14 * SS))
    fundo = Image.composite(luz, Image.new("RGBA", img.size, (0, 0, 0, 0)), brilho_m)
    fundo.alpha_composite(img)
    img = fundo
    ouro = grad_v(W, H, (255, 244, 200, 255), (176, 120, 40, 255))
    ImageDraw.Draw(ouro).rectangle([0, int(H * 0.48), W, int(H * 0.52)], fill=(255, 250, 225, 255))
    img.alpha_composite(Image.composite(ouro, Image.new("RGBA", img.size, (0, 0, 0, 0)), mask))
    d = ImageDraw.Draw(img)
    gema(d, W / 2, H * 0.5, H * 0.13, OURO_CLARO, AZUL_CLARO)
    return img


def selo_faixa(w, h, topo, baixo, borda):
    """fita do selo MVP (sem texto: o jogo escreve MVP / MVP DA EQUIPE)"""
    W, H = w * SS, h * SS
    img = nova(w, h)
    p = int(W * 0.09)
    corpo = [(p, 0), (W - p, 0), (W - p, H - 1), (p, H - 1)]
    cauda_e = [(0, H * 0.22), (p * 1.4, H * 0.22), (p * 1.4, H * 0.96), (0, H * 0.96), (p * 0.55, H * 0.59)]
    cauda_d = [(W - 1, H * 0.22), (W - p * 1.4, H * 0.22), (W - p * 1.4, H * 0.96), (W - 1, H * 0.96), (W - p * 0.55, H * 0.59)]
    for pts, esc in [(cauda_e, 0.7), (cauda_d, 0.7), (corpo, 1.0)]:
        t = tuple(int(c * esc) for c in topo[:3]) + (255,)
        b = tuple(int(c * esc) for c in baixo[:3]) + (255,)
        preencher(img, mascara_poligono(img.size, pts), grad_v(W, H, t, b))
        contorno(img, pts, borda + (255,), 2 * SS)
    d = ImageDraw.Draw(img)
    gema(d, p * 2.2, H / 2, H * 0.2, OURO_CLARO, AZUL_CLARO)
    gema(d, W - p * 2.2, H / 2, H * 0.2, OURO_CLARO, AZUL_CLARO)
    return img


def brilho_chao(w, h, cor):
    W, H = w, h
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse([W * 0.08, H * 0.25, W * 0.92, H * 0.75], fill=cor + (150,))
    return img.filter(ImageFilter.GaussianBlur(h * 0.18))


def main():
    # ------------------------------------------------ SELEÇÃO
    s = pasta("selecao")
    salvar(painel(1920, 124, 0, (6, 14, 40, 236), (12, 30, 80, 236), OURO, None, 2, gemas=False), 1920, 124, os.path.join(s, "barra-topo.png"))
    salvar(painel(470, 100, 26, (16, 40, 104, 235), (8, 20, 56, 235), OURO, OURO_CLARO + (110,)), 470, 100, os.path.join(s, "caixa-modo.png"))
    salvar(painel(320, 100, 26, (16, 40, 104, 235), (8, 20, 56, 235), OURO, OURO_CLARO + (110,)), 320, 100, os.path.join(s, "caixa-tempo.png"))
    salvar(botao_ouro(380, 96), 380, 96, os.path.join(s, "botao-confirmar.png"))
    salvar(painel(500, 640, 30, (10, 26, 72, 222), (5, 13, 38, 228), OURO, OURO_CLARO + (90,)), 500, 640, os.path.join(s, "painel-equipe.png"))
    salvar(painel(456, 156, 18, (22, 50, 120, 210), (10, 22, 60, 220), (150, 120, 70), None, 2, gemas=False), 456, 156, os.path.join(s, "cartao-aliado.png"))
    salvar(painel(456, 156, 18, (34, 78, 176, 225), (12, 30, 84, 230), AZUL_CLARO, OURO_CLARO + (140,), 3, gemas=False), 456, 156, os.path.join(s, "cartao-aliado-voce.png"))
    salvar(anel(256), 256, 256, os.path.join(s, "moldura-retrato.png"))
    salvar(anel(256, cor_anel=(255, 214, 120), cor_brilho=(255, 250, 220), grossura=0.085), 256, 256, os.path.join(s, "moldura-retrato-selecionado.png"))
    salvar(anel(256, cor_anel=(95, 88, 80), cor_brilho=(150, 140, 120), cor_gema=(90, 90, 100)), 256, 256, os.path.join(s, "moldura-retrato-bloqueado.png"))
    salvar(pilula(210, 46, (255, 222, 130, 255), (190, 140, 50, 255), (110, 70, 20)), 210, 46, os.path.join(s, "selo-escolhendo.png"))
    salvar(pilula(210, 46, (110, 220, 140, 255), (34, 130, 70, 255), (18, 80, 40)), 210, 46, os.path.join(s, "selo-confirmado.png"))
    salvar(pilula(210, 46, (90, 110, 150, 255), (40, 54, 84, 255), (24, 30, 50)), 210, 46, os.path.join(s, "selo-bot.png"))
    salvar(painel(1920, 230, 0, (8, 20, 58, 226), (4, 10, 30, 240), OURO, None, 2, gemas=True), 1920, 230, os.path.join(s, "faixa-herois.png"))
    salvar(painel(700, 270, 24, (10, 24, 66, 200), (5, 12, 34, 215), OURO, OURO_CLARO + (80,)), 700, 270, os.path.join(s, "painel-habilidades.png"))
    salvar(anel(128, grossura=0.09, gemas_lado=False), 128, 128, os.path.join(s, "moldura-habilidade.png"))
    salvar(anel(128, cor_anel=(255, 200, 90), grossura=0.11, gemas_lado=False), 128, 128, os.path.join(s, "moldura-habilidade-ultimate.png"))
    salvar(painel(520, 66, 20, (250, 226, 160, 240), (196, 150, 64, 240), OURO_ESCURO, (255, 248, 220, 160), 2, gemas=False, textura=False), 520, 66, os.path.join(s, "faixa-funcao.png"))
    salvar(painel(980, 74, 22, (150, 24, 40, 238), (80, 10, 22, 240), OURO, OURO_CLARO + (100,), 2, gemas=False), 980, 74, os.path.join(s, "aviso.png"))
    # ------------------------------------------------ VERSUS
    v = pasta("versus")
    salvar(faixa_equipe(820, 160, (14, 40, 120), (8, 22, 70), OURO), 820, 160, os.path.join(v, "faixa-aliada.png"))
    salvar(faixa_equipe(820, 160, (120, 14, 30), (60, 6, 16), OURO, espelhar=True), 820, 160, os.path.join(v, "faixa-inimiga.png"))
    salvar(moldura_quadrada(176, OURO, AZUL_CLARO), 176, 176, os.path.join(v, "moldura-retrato-aliado.png"))
    salvar(moldura_quadrada(176, OURO, CARMESIM_VIVO), 176, 176, os.path.join(v, "moldura-retrato-inimigo.png"))
    salvar(barra(420, 16, (4, 8, 20, 230), (10, 16, 34, 230), (120, 100, 60, 200)), 420, 16, os.path.join(v, "barra-carga-fundo.png"))
    salvar(barra(420, 16, (140, 220, 255, 255), (30, 120, 220, 255)), 420, 16, os.path.join(v, "barra-carga-aliada.png"))
    salvar(barra(420, 16, (255, 140, 150, 255), (190, 30, 50, 255)), 420, 16, os.path.join(v, "barra-carga-inimiga.png"))
    salvar(emblema_vs(420, 300), 420, 300, os.path.join(v, "emblema-vs.png"))
    salvar(linha_titulo(560, 28, AZUL_CLARO), 560, 28, os.path.join(v, "enfeite-titulo-aliado.png"))
    salvar(linha_titulo(560, 28, CARMESIM_VIVO), 560, 28, os.path.join(v, "enfeite-titulo-inimigo.png"))
    salvar(linha_titulo(700, 28, OURO), 700, 28, os.path.join(v, "enfeite-modo.png"))
    salvar(painel(1000, 86, 20, (8, 18, 48, 215), (4, 10, 28, 225), OURO, OURO_CLARO + (80,)), 1000, 86, os.path.join(v, "caixa-dica.png"))
    salvar(barra(1100, 20, (4, 8, 20, 230), (10, 16, 34, 230), (217, 180, 95, 230)), 1100, 20, os.path.join(v, "barra-geral-fundo.png"))
    salvar(barra(1100, 20, (255, 236, 170, 255), (200, 140, 40, 255)), 1100, 20, os.path.join(v, "barra-geral.png"))
    # ------------------------------------------------ FIM DE PARTIDA
    f = pasta("fim_partida")
    salvar(painel(440, 250, 24, (12, 28, 76, 205), (5, 12, 34, 220), (190, 160, 100), OURO_CLARO + (70,)), 440, 250, os.path.join(f, "cartao-jogador.png"))
    salvar(painel(440, 250, 24, (40, 34, 24, 220), (14, 12, 10, 228), (255, 214, 120), OURO_CLARO + (170,), 3), 440, 250, os.path.join(f, "cartao-jogador-mvp.png"))
    salvar(painel(440, 250, 24, (44, 10, 20, 210), (16, 4, 10, 225), (200, 80, 90), (255, 160, 170, 80)), 440, 250, os.path.join(f, "cartao-jogador-derrota.png"))
    salvar(selo_faixa(380, 84, (255, 226, 140, 255), (170, 118, 36, 255), (96, 60, 14)), 380, 84, os.path.join(f, "selo-mvp.png"))
    salvar(botao_ouro(420, 84, claro=(30, 60, 140), escuro=(8, 20, 60)), 420, 84, os.path.join(f, "botao-continuar.png"))
    brilho_chao(1600, 320, (90, 150, 255)).save(os.path.join(f, "brilho-chao.png"))
    print("peça:", "assets/interface/fim_partida/brilho-chao.png")
    salvar(linha_titulo(360, 24, OURO), 360, 24, os.path.join(f, "enfeite-placar.png"))


if __name__ == "__main__":
    main()
