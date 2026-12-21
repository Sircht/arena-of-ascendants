"""Gera assets/arc/3d/lyra.glb do zero: malha, UV, pintura, rig, pesos e animações.

    python -m venv .venv && .venv/bin/pip install bpy==5.3.1 pillow numpy
    .venv/bin/python ferramentas/blender/lyra/gerar_lyra.py          (na raiz do projeto)
    blender -b -P ferramentas/blender/lyra/gerar_lyra.py             (Blender 5.x instalado)

Opções depois de "--" (ou direto no python): --saida PASTA  --sem-anim  --tex 2048  --mantem-pintura  --blend ARQ
"""
import json
import os
import shutil
import sys
import tempfile
from collections import Counter, defaultdict

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import bpy
import bmesh
import numpy as np
from mathutils import Matrix, Vector
import esqueleto as es
import modelo
import pintura
from malha import Malha

arg = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
opt = lambda n, d: arg[arg.index(n) + 1] if n in arg else d
RAIZ = os.path.abspath(os.path.join(AQUI, "..", "..", ".."))
SAIDA = os.path.abspath(opt("--saida", os.path.join(RAIZ, "assets/arc/3d")))
TEX = int(opt("--tex", "2048"))


# peças moles: normal contínua até na borda, para o contorno do jogo fechar sem falhas
MACIAS = {"pena", "folha", "flor", "cabelo", "cabelo_topo", "fita", "rosto", "aba", "aba_frente", "painel", "painel_costas",
          "petala_clara", "petala_lima", "petala_verde", "faixa", "dedo", "luva", "braco", "perna"}


def limpar():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def criar_rig():
    arm = bpy.data.armatures.new("LyraRig")
    ob = bpy.data.objects.new("LyraRig", arm)
    bpy.context.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.mode_set(mode="EDIT")
    for n, pai, a, b, z in es.OSSOS:
        e = arm.edit_bones.new(n)
        e.head, e.tail = a, b
        e.align_roll(Vector(z))
        if pai:
            e.parent = arm.edit_bones[pai]
    bpy.ops.object.mode_set(mode="OBJECT")
    return ob


def criar_malha(nome, funcs, mats):
    m = Malha()
    for f in funcs:
        f(m)
    me = bpy.data.meshes.new(nome)
    me.from_pydata([tuple(es.esticar_ponto(v, w)) for v, w in zip(m.V, m.W)], [], m.F)
    # normais para fora, peça por peça
    bm = bmesh.new()
    bm.from_mesh(me)
    bm.faces.ensure_lookup_table()
    grupos = defaultdict(list)
    for f, c in zip(bm.faces, m.comp):
        grupos[c].append(f)
    antes = [tuple(v.index for v in f.verts) for f in bm.faces]
    for g in grupos.values():
        bmesh.ops.recalc_face_normals(bm, faces=g)
    bm.normal_update()
    camada = bm.loops.layers.uv.new("UVMap")
    st = bm.loops.layers.uv.new("ST")
    for f, uv, s, d in zip(bm.faces, m.UV, m.ST, m.dens):
        por_vert = {v: (u, q) for v, u, q in zip(m.F[f.index], uv, s)}
        for l in f.loops:
            u, q = por_vert[l.vert.index]
            l[camada].uv = (u[0] * d, u[1] * d)
            l[st].uv = q
        f.smooth = True
    for e in bm.edges:
        if len(e.link_faces) == 2:
            a = np.degrees(e.calc_face_angle(0))
            macio = all(m.parte[f.index] in MACIAS for f in e.link_faces)
            e.smooth = macio or not (34 < a < 112)
    bm.to_mesh(me)
    bm.free()
    usados = [x for x in mats if x in {pintura.PALETA[k][0] for k in m.chave}]
    for x in usados:
        me.materials.append(mats[x])
    me.polygons.foreach_set("material_index", [usados.index(pintura.PALETA[k][0]) for k in m.chave])
    ob = bpy.data.objects.new(nome, me)
    bpy.context.collection.objects.link(ob)
    for n in {k for w in m.W for k in w}:
        ob.vertex_groups.new(name=n)
    for i, w in enumerate(m.W):
        w = dict(sorted(((k, v) for k, v in w.items() if v > .004), key=lambda q: -q[1])[:4])
        s = sum(w.values())
        for k, v in w.items():
            ob.vertex_groups[k].add([i], v / s, "REPLACE")
    return ob, m


def empacotar(obs):
    for o in bpy.context.scene.objects:
        o.select_set(o in obs)
    bpy.context.view_layer.objects.active = obs[0]
    for o in obs:
        o.data.uv_layers.active = o.data.uv_layers["UVMap"]
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(rotate=True, rotate_method="CARDINAL", scale=True, margin_method="FRACTION",
                            margin=5 / 2048, shape_method="CONCAVE")
    bpy.ops.object.mode_set(mode="OBJECT")


def assar_ao(obs, S=1024):
    """Oclusão só para escolher sombra pintada; não vai para o GLB."""
    img = bpy.data.images.new("ao", S, S, float_buffer=True)
    img.colorspace_settings.name = "Non-Color"
    mat = bpy.data.materials.new("ao")
    mat.use_nodes = True
    no = mat.node_tree.nodes.new("ShaderNodeTexImage")
    no.image = img
    mat.node_tree.nodes.active = no
    guarda = {}
    for o in obs:
        guarda[o] = list(o.data.materials)
        for i in range(len(o.data.materials)):
            o.data.materials[i] = mat
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 48
    sc.cycles.seed = 7
    if sc.world is None:
        sc.world = bpy.data.worlds.new("w")
    sc.world.light_settings.distance = .16
    bpy.ops.object.bake(type="AO", margin=4, use_clear=True)
    px = np.array(img.pixels[:], np.float32).reshape(S, S, 4)[..., 0]
    for o, ms in guarda.items():
        for i, x in enumerate(ms):
            o.data.materials[i] = x
    bpy.data.materials.remove(mat)
    k = TEX // S
    px = np.kron(px, np.ones((k, k)))
    for eixo in (0, 1):                                  # borra de leve: mancha de pincel, não grão
        px = sum(np.roll(px, d, eixo) for d in range(-3, 4)) / 7
    return px


def triangulos(obs):
    saida = []
    for ob, m in obs:
        me = ob.data
        me.calc_loop_triangles()
        uv = np.array([l.uv for l in me.uv_layers["UVMap"].data])
        st = np.array([l.uv for l in me.uv_layers["ST"].data])
        co = np.array([np.asarray(v, float) for v in m.V])     # a pintura usa a proporção original do desenho
        nl = np.array([c.vector for c in me.corner_normals])
        lv = np.array([l.vertex_index for l in me.loops])
        # quinas: convexa recebe luz, côncava recebe sombra
        fn = np.array([p.normal for p in me.polygons])
        fc = np.array([p.center for p in me.polygons])
        por = defaultdict(list)
        for p in me.polygons:
            for k in p.edge_keys:
                por[k].append(p.index)
        tipo = {}
        for k, fs in por.items():
            if len(fs) != 2:
                continue
            a, b = fs
            ang = np.degrees(np.arccos(np.clip(fn[a] @ fn[b], -1, 1)))
            conv = (fc[b] - fc[a]) @ fn[a] < 0
            if ang > (24 if conv else 34):
                tipo[k] = 1 if conv else -1
        for t in me.loop_triangles:
            L = list(t.loops)
            vs = [lv[i] for i in L]
            bordas = [(i, j, tipo[k]) for i, j in ((0, 1), (1, 2), (2, 0))
                      if (k := (min(vs[i], vs[j]), max(vs[i], vs[j]))) in tipo]
            f = t.polygon_index
            saida.append((uv[L], st[L], co[vs], nl[L], m.chave[f], m.parte[f], bordas))
    return saida


def main():
    limpar()
    mats = {}
    for nome in dict.fromkeys(v[0] for v in pintura.PALETA.values()):
        mats[nome] = bpy.data.materials.new(nome)
        mats[nome].use_nodes = True
    obs = [criar_malha(n, f, mats) for n, f in modelo.PARTES.items()]
    so = [o for o, _ in obs]
    empacotar(so)
    os.makedirs(SAIDA, exist_ok=True)
    from PIL import Image
    png = os.path.join(SAIDA, "pintura_lyra.png")
    if "--mantem-pintura" not in arg:                    # use para regerar o GLB sem perder retoque feito à mão no PNG
        img, mask = pintura.rasterizar(TEX, triangulos(obs), assar_ao(so))
        img = pintura.dilatar(img, mask, 6)
        Image.fromarray((img[::-1] * 255 + .5).astype("uint8")).quantize(256, dither=0).convert("RGB").save(png, optimize=True)
    # o Godot extrai a textura do GLB com este nome e NÃO troca a antiga: grava junto, sempre igual
    shutil.copyfile(png, os.path.join(SAIDA, "lyra_pintura_lyra.png"))
    tex = bpy.data.images.load(png)
    tex.name = "pintura_lyra"
    for nome, mat in mats.items():
        nt = mat.node_tree
        bs = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
        no = nt.nodes.new("ShaderNodeTexImage")
        no.image = tex
        nt.links.new(no.outputs[0], bs.inputs["Base Color"])
        bs.inputs["Roughness"].default_value = .8
        bs.inputs["Metallic"].default_value = 0
        if nome == "Lyra gema":                          # acento focal: só a gema brilha
            nt.links.new(no.outputs[0], bs.inputs["Emission Color"])
            bs.inputs["Emission Strength"].default_value = .45
    es.esticar()
    rig = criar_rig()
    for o in so:
        o.data.uv_layers.remove(o.data.uv_layers["ST"])
        o.parent = rig
        md = o.modifiers.new("Armature", "ARMATURE")
        md.object = rig
    if "--sem-anim" not in arg:
        import animacao
        animacao.criar(rig)
    else:                                                # só a pose T, para conferir a malha depressa
        rig.animation_data_create().action = bpy.data.actions.new("idle")
        for q in (0, 30):
            rig.pose.bones["hips"].keyframe_insert("location", frame=q)
    if "--blend" in arg:
        bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(opt("--blend", "lyra.blend")))
    glb = os.path.join(SAIDA, "lyra.glb")
    bpy.ops.export_scene.gltf(filepath=glb, export_format="GLB", export_yup=True, export_apply=False,
                              export_animations=True, export_animation_mode="ACTIONS", export_force_sampling=True,
                              export_optimize_animation_size=True, export_anim_single_armature=True, export_def_bones=False,
                              export_image_format="AUTO", export_tangents=False, export_attributes=False, export_reset_pose_bones=True)
    tris = {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in so}
    area = sum(abs((t[0][1][0] - t[0][0][0]) * (t[0][2][1] - t[0][0][1]) - (t[0][1][1] - t[0][0][1]) * (t[0][2][0] - t[0][0][0])) / 2 for t in triangulos_uv(so))
    rel = {"tris": sum(tris.values()), "tris_por_malha": tris, "vertices": sum(len(o.data.vertices) for o in so),
           "altura_corpo_geo_m": round(es.zmap(float(modelo.C_CAP[2] + modelo.R_CAP[2])), 3),
           "materiais": [m for m in mats], "ossos": len(es.OSSOS), "textura": f"{TEX}x{TEX}", "uso_uv_pct": round(area * 100, 1),
           "clipes": {a.name: round((a.frame_range[1] - a.frame_range[0]) / 30, 3) for a in bpy.data.actions}, "blender": bpy.app.version_string}
    json.dump(rel, open(os.path.join(SAIDA, "lyra_relatorio.json"), "w"), indent=1, ensure_ascii=False)
    print(json.dumps(rel, ensure_ascii=False))


def triangulos_uv(so):
    for o in so:
        o.data.calc_loop_triangles()
        uv = o.data.uv_layers["UVMap"].data
        for t in o.data.loop_triangles:
            yield ([uv[i].uv for i in t.loops],)


if __name__ == "__main__":
    main()
