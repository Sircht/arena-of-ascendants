"""Gera assets/ves/3d/vesper.glb (Vesper, adagas, clipes e capa simulada) do zero.
Uso: python ferramentas/vesper/gerar.py [saida.glb] [--so-clipes]
Precisa de: numpy, scipy, pillow e bpy (só para o cálculo de sombra)."""
import os
import pickle
import sys
import tempfile
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import animacao, geometria, glb, pintura

if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    saida = args[0] if args else os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/ves/3d/vesper.glb")
    memo = os.path.join(tempfile.gettempdir(), "vesper_malha.pkl")
    if "--so-clipes" in sys.argv and os.path.exists(memo):
        G, cor, emi = pickle.load(open(memo, "rb"))      # repinta nada: só reescreve as animações
    else:
        G = geometria.gerar()
        geometria.oclusao(G)
        cor, emi = pintura.pintar(G)
        G.pop("pecas_fn", None)
        pickle.dump((G, cor, emi), open(memo, "wb"))
    glb.escrever(G, cor, emi, animacao.todos(), saida)
    print("gerado", saida, os.path.getsize(saida) // 1024, "KB,", len(G["idx"]), "triângulos,", len(G["pos"]), "vértices")
