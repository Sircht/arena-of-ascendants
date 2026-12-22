"""Gera assets/war/3d/valeron_imperial.glb (corpo, capa, espada e clipes) do zero.
Uso: python ferramentas/valeron/gerar.py [saida.glb] [--so-clipes]
Precisa de: numpy, scipy, pillow e bpy (bpy só para a sombra de contato)."""
import os
import pickle
import sys
import tempfile
AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import animacao, geometria, glb, pintura

if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    saida = args[0] if args else os.path.join(AQUI, "../../assets/war/3d/valeron_imperial.glb")
    memo = os.path.join(tempfile.gettempdir(), "valeron_malha.pkl")
    if "--so-clipes" in sys.argv and os.path.exists(memo):
        G, cor, emi = pickle.load(open(memo, "rb"))
        G["pecas"] = [type("P", (), {"nome": n})() for n in G["pecas"]]
    else:
        G = geometria.gerar()
        geometria.oclusao(G)
        cor, emi = pintura.pintar(G)
        pickle.dump(({**G, "pecas": [p.nome for p in G["pecas"]]}, cor, emi), open(memo, "wb"))
    glb.escrever(G, cor, emi, animacao.todos(), saida)
    print("gerado", saida, os.path.getsize(saida) // 1024, "KB,", len(G["idx"]), "triângulos,", len(G["pos"]), "vértices")
