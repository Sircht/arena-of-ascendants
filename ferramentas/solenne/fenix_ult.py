"""Fênix e pena solta da skin Arauto da Fênix: converte as artes de ferramentas/solenne/arte para assets/solenne.
A fênix é vista de cima, voando para a direita, com a cauda na boca da arma e as asas dentro do cone de 70 graus.
Vermelho = tom (0 fundo, 0,5 cor, 1 núcleo), verde = quanto a luz nasce ali, alfa = silhueta. A cor de verdade vem dos
shaders solenne_fenix e solenne_pena. Trocar a arte: mesmo nome, fundo transparente, bico para a direita (pena: ponta para
cima). Uso: python ferramentas/solenne/fenix_ult.py"""
import os
import numpy as np
from PIL import Image, ImageFilter

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, "../../assets/solenne")
CAUDA, BICO, MEIA = .045, .945, .60                 # em raios do cone; MEIA igual em solenne_fenix.gdshader


def le(nome):
    a = np.asarray(Image.open(os.path.join(AQUI, "arte", nome + ".png")).convert("RGBA")).astype(np.float32) / 255
    alfa = np.clip((a[..., 3] - .06) / .94, 0, 1)
    return (a[..., :3] @ np.array([.30, .59, .11], np.float32)) * alfa, alfa


def grava(nome, tom, luz, alfa, lado, contorno, sai=None):
    """leva ao tamanho final e põe um contorno escuro em volta, para ler em cima de chão claro"""
    def leva(c):
        im = Image.fromarray((c * alfa).astype(np.float32))
        return np.asarray(im.transform((lado * 2, lado * 2), Image.AFFINE, sai, Image.BICUBIC).resize((lado, lado), Image.BOX) if sai else im.resize((lado, lado), Image.LANCZOS))
    a = np.clip(leva(np.ones_like(alfa)), 0, 1)
    volta = np.asarray(Image.fromarray((a * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(contorno)).filter(ImageFilter.GaussianBlur(contorno / 5))).astype(np.float32) / 255
    fim = np.maximum(a, volta * .85)
    t = (np.clip(leva(tom), 0, 1) + (fim - a) * .04) / np.maximum(fim, 1e-3)
    g = np.clip(leva(luz), 0, 1) / np.maximum(fim, 1e-3)
    q = (np.dstack([t, g, t * 0, fim]).clip(0, 1) * 255).astype(np.uint8)
    q[q[..., 3] == 0] = 0
    arq = os.path.join(SAIDA, nome)
    Image.fromarray(q, "RGBA").save(arq, optimize=True)
    print(nome, os.path.getsize(arq) // 1024, "KB")


l, a = le("fenix")
ys, xs = np.nonzero(a > .4)
k = (BICO - CAUDA) / (xs.max() - xs.min())           # raios do cone por ponto da arte
meio = (ys.min() + ys.max()) / 2
N = 1024
grava("fenix_ult.png", np.interp(l, (0, .25, .50, .75, .90, 1), (.22, .34, .48, .64, .92, 1)), np.clip((l - .75) * 4, 0, 1), np.clip(a * 1.8, 0, 1), N, 9,
      (1 / (2 * N) / k, 0, xs.min() - CAUDA / k, 0, 2 * MEIA / (2 * N) / k, meio - MEIA / k))
l, a = le("pena")
grava("pena.png", np.interp(l, (0, .45, .62, .80, .92, 1), (.50, .58, .66, .74, .90, 1)), l * 0, np.clip(a * 1.6, 0, 1), 128, 5)
