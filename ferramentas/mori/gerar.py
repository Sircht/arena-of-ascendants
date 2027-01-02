"""Gera assets/mori/3d/mori.glb (malha, pintura, esqueleto, clipes e panos simulados) do zero.
Com --circo gera a skin Grand Circus (assets/mori/3d/mori_circo.glb): mesmos ossos e mesmos clipes, outra roupa (circo.py).
Uso: python ferramentas/mori/gerar.py [saida.glb] [--so-clipes] [--so-pintura] [--circo]
Usa as ferramentas de base da Vesper (malha, geometria e escrita do arquivo) com o modelo e a pintura daqui.
Precisa de: numpy, scipy, pillow e bpy (só para o cálculo de sombra)."""
import os
import pickle
import sys
import tempfile
AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [AQUI, os.path.join(AQUI, "../vesper")]
SKIN = "_circo" if "--circo" in sys.argv else ""
if SKIN:
    import circo
    circo.preparar()                     # troca as peças e as caudas antes de gerar
import modelo, animacao, geometria, glb, pintura

# caveira, tampa do caixão, pá e lírio leem primeiro; forro e miudeza ganham menos textura
geometria.PRIOR = {"caveira": 2.3, "olho": .8, "barba": 1.15, "bigode": 1.1, "tranca": .9, "tufo": .8, "barriga": .95, "ombreira": .85, "cx_flor": 1, "cx_": 1.05, "pa_lamina": 1.5, "pa_": .9, "flor_lirio": 1.7,
                   "flor_pequena": 1.8, "folha": 1.8, "capa": .62, "faixa": .7, "coxa": .4, "quadril": .4, "braco": .5, "dedo": .6, "bota": .7, "vela": 1.4, "lant": 1.3, "ramo": .5}
if SKIN:
    geometria.PRIOR = circo.PRIOR
pintar = circo.pintar if SKIN else pintura.pintar

if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    saida = args[0] if args else os.path.join(AQUI, "../../assets/mori/3d/mori%s.glb" % SKIN)
    os.makedirs(os.path.dirname(os.path.abspath(saida)), exist_ok=True)
    memo = os.path.join(tempfile.gettempdir(), "mori_malha%s.pkl" % SKIN)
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
