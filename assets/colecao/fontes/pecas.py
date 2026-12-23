# Peças 3D das molduras de avatar. Furo da foto: círculo de raio 1 no centro. Meio quadro: MEIO.
import bpy, math, os, random
from mathutils import Vector, noise
MEIO = 1.66
AQUI = os.path.dirname(os.path.abspath(__file__))
FONTE = os.path.join(AQUI, "../../fontes/NotoSans-ExtraBold.ttf")
rad = math.radians

def limpar():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def cor(h, a=1.0):
    h = h.lstrip("#"); c = [int(h[i:i+2], 16)/255 for i in (0, 2, 4)]
    return tuple((x/12.92 if x <= .04045 else ((x+.055)/1.055)**2.4) for x in c) + (a,)

def material(nome, claro, escuro, metal=0.0, rug=.4, borda=None, brilho=None, forca=0.0, coat=0.0, grao=.0, escala=9.0, raio_ao=.16, raio_b=.022):
    """cor clara nas faces, escura nas frestas, risco de luz nas quinas (jeito de pintura)."""
    m = bpy.data.materials.new(nome); m.use_nodes = True
    nt = m.node_tree; N = nt.nodes; L = nt.links
    b = next(n for n in N if n.type == "BSDF_PRINCIPLED")
    b.inputs["Metallic"].default_value = metal; b.inputs["Roughness"].default_value = rug
    b.inputs["Coat Weight"].default_value = coat; b.inputs["Coat Roughness"].default_value = .12
    ao = N.new("ShaderNodeAmbientOcclusion"); ao.inputs["Distance"].default_value = raio_ao; ao.samples = 8
    r = N.new("ShaderNodeValToRGB"); r.color_ramp.elements[0].position = .3; r.color_ramp.elements[1].position = .92
    r.color_ramp.elements[0].color = cor(escuro); r.color_ramp.elements[1].color = cor(claro)
    L.new(ao.outputs["AO"], r.inputs[0]); sai = r.outputs[0]
    ns = N.new("ShaderNodeTexNoise"); ns.inputs["Scale"].default_value = escala; ns.inputs["Detail"].default_value = 5
    geo = N.new("ShaderNodeNewGeometry"); L.new(geo.outputs["Position"], ns.inputs["Vector"])
    if grao:
        mx = N.new("ShaderNodeMix"); mx.data_type = "RGBA"; mx.blend_type = "MULTIPLY"
        mr = N.new("ShaderNodeMapRange"); mr.inputs[1].default_value = .3; mr.inputs[2].default_value = .7
        mr.inputs[3].default_value = 1-grao; mr.inputs[4].default_value = 1
        L.new(ns.outputs[0], mr.inputs[0]); mx.inputs[0].default_value = 1
        L.new(sai, mx.inputs[6]); L.new(mr.outputs[0], mx.inputs[7]); sai = mx.outputs[2]
        bp = N.new("ShaderNodeBump"); bp.inputs["Strength"].default_value = grao*.55; bp.inputs["Distance"].default_value = .03
        L.new(ns.outputs[0], bp.inputs["Height"]); L.new(bp.outputs[0], b.inputs["Normal"])
    if borda:
        bv = N.new("ShaderNodeBevel"); bv.inputs["Radius"].default_value = raio_b; bv.samples = 6
        d = N.new("ShaderNodeVectorMath"); d.operation = "DOT_PRODUCT"
        L.new(bv.outputs[0], d.inputs[0]); L.new(geo.outputs["Normal"], d.inputs[1])
        mr2 = N.new("ShaderNodeMapRange"); mr2.inputs[1].default_value = .995; mr2.inputs[2].default_value = .9
        L.new(d.outputs["Value"], mr2.inputs[0])
        mu = N.new("ShaderNodeMath"); mu.operation = "MULTIPLY"; L.new(mr2.outputs[0], mu.inputs[0]); L.new(ao.outputs["AO"], mu.inputs[1])
        mx2 = N.new("ShaderNodeMix"); mx2.data_type = "RGBA"; L.new(mu.outputs[0], mx2.inputs[0])
        L.new(sai, mx2.inputs[6]); mx2.inputs[7].default_value = cor(borda); sai = mx2.outputs[2]
    L.new(sai, b.inputs["Base Color"])
    if brilho:
        b.inputs["Emission Color"].default_value = cor(brilho); b.inputs["Emission Strength"].default_value = forca
    return m

def objeto(nome, v, f, mat, suave=True, bisel=.014, seg=2, ang=32):
    me = bpy.data.meshes.new(nome); me.from_pydata([tuple(p) for p in v], [], f); me.update()
    o = bpy.data.objects.new(nome, me); bpy.context.collection.objects.link(o); me.materials.append(mat)
    import bmesh
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    if suave:
        me.shade_smooth(); me.set_sharp_from_angle(angle=rad(ang))
    if bisel:
        md = o.modifiers.new("b", "BEVEL"); md.width = bisel; md.segments = seg; md.limit_method = "ANGLE"; md.angle_limit = rad(ang)
        md.harden_normals = False
    return o

def torno(perfil, mat, a0=0, a1=360, seg=240, mod=None, bisel=.012, cx=0, cy=0, nome="anel"):
    """perfil fechado [(raio, z)] girado; mod(ang, r, z) -> (r, z) deforma."""
    cheio = abs(a1-a0) >= 360; n = seg if cheio else seg+1; k = len(perfil); v = []; f = []
    for i in range(n):
        a = a0+(a1-a0)*i/seg
        for r, z in perfil:
            if mod: r2, z2 = mod(a, r, z)
            else: r2, z2 = r, z
            v.append((cx+math.cos(rad(a))*r2, cy+math.sin(rad(a))*r2, z2))
    for i in range(seg):
        j = (i+1) % n
        for q in range(k):
            w = (q+1) % k; f.append((i*k+q, i*k+w, j*k+w, j*k+q))
    if not cheio: f.append(tuple(range(k))); f.append(tuple((n-1)*k+q for q in range(k)))
    return objeto(nome, v, f, mat, bisel=bisel)

def lamina(eixo, larg, alt, mat, bisel=.01, assim=0.0, nome="lamina"):
    """lasca com cumeeira. eixo: pontos (x,y,z); larg e alt por ponto (0 na ponta)."""
    P = [Vector(p) for p in eixo]; v = []; f = []; n = len(P)
    for i, p in enumerate(P):
        d = (P[min(i+1, n-1)]-P[max(i-1, 0)]); d.z = 0; d.normalize(); s = Vector((-d.y, d.x, 0))
        w = max(larg[i], .002); h = max(alt[i], .002)
        v += [p+s*w, p+s*w*assim+Vector((0, 0, h)), p-s*w, p+Vector((0, 0, -h*.6))]
    for i in range(n-1):
        for q in range(4):
            w = (q+1) % 4; f.append((i*4+q, i*4+w, (i+1)*4+w, (i+1)*4+q))
    f.append((0, 1, 2, 3)); f.append(tuple((n-1)*4+q for q in range(4)))
    return objeto(nome, v, f, mat, bisel=bisel, ang=24)

def placa(cont, z0, z1, mat, bisel=.03, seg=3, nome="placa"):
    n = len(cont); v = [(x, y, z0) for x, y in cont]+[(x, y, z1) for x, y in cont]
    f = [tuple(range(n))[::-1], tuple(range(n, 2*n))]+[(i, (i+1) % n, n+(i+1) % n, n+i) for i in range(n)]
    return objeto(nome, v, f, mat, bisel=bisel, seg=seg)

def poli(n, r, cx=0, cy=0, a0=90, esc=(1, 1)):
    return [(cx+math.cos(rad(a0+360*i/n))*r*esc[0], cy+math.sin(rad(a0+360*i/n))*r*esc[1]) for i in range(n)]

def gema(cx, cy, z, r, mat, n=8, esc=(1, 1), alt=.5, a0=90, nome="gema"):
    """pedra lapidada: cintura, coroa e mesa."""
    v = [(x, y, z) for x, y in poli(n, r, cx, cy, a0, esc)]+[(x, y, z+r*alt) for x, y in poli(n, r*.56, cx, cy, a0+180/n, esc)]
    f = [tuple(range(n, 2*n))]
    for i in range(n):
        j = (i+1) % n; f += [(i, j, n+i), (j, n+j, n+i)]
    f.append(tuple(range(n))[::-1])
    o = objeto(nome, v, f, mat, suave=False, bisel=.008*1, seg=1, ang=10)
    return o

def esfera(cx, cy, z, r, mat, esc=(1, 1, 1)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=24, radius=r, location=(cx, cy, z)); o = bpy.context.object
    o.scale = esc; o.data.materials.append(mat); o.data.shade_smooth(); return o

def polar(a, r, z=0, c=(0, 0)): return (c[0]+math.cos(rad(a))*r, c[1]+math.sin(rad(a))*r, z)

def letra(t, x, y, z, tam, mat, prof=.05, fonte=FONTE):
    c = bpy.data.curves.new("letra", "FONT"); c.body = t; c.font = bpy.data.fonts.load(fonte); c.size = tam
    c.align_x = "CENTER"; c.align_y = "CENTER"; c.extrude = prof; c.bevel_depth = .014; c.bevel_resolution = 2; c.resolution_u = 12
    o = bpy.data.objects.new("letra", c); bpy.context.collection.objects.link(o); c.materials.append(mat)
    bpy.context.view_layer.update()
    bb = [Vector(p) for p in o.bound_box]; mx = (min(p.x for p in bb)+max(p.x for p in bb))/2; my = (min(p.y for p in bb)+max(p.y for p in bb))/2
    o.location = (x-mx, y-my, z); return o

def luz(x, y, z, forca, tam, c="#ffffff"):
    l = bpy.data.lights.new("l", "AREA"); l.energy = forca; l.size = tam; l.color = cor(c)[:3]
    o = bpy.data.objects.new("l", l); o.location = (x, y, z); o.rotation_euler = (Vector((0, 0, 0))-o.location).to_track_quat("-Z", "Y").to_euler()
    bpy.context.collection.objects.link(o)

def cena(px, am, frio="#7fa8ff", quente="#fff0d2"):
    s = bpy.context.scene; s.render.engine = "CYCLES"; s.cycles.samples = am; s.cycles.use_denoising = True; s.cycles.device = "CPU"
    s.cycles.max_bounces = 5; s.render.film_transparent = True; s.render.resolution_x = s.render.resolution_y = px
    s.view_settings.view_transform = "Standard"; s.render.image_settings.color_mode = "RGBA"; s.render.image_settings.color_depth = "8"
    cd = bpy.data.cameras.new("c"); cd.type = "ORTHO"; cd.ortho_scale = MEIO*2; co = bpy.data.objects.new("c", cd); co.location = (0, 0, 10)
    bpy.context.collection.objects.link(co); s.camera = co
    w = bpy.data.worlds.new("w"); s.world = w; w.use_nodes = True; N = w.node_tree.nodes; L = w.node_tree.links
    bg = next(n for n in N if n.type == "BACKGROUND")
    # céu em degradê: claro e quente em cima à esquerda, azul escuro embaixo (o metal reflete isto)
    tc = N.new("ShaderNodeTexCoord"); d = N.new("ShaderNodeVectorMath"); d.operation = "DOT_PRODUCT"; d.inputs[1].default_value = (-.45, .75, .48)
    r = N.new("ShaderNodeValToRGB"); e = r.color_ramp.elements; mp = N.new("ShaderNodeMapRange"); mp.inputs[1].default_value = -1
    e[0].position = .2; e[0].color = cor("#0a1230"); e[1].position = .97; e[1].color = cor("#fff6e0")
    for p, c in ((.45, "#24386e"), (.62, "#6f7fa6"), (.8, "#e9dcc0")): k = e.new(p); k.color = cor(c)
    L.new(tc.outputs["Generated"], d.inputs[0]); L.new(d.outputs["Value"], mp.inputs[0]); L.new(mp.outputs[0], r.inputs[0]); L.new(r.outputs[0], bg.inputs[0])
    bg.inputs[1].default_value = .85
    luz(-4, 5.5, 4, 760, 1.6, quente); luz(5, -4, 1.6, 300, 1.6, frio); luz(0, 1, 8, 70, 5)

def render(arq):
    s = bpy.context.scene; s.render.filepath = arq; bpy.ops.render.render(write_still=True)

OURO = lambda: material("ouro", "#ffbe3a", "#5c1f04", .72, .30, borda="#fff3c0", grao=.30, escala=6, raio_ao=.24)
OURO_VELHO = lambda: material("ouro_velho", "#c67a1c", "#3a1204", .7, .38, borda="#ffd47a", grao=.35)
