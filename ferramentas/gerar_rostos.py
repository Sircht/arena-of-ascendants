#!/usr/bin/env python3
"""Rosto pequeno de cada herói (assets/ui/rostos/<classe>.png, 256x256), tirado do retrato atual.

O placar, os abates, os aliados e a troca de herói do Dojo usam estes arquivos (UI.portrait), que
abrem rápido no meio da luta. Trocou o retrato de um herói? Rode de novo:
    python3 ferramentas/gerar_rostos.py
Herói novo: entra sozinho quando estiver na LISTA de herois/herois.gd. Precisa do Pillow.
"""
import re
from pathlib import Path

from PIL import Image

RAIZ = Path(__file__).resolve().parent.parent
ARTES = ["retrato_padronizado.png", "retrato_tecelao_padronizado.png", "retrato.png"]   # a primeira que existir
SAIDA = RAIZ / "assets/ui/rostos"
LADO = 256
# parte do retrato que aparece: [x, y, lado], em fração da largura
PADRAO = [0.17, 0.0, 0.66]
RECORTES = {
    "aion": [0.2, 0.0, 0.6],
    "atlas": [0.15, 0.0, 0.7],
    "daiken": [0.12, 0.0, 0.76],
    "vorana": [0.16, 0.06, 0.72],
    "mori": [0.12, 0.08, 0.76],
    "aurelia": [0.17, 0.1, 0.66],
    "gravion": [0.15, 0.04, 0.7],
    "anthares": [0.06, 0.02, 0.84],
    "sirius": [0.42, 0.04, 0.56],
}


def main() -> None:
    SAIDA.mkdir(parents=True, exist_ok=True)
    lista = re.search(r"^const LISTA := \[(.*?)\]", (RAIZ / "herois/herois.gd").read_text(encoding="utf-8"), re.M).group(1)
    for cls in re.findall(r'"(\w+)"', lista):
        origem = next(p for a in ARTES if (p := RAIZ / "assets" / cls / a).exists())
        img = Image.open(origem).convert("RGBA")
        x, y, lado = (v * img.width for v in RECORTES.get(cls, PADRAO))
        rosto = img.crop((round(x), round(y), round(x + lado), round(y + lado)))
        rosto.resize((LADO, LADO), Image.LANCZOS).save(SAIDA / f"{cls}.png")
        print(cls)


if __name__ == "__main__":
    main()
