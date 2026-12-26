"""Sons próprios do Mori, sintetizados do zero (sem amostra de terceiros): pá de ferro, tampa de madeira, sino de
velório, vento e chama. Uso: python ferramentas/mori/sons.py  ->  assets/sfx/mori_*.ogg  (numpy, scipy e ffmpeg)
Peças de som (ar, estalo, baque, brasa, aco) são as mesmas do Valeron: ferramentas/valeron/sons.py.
Quando cada um toca: data/efeitos_skill/mori.json."""
import os
import subprocess
import sys
import tempfile
import numpy as np
from scipy.io import wavfile
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../valeron"))
from sons import SR, PASTA, ar, estalo, baque, brasa, aco, filtro, soma, tempo, rng


def sino(d, f, cai):
    """sino pequeno e triste: parciais de sino de verdade, com batimento lento"""
    t = tempo(d)
    x = sum(g * np.sin(2 * np.pi * f * k * t + k) * np.exp(-t / (cai * c)) for k, g, c in ((.5, .35, 1.3), (1, 1, 1), (1.003, .6, 1), (1.19, .45, .8), (1.5, .3, .6), (2.0, .35, .5), (2.74, .2, .3)))
    return x * np.minimum(1, t / .002)


def madeira(d, f):
    """batida oca de tampa de caixão"""
    t = tempo(d)
    return sum(g * np.sin(2 * np.pi * f * k * t) * np.exp(-t / c) for k, g, c in ((1, 1, .06), (1.7, .6, .04), (2.6, .4, .025), (4.1, .2, .012))) * np.minimum(1, t / .001)


def folhas(d):
    """pétalas e folhas se abrindo: chiado granulado que sobe"""
    t = tempo(d)
    x = filtro(rng.normal(size=len(t)), 2500, 9500)
    g = np.interp(t, np.linspace(0, d, 40), rng.uniform(.1, 1, 40)) ** 2
    return x * g * np.sin(np.pi * np.clip(t / d, 0, 1)) ** .8


def coro(d, notas):
    """vozes sem palavra, bem baixas, por baixo da Vigília"""
    t = tempo(d)
    x = np.zeros(len(t))
    for f in notas:
        vib = 2 * np.pi * np.cumsum(f * (1 + .004 * np.sin(2 * np.pi * 4.7 * t + f))) / SR
        x += np.sin(vib) + .45 * np.sin(2 * vib) + .18 * np.sin(3 * vib)
    return x * np.sin(np.pi * np.clip(t / d, 0, 1)) ** .7


def sons():
    S = {}
    for i in range(2):
        S["mori_pa_%d" % (i + 1)] = (-6, soma((1, 0, ar(.30, 170 + 20 * i, 900, .45, .55)), (.35, .06, aco(.18, 720 + 60 * i, .05, 3))))
        S["mori_acerto_%d" % (i + 1)] = (-3, soma((1, 0, baque(.24, 170 - 12 * i, 62, .06)), (.6, 0, estalo(.05, 300, 3200, .012)), (.5, .002, aco(.30, 610 + 50 * i, .07, 4))))
        S["mori_segura_%d" % (i + 1)] = (-3, soma((1, 0, madeira(.30, 165 + 14 * i)), (.6, 0, baque(.26, 120, 55, .07)), (.45, .004, aco(.36, 980 - 70 * i, .08, 4))))
    S["mori_marcha"] = (-4, soma((.7, 0, ar(.40, 150, 620, .5, .6)), (1, .16, baque(.40, 105, 42, .11)), (.8, .16, madeira(.34, 130)), (.4, .17, aco(.30, 520, .06, 3))))
    S["mori_crava"] = (-1, soma((.45, 0, ar(.28, 200, 1100, .7, .5)), (1, .27, baque(.60, 135, 40, .15)), (.55, .27, estalo(.12, 180, 2600, .03)), (.6, .27, aco(.70, 430, .16, 5))))
    S["mori_jardim"] = (-7, soma((1, 0, folhas(.9)), (.35, .10, sino(1.4, 784, .45)), (.25, .28, sino(1.2, 1175, .35))))
    S["mori_raiz"] = (-4, soma((1, 0, folhas(.35)), (.9, 0, baque(.26, 150, 70, .06)), (.5, .02, estalo(.10, 400, 3000, .02))))
    S["mori_petala"] = (-12, soma((1, 0, sino(.5, 1568, .12)), (.5, 0, folhas(.22))))
    S["mori_elo"] = (-6, soma((1, 0, sino(1.1, 660, .32)), (.7, .09, sino(1.0, 990, .28)), (.5, 0, brasa(.40, .05, .14))))
    S["mori_elo_quebra"] = (-6, soma((1, 0, estalo(.12, 1200, 8000, .025)), (.7, 0, sino(.6, 520, .12)), (.5, .02, ar(.30, 900, 250, .2, .5))))
    S["mori_lanterna"] = (-4, soma((.9, .04, aco(.34, 820, .07, 4)), (1, .05, baque(.26, 150, 70, .06)), (.7, .10, brasa(.60, .08, .22)), (.4, .10, sino(1.0, 740, .30))))
    S["mori_chama"] = (-1, soma((.8, 0, brasa(.70, .05, .24)), (1, 0, sino(1.9, 392, .62)), (.5, .02, sino(1.6, 587, .50)), (.6, 0, baque(.40, 120, 46, .11))))
    S["mori_vigilia"] = (0, soma((.40, 0, ar(.60, 160, 1200, .85, .5)), (1, .58, baque(1.0, 128, 34, .26)), (.6, .58, aco(.9, 390, .22, 5)), (.7, .60, sino(3.0, 294, 1.0)), (.45, .66, sino(2.6, 440, .85)), (.7, .60, brasa(1.4, .05, .5)), (.16, .60, coro(3.2, (147, 220, 294, 370)))))
    S["mori_vigilia_fim"] = (-4, soma((1, 0, ar(.70, 1100, 180, .12, .5)), (.6, 0, sino(1.6, 587, .5)), (.6, 0, baque(.45, 110, 44, .12))))
    return S


if __name__ == "__main__":
    for nome, (db, x) in sons().items():
        x = np.tanh(x / np.abs(x).max() * 1.2)
        n = min(len(x), int(.03 * SR))
        x[-n:] *= np.linspace(1, 0, n)
        x = x / np.abs(x).max() * 10 ** (db / 20)
        with tempfile.NamedTemporaryFile(suffix=".wav") as f:
            wavfile.write(f.name, SR, (x * 32767).astype(np.int16))
            subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", f.name, "-c:a", "libvorbis", "-q:a", "5", os.path.join(PASTA, nome + ".ogg")], check=True)
        print(nome, "%.2f s" % (len(x) / SR))
