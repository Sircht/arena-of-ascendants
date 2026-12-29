"""Gera assets/sirius/3d/raijin.glb (malha, esqueleto, clipes) e a pele normal (assets/sirius/pele/normal/raijin_*.png) do zero.
Cuidado: sem --so-clipes ele refaz os PNGs da pele normal por cima. As peles das skins ele nunca toca.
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
sys.path.append(os.path.join(AQUI, "../sirius"))
import folha

# cabeça primeiro, garras por último
geometria.PRIOR = {"cabeca": 1.6, "olho": 1.6, "sol_cristal": 1.8, "sol_estrela": 1.6, "sol": 1.1, "dente": .7}

# quadros da folha: nome, começo das peças, quantos desenhos as mechas dividem
ZONAS = [("cabeca", ("cabeca", "queixo", "nariz"), None), ("orelha", ("orelha",), None), ("olho", ("olho",), None), ("dentes", ("dente",), 2),
         ("tronco", ("tronco",), None), ("pescoco", ("pescoco",), None), ("pernas", ("frente", "tras"), None), ("garras", ("pata_f_garra", "pata_t_garra"), 2), ("patas", ("pata",), None),
         ("juba", ("juba", "crista"), 6), ("peito", ("peito", "tufo"), 4), ("mechas_cauda", ("cauda_l",), 4), ("cauda", ("cauda",), None),
         ("cristal", ("sol_cristal", "sol_estrela"), None), ("tambor", ("sol",), None)]
TITULOS = {"cabeca": "CABEÇA", "orelha": "ORELHA", "olho": "OLHO", "dentes": "DENTES", "tronco": "TRONCO", "pescoco": "PESCOÇO", "pernas": "PERNAS", "garras": "GARRAS", "patas": "PATAS",
           "juba": "JUBA (raiz em cima)", "peito": "PELO DO PEITO", "mechas_cauda": "PELO DA CAUDA", "cauda": "CAUDA", "cristal": "CRISTAL E ESTRELA", "tambor": "TAMBOR"}
geometria.empacotar = folha.empacotador(ZONAS, geometria.PRIOR, geometria.TAM)

if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    saida = args[0] if args else os.path.join(AQUI, "../../assets/sirius/3d/raijin.glb")
    memo = os.path.join(tempfile.gettempdir(), "raijin_malha.pkl")
    if ("--so-clipes" in sys.argv or "--so-pintura" in sys.argv) and os.path.exists(memo):
        G = pickle.load(open(memo, "rb"))
    else:
        G = geometria.gerar()
        geometria.oclusao(G)
        pickle.dump(G, open(memo, "wb"))
    if "--so-clipes" not in sys.argv:
        folha.gravar(G, "raijin", TITULOS, *pintura.pintar(G))
    glb.escrever(G, None, None, animacao.todos(), saida)
    print("gerado", saida, os.path.getsize(saida) // 1024, "KB,", len(G["idx"]), "triângulos,", len(G["pos"]), "vértices")
