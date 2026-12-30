"""Gera assets/sirius/3d/sirius.glb (malha, pintura, esqueleto, clipes e panos simulados) do zero.
Uso: python ferramentas/sirius/gerar.py [saida.glb] [--so-clipes] [--so-pintura]
Usa as ferramentas de base da Vesper (malha, geometria e escrita do arquivo) com o modelo e a pintura daqui.
Precisa de: numpy, scipy, pillow e bpy (só para o cálculo de sombra)."""
import os
import pickle
import sys
import tempfile
AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [AQUI, os.path.join(AQUI, "../vesper")]
import modelo, animacao, geometria, glb, pintura, folha

# rosto, coroa e cabeça do cajado são o que a câmera lê primeiro
geometria.PRIOR = {"rosto": 2.2, "coroa": 1.5, "caj_haste": .8, "caj": 1.6, "tamb": 1.3, "ombro": 1.4, "casaco": 1.3, "capa_": .6, "capa": .75, "coxa": .5, "bota_sola": .4, "dedo": .6, "palma": .6, "quadril": .4}

# quadros da folha: nome, começo das peças, quantos desenhos as mechas dividem
ZONAS = [("rosto", ("rosto", "nariz", "orelha", "pescoco"), None), ("cabelo", ("cabelo", "lado", "cost", "nuca"), None), ("coroa", ("coroa",), None),
         ("casaco", ("casaco", "gola", "quadril"), None), ("cinto", ("cinto", "fivela", "pend"), None), ("ombros", ("ombro",), None),
         ("bracos", ("manga", "manopla", "pulso"), None), ("maos", ("palma", "dorso", "dedo"), None), ("abas", ("aba",), None), ("capa", ("capa",), None),
         ("pernas", ("coxa", "canela", "greva", "joelheira"), None), ("botas", ("bota",), None),
         ("dentes_cajado", ("caj_presa", "caj_dente"), 3), ("pelo_cajado", ("caj_juba", "caj_farpa"), 4), ("cajado", ("caj",), None), ("tambor", ("tamb",), None)]
TITULOS = {"rosto": "ROSTO", "cabelo": "CABELO", "coroa": "COROA", "casaco": "CASACO E GOLA", "cinto": "CINTO", "ombros": "OMBREIRAS", "bracos": "BRAÇOS", "maos": "MÃOS", "abas": "ABAS DO CASACO",
           "capa": "CAPA", "pernas": "PERNAS", "botas": "BOTAS", "dentes_cajado": "DENTES (CAJ.)", "pelo_cajado": "PONTAS (CAJ.)", "cajado": "CAJADO E CRISTAL", "tambor": "TAMBOR"}
geometria.empacotar = folha.empacotador(ZONAS, geometria.PRIOR, geometria.TAM)

if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    saida = args[0] if args else os.path.join(AQUI, "../../assets/sirius/3d/sirius.glb")
    memo = os.path.join(tempfile.gettempdir(), "sirius_malha.pkl")
    if ("--so-clipes" in sys.argv or "--so-pintura" in sys.argv) and os.path.exists(memo):
        G = pickle.load(open(memo, "rb"))
    else:
        G = geometria.gerar()
        geometria.oclusao(G)
        pickle.dump(G, open(memo, "wb"))
    if "--so-clipes" not in sys.argv:
        folha.gravar(G, "sirius", TITULOS, *pintura.pintar(G), lado=2048)
    glb.escrever(G, None, None, animacao.todos(), saida)
    print("gerado", saida, os.path.getsize(saida) // 1024, "KB,", len(G["idx"]), "triângulos,", len(G["pos"]), "vértices")
