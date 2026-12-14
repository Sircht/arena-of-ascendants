"""Base comum para modelar heróis por script (Lyra, Thalion), no mesmo padrão dos GLB atuais.

Padrão herdado de assets/ves/3d/vesper.glb e assets/war/3d/valeron.glb:
  - uma malha por osso (hips, spine, chest, head, upper_arm/forearm/hand, thigh/shin/foot .L/.R),
    pesada 100 por cento no osso dela; capa com ossos capeL/C/R_1/2 e peso em degradê;
  - braços em T no repouso, olhando para -Y (vira +Z no Godot), Z para cima;
  - .R no lado +X (mesma convenção dos rigs que já estão no jogo);
  - materiais lisos, sem textura; clipes idle, walk, run, dash, attack (24 fps) e os extras
    que o heroi_visual_3d.gd já sabe tocar (charge, e golpes por nome de quadro).
Roda com o módulo bpy do pip (pip install bpy) ou dentro do Blender: python3 heroi_<nome>.py
"""
import bpy  # noqa: I001 (bpy antes de bmesh: o bmesh do pip só existe depois do bpy)
import bmesh
import json
import math
import os
import random
from mathutils import Matrix, Quaternion, Vector

FPS = 24


def limpar():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = FPS


_MATS = {}
DETALHE = 1.0   # polimento: multiplica segmentos de elipsoides e lados de cilindros/tubos


def mat(nome, cor, rough=0.8, metal=0.0, emissao=0.0):
    if nome in _MATS:
        return _MATS[nome]
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    # cores escritas em sRGB (como num seletor de cor); o glTF guarda linear
    lin = tuple(c ** 2.2 for c in cor)
    b.inputs["Base Color"].default_value = (lin[0], lin[1], lin[2], 1.0)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if emissao > 0.0:
        b.inputs["Emission Color"].default_value = (lin[0], lin[1], lin[2], 1.0)
        b.inputs["Emission Strength"].default_value = emissao
    _MATS[nome] = m
    return m


class Parte:
    """Acumula a malha de uma peça do corpo (um osso) num bmesh só, com material por face."""

    def __init__(self, nome, osso):
        self.nome, self.osso = nome, osso
        self.bm = bmesh.new()
        self.mats = []
        self.pesos = None   # func(co) -> {osso: peso}; None = tudo no osso da parte

    def _mi(self, m):
        if m not in self.mats:
            self.mats.append(m)
        return self.mats.index(m)

    def _juntar(self, bm2, m):
        mi = self._mi(m)
        for f in bm2.faces:
            f.material_index = mi
            f.smooth = False
        tmp = bpy.data.meshes.new("tmp")
        bm2.to_mesh(tmp)
        bm2.free()
        self.bm.from_mesh(tmp)
        bpy.data.meshes.remove(tmp)
        self.bm.verts.ensure_lookup_table()

    @staticmethod
    def _pos(bm2, c, rot):
        r = rot if rot is not None else Matrix.Identity(3)
        bmesh.ops.transform(bm2, matrix=Matrix.Translation(Vector(c)) @ r.to_4x4(), verts=bm2.verts)

    def caixa(self, c, t, m, chanfro=0.01, rot=None):
        bm2 = bmesh.new()
        bmesh.ops.create_cube(bm2, size=1.0)
        bmesh.ops.scale(bm2, vec=Vector(t), verts=bm2.verts)
        ch = min(chanfro, min(t) * 0.45)
        if ch > 0.001:
            bmesh.ops.bevel(bm2, geom=list(bm2.edges), offset=ch, segments=1, profile=0.5, affect="EDGES")
        self._pos(bm2, c, rot)
        self._juntar(bm2, m)

    def elipsoide(self, c, r, m, seg=12, aneis=8, rot=None, corte=None):
        """corte(co) -> True apaga a face (capuz aberto, meia-casca)."""
        bm2 = bmesh.new()
        seg, aneis = int(round(seg * DETALHE)), int(round(aneis * DETALHE))
        bmesh.ops.create_uvsphere(bm2, u_segments=seg, v_segments=aneis, radius=1.0)
        for v in bm2.verts:
            v.co = Vector((v.co.x * r[0], v.co.y * r[1], v.co.z * r[2]))
        if corte is not None:
            apagar = [f for f in bm2.faces if corte(f.calc_center_median())]
            bmesh.ops.delete(bm2, geom=apagar, context="FACES")
        self._pos(bm2, c, rot)
        self._juntar(bm2, m)

    def cilindro(self, a, b, ra, rb, m, lados=10, tampa=True):
        """Tronco de cone de a até b (pontos), raio ra em a e rb em b."""
        a, b = Vector(a), Vector(b)
        d = b - a
        bm2 = bmesh.new()
        lados = int(round(lados * DETALHE)) if lados >= 8 else lados
        bmesh.ops.create_cone(bm2, cap_ends=tampa, cap_tris=False, segments=lados,
                              radius1=ra, radius2=rb, depth=d.length)
        q = Vector((0, 0, 1)).rotation_difference(d.normalized())
        bmesh.ops.transform(bm2, matrix=Matrix.Translation((a + b) * 0.5) @ q.to_matrix().to_4x4(), verts=bm2.verts)
        self._juntar(bm2, m)

    def tubo(self, pts, raios, m, lados=6):
        """Tubo por uma polilinha (arco, trança, corda): um anel por ponto."""
        bm2 = bmesh.new()
        aneis = []
        for i, p in enumerate(pts):
            p = Vector(p)
            t = (Vector(pts[min(i + 1, len(pts) - 1)]) - Vector(pts[max(i - 1, 0)])).normalized()
            n = t.orthogonal().normalized()
            bnv = t.cross(n)
            anel = []
            for k in range(lados):
                a = 2 * math.pi * k / lados
                anel.append(bm2.verts.new(p + (n * math.cos(a) + bnv * math.sin(a)) * raios[i]))
            aneis.append(anel)
        for i in range(len(aneis) - 1):
            for k in range(lados):
                bm2.faces.new((aneis[i][k], aneis[i][(k + 1) % lados], aneis[i + 1][(k + 1) % lados], aneis[i + 1][k]))
        bm2.faces.new(list(reversed(aneis[0])))
        bm2.faces.new(aneis[-1])
        bmesh.ops.recalc_face_normals(bm2, faces=bm2.faces)
        self._juntar(bm2, m)

    def lamina(self, grade, esp, m):
        """Pano com espessura: grade[i][j] = ponto; frente e verso + bordas (capa, saia)."""
        bm2 = bmesh.new()
        ni, nj = len(grade), len(grade[0])
        # normal aproximada por ponto para dar espessura
        fr, vs = [], []
        for i in range(ni):
            lf, lv = [], []
            for j in range(nj):
                p = Vector(grade[i][j])
                di = Vector(grade[min(i + 1, ni - 1)][j]) - Vector(grade[max(i - 1, 0)][j])
                dj = Vector(grade[i][min(j + 1, nj - 1)]) - Vector(grade[i][max(j - 1, 0)])
                n = dj.cross(di).normalized() * esp * 0.5
                lf.append(bm2.verts.new(p + n))
                lv.append(bm2.verts.new(p - n))
            fr.append(lf)
            vs.append(lv)
        for i in range(ni - 1):
            for j in range(nj - 1):
                bm2.faces.new((fr[i][j], fr[i][j + 1], fr[i + 1][j + 1], fr[i + 1][j]))
                bm2.faces.new((vs[i][j], vs[i + 1][j], vs[i + 1][j + 1], vs[i][j + 1]))
        for i in range(ni - 1):
            for j in (0, nj - 1):
                bm2.faces.new((fr[i][j], fr[i + 1][j], vs[i + 1][j], vs[i][j]))
        for j in range(nj - 1):
            for i in (0, ni - 1):
                bm2.faces.new((fr[i][j], vs[i][j], vs[i][j + 1], fr[i][j + 1]))
        bmesh.ops.recalc_face_normals(bm2, faces=bm2.faces)
        self._juntar(bm2, m)

    def escalar(self, fator, pivo, eixos=(1, 1, 1)):
        """Polimento de proporção: escala a parte em volta de um pivô, só nos eixos pedidos
        (ex.: engrossar braço sem mudar o comprimento, aumentar a cabeça em volta do pescoço)."""
        pv = Vector(pivo)
        for v in self.bm.verts:
            d = v.co - pv
            v.co = pv + Vector((d.x * (fator if eixos[0] else 1.0), d.y * (fator if eixos[1] else 1.0),
                                d.z * (fator if eixos[2] else 1.0)))

    def objeto(self, prefixo):
        bmesh.ops.remove_doubles(self.bm, verts=self.bm.verts, dist=0.0002)
        me = bpy.data.meshes.new(f"{prefixo}_{self.nome}")
        self.bm.to_mesh(me)
        for m in self.mats:
            me.materials.append(m)
        ob = bpy.data.objects.new(f"{prefixo}_{self.nome}", me)
        bpy.context.scene.collection.objects.link(ob)
        return ob


# ------------------------------------------------------------------ rig
def criar_rig(nome, ossos):
    """ossos: lista de (nome, cabeça, cauda, pai) em ordem de pais primeiro."""
    arm = bpy.data.armatures.new(nome)
    ob = bpy.data.objects.new(nome, arm)
    bpy.context.scene.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.mode_set(mode="EDIT")
    for n, h, t, pai in ossos:
        eb = arm.edit_bones.new(n)
        eb.head, eb.tail = Vector(h), Vector(t)
        eb.roll = 0.0
        if pai:
            eb.parent = arm.edit_bones[pai]
            eb.use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT")
    return ob


def ligar(partes, rig, prefixo):
    """Cria os objetos das partes, pesa cada uma no osso dela e prende no rig."""
    nomes = [b.name for b in rig.data.bones]
    obs = []
    for p in partes:
        ob = p.objeto(prefixo)
        grupos = {n: ob.vertex_groups.new(name=n) for n in nomes}
        for v in ob.data.vertices:
            pesos = p.pesos(v.co) if p.pesos is not None else {p.osso: 1.0}
            tot = sum(pesos.values())
            for o, w in pesos.items():
                if w > 0.0:
                    grupos[o].add([v.index], w / tot, "REPLACE")
        mod = ob.modifiers.new("Armature", "ARMATURE")
        mod.object = rig
        ob.parent = rig
        obs.append(ob)
    return obs


# ------------------------------------------------------------------ poses e clipes
EIXOS = {"X": (1, 0, 0), "Y": (0, 1, 0), "Z": (0, 0, 1)}


def giro_mundo(giros):
    """Rotação (eixos do repouso) de uma lista de giros; ('Q', Quaternion) entra direto."""
    r = Quaternion()
    for eixo, g in giros:
        q = g if eixo == "Q" else Quaternion(Vector(EIXOS[eixo]), math.radians(g))
        r = q @ r
    return r


def segurar(pose, cadeia, alvo):
    """Giro ('Q', q) que deixa o último osso da cadeia com a rotação de mundo `alvo`
    (em relação ao repouso), dados os giros dos pais na pose. cadeia = pais, do topo ao pai."""
    d = Quaternion()
    for o in cadeia:
        d = d @ giro_mundo(pose.get(o, []))
    return ("Q", d.inverted() @ alvo)


def _q_local(bone, giros):
    """giros = [(eixo 'X'|'Y'|'Z' do mundo em repouso, graus), ...] aplicados em ordem."""
    r = giro_mundo(giros)
    b = bone.matrix_local.to_quaternion()
    return b.inverted() @ r @ b


def aplicar_pose(rig, pose):
    """pose = {osso: [(eixo, graus)...], "_loc": {osso: (x, y, z) no mundo}}"""
    locs = pose.get("_loc", {})
    for pb in rig.pose.bones:
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = _q_local(pb.bone, pose.get(pb.name, []))
        v = Vector(locs.get(pb.name, (0, 0, 0)))
        pb.location = pb.bone.matrix_local.to_3x3().inverted() @ v


def gravar_clipe(rig, nome, quadros, pose_em, passo=2):
    """pose_em(f) -> pose no quadro f (0..quadros). Chaves a cada `passo` quadros e no último."""
    act = bpy.data.actions.new(nome)
    act.use_fake_user = True
    rig.animation_data_create()
    rig.animation_data.action = act
    fs = list(range(0, quadros + 1, passo))
    if fs[-1] != quadros:
        fs.append(quadros)
    for f in fs:
        aplicar_pose(rig, pose_em(f))
        for pb in rig.pose.bones:
            pb.keyframe_insert("rotation_quaternion", frame=f)
            pb.keyframe_insert("location", frame=f)
    tr = rig.animation_data.nla_tracks.new()
    tr.name = nome
    tr.strips.new(nome, 0, act)
    rig.animation_data.action = None
    return act


def soma(*poses):
    """Junta poses: giros do mesmo osso em sequência, locais somados."""
    out = {"_loc": {}}
    for p in poses:
        for k, v in p.items():
            if k == "_loc":
                for o, l in v.items():
                    a = out["_loc"].get(o, (0, 0, 0))
                    out["_loc"][o] = (a[0] + l[0], a[1] + l[1], a[2] + l[2])
            else:
                out.setdefault(k, [])
                out[k] = out[k] + list(v)
    return out


def mistura(a, b, t):
    """Interpola duas poses (giros com o mesmo formato por osso: mesma lista de eixos)."""
    out = {"_loc": {}}
    for k in set(a) | set(b):
        if k == "_loc" or not isinstance(a.get(k, []), list) or not isinstance(b.get(k, []), list):
            continue
        ga, gb = a.get(k, []), b.get(k, [])
        eixos = []
        for e, _ in ga + gb:
            if e not in eixos:
                eixos.append(e)
        out[k] = []
        if any(e == "Q" for e in eixos):   # com quaternion: interpola a rotação inteira
            out[k].append(("Q", giro_mundo(ga).slerp(giro_mundo(gb), t)))
            continue
        for e in eixos:
            va = sum(g for x, g in ga if x == e)
            vb = sum(g for x, g in gb if x == e)
            out[k].append((e, va + (vb - va) * t))
    la, lb = a.get("_loc", {}), b.get("_loc", {})
    for o in set(la) | set(lb):
        p, q = Vector(la.get(o, (0, 0, 0))), Vector(lb.get(o, (0, 0, 0)))
        out["_loc"][o] = tuple(p.lerp(q, t))
    return out


def suave(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def trilha(chaves, f):
    """chaves = [(quadro, pose)...] crescentes; interpola suave entre vizinhas."""
    if f <= chaves[0][0]:
        return chaves[0][1]
    for (f0, p0), (f1, p1) in zip(chaves, chaves[1:]):
        if f <= f1:
            return mistura(p0, p1, suave((f - f0) / max(1e-6, f1 - f0)))
    return chaves[-1][1]


# ------------------------------------------------------------------ exportação e relatório
def exportar(caminho, rig, obs):
    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True)
    for o in obs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = rig
    os.makedirs(os.path.dirname(caminho), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=caminho, export_format="GLB", use_selection=True,
                              export_animations=True, export_animation_mode="ACTIONS",
                              export_force_sampling=True, export_apply=False,
                              export_yup=True, export_skins=True, export_def_bones=False)


def relatorio(rig, obs):
    tris = 0
    zs, mats = [], set()
    for o in obs:
        me = o.data
        tris += sum(len(p.vertices) - 2 for p in me.polygons)
        zs += [(o.matrix_world @ v.co).z for v in me.vertices]
        mats |= {m.name for m in me.materials}
    return {"tris": tris, "altura_geo_m": round(max(zs) - min(zs), 3), "z_min": round(min(zs), 3),
            "materiais": sorted(mats), "n_materiais": len(mats), "ossos": len(rig.data.bones),
            "malhas": len(obs), "clipes": sorted(a.name for a in bpy.data.actions)}


def salvar_relatorio(caminho, dados):
    with open(caminho, "w") as f:
        json.dump(dados, f, indent=1, ensure_ascii=False)


_ = random
