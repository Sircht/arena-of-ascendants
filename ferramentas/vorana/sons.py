"""Sons próprios da Vorana, sintetizados do zero (sem amostra de terceiros): estalo de pistola, fósforo e fogo.
Uso: python ferramentas/vorana/sons.py   ->  assets/sfx/vorana_*.ogg   (precisa de numpy, scipy e ffmpeg)
Peças de som (ar, estalo, baque, brasa) são as mesmas do Valeron: ferramentas/valeron/sons.py.
Quando cada um toca: data/efeitos_skill/vorana.json."""
import os
import subprocess
import sys
import tempfile
import numpy as np
from scipy.io import wavfile
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../valeron"))
from sons import SR, PASTA, ar, estalo, baque, brasa, aco, filtro, soma, tempo, rng


def apito(d, f0, f1, cai):
    """tom que desce rápido: o "piu" quente do tiro"""
    t = tempo(d)
    f = f1 + (f0 - f1) * np.exp(-t / (d * .22))
    fase = 2 * np.pi * np.cumsum(f) / SR
    return (np.sin(fase) + .35 * np.sin(2 * fase)) * np.exp(-t / cai) * np.minimum(1, t / .001)


def risco(d):
    """cabeça de fósforo raspando: chiado granulado que acelera e pega fogo"""
    t = tempo(d)
    g = np.abs(np.sin(2 * np.pi * np.cumsum(60 + 260 * (t / d)) / SR)) ** 3
    return filtro(rng.normal(size=len(t)), 1800, 9000) * g * np.minimum(1, t / .01) * (1 - t / d) ** .6


def sons():
    S = {}
    for i in range(3):
        S["vorana_tiro_%d" % (i + 1)] = (-5, soma((1, 0, estalo(.05, 900, 7000, .008)), (.75, 0, apito(.14, 1250 + 90 * i, 260, .035)), (.7, 0, baque(.12, 230, 90, .028)), (.45, .012, brasa(.24, .01, .07))))
    for i in range(2):
        S["vorana_acerto_%d" % (i + 1)] = (-5, soma((1, 0, estalo(.07, 500, 5200, .014)), (.8, 0, baque(.16, 190 + 20 * i, 75, .04)), (.6, .008, brasa(.26, .01, .08))))
    S["vorana_engatilha"] = (-6, soma((.8, 0, estalo(.03, 2000, 9000, .004)), (.5, .002, aco(.10, 2300, .018, 4)), (1, .10, estalo(.03, 1500, 8000, .005)), (.6, .102, aco(.12, 1750, .022, 4)), (.55, .03, brasa(.26, .22, .05))))
    for i in range(2):
        S["vorana_tiro_forte_%d" % (i + 1)] = (-1, soma((1, 0, baque(.45, 210 - 15 * i, 48, .10)), (.9, 0, estalo(.12, 400, 6500, .022)), (.5, 0, apito(.30, 900, 130, .08)), (.7, .02, brasa(.65, .02, .20))))
    for i in range(2):
        S["vorana_explode_%d" % (i + 1)] = (-2, soma((1, 0, baque(.55, 175 - 12 * i, 42, .13)), (.7, 0, estalo(.16, 200, 4200, .035)), (.85, .01, brasa(.70, .02, .22))))
    S["vorana_aro"] = (-3, soma((.8, 0, ar(.46, 260, 1500, .45, .5)), (.5, .02, risco(.20)), (1, .19, brasa(.70, .03, .24)), (.8, .19, baque(.35, 150, 55, .09))))
    S["vorana_risca"] = (-4, soma((1, 0, risco(.24)), (.6, .02, ar(.32, 400, 1900, .3, .5)), (.9, .13, brasa(.60, .03, .20))))
    S["vorana_giro"] = (-9, soma((1, 0, ar(.55, 220, 950, .5, .6)), (.6, .05, brasa(.50, .15, .18))))
    S["vorana_ult"] = (-1, soma((.6, 0, brasa(.34, .30, .05)), (.5, 0, ar(.36, 200, 1700, .88, .5)), (1, .33, baque(1.1, 180, 34, .28, .08)), (.8, .33, estalo(.22, 150, 4000, .05)), (.9, .34, brasa(1.2, .03, .40)), (.35, .33, apito(.5, 700, 90, .15))))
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
