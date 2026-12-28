"""Gera assets/tekton/3d/tekton.glb (malha, pintura, esqueleto, clipes e panos simulados) do zero.
Uso: python ferramentas/tekton/gerar.py [saida.glb] [--so-clipes] [--so-pintura]
Usa as ferramentas de base da Vesper (malha, geometria e escrita do arquivo) com o modelo e a pintura daqui.
Precisa de: numpy, scipy, pillow e bpy (só para o cálculo de sombra)."""
import os
import pickle
import sys
import tempfile
AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [AQUI, os.path.join(AQUI, "../vesper")]
import modelo, animacao, geometria, glb, pintura

# o obelisco é ampliado na partida e as fitas são a maior área lisa: ganham textura
geometria.PRIOR = {"obe_quina": 1.2, "obe_luz": 1.5, "obe": 3.6, "cristal": 1.6, "anel": 1.0, "gema": 1.6, "fita": 1.15, "ombro": 1.3, "peito": 1.3, "frente": 1.1, "nucleo": .4, "perna_luz": .3, "canela_luz": .3, "braco_luz": .3, "ante_luz": .3, "quadril": .4, "dedo": .7, "palma": .7}

if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    saida = args[0] if args else os.path.join(AQUI, "../../assets/tekton/3d/tekton.glb")
    os.makedirs(os.path.dirname(os.path.abspath(saida)), exist_ok=True)
    memo = os.path.join(tempfile.gettempdir(), "tekton_malha.pkl")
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
