"""Gera assets/aion/3d/aion.glb (Aion nas duas formas, espada-ponteiro, clipes, saia e cabelo simulados) do zero.
Uso: python ferramentas/aion/gerar.py [--so-clipes] [--pintura] [--clipes=idle,run]
--pintura usa a assets/aion/3d/pintura_aion.png editada à mão. Precisa de numpy, scipy, pillow e bpy."""
import os
import sys
AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(AQUI))
from boneco.gerar import rodar
from aion import animacao, modelo, pintura

if __name__ == "__main__":
    pasta = os.path.join(AQUI, "../../assets/aion/3d")
    rodar(modelo.H, modelo.montar, pintura.pintar, animacao.todos, os.path.join(pasta, "aion.glb"), os.path.join(pasta, "pintura_aion.png"),
          malhas=[("Aion_Corpo", ()), ("Aion_anel_costas", ("anel_",)), ("Aion_espada_ponteiro", ("espada_",))], material=pintura.material,
          prior={"espada_face": 2.2, "espada_lamina": 1.35, "cabeca": 3.2, "nariz": 2.0, "barba": 1.6, "bigode": 1.6, "sobrancelha": 1.8, "cabelo": .8, "relogio": 1.8, "fivela": 1.4, "pendulo": 1.3, "coxa": .6, "canela": .6, "tronco": .8, "capelete": 1.1, "saia_frente": .7},
          soltas=("manto", "saia_", "cabelo_onda", "pendulo", "corrente"), fora=("espada_",), gerador="ferramentas/aion/gerar.py")
