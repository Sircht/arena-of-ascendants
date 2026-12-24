# Pinta o chão e o minimapa das Ilhas Partidas (modo Disputa das Runas). Tudo original, feito por código.
#   assets/arena3d/runas/pintura_runas.png  10 px por metro: R trilha, G mancha grande de luz, B sombra de contato e beirada
#   assets/arena3d/runas/minimapa.png       imagem do minimapa
# Lê data/mapas3d/ilhas_runas.json (o mesmo arquivo que arena3d/mapa_runas.gd usa para montar e colidir).
# Uso: python3 ferramentas/mapa/pintar_runas.py
import json, os
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt, gaussian_filter

R = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
S = R + "/assets/arena3d/runas/"
L = json.load(open(R + "/data/mapas3d/ilhas_runas.json", encoding="utf-8"))
KIT = json.load(open(R + "/data/mapas3d/kit_modular.json", encoding="utf-8"))["pecas"]
PX = 10
LARG, PROF = L["celulas"][0] * 1.5, L["celulas"][1] * 1.5
W, H = int(LARG * PX), int(PROF * PX)
rng = np.random.default_rng(77)
passo = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


def curva(pontos, partes=8):
    """Catmull-Rom fechada: a mesma conta de mapa_runas.gd contorno()."""
    p = np.array(pontos, float)
    n, out = len(p), []
    for i in range(n):
        a, b, c, d = p[i - 1], p[i], p[(i + 1) % n], p[(i + 2) % n]
        for k in range(partes):
            t = k / partes
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out)


def contorno(il):
    if "circulo" in il:
        x, z, r = il["circulo"]
        a = np.arange(48) / 48 * 2 * np.pi
        return np.stack([x + r * np.cos(a), z + r * np.sin(a)], 1)
    return curva(il["pontos"]) if il["suave"] else np.array(il["pontos"], float)


ilhas = [(il["tipo"], contorno(il) * s) for il in L["metade_ilhas"] for s in (1, -1)]
ilhas += [(il["tipo"], contorno(il)) for il in L["ilhas_centrais"]]
pontes = [[x * s, z * s, l, p, d] for x, z, l, p, d in L["metade_pontes"] for s in (1, -1)]
pecas = [[i, x * s, z * s, (r + (180 if s < 0 else 0)) % 360] for i, x, z, r in L["metade_pecas"] for s in (1, -1)]


def tela(k=1):
    return Image.new("L", (W * k, H * k), 0)


def px(p, k=1):
    return [((x + LARG / 2) * PX * k, (z + PROF / 2) * PX * k) for x, z in p]


def caixa(x, z, l, p, k=1):
    return px([[x - l / 2, z - p / 2], [x + l / 2, z + p / 2]], k)


def mascara(desenhar, k=1):
    im = tela(k)
    desenhar(ImageDraw.Draw(im))
    return np.asarray(im, np.float32) / 255


chao = mascara(lambda d: [d.polygon(px(p), fill=255) for _, p in ilhas])
passa = mascara(lambda d: [d.polygon(px(p), fill=255) for _, p in ilhas] + [d.rectangle([*caixa(*b[:4])[0], *caixa(*b[:4])[1]], fill=255) for b in pontes])

# trilhas: da base para as pontes, das pontes para as runas (metade; a outra metade é a cópia girada)
b0, r0 = L["bases"][0], L["runas"][1]
linhas = [[b0, [-15, -18.5], [-9, -17], [-1, -17], [4, -16], [10, -17.5], r0],
          [b0, [-24, -15], [-28.5, -6], [-27, 3], [-21.5, 6.6]],
          [[4, -16], [2.4, -9.5], [0, 0]], [[4, -16], [0.4, -23], [0.4, -28], [0, -36]],
          [r0, [18, -14], [15.5, -8.5], [21, -6.6]], [[-27, 3], [-34, 9.5], [-41, 7]]]


def trilhas(d):
    for li in linhas:
        for s in (1, -1):
            c = np.array(li, float) * s
            fino = curva(np.concatenate([c, c[::-1][1:-1]]), 12)
            d.line(px(fino), fill=255, width=int(2.7 * PX), joint="curve")
    for x, z in L["runas"]:
        d.ellipse([*caixa(x, z, 9.5, 9.5)[0], *caixa(x, z, 9.5, 9.5)[1]], fill=255)
    for x, z in L["bases"]:
        d.ellipse([*caixa(x, z, 11, 11)[0], *caixa(x, z, 11, 11)[1]], fill=255)


def ruido(s):
    r = gaussian_filter(rng.standard_normal((H, W)).astype(np.float32), s)
    r = (r - r.mean()) / r.std()
    return (r + r[::-1, ::-1]) / 1.41          # igual nos dois lados


trilha = gaussian_filter(mascara(trilhas), 5)
trilha = np.clip(trilha + 0.10 * ruido(6) * trilha, 0, 1)
luz = np.clip(0.5 + 0.17 * ruido(55) + 0.08 * ruido(18), 0, 1)

contato = np.zeros((H, W), np.float32)
im = tela()
d = ImageDraw.Draw(im)
for i, x, z, r in pecas:
    for cx, cz, l, p in KIT[i]["colisao"]:
        a = np.deg2rad(r)
        ox, oz = cx * np.cos(a) - cz * np.sin(a), cx * np.sin(a) + cz * np.cos(a)
        if r % 180:
            l, p = p, l
        q = caixa(x + ox, z + oz, l + 0.8, p + 0.8)
        d.rectangle([*q[0], *q[1]], fill=255)
contato = gaussian_filter(np.asarray(im, np.float32) / 255, 5) * 0.8
beira = distance_transform_edt(passa > 0.5) / PX
sombra = np.clip(np.maximum(contato, 0.75 * (1 - passo(0.0, 1.5 + 0.35 * ruido(7), beira))), 0, 1)

os.makedirs(S, exist_ok=True)
Image.fromarray((np.stack([trilha, luz, sombra], -1) * 255).astype(np.uint8)).save(S + "pintura_runas.png")

# ---------------------------------------------------------------- minimapa (quadrado; o jogo estica pelo HALF3D)
cor = lambda h: np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], np.float32)
ceu = cor("26406b")[None, None] * np.ones((H, W, 1), np.float32)
ceu = ceu * (1 + 0.10 * np.clip(ruido(28), -2, 2))[..., None]
sombra_ilha = gaussian_filter(np.roll(passa, (26, 8), (0, 1)), 9)[..., None]
img = ceu * (1 - 0.55 * sombra_ilha)
for tipo, topo in (("jardim", cor("6f9a4a")), ("ruina", cor("d9b57c")), ("gelo", cor("a9c8e8")), ("lava", cor("5a3f58"))):
    m = mascara(lambda d: [d.polygon(px(p), fill=255) for t, p in ilhas if t == tipo])[..., None]
    base = topo * (0.86 + 0.28 * luz)[..., None]
    base = base * (1 - 0.45 * trilha[..., None]) + cor("c9b48e" if tipo == "jardim" else "a87f52") * 0.45 * trilha[..., None]
    img = img * (1 - m) + base * m
p = mascara(lambda d: [d.rectangle([*caixa(*b[:4])[0], *caixa(*b[:4])[1]], fill=255) for b in pontes])[..., None] * (1 - chao[..., None])
img = img * (1 - p) + cor("8c6a48") * p
borda = np.clip(1 - np.abs(beira - 0.35) / 0.55, 0, 1)[..., None] * (passa[..., None] > 0.5)
img = img * (1 - 0.75 * borda) + cor("3a2a22") * 0.75 * borda
img = img * (1 - 0.5 * contato[..., None])
Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).resize((512, 512), Image.LANCZOS).save(S + "minimapa.png")
print("ok", W, H, "area andavel m2:", int(passa.sum() / PX ** 2))
