"""Retratos, avatar, aura do lobo e ícones do Sirius e do Raijin, recortados da arte do conceito (arte/conceito.webp) e completados com
raios desenhados aqui. Uso: python ferramentas/sirius/artes.py   (precisa de pillow, numpy e scipy)
Depois: python ferramentas/gerar_rostos.py"""
import os
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter
from scipy import ndimage as nd

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.join(AQUI, "../..")
ARTE = Image.open(os.path.join(AQUI, "arte/conceito.webp")).convert("RGB")
CIANO, AZUL, BRANCO, OURO, VIOLETA = (90, 215, 255), (60, 130, 255), (240, 250, 255), (255, 208, 96), (140, 92, 255)
L = 512          # os ícones nascem no dobro do tamanho


def recorta(caixa, esc, chao=None, so_maior=False, luz=()):
    """tira o fundo cinza. `chao`: abaixo disso some também a sombra. `luz`: caixas onde o cinza misturado ao brilho vira transparência"""
    c = ARTE.crop(caixa)
    a = np.asarray(c).astype(float)
    s = np.asarray(c.filter(ImageFilter.MedianFilter(3))).astype(float)
    fundo = np.median(s[[0, 1, 2, -3, -2, -1]].reshape(-1, 3), 0) if caixa[1] > 400 else np.median(s[:6].reshape(-1, 3), 0)
    cinza = np.abs(s - s.mean(2, keepdims=True)).max(2)
    perto = (np.abs(s - fundo).max(2) < 14) & (cinza < 7)
    if chao:
        y = np.arange(a.shape[0])[:, None]
        perto |= (y > chao) & (cinza < 16) & (s.mean(2) > 70) & (s.mean(2) < fundo.mean() + 8)
    lab, n = nd.label(perto)
    tam = nd.sum(perto, lab, range(1, n + 1))
    m = ~np.isin(lab, [i + 1 for i, t in enumerate(tam) if t > 90])
    lab, n = nd.label(m)
    tam = nd.sum(m, lab, range(1, n + 1))
    m = lab == int(np.argmax(tam)) + 1 if so_maior else np.isin(lab, [i + 1 for i, t in enumerate(tam) if t > 60])
    al = np.asarray(Image.fromarray((m * 255).astype("uint8")).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(.7))) / 255.
    for x0, y0, x1, y1 in luz:
        z = np.zeros(m.shape, bool)
        z[y0:y1, x0:x1] = True
        d = np.abs(a - fundo).max(2)
        z &= (a[..., 2] > a[..., 0] - 4) & (a.mean(2) > fundo.mean() - 12) & (d < 80)
        k = np.clip(d / 80, .001, 1)
        a[z] = np.clip((a - fundo * (1 - k[..., None])) / k[..., None], 0, 255)[z]
        al = np.where(z, al * k, al)
    r = Image.fromarray(np.dstack([a, al * 255]).astype("uint8"), "RGBA")
    return r.resize((round(r.width * esc), round(r.height * esc)), Image.LANCZOS)


def raio(p, q, passos=9, torto=.10, semente=1):
    g = np.random.default_rng(semente)
    p, q = np.array(p, float), np.array(q, float)
    n = np.array([-(q - p)[1], (q - p)[0]])
    return [tuple(p + (q - p) * i / passos + n * (0 if i in (0, passos) else g.uniform(-torto, torto))) for i in range(passos + 1)]


def brilha(img, desenha, cor, borra=14, forca=1.0):
    """soma luz: miolo claro e halo colorido"""
    m = Image.new("L", img.size, 0)
    desenha(ImageDraw.Draw(m))
    halo = m.filter(ImageFilter.GaussianBlur(borra))
    halo = ImageChops.add(halo, m.filter(ImageFilter.GaussianBlur(borra / 3)))
    h = np.asarray(halo)[..., None] / 255. * np.array(cor) * forca
    n = np.asarray(m.filter(ImageFilter.GaussianBlur(1)))[..., None] / 255.
    b = np.asarray(img.convert("RGB")).astype(float) + h
    b = b * (1 - n) + (np.array(cor) * .25 + np.array(BRANCO) * .75) * n
    return Image.fromarray(np.clip(b, 0, 255).astype("uint8"), "RGB")


def linha(pontos, larg):
    return lambda d: d.line(pontos, fill=255, width=larg, joint="curve")


def disco(cor=AZUL, meio=(.5, .5)):
    y, x = np.mgrid[0:L, 0:L] / L
    d = np.hypot(x - meio[0], y - meio[1])
    k = np.clip(1 - d * 1.7, 0, 1)[..., None] ** 1.6
    b = np.array([7, 8, 34]) * (1 - k * .4) + np.array(cor) * k * .55
    return Image.fromarray(np.clip(b, 0, 255).astype("uint8"), "RGB")


def cola(img, peca, x, y, giro=0, halo=CIANO, apaga=1.0):
    if giro:
        peca = peca.rotate(giro, Image.BICUBIC, expand=True)
    if apaga < 1:
        peca = peca.copy()
        peca.putalpha(peca.getchannel("A").point(lambda v: int(v * apaga)))
    m = Image.new("L", img.size, 0)
    m.paste(peca.getchannel("A"), (int(x), int(y)))
    h = np.asarray(m.filter(ImageFilter.GaussianBlur(18)))[..., None] / 255. * np.array(halo) * .55
    img = Image.fromarray(np.clip(np.asarray(img).astype(float) + h, 0, 255).astype("uint8"), "RGB")
    img.paste(peca, (int(x), int(y)), peca)
    return img


def salva(img, nome):
    m = Image.new("L", (L * 2, L * 2), 0)
    ImageDraw.Draw(m).ellipse((6, 6, L * 2 - 7, L * 2 - 7), fill=255)
    img = img.convert("RGBA")
    img.putalpha(m.resize((L, L), Image.LANCZOS))
    img = img.resize((256, 256), Image.LANCZOS)
    pasta = os.path.join(RAIZ, "assets/ui/icones_skill_pintados/sirius")
    os.makedirs(pasta, exist_ok=True)
    img.save(os.path.join(pasta, nome + ".png"))
    pb = img.convert("L").point(lambda v: int(v * .62))
    Image.merge("RGBA", (pb, pb, pb, img.getchannel("A"))).save(os.path.join(pasta, nome + "_pb.png"))


def icones(heroi, busto, lobo_frente, lobo_lado, cajado):
    # Centelha: dardo de raio
    i = brilha(disco(), linha(raio((70, 400), (330, 190), 7, .09, 3), 16), AZUL)
    i = brilha(i, linha(raio((130, 440), (330, 190), 6, .10, 5), 7), CIANO)
    i = brilha(i, lambda d: d.polygon([(455, 85), (360, 235), (300, 215), (290, 160)], fill=255), CIANO, 24)
    salva(brilha(i, linha(raio((60, 330), (300, 180), 6, .08, 8), 5), OURO), "sirius_basico")
    # Lança: o cajado disparando, da própria arte
    i = cola(disco(meio=(.35, .45)), cajado, 0, 60)
    salva(i, "sirius_q")
    # Julgamento: raio do céu no anel
    i = brilha(disco(meio=(.5, .75)), lambda d: d.ellipse((90, 340, 422, 450), outline=255, width=9), AZUL)
    i = brilha(i, linha(raio((250, 0), (256, 395), 8, .10, 12), 30), CIANO, 26)
    i = brilha(i, linha(raio((330, 0), (256, 395), 7, .08, 4), 9), OURO)
    i = brilha(i, linha(raio((150, 30), (256, 395), 7, .08, 6), 7), AZUL)
    salva(brilha(i, lambda d: d.ellipse((215, 370, 297, 420), fill=255), BRANCO, 26), "sirius_e")
    # Transposição: ele dentro da esfera
    i = disco()
    for k in range(5):
        i = brilha(i, linha([(0, 140 + 60 * k), (190, 140 + 60 * k)], 5 + k % 2 * 4), VIOLETA if k % 2 else CIANO, 9)
    corpo = heroi.crop((330, 90, 1040, 800)).resize((330, 330), Image.LANCZOS)
    corpo.putalpha(ImageChops.multiply(corpo.getchannel("A"), Image.linear_gradient("L").transpose(Image.FLIP_TOP_BOTTOM).resize((330, 330)).point(lambda v: min(255, v * 4))))
    i = cola(i, corpo, 100, 104)
    i = brilha(i, lambda d: d.ellipse((92, 70, 440, 432), outline=255, width=9), CIANO, 20)
    i = brilha(i, linha(raio((120, 330), (420, 160), 8, .10, 2), 6), CIANO)
    salva(brilha(i, linha(raio((150, 120), (400, 390), 8, .10, 9), 5), OURO), "sirius_shift")
    # Passiva: tambor
    tambor = recorta((246, 58, 338, 176), 3.3, luz=[(0, 0, 92, 118)])
    i = cola(disco(VIOLETA), tambor, 100, 52)
    salva(brilha(i, linha(raio((60, 420), (450, 380), 9, .06, 7), 6), CIANO), "sirius_passiva")
    # Manifestação: o busto do lobo; e a volta: o rosto do mago
    salva(cola(disco(CIANO), busto.resize((int(busto.width * 1.12), int(busto.height * 1.12)), Image.LANCZOS), -20, 60), "sirius_forma")
    rosto = heroi.crop((560, 60, 960, 460)).resize((480, 480), Image.LANCZOS)
    i = brilha(disco(VIOLETA), linha(raio((40, 420), (130, 60), 7, .10, 3), 7), CIANO)
    salva(cola(i, rosto, 16, 40, halo=VIOLETA), "raijin_forma")
    # Ira: a boca aberta e o feixe
    cabeca = lobo_frente.crop((30, 0, 215, 195)).resize((455, 480), Image.LANCZOS)
    i = cola(disco(CIANO), cabeca, 50, -6)
    i = brilha(i, lambda d: d.polygon([(135, 268), (178, 268), (250, 512), (-60, 512)], fill=255), CIANO, 30)
    salva(brilha(i, linha(raio((160, 280), (190, 512), 6, .16, 4), 8), OURO), "sirius_r")
    # Presas: duas curvas que se cruzam
    i = disco(CIANO)
    for s, cor in ((-1, CIANO), (1, CIANO)):
        t = np.linspace(0, 1, 30)
        x, y = 256 + s * 165 * np.sin(np.pi * t * 1.15 + .25) * (1 - t * .25), 455 - 400 * t
        g = 3 + 22 * np.sin(np.pi * np.clip(t * .9, 0, 1))
        pol = list(zip(x + g, y)) + list(zip(x - g, y))[::-1]
        i = brilha(i, lambda d: d.polygon(pol, fill=255), cor, 18)
    salva(brilha(i, linha(raio((90, 190), (420, 150), 8, .08, 5), 6), OURO), "raijin_basico")
    # Rugido: orbe
    i = brilha(disco(CIANO), lambda d: d.ellipse((60, 60, 452, 452), outline=255, width=6), AZUL)
    i = brilha(i, lambda d: d.ellipse((186, 186, 326, 326), fill=255), CIANO, 44)
    for k in range(9):
        a = k * 2 * np.pi / 9 + .2
        i = brilha(i, linha(raio((256 + 70 * np.cos(a), 256 + 70 * np.sin(a)), (256 + 195 * np.cos(a + .2), 256 + 195 * np.sin(a + .2)), 5, .16, k), 6), OURO if k % 3 == 0 else CIANO, 9)
    salva(i, "raijin_q")
    # Caçada: três lobos
    i = disco(CIANO)
    p = lobo_lado.transpose(Image.FLIP_LEFT_RIGHT)
    for x, y, t, f in ((-30, 60, .78, .7), (-60, 300, .78, .7), (60, 160, 1.0, 1)):
        i = cola(i, p.resize((int(p.width * t), int(p.height * t)), Image.LANCZOS), x, y, apaga=f)
    salva(i, "raijin_e")
    # Passo da Tempestade: o lobo e o rastro
    i = disco(CIANO, (.7, .5))
    for k in range(4):
        i = brilha(i, linha(raio((0, 170 + 65 * k), (300, 200 + 40 * k), 8, .05, k), 9 - k), (OURO, CIANO, VIOLETA, CIANO)[k], 12)
    salva(cola(i, p.resize((int(p.width * 1.12), int(p.height * 1.12)), Image.LANCZOS), 40, 110), "raijin_shift")


def main():
    pasta = os.path.join(RAIZ, "assets/sirius")
    heroi = recorta((0, 0, 560, 800), 1.9, 690, True, [(248, 50, 340, 200), (436, 95, 512, 225)])
    corpo = Image.new("RGBA", (1024, 1536))
    h = heroi.resize((1014, round(heroi.height * 1014 / heroi.width)), Image.LANCZOS)
    corpo.alpha_composite(h, (5, 1536 - h.height - 24))
    corpo.save(os.path.join(pasta, "splash_padronizada.png"))
    corpo.save(os.path.join(pasta, "selecao.png"))
    meio = heroi.crop((150, 0, 1050, 900))
    busto_h = Image.new("RGBA", (1024, 1024))
    m = meio.resize((1024, 1024), Image.LANCZOS)
    al = np.asarray(m.getchannel("A")).astype(float) * np.clip((1024 - np.arange(1024)[:, None]) / 160, 0, 1)
    m.putalpha(Image.fromarray(al.astype("uint8")))
    busto_h.alpha_composite(m)
    busto_h.save(os.path.join(pasta, "retrato_padronizado.png"))
    busto_h.save(os.path.join(pasta, "retrato.png"))
    todo = [(0, 0, 400, 400)]
    lobo = recorta((985, 828, 1300, 1078), 1.45, so_maior=True, luz=todo)
    frente = recorta((590, 484, 905, 825), 1.0, luz=todo)
    lado = recorta((880, 520, 1245, 822), 1.0, 285, True, todo)
    cajado = recorta((625, 832, 1020, 1068), 1.35, luz=todo)
    # aura: cabeça de lobo de perfil, quadrada, some para baixo
    aura = Image.new("RGBA", (256, 256))
    b = lobo.resize((256, round(lobo.height * 256 / lobo.width)), Image.LANCZOS)
    aura.alpha_composite(b, (0, 24))
    aura.save(os.path.join(pasta, "aura_lobo.png"))
    icones(heroi, lobo, frente, lado, cajado)
    # avatar
    y, x = np.mgrid[0:L, 0:L] / L
    av = brilha(disco(VIOLETA), linha(raio((30, 400), (120, 40), 8, .10, 3), 6), CIANO)
    av = brilha(av, linha(raio((490, 420), (420, 60), 8, .10, 6), 5), AZUL)
    av = cola(av, heroi.crop((500, 60, 1040, 600)).resize((512, 512), Image.LANCZOS), 0, 24, halo=AZUL)
    av.save(os.path.join(RAIZ, "assets/colecao/avatares/sirius.webp"), quality=90)


if __name__ == "__main__":
    main()
