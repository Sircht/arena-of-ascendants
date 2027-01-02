"""Atualiza exclusivamente o clipe ult_giro no GLB aprovado; não refaz malha ou pintura.

python ferramentas/vorana/atualizar_giro.py [modelo.glb]
Requer numpy e as ferramentas de pose do repositório.
"""
import json
import struct
import sys
from pathlib import Path

import numpy as np

AQUI = Path(__file__).resolve().parent
sys.path[:0] = [str(AQUI), str(AQUI.parent / "vesper")]
from animacao import assar, giro_dash


def trocar_clipe(caminho):
    arquivo = caminho.read_bytes()
    magic, versao, total, nj, tipo = struct.unpack_from("<5I", arquivo)
    assert (magic, versao, total, tipo) == (0x46546C67, 2, len(arquivo), 0x4E4F534A)
    js = json.loads(arquivo[20:20+nj])
    nb, tipo = struct.unpack_from("<2I", arquivo, 20+nj)
    assert tipo == 0x004E4942 and len(arquivo) == 28+nj+nb
    binario = arquivo[28+nj:]
    clip = next(a for a in js["animations"] if a["name"] == "ult_giro")
    t, ossos, erros = assar(giro_dash())
    assert erros.get("pe", 0) < .02 and erros.get("mao", 0) < .02
    assert erros.get("pulso", 0) < 25 and erros.get("recuo", 0) < .06
    dados = {}
    accs = js["accessors"]

    def trocar(ind, valores):
        a = accs[ind]
        assert a["componentType"] == 5126 and not a.get("byteOffset")
        v = np.ascontiguousarray(valores, dtype="<f4")
        a["count"] = len(v)
        if "min" in a:
            a["min"] = v.reshape(len(v), -1).min(0).tolist()
            a["max"] = v.reshape(len(v), -1).max(0).tolist()
        dados[a["bufferView"]] = v.tobytes()

    for c in clip["channels"]:
        s = clip["samplers"][c["sampler"]]
        nome = js["nodes"][c["target"]["node"]]["name"]
        via = c["target"]["path"]
        trocar(s["input"], t)
        trocar(s["output"], ossos[nome][0 if via == "translation" else 1])
    # A malha, as texturas e cada buffer de outro clipe permanecem idênticos.
    # Reempacotar os offsets (em vez de anexar) mantém o tamanho estável ao rodar de novo.
    novo = bytearray()
    for i, view in enumerate(js["bufferViews"]):
        assert view["buffer"] == 0
        off, tamanho = view.get("byteOffset", 0), view["byteLength"]
        d = dados.get(i, binario[off:off+tamanho])
        novo.extend(b"\0" * (-len(novo) % 4))
        view.update(byteOffset=len(novo), byteLength=len(d))
        novo.extend(d)
    novo.extend(b"\0" * (-len(novo) % 4))
    js["buffers"][0]["byteLength"] = len(novo)
    j = json.dumps(js, separators=(",", ":"), ensure_ascii=False).encode()
    j += b" " * (-len(j) % 4)
    out = (struct.pack("<5I", magic, 2, 28+len(j)+len(novo), len(j), 0x4E4F534A)
           + j + struct.pack("<2I", len(novo), 0x004E4942) + novo)
    caminho.write_bytes(out)
    print(f"ult_giro: {len(t)} quadros, {t[-1]:.3f}s; somente clipe atualizado.")


if __name__ == "__main__":
    trocar_clipe(Path(sys.argv[1]) if len(sys.argv) > 1 else AQUI.parents[1] / "assets/vorana/3d/vorana.glb")
