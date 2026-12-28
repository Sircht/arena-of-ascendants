"""Ícones das skills da Solenne, recortados da folha pintada 3 x 2 (básico, Q, E / Shift, R, passiva).
Uso: python ferramentas/solenne/icones_pintados.py <folha.png>   (numpy e pillow)
Saída: assets/ui/icones_skill_pintados/solenne/solenne_<skill>.png e _pb.png (cinza = em recarga)."""
import os
import sys
import numpy as np
from PIL import Image

N = 256
SAIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/ui/icones_skill_pintados/solenne")
NOMES = ("basico", "q", "e", "shift", "r", "passiva")
ESCALA = {"q": 1.0, "r": .86}      # o raio do Q vai de ponta a ponta; o resto recua


def centrar(a, escala):
    """encolhe o desenho e completa com o fundo da própria folha, para as pontas não saírem do recorte redondo"""
    im = Image.fromarray(a)
    n = round(im.width * escala)
    fundo = Image.new("RGB", im.size, tuple(int(v) for v in np.median(a[:12].reshape(-1, 3), axis=0)))
    fundo.paste(im.resize((n, n), Image.LANCZOS), ((im.width - n) // 2,) * 2)
    return fundo


if __name__ == "__main__":
    os.makedirs(SAIDA, exist_ok=True)
    folha = np.asarray(Image.open(sys.argv[1]).convert("RGB"))
    L = folha.shape[0] // 2
    for i, nome in enumerate(NOMES):
        y, x = i // 3 * L, i % 3 * L
        im = centrar(folha[y + 6:y + L - 6, x + 6:x + L - 6], ESCALA.get(nome, .8)).resize((512, 512), Image.LANCZOS)
        yy, xx = np.mgrid[0:512, 0:512]
        redondo = np.clip(254.5 - np.hypot(xx - 255.5, yy - 255.5), 0, 1) * 255
        c = Image.fromarray(np.dstack([np.asarray(im), redondo]).astype(np.uint8)).resize((N, N), Image.LANCZOS)
        c.save(os.path.join(SAIDA, "solenne_%s.png" % nome))
        b = np.asarray(c).astype(float)
        g = b[..., :3] @ [.30, .59, .11] * .62
        Image.fromarray(np.dstack([g, g, g, b[..., 3]]).astype(np.uint8)).save(os.path.join(SAIDA, "solenne_%s_pb.png" % nome))
