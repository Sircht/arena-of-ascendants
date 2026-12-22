"""Corpo do Daiken: parte do modelo aprovado (mesma identidade e pintura) e corrige proporção,
faixas, mão espiritual e tecido. Onde mudar: ESCALA (proporção por osso) e FITAS (faixas)."""
import io
import numpy as np
from scipy.spatial import cKDTree
from PIL import Image, ImageDraw, ImageFilter
from glb_io import Glb
import mao

v = lambda *a: np.array(a, float)
unit = lambda a: a / max(1e-9, np.linalg.norm(a))
DEDOS = ["Indicador", "Medio", "Anelar", "Minimo", "Polegar"]

# escala no eixo LOCAL do osso: (largura, comprimento, fundura). O comprimento também afasta os filhos.
ESCALA = {
    "Peito": (1.14, 1.0, 1.06), "Coluna": (1.05, 1.0, 1.02),
    "Clavicula": (1.12, 1.10, 1.12), "Braco": (1.26, 1.0, 1.26), "Antebraco": (1.28, 1.05, 1.28),
    "Pulso": (1.30, 1.10, 1.30), "Palma": (1.34, 1.34, 1.34), "Dedo": (1.34, 1.34, 1.34),
    "Coxa": (1.08, 1.02, 1.08), "Canela": (1.12, 1.02, 1.12), "Pe": (1.16, 1.16, 1.16), "DedosPe": (1.16, 1.16, 1.16),
    "Cabeca": (0.93, 0.84, 0.93), "Pescoco": (1.1, 0.95, 1.1),
}
# faixas de tecido: osso-pai, raiz (no corpo novo), direção, comprimento, larguras, elos
FITAS = {
    "cape_bandana_a": dict(pai="Cabeca", raiz=v(-.30, 2.83, -.02), dir=v(-.55, -.18, -.95), comp=.98, larg=(.15, .27), lado=v(.12, 1, .1)),
    "cape_bandana_b": dict(pai="Cabeca", raiz=v(-.30, 2.80, -.03), dir=v(-.85, -.50, -.70), comp=.74, larg=(.13, .23), lado=v(.3, 1, -.1)),
    "skirt_faixa_l": dict(pai="Quadril", raiz=v(.085, 1.55, .395), dir=v(.10, -1, .06), comp=.80, larg=(.17, .25), lado=v(-1, 0, 0)),
    "skirt_faixa_r": dict(pai="Quadril", raiz=v(-.095, 1.55, .395), dir=v(-.10, -1, .08), comp=.64, larg=(.17, .25), lado=v(-1, 0, 0)),
}
ELOS = 3


def mat(q, t):
    x, y, z, w = np.asarray(q, float) / np.linalg.norm(q)
    M = np.eye(4)
    M[:3, :3] = [[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                 [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                 [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]
    M[:3, 3] = t
    return M


class Esqueleto:
    """nomes em ordem pai -> filho; R e P são a pose de descanso no mundo."""
    def __init__(self):
        self.nomes, self.pai, self.R, self.P = [], {}, {}, {}

    def por(self, n, pai, R, P):
        self.nomes.append(n)
        self.pai[n], self.R[n], self.P[n] = pai, R, np.asarray(P, float)


def tipo_osso(n):
    n = n.replace("FX_", "")
    b = n.split(".")[0]
    return "Dedo" if b in DEDOS else b


def carregar(dados):
    g = Glb(dados)
    js = g.js
    nos = js["nodes"]
    pai = {c: i for i, n in enumerate(nos) for c in n.get("children", [])}
    M = {}

    def mundo(i):
        if i not in M:
            n = nos[i]
            L = mat(n.get("rotation", [0, 0, 0, 1]), n.get("translation", [0, 0, 0]))
            M[i] = (mundo(pai[i]) if i in pai else np.eye(4)) @ L
        return M[i]
    joints = js["skins"][0]["joints"]
    nome = lambda i: nos[i]["name"]
    velho = {nome(i): mundo(i) for i in joints}
    vpai = {nome(i): nome(pai[i]) if pai[i] in joints else None for i in joints}
    ordem, falta = [], [nome(i) for i in joints]
    while falta:
        for n in list(falta):
            if vpai[n] is None or vpai[n] in ordem:
                ordem.append(n)
                falta.remove(n)
    fora = lambda n: n.startswith(("Bandana", "Pano", "FX_")) or tipo_osso(n) == "Dedo"
    E = Esqueleto()
    novo, S = {}, {}
    for n in ordem:
        s = np.diag(ESCALA.get(tipo_osso(n), (1, 1, 1)))
        A = velho[n]
        p = vpai[n]
        P = A[:3, 3].copy()
        if p:
            B = velho[p]
            P = novo[p] + B[:3, :3] @ S[p] @ B[:3, :3].T @ (A[:3, 3] - B[:3, 3])
        novo[n], S[n] = P, s
        if not fora(n):
            E.por(n, vpai[n], A[:3, :3], P)
    # pés no chão depois da escala
    chao = min(novo["DedosPe.L"][1], novo["DedosPe.R"][1]) - velho["DedosPe.L"][1, 3] * 1.16
    for n in novo:
        if n != "Raiz":
            novo[n] = novo[n] - v(0, chao, 0)
    for n in E.nomes:
        E.P[n] = novo[n]
    E.mao, E.dentro = {}, {}
    for s in "LR":                            # direção dos dedos e palma no descanso, medidas na mão antiga
        f = unit(novo["Medio.1." + s] - novo["Pulso." + s])
        c = novo["Medio.3." + s] - novo["Medio.1." + s]
        E.mao[s] = (f, unit(c - f * (c @ f)))
        E.dentro[s] = unit(novo["Indicador.1." + s] - novo["Minimo.1." + s])
    # deformação de cada osso: descanso velho -> descanso novo com escala
    D = {}
    for n in ordem:
        A = velho[n]
        X = np.eye(4)
        X[:3, :3] = A[:3, :3] @ S[n] @ A[:3, :3].T
        X[:3, 3] = novo[n] - X[:3, :3] @ A[:3, 3]
        D[n] = X
    pecas = []
    jn = [nome(i) for i in joints]
    for m in js["meshes"]:
        for p in m["primitives"]:
            at = p["attributes"]
            w = g.ler(at["WEIGHTS_0"]).astype(float)
            w /= w.sum(1, keepdims=True)
            pecas.append(dict(malha=m["name"], mat=js["materials"][p["material"]]["name"], pos=g.ler(at["POSITION"]).astype(float), nor=g.ler(at["NORMAL"]).astype(float),
                              uv=g.ler(at["TEXCOORD_0"]).astype(float) if "TEXCOORD_0" in at else None,
                              j=[[jn[k] for k in l] for l in g.ler(at["JOINTS_0"])], w=w, tri=g.ler(p["indices"]).reshape(-1, 3).astype(int)))
    imgs = {i["name"]: Image.open(io.BytesIO(g.imagem(k))).convert("RGB") for k, i in enumerate(js["images"])}
    for q in pecas:
        X = np.stack([[D[n] for n in l] for l in q["j"]])
        M4 = np.einsum("vk,vkab->vab", q["w"], X)
        q["pos"] = np.einsum("vab,vb->va", M4[:, :3, :3], q["pos"]) + M4[:, :3, 3]
        nn = np.einsum("vab,vb->va", np.linalg.inv(M4[:, :3, :3]).transpose(0, 2, 1), q["nor"])
        q["nor"] = nn / np.linalg.norm(nn, axis=1, keepdims=True)
    return E, pecas, imgs, js


def tira(q, fica):
    """fica só com os triângulos em que os três vértices passam no filtro."""
    t = q["tri"][fica[q["tri"]].all(1)]
    us, inv = np.unique(t, return_inverse=True)
    for k in ("pos", "nor", "w"):
        q[k] = q[k][us]
    if q["uv"] is not None:
        q["uv"] = q["uv"][us]
    q["j"] = [q["j"][i] for i in us]
    q["tri"] = inv.reshape(-1, 3)


def peca(mat, pos, nor, uv, j, w, tri, malha="Daiken_corpo_roupa"):
    w = np.asarray(w, float)
    return dict(malha=malha, mat=mat, pos=np.asarray(pos, float), nor=np.asarray(nor, float), uv=None if uv is None else np.asarray(uv, float), j=j, w=w / w.sum(1, keepdims=True), tri=np.asarray(tri, int))


def fita(E, nome, c):
    """Faixa de tecido em grade, dois lados com espessura, presa em três elos (1 raiz, 3 ponta)."""
    d, L = unit(c["dir"]), c["comp"]
    lado = unit(c["lado"] - d * (c["lado"] @ d))
    n = np.cross(lado, d)
    elos = [f"{nome}_{i + 1}" for i in range(ELOS)]
    for i, b in enumerate(elos):
        E.por(b, c["pai"] if i == 0 else elos[i - 1], np.eye(3), c["raiz"] + d * L * i / ELOS)
    nu, nv = 5, 13
    pos, nor, uv, js, ws, tri = [], [], [], [], [], []
    for face in (1, -1):
        for iv in range(nv):
            t = iv / (nv - 1)
            larg = c["larg"][0] + (c["larg"][1] - c["larg"][0]) * t ** .8
            for iu in range(nu):
                s = iu / (nu - 1) - .5
                ponta = .13 * (1 - abs(s) * 2) * (t > .99)        # barra em ponta, como na arte oficial
                dobra = .035 * np.sin(s * 7 + t * 3) * (1 - .3 * t)
                pos.append(c["raiz"] + d * (t * L + ponta) + lado * s * larg + n * (dobra + face * .010))
                nor.append(unit(n * face + lado * -np.cos(s * 7 + t * 3) * .35 * face))
                uv.append((iu / (nu - 1), t))
                x = np.clip(t * ELOS - .5, 0, ELOS - 1)
                k = int(min(x, ELOS - 2))
                js.append([elos[k], elos[k + 1], elos[0], elos[0]])
                ws.append([1 - (x - k), x - k, 0, 0])
    m = nu * nv
    for f in (0, 1):
        for iv in range(nv - 1):
            for iu in range(nu - 1):
                a = f * m + iv * nu + iu
                q = [(a, a + nu, a + 1), (a + 1, a + nu, a + nu + 1)]
                tri += q if f else [x[::-1] for x in q]
    borda = [iu for iu in range(nu)]
    contorno = [iv * nu for iv in range(nv)] + [(nv - 1) * nu + iu for iu in borda[1:]] + [iv * nu + nu - 1 for iv in range(nv - 2, -1, -1)]
    for a, b in zip(contorno, contorno[1:]):
        tri += [(a, b, a + m), (b, b + m, a + m)]
    P, T = np.array(pos), np.array(tri)
    # confere o lado de fora pela normal
    g = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
    vira = np.einsum("ij,ij->i", g, np.array(nor)[T].sum(1)) < 0
    T[vira] = T[vira][:, ::-1]
    return peca("daiken_faixa_pintada", P, nor, uv, js, ws, T)


def aro(E, y, raio, alt, esp, osso="Cabeca"):
    """Aro de ferro do balde, com quina chanfrada."""
    n = 28
    perfil = [(raio(y - alt) + .002, y - alt), (raio(y - alt * .7) + esp, y - alt * .7), (raio(y + alt * .7) + esp, y + alt * .7), (raio(y + alt) + .002, y + alt)]
    pos, nor, tri = [], [], []
    for i in range(n):
        a = 2 * np.pi * i / n
        for k, (r, yy) in enumerate(perfil):
            pos.append((np.sin(a) * r, yy, np.cos(a) * r))
            nor.append(unit(v(np.sin(a), (-.8, -.15, .3, .9)[k], np.cos(a))))
    for i in range(n):
        for k in range(3):
            a, b = i * 4 + k, ((i + 1) % n) * 4 + k
            tri += [(a, b, a + 1), (b, b + 1, a + 1)]
    return peca("daiken_ferro_balde", pos, nor, None, [[osso] * 4] * len(pos), [[1, 0, 0, 0]] * len(pos), tri, "Daiken_balde")


def rebites(E, y, raio, r, n=9, osso="Cabeca"):
    pos, nor, tri = [], [], []
    for i in range(n):
        a = 2 * np.pi * (i + .5) / n
        fora = v(np.sin(a), 0, np.cos(a))
        lado, cima = v(np.cos(a), 0, -np.sin(a)), v(0, 1, 0)
        c = fora * (raio(y) + .012) + v(0, y, 0)
        base = len(pos)
        pos.append(c + fora * r * .8)
        nor.append(fora)
        for anel, (rr, h) in enumerate(((.65, .55), (1, 0))):
            for k in range(8):
                b = 2 * np.pi * k / 8
                u = lado * np.cos(b) + cima * np.sin(b)
                pos.append(c + u * r * rr + fora * r * h)
                nor.append(unit(u * (.7 if anel == 0 else 1) + fora * .6))
        for k in range(8):
            q = (k + 1) % 8
            tri += [(base, base + 1 + k, base + 1 + q), (base + 1 + k, base + 9 + k, base + 9 + q), (base + 1 + k, base + 9 + q, base + 1 + q)]
    return peca("daiken_filete_dourado_v2", pos, nor, None, [[osso] * 4] * len(pos), [[1, 0, 0, 0]] * len(pos), tri, "Daiken_balde")


def braco_espiritual(E, lado):
    """Manga de energia: sai do antebraço enfaixado e abre até a mão espiritual. É ela que liga a mão
    ao corpo: um lado preso no antebraço, o outro na mão, então estica e engrossa sem soltar."""
    a, b = E.P["Antebraco." + lado], E.P["Pulso." + lado]
    d = unit(b - a)
    L = np.linalg.norm(b - a)
    x = unit(np.cross(d, v(0, 0, 1)))
    z = np.cross(x, d)
    n, aneis = 12, 9
    pos, nor, uv, js, ws, tri = [], [], [], [], [], []
    for k in range(aneis):
        t = k / (aneis - 1)
        r = .118 + .035 * np.sin(np.pi * t) - .012 * t
        for i in range(n):
            g = 2 * np.pi * i / n
            u = x * np.cos(g) + z * np.sin(g)
            pos.append(a + d * L * (.18 + .92 * t) + u * r)
            nor.append(u)
            uv.append((i / n, t * .5))
            w = np.clip((t - .25) / .75, 0, 1)
            w = w * w * (3 - 2 * w)
            js.append(["Antebraco." + lado, "FX_Pulso." + lado, "Raiz", "Raiz"])
            ws.append([1 - w, w, 0, 0])
    for k in range(aneis - 1):
        for i in range(n):
            q = (i + 1) % n
            a_, b_, c_, d_ = k * n + i, k * n + q, (k + 1) * n + i, (k + 1) * n + q
            tri += [(a_, b_, c_), (b_, d_, c_)]
    P, T = np.array(pos), np.array(tri)
    g = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
    vira = np.einsum("ij,ij->i", g, np.array(nor)[T].sum(1)) < 0
    T[vira] = T[vira][:, ::-1]
    return peca("Espirito | mao", P, nor, uv, js, ws, T, "Daiken_mao_espiritual")


def por_mao(E, s, pre, esc, passo, mat, malha):
    """Mão aberta de mao.py presa no pulso. pre "" = mão de carne, "FX_" = mão espiritual, com o mesmo gesto."""
    V, N, T, nomes, W, J = mao.malha(passo)
    f, n = E.mao[s]
    lado = np.cross(f, n)                      # para o lado do mindinho
    M = np.stack([lado if s == "L" else -lado, f, n], 1)
    if E.dentro[s] @ M[:, 0] > 0:
        M[:, 0] *= -1
    o = E.P["Pulso." + s]
    if pre:
        E.por("FX_Pulso." + s, "Raiz", np.eye(3), o)
        E.por("FX_Palma." + s, "FX_Pulso." + s, np.eye(3), o + f * .08)
    for d in DEDOS:
        for k in range(3):
            E.por(f"{pre}{d}.{k + 1}.{s}", f"{pre}Palma.{s}" if k == 0 else f"{pre}{d}.{k}.{s}", np.eye(3), o + M @ J[d][k] * esc)
    P, NN = o + V @ M.T * esc, N @ M.T
    g = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
    if np.einsum("ij,ij->", g, NN[T].sum(1)) < 0:
        T = T[:, ::-1]
    t = np.clip((V[:, 1] + .1) / .7, 0, 1)
    if pre:
        uv = np.stack([V[:, 0] * 1.6 + .5, .5 + .5 * t], 1)
    else:                                       # pintura da pele: metade de cima costas da mão, de baixo palma
        uv = np.stack([np.clip(V[:, 0] + .5, .02, .98), np.clip(t * .47 + .015, 0, .49)], 1)
        uv[:, 1] += np.where(N[:, 2] > 0, .5, 0)
    return peca(mat, P, NN, uv, [[f"{pre}{x}.{s}" for x in l] for l in nomes], W, T, malha)


def textura_pele():
    """Mão pintada: costas com nó dos dedos marcado em cima, palma mais clara embaixo."""
    N = 256
    y, x = np.mgrid[0:N, 0:N] / N
    t = (y % .5) * 2
    palma = y >= .5
    s, m, c = v(120, 52, 34), v(196, 108, 74), v(236, 158, 112)
    k = np.clip(.62 - .30 * t + .10 * np.sin(x * 40), 0, 1)
    for no, f in ((.50, .30), (.66, .22), (.78, .18)):
        k -= f * np.exp(-((t - no) / .016) ** 2)
        k += f * .6 * np.exp(-((t - no - .035) / .02) ** 2)
    k = np.where(palma, k * .55 + .42, k)
    k -= .45 * np.exp(-((t - .02) / .12) ** 2)
    k = np.clip(k, 0, 1)[..., None]
    cor = np.where(k < .5, s + (m - s) * k * 2, m + (c - m) * (k * 2 - 1))
    return Image.fromarray(np.clip(cor, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1))


def textura_faixa():
    """Tecido azul da arte oficial: dobras largas e barra dourada em V na ponta."""
    W, H = 128, 512
    y, x = np.mgrid[0:H, 0:W] / v(H, W)[:, None, None]
    dobra = .5 + .5 * np.sin(x * 9 + np.sin(y * 5) * 1.4) * .7
    base = v(24, 44, 150)[None, None] + (v(58, 104, 236) - v(24, 44, 150))[None, None] * dobra[..., None]
    base *= (1.08 - .28 * (1 - y))[..., None]
    im = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(im)
    for esp, cor in ((17, (22, 30, 84)), (11, (226, 164, 44))):
        d.line([(12, 0), (12, H - 90), (W // 2, H - 34), (W - 12, H - 90), (W - 12, 0)], fill=cor, width=esp, joint="curve")
    d.line([(9, 0), (9, H - 88)], fill=(255, 214, 110), width=3)
    return im.filter(ImageFilter.GaussianBlur(.8))


def pintar(imgs, pecas):
    """Puxa a pintura para a arte oficial: madeira mais clara e quente, sem mexer no desenho."""
    cor = imgs["Pintura_4K"]
    W, H = cor.size
    m = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(m)
    for q in pecas:
        if q["malha"].startswith(("01_balde", "Daiken_balde")) and q["mat"] == "daiken_pintura_handpainted":
            for t in q["uv"][q["tri"]] % 1.0:
                d.polygon([(a * W, b * H) for a, b in t], fill=255, outline=255)
    m = m.filter(ImageFilter.GaussianBlur(2))
    claro = cor.point([min(255, int((i / 255) ** .80 * 255 * f)) for f in (1.18, 1.02, .86) for i in range(256)])
    imgs["Pintura_4K"] = Image.composite(claro, cor, m)


def montar(dados):
    E, pecas, imgs, js = carregar(dados)
    for q in pecas:
        w = q["w"]
        dom = [l[k] for l, k in zip(q["j"], w.argmax(1))]
        # faixas velhas saem (a ponta ficava dura); entram as novas com três elos
        velha = np.array([any(n.startswith(("Bandana", "Pano")) and a > .05 for n, a in zip(l, x)) for l, x in zip(q["j"], w)])
        if velha.any():
            tira(q, ~velha)
            w = q["w"]
        q["j"] = [["Raiz" if n.startswith(("Bandana", "Pano")) else n for n in l] for l in q["j"]]
        if q["mat"].startswith("daiken_filete"):
            q["pos"] += q["nor"] * .010      # o filete ficava meio enterrado no pano e lia tracejado
            if q["mat"] == "daiken_filete_dourado":
                tira(q, q["pos"][:, 1] > 1.50)     # filetes que pendiam da faixa velha
        if q["mat"].startswith("Olhos"):
            for s in (-1, 1):
                k = q["pos"][:, 0] * s > 0
                c = q["pos"][k].mean(0)
                q["pos"][k] = c + (q["pos"][k] - c) * v(1.3, 1.25, 1.0) + v(0, 0, .012)
    pecas = [q for q in pecas if not q["mat"].startswith("Espirito")]     # a mão antiga (bola com dedos finos) sai
    for q in pecas:                          # a mão de carne antiga também: palma em bola e dedos finos
        mao_ = np.array([sum(a for n, a in zip(l, x) if tipo_osso(n) in ("Palma", "Dedo")) for l, x in zip(q["j"], q["w"])]) > .5
        if mao_.any():
            tira(q, ~mao_)
        q["j"] = [["Palma." + n[-1] if tipo_osso(n) == "Dedo" else n for n in l] for l in q["j"]]
    # pele por baixo do pano entra um pouco: ela furava a manga azul no ombro
    pano = [q for q in pecas if q["mat"] == "daiken_roupa_azul_handpainted_v2" and not q["malha"].startswith("01")]
    for q in pano + [q for q in pecas if q["mat"] == "daiken_filete_dourado_v2" and not q["malha"].startswith("01")]:
        q["pos"] += q["nor"] * .022
    arv = cKDTree(np.concatenate([q["pos"] for q in pano]))
    for q in pecas:
        if q["mat"] == "daiken_pintura_handpainted" and not q["malha"].startswith("01"):
            perto, _ = arv.query(q["pos"])
            q["pos"] -= q["nor"] * (.065 * np.clip((.13 - perto) / .06, 0, 1))[:, None]
    for s in "LR":
        pecas.append(por_mao(E, s, "", .74, .026, "daiken_mao_pintada", "Daiken_corpo_roupa"))
        pecas.append(por_mao(E, s, "FX_", .84, .021, "Espirito | mao", "Daiken_mao_espiritual"))
    pecas += [braco_espiritual(E, s) for s in "LR"]
    balde = [q for q in pecas if q["mat"] == "daiken_pintura_handpainted" and q["malha"].startswith("01_balde")][0]["pos"]

    def raio(y):
        k = abs(balde[:, 1] - y) < .06
        return np.percentile(np.hypot(balde[k, 0], balde[k, 2]), 97)
    y0, y1 = balde[:, 1].min(), balde[:, 1].max()
    for y in (y0 + .10, y1 - .055):
        ys = np.linspace(y - .05, y + .05, 5)
        rs = [raio(k) for k in ys]
        f = lambda k, ys=ys, rs=rs: float(np.interp(k, ys, rs))
        pecas += [aro(E, y, f, .042, .020), rebites(E, y, lambda k, f=f: f(k) + .008, .026)]
    for n, c in FITAS.items():
        pecas.append(fita(E, n, c))
    pintar(imgs, pecas)
    imgs["faixa"], imgs["pele_mao"], imgs["ferro"] = textura_faixa(), textura_pele(), Image.new("RGB", (8, 8), (58, 44, 46))
    E.topo = y1
    return E, pecas, imgs, js
