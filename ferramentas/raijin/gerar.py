"""Gera assets/sirius/3d/raijin.glb (malha, pintura, esqueleto, clipes) do zero.
Uso: python ferramentas/raijin/gerar.py [saida.glb] [--so-clipes] [--so-pintura]
Usa as ferramentas de base da Vesper (malha, geometria e escrita do arquivo) com o modelo e a pintura daqui.
Precisa de: numpy, scipy, pillow e bpy (só para o cálculo de sombra)."""
import os
import pickle
import sys
import tempfile
AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [AQUI, os.path.join(AQUI, "../vesper")]
import modelo, animacao, geometria, glb, pintura

# cabeça primeiro, garras por último
geometria.PRIOR = {"cabeca": 1.6, "olho": 1.6, "sol_cristal": 1.8, "sol_estrela": 1.6, "sol": 1.1, "dente": .7}

if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    saida = args[0] if args else os.path.join(AQUI, "../../assets/sirius/3d/raijin.glb")
    os.makedirs(os.path.dirname(os.path.abspath(saida)), exist_ok=True)
    memo = os.path.join(tempfile.gettempdir(), "raijin_malha.pkl")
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
    cor = cor[::2, ::2] // 4 + cor[1::2, ::2] // 4 + cor[::2, 1::2] // 4 + cor[1::2, 1::2] // 4   # 1024 basta para o lobo na câmera do jogo
    glb.escrever(G, cor, emi, animacao.todos(), saida)
    print("gerado", saida, os.path.getsize(saida) // 1024, "KB,", len(G["idx"]), "triângulos,", len(G["pos"]), "vértices")
