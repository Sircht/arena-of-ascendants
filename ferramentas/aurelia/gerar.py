"""Gera assets/aurelia/3d/aurelia.glb (malha, pintura, esqueleto, clipes e panos simulados) do zero.
Com --lunar gera a skin Guardiã Lunar (assets/aurelia/3d/aurelia_lunar.glb): mesmo esqueleto e mesmas poses, outra roupa.
Uso: python ferramentas/aurelia/gerar.py [saida.glb] [--so-clipes] [--so-pintura] [--lunar]
Usa as ferramentas de base da Vesper (malha, geometria e escrita do arquivo) e a pose e a pintura de base do Mori.
Precisa de: numpy, scipy, pillow e bpy (só para o cálculo de sombra)."""
import os
import pickle
import sys
import tempfile
AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [AQUI, os.path.join(AQUI, "../vesper")]
import numpy as np
SKIN = "_lunar" if "--lunar" in sys.argv else ""
if SKIN:
    import lunar
    lunar.preparar()                     # troca as peças antes de os outros módulos lerem o modelo
import modelo, animacao, geometria, glb, pintura

# elmo, escudo, maça e tabardo leem primeiro; asas são muitas e grandes, ganham menos textura
geometria.PRIOR = {"elmo": 1.7, "viseira": 1.8, "couraca": 1.5, "sol_peito": 1.5, "tab_frente": 1.4, "tab_": 1.15, "es_face": 1.3, "es_": 1.4, "mc_": 1.35, "ombreira": 1.25, "mecha": .9, "capa": .95, "faixa_perna": .6,
                   "faixa": .9, "asa_": .52, "halo": .8, "coxa": .5, "quadril": .4, "saia": .7, "cinto": 1.1, "fivela": 1.5, "bota": .8, "dedo": .7, "fresta": .4}
if SKIN:
    geometria.PRIOR = {"elmo_fundo": 2.0, "elmo_nuca": .7, "elmo_casco": .9, "es_face": .9, **geometria.PRIOR}


def pintar(G):
    return lunar.pintar(pintura, G) if SKIN else pintura.pintar(G)


def espelhar(G, clipes):
    """vira tudo de lado: a maça passa para a mão direita dela, como na folha. Os nomes .R/.L trocam junto."""
    vira = modelo.troca_lado
    G = dict(G, pos=G["pos"] * (-1, 1, 1), nor=G["nor"] * (-1, 1, 1), idx=G["idx"][:, ::-1])
    glb.JUNTAS = {vira(b): (vira(p) if p else None, (-x[0], x[1], x[2])) for b, (p, x) in modelo.JUNTAS.items()}
    glb.OSSOS = [vira(b) for b in modelo.OSSOS]
    glb.J = {b: np.array(x, float) for b, (_, x) in glb.JUNTAS.items()}
    return G, {n: (t, {vira(b): (p * (-1, 1, 1), q * (1, -1, -1, 1)) for b, (p, q) in o.items()}) for n, (t, o) in clipes.items()}


if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    saida = args[0] if args else os.path.join(AQUI, "../../assets/aurelia/3d/aurelia%s.glb" % SKIN)
    os.makedirs(os.path.dirname(os.path.abspath(saida)), exist_ok=True)
    memo = os.path.join(tempfile.gettempdir(), "aurelia_malha%s.pkl" % SKIN)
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
    G, clipes = espelhar(G, animacao.todos())
    glb.escrever(G, cor, emi, clipes, saida)
    print("gerado", saida, os.path.getsize(saida) // 1024, "KB,", len(G["idx"]), "triângulos,", len(G["pos"]), "vértices")
