"""Escreve o GLB do Valeron: malha com pele, pintura, brilho e clipes."""
import io
import json
import struct
import numpy as np
from PIL import Image
from modelo import JUNTAS, OSSOS, J

COM_POSICAO = ("hips", "upper_arm.", "ombro.")       # ossos que também andam; os outros só giram


class Escritor:
    def __init__(self):
        self.b, self.views, self.acc = bytearray(), [], []

    def view(self, dados, alvo=None):
        self.b += b"\0" * (-len(self.b) % 4)
        d = {"buffer": 0, "byteOffset": len(self.b), "byteLength": len(dados)}
        if alvo:
            d["target"] = alvo
        self.b += dados
        self.views.append(d)
        return len(self.views) - 1

    def ac(self, a, tipo, comp=5126, alvo=None, lim=False):
        a = np.ascontiguousarray(a, {5126: np.float32, 5123: np.uint16}[comp])
        d = {"bufferView": self.view(a.tobytes(), alvo), "componentType": comp, "count": len(a), "type": tipo}
        if lim:
            r = a.reshape(len(a), -1)
            d["min"], d["max"] = r.min(0).tolist(), r.max(0).tolist()
        self.acc.append(d)
        return len(self.acc) - 1


def png(a):
    f = io.BytesIO()
    Image.fromarray(a).save(f, "PNG")
    return f.getvalue()


def escrever(G, cor, emi, clipes, saida):
    e = Escritor()
    nos, ind = [{"name": "Valeron", "children": []}], {}
    for b in OSSOS:
        ind[b] = len(nos)
        pai = JUNTAS[b][0]
        nos.append({"name": b, "translation": [float(x) for x in J[b] - (J[pai] if pai else 0)], "children": []})
    for b in OSSOS:
        nos[ind[JUNTAS[b][0]] if JUNTAS[b][0] else 0]["children"].append(ind[b])
    for n in nos:
        if not n["children"]:
            del n["children"]
    ibm = np.tile(np.eye(4), (len(OSSOS), 1, 1))
    for i, b in enumerate(OSSOS):
        ibm[i, 3, :3] = -J[b]
    pele = {"joints": [ind[b] for b in OSSOS], "skeleton": ind["Root"], "inverseBindMatrices": e.ac(ibm.reshape(-1, 16), "MAT4")}
    nomes = np.array([p.nome.replace("_L", "") for p in G["pecas"]])
    prefixos = ("cabo", "aro_cabo", "pomo", "guarda_", "farpa_", "roseta_", "lamina")
    ehesp = np.array([n.startswith(prefixos) and not n.startswith("lamina_") for n in nomes])[G["peca"]]
    ehcapa = np.array([n == "capa" for n in nomes])[G["peca"]]
    malhas = []
    for nome, filtro in (("Valeron_Corpo", ~ehesp & ~ehcapa), ("Valeron_Capa", ehcapa), ("Valeron_Espada", ehesp)):
        tri = G["idx"][filtro[G["idx"][:, 0]]]
        us, inv = np.unique(tri, return_inverse=True)
        W = G["W"][us]
        o = np.argsort(-W, axis=1)[:, :4]
        w = np.take_along_axis(W, o, 1)
        w /= w.sum(1, keepdims=True)
        o[w == 0] = 0
        at = {"POSITION": e.ac(G["pos"][us], "VEC3", alvo=34962, lim=True), "NORMAL": e.ac(G["nor"][us], "VEC3", alvo=34962),
              "TEXCOORD_0": e.ac(G["uvpx"][us] / 2048, "VEC2", alvo=34962), "JOINTS_0": e.ac(o, "VEC4", 5123, 34962), "WEIGHTS_0": e.ac(w, "VEC4", alvo=34962)}
        malhas.append({"name": nome, "primitives": [{"attributes": at, "indices": e.ac(inv.ravel(), "SCALAR", 5123, 34963), "material": 0}]})
        nos[0]["children"].append(len(nos))
        nos.append({"name": nome, "mesh": len(malhas) - 1, "skin": 0})
    anims = []
    for nome, (t, ossos) in clipes.items():
        a = {"name": nome, "channels": [], "samplers": []}
        ti = e.ac(np.asarray(t), "SCALAR", lim=True)
        for b in OSSOS:
            if b == "Root":
                continue
            canais = [("rotation", e.ac(ossos[b][1], "VEC4"))]
            if b.startswith(COM_POSICAO):
                canais.append(("translation", e.ac(ossos[b][0], "VEC3")))
            for cam, ac in canais:
                a["samplers"].append({"input": ti, "output": ac, "interpolation": "LINEAR"})
                a["channels"].append({"sampler": len(a["samplers"]) - 1, "target": {"node": ind[b], "path": cam}})
        anims.append(a)
    imgs = [{"name": "pintura", "mimeType": "image/png", "bufferView": e.view(png(cor))}, {"name": "brilho", "mimeType": "image/png", "bufferView": e.view(png(emi))}]
    js = {"asset": {"version": "2.0", "generator": "ferramentas/valeron/gerar.py"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": nos, "meshes": malhas, "skins": [pele],
          "materials": [{"name": "Valeron | Pintura", "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0, "roughnessFactor": .85}, "emissiveTexture": {"index": 1}, "emissiveFactor": [1, 1, 1]}],
          "textures": [{"source": 0, "sampler": 0}, {"source": 1, "sampler": 0}], "samplers": [{"magFilter": 9729, "minFilter": 9987, "wrapS": 33071, "wrapT": 33071}],
          "images": imgs, "accessors": e.acc, "bufferViews": e.views, "animations": anims, "buffers": [{"byteLength": len(e.b)}]}
    j = json.dumps(js, separators=(",", ":"), ensure_ascii=False).encode()
    j += b" " * (-len(j) % 4)
    e.b += b"\0" * (-len(e.b) % 4)
    with open(saida, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(j) + len(e.b)))
        f.write(struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(e.b), 0x004E4942) + bytes(e.b))
