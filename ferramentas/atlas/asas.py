"""Gera as peças modulares do Atlas Alpha: assets/atlas/3d/asas_alpha.glb e halo_alpha.glb.
Não abre nem reescreve atlas_alpha.glb: as peças só se prendem ao osso "torso" dele (arena3d/pecas_atlas.gd).
Uso: python ferramentas/atlas/asas.py          Precisa de: numpy, scipy e pillow.
Coordenadas em metros, a partir do osso torso: X para o lado direito dele, Y para cima, frente em +Z.
Onde mudar a forma: PENAS, COBERTAS, RAIZ_ASA. Onde mudar abrir e fechar: data/pecas_atlas.json."""
import json
import os
import struct
import sys
import numpy as np
from scipy import ndimage
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb import Escritor, png
from modelo import RAIZ
from pintura import HEX, SKINS

PASTA = os.path.join(RAIZ, "assets/atlas/3d")
POSE = json.load(open(os.path.join(RAIZ, "data/pecas_atlas.json"), encoding="utf-8"))["asas"]
COR = SKINS["alpha"]                      # mesma paleta da pedra, do ouro e do veio aprovados
TAM, FAIXA = 1024, 120                    # textura: 6 faixas de pena em cima, amostras lisas embaixo

RAIZ_ASA = np.array([.64, .52, -.92])     # dobradiça da asa, atrás do alcance dos braços
VARRE = 22                                # graus que a asa abre para trás
DEITA = 30                                # graus que o alto da asa deita para trás: a câmera de 60 graus vê a face
BRACO1, BRACO2 = .60, .56                 # comprimento dos dois ossos de ouro
# (osso pai, onde nasce no pai, comprimento, largura, camada, faixa da textura)
PENAS = [(2, .56, 1.02, .19, 0, 0), (2, .47, 1.04, .20, 1, 1), (2, .34, .99, .20, 0, 2), (2, .20, .91, .20, 1, 3), (2, .06, .82, .19, 0, 4),
         (1, .52, .74, .19, 1, 0), (1, .39, .66, .18, 0, 2), (1, .26, .57, .17, 1, 1), (1, .13, .48, .15, 0, 3)]
# penas curtas presas ao próprio braço: (osso, onde nasce, ângulo no braço, comprimento, largura)
COBERTAS = [(2, .52, -28, .40, .15), (2, .40, -44, .42, .155), (2, .26, -57, .41, .155), (2, .12, -70, .38, .15),
            (1, .54, -92, .36, .145), (1, .40, -104, .33, .14), (1, .26, -114, .30, .13), (1, .13, -122, .26, .12)]


def unit(a):
    return a / max(1e-9, np.linalg.norm(a))


def rz(g):
    c, s = np.cos(np.radians(g)), np.sin(np.radians(g))
    return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1.0]])


class Malha:
    def __init__(self):
        self.V, self.N, self.uv, self.osso, self.T = [], [], [], [], []

    def face(self, P, uv, osso, fora):
        """Polígono convexo de faceta reta; fora = ponto interno, para a face olhar para fora dele."""
        P, uv = np.asarray(P, float), list(uv)
        n = unit(np.cross(P[1] - P[0], P[2] - P[0]))
        if np.linalg.norm(np.cross(P[1] - P[0], P[2] - P[0])) < 1e-9:
            n = unit(np.cross(P[2] - P[0], P[3] - P[0])) if len(P) > 3 else n
        if n @ (P.mean(0) - fora) < 0:
            P, uv, n = P[::-1], uv[::-1], -n
        b = len(self.V)
        self.V += list(P)
        self.N += [n] * len(P)
        self.uv += uv
        self.osso += [osso] * len(P)
        self.T += [(b, b + i, b + i + 1) for i in range(1, len(P) - 1)]


def amostra(nome):
    """Centro do quadrado liso da textura."""
    i = ("ouro", "ouro_luz", "ciano", "pedra", "azul").index(nome)
    return ((i + .5) * 128 / TAM, (6 * FAIXA + 64) / TAM)


def pena(m, comp, larg, faixa, osso, R=np.eye(3), o=np.zeros(3), esp=.034, esp_z=1.0):
    """Lâmina de mármore facetada: nervura no meio, ponta talhada, seção em losango."""
    est = [(0, .30, .30), (.10, .62, .75), (.42, 1.0, 1.0), (.74, .92, .85), (.90, .58, .55)]   # (t, largura, espessura)
    ponta = np.array([comp, -larg * .16, 0])
    v = lambda t, w: (.004 + t * (740 / TAM) * .99, ((faixa + .5) + w * .47) * FAIXA / TAM)
    aneis = []
    for t, w, e in est:
        x, h, z = t * comp, w * larg / 2, e * esp / 2
        cy = -larg * .10 * t * t                 # leve curva de foice
        aneis.append([(np.array([x, cy + h, 0]), v(t, -w)), (np.array([x + .012, cy + h * .1, z]), v(t, 0)),
                      (np.array([x, cy - h, 0]), v(t, w)), (np.array([x + .012, cy + h * .1, -z]), v(t, 0))])
    M = lambda p: R @ (p * (1, 1, esp_z)) + o
    for a, b in zip(aneis[:-1], aneis[1:]):
        c = M((a[0][0] + a[2][0] + b[0][0] + b[2][0]) / 4)
        for k in range(4):
            j = (k + 1) % 4
            q = [a[k], a[j], b[j], b[k]]
            m.face([M(p) for p, _ in q], [u for _, u in q], osso, c)
    a = aneis[-1]
    c = M((a[0][0] + a[2][0]) / 2)
    for k in range(4):
        j = (k + 1) % 4
        m.face([M(a[k][0]), M(a[j][0]), M(ponta)], [a[k][1], a[j][1], v(1, 0)], osso, c)
    a = aneis[0]
    m.face([M(p) for p, _ in a], [u for _, u in a], osso, M(np.array([comp * .1, 0, 0])))


def barra(m, P, r, osso, uv, lados=6, achata=1.0):
    """Tubo facetado pelos pontos P com raio r (lista)."""
    P = np.asarray(P, float)
    aneis = []
    for i, p in enumerate(P):
        d = unit(P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)])
        a = unit(np.cross(d, (0, 0, 1) if abs(d[2]) < .9 else (0, 1, 0)))
        b = np.cross(d, a)
        aneis.append([p + r[i] * (np.cos(t) * a + np.sin(t) * b * achata) for t in np.arange(lados) * 2 * np.pi / lados])
    for i in range(len(P) - 1):
        for k in range(lados):
            j = (k + 1) % lados
            m.face([aneis[i][k], aneis[i][j], aneis[i + 1][j], aneis[i + 1][k]], [uv] * 4, osso, (P[i] + P[i + 1]) / 2)
    for i, viz in ((0, 1), (-1, -2)):
        m.face(aneis[i], [uv] * lados, osso, P[viz])


def gema(m, c, r, osso, eixo, uv, lados=6, alto=1.0):
    e = unit(np.asarray(eixo, float))
    a = unit(np.cross(e, (0, 1, 0) if abs(e[1]) < .9 else (1, 0, 0)))
    b = np.cross(e, a)
    an = [c + r * (np.cos(t) * a + np.sin(t) * b) for t in np.arange(lados) * 2 * np.pi / lados]
    for s in (1, -1):
        topo = [c + e * s * r * .55 * alto + (p - c) * .55 for p in an]
        m.face(topo, [uv] * lados, osso, c)
        for k in range(lados):
            j = (k + 1) % lados
            m.face([an[k], an[j], topo[j], topo[k]], [uv] * 4, osso, c)


# ------------------------------------------------------------------ asas
def ossos_asa():
    """Lista (nome, pai, posição, rotação) com a asa aberta. O eixo Z de cada osso é o eixo do leque."""
    O = [("asas", None, np.zeros(3), np.eye(3))]
    ab = POSE["aberta"]
    for lado, s in (("dir", 1), ("esq", -1)):
        g = np.radians(VARRE)
        u = np.array([s * np.cos(g), 0, -np.sin(g)])
        d = np.radians(DEITA)
        fundo = unit(np.array([-s * np.sin(g), 0, -np.cos(g)]))
        v = np.array([0, np.cos(d), 0]) + fundo * np.sin(d)
        B = np.stack([u, v, np.cross(u, v)], 1)
        O.append(("asa_" + lado, "asas", RAIZ_ASA * (s, 1, 1), B @ rz(ab["braco1"])))
        O.append(("asa2_" + lado, "asa_" + lado, np.array([BRACO1, 0, 0]), rz(ab["braco2"] - ab["braco1"])))
        for i, (pai, x, _, _, camada, _) in enumerate(PENAS):
            base = ab["braco1"] if pai == 1 else ab["braco2"]
            # penas em duas camadas atrás do braço: uma não corta a outra ao abrir e fechar
            z = -s * (.030 + .034 * camada + .0016 * i)
            O.append(("pena%d_%s" % (i + 1, lado), ("asa_" if pai == 1 else "asa2_") + lado, np.array([x, 0, z]), rz(ab["penas"][i] - base)))
    return O


def asas():
    O = ossos_asa()
    nomes = [o[0] for o in O]
    m = Malha()
    ouro, luz, ciano = amostra("ouro"), amostra("ouro_luz"), amostra("ciano")
    for lado, s in (("dir", 1), ("esq", -1)):
        i1, i2 = nomes.index("asa_" + lado), nomes.index("asa2_" + lado)
        # suporte de ouro: crava na pedra das costas, passa entre a capa e o ombro e chega na dobradiça
        X = np.array([s, 1, 1])
        barra(m, [np.array(p) * X for p in ((.46, .40, -.24), (.475, .41, -.42), (.50, .44, -.62), (.58, .49, -.81), RAIZ_ASA)], [.05, .042, .036, .036, .042], 0, ouro)
        gema(m, np.array((.472, .405, -.40)) * X, .064, 0, np.array((.1, .05, -1)) * X, luz, 8, .8)
        # os dois ossos da asa, mais grossos nas juntas
        barra(m, [(0, 0, 0), (BRACO1 * .3, .02, 0), (BRACO1 * .75, .015, 0), (BRACO1, 0, 0)], [.058, .042, .038, .052], i1, ouro)
        barra(m, [(0, 0, 0), (BRACO2 * .35, .025, 0), (BRACO2 * .8, .015, 0), (BRACO2 * 1.10, -.012, 0)], [.050, .040, .030, .008], i2, ouro)
        for i, r in ((i1, .085), (i2, .072)):
            gema(m, np.zeros(3), r, i, (0, 0, 1), ouro, 8, 1.1)
            for z in (1, -1):
                gema(m, np.array([0, 0, z * r * .62]), r * .52, i, (0, 0, 1), ciano, 6, .7)
        for k, (_, _, c, l, _, f) in enumerate(PENAS):
            pena(m, c, l, f, nomes.index("pena%d_%s" % (k + 1, lado)), esp_z=s)
        for k, (pai, x, a, c, l) in enumerate(COBERTAS):
            for z in (1, -1):               # cobertas na frente e atrás: a asa fica bonita dos dois lados
                zz = z * (.030 if z * s > 0 else .118) + z * .004 * (k % 2)
                pena(m, c * (1 if z * s > 0 else .92), l, 5, i1 if pai == 1 else i2, rz(a), np.array([x, 0, zz]), .030, s)
    return m, O


# ------------------------------------------------------------------ halo
def halo():
    """Aro de ouro talhado, fio de luz por dentro e oito raios. Origem no centro do aro, deitado (eixo Y)."""
    m = Malha()
    ouro, luz, ciano = amostra("ouro"), amostra("ouro_luz"), amostra("ciano")
    n = 24
    for r0, r1, h, uv in ((.252, .300, .024, ouro), (.226, .242, .010, ciano)):
        for i in range(n):
            a, b = (np.array([np.cos(t), 0, np.sin(t)]) for t in (2 * np.pi * i / n, 2 * np.pi * (i + 1) / n))
            y, rm = np.array([0, h, 0]), (r0 + r1) / 2
            anel = lambda d: [d * r1, d * rm + y, d * r0, d * rm - y]
            A, B = anel(a), anel(b)
            for k in range(4):
                j = (k + 1) % 4
                m.face([A[k], A[j], B[j], B[k]], [luz if uv is ouro and k == 0 else uv] * 4, 0, (a + b) / 2 * rm)
    for i in range(8):
        t = 2 * np.pi * i / 8
        d, l = np.array([np.cos(t), 0, np.sin(t)]), np.array([-np.sin(t), 0, np.cos(t)])
        c, comp = .290, (.070 if i % 2 == 0 else .042)
        w = .030 if i % 2 == 0 else .022
        q = [d * c + l * w, d * c + np.array([0, .018, 0]), d * c - l * w, d * c - np.array([0, .018, 0])]
        p = d * (c + comp)
        for k in range(4):
            m.face([q[k], q[(k + 1) % 4], p], [luz if k < 2 else ouro] * 3, 0, d * (c + .01))
        if i % 2 == 0:
            gema(m, d * .276 + np.array([0, .018, 0]), .024, 0, (0, 1, 0), ciano)
    return m, [("halo", None, np.zeros(3), np.eye(3))]


# ------------------------------------------------------------------ textura
def pintar():
    r = np.random.default_rng(41)
    cor, emi = np.zeros((TAM, TAM, 3), np.float32), np.zeros((TAM, TAM, 3), np.float32)
    P = [HEX(h) for h in COR["pedra"]]
    veio, ouro, ciano, azul = HEX(COR["marmore"]), [HEX(h) for h in COR["ouro"]], [HEX(h) for h in COR["ciano"]], [HEX(h) for h in COR["tecido"]]
    L = 740
    x = np.arange(L)[None] / L
    w = np.abs((np.arange(FAIXA)[:, None] + .5) / FAIXA - .5) * 2 / .94          # 0 na nervura, 1 na borda larga
    lado = np.sign((np.arange(FAIXA)[:, None] + .5) / FAIXA - .5)
    for f in range(6):
        ru = ndimage.gaussian_filter(r.standard_normal((FAIXA, L)), (14, 40), mode="wrap")
        ru /= np.abs(ru).max()
        b = P[1] + (P[2] - P[1]) * np.clip(.62 + .5 * ru - .22 * lado, 0, 1)[..., None]
        # veia de mármore: linha fina onde o ruído passa por zero
        v = ndimage.gaussian_filter(r.standard_normal((FAIXA, L)), (9, 26), mode="wrap")
        b += (veio - b) * (np.exp(-(v / np.abs(v).max() / .022) ** 2) * .55)[..., None]
        # farpas: cortes inclinados curtos da borda para a nervura
        for t in np.linspace(.16, .84, 6) + r.uniform(-.03, .03, 6):
            s = r.choice((-1, 1))
            d = np.abs((x - t) * L - (1 - w) * 46)
            k = np.exp(-(d / 2.2) ** 2) * (w > .42) * (lado == s)
            b += (P[0] * .72 - b) * (k * .8)[..., None]
        if f < 5:
            k = np.clip((x - .60 + .10 * w + .05 * ru) / .30, 0, 1) ** 1.2          # ponta no azul da toga
            alvo = azul[2] + (azul[1] - azul[2]) * np.clip((x - .8) / .2, 0, 1)[..., None]
            b += (alvo - b) * (k * .92)[..., None]
            fio = np.exp(-(w / .055) ** 2) * np.clip((x - .20) / .15, 0, 1) * np.clip((.93 - x) / .1, 0, 1)   # nervura acesa
            b += (ciano[1] - b) * fio[..., None]
            emi[f * FAIXA:(f + 1) * FAIXA, :L] = ciano[1] * fio[..., None]
        else:
            k = np.clip((x - .70 + .16 * w) / .05, 0, 1)                             # coberta: ponta de ouro
            alvo = ouro[1] + (ouro[2] - ouro[1]) * np.clip(1.1 - w, 0, 1)[..., None]
            b += (alvo - b) * k[..., None]
        b *= (1 - .30 * np.clip(1 - x / .22, 0, 1))[..., None]                       # sombra onde entra no braço
        b += (P[3] - b) * (np.exp(-((w - .80) / .10) ** 2) * .35 * (x < .6))[..., None]  # quina clara
        cor[f * FAIXA:(f + 1) * FAIXA, :L] = b
        cor[f * FAIXA:(f + 1) * FAIXA, L:] = b[:, -1:]
    y0 = 6 * FAIXA
    for i, c in enumerate((ouro[1], ouro[2], ciano[1], P[2], azul[1])):
        cor[y0:y0 + 128, i * 128:(i + 1) * 128] = c
    emi[y0:y0 + 128, 256:384] = ciano[1]
    q = lambda a: (np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)
    return q(cor), q(emi)


# ------------------------------------------------------------------ GLB
def quat(R):
    from scipy.spatial.transform import Rotation
    return Rotation.from_matrix(R).as_quat().tolist()


def escrever(nome_no, m, ossos, tex, saida):
    e = Escritor()
    nomes = [o[0] for o in ossos]
    nos = [{"name": nome_no, "children": []}]
    G = []
    for n, pai, p, R in ossos:
        M = np.eye(4)
        M[:3, :3], M[:3, 3] = R, p
        G.append(G[nomes.index(pai)] @ M if pai else M)
        nos.append({"name": n, "translation": [float(v) for v in p], "rotation": quat(R)})
        d = nos[nomes.index(pai) + 1 if pai else 0]
        d.setdefault("children", []).append(len(nos) - 1)
    V, N, O = np.array(m.V), np.array(m.N), np.array(m.osso)
    # a malha é feita no espaço de cada osso; a pele quer tudo no espaço da peça
    Gm = np.stack(G)[O]
    V = np.einsum("nij,nj->ni", Gm[:, :3, :3], V) + Gm[:, :3, 3]
    N = np.einsum("nij,nj->ni", Gm[:, :3, :3], N)
    pesos = np.zeros((len(V), 4))
    pesos[:, 0] = 1
    J = np.zeros((len(V), 4), int)
    J[:, 0] = O
    ibm = np.stack([np.linalg.inv(g).T for g in G]).reshape(-1, 16)
    pele = {"joints": list(range(1, len(nos))), "skeleton": 1, "inverseBindMatrices": e.ac(ibm, "MAT4")}
    at = {"POSITION": e.ac(V, "VEC3", alvo=34962, lim=True), "NORMAL": e.ac(N, "VEC3", alvo=34962), "TEXCOORD_0": e.ac(np.array(m.uv), "VEC2", alvo=34962),
          "JOINTS_0": e.ac(J, "VEC4", 5123, 34962), "WEIGHTS_0": e.ac(pesos, "VEC4", alvo=34962)}
    malha = {"name": nome_no + "_malha", "primitives": [{"attributes": at, "indices": e.ac(np.array(m.T).ravel(), "SCALAR", 5123, 34963), "material": 0}]}
    nos[0]["children"].append(len(nos))
    nos.append({"name": nome_no + "_malha", "mesh": 0, "skin": 0})
    imgs = [{"name": n, "mimeType": "image/png", "bufferView": e.view(png(t))} for n, t in zip(("pintura", "luz"), tex)]
    js = {"asset": {"version": "2.0", "generator": "ferramentas/atlas/asas.py"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": nos, "meshes": [malha], "skins": [pele],
          "materials": [{"name": "Atlas Alpha | Pecas", "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0, "roughnessFactor": .9},
                         "emissiveTexture": {"index": 1}, "emissiveFactor": [1, 1, 1]}],
          "textures": [{"source": 0, "sampler": 0}, {"source": 1, "sampler": 0}], "samplers": [{"magFilter": 9729, "minFilter": 9987, "wrapS": 33071, "wrapT": 33071}],
          "images": imgs, "accessors": e.acc, "bufferViews": e.views}
    e.b += b"\0" * (-len(e.b) % 4)
    js["buffers"] = [{"byteLength": len(e.b)}]
    j = json.dumps(js, separators=(",", ":"), ensure_ascii=False).encode()
    j += b" " * (-len(j) % 4)
    with open(saida, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 20 + len(j) + 8 + len(e.b)))
        f.write(struct.pack("<II", len(j), 0x4E4F534A) + j)
        f.write(struct.pack("<II", len(e.b), 0x004E4942) + bytes(e.b))
    print("%s: %d triângulos, %d ossos, %d KB" % (os.path.basename(saida), len(m.T), len(ossos), os.path.getsize(saida) // 1024))


if __name__ == "__main__":
    tex = pintar()
    escrever("Asas_Alpha", *asas(), tex, os.path.join(PASTA, "asas_alpha.glb"))
    escrever("Halo_Alpha", *halo(), tex, os.path.join(PASTA, "halo_alpha.glb"))
