"""Gera assets/war/3d/valeron_imperial.glb (corpo, capa, espada e clipes) do zero.
Com --alpha gera a skin assets/war/3d/valeron_alpha.glb: mesma malha e mesmos clipes, outra pintura.
Uso: python ferramentas/valeron/gerar.py [saida.glb] [--so-clipes] [--alpha]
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
    skin = "alpha" if "--alpha" in sys.argv else ""
    saida = args[0] if args else os.path.join(AQUI, "../../assets/war/3d/valeron_%s.glb" % (skin or "imperial"))
    memo = os.path.join(tempfile.gettempdir(), "valeron_malha%s.pkl" % skin)
    if "--so-clipes" in sys.argv and os.path.exists(memo):
        G, cor, emi = pickle.load(open(memo, "rb"))
        G["pecas"] = [type("P", (), {"nome": n})() for n in G["pecas"]]
    else:
        G = geometria.gerar()
        geometria.oclusao(G)
        cor, emi = pintura.pintar(G, skin=skin)
        pickle.dump(({**G, "pecas": [p.nome for p in G["pecas"]]}, cor, emi), open(memo, "wb"))
    glb.escrever(G, cor, emi, animacao.todos(), saida)
    print("gerado", saida, os.path.getsize(saida) // 1024, "KB,", len(G["idx"]), "triângulos,", len(G["pos"]), "vértices")
