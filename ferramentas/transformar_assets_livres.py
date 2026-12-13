#!/usr/bin/env python3
"""Transforma assets livres verificados (CC0) para a identidade do jogo.

Fonte atual: Kenney Nature Kit 2.1 (CC0), ver docs/assets-livres-manifesto.md.
Uso: python3 ferramentas/transformar_assets_livres.py <pasta_com_glbs_originais>
Le tree_default/tree_cone/rock_largeA/plant_bushLarge.glb da pasta dada e
grava versoes proprias em assets/arena3d/kit_livre/: materiais recoloridos
para a paleta do concept Art Master (verde vivo, tronco quente, pedra
marfim), nos/malhas renomeados. Geometria nao muda; escala e posicao sao
das instancias em data/mapa_ilha_kit.json. Original nao entra no repo.
"""
import json
import os
import struct
import sys

# paleta solar por nome de material de origem (linear, como no glTF)
PALETA = {
    "leafsGreen": [0.03, 0.23, 0.05, 1.0],    # copa verde vivo do concept
    "grass": [0.04, 0.27, 0.06, 1.0],         # arbusto/topo gramado
    "woodBark": [0.16, 0.08, 0.04, 1.0],      # tronco quente
    "dirt": [0.45, 0.4, 0.33, 1.0],          # rocha vira pedra marfim
}
NOMES_MAT = {"leafsGreen": "copa_solar", "grass": "grama_solar",
             "woodBark": "tronco_solar", "dirt": "pedra_solar"}
PECAS = {"tree_default": "arvore_solar", "tree_cone": "pinheiro_solar",
         "rock_largeA": "rocha_solar", "plant_bushLarge": "arbusto_solar"}


def transformar(origem: str, destino: str, nome_novo: str) -> None:
    dados = open(origem, "rb").read()
    assert dados[:4] == b"glTF", origem
    tam_json = struct.unpack("<I", dados[12:16])[0]
    gltf = json.loads(dados[20:20 + tam_json])
    resto = dados[20 + tam_json:]  # chunk binario intacto
    for mat in gltf.get("materials", []):
        nome = mat.get("name", "")
        if nome in PALETA:
            mat.setdefault("pbrMetallicRoughness", {})["baseColorFactor"] = PALETA[nome]
            mat["pbrMetallicRoughness"]["roughnessFactor"] = 0.92
            mat["pbrMetallicRoughness"]["metallicFactor"] = 0.0
            mat["name"] = NOMES_MAT[nome]
    for no in gltf.get("nodes", []):
        no["name"] = nome_novo
    for malha in gltf.get("meshes", []):
        malha["name"] = nome_novo
    gltf.setdefault("asset", {})["generator"] = "Arena of Ascendants, kit solar (base CC0 Kenney, ver manifesto)"
    novo_json = json.dumps(gltf, separators=(",", ":")).encode()
    novo_json += b" " * ((4 - len(novo_json) % 4) % 4)
    total = 12 + 8 + len(novo_json) + len(resto)
    with open(destino, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, total))
        f.write(struct.pack("<II", len(novo_json), 0x4E4F534A))
        f.write(novo_json)
        f.write(resto)
    print("gravado", destino, os.path.getsize(destino), "bytes")


if __name__ == "__main__":
    pasta = sys.argv[1] if len(sys.argv) > 1 else "."
    saida = os.path.join(os.path.dirname(__file__), "..", "assets", "arena3d", "kit_livre")
    os.makedirs(saida, exist_ok=True)
    for original, novo in PECAS.items():
        transformar(os.path.join(pasta, original + ".glb"),
                    os.path.join(saida, novo + ".glb"), novo)
