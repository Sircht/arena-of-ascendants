# Pinta o chão da arena de 105 m. Tudo original, feito por código (nenhuma textura de fora).
#   assets/arena3d/biomas/piso_<bioma>.png  textura que repete a cada 9 m, uma por bioma + piso_caminho
#   assets/arena3d/biomas/atlas_props.png   pinceladas dos props (pedra, folha, madeira, liso)
#   assets/arena3d/biomas/mapa_biomas.png   10 px por metro: R jardim, G gelo, B deserto, A lava (o resto é o centro)
#   assets/arena3d/biomas/mapa_pintura.png  10 px por metro: R trilha, G mancha grande de luz, B sombra de contato
# Uso: python3 ferramentas/mapa/pintar_arena.py   (rode depois de gerar_arena.py, que decide onde fica cada coisa)
# Depois dele rode SEMPRE pintar_jardim.py: é de lá que saem o chão do jardim, a pedra do caminho e a folha.
# ONDE MUDAR: cores nas funções jardim/gelo/deserto/lava/caminho; largura das transições em mapas().
import json, math, os
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter, map_coordinates
from scipy.spatial import cKDTree

R = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
S = R + "/assets/arena3d/biomas/"
T = 1024
rng = np.random.default_rng(105)
cor = lambda h: np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], np.float32) / 255
passo = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
mix = lambda a, b, k: a + (b - a) * k[..., None]


def ruido(sigma, estica=None):
    """Ruído suave que emenda nas bordas, média 0 e desvio 1."""
    r = gaussian_filter(rng.standard_normal((T, T)).astype(np.float32), estica or sigma, mode="wrap")
    return (r - r.mean()) / r.std()


def torce(img, dx, dy):
    y, x = np.mgrid[0:T, 0:T].astype(np.float32)
    c = [y + dy, x + dx]
    if img.ndim == 2:
        return map_coordinates(img, c, order=1, mode="grid-wrap")
    return np.stack([map_coordinates(img[..., k], c, order=1, mode="grid-wrap") for k in range(img.shape[2])], -1)


def placas(n, forca, relax=2):
    """Placas irregulares que emendam: (distância até a junta em px, número da placa, posição relativa)."""
    p = rng.uniform(0, T, (n, 2))
    y, x = np.mgrid[0:T:8, 0:T:8]
    g = np.stack([x.ravel(), y.ravel()], 1)
    for _ in range(relax):
        q = np.concatenate([p + [a, b] for a in (-T, 0, T) for b in (-T, 0, T)])
        k = cKDTree(q).query(g)[1]
        for i in range(n):
            m = k % n == i
            if m.any():
                d = g[m] - p[i]
                p[i] = (p[i] + ((d + T / 2) % T - T / 2).mean(0)) % T
    q = np.concatenate([p + [a, b] for a in (-T, 0, T) for b in (-T, 0, T)])
    y, x = np.mgrid[0:T, 0:T].astype(np.float32)
    x2, y2 = x + ruido(38) * forca + ruido(9) * forca * .22, y + ruido(38) * forca + ruido(9) * forca * .22
    d, k = cKDTree(q).query(np.stack([x2.ravel(), y2.ravel()], 1), k=2)
    a, b = q[k[:, 0]], q[k[:, 1]]
    borda = (d[:, 1] ** 2 - d[:, 0] ** 2) / (2 * np.linalg.norm(a - b, axis=1))
    rel = np.stack([x2.ravel(), y2.ravel()], 1) - a
    return borda.reshape(T, T).astype(np.float32), (k[:, 0] % n).reshape(T, T), rel.reshape(T, T, 2)


def pinceladas(img, n, comp, larg, ang, var=.05, cores=None, alfa=150):
    """Marcas de pincel curtas por cima, seguindo o ângulo local, com emenda nas bordas."""
    im = Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8)).convert("RGB")
    dr = ImageDraw.Draw(im, "RGBA")
    px = np.asarray(im)
    for _ in range(n):
        x, y = rng.integers(0, T, 2)
        a = ang[y, x] + rng.normal(0, .25)
        l, w = comp * rng.uniform(.5, 1.4), larg * rng.uniform(.6, 1.3)
        c = np.array(cores[rng.integers(len(cores))]) * 255 if cores else px[y, x] * (1 + rng.normal(0, var))
        c = tuple(int(v) for v in np.clip(c, 0, 255)) + (alfa,)
        ux, uy = math.cos(a), math.sin(a)
        pts = [(-l / 2, 0), (-l * .2, w / 2), (l * .3, w * .4), (l / 2, 0), (l * .25, -w * .4), (-l * .25, -w / 2)]
        for ox in (-T, 0, T) if x < 60 or x > T - 60 else (0,):
            for oy in (-T, 0, T) if y < 60 or y > T - 60 else (0,):
                dr.polygon([(x + ox + p * ux - q * uy, y + oy + p * uy + q * ux) for p, q in pts], fill=c)
    return np.asarray(im).astype(np.float32) / 255


def acalma(c, k):
    """Tira cor do chão para herói e skill saltarem por cima (alvo do guia: 15 a 35 por cento)."""
    return c.mean(-1, keepdims=True) + (c - c.mean(-1, keepdims=True)) * k


def salva(nome, a):
    a = np.clip(a, 0, 1)
    Image.fromarray((a * 255 + .5).astype(np.uint8)).save(S + nome)
    if a.ndim == 3 and a.shape[2] == 3:
        mx, mn = a.max(-1), a.min(-1)
        print(f"{nome}: saturação média {((mx - mn) / np.maximum(mx, .01)).mean():.0%}, brilho {mx.mean():.2f}")


def jardim():
    e, f = ruido(70), ruido(30)
    a = ruido(90) * 1.2
    c = mix(cor("5f7544"), cor("7a8c4e"), passo(-.7, .5, e + .35 * f))
    c = mix(c, cor("9aa35c"), passo(.55, .85, e + .4 * f + .12 * ruido(6)) * .8)      # clareira de luz
    c = mix(c, cor("4d6540"), passo(.7, 1.1, -e + .5 * ruido(24)) * .7)
    terra = passo(1.35, 1.6, ruido(46) + .16 * ruido(7))
    c = mix(c, cor("8d7350"), terra * .8)
    c = pinceladas(c, 9000, 26, 5, a, .07)
    c = pinceladas(c, 2200, 15, 5, a - 1.3, cores=[cor("8a9a55"), cor("66803f"), cor("a3a964")], alfa=120)
    im = Image.fromarray((c * 255).astype(np.uint8)); dr = ImageDraw.Draw(im, "RGBA")
    for _ in range(26):      # tufinhos de folha larga e flores miúdas
        x, y = rng.integers(40, T - 40, 2)
        for k in range(rng.integers(6, 11)):
            an, l = rng.uniform(0, 6.28), rng.uniform(16, 34)
            ex, ey = x + math.cos(an) * l, y + math.sin(an) * l * .7
            nx, ny = -math.sin(an) * l * .26, math.cos(an) * l * .26
            mx, my = (x + ex) / 2, (y + ey) / 2
            v = rng.uniform(.8, 1.15)
            dr.polygon([(x, y), (mx + nx, my + ny), (ex, ey), (mx - nx, my - ny)], fill=tuple(int(q * v) for q in (66, 92, 56)) + (190,))
            dr.line([(x, y), (ex, ey)], fill=(112, 134, 78, 170), width=2)
    for _ in range(46):
        x, y = rng.integers(8, T - 8, 2); k = (214, 206, 176) if rng.random() < .5 else (206, 180, 88)
        for j in range(5):
            an = j * 1.257; dr.ellipse([x + math.cos(an) * 4 - 3, y + math.sin(an) * 4 - 3, x + math.cos(an) * 4 + 3, y + math.sin(an) * 4 + 3], fill=k + (235,))
        dr.ellipse([x - 2, y - 2, x + 2, y + 2], fill=(150, 110, 50, 255))
    return np.asarray(im).astype(np.float32) / 255


def gelo():
    d, k, rel = placas(11, 34)
    tom = rng.uniform(-1, 1, 11)[k]
    c = mix(cor("93b4cb"), cor("b4cfde"), passo(-1, 1, tom + .5 * ruido(40)))
    c = mix(c, cor("dde8ee"), passo(.3, .8, ruido(60) + .3 * ruido(12)) * .75)         # neve por cima
    c = mix(c, cor("a9b4d2"), passo(.7, 1.2, ruido(55)) * .5)                           # sombra violeta
    luz = np.exp(-((d - 26) / 9) ** 2)
    c = mix(c, cor("e6eff4"), luz * .55)
    larg = 9 + 7 * np.clip(ruido(60), -1, 1.4)
    c = mix(c, cor("7281b4"), 1 - passo(larg * .55, larg * 1.25, d))
    d2, _, _ = placas(26, 40)
    c = mix(c, cor("8ea0c8"), (1 - passo(1.0, 4.5, d2)) * passo(.2, .7, ruido(70)) * .8)
    return pinceladas(c, 7000, 46, 9, ruido(120) * .7 - .8, .028, alfa=120)


def deserto():
    y, x = np.mgrid[0:T, 0:T].astype(np.float32) * math.tau / T
    w = ruido(95) * .85 + ruido(40) * .15
    fase = 3 * y - x + 1.25 * w
    s = (fase / math.tau) % 1.0
    crista = passo(0, .62, s) * (1 - passo(.80, 1.0, s))       # sobe devagar, cai rápido
    c = mix(cor("a98660"), cor("cdae80"), crista)
    c = mix(c, cor("dcc296"), passo(.72, .98, crista + .10 * ruido(9)) * .7)
    c = mix(c, cor("9a7857"), passo(.6, 1.3, ruido(80)) * .35)
    ang = np.arctan2(np.gradient(gaussian_filter(crista, 6, mode="wrap"), axis=1), -np.gradient(gaussian_filter(crista, 6, mode="wrap"), axis=0))
    c = pinceladas(c, 8000, 58, 6, np.nan_to_num(ang) * 0 - .32 + .3 * w, .03, alfa=110)
    im = Image.fromarray((c * 255).astype(np.uint8)); dr = ImageDraw.Draw(im, "RGBA")
    for _ in range(7):
        cx, cy = rng.integers(70, T - 70, 2)
        for _ in range(rng.integers(5, 10)):
            px, py, r = cx + rng.normal(0, 26), cy + rng.normal(0, 18), rng.uniform(5, 13)
            pts = [(px + math.cos(a) * r * rng.uniform(.8, 1.1), py + math.sin(a) * r * .75) for a in np.arange(0, 6.2, .9)]
            dr.polygon([(a + 3, b + 5) for a, b in pts], fill=(110, 84, 60, 130)); dr.polygon(pts, fill=(158, 138, 112, 255))
            dr.polygon([(px + (a - px) * .6 - 1, py + (b - py) * .6 - 2) for a, b in pts], fill=(186, 168, 138, 255))
    return np.asarray(im).astype(np.float32) / 255


def lava():
    d, k, rel = placas(10, 26)
    tom = rng.uniform(-1, 1, 10)[k]
    c = mix(cor("4b474b"), cor("625d5f"), passo(-1.2, 1.2, tom + .7 * ruido(34)))
    c = mix(c, cor("756e6c"), passo(.6, 1.1, ruido(48) + .3 * ruido(8)) * .55)
    c = mix(c, cor("7a706a"), np.exp(-((d - 24) / 8) ** 2) * .5 * passo(-.2, .8, ruido(40)))
    c = mix(c, cor("2b272b"), 1 - passo(7, 19, d))
    c = pinceladas(c, 8000, 40, 11, ruido(110), .045, alfa=125)
    m = passo(.35, .8, ruido(85))                    # só parte das juntas tem brasa
    halo = np.exp(-d / 13) * m
    c = c + halo[..., None] * cor("7a3414") * .55
    fio = (1 - passo(1.2, 3.0 + np.clip(2 + 2.2 * ruido(30), 0, 6), d)) * m
    return mix(mix(c, cor("d8762c"), fio), cor("f2bd62"), (1 - passo(0, 2.4, d)) * m)


def caminho():
    d, k, rel = placas(46, 11, 3)
    tom = rng.uniform(-1, 1, 46)[k]
    c = mix(cor("857d6e"), cor("a59b86"), passo(-1, 1, tom + .35 * ruido(16)))
    luz = passo(-30, 30, -(rel[..., 0] + rel[..., 1]) * .5)
    c = mix(c, cor("bbb099"), np.exp(-((d - 9) / 4) ** 2) * luz * .8)
    c = mix(c, cor("6f685d"), np.exp(-((d - 8) / 5) ** 2) * (1 - luz) * .6)
    c = mix(c, cor("544d42"), 1 - passo(2.5, 6.5, d))
    c = mix(c, cor("6d6a4c"), (1 - passo(3, 13, d)) * passo(.3, .9, ruido(50)) * .7)
    return pinceladas(c, 7000, 22, 7, ruido(60) * 1.5, .05, alfa=110)


def atlas():
    q, out = 512, np.zeros((1024, 1024), np.float32)
    global T
    velho, T = T, q
    pedra = .5 + .055 * ruido(14) + .05 * ruido(4, estica=(2, 9)) + .03 * ruido(2)
    d, _, _ = placas(9, 14)
    pedra -= .16 * (1 - passo(1, 4, d)) * passo(0, .8, ruido(30))
    d, k, rel = placas(120, 5, 1)
    folha = .43 + .16 * passo(2, 9, d) + .10 * rng.uniform(-1, 1, 120)[k] - .004 * rel[..., 1]
    mad = .5 + .09 * ruido(3, estica=(26, 2.2)) + .05 * ruido(3, estica=(40, 5))
    liso = .5 + .035 * ruido(10, estica=(3, 14))
    T = velho
    for i, a in enumerate((pedra, folha, mad, liso)):
        out[(i // 2) * q:(i // 2 + 1) * q, (i % 2) * q:(i % 2 + 1) * q] = np.clip(a, .12, .95)
    salva("atlas_props.png", out)


def mapas():
    lay, kit = json.load(open(R + "/data/mapas3d/arena_definitiva.json")), json.load(open(R + "/data/mapas3d/kit_modular.json"))
    n = 1050
    e = (np.arange(n) + .5) / 10 - 52.5
    x, z = np.meshgrid(e, e)
    r1 = np.random.default_rng(5)
    def solto(s):
        a = gaussian_filter(r1.standard_normal((n, n)), s); return (a / a.std()).astype(np.float32)
    # fronteira entre biomas: serpenteia uns 5 m e tem dentes pequenos de pincel
    wx, wz = x + 4.2 * solto(80) + 1.3 * solto(24) + .25 * solto(4), z + 4.2 * solto(80) + 1.3 * solto(24) + .25 * solto(4)
    k = 1.5
    o, n_ = passo(k, -k, wx), passo(k, -k, wz)
    raio = np.hypot(wx, wz)
    fora = passo(9.0, 14.5, raio + .5 * solto(10))
    b = np.stack([o * n_, (1 - o) * n_, o * (1 - n_), (1 - o) * (1 - n_)], -1) * fora[..., None]
    salva("mapa_biomas.png", b)
    # trilhas: cruz, ronda e desvios para as rampas, com bordas roídas
    d = np.full((n, n), 99.0)
    tx, tz = x + .9 * solto(60) + .35 * solto(9), z + .9 * solto(60) + .35 * solto(9)
    rr = np.hypot(tx, tz)
    d = np.minimum(d, np.abs(rr - 13.6) - 2.0)
    for a in (np.abs(tx), np.abs(tz)):
        d = np.minimum(d, a - 1.9)
    def trecho(pts, larg):
        nonlocal d
        for (x0, z0), (x1, z1) in zip(pts, pts[1:]):
            for s in (1, -1):
                ax, bx = x0 * s, x1 * s
                t = np.clip(((tx - ax) * (bx - ax) + (tz - z0) * (z1 - z0)) / ((bx - ax) ** 2 + (z1 - z0) ** 2), 0, 1)
                d = np.minimum(d, np.hypot(tx - ax - t * (bx - ax), tz - z0 - t * (z1 - z0)) - larg)
    trecho([(-10, -10), (-15.5, -13.5), (-23, -13.5), (-28.5, -16)], 1.1)
    trecho([(-12, -12), (-12, -30), (-13.5, -36)], 1.3)          # Claustro
    trecho([(-12, -27), (-17, -27)], 1.0)
    trecho([(-10, 10), (-17, 15), (-27, 15.5), (-30, 19.5)], 1.1)
    trecho([(-15.5, 13), (-16.2, 19), (-16.2, 29), (-18, 30)], 1.2)       # Bazar
    trecho([(-16.2, 29), (-6, 30), (0, 30)], .8)
    trecho([(0, 41), (-14, 41), (-22, 38), (-33, 38.5)], 1.1)            # Cais
    trecho([(-43.5, 0), (-42, -13), (-37, -14.5), (-28.5, -15)], .8)
    trecho([(-40, -14.5), (-39.5, -31), (-41.5, -38), (-34, -42)], 1.1)  # Vila do Norte
    trecho([(-43.5, 0), (-42, 13), (-36, 15.5), (-30, 17.5)], .8)
    trecho([(-31.5, -37.5), (-33, -41), (-22, -43), (-13, -38)], .8)
    trecho([(-42, 28.5), (-41, 23), (-40, 19), (-41, 13)], 1.1)          # Vila do Sul
    dentro = np.array([[c != " " for c in l] for l in lay["terreno"]])
    trilha = passo(.55, -.55, d)
    # relevo: rampa calçada, topo do platô mais claro e sombra no pé do degrau (lê quem está em cima)
    cel = lambda f: np.kron(np.array([[f(c) for c in l] for l in lay["relevo"]], np.float32), np.ones((n // len(lay["relevo"]),) * 2, np.float32))
    rampa, alto = cel(lambda c: c in "^v<>"), cel(lambda c: c == "1")
    trilha = np.maximum(trilha, passo(.35, .65, gaussian_filter(rampa, 4) + .06 * solto(5)))
    sobe = np.maximum(alto, rampa)
    pe = np.clip(gaussian_filter(sobe, 7) * 2.0, 0, 1) * (1 - sobe)
    # sombra de contato: embaixo e ao redor de tudo que tem corpo, e a copa das árvores
    somb = np.zeros((n, n), np.float32)
    for pid, px, pz, rot in lay["pecas"]:
        p = kit["pecas"][pid]
        for cx, cz, l, q in p["colisao"] or [[0, 0, p["tam"][0] * .8, p["tam"][2] * .8]]:
            if rot in (90, 270):
                cx, cz, l, q = (-cz if rot == 90 else cz), (cx if rot == 90 else -cx), q, l
            elif rot == 180:
                cx, cz = -cx, -cz
            dd = np.hypot(np.maximum(abs(x - px - cx - .15) - l / 2, 0), np.maximum(abs(z - pz - cz - .25) - q / 2, 0))
            somb = np.maximum(somb, np.exp(-(dd / .55) ** 1.3) * (.9 if p["colisao"] else .55))
        if pid == "arvore_g":
            somb = np.maximum(somb, .5 * passo(3.0, 1.0, np.hypot(x - px - .9, z - pz - 1.0) + .35 * solto(8)))
    luz = .46 + .11 * solto(70) + .06 * solto(26) + .28 * gaussian_filter(alto, 5) + rampa * (.6 * gaussian_filter(alto, 18) - .1)
    somb = np.maximum(somb, .95 * pe)
    salva("mapa_pintura.png", np.stack([trilha, luz, somb], -1))
    # minimapa: as mesmas manchas, chapadas, com trilha, água, platô e cobertura (276 px = 2x o tamanho na tela)
    cor = {"j": (112, 134, 74), "g": (150, 176, 206), "d": (190, 154, 110), "l": (78, 62, 84), "c": (176, 158, 124)}
    f = sum(b[..., k, None] * np.array(cor[q]) for k, q in enumerate("jgdl")) + (1 - b.sum(-1))[..., None] * np.array(cor["c"])
    f = f + (np.array(cor["c"]) * .5 + f * .5 - f) * trilha[..., None]
    f *= (1 + .22 * alto + .1 * rampa)[..., None]
    borda = np.clip(gaussian_filter(sobe, 2.5) * (1 - gaussian_filter(sobe, 2.5)) * 4, 0, 1) * (1 - rampa)
    f *= (1 - .45 * borda)[..., None]
    chao = np.array([[c for c in l] for l in lay["terreno"]])
    chao = chao.repeat(n // len(lay["terreno"]), 0).repeat(n // len(lay["terreno"]), 1)
    f[chao == "~"] = (52, 118, 128)
    for pid, px, pz, rot in lay["pecas"]:
        p = kit["pecas"][pid]
        for cx, cz, l, q in p["colisao"]:
            if rot in (90, 270):
                cx, cz, l, q = (-cz if rot == 90 else cz), (cx if rot == 90 else -cx), q, l
            elif rot == 180:
                cx, cz = -cx, -cz
            f[(abs(x - px - cx) < l / 2) & (abs(z - pz - cz) < q / 2)] *= .42 if p["altura"] >= 1.3 else .7
    alfa = (gaussian_filter((chao != " ").astype(np.float32), 6) > .5) * 255.
    Image.fromarray(np.dstack([np.clip(f, 0, 255), alfa]).astype(np.uint8), "RGBA").resize((276, 276), Image.LANCZOS).save(S + "minimapa.png")


if __name__ == "__main__":
    import sys
    if "--so-mapas" in sys.argv:    # mudou só a disposição: repinta trilha, sombra e minimapa
        mapas()
        sys.exit()
    for f in (jardim, gelo, deserto, lava, caminho):
        salva(f"piso_{f.__name__}.png", acalma(f(), {jardim: .8, deserto: .84}.get(f, 1)))
    atlas()
    mapas()
