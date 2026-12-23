"""Prova de que asas e halo não atravessam o corpo da Alpha.
Lê os GLBs prontos, põe o corpo em cada quadro de cada clipe e as asas em toda abertura e todo recuo possíveis
(não só o que cada ação usa) e procura triângulo cruzado (BVH do Blender) e a menor folga.
A capa e a túnica entram também balançadas até o limite da física do tecido.
O pino de ouro que crava nas costas fica fora da conta: ele encosta na pedra de propósito.
Uso: python ferramentas/atlas/medir_pecas.py [todos]     (sem "todos" mede um quadro sim, um não)
     python ferramentas/atlas/medir_pecas.py <pasta da prova_atlas.gd gravada com "poses">
Precisa de: numpy e bpy."""
import json
import os
import struct
import sys
import numpy as np
import bpy  # noqa: F401  (traz o mathutils)
from mathutils.bvhtree import BVHTree
RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
P3D = os.path.join(RAIZ, "assets/atlas/3d/")
CFG = json.load(open(os.path.join(RAIZ, "data/pecas_atlas.json"), encoding="utf-8"))
TECIDO = 16.0 * 1.25            # graus: limite da mola do tecido (herois_3d.json, tecido_fisica) com a sobra do golpe
PARTE = {"capeC_1": .38, "capeC_2": .34, "capeC_3": .28, "tunica_1": .17, "tunica_2": .15}


class Glb:
    def __init__(s, p):
        b = open(p, "rb").read()
        n = struct.unpack("<I", b[12:16])[0]
        s.j, s.b = json.loads(b[20:20 + n]), b[28 + n:]
        s.no = s.j["nodes"]
        s.pai = {c: i for i, x in enumerate(s.no) for c in x.get("children", [])}
        s.junta = s.j["skins"][0]["joints"]
        s.nomes = [s.no[i]["name"] for i in s.junta]
        s.ibm = s.ac(s.j["skins"][0]["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
        V, O, W, T, b = [], [], [], [], 0
        for m in s.j["meshes"]:
            for p in m["primitives"]:
                a = p["attributes"]
                v = s.ac(a["POSITION"])
                V.append(v)
                O.append(s.ac(a["JOINTS_0"]).astype(int))
                W.append(s.ac(a["WEIGHTS_0"]))
                T.append(s.ac(p["indices"]).reshape(-1, 3).astype(int) + b)
                b += len(v)
        s.V, s.O, s.W, s.T = (np.concatenate(x) for x in (V, O, W, T))
        s.H = np.c_[s.V, np.ones(len(s.V))]
        s.dono = np.array(s.nomes)[s.O[np.arange(len(s.O)), s.W.argmax(1)]]

    def ac(s, i):
        a = s.j["accessors"][i]
        v = s.j["bufferViews"][a["bufferView"]]
        k = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}[a["type"]]
        return np.frombuffer(s.b, {5126: "f4", 5125: "u4", 5123: "u2"}[a["componentType"]], a["count"] * k, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, k)

    def pele(s, G):
        M = np.stack([G[n] @ s.ibm[k] for k, n in enumerate(s.nomes)])
        return np.einsum("nk,nkij,nj->ni", s.W, M[s.O], s.H)[:, :3]


def mat(t, q):
    x, y, z, w = q
    m = np.eye(4)
    m[:3, :3] = [[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                 [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]
    m[:3, 3] = t
    return m


def giro(eixo, g):
    c, s = np.cos(np.radians(g)), np.sin(np.radians(g))
    m = np.eye(4)
    a, b = [(1, 2), (2, 0), (0, 1)][eixo]
    m[a, a], m[a, b], m[b, a], m[b, b] = c, -s, s, c
    return m


def cadeia(g, local):
    G = {}
    for i, n in zip(g.junta, g.nomes):
        p = g.no[g.pai[i]]["name"]
        G[n] = G[p] @ local[n] if p in G else local[n]
    return G


def quadros(g, anim):
    a = next(x for x in g.j["animations"] if x["name"] == anim)
    C = {(c["target"]["node"], c["target"]["path"]): g.ac(a["samplers"][c["sampler"]]["output"]) for c in a["channels"]}
    t = g.ac(a["samplers"][0]["input"])[:, 0]
    return t, [{n: mat(C[(i, "translation")][f], C[(i, "rotation")][f]) for i, n in zip(g.junta, g.nomes)} for f in range(len(t))]


def pose_asas(g, a, recuo):
    """Mesma conta de arena3d/pecas_atlas.gd (aplicar)."""
    c = CFG["asas"]
    f, ab, k = c["fechada"], c["aberta"], 1 - a
    d1, d2 = k * (f["braco1"] - ab["braco1"]), k * (f["braco2"] - ab["braco2"])
    L = {}
    for i, n in zip(g.junta, g.nomes):
        no = g.no[i]
        m = mat(no["translation"], no["rotation"])
        if n.startswith("asa_"):
            m = m @ giro(2, d1)
            m[:3, :3] = giro(1, c["batida_graus"] * recuo * (1 if n.endswith("dir") else -1))[:3, :3] @ m[:3, :3]
        elif n.startswith("asa2_"):
            m = m @ giro(2, d2 - d1)
        elif n.startswith("pena"):
            q = int(n[4:n.index("_")]) - 1
            m = m @ giro(2, k * (f["penas"][q] - ab["penas"][q]) - (d1 if g.no[g.pai[i]]["name"].startswith("asa_") else d2))
        L[n] = m
    return cadeia(g, L)


def lugar_do_halo(C, globo, h):
    """Mesma conta de arena3d/pecas_atlas.gd (_lugar_do_halo)."""
    u = lambda a: a / np.linalg.norm(a)
    c = (C @ np.array([0, h["acima_m"], h["frente_m"], 1]))[:3]
    cima, fora, folga = u(C[:3, 1]), u(c - globo), h["raio_globo_m"]
    c = globo + fora * max(folga, np.linalg.norm(c - globo))
    v = c - globo
    livre = lambda n: np.hypot(n @ v, np.linalg.norm(v - n * (n @ v)) - h["raio_m"]) >= folga
    n = cima
    if not livre(n):
        de, ate = 0.0, 1.0
        for _ in range(12):
            meio = (de + ate) / 2
            if livre(u(cima + (fora - cima) * meio)):
                ate = meio
            else:
                de = meio
        n = u(cima + (fora - cima) * ate)
    z = u(np.cross(u(C[:3, 0]), n))
    return np.stack([np.cross(n, z), n, z], 1), c


def arvore(V, T):
    return BVHTree.FromPolygons(V.tolist(), T.tolist())


def medir(passo=2):
    corpo, asas, halo = Glb(P3D + "atlas_alpha.glb"), Glb(P3D + "asas_alpha.glb"), Glb(P3D + "halo_alpha.glb")
    # pino: a barra do osso "asas" até sair da pedra (z > -0,55) não conta contra a pedra do tronco
    pino = (asas.dono == "asas") & (asas.V[:, 2] > -.55)
    solta = asas.T[~pino[asas.T].any(1)]
    so_pino = asas.T[pino[asas.T].any(1)]
    ch = CFG["halo"]
    # o halo gira e flutua: mede tudo que ele varre (quatro voltas, no baixo e no alto)
    H = [halo.V @ giro(1, v)[:3, :3].T + (0, s * ch["flutua_m"], 0) for v in np.arange(0, 45, 11.25) for s in (0, 1)]
    TH = np.concatenate([halo.T + i * len(halo.V) for i in range(len(H))])
    H = np.concatenate(H)
    poses = {}
    for a in (0, .25, .5, .75, 1):
        for r in (0, .5, 1):
            V = asas.pele(pose_asas(asas, a, r))
            poses[(a, r)] = (V, arvore(V, solta), arvore(V, so_pino), np.unique(V[np.unique(solta)].round(3), axis=0))
    pedra = corpo.dono[corpo.T[:, 0]]
    fora_tronco = corpo.T[(pedra != "torso")]
    saida, ruim = {}, 0
    print("%-17s %8s %-28s %8s %-14s %8s" % ("clipe", "asa", "(mais perto de, abertura/recuo)", "halo", "(de)", "chão"))
    for an in corpo.j["animations"]:
        nome = an["name"]
        if nome in ("walk", "attack"):
            continue                        # cópias de run e attack_dir
        ts, Q = quadros(corpo, nome)
        pa, ph, chao, cruz = (9, ""), (9, ""), 9, {}
        for f in range(0, len(Q), passo):
            some = 1.0
            if nome == "die":
                some = 1 - ts[f] / CFG["asas"]["some_na_morte_s"]
                if some <= .01:
                    break
            for balanco in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)) if f % (2 * passo) == 0 else ((0, 0),):
                L = dict(Q[f])
                for o, p in PARTE.items():
                    L[o] = L[o] @ giro(0, balanco[0] * p * TECIDO) @ giro(2, balanco[1] * p * TECIDO)
                G = cadeia(corpo, L)
                inv = np.linalg.inv(G["torso"])
                X = corpo.pele(G) @ inv[:3, :3].T + inv[:3, 3]
                b, bf = arvore(X, corpo.T), arvore(X, fora_tronco)
                Rh, ph0 = lugar_do_halo(inv @ G["cabeca"], (inv @ G["esfera"])[:3, 3], ch)
                Vh = H @ Rh.T + ph0
                bh = arvore(Vh, TH)
                for k, (V, bs, bp, u) in poses.items():
                    if nome == "die" and k not in ((0, 0), (0, .5), (.25, 0), (.25, .5)):
                        continue
                    for i, j in bs.overlap(b):
                        c = (str(asas.dono[solta[i][0]]), str(corpo.dono[corpo.T[j][0]]))
                        cruz.setdefault(c, []).append((round(float(ts[f]), 2), k, balanco))
                    for i, j in bp.overlap(bf):
                        c = ("pino", str(corpo.dono[fora_tronco[j][0]]))
                        cruz.setdefault(c, []).append((round(float(ts[f]), 2), k, balanco))
                    if balanco == (0, 0):
                        chao = min(chao, ((V @ G["torso"][:3, :3].T)[:, 1] + G["torso"][1, 3]).min())
                        if k[1] != .5:
                            for p in u[::3]:
                                q = b.find_nearest(p, pa[0])
                                if q[0] is not None and q[3] < pa[0]:
                                    pa = (q[3], "%s %s" % (corpo.dono[corpo.T[q[2]][0]], k))
                for i, j in bh.overlap(b):
                    cruz.setdefault(("halo", str(corpo.dono[corpo.T[j][0]])), []).append((round(float(ts[f]), 2), "", balanco))
                if balanco == (0, 0):
                    for p in Vh[::7]:
                        q = b.find_nearest(p, ph[0])
                        if q[0] is not None and q[3] < ph[0]:
                            ph = (q[3], str(corpo.dono[corpo.T[q[2]][0]]))
        print("%-17s %6.1f cm %-28s %5.1f cm %-14s %+.2f m" % (nome, pa[0] * 100, pa[1], ph[0] * 100, ph[1], chao))
        for c, v in sorted(cruz.items(), key=lambda t: -len(t[1])):
            ruim += 1
            print("      ATRAVESSA %s x %s em %d poses, ex. %s" % (*c, len(v), v[len(v) // 2]))
        saida[nome] = (pa, ph, chao, cruz)
    print("TUDO LIVRE: nenhum triângulo das peças cruza o corpo" if not ruim else "%d pares cruzando" % ruim)
    return ruim


def medir_gravado(pasta):
    """Confere as poses que apareceram na tela (prova_atlas.gd com o argumento "poses"): mistura entre clipes, peso e tecido de verdade."""
    corpo, asas, halo = Glb(P3D + "atlas_alpha.glb"), Glb(P3D + "asas_alpha.glb"), Glb(P3D + "halo_alpha.glb")
    pino = (asas.dono == "asas") & (asas.V[:, 2] > -.55)
    solta, so_pino = asas.T[~pino[asas.T].any(1)], asas.T[pino[asas.T].any(1)]
    fora_tronco = corpo.T[corpo.dono[corpo.T[:, 0]] != "torso"]
    M = lambda l: np.array(l + [0, 0, 0, 1]).reshape(4, 4)
    res, ruim = {}, 0
    for q in json.load(open(os.path.join(pasta, "poses.json"))):
        G = {n: M(m) for n, m in q["corpo"].items()}
        G = {n: G.get(n, G.get(n + "_2")) for n in corpo.nomes}
        A = {n: M(m) for n, m in q["asas"].items()}
        inv = np.linalg.inv(G["torso"])
        X = corpo.pele(G) @ inv[:3, :3].T + inv[:3, 3]
        b, V, h = arvore(X, corpo.T), asas.pele(A), M(q["halo"])
        H = halo.V @ h[:3, :3].T + h[:3, 3]
        n = len(arvore(V, solta).overlap(b)) + len(arvore(V, so_pino).overlap(arvore(X, fora_tronco))) + len(arvore(H, halo.T).overlap(b))
        r = res.setdefault(q["cena"], [0, 0, 9, 9])
        r[0] += 1
        r[1] += n > 0
        r[2] = min(r[2], min(b.find_nearest(p)[3] for p in V[np.unique(solta)][::9]))
        r[3] = min(r[3], min(b.find_nearest(p)[3] for p in H[::7]))
    for c, r in res.items():
        ruim += r[1]
        print("%-9s %3d quadros, %d com cruzamento, folga da asa %.1f cm, do halo %.1f cm" % (c, r[0], r[1], r[2] * 100, r[3] * 100))
    return ruim


if __name__ == "__main__":
    if len(sys.argv) > 1 and os.path.isdir(sys.argv[1]):
        sys.exit(1 if medir_gravado(sys.argv[1]) else 0)
    sys.exit(1 if medir(1 if "todos" in sys.argv else 2) else 0)
