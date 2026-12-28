"""Sons próprios do Gravion, sintetizados do zero: aço que canta, ar puxado e baque grave de peso.
Uso: python ferramentas/gravion/sons.py   ->  assets/sfx/gravion_*.ogg   (precisa de numpy, scipy e ffmpeg)
Peças de som (ar, estalo, baque, aco) são as do Valeron: ferramentas/valeron/sons.py. Quando toca: data/efeitos_skill/gravion.json."""
import os
import subprocess
import sys
import tempfile
import numpy as np
from scipy.io import wavfile
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../valeron"))
from sons import SR, PASTA, ar, estalo, baque, aco, soma, tempo


def zumbido(d, f0, f1, cai, treme=0.0):
    """tom grave que escorrega de f0 a f1: o peso que ele muda de lugar"""
    t = tempo(d)
    f = f0 + (f1 - f0) * (t / d) ** .7
    fase = 2 * np.pi * np.cumsum(f * (1 + treme * np.sin(2 * np.pi * 11 * t))) / SR
    return (np.sin(fase) + .4 * np.sin(2 * fase) + .2 * np.sin(3 * fase)) * np.minimum(1, t / .015) * np.exp(-np.maximum(0, t - d * .55) / cai)


def sons():
    S = {}
    for i in range(3):
        S["gravion_lanca_%d" % (i + 1)] = (-6, soma((1, 0, ar(.20, 700 + 80 * i, 3600, .25, .5)), (.45, .005, aco(.22, 2100 + 160 * i, .045, 4)), (.5, 0, baque(.09, 260, 120, .02))))
        S["gravion_corte_%d" % (i + 1)] = (-4, soma((1, 0, estalo(.05, 1200, 8000, .010)), (.6, .002, aco(.20, 1700 + 210 * i, .040, 4)), (.7, 0, baque(.14, 210, 85, .032))))
        S["gravion_crava_%d" % (i + 1)] = (-7, soma((.9, 0, baque(.10, 320, 130, .02)), (.8, .002, aco(.34, 980 + 120 * i, .085, 5)), (.5, 0, estalo(.04, 900, 6000, .008))))
    S["gravion_esfera"] = (-5, soma((1, 0, zumbido(.42, 150, 330, .10, .03)), (.5, 0, ar(.38, 300, 1500, .3, .5))))
    for i in range(2):
        S["gravion_estouro_%d" % (i + 1)] = (-2, soma((1, 0, baque(.48, 190 - 14 * i, 46, .11)), (.6, 0, estalo(.12, 300, 5000, .025)), (.6, .01, zumbido(.34, 300, 90, .08))))
    S["gravion_batida"] = (-2, soma((1, 0, baque(.42, 160, 40, .10)), (.9, 0, estalo(.14, 200, 3600, .030)), (.4, .01, aco(.3, 620, .06, 4))))
    S["gravion_volta"] = (-4, soma((1, 0, ar(.44, 500, 3200, .8, .5)), (.5, .02, aco(.40, 1500, .10, 5)), (.5, .30, aco(.26, 2300, .05, 4)), (.5, 0, zumbido(.34, 120, 260, .05))))
    S["gravion_puxa"] = (-3, soma((1, 0, ar(.30, 380, 2600, .65, .5)), (.8, 0, zumbido(.28, 110, 300, .05)), (.5, .18, aco(.22, 1900, .045, 4))))
    S["gravion_zera"] = (-7, soma((1, 0, aco(.40, 2600, .10, 4)), (.8, .07, aco(.45, 3400, .12, 4))))
    S["gravion_onda"] = (-2, soma((1, 0, zumbido(.70, 70, 210, .18, .04)), (.7, 0, ar(.60, 200, 1400, .35, .5)), (.6, 0, baque(.40, 140, 48, .10))))
    S["gravion_ergue"] = (-4, soma((1, 0, zumbido(1.08, 60, 190, .06, .05)), (.5, .1, ar(.95, 250, 2200, .9, .5))))
    S["gravion_queda"] = (-1, soma((1, 0, baque(.95, 170, 32, .24)), (.8, 0, estalo(.20, 150, 4200, .045)), (.7, .005, aco(.80, 760, .20, 6)), (.5, .02, aco(.60, 1240, .14, 5))))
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
