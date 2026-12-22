"""Gera as peças modulares do Valeron Alpha: assets/war/3d/asas_valeron_alpha.glb e halo_valeron_alpha.glb.
Penas, textura e escrita do GLB vêm de ferramentas/atlas/asas.py (só leitura): é a mesma asa aprovada no
Atlas Alpha, refeita no tamanho de gente. Ela flutua rente aos ombros, como o halo flutua sobre a cabeça: no Q e no R ele
joga a cabeça e os dois braços para trás, e qualquer haste até a gola seria atravessada.
Não abre nem reescreve o corpo: as peças se prendem ao osso "chest" (arena3d/pecas_atlas.gd).
Uso: python ferramentas/valeron/pecas_alpha.py          Precisa de: numpy, scipy e pillow.
Coordenadas em metros, a partir do osso chest: X para a direita dele, Y para cima, frente em +Z.
Onde mudar a forma: PENAS, COBERTAS, RAIZ_ASA. Onde mudar abrir e fechar: data/pecas_valeron.json.
Mudou qualquer um dos dois? Rode ferramentas/valeron/medir_alpha.py."""
import json
import os
import sys
import numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../atlas"))
import asas as base
from asas import Malha, amostra, barra, gema, pena, rz, unit

PASTA = os.path.join(base.RAIZ, "assets/war/3d")
POSE = json.load(open(os.path.join(base.RAIZ, "data/pecas_valeron.json"), encoding="utf-8"))["asas"]
RAIZ_ASA = np.array([.18, .475, -.37])     # dobradiça junto do corpo; no Q, no R e no Shift ela recua (afasta_m)
VARRE = 26                                # graus que a asa abre para trás
DEITA = 26                                # graus que o alto da asa deita para trás: a câmera de 60 graus vê a face
BRACO1, BRACO2 = .36, .34                 # comprimento dos dois ossos de ouro
# (osso pai, onde nasce no pai, comprimento, largura, camada, faixa da textura)
PENAS = [(2, .335, .66, .125, 0, 0), (2, .285, .67, .130, 1, 1), (2, .210, .63, .130, 0, 2), (2, .125, .57, .130, 1, 3), (2, .04, .50, .125, 0, 4),
         (1, .31, .43, .120, 1, 0), (1, .23, .37, .115, 0, 2), (1, .15, .31, .105, 1, 1)]
# penas curtas presas ao próprio braço: (osso, onde nasce, ângulo no braço, comprimento, largura)
COBERTAS = [(2, .31, -28, .25, .095), (2, .24, -44, .26, .10), (2, .16, -57, .26, .10), (2, .075, -70, .24, .095),
            (1, .325, -88, .22, .092), (1, .24, -98, .20, .088), (1, .155, -106, .175, .08)]


def ossos_asa():
    """Lista (nome, pai, posição, rotação) com a asa aberta. O eixo Z de cada osso é o eixo do leque."""
    O = [("asas", None, np.zeros(3), np.eye(3))]
    ab = POSE["aberta"]
    g, d = np.radians(VARRE), np.radians(DEITA)
    for lado, s in (("dir", 1), ("esq", -1)):
        u = np.array([s * np.cos(g), 0, -np.sin(g)])
        fundo = unit(np.array([-s * np.sin(g), 0, -np.cos(g)]))
        v = np.array([0, np.cos(d), 0]) + fundo * np.sin(d)
        O.append(("asa_" + lado, "asas", RAIZ_ASA * (s, 1, 1), np.stack([u, v, np.cross(u, v)], 1) @ rz(ab["braco1"])))
        O.append(("asa2_" + lado, "asa_" + lado, np.array([BRACO1, 0, 0]), rz(ab["braco2"] - ab["braco1"])))
        for i, (pai, x, _, _, camada, _) in enumerate(PENAS):
            z = -s * (.020 + .022 * camada + .001 * i)          # duas camadas: uma pena não corta a outra ao fechar
            O.append(("pena%d_%s" % (i + 1, lado), ("asa_" if pai == 1 else "asa2_") + lado, np.array([x, 0, z]),
                      rz(ab["penas"][i] - ab["braco1" if pai == 1 else "braco2"])))
    return O


def asas():
    O = ossos_asa()
    nomes = [o[0] for o in O]
    m = Malha()
    ouro, luz, ciano = amostra("ouro"), amostra("ouro_luz"), amostra("ciano")
    for lado, s in (("dir", 1), ("esq", -1)):
        i1, i2 = nomes.index("asa_" + lado), nomes.index("asa2_" + lado)
        barra(m, [(0, 0, 0), (BRACO1 * .3, .012, 0), (BRACO1 * .75, .010, 0), (BRACO1, 0, 0)], [.036, .027, .025, .034], i1, ouro)
        barra(m, [(0, 0, 0), (BRACO2 * .35, .015, 0), (BRACO2 * .8, .010, 0), (BRACO2 * 1.10, -.008, 0)], [.033, .026, .020, .005], i2, ouro)
        for i, r in ((i1, .054), (i2, .046)):
            gema(m, np.zeros(3), r, i, (0, 0, 1), ouro, 8, 1.1)
            for z in (1, -1):
                gema(m, np.array([0, 0, z * r * .62]), r * .52, i, (0, 0, 1), ciano, 6, .7)
        for k, (_, _, c, l, _, f) in enumerate(PENAS):
            pena(m, c, l, f, nomes.index("pena%d_%s" % (k + 1, lado)), esp=.022, esp_z=s)
        for k, (pai, x, a, c, l) in enumerate(COBERTAS):
            for z in (1, -1):                                   # cobertas na frente e atrás: bonita dos dois lados
                zz = z * (.020 if z * s > 0 else .076) + z * .0025 * (k % 2)
                pena(m, c * (1 if z * s > 0 else .92), l, 5, i1 if pai == 1 else i2, rz(a), np.array([x, 0, zz]), .020, s)
    return m, O


def halo():
    """O aro do Atlas Alpha no tamanho da cabeça do Valeron."""
    m, O = base.halo()
    m.V = [v * .72 for v in m.V]
    return m, O


if __name__ == "__main__":
    tex = base.pintar()
    base.escrever("Asas_Valeron_Alpha", *asas(), tex, os.path.join(PASTA, "asas_valeron_alpha.glb"))
    base.escrever("Halo_Valeron_Alpha", *halo(), tex, os.path.join(PASTA, "halo_valeron_alpha.glb"))
