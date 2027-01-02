"""Peças comuns da linha de skins Grand Circus: cores, listras, estrela, lapidado do pano, céu do globo e confete.
Quem usa: ferramentas/tekton/circo.py. Skin nova da linha: importe daqui para as cinco terem a mesma cara.
Cores dos efeitos na partida: as mesmas de CORES, na variante "circo" de data/efeitos_skill/<heroi>.json."""
import numpy as np

CORES = {"vermelho": "c4161c", "carmim": "a30d24", "azul": "1f35b4", "anil": "261a63", "ouro": "e0a032", "ouro_claro": "ffd873", "creme": "f8e6c6", "branco": "f6f4f2", "roxo": "5b2fc0", "noite": "12205e"}
# material -> (base, sombra, luz), no formato das pinturas dos heróis
PALETA = {
    "vermelho": ("b5141c", "580818", "ea3a34"), "azul": ("2034b0", "0d1356", "4a66ea"), "anil": ("2a1f6c", "110c38", "5546b4"), "creme": ("ecd9b8", "a07e6c", "fff6e2"), "branco": ("e6e1e2", "9a93b2", "ffffff"),
    "ouro": ("c98a2c", "6e3f14", "ffdc84"), "ouro_escuro": ("8c5a20", "482a0e", "cf9a48"), "globo": ("3d22a4", "1a0f60", "7a52e8"), "sapato": ("a51220", "4a0716", "e03a3a"), "sola": ("5a1a20", "2a0a12", "8a3a34"),
}


def mistura(a, b, t):
    return a + (b - a) * np.clip(t, 0, 1)[:, None]


def celulas(P, passo):
    """tom sorteado do pedaço em que cada ponto cai e distância até a emenda: pano lapidado sem gastar triângulo"""
    Q = P / passo
    base = np.floor(Q).astype(int)
    d, tom = np.full((len(Q), 2), 9.0), np.zeros(len(Q))
    for o in np.ndindex(3, 3, 3):
        g = base + np.array(o) - 1
        h = np.abs(np.sin(g @ np.array([[127.1, 269.5, 113.5], [311.7, 183.3, 271.9], [74.7, 246.1, 124.6]])) * 43758.5453) % 1
        e = np.linalg.norm(g + h - Q, axis=1)
        perto = e < d[:, 0]
        d[:, 1] = np.where(perto, d[:, 0], np.minimum(d[:, 1], e))
        d[:, 0], tom = np.where(perto, e, d[:, 0]), np.where(perto, h[:, 0], tom)
    return tom, d[:, 1] - d[:, 0]


def lapidar(cor, s, P, passo, forca):
    """cada pedacinho do pano pega um tom; a emenda clareia um pouco"""
    tom, emenda = celulas(P[s], passo)
    cor[s] = np.clip(cor[s] * (1 + forca * (tom * 2 - 1) + forca * .5 * np.clip(1 - emenda / .06, 0, 1))[:, None], 0, 1)
    return tom


def listra(a, quantas, largura=.5, macio=.05):
    """1 dentro da listra, 0 fora. a = volta de 0 a 1"""
    k = np.abs(((a * quantas) % 1) - .5) * 2
    return np.clip((largura - k) / macio + .5, 0, 1)


def estrela4(x, y, r, magra=.55):
    """estrela de quatro pontas: 1 no miolo, 0 fora; beira macia"""
    d = (np.abs(x) / r) ** magra + (np.abs(y) / r) ** magra
    return np.clip((1 - d) * 5, 0, 1)
