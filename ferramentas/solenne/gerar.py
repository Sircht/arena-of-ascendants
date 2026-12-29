"""Gera assets/solenne/3d/solenne.glb (malha, pintura, esqueleto, clipes e panos simulados) do zero.
Com --fenix gera a skin Arauto da Fênix (assets/solenne/3d/solenne_fenix.glb): mesmo esqueleto e mesmas poses, outra roupa.
Uso: python ferramentas/solenne/gerar.py [saida.glb] [--so-clipes] [--so-pintura] [--fenix]
Usa as ferramentas de base da Vesper (malha, geometria e escrita do arquivo) com o modelo e a pintura daqui.
Precisa de: numpy, scipy, pillow e bpy (só para o cálculo de sombra)."""
import os
import pickle
import sys
import tempfile
AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [AQUI, os.path.join(AQUI, "../vesper")]
SKIN = "_fenix" if "--fenix" in sys.argv else ""
if SKIN:
    import fenix
    fenix.preparar()                     # troca as peças e as cores antes de gerar
import modelo, animacao, geometria, glb, pintura
pintar = fenix.pintar if SKIN else pintura.pintar

# rosto, espingarda e ombreiras leem primeiro; forro e miudezas ganham menos textura
geometria.PRIOR = {"rosto": 2.6, "gun_": 1.25, "ombreira": 1.15, "tabardo": 1.2, "capa_filete": .4, "capa_emenda": .4, "capa": .85, "tranca": .62, "rente": .8, "frasco": 1.2, "dedo": .7, "bota": .75, "coxa": .75, "quadril": .4, "panturrilha": .3}
if SKIN:
    geometria.PRIOR = {"pluma_capa": .55, "pluma_greva": .6, "pluma": .8, **geometria.PRIOR}

if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    saida = args[0] if args else os.path.join(AQUI, "../../assets/solenne/3d/solenne%s.glb" % SKIN)
    os.makedirs(os.path.dirname(os.path.abspath(saida)), exist_ok=True)
    memo = os.path.join(tempfile.gettempdir(), "solenne_malha%s.pkl" % SKIN)
    if ("--so-clipes" in sys.argv or "--so-pintura" in sys.argv) and os.path.exists(memo):
        G, cor, emi = pickle.load(open(memo, "rb"))
        if "--so-pintura" in sys.argv:
            cor, emi = pintar(G)
            pickle.dump((G, cor, emi), open(memo, "wb"))
    else:
        G = geometria.gerar()
        geometria.oclusao(G)
        cor, emi = pintar(G)
        pickle.dump((G, cor, emi), open(memo, "wb"))
    glb.escrever(G, cor, emi, animacao.todos(), saida)
    print("gerado", saida, os.path.getsize(saida) // 1024, "KB,", len(G["idx"]), "triângulos,", len(G["pos"]), "vértices")
