"""Ícones pintados das skills do Mori, montados com as peças do próprio modelo (pá, escudo, lanterna, caveira, lírios).
Uso: python ferramentas/mori/icones_pintados.py [q e r shift basico passiva]   (precisa de bpy, numpy, pillow e scipy)
Saída: assets/ui/icones_skill_pintados/mori/mori_<skill>.png e _pb.png (cinza = em recarga), círculo de 256 px."""
import os
import pickle
import sys
import tempfile
import bpy
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.append(AQUI)
from gerar import geometria          # já com as prioridades de textura do Mori
import pintura
HEROI = getattr(pintura, "HEROI", "mori")                          # a Aurelia usa este mesmo arquivo, com o modelo e a pintura dela
SAIDA = os.path.join(AQUI, "../../assets/ui/icones_skill_pintados", HEROI)
MEMO = os.path.join(tempfile.gettempdir(), HEROI + "_malha.pkl")       # o mesmo rascunho que gerar.py deixa
TMP = tempfile.mkdtemp()
N = 768
AMBAR, CLARO, FOGO = (255, 190, 84), (255, 246, 214), (255, 128, 40)


def modelo():
    if os.path.exists(MEMO):
        return pickle.load(open(MEMO, "rb"))
    G = geometria.gerar()
    geometria.oclusao(G)
    return (G, *pintura.pintar(G))


G, COR, EMI = modelo()
NOMES = G["nomes"][G["peca"]].astype(str)
TAM = COR.shape[0]


def rot(x=0, y=0, z=0):
    x, y, z = np.radians((x, y, z))
    rx = np.array([[1, 0, 0], [0, np.cos(x), -np.sin(x)], [0, np.sin(x), np.cos(x)]])
    ry = np.array([[np.cos(y), 0, np.sin(y)], [0, 1, 0], [-np.sin(y), 0, np.cos(y)]])
    rz = np.array([[np.cos(z), -np.sin(z), 0], [np.sin(z), np.cos(z), 0], [0, 0, 1]])
    return rz @ rx @ ry


def material():
    im = []
    for nome, a in (("cor", COR), ("emi", EMI)):
        p = os.path.join(TMP, nome + ".png")
        Image.fromarray(a).save(p)
        im.append(bpy.data.images.load(p))
    m = bpy.data.materials.new(HEROI)
    m.use_nodes = True
    no, li = m.node_tree.nodes, m.node_tree.links
    no.clear()
    t, e = no.new("ShaderNodeTexImage"), no.new("ShaderNodeTexImage")
    t.image, e.image = im
    ganho = no.new("ShaderNodeBrightContrast")
    ganho.inputs["Contrast"].default_value = .10
    ganho.inputs["Bright"].default_value = .05
    d, l, s, o = (no.new(k) for k in ("ShaderNodeBsdfDiffuse", "ShaderNodeEmission", "ShaderNodeAddShader", "ShaderNodeOutputMaterial"))
    l.inputs["Strength"].default_value = 1.3
    li.new(t.outputs[0], ganho.inputs[0])
    li.new(ganho.outputs[0], d.inputs[0])
    li.new(e.outputs[0], l.inputs[0])
    li.new(d.outputs[0], s.inputs[0])
    li.new(l.outputs[0], s.inputs[1])
    li.new(s.outputs[0], o.inputs[0])
    return m


def peca(prefixos, centro, R=np.eye(3), t=(0, 0, 0), esc=1.0, menos=()):
    """copia as peças do modelo para a cena, viradas por R em volta de `centro`"""
    v = np.array([n.startswith(tuple(prefixos)) and not n.startswith(tuple(menos) or ("\0",)) for n in NOMES])
    tri = G["idx"][v[G["idx"]].all(1)]
    us, inv = np.unique(tri, return_inverse=True)
    P = (G["pos"][us] - np.array(centro)) @ R.T * esc + np.array(t)
    me = bpy.data.meshes.new("p")
    me.from_pydata(np.stack([P[:, 0], -P[:, 2], P[:, 1]], 1).tolist(), [], inv.reshape(-1, 3).tolist())
    uv = G["uvpx"][us][inv.reshape(-1)] / TAM
    uv[:, 1] = 1 - uv[:, 1]
    me.uv_layers.new().data.foreach_set("uv", uv.astype(np.float32).ravel())
    me.materials.append(MAT)
    me.shade_smooth()
    ob = bpy.data.objects.new("p", me)
    bpy.context.scene.collection.objects.link(ob)


def limpar():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o)


def luz(tipo, pos, forca, cor, tam=1.0):
    l = bpy.data.lights.new("l", tipo)
    l.energy, l.color = forca, cor
    if tipo != "SUN":
        l.shadow_soft_size = tam
    o = bpy.data.objects.new("l", l)
    x, y, z = pos
    o.location = (x, -z, y)
    if tipo == "SUN":
        import mathutils
        o.rotation_euler = mathutils.Vector((-x, z, -y)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.collection.objects.link(o)


def render(meia=1.0):
    """a cena vista de frente, `meia` = metade da altura da foto em metros"""
    sc = bpy.context.scene
    cam = bpy.data.cameras.new("c")
    cam.type, cam.ortho_scale = "ORTHO", meia * 2
    o = bpy.data.objects.new("c", cam)
    o.location, o.rotation_euler = (0, -8, 0), (np.pi / 2, 0, 0)
    sc.collection.objects.link(o)
    sc.camera = o
    luz("SUN", (-.7, 1.0, .9), 3.2, (1, .95, .86))
    luz("SUN", (1.0, .2, -.5), 2.4, (.45, .60, 1.0))
    sc.render.engine = "CYCLES"
    sc.cycles.samples, sc.cycles.use_denoising, sc.cycles.max_bounces = 40, False, 2
    sc.render.resolution_x = sc.render.resolution_y = N
    sc.render.film_transparent = True
    sc.view_settings.view_transform = "Standard"
    sc.world = sc.world or bpy.data.worlds.new("w")
    sc.world.use_nodes = True
    sc.world.node_tree.nodes["Background"].inputs[0].default_value = (.42, .44, .60, 1)
    sc.render.filepath = os.path.join(TMP, "r.png")
    bpy.ops.render.render(write_still=True)
    im = Image.open(sc.render.filepath).convert("RGBA")
    limpar()
    a = np.asarray(im)[..., 3] > 90                                   # contorno escuro, como nos outros ícones
    fora = ndimage.gaussian_filter(ndimage.binary_dilation(a, iterations=6).astype(float), 1.4)
    base = np.zeros((N, N, 4), np.uint8)
    base[..., :3], base[..., 3] = (14, 14, 32), fora * 255
    return Image.alpha_composite(Image.fromarray(base), im)


# ---- 2D por baixo e por cima
def fundo(brilho=.55, cy=.5, cor=(74, 92, 168)):
    y, x = np.mgrid[0:N, 0:N] / N
    d = np.hypot(x - .5, y - cy)
    k = np.clip(1 - d / .62, 0, 1)[..., None] ** 1.4 * brilho
    c = np.array([15, 19, 46]) * (1 - k) + np.array(cor) * k
    n = ndimage.gaussian_filter(np.random.default_rng(4).normal(size=(N, N)), 26)
    return Image.fromarray(np.dstack([np.clip(c + n[..., None] * 220, 0, 255), np.full((N, N), 255)]).astype(np.uint8))


def halo(im, x, y, r, cor=AMBAR, f=.9):
    yy, xx = np.mgrid[0:N, 0:N]
    k = np.clip(1 - np.hypot(xx - x * N, yy - y * N) / (r * N), 0, 1) ** 2 * f
    a = np.asarray(im).astype(float)
    a[..., :3] = 255 - (255 - a[..., :3]) * (1 - k[..., None] * np.array(cor) / 255)
    return Image.fromarray(a.astype(np.uint8))


def fita(im, pts, larg, cor=AMBAR, miolo=CLARO, borda=(150, 62, 20)):
    """traço curvo que afina nas pontas: contorno, cor e núcleo claro"""
    p = np.array(pts, float) * N
    t = np.linspace(0, len(p) - 1, 160)
    i = np.clip(t.astype(int), 0, len(p) - 2)
    f = (t - i)[:, None]
    g = lambda k: p[np.clip(i + k, 0, len(p) - 1)]
    q = .5 * (2 * g(0) + (g(1) - g(-1)) * f + (2 * g(-1) - 5 * g(0) + 4 * g(1) - g(2)) * f ** 2 + (3 * g(0) - g(-1) - 3 * g(1) + g(2)) * f ** 3)
    d = np.gradient(q, axis=0)
    n = np.stack([-d[:, 1], d[:, 0]], 1) / np.maximum(np.linalg.norm(d, axis=1), 1e-6)[:, None]
    u = np.linspace(0, 1, len(q))
    w = np.interp(u, np.linspace(0, 1, len(larg)), larg) * N / 2
    dr = ImageDraw.Draw(im)
    for c, k, e in ((borda, 1, 5), (cor, 1, 0), (miolo, .42, 0)):
        ww = (w * k + (e if k == 1 else 0) * (w > 1))[:, None]
        dr.polygon([tuple(v) for v in np.concatenate([q + n * ww, (q - n * ww)[::-1]])], fill=(*c, 255))
    return im


def petala(im, x, y, tam, ang):
    a = np.radians(ang)
    t = np.linspace(0, 1, 24)
    w = np.sin(np.pi * t ** .75) * .30
    P = np.concatenate([np.stack([t - .5, w], 1), np.stack([t - .5, -w], 1)[::-1]])
    R = np.array([[np.cos(a), -np.sin(a)], [np.sin(a), np.cos(a)]])
    d = ImageDraw.Draw(im)
    for e, c in ((1.22, (40, 28, 40)), (1, (214, 190, 156)), (.72, (252, 242, 220))):
        d.polygon([tuple(v) for v in ((P * e * tam) @ R.T + (x, y)) * N], fill=(*c, 255))
    return im


def junta(*camadas):
    b = camadas[0].convert("RGBA")
    for c in camadas[1:]:
        b = Image.alpha_composite(b, c)
    return b


def vazio():
    return Image.new("RGBA", (N, N), (0, 0, 0, 0))


PA_C = (1.75, .80, .10)
LIRIO = "cx_flor_lirio_157"
LIRIO_C = (-1.94, 1.14, .30)


def lirio(x, y, esc, giro=0, cai=-25, z=0.0):
    peca([LIRIO], LIRIO_C, rot(cai, 0, giro), (x, y, z), esc)


def vela(x, y, esc, z=0.0):
    peca(["vela_"], (.6, 2.12, -.02), rot(8), (x, y, z), esc)


def basico():
    peca(["pa_"], (1.75, .55, .10), rot(-12, -22, 142), (-.06, .06, 0), 1.36)
    pa = render(.86)
    b = halo(fundo(cor=(86, 96, 170)), .55, .45, .5, FOGO, .35)
    b = fita(b, [(.10, .60), (.16, .84), (.44, .95), (.76, .84), (.93, .56), (.90, .28)], [0, .05, .11, .15, .16, .10, 0])
    for p in ((.20, .30, .12, 40), (.33, .12, .09, -30), (.84, .16, .10, 70), (.10, .44, .07, 100)):
        b = petala(b, *p)
    return halo(junta(b, pa), .70, .30, .22, FOGO, .35)


def q():
    for i in range(9):
        a = np.pi * 2 * i / 9 + .2
        lirio(np.cos(a) * .66, -.47 + np.sin(a) * .23, .86 + .16 * -np.sin(a), i * 37, -48 + 12 * np.sin(a), -np.sin(a) * .8)
    peca(["pa_"], PA_C, rot(8, 18, 6), (.02, .16, 0), 1.10)
    im = render(.92)
    b = halo(fundo(cor=(70, 110, 130), cy=.6), .5, .70, .52, (150, 200, 110), .55)
    b = fita(b, [(.06, .72), (.20, .88), (.5, .95), (.80, .88), (.94, .72)], [0, .05, .06, .05, 0], (188, 214, 128), (250, 255, 220), (40, 74, 44))
    return halo(junta(b, im), .5, .74, .26, AMBAR, .40)


def e():
    peca(["lant_"], (-.235, .79, .47), rot(10, 24, -8), (-.05, -.02, 0), 3.0)
    luz("POINT", (0, .0, 1.4), 22, (1, .7, .35), .2)
    im = render(.72)
    lirio(.52, .50, .62, 20, -20)
    flor = render(.92)
    b = halo(fundo(cor=(92, 92, 170)), .47, .52, .58, FOGO, .75)
    b = fita(b, [(.02, .80), (.18, .94), (.44, .90), (.70, .96), (.93, .76), (.90, .48), (.80, .26)], [0, .05, .035, .06, .035, .05, .02])
    return halo(junta(b, im, flor), .47, .54, .34, AMBAR, .55)


def r():
    for x, y, s, z in ((-.62, -.60, 1.55, .5), (-.36, -.74, 1.15, .8), (.62, -.60, 1.55, .5), (.38, -.76, 1.05, .8), (-.80, -.42, .95, .1), (.80, -.42, .95, .1)):
        vela(x, y, s, z)
    for x, y, s, g in ((-.18, -.70, .62, 10), (.16, -.74, .66, 60), (-.50, -.80, .5, 30), (.54, -.82, .5, 80)):
        lirio(x, y, s, g, -40, .9)
    peca(["pa_"], PA_C, rot(6, 14, 0), (0, .10, 0), 1.0)
    luz("POINT", (0, -.4, 1.5), 40, (1, .66, .3), .4)
    im = render(.96)
    b = halo(fundo(cor=(110, 84, 120), cy=.55), .5, .60, .62, FOGO, .95)
    for k, w in ((1.0, .055), (.70, .028)):
        b = fita(b, [(.5 - .44 * k, .86), (.5 - .43 * k, .52), (.5 - .27 * k, .56 - .36 * k), (.5, .56 - .46 * k), (.5 + .27 * k, .56 - .36 * k), (.5 + .43 * k, .52), (.5 + .44 * k, .86)], [.01, w, w, w * 1.1, w, w, .01])
    im = junta(b, im)
    for x, y in ((.18, .57), (.81, .57), (.10, .57), (.90, .57), (.31, .68), (.70, .69)):
        im = halo(im, x, y, .15, FOGO, .55)
    return im


def shift():
    peca(["cx_"], (-1.95, .95, .20), rot(4, -26, -7), (.10, -.02, 0), 1.18)
    im = render(.92)
    b = halo(fundo(cor=(84, 104, 184)), .52, .5, .52, (120, 160, 255), .35)
    for y, l in ((.26, .30), (.50, .20), (.74, .28)):                 # rastro da investida
        b = fita(b, [(.01, y + .03), (.18, y + .01), (.18 + l, y)], [0, .035, .05], (96, 130, 214), (206, 222, 255), (24, 34, 84))
    f = vazio()
    for (x, y), g in (((.90, .30), -28), ((.93, .56), 8), ((.86, .80), 34)):    # golpes que param na tampa
        a = np.radians(g)
        d = np.array([np.cos(a), np.sin(a)])
        p0 = np.array([x, y])
        f = fita(f, [p0 + d * .16, p0 + d * .06, p0 - d * .10], [.0, .06, .0])
        for s in (-60, 60, 130, -130):
            c = np.radians(g + s)
            e_ = np.array([np.cos(c), np.sin(c)])
            f = fita(f, [p0 - d * .10 + e_ * .02, p0 - d * .10 + e_ * .10], [.028, 0])
    return halo(junta(b, im, f), .80, .5, .30, AMBAR, .35)


def passiva():
    peca(["caveira", "olho", "bigode", "barba", "tranca", "tufo"], (0, 1.86, .30), rot(9, -20, 0), (.10, -.12, 0), 1.75)
    vela(-.56, .14, 1.7, .3)
    luz("POINT", (-.6, .8, 1.0), 16, (1, .66, .3), .2)
    im = render(.86)
    b = halo(fundo(cor=(70, 82, 150)), .18, .19, .55, FOGO, .95)
    return halo(halo(junta(b, im), .175, .19, .22, FOGO, .6), .175, .19, .10, AMBAR, .5)


def gravar(nome, im):
    im = im.convert("RGB").resize((512, 512), Image.LANCZOS).filter(ImageFilter.UnsharpMask(2, 70, 2))
    y, x = np.mgrid[0:512, 0:512]
    m = np.clip(254.5 - np.hypot(x - 255.5, y - 255.5), 0, 1)
    c = Image.fromarray(np.dstack([np.asarray(im), m * 255]).astype(np.uint8)).resize((256, 256), Image.LANCZOS)
    c.save(os.path.join(SAIDA, f"{HEROI}_{nome}.png"))
    a = np.asarray(c).astype(float)
    g = a[..., :3] @ [.30, .59, .11] * .62
    Image.fromarray(np.dstack([g, g, g, a[..., 3]]).astype(np.uint8)).save(os.path.join(SAIDA, f"{HEROI}_{nome}_pb.png"))


if __name__ == "__main__":
    os.makedirs(SAIDA, exist_ok=True)
    limpar()
    MAT = material()
    for nome, f in (("basico", basico), ("q", q), ("e", e), ("r", r), ("shift", shift), ("passiva", passiva)):
        if len(sys.argv) < 2 or nome in sys.argv[1:]:
            gravar(nome, f())
            print("ícone", nome)
