"""Junta as peças do Valeron: normais por ângulo, UV empacotado, oclusão e quinas vivas."""
import numpy as np
from modelo import montar, OSSOS

ANGULO_LISO = 50.0
# prioridade de textura por peça (1 = normal)
PRIOR = {"capa": .62, "cranio": 1.9, "nariz": 1.6, "olho": 2.2, "iris": 2.6, "sobrancelha": 1.4, "broche": 1.8, "fivela": 1.8, "lamina": 1.25, "roseta": 1.7,
         "tabardo": 1.25, "peitoral": 1.35, "leao": 1.6, "leao_juba": 1.1, "miolo": .15, "forro": .4, "pelo": .75, "mecha": .85, "calota": .6, "lame_forro": .35, "gola_forro": .5, "ombreira_forro": .35, "ombreira_leao_forro": .35}


def prior(nome):
    k = max((a for a in PRIOR if nome.startswith(a)), key=len, default=None)
    return PRIOR[k] if k else 1.0


def gerar():
    P = montar()
    cos = np.cos(np.radians(ANGULO_LISO))
    out = {k: [] for k in ("pos", "nor", "uv", "mat", "peca", "borda", "W")}
    IDX, base = [], 0
    for ip, p in enumerate(P):
        V = p.V[0]
        T, mt = [], []
        for q, m in zip(p.F, p.M):
            for i in range(1, len(q) - 1):
                T.append((q[0], q[i], q[i + 1]))
                mt.append(m)
        T = np.array(T)
        solda = np.unique(np.round(V, 5), axis=0, return_inverse=True)[1].ravel()
        n = np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]])
        area = np.linalg.norm(n, axis=1)
        u = n / np.maximum(area, 1e-12)[:, None]
        ok = area > 1e-10
        viz = {}
        for ti, t in enumerate(T):
            if ok[ti]:
                for v in t:
                    viz.setdefault(solda[v], []).append(ti)
        cen = V[T].mean(1)
        bord = np.zeros(solda.max() + 1)
        for s, fs in viz.items():
            conv = conc = 0.0
            for a in range(len(fs)):
                for b in range(a + 1, len(fs)):
                    ang = np.degrees(np.arccos(np.clip(u[fs[a]] @ u[fs[b]], -1, 1))) / 90
                    if (cen[fs[b]] - cen[fs[a]]) @ (u[fs[b]] - u[fs[a]]) > 0:
                        conv = max(conv, ang)
                    else:
                        conc = max(conc, ang)
            bord[s] = conv - .7 * conc
        mapa = {}
        for ti, t in enumerate(T):
            if not ok[ti]:
                continue
            tri = []
            # face de quina entre duas ilhas de UV (beira da capa): usa a cor da ilha do primeiro vértice
            ch = p.C[t[0]]
            mesma = [w for w in t if p.C[w] == ch]
            for v in t:
                vu = v if p.C[v] == ch else min(mesma, key=lambda w: np.linalg.norm(V[w] - V[v]))
                gs = tuple(f for f in viz[solda[v]] if u[f] @ u[ti] > cos)
                k = (v, gs, mt[ti], vu)
                if k not in mapa:
                    a = (u[list(gs)] * area[list(gs)][:, None]).sum(0)
                    mapa[k] = base + len(mapa)
                    out["pos"].append(V[v])
                    out["nor"].append(a / max(1e-12, np.linalg.norm(a)))
                    out["uv"].append((p.UV[vu][0], p.UV[vu][1], ip, ch))
                    out["mat"].append(mt[ti])
                    out["peca"].append(ip)
                    out["borda"].append(bord[solda[v]])
                    out["W"].append(p.W[v])
                tri.append(mapa[k])
            IDX.append(tri)
        base += len(mapa)
    G = {k: (np.array(v) if k != "W" else v) for k, v in out.items()}
    G["idx"], G["pecas"] = np.array(IDX), P
    W = np.zeros((base, len(OSSOS)))
    for i, d in enumerate(G["W"]):
        s = sum(d.values())
        for b, w in d.items():
            W[i, OSSOS.index(b)] = w / s
    G["W"] = W
    empacotar(G)
    return G


def empacotar(G, tam=2048, margem=5):
    """Cada peça vira uma ilha que segue a forma dela; espelhadas dividem a mesma ilha."""
    uv, P = G["uv"], G["pecas"]
    fonte = {}
    for i, p in enumerate(P):
        o = getattr(p, "espelho_de", None)
        fonte[i] = next(j for j, q in enumerate(P) if q is o) if o is not None else i
    ilhas = {}
    for i in range(len(P)):
        for c in np.unique(uv[uv[:, 2] == i][:, 3]):
            sel = np.where((uv[:, 2] == i) & (uv[:, 3] == c))[0]
            k = (fonte[i], int(c))
            mn, mx = uv[sel, :2].min(0), uv[sel, :2].max(0)
            if k in ilhas:
                ilhas[k] = [ilhas[k][0] + [sel], np.minimum(ilhas[k][1], mn), np.maximum(ilhas[k][2], mx)]
            else:
                ilhas[k] = [[sel], mn, mx]
    lo, hi = 50.0, 1500.0
    for _ in range(26):
        dens = (lo + hi) / 2
        itens = []
        for k, (_s, mn, mx) in ilhas.items():
            w, h = (mx - mn) * dens * prior(P[k[0]].nome)
            itens.append((min(w, h), max(w, h), k, h > w))
        itens.sort(key=lambda t: -t[0])
        x, y, linha, ok, lug = margem, margem, 0, True, {}
        for h, w, k, g in itens:
            if x + w + margem > tam:
                x, y, linha = margem, y + linha + margem * 2, 0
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
            q = (uv[sel, :2] - mn) * dens * prior(P[k[0]].nome)
            UV[sel] = (q[:, ::-1] if g else q) + (x, y)
    G["uvpx"] = UV
    print("UV: %d ilhas, %.0f px por metro" % (len(ilhas), dens))


def oclusao(G, amostras=40, dist=.45):
    """Sombra de contato por vértice (BVH do Blender), para a pintura."""
    import bpy  # noqa: F401  (traz o mathutils)
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    D = np.random.default_rng(7).normal(size=(amostras, 3))
    D /= np.linalg.norm(D, axis=1)[:, None]
    V, N = G["pos"], G["nor"]
    bvh = BVHTree.FromPolygons([Vector(v) for v in V], G["idx"].tolist())
    ao = np.ones(len(V))
    memo = {}
    for i in range(len(V)):
        k = tuple(np.round(np.concatenate([V[i], N[i]]), 3))
        if k not in memo:
            c = D @ N[i]
            tot = oc = 0.0
            o = Vector(V[i] + N[i] * .006)
            for j in range(amostras):
                s = 1 if c[j] > 0 else -1
                cj = abs(c[j])
                if cj < .1:
                    continue
                tot += cj
                h = bvh.ray_cast(o, Vector(D[j] * s), dist)
                if h[0] is not None:
                    oc += cj * (1 - .6 * h[3] / dist)
            memo[k] = 1 - min(1, oc / max(tot, 1e-6) + max(0, -N[i][1]) * max(0, 1 - V[i][1] / .5) * .4)
        ao[i] = memo[k]
    G["ao"] = ao
