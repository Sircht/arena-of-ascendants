"""Coelho de fogo da skin Grand Circus da Ember, desenhado no traço das chamas do jogo (borda vermelha, laranja, miolo claro):
visto da câmera da arena ele tem uns 50 pixels, então o que conta é a silhueta. Monta
  assets/vfx/vorana/coelhos.png             (512 x 256: o que corre à esquerda, o que pula da cartola à direita)
  assets/vfx/projeteis/vorana_circo_q_*.png (folha do Q: 4 quadros de voo e 4 apagando, aliado laranja e inimigo vermelho)
Uso: python ferramentas/vorana/coelho_circo.py"""
import os
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage
VFX = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/vfx")
Z = 4                                   # desenha grande e reduz
LARANJA = ((120, 16, 10), (236, 58, 12), (255, 138, 22), (255, 214, 92))
VERMELHO = ((92, 4, 30), (214, 16, 48), (255, 74, 84), (255, 196, 176))


def folha(d, p0, p1, larg, curva=0.0):
    """orelha, pata ou língua de fogo: gorda perto do começo, ponta fina, com curva para o lado"""
    p0, p1 = np.array(p0, float), np.array(p1, float)
    n = np.array([-(p1 - p0)[1], (p1 - p0)[0]]) / (np.linalg.norm(p1 - p0) + 1e-6)
    t = np.linspace(0, 1, 24)
    meio = p0 + (p1 - p0) * t[:, None] + n * (np.sin(t * np.pi / 2) ** 2 * (1 - t * .0) * curva)[:, None]
    g = larg * np.sin(np.pi * (t * .82 + .18) ** .8)[:, None]
    d.polygon([tuple(v * Z) for v in np.vstack([meio + n * g, (meio - n * g)[::-1]])], fill=255)


def bola(d, x, y, rx, ry, graus=0):
    a = np.linspace(0, 2 * np.pi, 40)
    c, s = np.cos(np.radians(graus)), np.sin(np.radians(graus))
    px, py = np.cos(a) * rx, np.sin(a) * ry
    d.polygon([((x + u * c - v * s) * Z, (y + u * s + v * c) * Z) for u, v in zip(px, py)], fill=255)


def pintar(larg, alt, corpo, fogo, olho, cores, borda=5.0):
    """corpo e fogo são desenhos separados: o risco escuro entre os dois mantém o coelho legível dentro da chama"""
    def mascara(f):
        im = Image.new("L", (larg * Z, alt * Z))
        f(ImageDraw.Draw(im))
        return ndimage.gaussian_filter(np.asarray(im, np.float32) / 255, Z * 1.1) > .5
    rgb, a = np.zeros((alt * Z, larg * Z, 3), np.float32), np.zeros((alt * Z, larg * Z), np.float32)
    c = [np.array(k, np.float32) for k in cores]
    for f, tons in ((fogo, (c[0], c[1], c[1] * .5 + c[2] * .5, c[2])), (corpo, c)):
        m = mascara(f)
        prof = ndimage.distance_transform_edt(m) / Z
        y = np.linspace(0, 3.5, alt * Z)[:, None]                       # a luz vem de cima: o miolo claro desce menos
        for k, lim in enumerate((0, borda * .62, borda * 1.35, borda * 2.3)):
            onde = m & (prof > lim + (y if k > 1 else 0))
            rgb[onde] = tons[k]
        a[m] = 255
    d = Image.fromarray(np.dstack([rgb, a]).astype(np.uint8))
    if olho:
        x, y, r = olho
        ImageDraw.Draw(d).ellipse([(x - r * .8) * Z, (y - r) * Z, (x + r * .8) * Z, (y + r) * Z], fill=cores[0] + (255,))
    return d.resize((larg, alt), Image.BOX)


def correndo(fase, cores, L=256, A=256, k=1.0, ox=0, oy=0):
    """galope em 4 tempos: as patas abrem e fecham, a cauda de fogo ondula"""
    ab, on = np.cos(fase), np.sin(fase)
    P = lambda x, y: (ox + x * k, oy + y * k)
    def corpo(d):
        bola(d, *P(128, 158), 52 * k, 31 * k, -8)                       # tronco
        bola(d, *P(92, 160), 35 * k, 34 * k)                            # anca
        bola(d, *P(192, 128), 29 * k, 24 * k, 12)                       # cabeça
        bola(d, *P(165, 144), 26 * k, 23 * k)                           # pescoço
        folha(d, P(184, 112), P(122, 44 + 6 * on), 12 * k, 10 * k)      # orelhas para trás
        folha(d, P(198, 110), P(168, 30 + 6 * on), 12 * k, 10 * k)
        folha(d, P(160, 168), P(222 - 22 * (1 - ab), 196 + 8 * (1 - ab)), 10 * k, -6 * k)
        folha(d, P(148, 174), P(204 - 26 * (1 - ab), 214 + 2 * (1 - ab)), 10 * k, -6 * k)
        folha(d, P(88, 178), P(34 + 26 * (1 - ab), 214), 13 * k, 8 * k)
        bola(d, *P(56, 146), 13 * k, 12 * k)                            # rabo
    def fogo(d):
        for i, (x0, y0, x1, y1, g) in enumerate(((120, 132, 30, 82, 20), (100, 150, 4, 122, 24), (96, 172, 2, 168, 22), (110, 184, 26, 204, 16))):
            folha(d, P(x0, y0), P(x1, y1 + 11 * np.sin(fase + i * 1.7)), g * k, 9 * k * np.cos(fase + i))
    return pintar(L, A, corpo, fogo, (*P(201, 123), 6 * k), cores, 5.5 * k ** .5)


def pulando(cores):
    """de frente e em pé, saindo da boca da cartola: orelhas altas e o corpo que vira chama"""
    def corpo(d):
        bola(d, 128, 176, 36, 46)
        bola(d, 128, 122, 37, 32)
        folha(d, (110, 100), (88, 8), 15, -8)
        folha(d, (146, 100), (172, 12), 15, 8)
        folha(d, (102, 160), (60, 136), 13, 8)                          # braços abertos
        folha(d, (154, 160), (196, 136), 13, -8)
    def fogo(d):
        for x0, x1, y1, g in ((100, 48, 168, 22), (156, 208, 168, 22), (90, 28, 206, 20), (166, 228, 206, 20)):
            folha(d, (x0, 232), (x1, y1), g, 8 if x1 > 128 else -8)
        bola(d, 128, 226, 56, 30)
    im = pintar(256, 256, corpo, fogo, None, cores, 5.5)
    d = ImageDraw.Draw(im)
    for x in (114, 142):
        d.ellipse([x - 5, 112, x + 5, 126], fill=cores[0] + (255,))
    d.polygon([(123, 131), (133, 131), (128, 137)], fill=cores[0] + (255,))
    return im


if __name__ == "__main__":
    par = Image.new("RGBA", (512, 256))
    par.paste(correndo(0.5, LARANJA), (0, 0))
    par.paste(pulando(LARANJA), (256, 0))
    par.save(os.path.join(VFX, "vorana/coelhos.png"), optimize=True)
    L, A = 256, 144
    ruido = ndimage.zoom(np.random.default_rng(7).random((10, 17)), (A / 10, L / 17), order=3)[:A, :L]
    for lado, cores in (("aliado", LARANJA), ("inimigo", VERMELHO)):
        atlas = Image.new("RGBA", (L * 8, A))
        for i in range(8):
            q = np.asarray(correndo(min(i, 3) * np.pi / 2, cores, L, A, .68, 96, -12)).astype(np.float32)
            if i > 3:                                                   # apaga queimando de trás para a frente
                frente = np.clip((np.arange(L) - 60) / 180, 0, 1)
                q[..., 3] *= np.clip((ruido + frente * .5 - (i - 3) / 4.6 * 1.45) * 12, 0, 1)
            atlas.paste(Image.fromarray(q.astype(np.uint8)), (L * i, 0))
        atlas.save(os.path.join(VFX, "projeteis/vorana_circo_q_%s.png" % lado), optimize=True)
