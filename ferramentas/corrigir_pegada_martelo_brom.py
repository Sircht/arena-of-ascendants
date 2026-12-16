#!/usr/bin/env python3
"""Corrige a pegada do martelo do Brom girando so a malha Brom_Hammer.

Causa: a cabeca do martelo estava girada 90 graus em volta do cabo, face
larga para frente como placa e faces de impacto apontando para os lados.
O martelo e 100% pesado no osso hand.R, sem osso de dedo, entao girar a
malha em volta do eixo do cabo no espaco de repouso corrige idle, andar,
correr, basico, Q, E, Shift, ult, dano, morte e Colosso de uma vez, sem
tocar rig, animacao, barba, bigode nem aparencia do Brom.

Uso: python3 corrigir_pegada_martelo_brom.py assets/brom/3d/brom.glb
Rodar uma vez. Para desfazer, rode com --angulo 90.
"""
import json, struct, sys
import numpy as np

# Eixo do cabo no repouso, medido no GLB: x 0,74, z 0, cabo ao longo de Y.
EIXO_X, EIXO_Z = 0.74, 0.0

def main():
    caminho = sys.argv[1]
    angulo = -90.0
    if "--angulo" in sys.argv:
        angulo = float(sys.argv[sys.argv.index("--angulo") + 1])
    dados = bytearray(open(caminho, "rb").read())
    tam_json = struct.unpack("<I", dados[12:16])[0]
    gltf = json.loads(dados[20:20 + tam_json])
    off = 20 + tam_json
    inicio_bin = off + 8
    rad = np.radians(angulo)
    cos, sen = np.cos(rad), np.sin(rad)
    # Rotacao em volta de Y: x' = x cos + z sen, z' = -x sen + z cos.
    # Com -90 graus a face de impacto externa, que apontava para +X,
    # passa a apontar para frente, +Z, alinhada ao golpe.
    no = [n for n in gltf["nodes"] if n["name"] == "Brom_Hammer"][0]
    for prim in gltf["meshes"][no["mesh"]]["primitives"]:
        for atributo in ("POSITION", "NORMAL"):
            acc = gltf["accessors"][prim["attributes"][atributo]]
            bv = gltf["bufferViews"][acc["bufferView"]]
            base = inicio_bin + bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
            vals = np.frombuffer(dados, dtype=np.float32,
                                 count=acc["count"] * 3, offset=base).reshape(-1, 3).copy()
            if atributo == "POSITION":
                vals[:, 0] -= EIXO_X
                vals[:, 2] -= EIXO_Z
            x, z = vals[:, 0].copy(), vals[:, 2].copy()
            vals[:, 0] = x * cos + z * sen
            vals[:, 2] = -x * sen + z * cos
            if atributo == "POSITION":
                vals[:, 0] += EIXO_X
                vals[:, 2] += EIXO_Z
                acc["min"] = vals.min(0).tolist()
                acc["max"] = vals.max(0).tolist()
            dados[base:base + vals.nbytes] = vals.tobytes()
    novo_json = json.dumps(gltf, separators=(",", ":")).encode()
    novo_json += b" " * ((4 - len(novo_json) % 4) % 4)
    resto = bytes(dados[20 + tam_json:])
    saida = dados[:12] + struct.pack("<I", len(novo_json)) + b"JSON" + novo_json + resto
    saida = bytearray(saida)
    struct.pack_into("<I", saida, 8, len(saida))
    open(caminho, "wb").write(saida)
    print(f"martelo girado {angulo} graus em volta do cabo em {caminho}")

if __name__ == "__main__":
    main()
