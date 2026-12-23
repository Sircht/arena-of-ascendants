"""Gera assets/arc/3d/lyra.glb (Lyra, arco, clipes, saia e cabelo simulados) do zero.
Uso: python ferramentas/lyra/gerar.py [--so-clipes] [--pintura] [--clipes=idle,run]
--pintura usa a assets/arc/3d/pintura_lyra.png editada à mão. Precisa de numpy, scipy, pillow e bpy."""
import os
import sys
AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(AQUI))
from boneco.gerar import rodar
from lyra import animacao, modelo, pintura

if __name__ == "__main__":
    pasta = os.path.join(AQUI, "../../assets/arc/3d")
    rodar(modelo.H, modelo.montar, pintura.pintar, animacao.todos, os.path.join(pasta, "lyra.glb"), os.path.join(pasta, "pintura_lyra.png"),
          malhas=[("Lyra_Corpo", ()), ("Lyra_Arco", modelo.ARMA)], material=pintura.material,
          prior={"cabeca": 3.2, "nariz": 2.0, "cabelo_fundo": .5, "cabelo": .8, "cauda_creme": .7, "cauda": .85, "flor": 1.3, "gema": 1.3, "aba": 1.5, "bico": 1.4, "vinha": .5, "folha": .8, "coxa": .8, "canela": .7},
          soltas=("cauda", "cabelo_onda", "cabelo_fundo"), fora=modelo.ARMA, gerador="ferramentas/lyra/gerar.py")
