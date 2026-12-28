"""Telas da Aurelia a partir da arte pintada: seleção, splash, retrato redondo e avatar.
Uso: python ferramentas/aurelia/telas_aurelia.py <corpo.png com fundo transparente> <avatar.png quadrado>   (numpy e pillow)"""
import os
import sys
sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../mori"))
from telas import montar  # noqa: E402

montar("aurelia", sys.argv[1], sys.argv[2], (505, 235, 215))
