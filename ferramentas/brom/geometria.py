"""Junta as peças: normais por ângulo, morphs do Colosso, UV empacotado, AO e bordas."""
import numpy as np
from modelo import montar, J, OSSOS

GRUPOS = ["corpo", "bracos", "crista"]          # morphs: colosso_corpo, colosso_bracos, colosso_crista
ANGULO_LISO = 48.0


def tris(F):
    return [(q[0], q[i], q[i + 1]) for q in F for i in range(1, len(q) - 1)]


def normais(V, T, solda, grupos_ref=None):
    """Normal por canto, suavizada só entre faces com ângulo menor que ANGULO_LISO."""
    n = np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]])
    area = np.linalg.norm(n, axis=1)
    u = n / np.maximum(area, 1e-12)[:, None]
    viz = {}
    for ti, t in enumerate(T):
        for v in t:
            viz.setdefault(solda[v], []).append(ti)
    return u, area, viz


def gerar():
    P = montar()
    cos = np.cos(np.radians(ANGULO_LISO))
    out = {k: [] for k in ("pos0", "pos1", "n0", "n1", "uv", "mat", "grupo", "peca", "borda", "W")}
    IDX, base = [], 0
    cartas = []
    for ip, p in enumerate(P):
        V0, V1 = p.V
        T, M = [], []
        for q, m in zip(p.F, p.M):
            for i in range(1, len(q) - 1):
                T.append((q[0], q[i], q[i + 1]))
                M.append(m)
        T = np.array(T)
        ref = V0 if np.ptp(V0, axis=0).max() > .05 else V1
        solda = np.unique(np.round(ref, 5), axis=0, return_inverse=True)[1].ravel()
        u, area, viz = normais(ref, T, solda)
        ok = area > 1e-9
        u1 = np.cross(V1[T[:, 1]] - V1[T[:, 0]], V1[T[:, 2]] - V1[T[:, 0]])
        n0f = np.cross(V0[T[:, 1]] - V0[T[:, 0]], V0[T[:, 2]] - V0[T[:, 0]])
        # convexidade por vértice: arestas vivas ganham brilho pintado
        cen = ref[T].mean(1)
        conv = np.zeros(solda.max() + 1)
        cnt = np.zeros(solda.max() + 1)
        for s, fs in viz.items():
            for a in range(len(fs)):
                for b in range(a + 1, len(fs)):
                    if not (ok[fs[a]] and ok[fs[b]]):
                        continue
                    c = np.clip(u[fs[a]] @ u[fs[b]], -1, 1)
                    sg = np.sign((cen[fs[b]] - cen[fs[a]]) @ (u[fs[b]] - u[fs[a]]))
                    conv[s] = max(conv[s], sg * np.degrees(np.arccos(c)) / 90) if sg > 0 else conv[s]
                    if sg < 0:
                        cnt[s] = max(cnt[s], np.degrees(np.arccos(c)) / 90)
        bord = conv - .7 * cnt
        mapa = {}
        for ti, t in enumerate(T):
            if not ok[ti]:
                continue
            tri = []
            for v in t:
                gs = tuple(sorted(f for f in viz[solda[v]] if ok[f] and u[f] @ u[ti] > cos))
                k = (v, gs, M[ti])
                if k not in mapa:
                    a = u[list(gs)] * area[list(gs)][:, None]
                    m0 = n0f[list(gs)].sum(0)
                    m1 = u1[list(gs)].sum(0)
                    m0 = m0 if np.linalg.norm(m0) > 1e-9 else a.sum(0)
                    mapa[k] = base + len(mapa)
                    out["pos0"].append(V0[v])
                    out["pos1"].append(V1[v])
                    out["n0"].append(m0 / max(1e-12, np.linalg.norm(m0)))
                    out["n1"].append(m1 / max(1e-12, np.linalg.norm(m1)))
                    out["uv"].append((p.UV[v][0], p.UV[v][1], ip, p.C[v]))
                    out["mat"].append(M[ti])
                    out["grupo"].append(GRUPOS.index(p.grupo))
                    out["peca"].append(ip)
                    out["borda"].append(bord[solda[v]])
                    out["W"].append(p.W[v])
                tri.append(mapa[k])
            IDX.append(tri)
        base += len(mapa)
    G = {k: (np.array(v) if k not in ("W", "mat") else v) for k, v in out.items()}
    G["mat"] = np.array(G["mat"])
    G["idx"] = np.array(IDX)
    G["pecas"] = P
    empacotar(G)
    # pesos em matriz e morph: posição do Colosso trazida para o esqueleto do Brom
    W = np.zeros((base, len(OSSOS)))
    for i, d in enumerate(G["W"]):
        s = sum(d.values())
        for b, w in d.items():
            W[i, OSSOS.index(b)] = w / s
    dj = np.array([J[1][b] - J[0][b] for b in OSSOS])
    G["W"] = W
    G["alvo"] = G["pos1"] - W @ dj
    return G


def empacotar(G, tam=2048, margem=5):
    """Prateleiras: cada peça vira uma ilha que segue a forma dela; espelhadas dividem a ilha."""
    uv = G["uv"]
    P = G["pecas"]
    fonte = {}
    for i, p in enumerate(P):
        o = getattr(p, "espelho_de", None)
        fonte[i] = next(j for j, q in enumerate(P) if q is o) if o is not None else i
    ilhas = {}
    for i in range(len(P)):
        for c in np.unique(uv[uv[:, 2] == i][:, 3]):
            sel = (uv[:, 2] == i) & (uv[:, 3] == c)
            k = (fonte[i], int(c))
            mn, mx = uv[sel, :2].min(0), uv[sel, :2].max(0)
            if k in ilhas:
                ilhas[k][0].append(sel)
                ilhas[k][1] = np.minimum(ilhas[k][1], mn)
                ilhas[k][2] = np.maximum(ilhas[k][2], mx)
            else:
                ilhas[k] = [[sel], mn, mx]
    PRIOR = {"martelo": 1.0, "ombreira": 1.15, "cranio": 1.9, "nariz": 1.6, "ponte": 1.6, "olho": 2, "iris": 2, "fivela": 1.7, "elmo": 1.35, "losango": 1.3, "crista": .5, "rocha": .4, "no_mao": .5, "ponta_": .35, "miolo": .15}

    def pr(nome, i):
        e = next((v for a, v in PRIOR.items() if nome.startswith(a)), 1.0)
        V = P[i].V[0]
        if np.ptp(V, axis=0).max() < .05:   # peça só do Colosso: ilha medida na forma grande
            e *= np.ptp(P[i].V[1], axis=0).max() / max(1e-6, np.ptp(P[i].UV, axis=0).max())
        return e
    lo, hi = 50.0, 1500.0
    for _ in range(26):
        dens = (lo + hi) / 2
        itens = []
        for k, (sel, mn, mx) in ilhas.items():
            w, h = (mx - mn) * dens * pr(P[k[0]].nome, k[0])
            gira = h > w
            itens.append((min(w, h), max(w, h), k, gira))
        itens.sort(key=lambda t: -t[0])
        x, y, linha, ok, lug = margem, margem, 0, True, {}
        for h, w, k, g in itens:
            if x + w + margem > tam:
                x = margem
                y += linha + margem * 2
                linha = 0
            if w + 2 * margem > tam or y + h + margem > tam:
                ok = False
                break
            lug[k] = (x, y, g)
            x += w + margem * 2
            linha = max(linha, h)
        if ok:
            lo, bom = dens, (dens, lug)
        else:
            hi = dens
    dens, lug = bom
    UV = np.zeros((len(uv), 2))
    for k, (sels, mn, mx) in ilhas.items():
        x, y, g = lug[k]
        for sel in sels:
            q = (uv[sel, :2] - mn) * dens * pr(P[k[0]].nome, k[0])
            if g:
                q = q[:, ::-1]
            UV[sel] = q + (x, y)
    G["uvpx"] = UV
    G["dens"] = dens
    print("UV: %d ilhas, %.0f px por metro" % (len(ilhas), dens))


def oclusao(G, amostras=48, dist=.55):
    """AO por vértice nas duas formas com BVH do Blender; fica o do Brom, peças do Colosso usam o dele."""
    import bpy  # traz o mathutils
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    rng = np.random.default_rng(7)
    D = rng.normal(size=(amostras, 3))
    D /= np.linalg.norm(D, axis=1)[:, None]
    res = []
    for f in range(2):
        V = G["pos%d" % f]
        idx = G["idx"]
        if f == 0:
            idx = idx[G["grupo"][idx[:, 0]] != 2]
        bvh = BVHTree.FromPolygons([Vector(v) for v in V], idx.tolist())
        ao = np.ones(len(V))
        quem = range(len(V)) if f == 0 else np.where(G["grupo"] == 2)[0]
        for i in quem:
            n = G["n%d" % f][i]
            o = Vector(V[i] + n * .006)
            d = D * np.sign(D @ n)[:, None]
            c = d @ n
            tot = oc = 0
            for k in range(amostras):
                if c[k] < .1:
                    continue
                tot += c[k]
                h = bvh.ray_cast(o, Vector(d[k]), dist * (1 + f * .5))
                if h[0] is not None:
                    oc += c[k] * (1 - .6 * h[3] / dist)
            chao = max(0, -n[1]) * max(0, 1 - V[i][1] / .5) * .5
            ao[i] = 1 - min(1, oc / max(tot, 1e-6) + chao)
        res.append(ao)
    G["ao"] = np.where(G["grupo"] == 2, res[1], res[0])
    return G["ao"]
