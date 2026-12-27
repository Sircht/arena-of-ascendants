"""Gera assets/ves/3d/vesper.glb (Vesper, adagas, clipes e capa simulada) do zero.
Com --arlequim gera a skin Reflexo da Loucura (assets/ves/3d/vesper_arlequim.glb): mesmo esqueleto e mesmas poses, outra roupa.
Uso: python ferramentas/vesper/gerar.py [saida.glb] [--so-clipes] [--arlequim]
Precisa de: numpy, scipy, pillow e bpy (só para o cálculo de sombra)."""
import os
import pickle
import sys
import tempfile
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
SKIN = "arlequim" if "--arlequim" in sys.argv else ""
if SKIN:
    import arlequim
    arlequim.preparar()                  # troca o corpo antes de os outros módulos lerem o modelo
import animacao, geometria, glb, pintura

if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    saida = args[0] if args else os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/ves/3d/vesper%s.glb" % ("_" + SKIN if SKIN else ""))
    memo = os.path.join(tempfile.gettempdir(), "vesper_malha%s.pkl" % SKIN)
    if "--so-clipes" in sys.argv and os.path.exists(memo):
        G, cor, emi = pickle.load(open(memo, "rb"))      # repinta nada: só reescreve as animações
    else:
        G = geometria.gerar()
        geometria.oclusao(G)
        cor, emi = (arlequim if SKIN else pintura).pintar(G)
        G.pop("pecas_fn", None)
        pickle.dump((G, cor, emi), open(memo, "wb"))
    glb.escrever(G, cor, emi, animacao.todos(), saida)
    print("gerado", saida, os.path.getsize(saida) // 1024, "KB,", len(G["idx"]), "triângulos,", len(G["pos"]), "vértices")
