"""Escreve o GLB: malha com pele, três morphs do Colosso, texturas e clipes."""
import io
import json
import struct
import numpy as np
from PIL import Image
from modelo import JUNTAS, OSSOS, J

MORPHS = ["colosso_corpo", "colosso_bracos", "colosso_crista"]


class Escritor:
    def __init__(self):
        self.b = bytearray()
        self.views, self.acc = [], []

    def view(self, dados, alvo=None):
        while len(self.b) % 4:
            self.b.append(0)
        v = {"buffer": 0, "byteOffset": len(self.b), "byteLength": len(dados)}
        if alvo:
            v["target"] = alvo
        self.b += dados
        self.views.append(v)
        return len(self.views) - 1

    def ac(self, a, tipo, comp=5126, alvo=None, lim=False):
        a = np.ascontiguousarray(a, {5126: np.float32, 5125: np.uint32, 5123: np.uint16, 5121: np.uint8}[comp])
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
    """clipes: nome -> (tempos, {osso: (posições, quaternions xyzw)}, morphs[n,3])."""
    e = Escritor()
    nos = [{"name": "Brom", "children": []}]
    ind = {}
    for b in OSSOS:
        ind[b] = len(nos)
        pai = JUNTAS[b][0]
        t = J[0][b] - (J[0][pai] if pai else 0)
        nos.append({"name": b, "translation": [float(x) for x in t], "children": []})
    for b in OSSOS:
        pai = JUNTAS[b][0]
        nos[ind[pai] if pai else 0]["children"].append(ind[b])
    for n in nos:
        if not n["children"]:
            del n["children"]
    ibm = np.tile(np.eye(4), (len(OSSOS), 1, 1))
    for i, b in enumerate(OSSOS):
        ibm[i, 3, :3] = -J[0][b]        # coluna-maior: translação na última linha
    pele = {"joints": [ind[b] for b in OSSOS], "skeleton": ind["Root"], "inverseBindMatrices": e.ac(ibm.reshape(-1, 16), "MAT4")}
    malhas, mart = [], np.array([p.nome.startswith(("cabo", "aro_cabo", "pomo", "colar", "cabeca_martelo", "cinta_martelo", "placa_martelo", "ponta_martelo")) for p in G["pecas"]])
    eh_mart = mart[G["peca"]]
    for nome, filtro in (("Brom_Corpo", ~eh_mart), ("Brom_Martelo", eh_mart)):
        tri = G["idx"][filtro[G["idx"][:, 0]]]
        us, inv = np.unique(tri, return_inverse=True)
        W = G["W"][us]
        o = np.argsort(-W, axis=1)[:, :4]
        w = np.take_along_axis(W, o, 1)
        w /= w.sum(1, keepdims=True)
        o[w == 0] = 0
        at = {"POSITION": e.ac(G["pos0"][us], "VEC3", alvo=34962, lim=True), "NORMAL": e.ac(G["n0"][us], "VEC3", alvo=34962),
              "TEXCOORD_0": e.ac(G["uvpx"][us] / 2048, "VEC2", alvo=34962),
              "JOINTS_0": e.ac(o, "VEC4", 5123, 34962), "WEIGHTS_0": e.ac(w, "VEC4", alvo=34962)}
        alvos = []
        for g in range(3):
            s = (G["grupo"][us] == g)[:, None]
            alvos.append({"POSITION": e.ac((G["alvo"] - G["pos0"])[us] * s, "VEC3", lim=True), "NORMAL": e.ac((G["n1"] - G["n0"])[us] * s, "VEC3")})
        malhas.append({"name": nome, "primitives": [{"attributes": at, "indices": e.ac(inv.ravel(), "SCALAR", 5123, 34963), "material": 0, "targets": alvos}],
                       "weights": [0, 0, 0], "extras": {"targetNames": MORPHS}})
        nos[0]["children"].append(len(nos))
        nos.append({"name": nome, "mesh": len(malhas) - 1, "skin": 0})
    nm = [len(nos) - 2, len(nos) - 1]
    anims = []
    for nome, (t, ossos, mor) in clipes.items():
        a = {"name": nome, "channels": [], "samplers": []}
        ti = e.ac(np.asarray(t), "SCALAR", lim=True)

        def canal(no, cam, ac):
            a["samplers"].append({"input": ti, "output": ac, "interpolation": "LINEAR"})
            a["channels"].append({"sampler": len(a["samplers"]) - 1, "target": {"node": no, "path": cam}})
        for b in OSSOS:
            p, q = ossos[b]
            canal(ind[b], "translation", e.ac(p, "VEC3"))
            canal(ind[b], "rotation", e.ac(q, "VEC4"))
        for n in nm:
            canal(n, "weights", e.ac(np.asarray(mor).reshape(-1), "SCALAR"))
        anims.append(a)
    imgs = [{"name": "brom_pintura", "mimeType": "image/png", "bufferView": e.view(png(cor))},
            {"name": "brom_brasa", "mimeType": "image/png", "bufferView": e.view(png(emi))}]
    js = {"asset": {"version": "2.0", "generator": "ferramentas/brom/gerar.py"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": nos, "meshes": malhas, "skins": [pele],
          "materials": [{"name": "Brom | Pintura", "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0, "roughnessFactor": .85},
                         "emissiveTexture": {"index": 1}, "emissiveFactor": [1, 1, 1]}],
          "textures": [{"source": 0, "sampler": 0}, {"source": 1, "sampler": 0}], "samplers": [{"magFilter": 9729, "minFilter": 9987, "wrapS": 33071, "wrapT": 33071}],
          "images": imgs, "accessors": e.acc, "bufferViews": e.views, "animations": anims, "buffers": [{"byteLength": len(e.b)}]}
    j = json.dumps(js, separators=(",", ":"), ensure_ascii=False).encode()
    j += b" " * (-len(j) % 4)
    e.b += b"\0" * (-len(e.b) % 4)
    js_len = len(j)
    with open(saida, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + js_len + 8 + len(e.b)))
        f.write(struct.pack("<II", js_len, 0x4E4F534A) + j)
        f.write(struct.pack("<II", len(e.b), 0x004E4942) + bytes(e.b))
