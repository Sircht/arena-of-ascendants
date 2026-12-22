#!/usr/bin/env python3
"""Desenha as peças 2D comuns das skills (assets/vfx/pecas_2d/), em três tons chapados.

Cada PNG é uma tira 4 x 2 (8 quadros de 256 px). O cinza é o TOM, não a cor:
escuro = contorno, médio = cor do herói, claro = núcleo. O jogo pinta com a paleta da receita
(campo "desenho": true). ATENÇÃO: o jogo hoje usa as imagens feitas no Codex (docs/PECAS_2D_CODEX.md). Este script
guarda o desenho antigo e grava em _arquivo/pecas_2d_script/, para não apagar as novas.
"""
from pathlib import Path

import numpy as np
from PIL import Image

N, SS = 256, 2
L = N * SS
DEST = Path(__file__).resolve().parent.parent / "_arquivo/pecas_2d_script/comum"
eixo = (np.arange(L, dtype=np.float32) + 0.5) / L * 2 - 1
X, Y = np.meshgrid(eixo, eixo)
R = np.hypot(X, Y)
A = np.arctan2(Y, X)


def quadro(d):
    """d = distância assinada (positivo dentro). Vira contorno, corpo e núcleo com borda limpa."""
    b = 0.012
    degrau = lambda lim: np.clip((d - lim) / b, 0, 1)
    alfa = degrau(0.0)
    tom = 0.22 + 0.33 * degrau(0.022) + 0.45 * degrau(0.075)
    return np.stack([tom, alfa], -1)


def salvar(nome, quadros):
    folha = np.zeros((2 * N, 4 * N, 4), np.uint8)
    for i, q in enumerate(quadros):
        q = q.reshape(N, SS, N, SS, 2)
        a = q[..., 1].mean((1, 3))
        t = (q[..., 0] * q[..., 1]).mean((1, 3)) / np.maximum(a, 1e-4)
        y, x = (i // 4) * N, (i % 4) * N
        folha[y:y + N, x:x + N, :3] = (np.clip(t, 0, 1) * 255)[..., None].astype(np.uint8)
        folha[y:y + N, x:x + N, 3] = (np.clip(a, 0, 1) * 255).astype(np.uint8)
    Image.fromarray(folha).save(DEST / f"{nome}.png")


def pontas(rng, n, k):
    """raio por ângulo com n pontas irregulares e afiadas"""
    alt, fase = rng.uniform(0.55, 1.0, n), rng.uniform(-0.25, 0.25, n)
    f = np.zeros_like(A)
    for i in range(n):
        d = np.abs((A - (i + fase[i]) * 2 * np.pi / n + np.pi) % (2 * np.pi) - np.pi)
        f = np.maximum(f, alt[i] * np.clip(1 - d / (np.pi / n * 1.15), 0, 1) ** k)
    return f


def corte_lua(t):
    """lua crescente que varre de cima para baixo e se parte em fios; aponta para +X"""
    cab = -1.25 + 2.6 * min(1.0, t / 0.45)
    ini = -1.25 + 2.3 * max(0.0, (t - 0.3) / 0.7) ** 1.2
    p = np.clip((A - ini) / max(cab - ini, 0.05), 0, 1)
    larg = 0.36 * np.sin(np.pi * np.clip(p, 0, 1) ** 1.7) * (1 - 0.72 * t)
    d = np.minimum(0.93 - R, R - (0.93 - larg))
    d = np.where((A < ini) | (A > cab), -1, d)
    if t > 0.45:
        d = np.where(np.sin(R * 95) > 1.5 - 1.7 * t, d, -1)
    return quadro(d * 0.9)


def estouro(t):
    rng = np.random.default_rng(3)
    f = pontas(rng, 11, 1.7)
    cresce = 1 - (1 - min(1, t / 0.4)) ** 2
    fora = 0.2 + 0.72 * f * (0.45 + 0.55 * cresce)
    miolo = 1.15 * max(0.0, (t - 0.2) / 0.8) ** 0.9
    return quadro(np.minimum(fora - R, (R - miolo * fora * 0.98) * 0.8) * (0.55 if t < 0.6 else 0.45))


def riscos(t):
    """linhas de impacto que fogem do centro"""
    rng = np.random.default_rng(8)
    d = np.full_like(A, -1)
    for i in range(14):
        a0 = (i + rng.uniform(-0.3, 0.3)) * 2 * np.pi / 14
        comp, atraso = rng.uniform(0.25, 0.5), rng.uniform(0, 0.15)
        u = np.clip((t - atraso) / 0.85, 0, 1)
        meio, meia = 0.2 + 0.7 * u ** 0.6, comp * 0.5 * (1 - u) + 0.01
        x, y = X * np.cos(a0) + Y * np.sin(a0), -X * np.sin(a0) + Y * np.cos(a0)
        k = np.clip((x - meio) / meia, -1, 1)
        d = np.maximum(d, np.where(np.abs(x - meio) < meia, 0.05 * (1 - k * k) * (1 - 0.6 * u) - np.abs(y), -1))
    return quadro(d * 2.2)


def bolas(centros):
    d = np.full_like(A, -1)
    for x, y, r in centros:
        if r > 0.01:
            d = np.maximum(d, r - np.hypot(X - x, Y - y))
    return d


def poeira(t):
    """anel de nuvenzinhas que abre e murcha, visto de cima"""
    rng = np.random.default_rng(5)
    ab = 0.3 + 0.45 * (1 - (1 - t) ** 2.4)
    c = []
    for i in range(13):
        a = (i + rng.uniform(-0.3, 0.3)) * 2 * np.pi / 13
        r = rng.uniform(0.12, 0.2) * (min(1, t / 0.2 + 0.4)) * (1 - max(0, (t - 0.35) / 0.65) ** 1.4)
        c.append((np.cos(a) * ab, np.sin(a) * ab, r))
    return quadro(bolas(c) * 0.75)


def chama(t):
    """labareda de energia que sobe e se solta; base embaixo"""
    rng = np.random.default_rng(2)
    c = []
    for i in range(16):
        n = rng.uniform(0, 1)
        u = (n + t) % 1.0
        x = np.sin(u * 5 + i * 1.9) * 0.16 * (0.4 + u) + rng.uniform(-0.26, 0.26) * (1 - u)
        c.append((x, 0.72 - 1.5 * u, 0.3 * (1 - u) ** 1.1 + 0.02))
    return quadro(bolas(c) * 0.7)


DEST.mkdir(parents=True, exist_ok=True)
for nome, f in {"corte_lua": corte_lua, "estouro": estouro, "riscos": riscos, "poeira": poeira}.items():
    salvar(nome, [f((i + 0.6) / 8.2) for i in range(8)])
salvar("chama", [chama(i / 8) for i in range(8)])
print("peças em", DEST)
