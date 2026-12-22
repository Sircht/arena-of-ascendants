"""Gera o Nocthar do zero: malha, UV, pintura, rig, animacoes e GLB.

Uso, na raiz do repo (Python com bpy 5.x, numpy, scipy e Pillow):
    python ferramentas/nocthar/gerar.py [--sem-animacao] [--previa pasta]
Saida: assets/dk/3d/nocthar.glb (a pintura vai dentro; o Godot extrai nocthar_pintura.png ao importar)
"""
import sys
import tempfile
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
import numpy as np
import bpy

RAIZ = Path(__file__).resolve().parents[2]
SAIDA = RAIZ / "assets/dk/3d"


def limpar():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def criar_rig():
    import esqueleto as E
    from formas import para_blender
    arm = bpy.data.armatures.new("NoctharRig")
    ob = bpy.data.objects.new("NoctharRig", arm)
    bpy.context.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.mode_set(mode="EDIT")
    for n in E.ORDEM:
        a, b, pai = E.R[n]
        e = arm.edit_bones.new(n)
        e.head, e.tail = para_blender(a), para_blender(b)
        # eixo X do osso sempre para +x do mundo: a fisica de tecido do jogo gira nesse eixo
        e.align_roll((0, -1, 0) if abs(e.vector.normalized().y) < .9 else (0, 0, 1))
        if pai:
            e.parent = arm.edit_bones[pai]
    bpy.ops.object.mode_set(mode="OBJECT")
    return ob


def juntar(pecas):
    """Uma malha so, dois materiais (pintura e luz), um atlas."""
    bpy.ops.object.select_all(action="DESELECT")
    mats = []
    for nome in ("Nocthar pintura", "Nocthar luz"):
        mats.append(bpy.data.materials.new(nome))
    escala = []
    for ob in pecas:
        for m in mats:
            ob.data.materials.append(m)
        ob.data.polygons.foreach_set("material_index", [int(ob["luz"])] * len(ob.data.polygons))
        ob.data.update()
        ob.select_set(True)
        escala.append(ob["densidade"])
    # densidade de texel uniforme, depois o peso de cada peca (rosto ganha mais)
    for ob in pecas:
        me = ob.data
        uv = np.zeros(len(me.loops) * 2)
        me.uv_layers["UVMap"].data.foreach_get("uv", uv)
        uv = uv.reshape(-1, 2)
        area3 = sum(p.area for p in me.polygons)
        me.calc_loop_triangles()
        t = np.array([l.loops[:] for l in me.loop_triangles])
        a, b, d = uv[t[:, 0]], uv[t[:, 1]], uv[t[:, 2]]
        area2 = np.abs((b[:, 0] - a[:, 0]) * (d[:, 1] - a[:, 1]) - (d[:, 0] - a[:, 0]) * (b[:, 1] - a[:, 1])).sum() / 2
        uv *= np.sqrt(area3 / max(area2, 1e-12)) * ob["densidade"] * .2
        me.uv_layers["UVMap"].data.foreach_set("uv", uv.ravel())
    bpy.context.view_layer.objects.active = pecas[0]
    bpy.ops.object.join()
    ob = pecas[0]
    ob.name = ob.data.name = "Nocthar"
    ob.data.uv_layers.active = ob.data.uv_layers["UVMap"]
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(rotate=True, scale=True, margin_method="ADD", margin=.0016, shape_method="CONCAVE")
    bpy.ops.object.mode_set(mode="OBJECT")
    return ob, mats


def materiais(mats, png):
    im = bpy.data.images.load(str(png))
    for i, m in enumerate(mats):
        m.use_nodes = True
        nt = m.node_tree
        b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = im
        nt.links.new(tex.outputs[0], b.inputs["Base Color"])
        b.inputs["Roughness"].default_value = .85
        b.inputs["Metallic"].default_value = 0
        if i:
            nt.links.new(tex.outputs[0], b.inputs["Emission Color"])
            b.inputs["Emission Strength"].default_value = 1.0
        m.use_backface_culling = True


def previa(pasta, vistas=None):
    """Vistas rapidas no Cycles, so para conferir a forma."""
    pasta = Path(pasta)
    pasta.mkdir(parents=True, exist_ok=True)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 16
    sc.cycles.use_denoising = False
    sc.render.resolution_x, sc.render.resolution_y = 560, 760
    sc.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("w")
    sc.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (.32, .31, .36, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = 1.6
    s = bpy.data.objects.new("sol", bpy.data.lights.new("sol", "SUN"))
    s.data.energy = 2.2
    s.rotation_euler = (.7, .25, .3)
    sc.collection.objects.link(s)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type = "ORTHO"
    sc.collection.objects.link(cam)
    sc.camera = cam
    from mathutils import Vector
    for nome, az, el, alt, tam in vistas or (("frente", 0, 4, 1.03, 2.25), ("lado", 90, 4, 1.03, 2.25), ("costas", 180, 4, 1.03, 2.25),
                                            ("costas60", 180, 60, 1.0, 2.3), ("rosto", 20, 5, 1.62, .95)):
        a, e = np.radians(az), np.radians(el)
        d = Vector((np.sin(a) * np.cos(e), -np.cos(a) * np.cos(e), np.sin(e)))
        cam.location = Vector((0, 0, alt)) + d * 6
        cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
        cam.data.ortho_scale = tam
        sc.render.filepath = str(pasta / (nome + ".png"))
        bpy.ops.render.render(write_still=True)


def main():
    limpar()
    import malha
    import pintura
    pecas = malha.tudo()
    conta = {}
    for o in pecas:
        n = o.name.split(".")[0]
        conta[n] = conta.get(n, 0) + sum(len(p.vertices) - 2 for p in o.data.polygons)
    print("por peca:", sorted(conta.items(), key=lambda i: -i[1])[:22])
    ob, mats = juntar(pecas)
    png = Path(tempfile.mkdtemp()) / "pintura.png"
    pintura.pintar(ob.data, png)
    materiais(mats, png)
    ob.data.uv_layers.remove(ob.data.uv_layers["param"])
    ob.data.attributes.remove(ob.data.attributes["tinta"])
    ob.data.calc_loop_triangles()
    print("triangulos:", len(ob.data.loop_triangles), "vertices:", len(ob.data.vertices))
    rig = criar_rig()
    ob.parent = rig
    ob.modifiers.new("Armature", "ARMATURE").object = rig
    if "--previa" in sys.argv:
        previa(sys.argv[sys.argv.index("--previa") + 1])
    if "--sem-animacao" in sys.argv:
        return
    import animacao
    animacao.gravar(rig, ob)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=str(SAIDA / "nocthar.glb"), export_format="GLB", use_selection=False,
                              export_animations=True, export_animation_mode="ACTIONS", export_force_sampling=True,
                              export_yup=True, export_skins=True, export_all_influences=False, export_image_format="AUTO",
                              export_lights=False, export_cameras=False, export_optimize_animation_size=True)
    print("GLB:", (SAIDA / "nocthar.glb").stat().st_size // 1024, "KB")


main()
