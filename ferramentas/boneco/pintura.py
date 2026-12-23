"""Base da textura handpainted: cada texel é pintado com posição 3D, normal, sombra de contato e quina.
O herói entra com a PALETA (base, sombra, luz) e uma função de detalhes que recebe a Tela."""
import numpy as np
from scipy import ndimage
from .geometria import TAM

HEX = lambda h: np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float) / 255


def mistura(a, b, t):
    return a + (b - a) * np.clip(t, 0, 1)[:, None]


class Ruido:
    def __init__(self, seed):
        self.g = np.random.default_rng(seed).random((32, 32, 32)).astype(np.float32)

    def __call__(self, P, freq):
        return ndimage.map_coordinates(self.g, np.asarray(P * freq + 100.0, np.float32).T, order=1, mode="grid-wrap")


class Tela:
    """Texels pintáveis. P posição, N normal, uvm = medida na peça em metros, nomes = peça de cada texel."""

    def __init__(self, G, paleta):
        self.G, self.paleta, self.mats = G, paleta, list(paleta)
        B, ID, PC = self._raster(G)
        self.m = m = ID >= 0
        self.P, N = B[m][:, :3], B[m][:, 3:6]
        self.N = N / np.maximum(1e-6, np.linalg.norm(N, axis=1))[:, None]
        self.ao, self.bo, self.uvm, self.id = B[m][:, 6], np.clip(B[m][:, 7], -1, 1), B[m][:, 8:10], ID[m]
        self.nomes = G["nomes"][PC[m]].astype(str)
        self.larga = (lambda r: r(self.P, 7.0) * .6 + r(self.P, 15.0) * .4 - .5)(Ruido(3))
        self.pinc = Ruido(11)(self.P * np.array([1, .35, 1]), 52.0) - .5
        self.cor, self.emi = np.zeros((len(self.P), 3)), np.zeros((len(self.P), 3))
        self._volume()

    def _raster(self, G):
        uv, mi = G["uvpx"], np.array([self.mats.index(m) for m in G["mat"]])
        A = np.concatenate([G["pos"], G["nor"], G["ao"][:, None], G["borda"][:, None], G["uv"][:, :2]], 1).astype(np.float32)
        B = np.zeros((TAM, TAM, A.shape[1]), np.float32)
        ID, PC = -np.ones((TAM, TAM), np.int16), -np.ones((TAM, TAM), np.int16)
        for t in G["idx"]:
            if G["copia"][G["peca"][t[0]]]:
                continue            # espelhadas usam a mesma ilha: só a peça original pinta
            p = uv[t]
            x0, y0 = np.maximum(0, np.floor(p.min(0) - 1).astype(int))
            x1, y1 = np.minimum(TAM - 1, np.ceil(p.max(0) + 1).astype(int))
            d = (p[1, 0] - p[0, 0]) * (p[2, 1] - p[0, 1]) - (p[2, 0] - p[0, 0]) * (p[1, 1] - p[0, 1])
            if abs(d) < 1e-6:
                continue
            xs, ys = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
            px, py = xs + .5, ys + .5
            l1 = ((px - p[0, 0]) * (p[2, 1] - p[0, 1]) - (p[2, 0] - p[0, 0]) * (py - p[0, 1])) / d
            l2 = ((p[1, 0] - p[0, 0]) * (py - p[0, 1]) - (px - p[0, 0]) * (p[1, 1] - p[0, 1])) / d
            m = (l1 + l2 < 1.02) & (l1 > -.02) & (l2 > -.02)
            L = np.stack([1 - l1[m] - l2[m], l1[m], l2[m]], 1).astype(np.float32)
            B[ys[m], xs[m]] = L @ A[t]
            ID[ys[m], xs[m]], PC[ys[m], xs[m]] = mi[t[0]], G["peca"][t[0]]
        return B, ID, PC

    def _volume(self):
        """Volumes grandes: luz pintada de cima, sombra no vão, brilho na quina, pincelada larga."""
        for k, nome in enumerate(self.mats):
            s = self.id == k
            if not s.any():
                continue
            base, esc, luz = (np.tile(HEX(h), (s.sum(), 1)) for h in self.paleta[nome])
            v = .52 + .30 * self.N[s][:, 1] + .08 * self.N[s][:, 2] + .30 * self.larga[s] + .12 * self.pinc[s] + .80 * (self.ao[s] - .80)
            c = np.where((v < .5)[:, None], mistura(esc, base, v * 2), mistura(base, luz, (v - .5) * 1.5))
            c = mistura(c, luz, np.clip(self.bo[s] * 1.2 - .14 + self.pinc[s] * .35, 0, .80))
            self.cor[s] = mistura(c, esc, np.clip(-self.bo[s] * 1.1, 0, .55))

    def mat(self, *n):
        return np.isin(self.id, [self.mats.index(x) for x in n])

    def peca(self, *comeco):
        return np.logical_or.reduce([np.char.startswith(self.nomes, c) for c in comeco])

    def tinge(self, s, hexa, t):
        """Mistura a cor nos texels s com força t (0 a 1)."""
        self.cor[s] = mistura(self.cor[s], HEX(hexa), np.broadcast_to(np.asarray(t, float), (s.sum(),)))

    def acende(self, s, hexa, t):
        self.emi[s] = np.maximum(self.emi[s], np.clip(np.broadcast_to(np.asarray(t, float), (s.sum(),)), 0, 1)[:, None] * HEX(hexa))

    def metal(self, s, frio="6b4a1e", brilho="fff6cf", f=.55):
        """Faixa larga de reflexo e base escura: três valores bem separados."""
        N = self.N[s]
        self.tinge(s, brilho, np.exp(-((N[:, 1] - .38 - self.larga[s] * .6) / .20) ** 2) * f)
        self.tinge(s, frio, np.clip(-N[:, 1] * 1.2 - .1, 0, .5))

    def imagem(self):
        img, im2 = np.zeros((TAM, TAM, 3), np.float32), np.zeros((TAM, TAM, 3), np.float32)
        img[self.m], im2[self.m] = np.clip(self.cor, 0, 1), np.clip(self.emi, 0, 1)
        ij = ndimage.distance_transform_edt(~self.m, return_distances=False, return_indices=True)
        return (img[ij[0], ij[1]] * 255).astype(np.uint8), (im2[ij[0], ij[1]] * 255).astype(np.uint8)
