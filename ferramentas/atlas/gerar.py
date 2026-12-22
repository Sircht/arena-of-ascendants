"""Gera assets/atlas/3d/atlas.glb, atlas_alpha.glb e atlas_beta.glb do zero (malha, textura, rig e clipes).
Uso: python ferramentas/atlas/gerar.py [--so-clipes] [--so-base]
Precisa de: numpy, scipy, pillow e bpy (só para o cálculo de sombra)."""
import os
import pickle
import sys
import tempfile
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import animacao
import geometria
import glb
import pintura
from modelo import OSSOS, J, RAIZ

PASTA = os.path.join(RAIZ, "assets/atlas/3d")
SKINS = {"base": "atlas.glb", "alpha": "atlas_alpha.glb", "beta": "atlas_beta.glb"}


def medir(G, medida):
    """Confere com a malha inteira: nada abaixo do piso, pé parado enquanto apoia."""
    W = G["W"]
    dono = [np.where(W[:, i] > 0)[0] for i in range(len(OSSOS))]
    for nome, (S, er) in medida.items():
        piso, quadro, quem = 9, 0, ""
        for i, (R, T) in enumerate(S):
            Y = np.zeros(len(W))
            for k, b in enumerate(OSSOS):
                d = dono[k]
                if len(d):
                    Y[d] += W[d, k] * ((G["V"][d] - J[b]) @ R[b][1] + T[b][1])
            if Y.min() < piso:
                piso, quadro, quem = Y.min(), i, G["pecas"][G["peca"][Y.argmin()]].nome
        print("%-17s %.2f s  ponto mais baixo %+.3f m (quadro %d, %s) %s" % (nome, (len(S) - 1) / animacao.FPS, piso, quadro, quem, er or ""))


if __name__ == "__main__":
    memo = os.path.join(tempfile.gettempdir(), "atlas_malha.pkl")
    if "--so-clipes" in sys.argv and os.path.exists(memo):
        G, tinta = pickle.load(open(memo, "rb"))        # não repinta: só reescreve as animações
    else:
        G = geometria.gerar()
        M = pintura.Mapa(G, geometria.oclusao(G))
        tinta = {k: pintura.pintar(M, k) for k in SKINS}
        pickle.dump((G, tinta), open(memo, "wb"))
    clipes, medida = animacao.todos(animacao.Corpo(G))
    medir(G, medida)
    r = animacao.RUN
    print("corrida: %.2f m por segundo no modelo, vel_ref %.0f" % (2 * r["passada"] / (r["apoio"] * r["T"]), 2 * r["passada"] / (r["apoio"] * r["T"]) * 1.425 * 24))
    for k, arq in SKINS.items():
        if k != "base" and "--so-base" in sys.argv:
            continue
        glb.escrever(G, *tinta[k], clipes, os.path.join(PASTA, arq))
        print("gerado", arq, os.path.getsize(os.path.join(PASTA, arq)) // 1024, "KB")
