"""Lança gigante da arena do Duelo Real (assets/anthares/duelo/lanca.glb): haste de ouro com anéis, asas, gema, lâmina
larga e dois estandartes rasgados. Uma malha só, sem textura: a cor vai no vértice e o alfa diz quanto o pano balança
(0 = metal). Medidas em metros, pé em y = 0, frente em +Z, estandartes dos dois lados em X.
Uso: python ferramentas/anthares/arena.py      Precisa de: numpy e bpy (só para o cálculo de sombra)."""
import json
import os
import struct
import sys
import numpy as np
AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [AQUI, os.path.join(AQUI, "../vesper")]
from malha import v3, loft, tubo, pano
from modelo import estrela, losango
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

SAIDA = os.path.join(AQUI, "../../assets/anthares/duelo/lanca.glb")
X, Y, Z = v3(1, 0, 0), v3(0, 1, 0), v3(0, 0, 1)
O = {"o": 1}
COR = {"ouro": (.80, .52, .20), "ouro_fundo": (.26, .13, .06), "aco": (.66, .54, .46), "fio": (1.0, .80, .56), "gema": (1.0, .10, .05), "carmim": (.34, .016, .020), "carmim_dentro": (.22, .010, .014)}
CRISTA = 3.30           # altura onde a corrente prende


def montar():
    P = []
    rod = lambda nome, lst, n=14, mats="ouro", e=2: P.append(loft(nome, [(Y * y, X * r, Z * r, e) for y, r in lst], n_seg=n, mats=mats, pesos=O))
    # pé: sapata de oito lados em degraus
    rod("pe", [(0, .46), (.10, .46), (.13, .40), (.22, .36), (.25, .29), (.42, .20), (.55, .15)], 8, ["ouro_fundo", "ouro", "ouro", "ouro_fundo", "ouro", "ouro"], 2)
    rod("haste", [(.5, .105), (1.6, .098), (2.9, .090), (3.2, .10)], 12, ["ouro", "ouro", "ouro"])
    for y, r, l in ((.62, .165, .06), (1.18, .150, .05), (1.32, .135, .03), (2.02, .150, .06), (2.18, .130, .03), (2.74, .155, .06)):
        rod("anel%.2f" % y, [(y - l, .095), (y - l * .85, r), (y - l * .2, r * .90), (y + l * .2, r * .90), (y + l * .85, r), (y + l, .095)], 14, ["ouro", "ouro", "ouro_fundo", "ouro", "ouro"])
    for k in range(4):                                                              # nervuras torcidas da haste
        cur = [v3(np.cos(a) * .098, y, np.sin(a) * .098) for y in np.linspace(1.36, 1.98, 9) for a in (k * np.pi / 2 + (y - 1.36) * 3.6,)]
        P.append(tubo("torcido%d" % k, cur, [.022] * 9, n_seg=5, mats="ouro", pesos=O, cima=(0, 1, .1)))
    # crista: cálice, gema dos dois lados e asas abertas
    rod("calice", [(2.86, .10), (2.96, .20), (3.02, .20), (3.10, .13), (3.26, .16), (3.46, .24), (3.54, .25), (3.58, .18), (3.72, .12)], 16, ["ouro", "ouro", "ouro_fundo", "ouro", "ouro", "ouro", "ouro_fundo", "ouro"])
    for s in (-1, 1):
        c = v3(0, 3.36, s * .19)
        P.append(loft("engaste%d" % s, [(c + Z * s * z, X * r, Y * r * 1.25, 2) for z, r in ((-.06, .15), (.03, .15), (.05, .12), (.03, .10))], n_seg=16, mats="ouro", pesos=O))
        P.append(loft("gema%d" % s, [(c + Z * s * z, X * r, Y * r * 1.25, 2) for z, r in ((.02, .105), (.08, .085), (.11, .045), (.115, .004))], n_seg=10, mats="gema", pesos=O))
        P.append(estrela("estrela%d" % s, c + Z * s * .02, Z * s, .12, .32, .035, .03, "ouro", O, 8, .55))
        for i in range(6):                                                          # penas de metal, da mais alta para a mais baixa
            t = i / 5
            base = v3(s * .14, 3.50 - .30 * t, 0)
            ponta = v3(s * (.40 + .30 * np.sin(np.pi * (.25 + .6 * t))), 4.20 - .92 * t, -.04)
            meio = (base + ponta) / 2 + v3(s * .14, -.07, .03)
            cur = [base * (1 - u) ** 2 + meio * 2 * u * (1 - u) + ponta * u * u for u in np.linspace(0, 1, 7)]
            P.append(tubo("pena%d_%d" % (s, i), cur, [.05, .075, .082, .074, .056, .030, .003], n_seg=6, achata=(1.0, .30), cima=(0, 0, 1), mats="ouro" if i % 2 == 0 else "ouro", pesos=O))
        P.append(tubo("argola%d" % s, [v3(s * (.27 + .075 * np.sin(a)), CRISTA - .10 + .075 * np.cos(a), 0) for a in np.linspace(0, 2 * np.pi, 11)], [.022] * 11, n_seg=5, mats="ouro", pesos=O, cima=(0, 0, 1)))
    # lâmina larga, de quatro faces, com fio claro
    folha = [(3.66, .10), (3.78, .24), (3.92, .27), (4.20, .235), (4.60, .165), (5.00, .085), (5.30, .012)]
    P.append(loft("fio", [(Y * y, X * (w + .028), Z * .014, 1.25) for y, w in folha] + [(Y * 5.36, X * .002, Z * .002, 1.25)], n_seg=8, mats="fio", pesos=O))
    P.append(loft("lamina", [(Y * y, X * w, Z * (.075 - .05 * (y - 3.66) / 1.64), 1.15) for y, w in folha], n_seg=8, mats="aco", pesos=O))
    P.append(loft("nervo", [(Y * y, X * w, Z * z, 1.6) for y, w, z in ((3.70, .055, .10), (4.10, .036, .078), (4.60, .018, .050), (4.95, .004, .022))], n_seg=6, mats="ouro", pesos=O))
    for s in (-1, 1):
        for f in (-1, 1):
            P.append(losango("garra%d%d" % (s, f), v3(s * .10, 3.66, f * .02), v3(s * .36, 3.86, 0), .07, Z * f, .06, "ouro"))
    # travessa e estandartes: dois panos de cada lado, com a barra em farrapos
    for s in (-1, 1):
        P.append(tubo("travessa%d" % s, [v3(s * .10, 3.10, 0), v3(s * .45, 3.16, -.02), v3(s * .86, 3.06, -.02), v3(s * .98, 3.12, -.02)], [.035, .032, .028, .004], n_seg=6, mats="ouro", pesos=O, cima=(0, 0, 1)))
        for camada, (x0, x1, comp, fz, sem) in enumerate(((.10, .98, 2.45, -.03, 5), (.14, .70, 1.65, .05, 9))):
            r = np.random.default_rng(sem + s)
            nu, nv = 17, 12
            falha = r.random(nu) * .85
            falha[1::2] *= .20
            G = np.zeros((nu, nv, 3))
            for i, u in enumerate(np.linspace(0, 1, nu)):
                L = comp * (1 - .42 * u ** 1.5) - falha[i] * comp * .55
                for j, t in enumerate(np.linspace(0, 1, nv)):
                    x = x0 + (x1 - x0) * (u * (1 - .38 * t) + .10 * t)
                    G[i, j] = v3(s * x, 3.09 - .02 * u - L * t, fz + (.03 + .07 * t) * np.sin(u * 15 + camada * 2 + t) - .10 * t * t)
            P.append(pano("pano%d_%d" % (s, camada), G, .012, ("carmim", "carmim_dentro"), lambda i, j: O))
    return P


def juntar_tudo(P):
    pos, nor, cor, idx = [], [], [], []
    for p in P:
        V = np.asarray(p.V, float)
        tris = [(q[0], q[k], q[k + 1]) for q in p.F for k in range(1, len(q) - 1)]
        mats = [m for q, m in zip(p.F, p.M) for _ in range(1, len(q) - 1)]
        pano_ = p.nome.startswith("pano")
        N = np.zeros_like(V)
        for t in tris:
            n = np.cross(V[t[1]] - V[t[0]], V[t[2]] - V[t[0]])
            for k in t:
                N[k] += n
        N /= np.maximum(1e-9, np.linalg.norm(N, axis=1))[:, None]
        novo = {}
        for t, m in zip(tris, mats):
            if np.linalg.norm(np.cross(V[t[1]] - V[t[0]], V[t[2]] - V[t[0]])) < 1e-9:
                continue
            for k in t:
                if (k, m) not in novo:
                    novo[k, m] = len(pos)
                    pos.append(V[k])
                    nor.append(N[k])
                    a = np.clip((3.09 - V[k][1]) / 2.25, 0.004, 1) if pano_ else 0
                    cor.append((*COR[m], a))
                idx.append(novo[k, m])
    return np.array(pos), np.array(nor), np.array(cor), np.array(idx).reshape(-1, 3)


def sombrear(pos, nor, cor, idx):
    """escurece os vãos, varia o ouro e queima a barra dos panos"""
    bvh = BVHTree.FromPolygons([Vector(p) for p in pos], [tuple(map(int, t)) for t in idx])
    rng = np.random.default_rng(1)
    dirs = rng.normal(size=(40, 3))
    dirs /= np.linalg.norm(dirs, axis=1)[:, None]
    for i in range(len(pos)):
        d = dirs * np.sign(dirs @ nor[i])[:, None]
        livre = np.mean([bvh.ray_cast(Vector(pos[i] + nor[i] * .006), Vector(x), .45)[0] is None for x in d])
        k = .30 + .70 * livre ** 1.4
        if cor[i, 3] > 0:
            t = cor[i, 3]
            k = .55 + .45 * k
            k *= 1.15 - .60 * t ** 1.8 + .10 * np.sin(pos[i][0] * 31)
        else:
            k *= .86 + .14 * np.sin(pos[i][1] * 23 + pos[i][0] * 17)
        cor[i, :3] *= k
    return cor


def escrever(pos, nor, cor, idx):
    partes = [pos.astype("<f4"), nor.astype("<f4"), cor.astype("<f4"), idx.astype("<u4")]
    bin_, vistas = b"", []
    for i, a in enumerate(partes):
        b = a.tobytes()
        vistas.append({"buffer": 0, "byteOffset": len(bin_), "byteLength": len(b), "target": 34963 if i == 3 else 34962})
        bin_ += b
    ac = [{"bufferView": i, "componentType": 5126, "count": len(pos), "type": t} for i, t in enumerate(("VEC3", "VEC3", "VEC4"))]
    ac[0].update(min=pos.min(0).round(4).tolist(), max=pos.max(0).round(4).tolist())
    ac.append({"bufferView": 3, "componentType": 5125, "count": idx.size, "type": "SCALAR"})
    j = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"name": "Lanca", "mesh": 0}], "buffers": [{"byteLength": len(bin_)}], "bufferViews": vistas, "accessors": ac,
         "materials": [{"name": "lanca"}], "meshes": [{"name": "Lanca", "primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "COLOR_0": 2}, "indices": 3, "material": 0}]}]}
    t = json.dumps(j).encode()
    t += b" " * (-len(t) % 4)
    with open(SAIDA, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(t) + len(bin_)) + struct.pack("<II", len(t), 0x4E4F534A) + t + struct.pack("<II", len(bin_), 0x004E4942) + bin_)


if __name__ == "__main__":
    pos, nor, cor, idx = juntar_tudo(montar())
    escrever(pos, nor, sombrear(pos, nor, cor, idx), idx)
    print(len(pos), "vértices,", len(idx), "triângulos,", os.path.getsize(SAIDA) // 1024, "KB")
