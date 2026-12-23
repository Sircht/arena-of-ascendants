"""Junta as peças: normais por ângulo, UV empacotado (cada peça uma ilha), sombra de contato e bordas."""
import numpy as np

ANGULO_LISO = 46.0
TAM = 2048


def gerar(P, ossos, prior):
    """P = peças; prior = começo do nome -> quanta textura a mais a peça ganha."""
    cos = np.cos(np.radians(ANGULO_LISO))
    out = {k: [] for k in ("pos", "nor", "uv", "mat", "peca", "borda", "W")}
    IDX, base = [], 0
    for ip, p in enumerate(P):
        T, M = [], []
        for q, m in zip(p.F, p.M):
            for i in range(1, len(q) - 1):
                T.append((q[0], q[i], q[i + 1]))
                M.append(m)
        T, V = np.array(T), p.V
        solda = np.unique(np.round(V, 5), axis=0, return_inverse=True)[1].ravel()
        n = np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]])
        area = np.linalg.norm(n, axis=1)
        u, ok = n / np.maximum(area, 1e-12)[:, None], area > 1e-10
        viz = {}
        for ti, t in enumerate(T):
            for v in set(solda[t]):
                viz.setdefault(v, []).append(ti)
        cen, conv, conc = V[T].mean(1), np.zeros(solda.max() + 1), np.zeros(solda.max() + 1)
        for s, fs in viz.items():
            for a in range(len(fs)):
                for b in range(a + 1, len(fs)):
                    if ok[fs[a]] and ok[fs[b]]:
                        g = np.degrees(np.arccos(np.clip(u[fs[a]] @ u[fs[b]], -1, 1))) / 90
                        if (cen[fs[b]] - cen[fs[a]]) @ (u[fs[b]] - u[fs[a]]) > 0:
                            conv[s] = max(conv[s], g)
                        else:
                            conc[s] = max(conc[s], g)
        bord, mapa = conv - .7 * conc, {}
        for ti, t in enumerate(T):
            if not ok[ti]:
                continue
            tri = []
            for v in t:
                gs = tuple(f for f in viz[solda[v]] if ok[f] and u[f] @ u[ti] > cos)
                k = (v, gs, M[ti])
                if k not in mapa:
                    a = (u[list(gs)] * area[list(gs)][:, None]).sum(0)
                    mapa[k] = base + len(mapa)
                    out["pos"].append(V[v])
                    out["nor"].append(a / max(1e-12, np.linalg.norm(a)))
                    out["uv"].append((p.UV[v][0], p.UV[v][1], ip, p.C[v]))
                    out["mat"].append(M[ti])
                    out["peca"].append(ip)
                    out["borda"].append(bord[solda[v]])
                    out["W"].append(p.W[v])
                tri.append(mapa[k])
            IDX.append(tri)
        base += len(mapa)
    G = {k: (np.array(v) if k != "W" else v) for k, v in out.items()}
    G["idx"], G["nomes"] = np.array(IDX), np.array([p.nome for p in P])
    W, ordem = np.zeros((base, len(ossos))), {b: i for i, b in enumerate(ossos)}
    for i, d in enumerate(G["W"]):
        s = sum(d.values())
        for b, w in d.items():
            W[i, ordem[b]] = w / s
    G["W"] = W
    fonte = {i: next((j for j, q in enumerate(P) if q is getattr(p, "espelho_de", None)), i) for i, p in enumerate(P)}
    G["copia"] = np.array([fonte[i] != i for i in range(len(P))])
    empacotar(G, fonte, prior)
    return G


def empacotar(G, fonte, prior, margem=5):
    """Prateleiras: cada peça é uma ilha com a forma dela; espelhadas dividem a mesma ilha."""
    uv, ilhas = G["uv"], {}
    for i in range(len(fonte)):
        for c in np.unique(uv[uv[:, 2] == i][:, 3]):
            sel = (uv[:, 2] == i) & (uv[:, 3] == c)
            mn, mx = uv[sel, :2].min(0), uv[sel, :2].max(0)
            e = ilhas.setdefault((fonte[i], int(c)), [[], mn, mx])
            e[0].append(sel)
            e[1], e[2] = np.minimum(e[1], mn), np.maximum(e[2], mx)
    pr = lambda i: next((v for a, v in prior.items() if G["nomes"][i].startswith(a)), 1.0)
    lo, hi, bom = 50.0, 3000.0, None
    for _ in range(26):
        dens = (lo + hi) / 2
        itens = []
        for k, (_, mn, mx) in ilhas.items():
            w, h = (mx - mn) * dens * pr(k[0])
            itens.append((min(w, h), max(w, h), k, h > w))
        itens.sort(key=lambda t: -t[0])
        x, y, linha, ok, lug = margem, margem, 0, True, {}
        for h, w, k, g in itens:
            if x + w + margem > TAM:
                x, y, linha = margem, y + linha + margem * 2, 0
            if w + 2 * margem > TAM or y + h + margem > TAM:
                ok = False
                break
            lug[k] = (x, y, g)
            x, linha = x + w + margem * 2, max(linha, h)
        if ok:
            lo, bom = dens, (dens, lug)
        else:
            hi = dens
    dens, lug = bom
    UV = np.zeros((len(uv), 2))
    for k, (sels, mn, mx) in ilhas.items():
        x, y, g = lug[k]
        for sel in sels:
            q = (uv[sel, :2] - mn) * dens * pr(k[0])
            UV[sel] = (q[:, ::-1] if g else q) + (x, y)
    G["uvpx"] = UV
    print("UV: %d ilhas, %.0f px por metro" % (len(ilhas), dens))


def oclusao(G, soltas=(), fora=(), amostras=40, dist=.32):
    """Sombra de contato por vértice. soltas = panos que escurecem menos o corpo; fora = peças que não contam (arma)."""
    import bpy  # noqa: F401  (traz o mathutils completo)
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    rng = np.random.default_rng(7)
    D = rng.normal(size=(amostras, 3))
    D /= np.linalg.norm(D, axis=1)[:, None]
    nomes = G["nomes"][G["peca"][G["idx"][:, 0]]].astype(str)
    tira = np.array([n.startswith(tuple(fora)) if fora else False for n in nomes])
    leve = np.array([n.startswith(tuple(soltas)) if soltas else False for n in nomes])
    ao = np.ones(len(G["pos"]))
    grupos = [(BVHTree.FromPolygons([Vector(v) for v in G["pos"]], G["idx"][sel].tolist()), leve[sel], np.unique(G["idx"][sel])) for sel in (~tira, tira) if sel.any()]
    for bvh, lv, vs in grupos:
        for i in vs:
            p, n = G["pos"][i], G["nor"][i]
            o, d = Vector(p + n * .004), D * np.sign(D @ n)[:, None]
            c = d @ n
            tot = oc = 0
            for k in np.where(c > .1)[0]:
                tot += c[k]
                h = bvh.ray_cast(o, Vector(d[k]), dist)
                if h[0] is not None:
                    oc += c[k] * (1 - .6 * h[3] / dist) * (.35 if lv[h[2]] else 1)
            ao[i] = 1 - min(1, oc / max(tot, 1e-6) + max(0, -n[1]) * max(0, 1 - p[1] / .4) * .4)
    G["ao"] = ao
