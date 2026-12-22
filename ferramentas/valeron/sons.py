"""Sons próprios do Valeron, sintetizados do zero (sem amostra de terceiros): aço longo, brasa e peso de armadura.
Uso: python ferramentas/valeron/sons.py   ->  assets/sfx/valeron_*.ogg   (precisa de numpy, scipy e ffmpeg)
Onde mudar: a lista em sons(); cada som é a soma de poucas peças (ar, aço, brasa, baque, terra).
Quando cada um toca (preparo, impacto, saída): data/efeitos_skill/war.json."""
import os
import subprocess
import tempfile
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt

SR = 44100
PASTA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/sfx")
rng = np.random.default_rng(11)


def tempo(d):
    return np.arange(int(d * SR)) / SR


def filtro(x, baixo=None, alto=None, ordem=2):
    if baixo and alto:
        return sosfilt(butter(ordem, [baixo, alto], "band", fs=SR, output="sos"), x)
    return sosfilt(butter(ordem, alto or baixo, "low" if alto else "high", fs=SR, output="sos"), x)


def ar(d, f0, f1, pico=.45, largura=.55):
    """lâmina cortando o ar: ruído cuja altura sobe até o pico e cai (a passagem perto do ouvido)"""
    t = tempo(d)
    u = t / d
    env = np.where(u < pico, (u / pico) ** 2.2, np.exp(-(u - pico) * 6.5))
    f = f0 + (f1 - f0) * np.exp(-((u - pico) / .28) ** 2)
    x, y = rng.normal(size=len(t)), np.zeros(len(t))
    b = l = 0.0
    q = largura
    fr = 2 * np.sin(np.pi * np.minimum(f, 9000) / SR)
    for i in range(len(t)):                 # filtro de estado variável: a frequência anda a cada amostra
        l += fr[i] * b
        b += fr[i] * (x[i] - l - q * b)
        y[i] = b
    return y * env * np.minimum(1, (1 - u) / .08)


def aco(d, base, cai, n=8, brilho=.82):
    """aço vibrando: modos de barra (1; 2,76; 5,40; 8,93...) com batimento leve"""
    t = tempo(d)
    y = np.zeros_like(t)
    for k, r in enumerate([1, 1.52, 2.76, 3.31, 5.40, 6.73, 8.93, 11.3][:n]):
        f = base * r * rng.uniform(.992, 1.008)
        if f < 15000:
            y += (np.sin(2 * np.pi * f * t) + .5 * np.sin(2 * np.pi * f * 1.0035 * t)) * np.exp(-t / (cai / (1 + k * .32))) * brilho ** k
    return y * np.minimum(1, t / .0012)


def estalo(d, baixo, alto, cai):
    t = tempo(d)
    return filtro(rng.normal(size=len(t)), baixo, alto) * np.exp(-t / cai)


def baque(d, f0, f1, cai, queda=.05):
    """grave que desce de f0 a f1: o peso"""
    t = tempo(d)
    return np.sin(2 * np.pi * np.cumsum(f1 + (f0 - f1) * np.exp(-t / queda)) / SR) * np.exp(-t / cai) * np.minimum(1, t / .002)


def brasa(d, ataque=.06, cai=.25):
    """fogo que pega: sopro grave tremido com estalinhos"""
    t = tempo(d)
    trem = filtro(rng.normal(size=len(t)), alto=22)
    trem = 1 + .8 * trem / np.abs(trem).max()
    env = np.minimum(1, t / ataque) * np.exp(-np.maximum(0, t - ataque) / cai)
    y = filtro(rng.normal(size=len(t)), 130, 1500) * trem
    y = y / np.abs(y).max() * env
    for t0 in rng.uniform(0, d * .9, int(46 * d)):
        i, m = int(t0 * SR), int(rng.uniform(.001, .005) * SR)
        g = rng.normal(size=m) * np.exp(-np.arange(m) / (m / 4)) * rng.uniform(.1, .5) * np.exp(-t0 / (cai * 2))
        y[i:i + m] += g[:len(y) - i]
    return y


def terra(d, taxa, cai, baixo=300, alto=3600):
    """torrões e lascas caindo"""
    y = np.zeros(int(d * SR) + 4000)
    for t0 in rng.uniform(0, d, int(taxa * d)):
        m = int(rng.uniform(.004, .022) * SR)
        i = int(t0 * SR)
        y[i:i + m] += rng.normal(size=m) * np.exp(-np.arange(m) / (m / 4)) * np.exp(-t0 / cai) * rng.uniform(.2, 1) ** 2
    return filtro(y[:int(d * SR)], baixo, alto)


def malha(d, n=9):
    """placas da armadura se ajeitando"""
    y = np.zeros(int(d * SR) + SR // 4)
    for t0 in np.sort(rng.uniform(0, d * .8, n)):
        g = aco(.09, rng.uniform(1500, 3400), .016, 4) * rng.uniform(.3, 1)
        i = int(t0 * SR)
        y[i:i + len(g)] += g
    return y[:int(d * SR)]


def soma(*partes):
    """(ganho, atraso em segundos, som)"""
    y = np.zeros(max(int(a * SR) + len(x) for _, a, x in partes))
    for g, a, x in partes:
        i = int(a * SR)
        y[i:i + len(x)] += x / max(1e-6, np.abs(x).max()) * g
    return y


def sons():
    S = {}
    # básico: o ar tem o pico em 0,08 s, para casar com o corte que abre logo antes do dano
    for i in range(3):
        S["valeron_corte_%d" % (i + 1)] = (-6, soma((1, 0, ar(.26, 500, 2300 + 260 * i, .34)), (.26, .055, aco(.30, 1180 + 90 * i, .07, 6)), (.24, .04, brasa(.24, .03, .07))))
    for i in range(2):
        S["valeron_corte_forte_%d" % (i + 1)] = (-3, soma((1, 0, ar(.38, 260, 1500 + 160 * i, .28, .5)), (.55, .05, baque(.30, 130, 46, .08)), (.28, .06, aco(.45, 820 + 60 * i, .12, 7)), (.50, .05, brasa(.42, .03, .13))))
    for i in range(3):
        S["valeron_acerto_%d" % (i + 1)] = (-4, soma((.9, 0, baque(.20, 210 + 18 * i, 70, .045)), (1, 0, estalo(.12, 900, 6500, .018)), (.55, .002, aco(.32, 1420 + 170 * i, .055, 7)), (.35, .01, brasa(.22, .01, .06))))
    # Q: sobe girando, desaba no chão
    S["valeron_q_sobe"] = (-8, soma((.7, 0, malha(.22, 7)), (1, .02, ar(.40, 180, 900, .80, .45)), (.32, .06, aco(.36, 620, .30, 5) * np.linspace(.1, 1, int(.36 * SR)))))
    for i in range(2):
        S["valeron_q_impacto_%d" % (i + 1)] = (-1, soma((1, 0, baque(.95, 150 - 10 * i, 36, .22, .06)), (.60, 0, estalo(.20, 200, 3800, .035)), (.34, .004, aco(.9, 390 + 28 * i, .26, 7)), (.52, .02, terra(.85, 170, .22)), (.55, .015, brasa(.80, .03, .24))))
    # E: ergue o aço, segura a pancada, devolve
    S["valeron_guarda"] = (-6, soma((.6, 0, ar(.16, 400, 1500, .5)), (.75, .02, malha(.20, 8)), (1, .07, aco(.55, 930, .15, 7)), (.5, .07, baque(.18, 160, 80, .05))))
    for i in range(2):
        S["valeron_bloqueio_%d" % (i + 1)] = (-4, soma((1, 0, aco(.42, 700 + 90 * i, .09, 8)), (.9, 0, estalo(.10, 700, 5200, .014)), (.8, 0, baque(.22, 180, 74, .05))))
    S["valeron_parry"] = (-1.5, soma((1, 0, aco(1.15, 1560, .40, 8, .9)), (.6, .012, aco(1.0, 2090, .34, 6)), (.8, 0, estalo(.12, 1500, 9000, .012)), (.6, 0, baque(.30, 220, 70, .07)), (.35, .03, brasa(.5, .02, .16))))
    # R: impulso, queda, impacto, brasas
    S["valeron_r_salto"] = (-5, soma((1, 0, baque(.35, 110, 48, .09)), (.8, .01, ar(.46, 160, 1050, .30, .5)), (.4, 0, malha(.25, 8)), (.35, .05, terra(.28, 110, .10))))
    S["valeron_r_queda"] = (-8, soma((1, 0, ar(.34, 1900, 520, .86, .35)), (.45, .02, brasa(.32, .28, .10))))
    S["valeron_r_impacto"] = (0, soma((1, 0, baque(1.7, 165, 27, .46, .09)), (.70, 0, estalo(.30, 90, 3000, .060)), (.40, .004, aco(1.5, 262, .50, 8)), (.60, .02, terra(1.4, 200, .36)), (.80, .02, brasa(1.4, .04, .42))))
    S["valeron_brasas"] = (-14, brasa(1.0, .10, .45))
    # Shift: arranque de armadura e tecido, ombrada seca
    S["valeron_investida"] = (-5, soma((.9, 0, baque(.26, 120, 52, .07)), (1, 0, ar(.40, 200, 1250, .28, .5)), (.55, 0, malha(.20, 8)), (.35, .06, filtro(rng.normal(size=int(.26 * SR)), 250, 1300) * np.abs(np.sin(2 * np.pi * 13 * tempo(.26))) * np.exp(-tempo(.26) / .13))))
    S["valeron_ombrada"] = (-2, soma((1, 0, baque(.45, 190, 46, .11)), (.8, 0, estalo(.12, 300, 3600, .020)), (.6, .003, aco(.40, 540, .08, 7)), (.4, .02, malha(.22, 7))))
    return S


if __name__ == "__main__":
    for nome, (db, x) in sons().items():
        x = filtro(x, 30)
        x = np.tanh(x / np.abs(x).max() * 1.4)          # cola as camadas
        x = x / np.abs(x).max() * 10 ** (db / 20) * .89
        m = int(.015 * SR)
        x[-m:] *= np.linspace(1, 0, m)
        w = os.path.join(tempfile.gettempdir(), nome + ".wav")
        wavfile.write(w, SR, (x * 32767).astype(np.int16))
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", w, "-c:a", "libvorbis", "-q:a", "5", os.path.join(PASTA, nome + ".ogg")], check=True)
        print("%-24s %.2f s  pico %+.1f dB em %.3f s  média %+.1f dB" % (nome, len(x) / SR, 20 * np.log10(np.abs(x).max()), np.abs(x).argmax() / SR, 20 * np.log10(np.sqrt((x ** 2).mean()))))
