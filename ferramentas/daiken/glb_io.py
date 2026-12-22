"""Leitura e escrita de GLB em numpy puro, só o que o Daiken usa: malha com pele, texturas e clipes."""
import json
import struct
import numpy as np

TIPO = {5126: np.float32, 5125: np.uint32, 5123: np.uint16, 5121: np.uint8}
N = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


class Glb:
    def __init__(self, dados):
        n = struct.unpack("<I", dados[12:16])[0]
        self.js = json.loads(dados[20:20 + n])
        self.bin = dados[28 + n:]

    def ler(self, i):
        a = self.js["accessors"][i]
        v = self.js["bufferViews"][a["bufferView"]]
        t, k = TIPO[a["componentType"]], N[a["type"]]
        ini = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        passo = v.get("byteStride", 0)
        if passo and passo != k * t().itemsize:
            r = np.frombuffer(self.bin, np.uint8, count=passo * a["count"], offset=ini).reshape(a["count"], passo)
            r = r[:, :k * t().itemsize].copy().view(t)
        else:
            r = np.frombuffer(self.bin, t, count=a["count"] * k, offset=ini).copy()
        return r.reshape(a["count"], k) if k > 1 else r.reshape(-1)

    def imagem(self, i):
        v = self.js["bufferViews"][self.js["images"][i]["bufferView"]]
        return self.bin[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]]


class Escritor:
    def __init__(self):
        self.b, self.views, self.acc = bytearray(), [], []

    def view(self, dados, alvo=None):
        self.b += b"\0" * (-len(self.b) % 4)
        v = {"buffer": 0, "byteOffset": len(self.b), "byteLength": len(dados)}
        if alvo:
            v["target"] = alvo
        self.b += dados
        self.views.append(v)
        return len(self.views) - 1

    def ac(self, a, tipo, comp=5126, alvo=None, lim=False):
        a = np.ascontiguousarray(a, TIPO[comp])
        d = {"bufferView": self.view(a.tobytes(), alvo), "componentType": comp, "count": len(a), "type": tipo}
        if lim:
            r = a.reshape(len(a), -1)
            d["min"], d["max"] = r.min(0).tolist(), r.max(0).tolist()
        self.acc.append(d)
        return len(self.acc) - 1

    def salvar(self, js, saida):
        js = dict(js, accessors=self.acc, bufferViews=self.views, buffers=[{"byteLength": len(self.b) + (-len(self.b) % 4)}])
        j = json.dumps(js, separators=(",", ":"), ensure_ascii=False).encode()
        j += b" " * (-len(j) % 4)
        self.b += b"\0" * (-len(self.b) % 4)
        with open(saida, "wb") as f:
            f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(j) + len(self.b)))
            f.write(struct.pack("<II", len(j), 0x4E4F534A) + j)
            f.write(struct.pack("<II", len(self.b), 0x004E4942) + bytes(self.b))
