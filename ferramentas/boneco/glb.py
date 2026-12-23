"""Escreve o GLB: esqueleto, malhas com pele, materiais que dividem a mesma pintura e clipes."""
import io
import json
import struct
import numpy as np
from PIL import Image
from .geometria import TAM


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
        a = np.ascontiguousarray(a, {5126: np.float32, 5123: np.uint16}[comp])
        d = {"bufferView": self.view(a.tobytes(), alvo), "componentType": comp, "count": len(a), "type": tipo}
        if lim:
            r = a.reshape(len(a), -1)
            d["min"], d["max"] = r.min(0).tolist(), r.max(0).tolist()
        self.acc.append(d)
        return len(self.acc) - 1


def png(a, lado=None):
    im, f = Image.fromarray(a), io.BytesIO()
    if lado:
        im = im.resize((lado, lado), Image.LANCZOS)
    im.save(f, "PNG")
    return f.getvalue()


def escrever(H, G, cor, emi, clipes, saida, malhas, material, gerador):
    """malhas: lista de (nome da malha, começos de nome de peça); a primeira leva o que sobrar.
    material: função (material da peça) -> nome do material no GLB."""
    e, J = Escritor(), H.J
    nos, ind = [{"name": H.nome, "children": []}], {}
    for b in H.ossos:
        ind[b], pai = len(nos), H.juntas[b][0]
        nos.append({"name": b, "translation": [float(x) for x in J[b] - (J[pai] if pai else 0)], "children": []})
    for b in H.ossos:
        pai = H.juntas[b][0]
        nos[ind[pai] if pai else 0]["children"].append(ind[b])
    for n in nos:
        if not n["children"]:
            del n["children"]
    ibm = np.tile(np.eye(4), (len(H.ossos), 1, 1))
    for i, b in enumerate(H.ossos):
        ibm[i, 3, :3] = -J[b]
    pele = {"joints": [ind[b] for b in H.ossos], "skeleton": ind["Root"], "inverseBindMatrices": e.ac(ibm.reshape(-1, 16), "MAT4")}
    dono = np.zeros(len(G["nomes"]), int)
    for i, (_, comeco) in enumerate(malhas):
        for j, n in enumerate(G["nomes"]):
            if comeco and str(n).startswith(tuple(comeco)):
                dono[j] = i
    dono_t, mat_t = dono[G["peca"][G["idx"][:, 0]]], np.array([material(m) for m in G["mat"]])[G["idx"][:, 0]]
    mats, lista = sorted(set(mat_t)), []
    for i, (nome, _) in enumerate(malhas):
        prim = []
        for m in mats:
            sel = (dono_t == i) & (mat_t == m)
            if not sel.any():
                continue
            us, inv = np.unique(G["idx"][sel], return_inverse=True)
            W = G["W"][us]
            o = np.argsort(-W, axis=1)[:, :4]
            w = np.take_along_axis(W, o, 1)
            w /= w.sum(1, keepdims=True)
            o[w == 0] = 0
            at = {"POSITION": e.ac(G["pos"][us], "VEC3", alvo=34962, lim=True), "NORMAL": e.ac(G["nor"][us], "VEC3", alvo=34962),
                  "TEXCOORD_0": e.ac(G["uvpx"][us] / TAM, "VEC2", alvo=34962), "JOINTS_0": e.ac(o, "VEC4", 5123, 34962), "WEIGHTS_0": e.ac(w, "VEC4", alvo=34962)}
            prim.append({"attributes": at, "indices": e.ac(inv.ravel(), "SCALAR", 5123, 34963), "material": mats.index(m)})
        lista.append({"name": nome, "primitives": prim})
        nos[0]["children"].append(len(nos))
        nos.append({"name": nome, "mesh": len(lista) - 1, "skin": 0})
    anims = []
    for nome, (t, ossos) in clipes.items():
        a = {"name": nome, "channels": [], "samplers": []}
        ti = e.ac(np.asarray(t), "SCALAR", lim=True)

        def canal(b, cam, dados, tipo):
            a["samplers"].append({"input": ti, "output": e.ac(dados, tipo), "interpolation": "LINEAR"})
            a["channels"].append({"sampler": len(a["samplers"]) - 1, "target": {"node": ind[b], "path": cam}})
        for b in H.ossos:
            p, q, s = ossos[b]
            if np.ptp(p, axis=0).max() > 1e-5 or np.abs(p[0] - nos[ind[b]]["translation"]).max() > 1e-5:
                canal(b, "translation", p, "VEC3")
            canal(b, "rotation", q, "VEC4")
            if s is not None:
                canal(b, "scale", s, "VEC3")
        anims.append(a)
    cod = H.nome.lower()
    js = {"asset": {"version": "2.0", "generator": gerador}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": nos, "meshes": lista, "skins": [pele],
          "materials": [{"name": m, "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0, "roughnessFactor": .85},
                         "emissiveTexture": {"index": 1}, "emissiveFactor": [1, 1, 1]} for m in mats],
          "textures": [{"source": 0, "sampler": 0}, {"source": 1, "sampler": 0}], "samplers": [{"magFilter": 9729, "minFilter": 9987, "wrapS": 33071, "wrapT": 33071}],
          "images": [{"name": cod + "_pintura", "mimeType": "image/png", "bufferView": e.view(png(cor))}, {"name": cod + "_brilho", "mimeType": "image/png", "bufferView": e.view(png(emi, 1024))}],
          "accessors": e.acc, "bufferViews": e.views, "animations": anims}
    e.b += b"\0" * (-len(e.b) % 4)
    js["buffers"] = [{"byteLength": len(e.b)}]
    j = json.dumps(js, separators=(",", ":"), ensure_ascii=False).encode()
    j += b" " * (-len(j) % 4)
    with open(saida, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 20 + len(j) + 8 + len(e.b)) + struct.pack("<II", len(j), 0x4E4F534A) + j)
        f.write(struct.pack("<II", len(e.b), 0x004E4942) + bytes(e.b))
