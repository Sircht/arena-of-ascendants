"""Sons próprios do Anthares, sintetizados do zero: lança pesada, fogo que respira e um sino grave no duelo.
Uso: python ferramentas/anthares/sons.py   ->  assets/sfx/anthares_*.ogg   (precisa de numpy, scipy e ffmpeg)
Peças de som (ar, estalo, baque, aco) são as do Valeron: ferramentas/valeron/sons.py. Quando toca: data/efeitos_skill/anthares.json."""
import os
import subprocess
import sys
import tempfile
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../valeron"))
from sons import SR, PASTA, ar, estalo, baque, aco, soma, tempo


def fogo(d, sobe=.05, cai=.15, crepita=14, semente=0):
    """labareda: ruído grave que ondula, com estalos de brasa"""
    r = np.random.default_rng(900 + semente)
    t = tempo(d)
    x = sosfilt(butter(2, [70, 900], "band", fs=SR, output="sos"), r.normal(size=len(t)))
    x *= 1 + .5 * np.sin(2 * np.pi * 9 * t + 2 * np.sin(2 * np.pi * 3.1 * t))
    x /= np.abs(x).max()
    for i in r.integers(0, max(1, len(t) - 400), int(crepita * d)):
        x[i:i + 300] += r.normal(size=300) * np.exp(-np.arange(300) / 40) * r.uniform(.2, .6)
    return x * np.minimum(1, t / sobe) * np.exp(-np.maximum(0, t - d * .45) / cai)


def sino(d, f0, cai):
    """sino grave da sala do duelo"""
    t = tempo(d)
    return sum(a * np.sin(2 * np.pi * f0 * k * t) * np.exp(-t / (cai / k ** .6)) for k, a in ((.5, .6), (1, 1), (1.19, .5), (1.5, .4), (2.02, .35), (2.74, .2)))


def sons():
    S = {}
    for i in range(3):
        S["anthares_corte_%d" % (i + 1)] = (-5, soma((1, 0, ar(.30, 260 + 40 * i, 1900, .4, .5)), (.6, .02, fogo(.30, .04, .08, 10, i)), (.35, .05, aco(.24, 1100 + 90 * i, .05, 4))))
        S["anthares_acerto_%d" % (i + 1)] = (-3, soma((1, 0, estalo(.06, 700, 6000, .014)), (.9, 0, baque(.22, 170 - 10 * i, 62, .05)), (.5, .004, aco(.22, 1250 + 150 * i, .045, 4)), (.5, .01, fogo(.26, .01, .07, 20, 5 + i))))
    S["anthares_corte_forte"] = (-3, soma((1, 0, ar(.44, 180, 1500, .5, .5)), (.8, .05, fogo(.46, .08, .12, 14, 11)), (.4, .10, aco(.34, 820, .08, 5))))
    S["anthares_acerto_forte"] = (-1, soma((1, 0, baque(.50, 150, 40, .12)), (.9, 0, estalo(.13, 260, 5000, .028)), (.6, .005, aco(.40, 700, .10, 5)), (.6, .01, fogo(.42, .01, .12, 24, 12))))
    S["anthares_acende"] = (-7, soma((1, 0, fogo(.45, .03, .12, 24, 20)), (.4, .02, aco(.4, 1500, .10, 4))))
    S["anthares_carga"] = (-6, soma((1, 0, fogo(.36, .22, .06, 18, 21)), (.5, 0, ar(.34, 200, 900, .3, .5))))
    S["anthares_onda"] = (-2, soma((1, 0, fogo(.85, .03, .22, 26, 22)), (.9, 0, baque(.42, 130, 44, .10)), (.6, 0, ar(.6, 240, 1300, .4, .5))))
    S["anthares_estoca"] = (-4, soma((1, 0, ar(.24, 420, 2800, .35, .5)), (.6, .03, aco(.3, 1500, .07, 5))))
    S["anthares_espeta"] = (-2, soma((1, 0, estalo(.08, 500, 6500, .016)), (1, .004, aco(.44, 980, .10, 6)), (.9, 0, baque(.26, 190, 66, .06))))
    S["anthares_joga"] = (-3, soma((1, 0, ar(.42, 200, 2000, .55, .5)), (.6, .02, baque(.30, 140, 60, .07)), (.4, .05, fogo(.34, .05, .1, 12, 23))))
    S["anthares_marcha"] = (-2, soma((1, 0, baque(.55, 120, 38, .14)), (.8, .02, fogo(.95, .06, .28, 22, 24)), (.5, 0, aco(.5, 560, .13, 5))))
    S["anthares_desafio"] = (-2, soma((1, 0, fogo(.55, .30, .10, 18, 25)), (.7, .05, sino(.8, 165, .30)), (.5, 0, ar(.45, 160, 1100, .3, .5))))
    S["anthares_duelo"] = (0, soma((1, 0, baque(1.2, 110, 28, .32)), (.9, 0, sino(2.2, 98, .85)), (.7, .02, fogo(1.2, .08, .35, 20, 26)), (.4, 0, estalo(.2, 150, 3000, .04))))
    S["anthares_sentenca"] = (-2, soma((1, 0, ar(.55, 150, 1700, .8, .5)), (.7, 0, fogo(.55, .34, .09, 24, 27)), (.4, 0, sino(.7, 131, .25))))
    S["anthares_golpe_final"] = (0, soma((1, 0, baque(1.1, 160, 28, .28)), (.9, 0, estalo(.2, 160, 5000, .05)), (.7, .006, aco(.9, 610, .24, 6)), (.8, .01, fogo(1.0, .01, .30, 30, 28)), (.6, 0, sino(1.6, 87, .6))))
    S["anthares_volta"] = (-5, soma((1, 0, ar(.7, 900, 160, .3, .5)), (.6, 0, sino(1.1, 196, .35))))
    return S


if __name__ == "__main__":
    for nome, (db, x) in sons().items():
        x = np.tanh(x / np.abs(x).max() * 1.25)
        n = min(len(x), int(.012 * SR))
        x[-n:] *= np.linspace(1, 0, n)
        x = x / np.abs(x).max() * 10 ** (db / 20)
        with tempfile.NamedTemporaryFile(suffix=".wav") as f:
            wavfile.write(f.name, SR, (x * 32767).astype(np.int16))
            subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", f.name, "-c:a", "libvorbis", "-q:a", "5", os.path.join(PASTA, nome + ".ogg")], check=True)
        print(nome, "%.2f s" % (len(x) / SR))
