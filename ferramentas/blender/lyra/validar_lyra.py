"""Confere o lyra.glb pronto, lendo só o arquivo (não usa Blender): malha, UV, normais, pesos, ossos,
loops, empunhadura, corda e atravessamentos nas poses de todos os clipes.

    python ferramentas/blender/lyra/validar_lyra.py [caminho.glb]      (precisa só de numpy)
"""
import json
import os
import struct
import sys
import numpy as np

AQUI = os.path.dirname(os.path.abspath(__file__))
ARQ = sys.argv[1] if len(sys.argv) > 1 else os.path.join(AQUI, "..", "..", "..", "assets/arc/3d/lyra.glb")
dado = open(ARQ, "rb").read()
n = struct.unpack("<I", dado[12:16])[0]
G = json.loads(dado[20:20 + n])
BIN = dado[28 + n:]
TIPO = {5120: "i1", 5121: "u1", 5122: "i2", 5123: "u2", 5125: "u4", 5126: "f4"}
NUM = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
falhas = []


def ler(i):
    a = G["accessors"][i]
    v = G["bufferViews"][a["bufferView"]]
    d = np.dtype("<" + TIPO[a["componentType"]])
    k = NUM[a["type"]]
    ini = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    passo = v.get("byteStride", 0) or d.itemsize * k
    bruto = np.frombuffer(BIN, np.uint8, count=passo * (a["count"] - 1) + d.itemsize * k, offset=ini)
    if passo == d.itemsize * k:
        x = bruto.view(d).reshape(-1, k).astype(float)
    else:
        x = np.stack([bruto[j * passo:j * passo + d.itemsize * k].view(d) for j in range(a["count"])]).astype(float)
    return x / np.iinfo(d).max if a.get("normalized") else x


def teste(nome, ok, valor):
    print(("OK    " if ok else "FALHA ") + nome + ": " + str(valor))
    if not ok:
        falhas.append(nome)


def mat(q, t, s):
    x, y, z, w = q / np.linalg.norm(q)
    M = np.eye(4)
    M[:3, :3] = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                          [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]) * s
    M[:3, 3] = t
    return M


NOS = G["nodes"]
PAI = {f: i for i, no in enumerate(NOS) for f in no.get("children", [])}
SK = G["skins"][0]
JUN = SK["joints"]
NOME = [NOS[j]["name"] for j in JUN]
IBM = ler(SK["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
IDX = {k: i for i, k in enumerate(NOME)}

# ------------------------------------------------------------ malha
P, N, U, J, W, T, TU = [], [], [], [], [], [], []
off = 0
MALHA = []
for no in NOS:
    if "mesh" not in no:
        continue
    m = G["meshes"][no["mesh"]]
    for pr in m["primitives"]:
        at = pr["attributes"]
        p = ler(at["POSITION"])
        P.append(p); N.append(ler(at["NORMAL"])); U.append(ler(at["TEXCOORD_0"])); J.append(ler(at["JOINTS_0"]).astype(int)); W.append(ler(at["WEIGHTS_0"]))
        t = ler(pr["indices"]).astype(int).reshape(-1, 3) + off
        T.append(t)
        MALHA += [no["name"]] * len(p)
        off += len(p)
P, N, U, J, W, T = map(np.concatenate, (P, N, U, J, W, T))
MALHA = np.array(MALHA)
teste("triângulos (teto 20 mil)", len(T) < 20000, f"{len(T)} tris, {len(P)} vértices no GLB, {len(G['materials'])} materiais, {len(G['meshes'])} malhas")
a = np.linalg.norm(np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]), axis=1) / 2
teste("triângulos degenerados", (a < 1e-9).sum() == 0, int((a < 1e-9).sum()))
teste("normais unitárias", abs(np.linalg.norm(N, axis=1) - 1).max() < .02, f"desvio máximo {abs(np.linalg.norm(N, axis=1) - 1).max():.4f}")
fn = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
inv = (np.einsum("ij,ij->i", fn, N[T].mean(1)) < 0) & (a > 1e-8)
teste("faces contra a própria normal", inv.mean() < .005, f"{inv.sum()} de {len(T)}")
teste("UV dentro de 0..1", U.min() >= -1e-4 and U.max() <= 1 + 1e-4, f"{U.min():.3f} a {U.max():.3f}")
R = 1024
cob = np.zeros((R, R), int)
for t in U[T] * R:
    x0, y0 = np.floor(t.min(0)).astype(int).clip(0, R - 1)
    x1, y1 = np.ceil(t.max(0)).astype(int).clip(0, R)
    xs, ys = np.meshgrid(np.arange(x0, x1) + .5, np.arange(y0, y1) + .5)
    (ax, ay), (bx, by), (cx, cy) = t
    d = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy)
    if abs(d) < 1e-9 or xs.size == 0:
        continue
    l1 = ((by - cy) * (xs - cx) + (cx - bx) * (ys - cy)) / d
    l2 = ((cy - ay) * (xs - cx) + (ax - cx) * (ys - cy)) / d
    cob[y0:y1, x0:x1] += (l1 > .001) & (l2 > .001) & (1 - l1 - l2 > .001)
teste("UV sem sobreposição", (cob > 1).sum() / max((cob > 0).sum(), 1) < .003, f"{100 * (cob > 1).sum() / (cob > 0).sum():.2f}% sobreposto, {100 * (cob > 0).mean():.1f}% do mapa usado")
teste("pesos somam 1", abs(W.sum(1) - 1).max() < .01, f"desvio máximo {abs(W.sum(1) - 1).max():.4f}, até {int((W > 0).sum(1).max())} ossos por vértice")
usados = {NOME[j] for j in np.unique(J[W > 0])}
teste("ossos", len(NOME) < 80, f"{len(NOME)} ossos, sem malha: {sorted(set(NOME) - usados) or 'nenhum'}")


# ------------------------------------------------------------ poses
def quadros(an):
    curvas = {}
    for c in an["channels"]:
        s = an["samplers"][c["sampler"]]
        curvas[(c["target"]["node"], c["target"]["path"])] = (ler(s["input"])[:, 0], ler(s["output"]))
    fim = max(t[-1] for t, _ in curvas.values())
    n = int(round(fim * 30))
    saida = []
    for q in range(n + 1):
        t = q / 30
        g = {}

        def glob(i):
            if i in g:
                return g[i]
            no = NOS[i]
            v = {}
            for k, pad in (("rotation", [0, 0, 0, 1]), ("translation", [0, 0, 0]), ("scale", [1, 1, 1])):
                if (i, k) in curvas:
                    ts, vs = curvas[(i, k)]
                    j = int(np.clip(np.searchsorted(ts, t, "right") - 1, 0, len(ts) - 1))
                    b = min(j + 1, len(ts) - 1)
                    f = 0 if b == j else np.clip((t - ts[j]) / (ts[b] - ts[j]), 0, 1)
                    A, B = vs[j], vs[b]
                    if k == "rotation" and A @ B < 0:
                        B = -B
                    v[k] = A * (1 - f) + B * f
                else:
                    v[k] = np.array(no.get(k, pad), float)
            M = mat(v["rotation"], v["translation"], v["scale"])
            g[i] = glob(PAI[i]) @ M if i in PAI else M
            return g[i]
        saida.append(np.stack([glob(j) for j in JUN]))
    return np.stack(saida)


def pele(M):
    S = M @ IBM
    H = np.c_[P, np.ones(len(P))]
    out = np.zeros((len(P), 3))
    for k in range(4):
        out += W[:, k:k + 1] * np.einsum("nij,nj->ni", S[J[:, k]], H)[:, :3]
    return out


dono = np.array([NOME[j] for j in J[np.arange(len(J)), W.argmax(1)]])
grupo = lambda *ini: np.array([d.startswith(ini) for d in dono])
G_ARCO = np.where((MALHA == "Lyra_arco") | (MALHA == "Lyra_flecha"))[0]
G_CAB = np.where(grupo("capeCabelo", "mecha", "capeFita"))[0]
G_MAO = np.where(grupo("hand.", "indicador", "dedos", "polegar", "forearm"))[0]


def cilindro(M, osso_a, osso_b, r):
    return M[IDX[osso_a]][:3, 3], M[IDX[osso_b]][:3, 3], r


def fundo(pts, A, B, r):
    """Quanto o ponto entra na cápsula A-B (m). É menor que a malha: só acusa atravessamento de verdade."""
    ab = B - A
    t = np.clip((pts - A) @ ab / (ab @ ab), 0, 1)
    return (r - np.linalg.norm(pts - A - t[:, None] * ab, axis=1)).clip(0).max()


LOOPS = {"idle", "run", "walk", "andar_mirando", "charge", "stun"}
print("\nclipe               dur    ciclo   chão    arco/tronco  arco/perna  mão/tronco  cabelo/tronco  corda-mão")
pior = {}
for an in G["animations"]:
    Q = quadros(an)
    nome = an["name"]
    sel = range(0, len(Q), max(1, len(Q) // 24))
    ciclo = np.linalg.norm(Q[0][:, :3, 3] - Q[-1][:, :3, 3], axis=1).max() if nome in LOOPS else None
    r = dict(chao=0, at=0, ap=0, mt=0, ct=0, cm=0)
    for q in sel:
        M = Q[q]
        V = pele(M)
        tronco = [cilindro(M, "hips", "spine", .085), cilindro(M, "spine", "chest", .080), cilindro(M, "chest", "head", .070)]
        pernas = [cilindro(M, "thigh." + l, "shin." + l, .050) for l in "RL"] + [cilindro(M, "shin." + l, "foot." + l, .045) for l in "RL"]
        if V[:, 1].min() < r["chao"]:
            i = V[:, 1].argmin()
            r["chao"], r["quem"] = V[i, 1], f"{dono[i]} no quadro {q}"
        r["at"] = max(r["at"], *(fundo(V[G_ARCO], *c) for c in tronco))
        r["ap"] = max(r["ap"], *(fundo(V[G_ARCO], *c) for c in pernas))
        r["mt"] = max(r["mt"], *(fundo(V[G_MAO], *c) for c in tronco))
        r["ct"] = max(r["ct"], *(fundo(V[G_CAB], *c) for c in tronco))
        flecha_visivel = np.linalg.norm(M[IDX["flecha"]][:3, 0]) > .5
        if flecha_visivel:      # distância da ponta dos dedos .L ao encaixe da corda, com a flecha na corda
            r["cm"] = max(r["cm"], np.linalg.norm(M[IDX["corda"]][:3, 3] - M[IDX["flecha"]][:3, 3]))
    pior[nome] = r
    print(f"{nome:18s} {(len(Q) - 1) / 30:5.2f}s  {'  -  ' if ciclo is None else f'{ciclo * 1000:4.1f}mm'} {r['chao'] * 100:6.1f}cm {r['at'] * 100:8.1f}cm {r['ap'] * 100:10.1f}cm {r['mt'] * 100:10.1f}cm {r['ct'] * 100:12.1f}cm {r['cm'] * 1000:9.1f}mm   {r.get('quem', '') if r['chao'] < -.02 else ''}")
    if ciclo is not None and ciclo > .004:
        falhas.append("ciclo " + nome)
    for k, lim, txt in (("at", .012, "arco no tronco"), ("ap", .012, "arco na perna"), ("mt", .015, "mão no tronco"), ("ct", .02, "cabelo no tronco"), ("cm", .002, "flecha fora da corda")):
        if r[k] > lim:
            falhas.append(f"{txt} em {nome} ({r[k] * 100:.1f} cm)")
V = pele(quadros(next(a for a in G["animations"] if a["name"] == "idle"))[0])
print(f"\ntopo da cabeça com flores no idle: {V[grupo('head')][:, 1].max():.3f} m de geometria")
print("\n" + ("LYRA OK" if not falhas else "PROBLEMAS:\n - " + "\n - ".join(falhas)))
sys.exit(1 if falhas else 0)
