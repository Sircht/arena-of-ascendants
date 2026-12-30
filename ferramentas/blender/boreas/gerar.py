"""BOREAS - gera assets/mag/3d/boreas.glb (malha, UV, textura, rig e clipes).
Uso: python ferramentas/blender/boreas/gerar.py [saida.glb] [--sem-clipes] [--espectral]
--espectral = skin Coveiro Espectral (peças e cores em coveiro.py), mesmo esqueleto e mesmos clipes.
Precisa de: pip install bpy numpy pillow (Python 3.13) ou rodar dentro do Blender 5."""
import json
import math
import os
import sys
import tempfile

import bpy  # noqa: I001
import bmesh
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import malha
import pintura

RAIZ = os.path.abspath(os.path.join(AQUI, "../../.."))
args = [a for a in sys.argv[1:] if not a.startswith("--")]
SAIDA = os.path.abspath(args[0]) if args else os.path.join(RAIZ, "assets/mag/3d", "boreas_espectral.glb" if "--espectral" in sys.argv else "boreas.glb")
ESPECTRAL = "--espectral" in sys.argv

bpy.ops.wm.read_factory_settings(use_empty=True)
cena = bpy.context.scene
cena.render.fps = 30
if ESPECTRAL:
    import coveiro
    pecas = coveiro.montar()
else:
    pecas = malha.montar()

# normais para fora, peca a peca
for p in pecas:
    bm = bmesh.new()
    vs = [bm.verts.new(q) for q in p.P]
    fs = []
    for i, f in enumerate(p.F):
        fs.append(bm.faces.new([vs[k] for k in f]))
    bm.faces.index_update()
    if "dentro" in p.extra or p.nome.endswith("_borda") or p.malha == "tecido":
        bm.normal_update()
        cen = np.array([0, 0, 0.0])
        s = 0.0
        for f in fs:
            c = f.calc_center_median()
            ref = Vector((c.x, c.y, 0))
            s += f.normal.dot(ref) * f.calc_area()
        if p.nome.endswith("_borda"):
            s = 1.0      # a borda usa material de duas faces
        if "dentro" in p.extra:
            s = -s
        if s < 0:
            p.F = [tuple(reversed(f)) for f in p.F]
            p.UV = [tuple(reversed(u)) for u in p.UV]
    else:
        antes = [f.normal.copy() for f in fs] if bm.normal_update() is None else []
        bmesh.ops.recalc_face_normals(bm, faces=fs)
        bm.normal_update()
        for i, f in enumerate(fs):
            if f.normal.dot(antes[i]) < 0:
                p.F[i], p.UV[i] = tuple(reversed(p.F[i])), tuple(reversed(p.UV[i]))
    bm.free()

# normal por vertice e oclusao (raios curtos contra o corpo inteiro)
nor, todosV, todosF, base = [], [], [], 0
for p in pecas:
    n = np.zeros_like(p.P)
    for f in p.F:
        q = p.P[list(f)]
        fn = np.cross(q[1] - q[0], q[2] - q[0]) + (np.cross(q[2] - q[0], q[3] - q[0]) if len(f) == 4 else 0)
        for k in f:
            n[k] += fn
    nor.append(n / np.maximum(1e-9, np.linalg.norm(n, axis=1, keepdims=True)))
    if p.malha != "cajado":
        todosV += [tuple(v) for v in p.P]
        todosF += [tuple(base + k for k in f) for f in p.F]
        base += len(p.P)
bvh = BVHTree.FromPolygons(todosV, todosF)
R = []
for i in range(40):
    z = 1 - (i + .5) / 40
    a = i * 2.399963
    R.append((math.sqrt(1 - z * z) * math.cos(a), math.sqrt(1 - z * z) * math.sin(a), z))
ao = []
for p, n in zip(pecas, nor):
    o = np.ones(len(p.P))
    if p.tinta not in ("pele", "cabelo") and p.malha != "cajado" and p.material == 0:
        for i, (q, m) in enumerate(zip(p.P, n)):
            if not m.any():
                continue
            t = Vector(m).to_track_quat("Z", "Y")
            org = Vector(q) + Vector(m) * .006
            s = tot = 0
            for r in R:
                h = bvh.ray_cast(org, t @ Vector(r), .20)
                tot += r[2]
                s += r[2] * (1 if h[0] is None else min(1, h[3] / .20) ** .7)
            o[i] = s / tot
    ao.append(o)

ilhas = pintura.empacotar(pecas)
os.makedirs(os.path.dirname(SAIDA), exist_ok=True)
TEX = os.path.join(tempfile.gettempdir(), "boreas_pintura.png") if "--rascunho" in sys.argv or ESPECTRAL else os.path.join(os.path.dirname(os.path.abspath(__file__)), "boreas_pintura.png")
im = pintura.pintar(pecas, ilhas, nor, ao, TEX)
TEXJ = os.path.join(tempfile.gettempdir(), "boreas_pintura.jpg")
im.save(TEXJ, quality=93, subsampling=0)
bimg = bpy.data.images.load(TEXJ)


def material(nome, emissao):
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = bimg
    nt.links.new(t.outputs[0], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = .85
    b.inputs["Metallic"].default_value = 0
    if emissao:
        b.inputs["Emission Color"].default_value = (.10, .80, .62, 1) if ESPECTRAL else (.10, .42, .85, 1)
        b.inputs["Emission Strength"].default_value = emissao
    m.use_backface_culling = nome != "Boreas_tecido"
    return m


MATS = {"Boreas_pintura": material("Boreas_pintura", 0), "Boreas_gelo": material("Boreas_gelo", .45), "Boreas_tecido": material("Boreas_tecido", 0)}

# ------------------------------------------------------------------ rig
arm = bpy.data.armatures.new("Boreas_rig")
rig = bpy.data.objects.new("Boreas_rig", arm)
cena.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")
OSSOS = malha.ossos_finais()
for n, h, t, pai in OSSOS:
    e = arm.edit_bones.new(n)
    e.head, e.tail, e.roll = Vector(h), Vector(t), 0
    if n.startswith(("coat", "cape")):
        # X local = tangente da saia: a mola do jogo gira em X e o tecido abre para fora
        d = (Vector(t) - Vector(h)).normalized()
        fora = Vector((h[0], h[1], 0)).normalized()
        e.align_roll(fora - d * fora.dot(d))
    if pai:
        e.parent = arm.edit_bones[pai]
bpy.ops.object.mode_set(mode="OBJECT")

obs = []
for grupo in ("corpo", "tecido", "cabelo", "cajado"):
    ps = [(i, p) for i, p in enumerate(pecas) if p.malha == grupo]
    P, F, UV, mi, chap, W, base = [], [], [], [], [], [], 0
    mats = (["Boreas_tecido"] if grupo == "tecido" else ["Boreas_pintura"]) + ["Boreas_gelo"]
    for i, p in ps:
        for v, w in zip(p.P, p.W):
            P.append(tuple(v))
            W.append(w)
        for f, u in zip(p.F, p.UV):
            F.append(tuple(base + k for k in f))
            UV += [pintura.uv_px(p, ilhas, q) for q in u]
            mi.append(p.material)
            chap.append(p.chapada)
        base += len(p.P)
    me = bpy.data.meshes.new("Boreas_" + grupo)
    me.from_pydata(P, [], F)
    ul = me.uv_layers.new(name="UVMap")
    for k, (x, y) in enumerate(UV):
        ul.data[k].uv = (x / pintura.TAM, 1 - y / pintura.TAM)
    for m in mats[:2 if 1 in mi else 1]:
        me.materials.append(MATS[m])
    for k, pol in enumerate(me.polygons):
        pol.material_index = mi[k]
        pol.use_smooth = not chap[k]
    ob = bpy.data.objects.new("Boreas_" + grupo, me)
    cena.collection.objects.link(ob)
    gs = {n: ob.vertex_groups.new(name=n) for n, *_ in OSSOS}
    for k, w in enumerate(W):
        for o, x in w.items():
            gs[o].add([k], x, "REPLACE")
    ob.modifiers.new("Armature", "ARMATURE").object = rig
    ob.parent = rig
    obs.append(ob)

tris = sum(len(q.vertices) - 2 for o in obs for q in o.data.polygons)
zs = [v.co.z for o in obs for v in o.data.vertices]
print("tris", tris, "z", round(min(zs), 3), round(max(zs), 3))

clipes = {}
if "--sem-clipes" not in sys.argv:
    import animacao
    clipes = animacao.gravar_todos(rig, obs)
else:      # so para olhar a malha: um clipe parado no repouso
    rig.animation_data_create()
    rig.animation_data.action = bpy.data.actions.new("idle")
    for fr in (0, 5):
        rig.pose.bones["hips"].keyframe_insert("location", frame=fr)
    clipes = {"idle": {}}

bpy.ops.object.select_all(action="DESELECT")
for o in [rig] + obs:
    o.select_set(True)
bpy.context.view_layer.objects.active = rig
bpy.ops.export_scene.gltf(filepath=SAIDA, export_format="GLB", use_selection=True, export_animations=bool(clipes),
                          export_animation_mode="ACTIONS", export_force_sampling=True, export_yup=True, export_skins=True,
                          export_def_bones=False, export_image_format="JPEG", export_jpeg_quality=93, export_optimize_animation_size=True)
rel = {"tris": tris, "altura_total_m": round(max(zs), 3), "z_min": round(min(zs), 4), "ossos": [n for n, *_ in OSSOS],
       "malhas": {o.name: sum(len(q.vertices) - 2 for q in o.data.polygons) for o in obs}, "materiais": list(MATS),
       "textura_px": pintura.TAM, "bytes_glb": os.path.getsize(SAIDA), "clipes": clipes}
if "--rascunho" not in sys.argv:
    json.dump(rel, open(os.path.join(os.path.dirname(SAIDA), "boreas_espectral_relatorio.json" if ESPECTRAL else "boreas_relatorio.json"), "w"), indent=1, ensure_ascii=False)
print("GLB", SAIDA, rel["bytes_glb"])
