"""Escreve o GLB da Vesper: malha com pele em duas partes (corpo e adagas), texturas e clipes."""
import io
import json
import struct
import numpy as np
from PIL import Image
import modelo
from modelo import JUNTAS, OSSOS, J, ARMA
from geometria import TAM

NOME = getattr(modelo, "NOME", "Vesper")                      # a Vorana usa este mesmo arquivo, com o modelo dela
MALHAS = getattr(modelo, "MALHAS", ("Vesper_Corpo", "Vesper_Adagas"))
GRUPOS = getattr(modelo, "GRUPOS", (ARMA,))                   # começo do nome das peças de cada malha depois da primeira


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


def escrever(G, cor, emi, clipes, saida):
    """clipes: nome -> (tempos, {osso: (posições, quaternions xyzw)}). cor None = sem imagem dentro: o jogo veste os PNGs soltos."""
    e = Escritor()
    nos, ind = [{"name": NOME, "children": []}], {}
    for b in OSSOS:
        ind[b] = len(nos)
        pai = JUNTAS[b][0]
        nos.append({"name": b, "translation": [float(x) for x in J[b] - (J[pai] if pai else 0)], "children": []})
    for b in OSSOS:
        pai = JUNTAS[b][0]
        nos[ind[pai] if pai else 0]["children"].append(ind[b])
    for n in nos:
        if not n["children"]:
            del n["children"]
    ibm = np.tile(np.eye(4), (len(OSSOS), 1, 1))
    for i, b in enumerate(OSSOS):
        ibm[i, 3, :3] = -J[b]
    pele = {"joints": [ind[b] for b in OSSOS], "skeleton": ind["Root"], "inverseBindMatrices": e.ac(ibm.reshape(-1, 16), "MAT4")}
    malhas = []
    grupo = np.array([next((i + 1 for i, g in enumerate(GRUPOS) if n.startswith(g)), 0) for n in G["nomes"]])[G["peca"]]
    for i_malha, nome in enumerate(MALHAS):
        filtro = grupo == i_malha
        us, inv = np.unique(G["idx"][filtro[G["idx"][:, 0]]], return_inverse=True)
        W = G["W"][us]
        o = np.argsort(-W, axis=1)[:, :4]
        w = np.take_along_axis(W, o, 1)
        w /= w.sum(1, keepdims=True)
        o[w == 0] = 0
        at = {"POSITION": e.ac(G["pos"][us], "VEC3", alvo=34962, lim=True), "NORMAL": e.ac(G["nor"][us], "VEC3", alvo=34962),
              "TEXCOORD_0": e.ac(G["uvpx"][us] / TAM, "VEC2", alvo=34962), "JOINTS_0": e.ac(o, "VEC4", 5123, 34962), "WEIGHTS_0": e.ac(w, "VEC4", alvo=34962)}
        malhas.append({"name": nome, "primitives": [{"attributes": at, "indices": e.ac(inv.ravel(), "SCALAR", 5123, 34963), "material": 0}]})
        nos[0]["children"].append(len(nos))
        nos.append({"name": nome, "mesh": len(malhas) - 1, "skin": 0})
    anims = []
    for nome, (t, ossos) in clipes.items():
        a = {"name": nome, "channels": [], "samplers": []}
        ti = e.ac(np.asarray(t), "SCALAR", lim=True)

        def canal(b, cam, dados, tipo):
            a["samplers"].append({"input": ti, "output": e.ac(dados, tipo), "interpolation": "LINEAR"})
            a["channels"].append({"sampler": len(a["samplers"]) - 1, "target": {"node": ind[b], "path": cam}})
        for b in OSSOS:
            p, q = ossos[b]
            if np.ptp(p, axis=0).max() > 1e-5 or np.abs(p[0] - nos[ind[b]]["translation"]).max() > 1e-5:
                canal(b, "translation", p, "VEC3")
            canal(b, "rotation", q, "VEC4")
        anims.append(a)
    js = {"asset": {"version": "2.0", "generator": "ferramentas/%s/gerar.py" % NOME.lower()}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": nos, "meshes": malhas, "skins": [pele],
          "materials": [{"name": NOME + " | Pintura", "pbrMetallicRoughness": {"metallicFactor": 0, "roughnessFactor": .85}}]}
    if cor is not None:
        js["materials"][0]["pbrMetallicRoughness"]["baseColorTexture"] = {"index": 0}
        js["materials"][0].update({"emissiveTexture": {"index": 1}, "emissiveFactor": [1, 1, 1]})
        js.update({"textures": [{"source": 0, "sampler": 0}, {"source": 1, "sampler": 0}], "samplers": [{"magFilter": 9729, "minFilter": 9987, "wrapS": 33071, "wrapT": 33071}],
          "images": [{"name": NOME.lower() + "_pintura", "mimeType": "image/png", "bufferView": e.view(png(cor))}, {"name": NOME.lower() + "_brilho", "mimeType": "image/png", "bufferView": e.view(png(emi, 1024))}]})
    js.update({"accessors": e.acc, "bufferViews": e.views, "animations": anims})
    e.b += b"\0" * (-len(e.b) % 4)
    js["buffers"] = [{"byteLength": len(e.b)}]
    j = json.dumps(js, separators=(",", ":"), ensure_ascii=False).encode()
    j += b" " * (-len(j) % 4)
    with open(saida, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 20 + len(j) + 8 + len(e.b)) + struct.pack("<II", len(j), 0x4E4F534A) + j)
        f.write(struct.pack("<II", len(e.b), 0x004E4942) + bytes(e.b))
