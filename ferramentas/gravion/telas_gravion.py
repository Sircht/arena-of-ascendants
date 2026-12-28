"""Telas do Gravion a partir da arte pintada: seleção, splash, retrato redondo e avatar.
Uso: python ferramentas/gravion/telas_gravion.py <corpo.png com fundo transparente> <avatar.png quadrado>   (numpy e pillow)"""
import os
import sys
sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../mori"))
from telas import montar  # noqa: E402

montar("gravion", sys.argv[1], sys.argv[2], (505, 215, 150))
