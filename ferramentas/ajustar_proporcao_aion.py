"""Uso: python3 ferramentas/ajustar_proporcao_aion.py original.glb saida.glb (NumPy)."""
import hashlib
import json
from pathlib import Path
import struct
import sys

import numpy as np

BASE = "953270b2479fcc7b6acd4e426f1b6da86c3d4ee99089a26ee7c2601b26a787d0"


def ajustar(nome, pontos, topo):
    # Coordenadas do GLB publicado. A frente aponta para +Z.
    x, y, z = pontos.T
    if nome == "Aion_Corpo":
        # Aumento de 6% no meio da canela, zero na bota e na coxa.
        ganho = .06 * np.clip(np.minimum((y - .13) / .10, (.49 - y) / .10), 0, 1)
        return np.column_stack((x + ganho * (x - np.sign(x) * .081),
                                y, z + ganho * (z - .004)))
    # Encurtar pelo lado da barba, mantendo a altura da coroa.
    altura = topo + .96 * (y - topo)
    if nome == "Aion_Cabelo":
        # Recolher a nuca e levantar a franja sem deslocar o topo.
        frente = np.clip(z / .15, 0, 1)
        altura += .065 * frente * (topo - y)
        return np.column_stack((.79 * x, altura, (.79 + .09 * frente) * z))
    # Mesmo mapa para pele e detalhes sobrepostos. Afinar mais o maxilar.
    barba = np.clip((1.44 - y) / .12, 0, 1)
    return np.column_stack(((.88 - .06 * barba) * x, altura, .89 * z))


def converter(origem, destino):
    dados = origem.read_bytes()
    if hashlib.sha256(dados).hexdigest() != BASE:
        raise ValueError("Esperado GLB original dcc6678. Verifique a versão.")
    tamanho = struct.unpack_from("<I", dados, 12)[0]
    doc = json.loads(dados[20:20 + tamanho])
    binario = bytearray(dados[28 + tamanho:])

    def vetor(indice):
        acesso = doc["accessors"][indice]
        vista = doc["bufferViews"][acesso["bufferView"]]
        inicio = vista.get("byteOffset", 0) + acesso.get("byteOffset", 0)
        return np.frombuffer(binario, "<f4", acesso["count"] * 3, inicio).reshape(-1, 3)

    alvos = {}
    for no in doc["nodes"]:
        if no["name"] in ("Aion_Corpo", "Aion_Cabelo", "Aion_Rosto_barba"):
            primitiva, = doc["meshes"][no["mesh"]]["primitives"]
            alvos[no["name"]] = primitiva["attributes"]
    topo = vetor(alvos["Aion_Cabelo"]["POSITION"])[:, 1].max()
    for nome, atributos in alvos.items():
        pos = vetor(atributos["POSITION"])
        normais = vetor(atributos["NORMAL"])
        pontos = pos.astype(float)
        pos[:] = ajustar(nome, pontos, topo)
        # Inversa transposta local para a iluminação, inclusive nas transições.
        mudou = np.any(pos != pontos, axis=1)
        p = pontos[mudou]
        jac = np.stack([(ajustar(nome, p + e, topo) - ajustar(nome, p - e, topo))
                        / 2e-6 for e in np.eye(3) * 1e-6], axis=1)
        n = np.linalg.solve(jac, normais[mudou, :, None])[:, :, 0]
        normais[mudou] = n / np.linalg.norm(n, axis=1, keepdims=True)
        acesso = doc["accessors"][atributos["POSITION"]]
        acesso.update(min=pos.min(0).tolist(), max=pos.max(0).tolist())
        print(nome, mudou.sum(), acesso["min"], acesso["max"])
    texto = json.dumps(doc, separators=(",", ":"), ensure_ascii=False).encode()
    texto += b" " * (-len(texto) % 4)
    total = 28 + len(texto) + len(binario)
    destino.write_bytes(dados[:8] + struct.pack("<II", total, len(texto))
                        + b"JSON" + texto + dados[20 + tamanho:28 + tamanho] + binario)


if __name__ == "__main__":
    converter(Path(sys.argv[1]), Path(sys.argv[2]))
