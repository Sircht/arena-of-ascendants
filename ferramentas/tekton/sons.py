"""Sons próprios do Tekton, sintetizados do zero: vidro afinado, pedra que assenta e acordes que abrem.
Uso: python ferramentas/tekton/sons.py   ->  assets/sfx/tekton_*.ogg   (precisa de numpy, scipy e ffmpeg)
Peças de som (ar, estalo, baque, aco) são as do Valeron: ferramentas/valeron/sons.py. Quando toca: data/efeitos_skill/tekton.json."""
import os
import subprocess
import sys
import tempfile
import numpy as np
from scipy.io import wavfile
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../valeron"))
from sons import SR, PASTA, ar, estalo, baque, soma, tempo

LA = 220.0
NOTAS = [1, 1.2, 1.5, 1.8, 2.25, 3]        # acorde menor aberto: o mesmo para todas as skills, por isso combinam


def vidro(d, f, cai, ataque=.004):
    """sino de vidro: parciais que não são múltiplos e um tremor lento"""
    t = tempo(d)
    x = sum(a * np.sin(2 * np.pi * f * k * t + i) * np.exp(-t / (cai / (1 + i * .7))) for i, (k, a) in enumerate(((1, 1), (2.76, .5), (5.4, .28), (8.93, .12))))
    return x * np.minimum(1, t / ataque) * (1 + .15 * np.sin(2 * np.pi * 6 * t))


def coro(d, f, sobe=1.0):
    """acorde sustentado que abre: o espaço respondendo"""
    t = tempo(d)
    env = np.sin(np.pi * np.clip(t / d, 0, 1)) ** .7
    fase = 2 * np.pi * np.cumsum(f * (1 + (sobe - 1) * t / d)) / SR
    return sum(np.sin(fase * k * (1 + .002 * j)) / (1 + j) for j, k in enumerate((1, 1.003, 1.5, 2, 3.01))) * env


def sons():
    S = {}
    n = [LA * k for k in NOTAS]
    for i in range(3):
        S["tekton_prisma_%d" % (i + 1)] = (-6, soma((1, 0, vidro(.26, n[2 + i] * 2, .06)), (.7, 0, ar(.18, 900, 4200, .3, .5)), (.4, 0, baque(.08, 300, 140, .02))))
        S["tekton_acerto_%d" % (i + 1)] = (-4, soma((1, 0, estalo(.06, 900, 7000, .012)), (.8, .002, vidro(.24, n[1 + i] * 2, .05)), (.7, 0, baque(.15, 200, 80, .035))))
        S["tekton_lasca_%d" % (i + 1)] = (-5, soma((1, 0, estalo(.07, 700, 6000, .014)), (.7, 0, vidro(.30, n[3 + i % 2] * 1.5, .06)), (.6, 0, baque(.12, 260, 110, .03))))
    S["tekton_dobra"] = (-3, soma((1, 0, vidro(.45, n[3] * 2, .10)), (.9, .05, vidro(.45, n[5] * 2, .11)), (.4, 0, ar(.22, 1200, 5200, .4, .5))))
    S["tekton_chama"] = (-6, soma((1, 0, coro(.62, n[2], 1.5)), (.6, .10, ar(.50, 300, 2600, .9, .5))))
    for i in range(2):
        S["tekton_queda_%d" % (i + 1)] = (-2, soma((1, 0, baque(.55, 170 - 14 * i, 42, .12)), (.8, 0, estalo(.14, 180, 3800, .030)), (.55, .01, vidro(.60, n[0 + i], .16))))
    S["tekton_some"] = (-9, soma((1, 0, vidro(.40, n[4] * 2, .09)), (.8, .07, vidro(.40, n[2] * 2, .09))))
    S["tekton_quebra"] = (-2, soma((1, 0, estalo(.20, 400, 8000, .045)), (.8, 0, baque(.34, 190, 60, .08)), (.7, .01, vidro(.55, n[5], .10)), (.5, .06, vidro(.45, n[4] * 1.9, .08)), (.4, .12, vidro(.40, n[3] * 2.3, .07))))
    S["tekton_linha"] = (-3, soma((1, 0, coro(.70, n[2] * 2, 1.2)), (.8, .28, vidro(.60, n[2] * 2, .15)), (.6, .30, vidro(.60, n[4] * 2, .14)), (.5, .18, ar(.26, 800, 5000, .7, .5))))
    S["tekton_prende"] = (-3, soma((1, 0, estalo(.08, 600, 6000, .018)), (1, 0, vidro(.42, n[1] * 2, .10)), (.8, 0, baque(.20, 170, 70, .05))))
    S["tekton_transito"] = (-3, soma((1, 0, ar(.34, 500, 4600, .6, .5)), (.8, 0, coro(.36, n[2], 2.0)), (.6, .16, vidro(.36, n[5] * 2, .07))))
    S["tekton_piramide"] = (-1, soma((1, 0, coro(1.5, n[0] * .5, 1.5)), (.7, .05, coro(1.4, n[2], 1.34)), (.9, .58, baque(.70, 120, 38, .18)), (.6, .60, vidro(.90, n[4], .22)), (.5, .62, estalo(.16, 200, 5000, .035))))
    S["tekton_desaba"] = (-1, soma((1, 0, baque(1.0, 160, 30, .26)), (.9, 0, estalo(.30, 200, 6500, .07)), (.6, .02, vidro(.90, n[2], .20)), (.5, .09, vidro(.80, n[4] * 1.4, .15)), (.4, .17, vidro(.70, n[5] * 1.7, .12))))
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
