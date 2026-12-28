"""Gera assets/anthares/3d/anthares.glb (malha, pintura, esqueleto, clipes e panos simulados) do zero.
Uso: python ferramentas/anthares/gerar.py [saida.glb] [--so-clipes] [--so-pintura]
Usa as ferramentas de base da Vesper (malha, geometria e escrita do arquivo) e a pose e a pintura de base do Mori.
Precisa de: numpy, scipy, pillow e bpy (só para o cálculo de sombra)."""
import os
import pickle
import sys
import tempfile
AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [AQUI, os.path.join(AQUI, "../vesper")]
import animacao, geometria, glb, pintura

# elmo, braço tatuado, lâmina e cinturão leem primeiro; panos de baixo e couro escondido ganham menos textura
geometria.PRIOR = {"elmo": 1.5, "viseira": 1.8, "coroa": 1.5, "rosto": 1.3, "barba": 1.2, "asa_": .9, "nu_": 1.5, "mao_nua": 1.1, "tunica": 1.4, "faixa_peito": 1.1, "cinto": 1.35, "broche": 1.3, "ombreira": 1.15, "bracal": 1.2,
                   "saia_fundo": .7, "saia_linho": .7, "saia": 1.0, "capa": .85, "manto": .9, "calca": .6, "panturrilha": .4, "quadril": .4, "tronco": .8, "bota": .8, "bolsa": .8, "fenda": .3, "lc_lamina": 1.7, "lc_fio": .9, "lc_": 1.2, "fogo": .6}


if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    saida = args[0] if args else os.path.join(AQUI, "../../assets/anthares/3d/anthares.glb")
    os.makedirs(os.path.dirname(os.path.abspath(saida)), exist_ok=True)
    memo = os.path.join(tempfile.gettempdir(), "anthares_malha.pkl")
    if ("--so-clipes" in sys.argv or "--so-pintura" in sys.argv) and os.path.exists(memo):
        G, cor, emi = pickle.load(open(memo, "rb"))
        if "--so-pintura" in sys.argv:
            cor, emi = pintura.pintar(G)
            pickle.dump((G, cor, emi), open(memo, "wb"))
    else:
        G = geometria.gerar()
        geometria.oclusao(G)
        cor, emi = pintura.pintar(G)
        pickle.dump((G, cor, emi), open(memo, "wb"))
    glb.escrever(G, cor, emi, animacao.todos(), saida)
    print("gerado", saida, os.path.getsize(saida) // 1024, "KB,", len(G["idx"]), "triângulos,", len(G["pos"]), "vértices")
