"""Sons próprios do Atlas, sintetizados do zero (sem amostra de terceiros): pedra pesada, chão que cede e céu.
Uso: python ferramentas/atlas/sons.py   ->  assets/sfx/atlas_*.ogg   (precisa de numpy, scipy e ffmpeg)
Onde mudar: a lista SONS, cada som é a soma de poucas peças (baque, pedra, cascalho, vento, sino)."""
import os
import subprocess
import tempfile
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt

SR = 44100
PASTA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/sfx")
rng = np.random.default_rng(3)


def tempo(d):
    return np.arange(int(d * SR)) / SR


def filtro(x, baixo=None, alto=None, ordem=2):
    if baixo and alto:
        return sosfilt(butter(ordem, [baixo, alto], "band", fs=SR, output="sos"), x)
    if alto:
        return sosfilt(butter(ordem, alto, "low", fs=SR, output="sos"), x)
    return sosfilt(butter(ordem, baixo, "high", fs=SR, output="sos"), x)


def baque(d, f0, f1, cai, queda=.05):
    """grave que desce de f0 a f1: o peso"""
    t = tempo(d)
    f = f1 + (f0 - f1) * np.exp(-t / queda)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / cai) * np.minimum(1, t / .002)


def pedra(d, base, cai, n=9, brilho=1.0):
    """bloco batendo em bloco: modos desafinados que morrem rápido, mais o estalo"""
    t = tempo(d)
    y = np.zeros_like(t)
    for k in range(n):
        f = base * (1 + k * .73 + rng.uniform(-.18, .18))
        y += np.sin(2 * np.pi * f * t + rng.uniform(0, 6.28)) * np.exp(-t / (cai / (1 + k * .55))) / (1 + k * .5) * brilho ** k
    est = filtro(rng.normal(size=len(t)), 700, 5200) * np.exp(-t / .010)
    return y * .42 + est * .55


def cascalho(d, taxa, cai, baixo=500, alto=4200, ataque=.0):
    """lascas caindo: grãos curtos espalhados"""
    n = int(d * SR)
    y = np.zeros(n + 4000)
    for t0 in rng.uniform(0, d, int(taxa * d)):
        a = np.exp(-t0 / cai) * min(1, t0 / max(ataque, 1e-4)) * rng.uniform(.2, 1) ** 2
        m = int(rng.uniform(.004, .022) * SR)
        g = rng.normal(size=m) * np.exp(-np.arange(m) / (m / 4)) + np.sin(2 * np.pi * rng.uniform(400, 2600) * np.arange(m) / SR) * np.exp(-np.arange(m) / (m / 5))
        i = int(t0 * SR)
        y[i:i + m] += g * a
    return filtro(y[:n], baixo, alto)


def ruido(d, baixo, alto, env):
    t = tempo(d)
    x = filtro(rng.normal(size=len(t)), baixo, alto)
    return x / np.abs(x).max() * env(t / d)


def sino(d, notas, cai, tremor=5.0, ataque=.02):
    """brilho do céu: parciais limpos com batimento leve"""
    t = tempo(d)
    y = sum(np.sin(2 * np.pi * f * t * (1 + (k % 2) * .0025)) * np.exp(-t / (cai / (1 + k * .3))) / (1 + k * .6) for k, f in enumerate(notas))
    return y * np.minimum(1, t / ataque) * (1 + .18 * np.sin(2 * np.pi * tremor * t)) / 2


def soma(*partes):
    """(ganho, atraso em segundos, som)"""
    n = max(int(a * SR) + len(x) for _, a, x in partes)
    y = np.zeros(n)
    for g, a, x in partes:
        i = int(a * SR)
        y[i:i + len(x)] += x / max(1e-6, np.abs(x).max()) * g
    return y


sobe = lambda p: lambda u: u ** p
sino_env = lambda u: np.sin(np.pi * u) ** 1.3
cai_ = lambda k: lambda u: np.exp(-u * k)


def ciclo(x, fade=.12):
    """emenda o fim no começo para repetir sem estalo"""
    m = int(fade * SR)
    r = np.linspace(0, 1, m)
    y = x[:-m].copy()
    y[:m] = x[:m] * np.sqrt(r) + x[-m:] * np.sqrt(1 - r)
    return y


def sons():
    S = {}
    for i in range(3):
        S["atlas_passo_%d" % (i + 1)] = (-9, soma((1, 0, baque(.30, 105 + 8 * i, 44, .075)), (.42, .002, pedra(.22, 210 + 22 * i, .045)), (.30, .02, cascalho(.24, 90, .07))))
        S["atlas_acerto_%d" % (i + 1)] = (-4, soma((.9, 0, baque(.26, 190 + 14 * i, 62, .06)), (1, 0, pedra(.28, 330 + 45 * i, .055, 10)), (.42, .015, cascalho(.28, 150, .08, 900, 6000))))
    S["atlas_soco_prep"] = (-10, soma((1, 0, ruido(.26, 160, 900, sobe(1.6))), (.45, .0, cascalho(.24, 120, .5, 300, 1800))))
    for i in range(2):
        S["atlas_soco_%d" % (i + 1)] = (-5, soma((1, 0, baque(.34, 150 + 16 * i, 48, .085)), (.7, 0, pedra(.30, 240 + 40 * i, .06)), (.5, 0, ruido(.20, 300, 2400, cai_(7))), (.28, .03, cascalho(.30, 90, .10))))
    S["atlas_marreta"] = (-2, soma((1, 0, baque(.80, 140, 34, .20, .07)), (.75, 0, pedra(.55, 150, .11, 12)), (.6, .004, ruido(.55, 90, 1500, cai_(6))), (.5, .05, cascalho(.80, 130, .26)), (.18, .02, sino(.7, [523, 784, 1175], .22))))
    S["atlas_q_prep"] = (-8, soma((1, 0, ruido(.32, 120, 700, sobe(2))), (.7, 0, np.sin(2 * np.pi * np.cumsum(70 + 160 * (tempo(.32) / .32) ** 2) / SR) * (tempo(.32) / .32) ** 1.2)))
    t = tempo(1.72)
    gira = .55 + .45 * np.sin(2 * np.pi * 2.5 * t - 1)
    S["atlas_q_orbita"] = (-6, soma((1, 0, (np.sin(2 * np.pi * 52 * t) + .6 * np.sin(2 * np.pi * 78.4 * t)) * np.minimum(1, t / .08) * np.minimum(1, (1.72 - t) / .30)),
                                   (.55, 0, filtro(rng.normal(size=len(t)), 220, 1300) * gira * np.minimum(1, t / .1) * np.minimum(1, (1.72 - t) / .35)),
                                   (.22, .02, sino(1.6, [392, 587, 880, 1319], .9, 2.5, .12)), (.28, 0, cascalho(1.6, 40, 2.0))))
    S["atlas_q_fim"] = (-8, soma((1, 0, baque(.45, 120, 40, .11)), (.4, 0, sino(.6, [587, 880, 1319], .18)), (.3, .02, cascalho(.35, 90, .12))))
    S["atlas_e_abre"] = (-11, soma((1, 0, ruido(.30, 200, 1200, sino_env)), (.5, 0, cascalho(.28, 90, .4, 300, 1600))))
    S["atlas_e_palma"] = (-3, soma((1, 0, pedra(.45, 290, .09, 12)), (.9, 0, baque(.40, 210, 58, .08)), (.45, 0, ruido(.35, 500, 5000, cai_(9))), (.30, .01, sino(.7, [440, 660, 990, 1480], .22))))
    S["atlas_e_pilar"] = (-5, soma((1, .0, baque(.60, 95, 38, .17)), (.8, 0, ruido(.45, 70, 800, sino_env)), (.75, .02, cascalho(.60, 190, .22, 300, 3200)), (.55, .20, pedra(.35, 170, .08))))
    t = tempo(.78)
    S["atlas_r_canal"] = (-6, soma((1, 0, np.sin(2 * np.pi * np.cumsum(48 + 60 * (t / .78) ** 2) / SR) * (t / .78) ** .7), (.6, 0, ruido(.78, 300, 3800, sobe(2.2))),
                                  (.5, 0, sino(.78, [262, 392, 523, 784, 1175], 3.0, 9, .5)), (.35, .1, cascalho(.65, 70, 3.0, 300, 2400, .3))))
    S["atlas_r_queda"] = (-0.5, soma((1, 0, baque(1.6, 150, 28, .42, .10)), (.75, 0, ruido(1.2, 60, 1800, cai_(5))), (.6, 0, pedra(.7, 120, .15, 12)), (.55, .06, cascalho(1.4, 150, .40, 300, 4500)),
                                    (.34, .03, sino(1.6, [262, 392, 587, 880, 1319], .55, 4))))
    S["atlas_s_arranca"] = (-5, soma((1, 0, baque(.5, 120, 40, .13)), (.7, 0, ruido(.5, 100, 900, sino_env)), (.5, .02, cascalho(.45, 150, .2))))
    t = tempo(1.32)
    trem = .62 + .38 * np.abs(np.sin(2 * np.pi * 2.5 * t))
    S["atlas_s_marcha"] = (-9, ciclo(soma((1, 0, filtro(rng.normal(size=len(t)), 45, 170) * trem), (.45, 0, filtro(rng.normal(size=len(t)), 250, 1100) * trem), (.35, 0, cascalho(1.32, 90, 9)))))
    S["atlas_s_impacto"] = (-1, soma((1, 0, baque(1.1, 160, 32, .28, .08)), (.85, 0, pedra(.6, 140, .13, 12)), (.7, 0, ruido(.8, 80, 2200, cai_(6))), (.6, .03, cascalho(1.0, 190, .30))))
    S["atlas_placa"] = (-13, soma((1, 0, pedra(.22, 420, .04)), (.4, .01, sino(.4, [880, 1319], .12))))
    return S


if __name__ == "__main__":
    for nome, (db, x) in sons().items():
        x = filtro(x, 28)
        x = np.tanh(x / np.abs(x).max() * 1.5)          # cola as camadas
        x = x / np.abs(x).max() * 10 ** (db / 20) * .89
        if nome != "atlas_s_marcha":
            m = int(.012 * SR)
            x[-m:] *= np.linspace(1, 0, m)
        w = os.path.join(tempfile.gettempdir(), nome + ".wav")
        wavfile.write(w, SR, (x * 32767).astype(np.int16))
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", w, "-c:a", "libvorbis", "-q:a", "5", os.path.join(PASTA, nome + ".ogg")], check=True)
        print("%-18s %.2f s  pico %+.1f dB  média %+.1f dB" % (nome, len(x) / SR, 20 * np.log10(np.abs(x).max()), 20 * np.log10(np.sqrt((x ** 2).mean()))))
