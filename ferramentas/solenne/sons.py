"""Sons próprios da Solenne, sintetizados do zero: espingarda curta e quente, vidro fino e um coro de sino claro na cura.
Uso: python ferramentas/solenne/sons.py   ->  assets/sfx/solenne_*.ogg   (precisa de numpy, scipy e ffmpeg)
Peças de som (ar, estalo, baque, aco) são as do Valeron: ferramentas/valeron/sons.py. Quando toca: data/efeitos_skill/solenne.json."""
import os
import subprocess
import sys
import tempfile
import numpy as np
from scipy.io import wavfile
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../valeron"))
from sons import SR, PASTA, ar, estalo, baque, aco, filtro, soma, tempo


def polvora(d, cai, semente):
    """estouro de cano largo: ruído que escurece enquanto morre"""
    r = np.random.default_rng(500 + semente)
    t = tempo(d)
    x = r.normal(size=len(t))
    claro, escuro = filtro(x, 300, 7000), filtro(x, 60, 900)
    return claro / np.abs(claro).max() * np.exp(-t / (cai * .35)) + 1.1 * escuro / np.abs(escuro).max() * np.exp(-t / cai)


def sino(d, notas, cai, passo=.0):
    """sininhos claros, um depois do outro"""
    y = np.zeros(int(d * SR))
    for i, f in enumerate(notas):
        a = int(i * passo * SR)
        t = tempo(d)[:len(y) - a]
        y[a:] += (np.sin(2 * np.pi * f * t) + .35 * np.sin(2 * np.pi * f * 2.01 * t) + .12 * np.sin(2 * np.pi * f * 3.9 * t)) * np.exp(-t / cai) * np.minimum(1, t / .004)
    return y


def vidro(d, n, semente):
    r = np.random.default_rng(700 + semente)
    y = np.zeros(int(d * SR))
    for t0 in np.sort(r.uniform(0, d * .45, n) ** 1.2):
        t = tempo(d)[:len(y) - int(t0 * SR)]
        y[int(t0 * SR):] += np.sin(2 * np.pi * r.uniform(2600, 7800) * t) * np.exp(-t / r.uniform(.015, .06)) * r.uniform(.3, 1)
    return y


def sons():
    S = {}
    for i in range(3):
        S["solenne_tiro_%d" % (i + 1)] = (-3, soma((1, 0, polvora(.42, .075, i)), (.9, 0, baque(.26, 190 - 12 * i, 52, .06)), (.22, .01, sino(.4, (1175 + 40 * i,), .10))))
        S["solenne_acerto_%d" % (i + 1)] = (-5, soma((1, 0, estalo(.07, 900, 7000, .014)), (.6, 0, baque(.14, 230 + 20 * i, 90, .035)), (.25, 0, sino(.22, (1760 + 110 * i,), .05))))
        S["solenne_cura_%d" % (i + 1)] = (-7, soma((1, 0, sino(.75, ((784, 1175), (880, 1319), (988, 1480))[i], .22, .07)), (.12, 0, ar(.4, 900, 3200, .4, .5))))
    S["solenne_recarga"] = (-6, soma((.8, 0, estalo(.05, 900, 5000, .008)), (.6, .005, aco(.12, 1300, .03, 4)), (.5, .16, estalo(.04, 1500, 7000, .006)), (1, .34, estalo(.06, 600, 4200, .010)), (.8, .345, aco(.18, 820, .045, 5)), (.6, .34, baque(.10, 180, 90, .03))))
    S["solenne_foca"] = (-6, soma((1, 0, ar(.30, 500, 3400, .85, .4)), (.4, 0, sino(.30, (587, 880), .2, .1))))
    S["solenne_raio"] = (-2, soma((1, 0, polvora(.55, .10, 7)), (.9, 0, baque(.34, 220, 46, .08)), (.45, .01, sino(.8, (880, 1319), .28)), (.4, 0, ar(.5, 3600, 700, .1, .4))))
    S["solenne_joga"] = (-6, soma((1, 0, ar(.26, 350, 1700, .4, .5)), (.25, .03, vidro(.2, 3, 1))))
    S["solenne_quebra"] = (-3, soma((1, 0, vidro(.7, 26, 2)), (.9, 0, estalo(.08, 1500, 9000, .014)), (.5, 0, baque(.2, 160, 70, .05)), (.55, .05, sino(1.1, (523, 784, 1047), .40, .06))))
    S["solenne_propulsao"] = (-1, soma((1, 0, polvora(.60, .11, 9)), (1, 0, baque(.45, 170, 38, .11)), (.5, .02, ar(.42, 300, 1800, .25, .5))))
    t = tempo(.95)
    sobe = np.sin(2 * np.pi * np.cumsum(196 + 392 * (t / .95) ** 2) / SR) * (t / .95) ** 1.6
    S["solenne_carga"] = (-4, soma((.7, 0, sobe), (.6, 0, ar(.95, 200, 2600, .95, .45)), (.5, .1, sino(.85, (392, 494, 587, 784), .35, .19))))
    S["solenne_nascer"] = (0, soma((1, 0, polvora(1.3, .24, 11)), (1, 0, baque(1.0, 160, 30, .26)), (.6, .02, sino(1.9, (392, 494, 587, 784, 1175), .75, .035)), (.4, .02, ar(1.0, 2600, 400, .1, .5))))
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
