"""Junta as peças num corpo só, empacota o UV e calcula a oclusão."""
import numpy as np
from modelo import OSSOS, montar

TAM = 2048
PRIOR = {"cranio": 1.5, "olho": 1.5, "sobr": 1.6, "nariz": 1.6, "barba": 1.4, "bigode": 1.5, "maca": 1.5, "testa": 1.5, "topete": 1.2, "selo_aro": 1.3, "globo": 1.15,
         "broche": 1.5, "artelho": 1.0, "bacia": .7, "pescoco": .5, "lombo": .6, "espadua": .7, "cubo_haste": .3, "selo_fundo": .8, "pulso": .8, "toga_cauda": 1.2}


def gerar():
    P = montar()
    G = {k: [] for k in ("V", "N", "uv", "tom", "chanfro", "peca", "faceta")}
    W, T, ilhas, base = [], [], [], 0
    for ip, p in enumerate(P):
        n = len(p.V)
        G["V"].append(p.V)
        G["N"].append(p.N)
        G["tom"].append(p.tom)
        G["chanfro"].append(p.chanfro)
        G["faceta"].append(p.faceta)
        G["peca"].append(np.full(n, ip))
        T.append(p.T + base)
        W += p.W
        pr = next((v for k, v in PRIOR.items() if p.nome.startswith(k)), 1.0)
        for c in np.unique(p.carta):
            s = np.where(p.carta == c)[0]
            q = p.UV[s] * pr
            ilhas.append((base + s, q - q.min(0), np.ptp(q, axis=0)))
        base += n
    for k in ("V", "N", "tom", "chanfro", "faceta", "peca"):
        G[k] = np.concatenate(G[k])
    G["T"] = np.concatenate(T)
    M = np.zeros((base, len(OSSOS)))
    for i, d in enumerate(W):
        t = sum(d.values())
        for b, w in d.items():
            M[i, OSSOS.index(b)] = w / t
    G["W"] = M
    G["pecas"] = P
    G["uv"], dens = empacotar(ilhas, base)
    print("%d peças, %d triângulos, %d vértices, %d ilhas de UV, %.0f px por metro" % (len(P), len(G["T"]), base, len(ilhas), dens))
    return G


def empacotar(ilhas, n, margem=4):
    """Prateleiras por altura; ilhas deitadas quando cabe melhor."""
    lo, hi = 50.0, 1500.0
    for _ in range(24):
        d = (lo + hi) / 2
        it = []
        for i, (_, _, s) in enumerate(ilhas):
            w, h = s * d
            it.append((min(w, h), max(w, h), i, h > w))
        it.sort(key=lambda t: -t[0])
        x = y = margem
        linha, ok, lug = 0, True, {}
        for h, w, i, g in it:
            if x + w + margem > TAM:
                x, y, linha = margem, y + linha + margem * 2, 0
            if w + 2 * margem > TAM or y + h + margem > TAM:
                ok = False
                break
            lug[i] = (x, y, g)
            x += w + margem * 2
            linha = max(linha, h)
        if ok:
            lo, bom = d, (d, lug)
        else:
            hi = d
    d, lug = bom
    UV = np.zeros((n, 2))
    for i, (idx, q, _) in enumerate(ilhas):
        x, y, g = lug[i]
        q = q * d
        UV[idx] = (q[:, ::-1] if g else q) + (x, y)
    return UV, d


def oclusao(G, tam=1024, amostras=48):
    """Oclusão por texel com o Cycles: sombra de contato entre as pedras."""
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True)
    me = bpy.data.meshes.new("ao")
    me.from_pydata([tuple(v) for v in G["V"]], [], G["T"].tolist())
    lay = me.uv_layers.new(name="uv")
    uv = G["uv"][G["T"].ravel()] / TAM
    lay.data.foreach_set("uv", np.c_[uv[:, 0], 1 - uv[:, 1]].ravel())
    ob = bpy.data.objects.new("ao", me)
    S = bpy.context.scene
    S.collection.objects.link(ob)
    im = bpy.data.images.new("ao", tam, tam, float_buffer=True)
    mt = bpy.data.materials.new("ao")
    mt.use_nodes = True
    no = mt.node_tree.nodes.new("ShaderNodeTexImage")
    no.image = im
    mt.node_tree.nodes.active = no
    me.materials.append(mt)
    w = bpy.data.worlds.new("w")
    S.world = w
    w.light_settings.distance = .45
    S.render.engine = "CYCLES"
    S.cycles.samples = amostras
    S.render.bake.margin = 6
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.bake(type="AO")
    a = np.array(im.pixels[:], np.float32).reshape(tam, tam, 4)[::-1, :, 0]
    return np.clip(a, 0, 1)
