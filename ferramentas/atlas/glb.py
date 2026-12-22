"""Escreve o GLB do Atlas: malha com pele em três partes, texturas e clipes."""
import io
import json
import struct
import numpy as np
from PIL import Image
from modelo import JUNTAS, OSSOS, J


class Escritor:
    def __init__(self):
        self.b = bytearray()
        self.views, self.acc = [], []

    def view(self, dados, alvo=None):
        while len(self.b) % 4:
            self.b.append(0)
        d = {"buffer": 0, "byteOffset": len(self.b), "byteLength": len(dados)}
        if alvo:
            d["target"] = alvo
        self.b += dados
        self.views.append(d)
        return len(self.views) - 1

    def ac(self, a, tipo, comp=5126, alvo=None, lim=False):
        a = np.ascontiguousarray(a, {5126: np.float32, 5125: np.uint32, 5123: np.uint16}[comp])
        d = {"bufferView": self.view(a.tobytes(), alvo), "componentType": comp, "count": len(a), "type": tipo}
        if lim:
            r = a.reshape(len(a), -1)
            d["min"], d["max"] = r.min(0).tolist(), r.max(0).tolist()
        self.acc.append(d)
        return len(self.acc) - 1


def png(a):
    f = io.BytesIO()
    Image.fromarray(a).save(f, "PNG", compress_level=9)
    return f.getvalue()


def escrever(G, cor, emi, clipes, saida):
    e = Escritor()
    nos = [{"name": "Atlas", "children": []}]
    ind = {}
    for b in OSSOS:
        ind[b] = len(nos)
        pai = JUNTAS[b][0]
        nos.append({"name": b, "translation": [float(x) for x in J[b] - (J[pai] if pai else 0)], "children": []})
    for b in OSSOS:
        pai = JUNTAS[b][0]
        nos[ind[pai] if pai else 0]["children"].append(ind[b])
    ibm = np.tile(np.eye(4), (len(OSSOS), 1, 1))
    for i, b in enumerate(OSSOS):
        ibm[i, 3, :3] = -J[b]
    pele = {"joints": [ind[b] for b in OSSOS], "skeleton": ind["raiz"], "inverseBindMatrices": e.ac(ibm.reshape(-1, 16), "MAT4")}
    malhas = []
    folha = np.array([p.folha for p in G["pecas"]])[G["peca"]]
    for nome, fo in (("Atlas_Corpo", "corpo"), ("Atlas_Toga", "toga"), ("Atlas_Globo", "globo")):
        tri = G["T"][folha[G["T"][:, 0]] == fo]
        us, inv = np.unique(tri, return_inverse=True)
        W = G["W"][us]
        o = np.argsort(-W, axis=1)[:, :4]
        w = np.take_along_axis(W, o, 1)
        w /= w.sum(1, keepdims=True)
        o[w == 0] = 0
        at = {"POSITION": e.ac(G["V"][us], "VEC3", alvo=34962, lim=True), "NORMAL": e.ac(G["N"][us] / np.linalg.norm(G["N"][us], axis=1)[:, None], "VEC3", alvo=34962),
              "TEXCOORD_0": e.ac(G["uv"][us] / 2048, "VEC2", alvo=34962), "JOINTS_0": e.ac(o, "VEC4", 5123, 34962), "WEIGHTS_0": e.ac(w, "VEC4", alvo=34962)}
        malhas.append({"name": nome, "primitives": [{"attributes": at, "indices": e.ac(inv.ravel(), "SCALAR", 5123, 34963), "material": 0}]})
        nos[0]["children"].append(len(nos))
        nos.append({"name": nome, "mesh": len(malhas) - 1, "skin": 0})
    for n in nos:
        if not n.get("children", True):
            del n["children"]
    anims = []
    for nome, (t, ossos) in clipes.items():
        a = {"name": nome, "channels": [], "samplers": []}
        ti = e.ac(np.asarray(t), "SCALAR", lim=True)
        for b in OSSOS:
            for cam, d, tp in (("translation", ossos[b][0], "VEC3"), ("rotation", ossos[b][1], "VEC4")):
                a["samplers"].append({"input": ti, "output": e.ac(d, tp), "interpolation": "LINEAR"})
                a["channels"].append({"sampler": len(a["samplers"]) - 1, "target": {"node": ind[b], "path": cam}})
        anims.append(a)
    imgs = [{"name": "atlas_pintura", "mimeType": "image/png", "bufferView": e.view(png(cor))}, {"name": "atlas_luz", "mimeType": "image/png", "bufferView": e.view(png(emi))}]
    js = {"asset": {"version": "2.0", "generator": "ferramentas/atlas/gerar.py"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": nos, "meshes": malhas, "skins": [pele],
          "materials": [{"name": "Atlas | Pintura", "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0, "roughnessFactor": .9},
                         "emissiveTexture": {"index": 1}, "emissiveFactor": [1, 1, 1]}],
          "textures": [{"source": 0, "sampler": 0}, {"source": 1, "sampler": 0}], "samplers": [{"magFilter": 9729, "minFilter": 9987, "wrapS": 33071, "wrapT": 33071}],
          "images": imgs, "accessors": e.acc, "bufferViews": e.views, "animations": anims}
    e.b += b"\0" * (-len(e.b) % 4)
    js["buffers"] = [{"byteLength": len(e.b)}]
    j = json.dumps(js, separators=(",", ":"), ensure_ascii=False).encode()
    j += b" " * (-len(j) % 4)
    with open(saida, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 20 + len(j) + 8 + len(e.b)))
        f.write(struct.pack("<II", len(j), 0x4E4F534A) + j)
        f.write(struct.pack("<II", len(e.b), 0x004E4942) + bytes(e.b))
