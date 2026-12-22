"""Sons próprios do Daiken, por síntese (sem sample de ninguém): palma no ar, sopro de pano, tigela que canta.
Uso (na raiz): python3 ferramentas/daiken/sons.py assets/sfx      precisa de numpy, scipy e ffmpeg
Cada som tem uma função curta. As três badaladas do Q usam a mesma tigela em notas diferentes:
ré, lá e o ré grave, para o ouvido saber em qual golpe está. Quando e quão alto tocam: data/efeitos_skill/daiken.json."""
import os
import subprocess
import sys
import tempfile
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt

SR = 44100
RE, LA = 293.66, 440.0
rng = np.random.default_rng(7)


def tempo(dur):
    return np.arange(int(dur * SR)) / SR


def ruido(dur, lo, hi):
    return sosfilt(butter(2, [lo, hi], "band", fs=SR, output="sos"), rng.standard_normal(int(dur * SR))) * 2.2


def env(t, sobe, cai):
    return np.clip(t / max(sobe, 1e-4), 0, 1) * np.exp(-np.maximum(0, t - sobe) / cai)


def sino_(t, centro, largura):
    return np.exp(-((t - centro) / largura) ** 2)


def sopro(dur, centro, largura, grave=350, agudo=2600):
    """vento de pano: o timbre abre até o meio do gesto e fecha depois"""
    t = tempo(dur)
    a = sino_(t, centro, largura)
    return a * (ruido(dur, grave, agudo) * .8 + ruido(dur, agudo, min(agudo * 3, 15000)) * .35 * a)


def tigela(dur, f, cai, brilho=1.0):
    """tigela que canta: parciais desafinados que batem devagar"""
    t, s = tempo(dur), 0
    for r, g, k in ((1, 1, 1), (1.004, .7, 1), (2.71, .45 * brilho, .55), (5.15, .22 * brilho, .3), (8.2, .10 * brilho, .15)):
        s = s + g * np.sin(2 * np.pi * f * r * t + r) * np.exp(-t / (cai * k))
    return s * np.clip(t / .004, 0, 1) * .5


def tapa(dur, corpo=150, seco=1.0):
    """palma batendo: estalo curto por cima de um tranco grave"""
    t = tempo(dur)
    f = corpo * (.45 + .55 * np.exp(-t / .03))
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * env(t, .002, .055) + ruido(dur, 900, 5200) * env(t, .0008, .014) * .8 * seco


def boom(dur, f0, f1, cai):
    t = tempo(dur)
    f = f1 + (f0 - f1) * np.exp(-t / .07)
    return np.tanh(1.6 * np.sin(2 * np.pi * np.cumsum(f) / SR) * env(t, .003, cai))


def lascas(dur, n, cai):
    s = np.zeros(int(dur * SR))
    for _ in range(n):
        i = int(min(rng.exponential(cai), dur - .05) * SR)
        g = ruido(.04, rng.uniform(500, 1500), rng.uniform(2200, 6000)) * env(tempo(.04), .0005, .007) * rng.uniform(.2, .8)
        s[i:i + len(g)] += g
    return s


def junta(dur, *partes):
    s = np.zeros(int(dur * SR))
    for atraso, ganho, x in partes:
        i = int(atraso * SR)
        x = x[:len(s) - i]
        s[i:i + len(x)] += ganho * x
    return s


def sons():
    S = {}
    for i, (c, f) in enumerate(((165, 1.0), (150, 1.12), (178, .94)), 1):
        S[f"daiken_palma_{i}"] = junta(.34, (0, .55, sopro(.16, .05, .035, 500, 3200)), (.028, 1, tapa(.2, c)), (.03, .16, tigela(.3, RE * 2 * f, .09)))
        S[f"daiken_acerto_{i}"] = junta(.36, (0, 1, tapa(.22, c * .8, 1.3)), (0, .5, boom(.2, 130, 62, .06)), (.01, .14, tigela(.34, LA * 2 * f, .1)))
        S[f"daiken_sopro_{i}"] = sopro(.24, .10 + .01 * i, .05, 420 + 60 * i, 2500)
    # Q1: estocada reta. Curto, seco, nota ré
    S["daiken_q1"] = junta(.75, (0, .7, sopro(.22, .05, .04, 700, 4200)), (0, 1, tapa(.25, 175)), (.005, .42, tigela(.75, RE, .22)))
    # Q2: volta inteira. O sopro dá a volta (dois picos) e a nota sobe para lá
    S["daiken_q2"] = junta(.95, (0, 1, sopro(.42, .07, .05, 380, 2800)), (0, .7, sopro(.42, .22, .07, 300, 1900)), (.02, .6, tapa(.25, 140, .5)), (.01, .44, tigela(.9, LA, .28)))
    # Q3: salto e chão. Subida no preparo; no impacto, grave, pedra e o ré de baixo
    S["daiken_q3_salto"] = junta(.4, (0, .8, sopro(.4, .24, .10, 300, 2200)), (0, .3, tigela(.4, RE * 1.5, .16, .4) * np.linspace(0, 1, int(.4 * SR)) ** 2))
    S["daiken_q3"] = junta(1.7, (0, 1.1, boom(.7, 125, 41, .20)), (0, .7, tapa(.3, 110, 1.2)), (.01, .55, lascas(.7, 26, .12)), (.01, .5, tigela(1.7, RE / 2, .55, 1.3)))
    # E: giro duplo que suga o ar, e o ar parando
    S["daiken_giro"] = junta(.5, (0, .8, sopro(.5, .10, .05, 420, 2600)), (0, 1, sopro(.5, .25, .06, 520, 3400)))
    S["daiken_ar_para"] = junta(1.2, (0, .9, boom(.5, 150, 55, .13)), (0, .6, sopro(.3, .02, .05, 250, 1500)), (0, .42, tigela(1.2, RE * .75, .4)), (.06, .22, tigela(1.1, RE * 1.5, .3)))
    # R: palmas batem, a aura abre; depois a onda em cone
    t = tempo(1.8)
    coro = sum(np.sin(2 * np.pi * RE / 2 * r * t * (1 + .002 * np.sin(5 * t + r))) for r in (1, 1.5, 2, 3)) * sino_(t, .38, .34) * .22
    S["daiken_aura_carga"] = junta(.45, (0, .9, sopro(.45, .30, .10, 250, 1700)), (0, .3, tigela(.45, RE, .3, .4) * np.linspace(0, 1, int(.45 * SR)) ** 1.5))
    S["daiken_aura"] = junta(1.9, (0, 1, tapa(.3, 130, 1.3)), (0, .8, boom(.6, 110, 48, .18)), (.03, 1, coro), (.02, .5, tigela(1.8, RE / 2, .7)), (.02, .25, tigela(1.8, LA, .5)))
    t = tempo(1.3)
    corpo = ruido(1.3, 90, 700) * np.clip(t / .04, 0, 1) * np.exp(-t / .28) + ruido(1.3, 900, 5200) * np.clip(t / .10, 0, 1) * np.exp(-t / .20) * .5
    S["daiken_onda"] = junta(1.7, (0, .9, corpo), (0, 1, boom(.8, 140, 38, .24)), (0, .6, tapa(.3, 120, 1.2)), (.01, .45, tigela(1.6, RE / 2, .5, 1.2)))
    S["daiken_aura_fim"] = junta(.7, (0, .4, tigela(.7, RE * .75, .25, .4)), (0, .5, sopro(.5, .10, .10, 250, 1300)))
    # Shift: pano no mortal, pouso leve com o escudo cantando
    S["daiken_mortal"] = junta(.5, *[(0, g, sopro(.5, c, .035, 350, 2600)) for c, g in ((.06, 1), (.17, .7), (.28, .5))])
    S["daiken_pouso"] = junta(.95, (0, .8, boom(.3, 120, 58, .07)), (0, .45, tapa(.2, 120, .5)), (.02, .3, tigela(.9, LA * 1.5, .3, .6)))
    return S


def main(pasta):
    for nome, s in sons().items():
        n = int(.012 * SR)
        s[-n:] *= np.linspace(1, 0, n)
        s = s / np.abs(s).max() * .80
        with tempfile.NamedTemporaryFile(suffix=".wav") as f:
            wavfile.write(f.name, SR, (s * 32767).astype(np.int16))
            subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", f.name, "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "5", os.path.join(pasta, nome + ".ogg")], check=True)
        print(f"{nome}: {len(s) / SR:.2f} s")


if __name__ == "__main__":
    main(sys.argv[1])
