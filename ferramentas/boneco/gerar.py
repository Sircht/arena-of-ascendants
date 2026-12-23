"""Linha de montagem comum: malha -> sombra -> pintura -> clipes -> GLB."""
import os
import pickle
import sys
import tempfile
import numpy as np
from PIL import Image
from . import geometria, glb


def rodar(H, montar, pintar, clipes, saida, pintura_png, malhas, material, prior, soltas=(), fora=(), gerador=""):
    """--so-clipes: reaproveita malha e pintura. --pintura: usa a pintura_png editada à mão em vez de pintar de novo."""
    memo = os.path.join(tempfile.gettempdir(), H.nome.lower() + "_malha.pkl")
    if "--so-clipes" in sys.argv and os.path.exists(memo):
        G, cor, emi = pickle.load(open(memo, "rb"))
    else:
        G = geometria.gerar(montar(), H.ossos, prior)
        geometria.oclusao(G, soltas, fora)
        cor, emi = pintar(G)
        pickle.dump((G, cor, emi), open(memo, "wb"))
        if "--pintura" not in sys.argv:
            Image.fromarray(cor).save(pintura_png)
    if "--pintura" in sys.argv:
        cor = np.array(Image.open(pintura_png).convert("RGB"))
    filtro = next((a.split("=")[1].split(",") for a in sys.argv if a.startswith("--clipes=")), None)
    glb.escrever(H, G, cor, emi, clipes(filtro), saida, malhas, material, gerador)
    print("gerado", saida, os.path.getsize(saida) // 1024, "KB,", len(G["idx"]), "triângulos,", len(G["pos"]), "vértices")
