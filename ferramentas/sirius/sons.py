"""Sons próprios do Sirius e do Raijin, sintetizados do zero: estalo elétrico, trovão que rola, tambor fundo e a voz do lobo.
Uso: python ferramentas/sirius/sons.py   ->  assets/sfx/sirius_*.ogg   (precisa de numpy, scipy e ffmpeg)
Peças de som (ar, estalo, baque) são as do Valeron: ferramentas/valeron/sons.py. Quando toca: data/efeitos_skill/sirius.json."""
import os
import subprocess
import sys
import tempfile
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../valeron"))
from sons import SR, PASTA, ar, estalo, baque, soma, tempo

rng = np.random.default_rng(5)


def chiado(d, denso=90, f0=1200, f1=9000, cai=.2):
    """eletricidade: estalos curtos ao acaso, cada vez mais raros"""
    t = tempo(d)
    x = np.zeros(len(t))
    for _ in range(int(denso * d) + 3):
        i = int(rng.random() ** 1.6 * len(t) * .95)
        n = int(SR * rng.uniform(.002, .009))
        n = min(n, len(t) - i)
        x[i:i + n] += rng.normal(0, 1, n) * np.exp(-np.arange(n) / (n * .3)) * rng.uniform(.3, 1)
    x = sosfilt(butter(2, [f0, f1], "band", fs=SR, output="sos"), x)
    return x / max(1e-6, np.abs(x).max()) * np.exp(-t / max(.05, cai * 2.2))


def zumbido(d, f0, f1, cai=9.):
    """arco elétrico: onda áspera que treme"""
    t = tempo(d)
    fase = 2 * np.pi * np.cumsum(f0 * (f1 / f0) ** (t / d)) / SR
    x = np.tanh(3 * np.sin(fase) + 1.5 * np.sin(2.02 * fase)) * (.6 + .4 * np.sin(2 * np.pi * 47 * t))
    return sosfilt(butter(2, 3200, fs=SR, output="sos"), x) * np.exp(-t / cai) * np.minimum(1, t / .005)


def trovao(d, rola=.5):
    t = tempo(d)
    x = sosfilt(butter(3, 160, fs=SR, output="sos"), rng.normal(0, 1, len(t)))
    onda = np.interp(t, np.linspace(0, d, 14), rng.uniform(.35, 1, 14))
    return x / np.abs(x).max() * onda * np.exp(-t / rola) * np.minimum(1, t / .01)


def voz(d, tons, aspero=.35, garganta=(500, 1100)):
    """voz de lobo: altura que segue `tons`, dois formantes e sopro"""
    t = tempo(d)
    f = np.interp(t / d, np.linspace(0, 1, len(tons)), tons) * (1 + .012 * np.sin(2 * np.pi * 5.5 * t))
    fase = 2 * np.pi * np.cumsum(f) / SR
    x = sum(np.sin(k * fase + aspero * 6 * np.sin(fase * .5)) / k for k in range(1, 9)) + rng.normal(0, aspero, len(t))
    y = sum(sosfilt(butter(1, [g * .8, g * 1.25], "band", fs=SR, output="sos"), x) for g in garganta) + .4 * sosfilt(butter(2, 420, fs=SR, output="sos"), x)
    return y / np.abs(y).max() * np.sin(np.pi * np.clip(t / d, 0, 1)) ** .5


def sons():
    S = {}
    for i in range(3):
        S["sirius_centelha_%d" % (i + 1)] = (-6, soma((1, 0, zumbido(.16, 900 + 90 * i, 260, .06)), (.7, 0, chiado(.18, 120, cai=.05)), (.4, 0, baque(.08, 260, 120, .02))))
        S["sirius_acerto_%d" % (i + 1)] = (-4, soma((1, 0, estalo(.07, 700, 8000, .014)), (.8, 0, chiado(.22, 160, cai=.06)), (.8, 0, baque(.16, 190 - 12 * i, 70, .04))))
        S["sirius_presas_%d" % (i + 1)] = (-6, soma((1, 0, ar(.16, 900, 4800, .3, .5)), (.8, .01, zumbido(.14, 1300 + 120 * i, 500, .05)), (.6, .05, zumbido(.14, 1100 + 120 * i, 420, .05)), (.35, 0, voz(.16, (190, 150), .7))))
    S["sirius_carga"] = (-6, soma((1, 0, zumbido(1.3, 90, 420, 9.)[::1] * np.linspace(.2, 1, len(tempo(1.3)))), (.6, 0, chiado(1.3, 60, cai=4.))))
    S["sirius_lanca"] = (-1, soma((1, 0, estalo(.16, 300, 9000, .035)), (.9, 0, zumbido(.42, 700, 110, .14)), (.9, 0, baque(.40, 170, 45, .10)), (.6, .02, chiado(.5, 140, cai=.15)), (.5, .04, trovao(.8, .25))))
    S["sirius_sobe"] = (-5, soma((1, 0, zumbido(.55, 160, 1300, .5)), (.7, 0, chiado(.55, 80, cai=.4)), (.6, 0, baque(.2, 150, 70, .05))))
    for i in range(2):
        S["sirius_trovao_%d" % (i + 1)] = (-1, soma((1, 0, estalo(.22, 200, 9000, .05)), (1, 0, baque(.7, 130 - 12 * i, 34, .17)), (.8, .03, trovao(1.4, .45)), (.5, 0, chiado(.6, 150, cai=.16))))
        S["sirius_mordida_%d" % (i + 1)] = (-4, soma((1, 0, estalo(.06, 500, 6000, .012)), (.8, .05, estalo(.06, 400, 5000, .012)), (.8, 0, voz(.24, (170 - 10 * i, 110), .9)), (.6, 0, chiado(.2, 140, cai=.05))))
    S["sirius_estala"] = (-5, soma((1, 0, chiado(.34, 220, cai=.10)), (.6, 0, zumbido(.2, 1200, 300, .06)), (.5, 0, baque(.14, 180, 70, .04))))
    S["sirius_passo"] = (-3, soma((1, 0, ar(.36, 400, 5200, .6, .5)), (.8, 0, zumbido(.34, 320, 1400, .3)), (.6, 0, chiado(.4, 140, cai=.12)), (.5, .28, baque(.18, 150, 60, .05))))
    S["sirius_uivo"] = (-2, soma((1, 0, voz(1.15, (240, 420, 470, 460, 380, 300), .12, (560, 1250))), (.45, .03, voz(1.1, (360, 630, 700, 690, 560, 440), .10, (700, 1500))), (.35, 0, chiado(.8, 50, cai=.4)), (.4, 0, trovao(1.0, .4))))
    S["sirius_rugido"] = (-1, soma((1, 0, voz(.70, (95, 130, 120, 80), 1.1, (420, 980))), (.8, .02, trovao(.8, .3)), (.5, 0, chiado(.5, 100, cai=.2)), (.5, 0, baque(.3, 130, 50, .08))))
    S["sirius_volta"] = (-5, soma((1, 0, zumbido(.4, 900, 120, .18)), (.7, 0, ar(.45, 3000, 400, .4, .5)), (.5, .1, baque(.3, 120, 55, .08))))
    n = len(tempo(4.1))
    corpo = np.minimum(1, np.linspace(0, 4.1, n) / .05) * np.minimum(1, (4.1 - np.linspace(0, 4.1, n)) / .35)
    S["sirius_ira"] = (-2, soma((1, 0, zumbido(4.1, 85, 78, 99.) * corpo), (.7, 0, (trovao(4.1, 9.)) * corpo), (.6, 0, chiado(4.1, 90, cai=9.) * corpo), (.8, 0, voz(1.1, (110, 150, 130, 90), 1.1, (450, 1000))), (.9, 0, baque(.7, 130, 34, .16))))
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
