"""Mede a pegada: distancia dos dedos da mao esquerda ate a barra da lua dourada, na pose fechada.

Uso, na raiz do repo: python ferramentas/nocthar/medir_pegada.py
Negativo quer dizer dedo dentro do metal. Ate 4 mm e contato de couro.
"""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
import numpy as np
import bpy
from mathutils.bvhtree import BVHTree
from mathutils import Vector

glb = Path(__file__).resolve().parents[2] / "assets/dk/3d/nocthar.glb"
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(glb))
rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
ob = max((o for o in bpy.data.objects if o.type == "MESH"), key=lambda o: len(o.data.vertices))
nomes = [g.name for g in ob.vertex_groups]
dono = [nomes[max(v.groups, key=lambda g: g.weight).group] if v.groups else "" for v in ob.data.vertices]
pior = 0
for act in bpy.data.actions:
    if act.name.startswith("die"):
        continue
    rig.animation_data.action = act
    if hasattr(rig.animation_data, "action_slot") and act.slots:
        rig.animation_data.action_slot = act.slots[0]
    f0, f1 = act.frame_range
    for f in np.linspace(f0, f1, 5):
        bpy.context.scene.frame_set(int(f))
        me = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
        co = [ob.matrix_world @ v.co for v in me.vertices]
        barra = [tuple(p.vertices) for p in me.polygons if all(dono[i] == "cetro" for i in p.vertices)]
        bvh = BVHTree.FromPolygons(co, barra)
        ds = []
        for i, n in enumerate(dono):
            if n.startswith(("dedo_", "polegar_", "hand.")) and n.endswith(".L"):
                q, no, _, d = bvh.find_nearest(co[i])
                ds.append((-d if (co[i] - q).dot(no) < 0 else d, n))
        fundo = min(ds)
        perto = {n: min(d for d, m in ds if m == n) for n in {m for _, m in ds}}
        pior = min(pior, fundo[0])
    print("%-14s mais fundo %+.1f mm (%s)  dedos: %s" % (act.name, fundo[0] * 1000, fundo[1],
          " ".join("%s %+.0f" % (n[5:-2], perto[n] * 1000) for n in sorted(perto) if n.startswith("dedo"))))
print("PIOR %+.1f mm" % (pior * 1000))
