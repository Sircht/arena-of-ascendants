"""Gera assets/daiken/3d/daiken.glb: corpo, mão espiritual, tecido e todos os clipes.
Uso (na raiz do projeto): git show build-475:assets/daiken/3d/daiken.glb > /tmp/daiken_base.glb
                          python3 ferramentas/daiken/gerar.py /tmp/daiken_base.glb assets/daiken/3d/daiken.glb assets/aura/silhueta_daiken.glb.b64.txt
Precisa de numpy, Pillow, scipy e scikit-image. A base é o modelo aprovado do build-475; identidade e pintura vêm dela."""
import base64
import io
import json
import os
import sys
import tempfile
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from corpo import montar
from glb_io import Escritor
from pose import Rig, assar, quat
import clipes

ALTURA_M = 2.05


def escrever(E, pecas, imgs, js0, A, saida):
    e = Escritor()
    nos, ind = [{"name": "Daiken_Rig", "children": []}], {}
    for b in E.nomes:
        ind[b] = len(nos)
        pai = E.pai[b]
        Rp = E.R[pai] if pai else np.eye(3)
        q = quat(Rp.T @ E.R[b])
        t = Rp.T @ (E.P[b] - (E.P[pai] if pai else 0))
        nos.append({"name": b, "translation": t.tolist(), "rotation": q.tolist()})
        nos[ind[pai] if pai else 0].setdefault("children", []).append(ind[b])
    ibm = np.zeros((len(E.nomes), 4, 4))
    for i, b in enumerate(E.nomes):
        M = np.eye(4)
        M[:3, :3], M[:3, 3] = E.R[b], E.P[b]
        ibm[i] = np.linalg.inv(M).T
    pele = {"joints": [ind[b] for b in E.nomes], "skeleton": ind["Raiz"], "inverseBindMatrices": e.ac(ibm.reshape(-1, 16), "MAT4")}
    # materiais e texturas
    mats, texs, im = [], [], []

    def tex(nome):
        for i, x in enumerate(im):
            if x["name"] == nome:
                return i
        f = io.BytesIO()
        imgs[nome].save(f, "PNG", compress_level=9)
        im.append({"name": nome, "mimeType": "image/png", "bufferView": e.view(f.getvalue())})
        texs.append({"source": len(im) - 1, "sampler": 0})
        return len(im) - 1
    vel = {m["name"]: m for m in js0["materials"]}
    nome_img = lambda t: js0["images"][js0["textures"][t]["source"]]["name"]
    mid = {}
    for q in pecas:
        n = q["mat"]
        if n in mid:
            continue
        if n == "daiken_faixa_pintada":
            m = {"name": n, "doubleSided": True, "pbrMetallicRoughness": {"baseColorTexture": {"index": tex("faixa")}, "metallicFactor": 0, "roughnessFactor": .8}}
        elif n == "daiken_mao_pintada":
            m = {"name": n, "pbrMetallicRoughness": {"baseColorTexture": {"index": tex("pele_mao")}, "metallicFactor": 0, "roughnessFactor": .85}}
        elif n == "daiken_ferro_balde":
            m = {"name": n, "doubleSided": True, "pbrMetallicRoughness": {"baseColorTexture": {"index": tex("ferro")}, "metallicFactor": 0, "roughnessFactor": .6}}
        elif n.startswith("Espirito"):
            m = {"name": n, "pbrMetallicRoughness": {"baseColorFactor": [.05, .45, 1, 1], "metallicFactor": 0, "roughnessFactor": 1}}
        else:
            m = json.loads(json.dumps(vel[n]))
            for lugar in (m["pbrMetallicRoughness"], m):
                for c in ("baseColorTexture", "emissiveTexture"):
                    if c in lugar:
                        lugar[c] = {"index": tex(nome_img(lugar[c]["index"]))}
        mid[n] = len(mats)
        mats.append(m)
    malhas = {}
    nome_malha = lambda m: {"01": "Daiken_balde", "02": "Daiken_corpo_roupa"}.get(m[:2], m)
    ji = {b: i for i, b in enumerate(E.nomes)}
    for q in pecas:
        J = np.array([[ji[n] for n in l] for l in q["j"]])
        at = {"POSITION": e.ac(q["pos"], "VEC3", alvo=34962, lim=True), "NORMAL": e.ac(q["nor"], "VEC3", alvo=34962)}
        if q["uv"] is not None:
            at["TEXCOORD_0"] = e.ac(q["uv"], "VEC2", alvo=34962)
        J[q["w"] <= 0] = 0
        at["JOINTS_0"], at["WEIGHTS_0"] = e.ac(J, "VEC4", 5121, 34962), e.ac(q["w"], "VEC4", alvo=34962)
        malhas.setdefault(nome_malha(q["malha"]), []).append({"attributes": at, "indices": e.ac(q["tri"].ravel(), "SCALAR", 5123, 34963), "material": mid[q["mat"]]})
    for n in malhas:
        nos[0]["children"].append(len(nos))
        nos.append({"name": n, "mesh": len(nos) - 1 - len(E.nomes), "skin": 0})
    anims = []
    for nome, (ts, q, t, s) in A.items():
        a = {"name": nome, "channels": [], "samplers": []}
        ti = e.ac(ts, "SCALAR", lim=True)

        def canal(b, cam, d, tipo):
            parado = np.abs(d - d[0]).max() < 1e-4      # osso parado: duas chaves bastam
            tt = tp if parado else ti
            a["samplers"].append({"input": tt, "output": e.ac(d[[0, -1]] if parado else d, tipo), "interpolation": "LINEAR"})
            a["channels"].append({"sampler": len(a["samplers"]) - 1, "target": {"node": ind[b], "path": cam}})
        tp = e.ac(ts[[0, -1]], "SCALAR", lim=True)
        for b in E.nomes:
            canal(b, "rotation", q[b], "VEC4")
            pai = E.pai[b]
            t0 = (E.R[pai].T if pai else np.eye(3)) @ (E.P[b] - (E.P[pai] if pai else 0))
            if np.abs(t[b] - t0).max() > 2e-3:
                canal(b, "translation", t[b], "VEC3")
            if b in s:
                canal(b, "scale", np.repeat(s[b][:, None], 3, 1), "VEC3")
        anims.append(a)
    e.salvar({"asset": {"version": "2.0", "generator": "ferramentas/daiken/gerar.py"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": nos,
              "meshes": [{"name": n, "primitives": p} for n, p in malhas.items()], "skins": [pele], "materials": mats, "textures": texs, "images": im,
              "samplers": [{"magFilter": 9729, "minFilter": 9987}], "animations": anims}, saida)


def silhueta(pecas, passo=.05):
    """malha leve do corpo inteiro (sem a mão espiritual) para a casca da aura do R"""
    ps = [q for q in pecas if not q["mat"].startswith("Espirito")]
    pos, nor, w = (np.concatenate([q[c] for q in ps]) for c in ("pos", "nor", "w"))
    j = [l for q in ps for l in q["j"]]
    base = np.cumsum([0] + [len(q["pos"]) for q in ps])
    tri = np.concatenate([q["tri"].reshape(-1, 3).astype(int) + b for q, b in zip(ps, base)])
    _, ini, inv, n = np.unique(np.floor(pos / passo).astype(int), axis=0, return_index=True, return_inverse=True, return_counts=True)
    inv = inv.ravel()
    media = lambda a: np.stack([np.bincount(inv, a[:, i]) / n for i in range(3)], 1)
    N = media(nor)
    N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-6)
    t = inv[tri]
    t = t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])]
    t = t[np.unique(np.sort(t, 1), axis=0, return_index=True)[1]]
    return dict(malha="Daiken_silhueta", mat="daiken_ferro_balde", pos=media(pos), nor=N, uv=None, w=w[ini], j=[j[i] for i in ini], tri=t)


def main(origem, saida, casca=None, so=None):
    E, pecas, imgs, js = montar(open(origem, "rb").read())
    k = ALTURA_M / E.topo
    rig = Rig(E)
    A = {}
    for nome, c in clipes.todos(k).items():
        if so and nome not in so:
            continue
        rig.erros = []
        ts, q, t, s, _ = assar(rig, c["f"], c["dur"], c["loop"], c["vento"])
        A[nome] = (ts, q, t, s)
        if max(rig.erros) > .03:
            print("aviso: pé não alcança em", nome, round(max(rig.erros), 3))
    escrever(E, pecas, imgs, js, A, saida)
    # o Godot só extrai a textura uma vez: a cópia ao lado do GLB precisa ser trocada junto
    for nome, img in imgs.items():
        ao_lado = os.path.splitext(saida)[0] + "_" + nome + ".png"
        if os.path.exists(ao_lado):
            img.convert("RGB").save(ao_lado)
    if casca:
        leve = silhueta(pecas)
        with tempfile.NamedTemporaryFile(suffix=".glb") as f:
            escrever(E, [leve], imgs, js, {}, f.name)
            with open(casca, "w") as g:
                g.write(base64.b64encode(open(f.name, "rb").read()).decode())
        print("silhueta da aura:", len(leve["tri"]), "triângulos")
    tri = sum(len(q["tri"]) for q in pecas)
    print(f"{saida}: {len(A)} clipes, {tri} triângulos, topo {E.topo:.3f}, {os.path.getsize(saida) / 1e6:.1f} MB")
    return E


if __name__ == "__main__":
    main(*sys.argv[1:4])
