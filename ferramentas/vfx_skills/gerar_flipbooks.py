#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Gerador PROCEDURAL dos flipbooks das skills (arte 100% própria, sem asset de terceiros).

Uso:
    python3 ferramentas/vfx_skills/gerar_flipbooks.py <raiz_do_repo>

Lê   assets/vfx/skills/vfx_skills.json (fonte única: arquétipo, cores e grade de cada skill)
Gera assets/vfx/skills/<heroi>/<id>_sheet.png        (30 folhas, grade colunas x linhas)
     assets/vfx/skills/texturas/*.png                (texturas de apoio)
     assets/vfx/proprios/<nome>.png + entradas novas  (vento_chao, espada_fogo, espada_gelo,
                                                       orbe_roxo, domo_roxo) em proprios.json

Regras de arte seguidas aqui:
- Tudo é desenhado em MEIA resolução e ampliado 2x com nearest (pixel art).
- Cor final de cada pixel = cor mais próxima da paleta do herói (rim, escuro, secundária,
  meio-tom, principal, luz, núcleo, branco). Alpha em poucos degraus.
- Alpha RETO (straight). Onde alpha = 0 o RGB é 0. Nas bordas do brilho a cor é a do
  efeito (nunca preto), porque o RGB é "despremultiplicado" antes de quantizar.
- Margem vazia de 2 px em meia resolução (= 4 px na folha) em volta de cada quadro.
- Efeitos de chão usam elipse com altura/largura = sin(50°) ~ 0,77 e base do quadro = chão
  (anchor "b" de mundo/fx.gd).
- Projéteis, dash, corrente e cones apontam para +x (o código gira/espelha).
- Loops: tudo que anima dentro de quadros_loop é função periódica da fase, então o
  quadro seguinte ao último do loop é idêntico ao primeiro (fecha sem salto).
- Determinístico: semente fixa por skill (SEMENTE + crc32 do id).
"""
import json
import math
import os
import sys
import zlib

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SEMENTE = 20261213
ACH = math.sin(math.radians(50.0))      # achatamento do chão na câmera de 50° (~0,766)
MARGEM = 2                               # px em meia resolução (4 px na folha final)
NIVEIS_ALPHA = np.array([0.0, 0.3, 0.55, 0.8, 1.0], np.float32)
TAU = math.tau


# ----------------------------------------------------------------------------- utilidades
def hexc(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], np.float32) / 255.0


def cl(x, a=0.0, b=1.0):
    return np.clip(x, a, b)


def suave(a, b, x):
    """smoothstep escalar ou array"""
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def sai(x):
    x = min(max(x, 0.0), 1.0)
    return 1 - (1 - x) ** 2


def sai3(x):
    x = min(max(x, 0.0), 1.0)
    return 1 - (1 - x) ** 3


class Paleta:
    """Paleta limitada do herói: derivada só das 3 cores do JSON + branco."""

    def __init__(self, cores):
        p, s, n = (hexc(c) for c in cores)
        rim = s * 0.55
        if rim.max() < 0.22:                       # rim nunca quase-preto (evita halo escuro)
            rim = rim * (0.22 / max(rim.max(), 1e-3))
        esc = s * 0.32
        if esc.max() < 0.17:
            esc = esc * (0.17 / max(esc.max(), 1e-3))
        self.c = {
            "rim": rim, "escuro": esc, "sec": s, "mid": (s + p) * 0.5, "pri": p,
            "luz": (p + n) * 0.5, "nuc": n, "branco": np.array([1, 1, 1], np.float32),
        }
        self.nomes = list(self.c)
        self.mat = np.stack([self.c[k] for k in self.nomes]).astype(np.float32)

    def __getitem__(self, k):
        return self.c[k]


# ----------------------------------------------------------------------------- quadro
class Q:
    """Um quadro em meia resolução. Guarda cor premultiplicada + alpha (float)."""

    def __init__(self, w, h, pal):
        self.w, self.h, self.pal = w, h, pal
        self.c = np.zeros((h, w, 3), np.float32)
        self.a = np.zeros((h, w), np.float32)
        yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
        self.x = xx + 0.5
        self.y = yy + 0.5

    # ---- pintura
    def pinta(self, m, cor, k=1.0):
        if np.isscalar(m):
            return
        m = np.clip(m * k, 0, 1).astype(np.float32)
        col = self.pal[cor] if isinstance(cor, str) else cor
        self.c = col[None, None, :] * m[..., None] + self.c * (1 - m[..., None])
        self.a = m + self.a * (1 - m)

    def solido(self, m, cor, rim="rim", k=1.0):
        """forma cheia com contorno de 1 px (meia-res) mais escuro por fora"""
        duro = m > 0.5
        if rim:
            self.pinta(dilata(duro).astype(np.float32) * k, rim)
        self.pinta(duro.astype(np.float32) * k, cor)

    def brilho(self, m, raio, cor, k=0.6):
        self.pinta(desfoca(m, raio) * 1.6, cor, k)

    # ---- formas (todas devolvem máscara float 0..1)
    def elip_r(self, cx, cy, rx, ry):
        return np.sqrt(((self.x - cx) / max(rx, 1e-3)) ** 2 + ((self.y - cy) / max(ry, 1e-3)) ** 2)

    def cheia(self, cx, cy, rx, ry=None):
        ry = rx if ry is None else ry
        if min(rx, ry) < 0.3:
            return np.zeros((self.h, self.w), np.float32)
        r = self.elip_r(cx, cy, rx, ry)
        return cl((1 - r) * min(rx, ry) + 0.5)

    def anel(self, cx, cy, rx, ry, esp, a0=None, a1=None):
        r = self.elip_r(cx, cy, rx, ry)
        m = cl(esp * 0.5 - np.abs(r - 1) * rx + 0.5)
        if a0 is not None:
            m = m * self.faixa_ang(cx, cy, rx, ry, a0, a1)
        return m

    def faixa_ang(self, cx, cy, rx, ry, a0, a1):
        th = np.arctan2((self.y - cy) / ry, (self.x - cx) / rx)
        u = self._u_ang(th, a0, a1)
        return ((u >= 0) & (u <= 1)).astype(np.float32)

    @staticmethod
    def _u_ang(th, a0, a1):
        s = 1.0 if a1 >= a0 else -1.0
        span = max(abs(a1 - a0), 1e-4)
        d = np.mod((th - a0) * s, TAU)
        return d / span

    def arco(self, cx, cy, R, a0, a1, esp_fn, sy=1.0):
        """faixa curva (crescente) de raio R, de a0 até a1; espessura = esp_fn(u), u 0..1"""
        dx = self.x - cx
        dy = (self.y - cy) / sy
        th = np.arctan2(dy, dx)
        rr = np.sqrt(dx * dx + dy * dy)
        u = self._u_ang(th, a0, a1)
        ok = (u >= 0) & (u <= 1)
        e = np.nan_to_num(np.maximum(esp_fn(np.clip(u, 1e-4, 1 - 1e-4)), 0.0))
        m = cl(e * 0.5 - np.abs(rr - R) + 0.5) * ok
        return m.astype(np.float32)

    def seg(self, x0, y0, x1, y1, e0, e1=None):
        e1 = e0 if e1 is None else e1
        vx, vy = x1 - x0, y1 - y0
        L2 = max(vx * vx + vy * vy, 1e-6)
        u = cl(((self.x - x0) * vx + (self.y - y0) * vy) / L2)
        px, py = x0 + u * vx, y0 + u * vy
        d = np.sqrt((self.x - px) ** 2 + (self.y - py) ** 2)
        e = e0 + (e1 - e0) * u
        return cl(e * 0.5 - d + 0.5)

    def lente(self, x0, y0, x1, y1, esp):
        """lâmina fina: espessura máxima no meio, zero nas pontas"""
        vx, vy = x1 - x0, y1 - y0
        L2 = max(vx * vx + vy * vy, 1e-6)
        u = ((self.x - x0) * vx + (self.y - y0) * vy) / L2
        uc = cl(u)
        px, py = x0 + uc * vx, y0 + uc * vy
        d = np.sqrt((self.x - px) ** 2 + (self.y - py) ** 2)
        e = esp * np.sqrt(cl(4 * uc * (1 - uc)))
        return cl(e * 0.5 - d + 0.5) * ((u >= 0) & (u <= 1))

    def poli(self, pts):
        im = Image.new("L", (self.w, self.h), 0)
        if len(pts) >= 3:
            ImageDraw.Draw(im).polygon([(float(a), float(b)) for a, b in pts], fill=255)
        return np.asarray(im, np.float32) / 255.0

    def pontos(self, pts):
        """pts = [(x, y, tamanho)] quadradinhos de pixel art"""
        m = np.zeros((self.h, self.w), np.float32)
        for x, y, s in pts:
            s = int(round(s))
            if s <= 0:
                continue
            x0 = int(round(x - s / 2))
            y0 = int(round(y - s / 2))
            m[max(y0, 0):max(min(y0 + s, self.h), 0), max(x0, 0):max(min(x0 + s, self.w), 0)] = 1.0
        return m

    # ---- final: paleta, alpha em degraus, margem, ampliação 2x
    def final(self):
        a = self.a.copy()
        # rampa de 3 px (meia-res) antes da margem: rastros e brilhos somem suaves em vez de cortar seco
        rx = np.minimum(self.x, self.w - self.x) - MARGEM
        ry = np.minimum(self.y, self.h - self.y) - MARGEM
        a = a * np.clip(np.minimum(rx, ry) / 3.0, 0, 1)
        a[a < 0.14] = 0.0
        rgb = np.zeros_like(self.c)
        nz = a > 0
        rgb[nz] = self.c[nz] / np.maximum(self.a[nz], 1e-6)[:, None]
        # paleta: cor mais próxima
        mat = self.pal.mat
        d = ((rgb[..., None, :] - mat[None, None, :, :]) ** 2).sum(-1)
        rgb = mat[np.argmin(d, axis=-1)]
        # alpha em degraus
        ia = np.argmin(np.abs(a[..., None] - NIVEIS_ALPHA[None, None, :]), axis=-1)
        a = NIVEIS_ALPHA[ia]
        a[:MARGEM, :] = 0
        a[-MARGEM:, :] = 0
        a[:, :MARGEM] = 0
        a[:, -MARGEM:] = 0
        rgb[a <= 0] = 0
        out = np.dstack([rgb * 255.0, a * 255.0]).round().clip(0, 255).astype(np.uint8)
        return out.repeat(2, axis=0).repeat(2, axis=1)


def dilata(b):
    o = b.copy()
    o[1:, :] |= b[:-1, :]
    o[:-1, :] |= b[1:, :]
    o[:, 1:] |= b[:, :-1]
    o[:, :-1] |= b[:, 1:]
    return o & ~b


def desfoca(m, raio):
    im = Image.fromarray((np.clip(m, 0, 1) * 255).astype(np.uint8), "L")
    im = im.filter(ImageFilter.GaussianBlur(raio))
    return np.asarray(im, np.float32) / 255.0


# ----------------------------------------------------------------------------- folha
class Folha:
    def __init__(self, sid, w2, h2, n, pal, loop=None):
        self.id = sid
        self.w, self.h, self.n, self.pal = w2, h2, n, pal
        self.loop = loop                      # (a, b) inclusivo ou None
        self.rng = np.random.default_rng(SEMENTE + zlib.crc32(sid.encode()))

    def q(self):
        return Q(self.w, self.h, self.pal)

    def t(self, i):
        """progresso do quadro i: centro do intervalo, sem chegar a 0 nem a 1 (o 1º quadro já mostra
        o efeito e o último ainda tem resto visível em vez de quadro vazio)"""
        return (i + 0.5) / self.n * 0.94

    def fase(self, i):
        """fase 0..1 periódica dentro do loop. Fora do loop: continua (intro negativa, saída >1)."""
        a, b = self.loop
        return (i - a) / (b - a + 1)

    def chao(self, rx, folga=0):
        """centro (cx, cy, ry) de uma elipse de chão com a base encostando no fundo do quadro"""
        ry = rx * ACH
        return self.w / 2, self.h - MARGEM - 3 - folga - ry, ry


# ============================================================================= peças comuns
def particulas(rng, n, **k):
    """gera parâmetros de partículas (dicionário de arrays)"""
    P = {}
    for nome, (a, b) in k.items():
        P[nome] = rng.uniform(a, b, n)
    P["n"] = n
    return P


def desenha_crescente(q, cx, cy, R, a0, a1, esp, sy=1.0, cores=("sec", "pri", "nuc"), forma=None,
                      rim=True, brilho=0.0):
    if forma is None:
        def forma(u):
            return np.sin(np.pi * u) ** 0.55 * (0.3 + 0.7 * u)
    base = q.arco(cx, cy, R, a0, a1, lambda u: esp * forma(u), sy)
    if brilho > 0:
        q.brilho(base, 2.0, cores[1], brilho)
    q.solido(base, cores[0], "rim" if rim else None)
    q.pinta(q.arco(cx, cy, R + esp * 0.17, a0, a1, lambda u: esp * 0.62 * forma(u), sy), cores[1])
    q.pinta(q.arco(cx, cy, R + esp * 0.33, a0, a1, lambda u: esp * 0.26 * forma(u), sy), cores[2])
    return base


def runas_no_anel(q, cx, cy, rx, ry, n, rot, tam, cor, rim=True):
    """pequenos glifos (traços em T/ L) distribuídos no anel de chão"""
    m = np.zeros((q.h, q.w), np.float32)
    for k in range(n):
        a = rot + k * TAU / n
        x = cx + math.cos(a) * rx
        y = cy + math.sin(a) * ry
        tx, ty = -math.sin(a), math.cos(a) * ACH
        if k % 3 == 0:
            m = np.maximum(m, q.seg(x - tx * tam, y - ty * tam, x + tx * tam, y + ty * tam, 1.2))
            m = np.maximum(m, q.seg(x, y, x - math.cos(a) * tam, y - math.sin(a) * tam * ACH, 1.2))
        elif k % 3 == 1:
            m = np.maximum(m, q.seg(x - tx * tam, y - ty * tam - 1, x + tx * tam, y + ty * tam + 1, 1.2))
        else:
            m = np.maximum(m, q.pontos([(x, y, 2)]))
    if rim:
        q.solido(m, cor)
    else:
        q.pinta(m, cor)


def lascas(q, P, t, ox, oy, cor="escuro", g=60.0, s0=2.5, rim=True):
    """pedrinhas voando com gravidade. P: ang, vel, t0, vida, tam"""
    pts = []
    for k in range(P["n"]):
        tt = t - P["t0"][k]
        if tt < 0 or tt > P["vida"][k]:
            continue
        v = P["vel"][k]
        a = P["ang"][k]
        x = ox + math.cos(a) * v * tt
        y = oy + math.sin(a) * v * tt * ACH - P["sobe"][k] * tt + 0.5 * g * tt * tt
        s = s0 * P["tam"][k] * (1 - 0.5 * tt / P["vida"][k])
        pts.append((x, y, max(1, s)))
    m = q.pontos(pts)
    q.solido(m, cor, "rim" if rim else None)
    return pts


# ============================================================================= arquétipos
# Cada função recebe a Folha e devolve a lista de quadros (Q).

# ---------------------------------------------------------------- Valeron
def war_b(F):
    """Combo: crescente larga dourada (golpe pesado) + brasas laranja que saltam para fora do arco
    + estrela de impacto na ponta (o 3º golpe empurra)"""
    cx, cy, R = F.w * 0.42, F.h * 0.52, F.w * 0.33
    a0, a1 = math.radians(-165), math.radians(60)
    P = particulas(F.rng, 16, u=(0.25, 1.0), v=(30, 55), da=(-0.6, 0.6), vida=(0.25, 0.45), tam=(1.6, 2.8))
    out = []
    for i in range(F.n):
        t = F.t(i)
        q = F.q()
        cab = sai3(t / 0.34)
        cau = float(suave(0.1, 1.05, t))
        if cab - cau > 0.03:
            A0, A1 = a0 + (a1 - a0) * cau, a0 + (a1 - a0) * cab
            esp = 12.0 * (1 - 0.7 * float(suave(0.4, 1.0, t)))
            desenha_crescente(q, cx, cy, R, A0, A1, esp, sy=0.9, brilho=0.35 * (1 - t))
        # estrela de impacto na ponta do arco
        if 0.25 < t < 0.7:
            f = 1 - abs(t - 0.4) / 0.3
            hx, hy = cx + math.cos(a1) * R, cy + math.sin(a1) * R * 0.9
            st = np.maximum(q.lente(hx - 9 * f, hy, hx + 9 * f, hy, 3), q.lente(hx, hy - 7 * f, hx, hy + 7 * f, 3))
            q.solido(st, "nuc", "sec")
        # brasas (saem para fora do arco, caem um pouco)
        pts = []
        for k in range(P["n"]):
            ts = P["u"][k] * 0.34
            tt = t - ts
            if 0 <= tt <= P["vida"][k]:
                a = a0 + (a1 - a0) * sai3(ts / 0.34)
                x0, y0 = cx + math.cos(a) * (R + 5), cy + math.sin(a) * (R + 5) * 0.9
                d = a + P["da"][k] + 0.5
                v = P["v"][k]
                pts.append((x0 + math.cos(d) * v * tt, y0 + math.sin(d) * v * tt + 60 * tt * tt,
                            P["tam"][k] * (1 - tt / P["vida"][k] * 0.5)))
        q.solido(q.pontos(pts), "pri", "sec")
        q.pinta(q.pontos([(x, y, 1) for x, y, s in pts if s > 1.8]), "nuc")
        out.append(q)
    return out


def onda_chao_vento(F, frentes=3, poeira=22, rochas=True, giro=False):
    """onda de choque/vento no chão andando para +x: frentes em arco achatado + poeira.
    usada no Golpe Sísmico (war_q) e no vento_chao próprio."""
    cy = F.h - MARGEM - 3 - F.h * 0.38
    x0 = F.w * 0.28
    Rmax = F.w * 0.66
    Rv = (F.h - MARGEM - 4 - cy)            # limite vertical (meia altura)
    P = particulas(F.rng, poeira, x=(0.05, 0.95), y=(-0.9, 0.9), t0=(0.0, 0.55), vida=(0.3, 0.55),
                   tam=(2, 5), sobe=(6, 18))
    L = particulas(F.rng, 10, ang=(-1.2, 1.2), vel=(20, 40), t0=(0.05, 0.4), vida=(0.25, 0.45),
                   tam=(0.8, 1.6), sobe=(25, 45))
    out = []
    for i in range(F.n):
        t = F.t(i)
        q = F.q()
        # poeira por trás da onda
        dm = np.zeros((F.h, F.w), np.float32)
        for k in range(P["n"]):
            tt = t - P["t0"][k]
            if 0 <= tt <= P["vida"][k]:
                fr = tt / P["vida"][k]
                rx = x0 + (P["x"][k] * 0.9) * Rmax * min(1, P["t0"][k] / 0.55 + 0.25)
                yy = cy + P["y"][k] * Rv * 0.55 - P["sobe"][k] * tt
                s = P["tam"][k] * (0.6 + fr)
                dm = np.maximum(dm, q.cheia(rx, yy, s, s * 0.8) * (1 - fr) ** 0.5)
        q.pinta(dm, "luz", 0.55)
        q.pinta(dm * cl(dm * 2 - 1), "pri", 0.5)
        for f in range(frentes):
            tf = t - f * 0.13
            if tf < 0 or tf > 0.85:
                continue
            k = sai(tf / 0.85)
            R = 6 + (Rmax - 6) * k
            ox = x0 - R * 0.55
            span = math.radians(58)
            sy = min(ACH, Rv / max(R * math.sin(span), 1))
            esp = (5.5 - f * 1.3) * (1 - 0.6 * k)
            m = q.arco(ox, cy, R, -span, span, lambda u: esp * np.sin(np.pi * u) ** 0.7, sy)
            al = 1 - float(suave(0.55, 1.0, tf / 0.85))
            if f == 0:
                q.brilho(m, 1.6, "pri", 0.4 * al)
                q.solido(m, "sec", "rim", al)
                q.pinta(q.arco(ox + 1, cy, R + 1, -span, span,
                               lambda u: esp * 0.45 * np.sin(np.pi * u) ** 0.7, sy), "nuc", al)
            else:
                q.pinta(m, "pri", al * 0.9)
                q.pinta(q.arco(ox, cy, R + 0.5, -span, span,
                               lambda u: esp * 0.35 * np.sin(np.pi * u), sy), "luz", al)
            if giro:   # traços de vento enrolando
                for s in (-0.45, 0.0, 0.45):
                    xa = ox + math.cos(s * span) * R
                    ya = cy + math.sin(s * span) * R * sy
                    q.pinta(q.seg(xa - 14 * k - 4, ya - 2, xa - 3, ya, 1.0), "luz", al)
        if rochas:
            lascas(q, L, t, x0 + 6, cy, "escuro", g=120)
        out.append(q)
    return out


def war_q(F):
    return onda_chao_vento(F, frentes=3, poeira=26, rochas=True)


def escudo_hex(F):
    """Guarda de Ferro: cúpula hexagonal rúnica dourada. intro 0-1, loop 2-5, quebra 6-7"""
    a, b = F.loop
    cx, cy, ry = F.chao(F.w * 0.40, folga=1)
    rx = F.w * 0.40
    H = F.h * 0.47
    P = particulas(F.rng, 16, ang=(0, TAU), vel=(18, 34), t0=(0, 0.05), vida=(0.5, 0.9), tam=(1.2, 2.6),
                   sobe=(10, 30))
    out = []
    for i in range(F.n):
        q = F.q()
        if i < a:
            cresce, fase, quebra = (i + 1) / (a + 1), 0.0, 0.0
        elif i <= b:
            cresce, fase, quebra = 1.0, F.fase(i), 0.0
        else:
            cresce, fase, quebra = 1.0, 0.0, (i - b) / (F.n - b)
        pulso = 0.5 + 0.5 * math.cos(TAU * fase)
        h = H * sai(cresce)
        # anel de base + runas girando (8 runas, gira 1/8 de volta por ciclo -> fecha)
        al = 1 - quebra
        q.pinta(q.cheia(cx, cy, rx, ry), "pri", 0.3 * al)
        q.solido(q.anel(cx, cy, rx, ry, 2.2), "sec", "rim", al)
        runas_no_anel(q, cx, cy, rx * 0.78, ry * 0.78, 8, fase * TAU / 8, 2.2, "nuc" if pulso > 0.5 else "luz")
        if quebra == 0:
            # casca da cúpula (meia elipse) + grade hexagonal
            dome = q.cheia(cx, cy, rx, max(h, 1)) * (q.y <= cy)
            q.pinta(dome, "pri", 0.2)
            casca = q.anel(cx, cy, rx, max(h, 1), 2.0) * (q.y <= cy + 0.5)
            q.brilho(casca, 1.5, "pri", 0.35 + 0.2 * pulso)
            q.solido(casca, "pri" if pulso < 0.6 else "luz")
            # hexágonos (fileiras) dentro da cúpula
            hm = np.zeros((F.h, F.w), np.float32)
            s = 6.0
            for row in range(-1, 6):
                yy = cy - row * s * 0.86 - 2
                for col in range(-5, 6):
                    xx = cx + col * s + (row % 2) * s * 0.5
                    if q.cheia(cx, cy, rx - 2, max(h - 2, 1))[int(cl(yy, 0, F.h - 1)), int(cl(xx, 0, F.w - 1))] < 0.5:
                        continue
                    if yy > cy:
                        continue
                    pts = [(xx + math.cos(k * TAU / 6) * s * 0.55, yy + math.sin(k * TAU / 6) * s * 0.5)
                           for k in range(7)]
                    for k in range(6):
                        hm = np.maximum(hm, q.seg(*pts[k], *pts[k + 1], 0.9))
            q.pinta(hm * (dome > 0.5), "nuc", 0.45 + 0.4 * pulso)
            # brilho que passa na casca: gira com a fase
            ang = math.pi + fase * math.pi
            gx, gy = cx + math.cos(ang) * rx * 0.85, cy + math.sin(ang) * h * 0.85 - 1
            if i >= a:
                q.pinta(q.cheia(gx, gy, 3, 3) * (dome > 0.3), "branco", 0.9)
        else:
            # cacos voando
            dome = q.cheia(cx, cy, rx * (1 + 0.2 * quebra), max(h, 1)) * (q.y <= cy)
            casca = q.anel(cx, cy, rx * (1 + 0.15 * quebra), h * (1 - 0.2 * quebra), 2.0) * (q.y <= cy)
            ruido = (np.sin(q.x * 1.7) * np.sin(q.y * 2.3) > 0.2 - quebra).astype(np.float32)
            q.solido(casca * ruido, "pri", "rim", 1 - quebra * 0.5)
            q.pinta(dome * ruido, "luz", 0.25 * (1 - quebra))
            lascas(q, P, quebra * 0.8, cx, cy - h * 0.5, "luz", g=50)
        out.append(q)
    return out


def war_r(F):
    """Quebra-Terra: clarão + anel de choque + rachaduras + lascas + labareda da espada"""
    cx, cy, ry = F.chao(F.w * 0.44, folga=0)
    rx = F.w * 0.44
    P = particulas(F.rng, 22, ang=(math.pi * 0.9, math.pi * 2.1), vel=(18, 46), t0=(0.0, 0.1), vida=(0.4, 0.8),
                   tam=(0.9, 2.0), sobe=(40, 80))
    E = particulas(F.rng, 16, ang=(0, TAU), vel=(10, 30), t0=(0.0, 0.3), vida=(0.3, 0.6), tam=(0.8, 1.6),
                   sobe=(30, 60))
    rach = []
    for k in range(7):
        a = k * TAU / 7 + F.rng.uniform(-0.25, 0.25)
        pts = [(0.0, 0.0)]
        r = 0
        for j in range(4):
            r += F.rng.uniform(0.18, 0.3)
            pts.append((r, a + F.rng.uniform(-0.25, 0.25)))
        rach.append(pts)
    out = []
    for i in range(F.n):
        t = F.t(i)
        q = F.q()
        # rachaduras (escuras com borda de brasa)
        L = sai(t / 0.35) * (1 - 0.0 * t)
        al = 1 - float(suave(0.6, 1.0, t))
        cm = np.zeros((F.h, F.w), np.float32)
        for pts in rach:
            prev = (cx, cy)
            for r, a in pts[1:]:
                if r > L:
                    break
                p = (cx + math.cos(a) * r * rx, cy + math.sin(a) * r * ry)
                cm = np.maximum(cm, q.seg(*prev, *p, 1.9 * (1 - r * 0.6)))
                prev = p
        q.pinta(dilata(cm > 0.5).astype(np.float32), "sec", al)
        q.pinta(cm, "escuro", al)
        q.pinta(cm * (np.sin(q.x * 3 + q.y * 2) > 0.4), "pri", al * (1 - t))
        # anel de choque
        k = sai3(t / 0.7)
        R = rx * (0.15 + 0.85 * k)
        if t < 0.85:
            esp = 5.0 * (1 - k) + 1.2
            m = q.anel(cx, cy, R, R * ACH, esp)
            q.brilho(m, 1.8, "pri", 0.4 * al)
            q.solido(m, "sec", "rim", al)
            q.pinta(q.anel(cx, cy - 0.5, R - esp * 0.2, (R - esp * 0.2) * ACH, esp * 0.45), "nuc", al)
        # clarão inicial + labareda vertical (espada fincando)
        if t < 0.4:
            f = 1 - t / 0.4
            q.brilho(q.cheia(cx, cy - 4, 10 * f + 4, 7 * f + 3), 3, "luz", 0.8 * f)
            col = q.poli([(cx - 6 * f, cy), (cx, cy - F.h * 0.7 * (0.6 + 0.4 * f)), (cx + 6 * f, cy)])
            q.solido(col, "pri", "sec")
            q.pinta(q.poli([(cx - 2.5 * f, cy), (cx, cy - F.h * 0.55 * f), (cx + 2.5 * f, cy)]), "branco")
        lascas(q, P, t, cx, cy, "escuro", g=150)
        pts = []
        for k2 in range(E["n"]):
            tt = t - E["t0"][k2]
            if 0 <= tt <= E["vida"][k2]:
                a = E["ang"][k2]
                pts.append((cx + math.cos(a) * E["vel"][k2] * tt * 1.4,
                            cy + math.sin(a) * E["vel"][k2] * tt * ACH - E["sobe"][k2] * tt, E["tam"][k2]))
        q.pinta(q.pontos(pts), "pri")
        out.append(q)
    return out


def rastro_dash(F, estilo):
    """smear horizontal apontando para +x + linhas de velocidade, com variação por herói"""
    cy = F.h * 0.55
    P = particulas(F.rng, 26, x=(0.05, 0.9), y=(-1, 1), t0=(0.0, 0.6), vida=(0.2, 0.45), tam=(1, 3),
                   sobe=(4, 16), giro=(0, TAU))
    out = []
    for i in range(F.n):
        t = F.t(i)
        q = F.q()
        cab = F.w * (0.18 + 0.64 * sai(t / 0.45))
        cau = F.w * (0.06 + 0.86 * float(suave(0.15, 1.0, t)))
        al = 1 - float(suave(0.7, 1.0, t))
        L = cab - cau
        if estilo == "war":
            # smear pesado dourado + "proa" em arco na frente + poeira no chão
            if L > 2:
                corpo = q.lente(cau, cy, cab + 2, cy, 14 * (1 - 0.5 * t))
                q.brilho(corpo, 2, "pri", 0.35 * al)
                q.solido(corpo, "sec", "rim", al)
                q.pinta(q.lente(cau + L * 0.25, cy - 1, cab + 1, cy - 1, 8 * (1 - 0.5 * t)), "pri", al)
                q.pinta(q.lente(cau + L * 0.55, cy - 2, cab, cy - 2, 3), "nuc", al)
                proa = q.arco(cab - 8, cy, 9, -1.1, 1.1, lambda u: 2.8 * np.sin(np.pi * u), 1.0)
                q.solido(proa, "luz", "rim", al)
            for k, dy in enumerate((-9, -5, 6, 10)):
                x1 = cab - 4 - k * 3
                q.pinta(q.seg(x1 - 22 * (1 - t * 0.5), cy + dy, x1, cy + dy, 1.0), "luz" if k % 2 else "pri", al)
            pts = []
            for k in range(P["n"]):
                tt = t - P["t0"][k]
                if 0 <= tt <= P["vida"][k]:
                    pts.append((P["x"][k] * cab, cy + 10 + P["y"][k] * 2 - P["sobe"][k] * tt, P["tam"][k] + 2 * tt))
            dm = q.pontos(pts)
            q.pinta(dm, "luz", 0.55 * al)
        elif estilo == "arc":
            # rolamento: smear fino verde + arcos de giro (cambalhota) na cabeça + folhas
            if L > 2:
                corpo = q.lente(cau, cy + 2, cab + 1, cy + 2, 9 * (1 - 0.5 * t))
                q.brilho(corpo, 1.5, "pri", 0.3 * al)
                q.solido(corpo, "sec", "rim", al)
                q.pinta(q.lente(cau + L * 0.4, cy + 1, cab, cy + 1, 4), "pri", al)
            for j in range(3):
                tj = t - j * 0.12
                if tj < 0 or tj > 0.75:
                    continue
                xc = F.w * (0.18 + 0.72 * sai(tj / 0.45)) - 8 - j * 9
                if xc < 13:
                    continue
                rot = tj * 22
                ka = 1 - tj / 0.75
                m = q.arco(xc, cy - 1, 7 - j, rot, rot + 3.6, lambda u: 2.6 * np.sin(np.pi * u) ** 0.6 * u ** 0.4)
                q.solido(m, "pri" if j == 0 else "sec", "rim", al * ka)
                if j == 0:
                    q.pinta(q.arco(xc, cy - 1, 7.6, rot + 1.8, rot + 3.6, lambda u: 1.0 + 0 * u), "nuc", al * ka)
            fm = np.zeros((F.h, F.w), np.float32)
            for k in range(P["n"] // 2):
                tt = t - P["t0"][k]
                if 0 <= tt <= P["vida"][k]:
                    x = P["x"][k] * cab - 10 * tt
                    y = cy + P["y"][k] * 8 - P["sobe"][k] * tt
                    g = P["giro"][k] + tt * 12
                    s = 2.4
                    fm = np.maximum(fm, q.poli([(x + math.cos(g) * s, y + math.sin(g) * s),
                                               (x + math.cos(g + 1.57) * s * 0.4, y + math.sin(g + 1.57) * s * 0.4),
                                               (x - math.cos(g) * s, y - math.sin(g) * s),
                                               (x - math.cos(g + 1.57) * s * 0.4, y - math.sin(g + 1.57) * s * 0.4)]))
            q.solido(fm, "pri", "rim", al)
            for k, dy in enumerate((-10, 9)):
                x1 = cab - 6
                q.pinta(q.seg(x1 - 16, cy + dy, x1, cy + dy, 1.0), "luz", al)
        elif estilo == "dk":
            # névoa: bolhas de fumaça roxa escura em fila + fiapos claros
            nb = 9
            for k in range(nb):
                u = k / (nb - 1)
                x = cau + L * u
                if L <= 1:
                    break
                r = (3 + 6 * u) * (1 - 0.35 * t) + 1.5 * math.sin(k * 2.1 + t * 5)
                y = cy + math.sin(k * 1.7 + t * 4) * 2.5
                m = q.cheia(x, y, r, r * 0.8)
                q.solido(m, "sec" if k % 2 else "pri", "rim", al * (0.5 + 0.5 * u))  # QC: escuro sumia na pedra
                q.pinta(q.cheia(x - r * 0.25, y - r * 0.35, r * 0.45, r * 0.3), "luz", al * u)
            for k in range(P["n"] // 2):
                tt = t - P["t0"][k]
                if 0 <= tt <= P["vida"][k]:
                    x = P["x"][k] * cab
                    y = cy + P["y"][k] * 9 - P["sobe"][k] * tt
                    q.pinta(q.seg(x, y, x + 5 + 6 * tt, y - 1, 1.0), "luz", al)
            if L > 2:
                q.pinta(q.lente(cab - 10, cy - 1, cab + 1, cy - 1, 2.5), "nuc", al)
        elif estilo == "brom":
            # avalanche: smear grosso laranja + pedregulhos rolando + poeira grossa
            if L > 2:
                corpo = q.lente(cau, cy + 2, cab + 3, cy + 2, 18 * (1 - 0.4 * t))
                q.solido(corpo, "sec", "rim", al)
                q.pinta(q.lente(cau + L * 0.3, cy + 1, cab + 2, cy + 1, 10 * (1 - 0.4 * t)), "pri", al)
                q.pinta(q.lente(cau + L * 0.6, cy, cab, cy, 4), "nuc", al)
            rm = np.zeros((F.h, F.w), np.float32)
            for k in range(7):
                tk = t - k * 0.05
                if tk < 0 or tk > 0.8:
                    continue
                x = cau + (cab - cau) * (k / 7) + 3
                y = cy + 9 - abs(math.sin(tk * 18 + k)) * 4
                g = tk * 14 + k
                s = 2.2 + (k % 3)
                rm = np.maximum(rm, q.poli([(x + math.cos(g + j * TAU / 5) * s * (0.8 + 0.3 * (j % 2)),
                                            y + math.sin(g + j * TAU / 5) * s * (0.8 + 0.3 * (j % 2)))
                                           for j in range(5)]))
            q.solido(rm, "escuro", "rim", al)
            pts = []
            for k in range(P["n"]):
                tt = t - P["t0"][k]
                if 0 <= tt <= P["vida"][k]:
                    pts.append((P["x"][k] * cab, cy + 11 - P["sobe"][k] * tt, P["tam"][k] + 3 * tt))
            q.pinta(q.pontos(pts), "luz", 0.5 * al)
            for k, dy in enumerate((-11, -7)):
                q.pinta(q.seg(cab - 30, cy + dy, cab - 6, cy + dy, 1.0), "pri", al)
        out.append(q)
    return out


# ---------------------------------------------------------------- Arqueira
def flecha(q, x, y, L, cor_haste="sec", ponta="nuc", pena="pri", e=1.4):
    """flecha apontando para +x com a ponta em x"""
    haste = q.seg(x - L, y, x - 3, y, e)
    q.solido(haste, cor_haste)
    pt = q.poli([(x + 1, y), (x - 5, y - 3), (x - 4, y), (x - 5, y + 3)])
    q.solido(pt, ponta)
    pn = q.poli([(x - L, y), (x - L - 4, y - 3.5), (x - L + 3, y - 0.5)]) + \
        q.poli([(x - L, y), (x - L - 4, y + 3.5), (x - L + 3, y + 0.5)])
    q.solido(cl(pn), pena)


def arc_b(F):
    """Tiro: flecha verde com rastro tracejado (loop 0-3)"""
    cy = F.h / 2
    out = []
    for i in range(F.n):
        f = F.fase(i)
        q = F.q()
        x = F.w * 0.78
        # rastro: 3 traços que correm para trás e se repetem a cada ciclo
        for k, dy in enumerate((-2, 0, 2)):
            for j in range(3):
                u = (j + f + k * 0.33) % 3 / 3.0
                xa = x - 22 - u * 30
                ln = 8 * (1 - u)
                q.pinta(q.seg(xa - ln, cy + dy, xa, cy + dy, 1.0), "pri" if dy == 0 else "luz", 1 - u * 0.6)
        q.brilho(q.seg(x - 20, cy, x, cy, 3), 1.5, "pri", 0.4 + 0.15 * math.cos(TAU * f))
        flecha(q, x, cy, 18)
        q.pinta(q.pontos([(x - 1, cy, 1)]), "branco")
        out.append(q)
    return out


def arc_q(F):
    """Flecha Perfurante: flecha maior com hélice de vento e anel de choque na ponta (loop 0-3)"""
    cy = F.h / 2
    out = []
    for i in range(F.n):
        f = F.fase(i)
        q = F.q()
        x = F.w * 0.84
        # hélice (duas fitas) em volta do eixo, deslocando com a fase
        for s, cor in ((0, "sec"), (math.pi, "pri")):
            m = np.zeros((F.h, F.w), np.float32)
            pts = []
            for j in range(34):
                u = j / 33
                xx = x - 8 - u * 52
                yy = cy + math.sin(u * TAU * 2 + s - TAU * f) * 5 * (1 - u * 0.4)
                pts.append((xx, yy))
            for j in range(len(pts) - 1):
                u = j / 33
                m = np.maximum(m, q.seg(*pts[j], *pts[j + 1], 1.6 * (1 - u) + 0.6))
            q.pinta(m * (1 - 0.5 * np.clip((x - q.x) / 60, 0, 1)), cor)
        q.brilho(q.seg(x - 30, cy, x + 2, cy, 4), 1.8, "pri", 0.5)
        flecha(q, x, cy, 26, e=1.8)
        # anel de choque vertical na ponta (pulsa no ciclo)
        r = 5 + 2 * math.sin(TAU * f)
        q.pinta(q.anel(x - 4, cy, r * 0.45, r, 1.4), "nuc", 0.8)
        q.pinta(q.lente(x - 14, cy, x + 2, cy, 2.0), "branco")
        out.append(q)
    return out


def arc_e(F):
    """Armadilha: espinhos verdes brotam (0-3) e o círculo pulsa (loop 4-7)"""
    a, b = F.loop
    rx = F.w * 0.36
    cx, cy, ry = F.chao(rx, folga=1)
    ns = 10
    out = []
    for i in range(F.n):
        q = F.q()
        if i < a:
            g, f = sai((i + 1) / a), 0.0
        else:
            g, f = 1.0, F.fase(i)
        pul = 0.5 + 0.5 * math.cos(TAU * f)
        q.pinta(q.cheia(cx, cy, rx, ry), "sec", 0.3)
        q.solido(q.anel(cx, cy, rx * (0.6 + 0.4 * g), ry * (0.6 + 0.4 * g), 2.0), "sec")
        q.pinta(q.anel(cx, cy, rx * 0.55, ry * 0.55, 1.2), "pri", 0.6 + 0.4 * pul)
        # folha/runa central girando (3 pétalas -> gira 1/3 de volta por ciclo)
        pm = np.zeros((F.h, F.w), np.float32)
        for k in range(3):
            ang = k * TAU / 3 + f * TAU / 3
            px, py = cx + math.cos(ang) * 5, cy + math.sin(ang) * 5 * ACH
            pm = np.maximum(pm, q.lente(cx, cy, px + math.cos(ang) * 4, py + math.sin(ang) * 4 * ACH, 3.2))
        q.solido(pm, "pri" if pul < 0.6 else "luz")
        # espinhos: os de trás primeiro
        idx = sorted(range(ns), key=lambda k: math.sin(k * TAU / ns + 0.3))
        for k in idx:
            ang = k * TAU / ns + 0.3
            bx, by = cx + math.cos(ang) * rx * 0.82, cy + math.sin(ang) * ry * 0.82
            hk = (7 + 3 * (k % 2)) * g * (1 + 0.08 * math.sin(TAU * f + k))
            if hk < 1:
                continue
            sp = q.poli([(bx - 2.2, by), (bx + math.cos(ang) * 1.5, by - hk), (bx + 2.2, by)])
            q.solido(sp, "sec")
            q.pinta(q.poli([(bx - 0.6, by - 0.5), (bx + math.cos(ang) * 1.5, by - hk + 1), (bx + 1.0, by - 0.5)]),
                    "pri")
            q.pinta(q.pontos([(bx + math.cos(ang) * 1.5, by - hk + 1, 1)]), "nuc", pul)
        out.append(q)
    return out


def arc_r(F):
    """Chuva de Flechas: círculo no chão + flechas caindo em ciclo (loop 2-7)"""
    a, b = F.loop
    rx = F.w * 0.42
    cx, cy, ry = F.chao(rx, folga=1)
    nf = 9
    off = F.rng.uniform(0, 1, nf)
    px = F.rng.uniform(-0.75, 0.75, nf)
    pyy = F.rng.uniform(-0.7, 0.7, nf)
    out = []
    for i in range(F.n):
        q = F.q()
        if i < a:
            g, f = (i + 1) / (a + 1), i - a
        else:
            g, f = 1.0, F.fase(i)
        q.pinta(q.cheia(cx, cy, rx * g, ry * g), "sec", 0.28)
        # anel tracejado girando (12 traços: gira 1/12 de volta por ciclo)
        anel = q.anel(cx, cy, rx * g, ry * g, 2.2)
        th = np.arctan2((q.y - cy) / ry, (q.x - cx) / rx)
        tr = (np.mod(th / TAU * 12 + f, 1.0) < 0.6).astype(np.float32)
        q.solido(anel * tr, "pri")
        q.pinta(q.anel(cx, cy, rx * 0.5 * g, ry * 0.5 * g, 1.0), "pri", 0.6)
        if i >= a:
            # flechas: cada uma tem fase própria; cai 6 quadros e reaparece -> loop perfeito
            for k in sorted(range(nf), key=lambda k: pyy[k]):
                u = (f + off[k]) % 1.0
                gx, gy = cx + px[k] * rx * 0.8, cy + pyy[k] * ry * 0.8
                fall = cy - (F.h * 0.42)
                yy = fall + (gy - fall) * min(u / 0.8, 1.0)
                xx = gx - 6 * (1 - min(u / 0.8, 1.0))
                if u < 0.8:
                    m = q.seg(xx, yy - 10, xx, yy - 3, 1.2)
                    q.solido(m, "sec")
                    q.solido(q.poli([(xx, yy + 0.5), (xx - 2.2, yy - 3.5), (xx + 2.2, yy - 3.5)]), "nuc")
                    q.pinta(q.seg(xx, yy - 15, xx, yy - 10, 1.0), "luz", 0.6)
                else:
                    v = (u - 0.8) / 0.2
                    q.pinta(q.anel(gx, gy, 2 + 4 * v, (2 + 4 * v) * ACH, 1.2), "nuc", 1 - v)
                    q.solido(q.seg(gx, gy - 5, gx, gy, 1.2), "sec", "rim", 1 - v)
        out.append(q)
    return out


# ---------------------------------------------------------------- Thalion (gelo)
def cristal(q, cx, cy, s, rot=0.0, alongar=1.0, cores=("pri", "nuc"), k=1.0):
    pts = [(cx + math.cos(rot) * s * alongar, cy + math.sin(rot) * s * alongar),
           (cx + math.cos(rot + 1.57) * s * 0.45, cy + math.sin(rot + 1.57) * s * 0.45),
           (cx - math.cos(rot) * s * alongar * 0.6, cy - math.sin(rot) * s * alongar * 0.6),
           (cx - math.cos(rot + 1.57) * s * 0.45, cy - math.sin(rot + 1.57) * s * 0.45)]
    m = q.poli(pts)
    q.solido(m, cores[0], "rim", k)
    half = q.poli([pts[0], pts[1], (cx, cy)])
    q.pinta(half, cores[1], k)
    return m


def proj_orbe_gelo(F):
    """Estilhaço: aglomerado de cristais girando (simetria 4 -> 1/4 de volta por ciclo) + geada"""
    cx, cy = F.w * 0.62, F.h * 0.5
    P = particulas(F.rng, 14, off=(0, 1), y=(-6, 6), tam=(1, 2.2))
    out = []
    for i in range(F.n):
        f = F.fase(i)
        q = F.q()
        # rastro de geada: partículas periódicas
        pts = []
        for k in range(P["n"]):
            u = (f + P["off"][k]) % 1.0
            pts.append((cx - 6 - u * 26, cy + P["y"][k] * (0.4 + u), P["tam"][k] * (1 - u * 0.6)))
        q.pinta(q.pontos(pts), "pri", 0.9)
        q.pinta(q.lente(cx - 30, cy, cx, cy, 9), "sec", 0.45)
        q.pinta(q.lente(cx - 22, cy, cx, cy, 4), "pri", 0.7)
        q.brilho(q.cheia(cx, cy, 8, 8), 2.5, "pri", 0.55)
        rot = f * TAU / 4
        for k in range(4):
            cristal(q, cx + math.cos(rot + k * TAU / 4) * 3, cy + math.sin(rot + k * TAU / 4) * 3, 6,
                    rot + k * TAU / 4)
        q.solido(q.cheia(cx, cy, 2.6), "nuc")
        q.pinta(q.pontos([(cx - 0.5, cy - 0.5, 1)]), "branco")
        out.append(q)
    return out


def mag_q(F):
    """Lança de Gelo: lança cristalina facetada apontando +x, brilho correndo na lâmina (loop 0-7)"""
    cy = F.h / 2
    P = particulas(F.rng, 16, off=(0, 1), y=(-1, 1), tam=(1, 2))
    out = []
    for i in range(F.n):
        f = F.fase(i)
        q = F.q()
        x = F.w * 0.86
        L = F.w * 0.62
        pts = []
        for k in range(P["n"]):
            u = (f + P["off"][k]) % 1.0
            pts.append((x - L * 0.5 - u * L * 0.5, cy + P["y"][k] * (2 + 6 * u), P["tam"][k]))
        q.pinta(q.pontos(pts), "pri", 0.85)
        q.pinta(q.lente(x - L - 6, cy, x - L * 0.3, cy, 7), "sec", 0.5)
        corpo = q.poli([(x, cy), (x - 12, cy - 5), (x - L, cy - 2.2), (x - L - 4, cy), (x - L, cy + 2.2), (x - 12, cy + 5)])
        q.brilho(corpo, 2.0, "pri", 0.5)
        q.solido(corpo, "sec")
        q.pinta(q.poli([(x, cy), (x - 12, cy - 5), (x - L, cy - 2.2), (x - L, cy)]), "pri")
        q.pinta(q.poli([(x - 1, cy), (x - 10, cy - 3), (x - 14, cy - 1)]), "nuc")
        # farpas laterais
        for j, xx in enumerate((x - 18, x - 30)):
            q.solido(q.poli([(xx, cy - 2), (xx - 8, cy - 7), (xx - 4, cy - 1.5)]), "pri")
            q.solido(q.poli([(xx, cy + 2), (xx - 8, cy + 7), (xx - 4, cy + 1.5)]), "sec")
        # brilho correndo da cauda à ponta (periódico)
        gx = x - L + (L - 4) * f
        q.pinta(q.cheia(gx, cy - 1, 2.5, 1.5) * (corpo > 0.5), "branco")
        out.append(q)
    return out


def mag_e(F):
    """Muralha de Gelo: bloco/prisma de gelo surgindo do chão (anchor base)"""
    rx = F.w * 0.38
    cx = F.w / 2
    base = F.h - MARGEM - 4 - rx * ACH * 0.55 * 1.1
    Hmax = F.h * 0.66
    P = particulas(F.rng, 18, ang=(math.pi, TAU), vel=(16, 34), t0=(0.0, 0.25), vida=(0.3, 0.6), tam=(1, 2),
                   sobe=(20, 50))
    out = []
    for i in range(F.n):
        t = F.t(i)
        q = F.q()
        g = sai3(t / 0.45)
        h = Hmax * g
        # mancha de gelo no chão
        q.pinta(q.cheia(cx, base, rx * (0.6 + 0.5 * g), rx * ACH * 0.5 * (0.6 + 0.5 * g)), "sec", 0.35)
        q.solido(q.anel(cx, base, rx * (0.6 + 0.5 * g), rx * ACH * 0.5 * (0.6 + 0.5 * g), 1.4), "pri")
        if h > 1:
            w = rx * 0.9
            top = base - h
            dz = 6   # profundidade aparente do topo
            # face frontal (pontas irregulares no topo)
            frente = q.poli([(cx - w, base), (cx - w, top + 6), (cx - w * 0.55, top + 1), (cx - w * 0.15, top + 7),
                             (cx + w * 0.25, top), (cx + w * 0.6, top + 5), (cx + w, top + 2), (cx + w, base)])
            topo = q.poli([(cx - w, top + 6), (cx - w * 0.55, top + 1), (cx - w * 0.15, top + 7), (cx + w * 0.25, top),
                           (cx + w * 0.6, top + 5), (cx + w, top + 2), (cx + w - 3, top + 2 - dz),
                           (cx - w + 3, top + 6 - dz)])
            q.brilho(frente, 2, "pri", 0.4)
            q.solido(np.maximum(frente, topo), "sec")
            q.pinta(frente * (q.x < cx - w * 0.2), "mid")
            q.pinta(frente * (q.x > cx + w * 0.45), "pri")
            q.pinta(topo, "nuc")
            # facetas / rachaduras
            for x0, x1 in ((cx - w * 0.2, cx - w * 0.35), (cx + w * 0.45, cx + w * 0.3)):
                q.pinta(q.seg(x0, top + 9, x1, base - 3, 1.0), "luz")
            # brilho que desce (só depois de subir)
            if t > 0.45:
                gy = top + 4 + (h - 8) * ((t - 0.45) / 0.55)
                q.pinta(q.seg(cx + w * 0.7, gy, cx + w * 0.85, gy - 3, 1.6) * (frente > 0.5), "branco")
        lascas(q, P, t, cx, base, "pri", g=140)
        out.append(q)
    return out


def mag_r(F):
    """Zero Absoluto: anel de gelo com cristais em volta. intro 0-2, loop 3-4, sai 5-7"""
    a, b = F.loop
    rx = F.w * 0.42
    cx, cy, ry = F.chao(rx, folga=1)
    nc = 12
    alt = F.rng.uniform(6, 13, nc)
    inc = F.rng.uniform(-0.35, 0.35, nc)
    out = []
    for i in range(F.n):
        q = F.q()
        if i < a:
            g, f, sai_ = sai((i + 1) / (a + 1)), 0.0, 0.0
        elif i <= b:
            g, f, sai_ = 1.0, F.fase(i), 0.0
        else:
            g, f, sai_ = 1.0, 0.0, (i - b) / (F.n - b)
        al = 1 - sai_
        # geada no chão (preenchimento + textura de flocos)
        fill = q.cheia(cx, cy, rx * g, ry * g)
        q.pinta(fill, "sec", 0.3 * al)
        floco = (np.sin(q.x * 1.3 + q.y * 0.7) * np.sin(q.y * 1.9 - q.x * 0.4) > 0.55).astype(np.float32)
        q.pinta(fill * floco, "pri", 0.5 * al)
        an = q.anel(cx, cy, rx * g, ry * g, 3.0)
        q.brilho(an, 1.8, "pri", 0.35 * al)
        q.solido(an, "pri", "rim", al)
        q.pinta(q.anel(cx, cy - 0.5, rx * g, ry * g, 1.0), "nuc", al)
        # cristais no anel (de trás para frente)
        for k in sorted(range(nc), key=lambda k: math.sin(k * TAU / nc)):
            ang = k * TAU / nc
            bx, by = cx + math.cos(ang) * rx * g * 0.92, cy + math.sin(ang) * ry * g * 0.92
            hk = alt[k] * g * (1 - sai_ * 0.7)
            if hk < 1.5:
                continue
            if sai_ > 0:
                by += sai_ * 2
            tipx = bx + inc[k] * hk
            m = q.poli([(bx - 2.4, by), (tipx, by - hk), (bx + 2.4, by)])
            q.solido(m, "sec", "rim", al)
            q.pinta(q.poli([(bx - 0.4, by), (tipx, by - hk + 1), (bx + 2.0, by)]), "pri", al)
            # brilho alterna entre cristais pares/ímpares no loop de 2 quadros
            if i >= a and i <= b and (k + i) % 2 == 0:
                q.pinta(q.pontos([(tipx, by - hk + 2, 1)]), "branco")
        # cacos ao sair
        if sai_ > 0:
            pts = [(cx + math.cos(k * 1.3) * rx * (0.5 + sai_ * 0.6), cy - 6 - sai_ * 14 + math.sin(k * 2.1) * 5, 2)
                   for k in range(10)]
            q.pinta(q.pontos(pts), "pri", al)
        out.append(q)
    return out


def blink(F, estilo):
    """implosão (0-3) -> vórtice -> explosão (4-7)"""
    cx, cy = F.w / 2, F.h * 0.6
    rxc = F.w * 0.34
    P = particulas(F.rng, 26, ang=(0, TAU), r=(0.6, 1.0), tam=(1, 2.6), giro=(-1, 1))
    out = []
    for i in range(F.n):
        t = F.t(i)
        q = F.q()
        # marca no chão
        gcx, gcy = cx, F.h - MARGEM - 2 - rxc * ACH * 0.7
        q.pinta(q.anel(gcx, gcy, rxc * 0.8, rxc * ACH * 0.7, 1.4), "sec", 0.6 * (1 - t))
        imp = t < 0.5
        if imp:
            k = t / 0.5                  # partículas vêm de fora para o centro
            rr = (1 - sai(k)) * rxc * 1.3
        else:
            k = (t - 0.5) / 0.5
            rr = sai(k) * rxc * 1.5
        pts = []
        for j in range(P["n"]):
            a = P["ang"][j] + (1 - k if imp else k) * 2.2 * P["giro"][j]
            r = rr * P["r"][j]
            pts.append((cx + math.cos(a) * r, cy + math.sin(a) * r * 0.85, P["tam"][j] * (1 - 0.5 * k if not imp else 1)))
        # vórtice (espiral) no meio, mais forte na virada
        vf = 1 - abs(t - 0.45) / 0.45
        if vf > 0:
            sm = np.zeros((F.h, F.w), np.float32)
            dx, dy = q.x - cx, (q.y - cy) / 0.85
            r = np.sqrt(dx * dx + dy * dy)
            th = np.arctan2(dy, dx)
            for arm in range(3 if estilo == "mag" else 2):
                v = np.mod(th + r * 0.35 - t * 9 + arm * TAU / (3 if estilo == "mag" else 2), TAU)
                sm = np.maximum(sm, (v < 0.9).astype(np.float32) * (r < 4 + 12 * vf) * (r > 1.5))
            q.brilho(q.cheia(cx, cy, 6 * vf + 2, 5 * vf + 2), 2.5, "pri", 0.6 * vf)
            q.solido(sm, "sec", "rim", min(1, vf * 1.5))
            q.pinta(sm * (q.elip_r(cx, cy, 6, 5) < 1), "pri", vf)
            q.solido(q.cheia(cx, cy, 2.5 * vf + 0.5), "nuc")
        if estilo == "mag":
            # flocos de gelo (cruzinhas) + partículas
            fm = np.zeros((F.h, F.w), np.float32)
            for (x, y, s) in pts[::3]:
                fm = np.maximum(fm, q.seg(x - 2, y, x + 2, y, 1.0))
                fm = np.maximum(fm, q.seg(x, y - 2, x, y + 2, 1.0))
            q.solido(fm, "nuc", "sec")
            q.pinta(q.pontos([p for j, p in enumerate(pts) if j % 3]), "pri")
            if not imp:
                R = rxc * 1.2 * sai(k)
                q.pinta(q.anel(cx, cy, R, R * 0.85, 2.0 * (1 - k) + 0.6), "luz", 1 - k)
        else:
            # vesper: losangos afiados ciano/violeta + riscos de lâmina
            dm = np.zeros((F.h, F.w), np.float32)
            for (x, y, s) in pts[::2]:
                ang = math.atan2(y - cy, x - cx)
                dm = np.maximum(dm, q.lente(x - math.cos(ang) * 3, y - math.sin(ang) * 3,
                                            x + math.cos(ang) * 3, y + math.sin(ang) * 3, 2.2))
            q.solido(dm, "pri", "sec")
            q.pinta(q.pontos([p for j, p in enumerate(pts) if j % 2]), "sec")
            if not imp and k < 0.7:
                for s in (-1, 1):
                    w = 14 * sai(k / 0.7)
                    q.pinta(q.lente(cx - w, cy - 8 * s * 0.6 - 2, cx + w, cy + 8 * s * 0.6 - 2, 2.2), "nuc", 1 - k)
        out.append(q)
    return out


# ---------------------------------------------------------------- Nyxar (sombra)
def orbe_sombra(F, rastro=26.0, corpo=7.0, braços=3):
    """esfera escura com borda roxa brilhante + braços girando + fiapos no rastro (loop todo)"""
    cx, cy = F.w - MARGEM - corpo - 6, F.h / 2
    P = particulas(F.rng, 12, off=(0, 1), y=(-1, 1), tam=(1, 2.2))
    out = []
    for i in range(F.n):
        f = F.fase(i)
        q = F.q()
        # fiapos de rastro
        for k in range(P["n"]):
            u = (f + P["off"][k]) % 1.0
            x = cx - corpo - u * rastro
            y = cy + P["y"][k] * corpo * (0.4 + 0.8 * u) + math.sin(TAU * (u + k * 0.3)) * 1.5
            q.pinta(q.seg(x, y, x + 3 + 3 * (1 - u), y, 1.0 + P["tam"][k] * (1 - u)), "pri" if k % 2 else "sec",
                    1 - u * 0.7)
        q.pinta(q.lente(cx - rastro - corpo, cy, cx, cy, corpo * 1.6), "sec", 0.5)
        q.pinta(q.lente(cx - rastro * 0.6, cy, cx, cy, corpo * 0.8), "pri", 0.5)
        q.brilho(q.cheia(cx, cy, corpo + 2), 2.5, "pri", 0.6)
        q.solido(q.cheia(cx, cy, corpo), "escuro", "rim")
        q.pinta(q.anel(cx, cy, corpo - 1, corpo - 1, 1.6), "pri")
        # braços espirais (simetria 'braços' -> gira 1/braços de volta por ciclo)
        dx, dy = q.x - cx, q.y - cy
        r = np.sqrt(dx * dx + dy * dy)
        th = np.arctan2(dy, dx)
        v = np.mod(th - r * 0.45 + TAU * f / braços, TAU / braços)
        q.pinta(((v < 0.5) & (r < corpo - 1.5) & (r > 1.5)).astype(np.float32), "mid")
        q.solido(q.cheia(cx + 1, cy - 1, 1.8), "nuc", None)
        q.pinta(q.pontos([(cx + corpo * 0.5, cy - corpo * 0.55, 1)]), "branco")
        out.append(q)
    return out


def dk_q(F):
    """Corrente de Almas: elos esticando para +x com garra/alma na ponta, depois some em fiapos"""
    cy = F.h * 0.5
    x0 = MARGEM + 6
    xmax = F.w - MARGEM - 9
    out = []
    for i in range(F.n):
        t = F.t(i)
        q = F.q()
        ext = sai3(t / 0.4)
        xh = x0 + (xmax - x0) * ext
        dis = float(suave(0.65, 1.0, t))
        al = 1 - dis
        # aura da corrente
        q.pinta(q.seg(x0, cy, xh, cy, 7), "sec", 0.35 * al)
        # elos alternando: deitado (oval) e de perfil (traço)
        passo = 6.0
        n = int((xh - x0) / passo)
        for k in range(n + 1):
            x = x0 + k * passo + passo / 2
            if x > xh - 3:
                break
            if dis > 0 and ((k * 7) % 10) / 10 < dis:
                continue
            ond = math.sin(k * 0.9 - t * 12) * 1.2 * (1 - ext) if t < 0.4 else 0
            if k % 2 == 0:
                q.solido(q.anel(x, cy + ond, 3.6, 2.4, 1.4), "pri", "rim", al)
            else:
                q.solido(q.seg(x - 3.5, cy + ond, x + 3.5, cy + ond, 1.6), "luz", "rim", al)
        # ponta: gancho/alma
        if al > 0:
            q.brilho(q.cheia(xh, cy, 5), 2, "pri", 0.6 * al)
            m = q.poli([(xh + 6, cy), (xh, cy - 5), (xh - 3, cy - 2), (xh - 3, cy + 2), (xh, cy + 5)])
            q.solido(m, "pri", "rim", al)
            q.pinta(q.poli([(xh + 5, cy), (xh, cy - 3), (xh - 1, cy)]), "nuc", al)
            q.pinta(q.pontos([(xh - 1, cy + 1.5, 1)]), "escuro", al)
        # almas (fiapos) saindo ao dissolver
        if dis > 0:
            for k in range(8):
                x = x0 + (xh - x0) * (k + 0.5) / 8
                y = cy - dis * (8 + (k % 3) * 4)
                q.pinta(q.cheia(x, y, 2.2 * (1 - dis * 0.5), 1.6), "pri", 1 - dis * 0.6)
                q.pinta(q.pontos([(x, y - 1, 1)]), "nuc", 1 - dis)
        out.append(q)
    return out


def dk_e(F):
    """Passo Sombrio (marca): runa espiral no chão girando. intro 0-1, loop 2-7"""
    a, b = F.loop
    rx = F.w * 0.40
    cx, cy, ry = F.chao(rx, folga=1)
    out = []
    for i in range(F.n):
        q = F.q()
        if i < a:
            g, f = sai((i + 1) / (a + 1)), (i - a) / (b - a + 1)
        else:
            g, f = 1.0, F.fase(i)
        R = rx * g
        q.pinta(q.cheia(cx, cy, R, R * ACH), "escuro", 0.55)
        q.solido(q.anel(cx, cy, R, R * ACH, 2.0), "sec", "rim")
        q.pinta(q.anel(cx, cy, R * 0.82, R * 0.82 * ACH, 1.0), "pri", 0.8)
        # espiral de 3 braços (gira 1/3 de volta por ciclo de 6 quadros)
        dx, dy = q.x - cx, (q.y - cy) / ACH
        r = np.sqrt(dx * dx + dy * dy)
        th = np.arctan2(dy, dx)
        v = np.mod(th + r * 0.28 - f * TAU / 3, TAU / 3)
        arm = ((v < 0.55) & (r < R * 0.78) & (r > 2.5)).astype(np.float32)
        q.solido(arm, "pri", "sec")
        q.pinta(arm * (r < R * 0.35), "nuc")
        runas_no_anel(q, cx, cy, R * 0.92, R * 0.92 * ACH, 9, -f * TAU / 9, 1.8, "luz", rim=False)
        q.solido(q.cheia(cx, cy - 0.5, 2.2, 1.8), "nuc")
        # fagulhas subindo (periódicas)
        pts = []
        for k in range(6):
            u = (f + k / 6) % 1
            ang = k * 2.3
            pts.append((cx + math.cos(ang) * R * 0.6, cy + math.sin(ang) * R * 0.6 * ACH - u * 16, 1.6 * (1 - u) + 0.6))
        q.pinta(q.pontos(pts), "pri", g)
        out.append(q)
    return out


def dk_r(F):
    """Eclipse: disco negro com borda roxa e espiral de acreção. 0 surge, loop 1-2, 3-7 colapsa e estoura"""
    a, b = F.loop
    cx, cy = F.w / 2, F.h * 0.47
    Rd = F.w * 0.2
    out = []
    P = particulas(F.rng, 30, ang=(0, TAU), r=(0.9, 1.6), tam=(1, 2.4))
    for i in range(F.n):
        q = F.q()
        if i < a:
            g, f, fim = 0.55, -0.5, 0.0
        elif i <= b:
            g, f, fim = 1.0, F.fase(i), 0.0
        else:
            g, f, fim = 1.0, (i - a) / (b - a + 1), (i - b) / (F.n - 1 - b)
        if fim < 0.45:
            enc = 1 - 0.75 * sai(fim / 0.45)         # colapsa
            R = Rd * g * enc
            # disco de acreção (achatado), atrás e na frente do buraco
            Ra = R * 1.75
            dx, dy = q.x - cx, (q.y - cy) / 0.42
            r = np.sqrt(dx * dx + dy * dy)
            th = np.arctan2(dy, dx)
            v = np.mod(th - r * 0.18 + f * TAU / 4, TAU / 4)
            disco = ((r < Ra) & (r > R * 0.9)).astype(np.float32)
            braços = disco * (v < 0.7)
            q.brilho(q.cheia(cx, cy, Ra * 0.85, Ra * 0.36), 2, "sec", 0.6)
            q.pinta(disco, "sec", 0.6)
            q.pinta(braços, "pri")
            q.pinta(braços * (r < R * 1.4), "nuc")
            # buraco (esfera escura) sobrepõe a metade de trás do disco
            hole = q.cheia(cx, cy, R, R)
            q.brilho(q.anel(cx, cy, R, R, 2), 2.0, "pri", 0.7)
            q.pinta(hole, "escuro")
            q.pinta(q.anel(cx, cy, R - 0.6, R - 0.6, 2.2), "pri")
            q.pinta(q.anel(cx, cy, R - 0.8, R - 0.8, 0.9) * (q.y < cy), "nuc")
            # frente do disco passa na frente do buraco
            frente = braços * (q.y > cy + R * 0.15)
            q.pinta(frente, "luz")
            # partículas sugadas (periódicas no loop)
            pts = []
            for k in range(P["n"]):
                u = (f + k / P["n"]) % 1
                ang = P["ang"][k] + u * 2.5
                rr = Ra * P["r"][k] * (1 - u)
                pts.append((cx + math.cos(ang) * rr, cy + math.sin(ang) * rr * 0.6, P["tam"][k] * (0.5 + 0.5 * (1 - u))))
            q.pinta(q.pontos(pts), "pri", g)
        else:
            k = (fim - 0.45) / 0.55            # estouro roxo (anéis; nada encosta na borda)
            R = Rd * (0.5 + 1.3 * sai(k))
            if k < 0.5:
                q.brilho(q.cheia(cx, cy, Rd * 0.6), 2.5, "pri", 0.7 * (1 - 2 * k))
            q.solido(q.anel(cx, cy, R, R * 0.8, 4 * (1 - k) + 1), "pri", "sec", 1 - k * 0.6)
            q.pinta(q.anel(cx, cy, R * 0.7, R * 0.56, 2 * (1 - k) + 0.6), "nuc", 1 - k)
            q.pinta(q.cheia(cx, cy, Rd * 0.3 * (1 - k)), "escuro")
            pts = [(cx + math.cos(P["ang"][j]) * R * P["r"][j] * 0.7, cy + math.sin(P["ang"][j]) * R * P["r"][j] * 0.55,
                    P["tam"][j] * (1 - k * 0.5)) for j in range(P["n"])]
            q.pinta(q.pontos(pts), "luz", 1 - k * 0.5)
        out.append(q)
    return out


# ---------------------------------------------------------------- Brom (fogo/rocha)
def labareda(q, x, y, h, w, fase, cores=("sec", "pri", "nuc"), k=1.0):
    """chama vertical em 3 camadas; fase mexe a ponta"""
    for j, (cor, s) in enumerate(zip(cores, (1.0, 0.65, 0.32))):
        hh = h * (1.0 - 0.12 * j)
        ww = w * s
        tip = math.sin(fase * TAU + j) * w * 0.35
        pts = [(x - ww, y), (x - ww * 0.8, y - hh * 0.45), (x + tip - ww * 0.25, y - hh * 0.8), (x + tip, y - hh),
               (x + tip + ww * 0.3, y - hh * 0.7), (x + ww * 0.85, y - hh * 0.4), (x + ww, y)]
        m = q.poli(pts)
        if j == 0:
            q.solido(m, cor, "rim", k)
        else:
            q.pinta(m, cor, k)


def brom_b(F):
    """Martelada: impacto frontal (+x) com estrela de clarão, meia-onda e faíscas"""
    cx, cy = F.w * 0.5, F.h - MARGEM - 5 - 26 * ACH
    P = particulas(F.rng, 20, ang=(-math.pi * 0.95, -math.pi * 0.05), vel=(25, 60), t0=(0, 0.12), vida=(0.25, 0.6),
                   tam=(0.8, 1.4))
    R = particulas(F.rng, 8, ang=(math.pi, TAU), vel=(14, 30), t0=(0, 0.1), vida=(0.4, 0.7), tam=(1.0, 2.0),
                   sobe=(30, 55))
    out = []
    for i in range(F.n):
        t = F.t(i)
        q = F.q()
        # meia onda no chão para frente
        k = sai3(t / 0.7)
        Rr = 6 + 20 * k
        if t < 0.8:
            m = q.anel(cx, cy, Rr, Rr * ACH, 3.5 * (1 - k) + 1.2, -math.pi * 0.5, math.pi * 0.5)
            q.solido(m, "sec", "rim", 1 - k * 0.5)
            q.pinta(q.anel(cx, cy, Rr - 1, (Rr - 1) * ACH, 1.2, -math.pi * 0.5, math.pi * 0.5), "nuc", 1 - k)
        # rachadura de lava curta
        q.pinta(q.seg(cx - 4, cy + 1, cx + 14 * sai(t / 0.3), cy + 2, 1.6), "rim", 1 - float(suave(0.6, 1, t)))
        q.pinta(q.seg(cx - 3, cy + 1, cx + 12 * sai(t / 0.3), cy + 2, 0.8), "pri", 1 - float(suave(0.5, 1, t)))
        # estrela de clarão
        if t < 0.45:
            f = 1 - t / 0.45
            st = np.zeros((F.h, F.w), np.float32)
            for j in range(4):
                a = j * TAU / 8 + 0.2
                L = 6 + 14 * f * (1 if j % 2 == 0 else 0.6)
                st = np.maximum(st, q.lente(cx - math.cos(a) * L, cy - 6 - math.sin(a) * L,
                                            cx + math.cos(a) * L, cy - 6 + math.sin(a) * L, 3.5 * f + 1))
            q.brilho(q.cheia(cx, cy - 6, 8 * f + 3), 3, "pri", 0.8 * f)
            q.solido(st, "luz", "sec")
            q.solido(q.cheia(cx, cy - 6, 3.5 * f + 1), "branco", None)
        # faíscas (traços orientados pela velocidade)
        sm = np.zeros((F.h, F.w), np.float32)
        for j in range(P["n"]):
            tt = t - P["t0"][j]
            if 0 <= tt <= P["vida"][j]:
                a = P["ang"][j] * 0.5 - 0.3     # puxadas para a frente/cima
                vx, vy = math.cos(a) * P["vel"][j], math.sin(a) * P["vel"][j] + 90 * tt
                x = cx + math.cos(a) * P["vel"][j] * tt
                y = cy - 6 + math.sin(a) * P["vel"][j] * tt + 45 * tt * tt
                n = math.hypot(vx, vy) + 1e-3
                sm = np.maximum(sm, q.seg(x - vx / n * 3, y - vy / n * 3, x, y, P["tam"][j]))
        q.pinta(sm, "pri")
        q.pinta(sm * (np.sin(q.x * 5) > 0), "nuc")
        lascas(q, R, t, cx, cy, "escuro", g=140)
        out.append(q)
    return out


def brom_q(F):
    """Terremoto: dois anéis de choque + pedras pontudas surgindo ao longo do anel + poeira"""
    rx = F.w * 0.45
    cx, cy, ry = F.chao(rx, folga=0)
    nr = 11
    ang = np.array([k * TAU / nr + F.rng.uniform(-0.15, 0.15) for k in range(nr)])
    hs = F.rng.uniform(7, 12, nr)
    out = []
    for i in range(F.n):
        t = F.t(i)
        q = F.q()
        for j, dt in enumerate((0.0, 0.18)):
            tt = t - dt
            if 0 <= tt <= 0.75:
                k = sai(tt / 0.75)
                R = rx * (0.1 + 0.9 * k)
                m = q.anel(cx, cy, R, R * ACH, 4.0 * (1 - k) + 1)
                if j == 0:
                    q.brilho(m, 1.8, "sec", 0.35 * (1 - k))
                    q.solido(m, "sec", "rim", 1 - k * 0.6)
                    q.pinta(q.anel(cx, cy - 0.5, R, R * ACH, 1.0), "nuc", 1 - k)
                else:
                    q.pinta(m, "pri", 1 - k)
        # pedras: surgem quando a frente passa (raio 0.7), depois afundam
        frente = sai(t / 0.75)
        for k in sorted(range(nr), key=lambda k: math.sin(ang[k])):
            rr = 0.72
            if frente < rr * 0.85:
                continue
            v = cl((t - 0.75 * rr * 0.6) / 0.25) if True else 0
            sobe = float(sai(v)) * (1 - float(suave(0.7, 1.0, t)))
            h = hs[k] * sobe
            if h < 1:
                continue
            bx, by = cx + math.cos(ang[k]) * rx * rr, cy + math.sin(ang[k]) * ry * rr
            # lasca de pedra pontuda: face escura + aresta acesa pela lava
            m = q.poli([(bx - 3, by), (bx - 1.5, by - h * 0.75), (bx + 0.5, by - h), (bx + 2.5, by - h * 0.35), (bx + 3, by)])
            q.solido(m, "rim", "escuro")
            q.pinta(q.poli([(bx - 1.5, by - h * 0.75), (bx + 0.5, by - h), (bx + 0.2, by)]), "mid")
            q.pinta(q.seg(bx + 0.5, by - h + 1, bx + 0.3, by - 1, 0.9), "luz")
            q.pinta(q.cheia(bx, by, 4.5, 1.8), "luz", 0.5 * (1 - t))
        # poeira no anel
        if t > 0.2:
            pts = []
            for k in range(nr):
                a = ang[k] + 0.2
                R = rx * (0.4 + 0.6 * sai(t))
                pts.append((cx + math.cos(a) * R, cy + math.sin(a) * R * ACH - 4 * t, 3 + 2 * t))
            q.pinta(q.pontos(pts), "luz", 0.5 * (1 - t))
        out.append(q)
    return out


def brom_e(F):
    """Rugido: ondas concêntricas douradas que sobem e se abrem + fagulhas"""
    rx = F.w * 0.42
    cx, cy, ry = F.chao(rx, folga=1)
    P = particulas(F.rng, 16, ang=(0, TAU), r=(0.2, 0.9), t0=(0, 0.5), vida=(0.3, 0.5), sobe=(30, 60), tam=(1, 2))
    out = []
    for i in range(F.n):
        t = F.t(i)
        q = F.q()
        for j in range(3):
            tt = t - j * 0.18
            if not 0 <= tt <= 0.75:
                continue
            k = sai(tt / 0.75)
            R = rx * (0.3 + 0.55 * k)
            y = cy - k * F.h * 0.3
            al = 1 - float(suave(0.5, 1.0, k))
            m = q.anel(cx, y, R, R * ACH, 3.0 - j * 0.6)
            q.brilho(m, 1.6, "pri", 0.4 * al)
            q.solido(m * (q.y < y + 0.5), "pri", "rim", al)        # metade de trás forte
            q.pinta(m * (q.y >= y + 0.5), "luz", al)
            q.pinta(q.anel(cx, y - 0.6, R, R * ACH, 1.0) * (q.y < y), "nuc", al)
        # boca do rugido: arco de “som” frontal
        if t < 0.5:
            f = t / 0.5
            for s in range(3):
                Rr = 5 + s * 5 + f * 6
                q.pinta(q.anel(cx, cy - F.h * 0.25, Rr, Rr * 0.6, 1.2, math.pi * 0.15, math.pi * 0.85), "nuc", 1 - f)
        pts = []
        for k in range(P["n"]):
            tt = t - P["t0"][k]
            if 0 <= tt <= P["vida"][k]:
                pts.append((cx + math.cos(P["ang"][k]) * rx * P["r"][k], cy + math.sin(P["ang"][k]) * ry * P["r"][k]
                            - P["sobe"][k] * tt, P["tam"][k]))
        q.solido(q.pontos(pts), "nuc", "sec")
        out.append(q)
    return out


def brom_r(F):
    """Colosso de Fúria: coluna de fúria (fogo) sobe do anel no chão, depois anel de choque e brasas"""
    rx = F.w * 0.40
    cx, cy, ry = F.chao(rx, folga=1)
    P = particulas(F.rng, 22, x=(-1, 1), t0=(0.1, 0.8), vida=(0.25, 0.5), sobe=(40, 90), tam=(1, 2.2))
    L = particulas(F.rng, 10, ang=(math.pi, TAU), vel=(16, 30), t0=(0.3, 0.4), vida=(0.4, 0.6), tam=(1.2, 2.2),
                   sobe=(30, 60))
    out = []
    for i in range(F.n):
        t = F.t(i)
        q = F.q()
        # anel de chão
        g = sai(t / 0.25)
        q.solido(q.anel(cx, cy, rx * g, ry * g, 2.2), "sec", "rim")
        runas_no_anel(q, cx, cy, rx * 0.8 * g, ry * 0.8 * g, 10, t * 1.5, 2.0, "pri", rim=False)
        # coluna
        sobe = sai(t / 0.35)
        cai = float(suave(0.55, 1.0, t))
        H = (F.h - 6 - (F.h - cy)) * sobe
        W = rx * 0.55 * (1 - 0.6 * cai)
        if W > 1.5 and H > 2:
            q.brilho(q.poli([(cx - W, cy), (cx - W * 0.6, cy - H), (cx + W * 0.6, cy - H), (cx + W, cy)]), 3, "pri",
                     0.5 * (1 - cai))
            labareda(q, cx, cy, H, W, t * 2.0, k=1 - cai * 0.6)
            labareda(q, cx - W * 0.55, cy, H * 0.6, W * 0.45, t * 2.0 + 0.4, k=1 - cai * 0.6)
            labareda(q, cx + W * 0.55, cy, H * 0.65, W * 0.45, t * 2.0 + 0.7, k=1 - cai * 0.6)
        # anel de choque quando a coluna bate o topo
        if 0.3 <= t <= 0.9:
            k = (t - 0.3) / 0.6
            R = rx * (0.5 + 0.55 * sai(k))
            q.pinta(q.anel(cx, cy, R, R * ACH, 3 * (1 - k) + 1), "nuc", 1 - k)
        pts = []
        for k in range(P["n"]):
            tt = t - P["t0"][k]
            if 0 <= tt <= P["vida"][k]:
                pts.append((cx + P["x"][k] * W * 1.2 + math.sin(tt * 20 + k) * 2, cy - 6 - P["sobe"][k] * tt * 1.5,
                            P["tam"][k]))
        q.pinta(q.pontos(pts), "pri")
        out.append(q)
    return out


# ---------------------------------------------------------------- Vesper (lâminas)
def ves_b(F):
    """Corte Duplo: duas crescentes finas e rápidas (ciano depois violeta), em sentidos opostos"""
    cx, cy = F.w * 0.48, F.h * 0.54
    P = particulas(F.rng, 10, ang=(0, TAU), vel=(10, 26), t0=(0.15, 0.55), vida=(0.2, 0.35), tam=(1, 2))
    out = []
    for i in range(F.n):
        t = F.t(i)
        q = F.q()
        for j, (R, a0, a1, d, cores, sy) in enumerate((
                (F.w * 0.34, math.radians(-160), math.radians(30), 0.0, ("sec", "pri", "nuc"), 0.75),
                (F.w * 0.28, math.radians(40), math.radians(-190), 0.25, ("pri", "nuc", "branco"), 1.0))):
            tt = (t - d) / 0.75
            if tt <= 0 or tt >= 1:
                continue
            cab = sai3(tt / 0.4)
            cau = float(suave(0.1, 1.0, tt))
            if cab - cau < 0.03:
                continue
            A0, A1 = a0 + (a1 - a0) * cau, a0 + (a1 - a0) * cab
            esp = 6.0 * (1 - 0.6 * tt)

            def forma(u):
                return np.sin(np.pi * u) ** 0.4 * u ** 0.6
            desenha_crescente(q, cx, cy, R, A0, A1, esp, sy=sy, cores=cores, forma=forma)
        # estilhaços em losango (sombra)
        dm = np.zeros((F.h, F.w), np.float32)
        for k in range(P["n"]):
            tt = t - P["t0"][k]
            if 0 <= tt <= P["vida"][k]:
                a = P["ang"][k]
                x = cx + math.cos(a) * (F.w * 0.3 + P["vel"][k] * tt)
                y = cy + math.sin(a) * (F.w * 0.25 + P["vel"][k] * tt)
                dm = np.maximum(dm, q.poli([(x, y - 2.5), (x + 1.2, y), (x, y + 2.5), (x - 1.2, y)]))
        q.solido(dm, "sec", "rim")
        out.append(q)
    return out


def ves_q(F):
    """Corte em X: duas lâminas retas diagonais e um clarão em estrela no cruzamento"""
    cx, cy = F.w / 2, F.h / 2
    L = F.w * 0.40
    out = []
    for i in range(F.n):
        t = F.t(i)
        q = F.q()
        for j, (d, s) in enumerate(((0.0, 1), (0.15, -1))):
            tt = (t - d) / 0.8
            if tt <= 0 or tt >= 1:
                continue
            x0, y0 = cx - L * s, cy - L * 0.8
            x1, y1 = cx + L * s, cy + L * 0.8
            cab = sai3(tt / 0.35)
            cau = float(suave(0.25, 1.15, tt))
            ax, ay = x0 + (x1 - x0) * cau, y0 + (y1 - y0) * cau
            bx, by = x0 + (x1 - x0) * cab, y0 + (y1 - y0) * cab
            esp = 7 * (1 - 0.55 * tt)
            m = q.lente(ax, ay, bx, by, esp)
            q.brilho(m, 1.5, "pri", 0.4 * (1 - tt))
            q.solido(m, "sec" if j else "pri", "rim")
            q.pinta(q.lente(ax, ay, bx, by, esp * 0.45), "nuc" if j else "branco")
        if 0.2 <= t <= 0.65:
            f = 1 - abs(t - 0.38) / 0.27
            st = np.maximum(q.lente(cx - 10 * f, cy, cx + 10 * f, cy, 2.5),
                            q.lente(cx, cy - 10 * f, cx, cy + 10 * f, 2.5))
            q.brilho(q.cheia(cx, cy, 5 * f + 1), 2.5, "pri", 0.8 * f)
            q.solido(st, "branco", "sec")
        out.append(q)
    return out


def ves_e(F):
    """Marca da Morte: caveira sobre a cabeça, balançando, com mira girando (loop 0-7)"""
    cx, cy = F.w / 2, F.h * 0.48
    out = []
    for i in range(F.n):
        f = F.fase(i)
        q = F.q()
        by = cy + math.sin(TAU * f) * 1.0
        pul = 0.5 + 0.5 * math.cos(TAU * f)
        # mira: 4 colchetes, gira 1/4 de volta por ciclo
        R = F.w * 0.34
        q.pinta(q.anel(cx, by, R, R, 1.0), "sec", 0.45)
        for k in range(4):
            a = k * TAU / 4 + f * TAU / 4
            q.solido(q.arco(cx, by, R, a - 0.35, a + 0.35, lambda u: 2.2 + 0 * u), "pri")
            q.solido(q.seg(cx + math.cos(a) * (R - 4), by + math.sin(a) * (R - 4), cx + math.cos(a) * (R + 1),
                           by + math.sin(a) * (R + 1), 1.4), "nuc")
        # caveira
        q.brilho(q.cheia(cx, by, 9), 2.5, "sec", 0.5 + 0.2 * pul)
        cr = q.cheia(cx, by - 2, 7.5, 7)
        maxi = q.poli([(cx - 5, by + 2), (cx + 5, by + 2), (cx + 4, by + 8), (cx - 4, by + 8)])
        q.solido(np.maximum(cr, maxi), "nuc", "sec")
        q.pinta(cr * (q.x > cx + 2) * (q.y > by - 6), "pri")
        olhos = q.cheia(cx - 3, by - 1, 2.2, 2.4) + q.cheia(cx + 3, by - 1, 2.2, 2.4)
        q.pinta(cl(olhos), "rim")
        q.pinta(q.pontos([(cx - 3, by - 1, 1), (cx + 3, by - 1, 1)]), "pri" if pul > 0.5 else "sec")
        q.pinta(q.poli([(cx, by + 2), (cx - 1.2, by + 4), (cx + 1.2, by + 4)]), "rim")
        for dx in (-2.5, 0, 2.5):
            q.pinta(q.seg(cx + dx, by + 5.5, cx + dx, by + 8, 0.9), "sec")
        out.append(q)
    return out


def ves_r(F):
    """Dança das Lâminas: vários cortes finos cruzados aparecendo em sequência sobre um círculo"""
    rx = F.w * 0.42
    cx, cy, ry = F.chao(rx, folga=1)
    ccy = cy - ry * 0.6
    nc = 7
    angs = [F.rng.uniform(0, math.pi) for _ in range(nc)]
    offs = [(F.rng.uniform(-0.45, 0.45) * rx, F.rng.uniform(-0.4, 0.4) * rx) for _ in range(nc)]
    out = []
    for i in range(F.n):
        t = F.t(i)
        q = F.q()
        al = 1 - float(suave(0.75, 1.0, t))
        q.solido(q.anel(cx, cy, rx, ry, 1.6), "sec", "rim", al)
        q.pinta(q.anel(cx, cy, rx * 0.9, ry * 0.9, 1.0), "pri", 0.5 * al)
        for k in range(nc):
            d = k * 0.09
            tt = (t - d) / 0.4
            if tt <= 0 or tt >= 1:
                continue
            a = angs[k]
            Lc = rx * 0.7
            ox, oy = cx + offs[k][0], ccy + offs[k][1] * 0.7
            x0, y0 = ox - math.cos(a) * Lc, oy - math.sin(a) * Lc * 0.8
            x1, y1 = ox + math.cos(a) * Lc, oy + math.sin(a) * Lc * 0.8
            cab = sai3(tt / 0.4)
            cau = float(suave(0.2, 1.0, tt))
            ax, ay = x0 + (x1 - x0) * cau, y0 + (y1 - y0) * cau
            bx, by = x0 + (x1 - x0) * cab, y0 + (y1 - y0) * cab
            esp = 5 * (1 - 0.6 * tt)
            m = q.lente(ax, ay, bx, by, esp)
            q.solido(m, "pri" if k % 2 == 0 else "sec", "rim")
            q.pinta(q.lente(ax, ay, bx, by, esp * 0.4), "nuc" if k % 2 == 0 else "branco")
        out.append(q)
    return out


# ============================================================================= próprios (código)
def p_vento_chao(F):
    return onda_chao_vento(F, frentes=2, poeira=30, rochas=False, giro=True)


def p_espada_fogo(F):
    """espada flamejante pequena flutuando (ponta para baixo) sobre a cabeça: 4 quadros"""
    cx = F.w / 2
    out = []
    for i in range(F.n):
        f = i / F.n
        q = F.q()
        y0 = F.h * 0.20 + math.sin(f * TAU) * 1.0     # pomo/punho em cima
        tip = F.h - MARGEM - 3 + math.sin(f * TAU) * 1.0
        # chamas atrás da lâmina
        for s, dx in ((1.0, 0), (0.6, -3), (0.6, 3)):
            labareda(q, cx + dx * 1.3, tip - 1, (tip - y0) * 1.0 * s, 6.5 * s, f + dx * 0.1, k=0.9)
        # lâmina
        lam = q.poli([(cx - 1.6, y0 + 7), (cx + 1.6, y0 + 7), (cx + 1.6, tip - 5), (cx, tip - 1), (cx - 1.6, tip - 5)])
        q.solido(lam, "luz")
        q.pinta(lam * (q.x > cx), "nuc")
        q.pinta(q.seg(cx, y0 + 8, cx, tip - 4, 0.9), "branco")
        # guarda + punho + pomo
        q.solido(q.seg(cx - 6, y0 + 6, cx + 6, y0 + 6, 2.2), "sec")
        q.solido(q.seg(cx, y0 + 1, cx, y0 + 5, 2.0), "rim", "sec")
        q.solido(q.cheia(cx, y0, 1.8), "pri", "sec")
        out.append(q)
    return out


def p_espada_gelo(F):
    """Zero Absoluto: espadas de gelo cravam no chão em volta (0-2), brilham (loop 3-4), quebram (5-7)"""
    a, b = 3, 4
    cx = F.w / 2
    cy = F.h - MARGEM - 5            # centro da zona (código: anchor b, oy 14)
    rx = F.w * 0.40
    ry = rx * ACH
    ns = 11
    angs = [math.pi + (k + 0.5) * math.pi / ns + 0.12 * math.sin(k * 3.1) for k in range(ns)]
    hs = [0.75 + 0.25 * ((k * 7) % 5) / 4 for k in range(ns)]
    Hmax = cy - (cy - ry) - 0 + 15
    out = []
    for i in range(F.n):
        q = F.q()
        # chão congelado (só metade de trás cabe acima da base)
        geada = q.anel(cx, cy, rx, ry, 2.4) * (q.y < cy + 1)
        q.solido(geada, "pri", "rim", 0.95)  # QC 50°: anel fino sumia na areia
        q.pinta(q.anel(cx, cy, rx * 0.8, ry * 0.8, 1.0) * (q.y < cy) * (np.sin(q.x * 0.9) > 0), "sec", 0.6)
        for k in sorted(range(ns), key=lambda k: math.sin(angs[k])):
            tk = (i - k * 0.18)
            if tk < 0:
                continue
            bx = cx + math.cos(angs[k]) * rx * 0.92
            by = cy + math.sin(angs[k]) * ry * 0.92
            H = 21 * hs[k]
            if i < a:
                cai = min(1.0, tk / 2.2)
                ytop = max(by - H - (1 - cai) * 12, MARGEM + 4)
                al = 1.0
                enterra = cai >= 1.0
            else:
                ytop = by - H
                enterra = True
                al = 1.0
            quebra = 0.0 if i <= b else (i - b) / (F.n - b)
            if quebra > 0:
                al = 1 - quebra
                H2 = H * (1 - quebra * 0.8)
                ytop = by - H2
            yb = ytop + (H if quebra == 0 else H * (1 - quebra * 0.8))
            # lâmina (ponta para baixo cravada): corpo do topo até a base
            m = q.poli([(bx - 2.6, ytop + 4), (bx + 2.6, ytop + 4), (bx + 2.6, yb - 2), (bx, yb + 2), (bx - 2.6, yb - 2)])
            q.solido(m, "pri", "rim", al)
            q.pinta(m * (q.x > bx), "nuc", al)
            q.solido(q.seg(bx - 4, ytop + 3, bx + 4, ytop + 3, 1.6), "sec", "rim", al)
            q.pinta(q.seg(bx, ytop, bx, ytop + 2, 1.4), "sec", al)
            if enterra and quebra == 0:
                q.pinta(q.anel(bx, by + 0.5, 3, 1.4, 1.0), "luz")
            # brilho alterna nas espadas pares/ímpares no loop (2 quadros)
            if a <= i <= b and (k + i) % 2 == 0:
                q.pinta(q.pontos([(bx + 1, ytop + 6, 1)]), "branco")
            if quebra > 0:
                pts = [(bx + math.cos(j * 2.1) * 6 * quebra, by - H * 0.5 - 10 * quebra + j, 1.5) for j in range(3)]
                q.pinta(q.pontos(pts), "luz", al)
        out.append(q)
    return out


def p_orbe_roxo(F):
    return orbe_sombra(F, rastro=F.w * 0.55, corpo=F.h * 0.26, braços=3)


def p_domo_roxo(F):
    """cúpula roxa que surge (explosão do Passo Sombrio), anchor b. Base mais achatada para caber no
    quadro com o oy 18 do código (centro da área fica ~9 px de meia-res acima da base)."""
    cx = F.w / 2
    cy = F.h - MARGEM - 8
    rx = F.w * 0.42
    Hm = F.h * 0.62
    P = particulas(F.rng, 10, ang=(0, TAU), vel=(16, 30), t0=(0, 0.1), vida=(0.5, 0.8), tam=(1, 1.6), sobe=(10, 30))
    out = []
    for i in range(F.n):
        t = i / (F.n - 1)
        q = F.q()
        g = sai3(t / 0.4)
        sai_ = float(suave(0.55, 1.0, t))
        H = Hm * (0.25 + 0.75 * g)
        R = rx * (0.55 + 0.45 * g)
        al = 1 - sai_ * 0.9
        # anel de chão (achatado)
        q.solido(q.anel(cx, cy, R * (1 + 0.1 * sai_), 5.5, 1.6), "sec", "rim", al)
        dome = q.cheia(cx, cy, R, H) * (q.y <= cy)
        q.brilho(dome, 2.5, "pri", 0.4 * al)
        q.pinta(dome, "sec", 0.3 * al)
        # anéis de energia subindo pela cúpula
        for j in range(2):
            v = (t * 1.6 + j * 0.5) % 1.0
            yy = cy - H * v
            rr = R * math.sqrt(max(1 - v * v, 0))
            q.pinta(q.anel(cx, yy, rr, max(rr * 0.25, 0.5), 1.2) * dome, "pri", al)
        casca = q.anel(cx, cy, R, H, 2.0) * (q.y <= cy + 0.5)
        q.solido(casca, "pri", "rim", al)
        q.pinta(q.anel(cx, cy - 1, R - 1.5, H - 1.5, 1.0) * (q.y < cy - H * 0.4), "nuc", al)
        if t < 0.35:
            f = 1 - t / 0.35
            q.brilho(q.cheia(cx, cy - 6, 10 * f + 3, 7 * f + 2), 3, "luz", 0.9 * f)
            q.pinta(q.cheia(cx, cy - 6, 5 * f + 1, 4 * f + 1), "branco", f)
        lascas(q, P, t * 0.8, cx, cy - H * 0.3, "pri", g=40, rim=False)
        out.append(q)
    return out


# ============================================================================= tabela
GERADORES = {
    "war_b": war_b, "war_q": war_q, "war_e": escudo_hex, "war_r": war_r,
    "war_s": lambda F: rastro_dash(F, "war"),
    "arc_b": arc_b, "arc_q": arc_q, "arc_e": arc_e, "arc_r": arc_r,
    "arc_s": lambda F: rastro_dash(F, "arc"),
    "mag_b": proj_orbe_gelo, "mag_q": mag_q, "mag_e": mag_e, "mag_r": mag_r,
    "mag_s": lambda F: blink(F, "mag"),
    "dk_b": lambda F: orbe_sombra(F, rastro=F.w * 0.5, corpo=F.w * 0.15, braços=3), "dk_q": dk_q, "dk_e": dk_e,
    "dk_r": dk_r, "dk_s": lambda F: rastro_dash(F, "dk"),
    "brom_b": brom_b, "brom_q": brom_q, "brom_e": brom_e, "brom_r": brom_r,
    "brom_s": lambda F: rastro_dash(F, "brom"),
    "ves_b": ves_b, "ves_q": ves_q, "ves_e": ves_e, "ves_r": ves_r,
    "ves_s": lambda F: blink(F, "ves"),
}

# próprios: nome -> (gerador, quadros, w, h, cores [principal, secundária, núcleo])
PROPRIOS = {
    "vento_chao": (p_vento_chao, 6, 192, 98, ["#ffc766", "#ff6a1f", "#fff4d6"]),     # terceiro 279x142 (1,96)
    "espada_fogo": (p_espada_fogo, 4, 48, 96, ["#ffc766", "#ff6a1f", "#fff4d6"]),    # terceiro 62x125 (0,50)
    "espada_gelo": (p_espada_gelo, 8, 192, 112, ["#8ce0ff", "#2f7dff", "#f0fbff"]),  # terceiro 269x158 (1,70)
    "orbe_roxo": (p_orbe_roxo, 8, 144, 80, ["#b866ff", "#3a0f6e", "#f3e6ff"]),       # terceiro 145x81 (1,79)
    "domo_roxo": (p_domo_roxo, 6, 176, 96, ["#b866ff", "#3a0f6e", "#f3e6ff"]),       # terceiro 210x115 (1,83)
}


def monta_folha(quadros, colunas, linhas, fw, fh):
    folha = np.zeros((linhas * fh, colunas * fw, 4), np.uint8)
    for k, q in enumerate(quadros):
        r, c = divmod(k, colunas)
        folha[r * fh:(r + 1) * fh, c * fw:(c + 1) * fw] = q.final()
    return folha


def salva(arr, caminho):
    os.makedirs(os.path.dirname(caminho), exist_ok=True)
    Image.fromarray(arr, "RGBA").save(caminho)


def gera_skills(raiz, so=None):
    spec = json.load(open(os.path.join(raiz, "assets/vfx/skills/vfx_skills.json"), encoding="utf-8"))
    for s in spec["skills"]:
        if so and s["id"] not in so:
            continue
        fb = s["flipbook"]
        n = fb["quadros"]
        assert n == fb["colunas"] * fb["linhas"], s["id"]
        assert fb["quadro_w"] % 2 == 0 and fb["quadro_h"] % 2 == 0
        loop = tuple(fb["quadros_loop"]) if fb.get("loop") and fb.get("quadros_loop") else None
        F = Folha(s["id"], fb["quadro_w"] // 2, fb["quadro_h"] // 2, n, Paleta(s["cores"]),
                  loop if loop else (0, n - 1))
        if not loop:
            F.loop = None
            F.fase = None
        quadros = GERADORES[s["id"]](F)
        assert len(quadros) == n, (s["id"], len(quadros))
        arr = monta_folha(quadros, fb["colunas"], fb["linhas"], fb["quadro_w"], fb["quadro_h"])
        destino = os.path.join(raiz, "assets/vfx/skills", s["heroi"], s["id"] + "_sheet.png")
        salva(arr, destino)
        print("ok", os.path.relpath(destino, raiz), arr.shape[1], "x", arr.shape[0])


def gera_proprios(raiz):
    pj = os.path.join(raiz, "assets/vfx/proprios/proprios.json")
    dados = json.load(open(pj, encoding="utf-8"))
    for nome, (fn, n, w, h, cores) in PROPRIOS.items():
        F = Folha("proprio_" + nome, w // 2, h // 2, n, Paleta(cores), (0, n - 1))
        quadros = fn(F)
        assert len(quadros) == n
        arr = monta_folha(quadros, n, 1, w, h)
        salva(arr, os.path.join(raiz, "assets/vfx/proprios", nome + ".png"))
        dados[nome] = {"frames": n, "w": w, "h": h}       # só entradas novas destes 5 nomes
        print("ok proprio", nome, arr.shape[1], "x", arr.shape[0])
    # mantém _LEIA no fim, como no arquivo original; entradas existentes não mudam
    leia = dados.pop("_LEIA", None)
    if leia is not None:
        dados["_LEIA"] = leia
    with open(pj, "w", encoding="utf-8") as f:
        json.dump(dados, f, ensure_ascii=False, indent=1)


# ============================================================================= texturas
def ruido_tileavel(tam, rng, oitavas=5):
    """value noise periódico: grades aleatórias com wrap + interpolação suave -> tileável exato"""
    acc = np.zeros((tam, tam), np.float32)
    amp, tot = 1.0, 0.0
    for o in range(oitavas):
        g = 4 * 2 ** o
        grade = rng.random((g, g)).astype(np.float32)
        c = (np.arange(tam, dtype=np.float32) + 0.5) * g / tam
        i0 = np.floor(c).astype(int) % g
        i1 = (i0 + 1) % g
        fr = c - np.floor(c)
        fr = fr * fr * (3 - 2 * fr)
        a = grade[i0][:, i0] * (1 - fr)[None, :] + grade[i0][:, i1] * fr[None, :]
        b = grade[i1][:, i0] * (1 - fr)[None, :] + grade[i1][:, i1] * fr[None, :]
        acc += amp * (a * (1 - fr)[:, None] + b * fr[:, None])
        tot += amp
        amp *= 0.5
    acc /= tot
    acc = (acc - acc.min()) / (acc.max() - acc.min())
    return acc


def gera_texturas(raiz):
    d = os.path.join(raiz, "assets/vfx/skills/texturas")
    os.makedirs(d, exist_ok=True)
    rng = np.random.default_rng(SEMENTE + 7)
    r = ruido_tileavel(256, rng)
    Image.fromarray((r * 255).round().astype(np.uint8), "L").save(os.path.join(d, "ruido_tileavel_256.png"))
    # gradientes 256x16: RGBA, alpha cresce no primeiro terço; RGB nunca preto (sem halo ao filtrar)
    rampas = {
        "gradiente_fogo": ["#ff4026", "#ff6a1f", "#ff8c40", "#ffc766", "#fff4d6", "#ffffff"],
        "gradiente_gelo": ["#2f7dff", "#4fa8ff", "#8ce0ff", "#c6f0ff", "#f0fbff", "#ffffff"],
        "gradiente_sombra": ["#3a0f6e", "#6a2bb0", "#9a4dff", "#b866ff", "#f3e6ff", "#ffffff"],
        "gradiente_natureza": ["#1f6b3a", "#3fbf6a", "#8fe070", "#ccff80", "#f4ffe0", "#ffffff"],
    }
    x = np.linspace(0, 1, 256)
    for nome, cs in rampas.items():
        pts = np.linspace(0, 1, len(cs))
        cols = np.stack([hexc(c) for c in cs])
        rgb = np.stack([np.interp(x, pts, cols[:, k]) for k in range(3)], -1)
        a = np.clip(x / 0.33, 0, 1)
        row = np.dstack([rgb[None] * 255, a[None, :, None] * 255])[0]
        img = np.repeat(row[None], 16, 0).round().astype(np.uint8)
        Image.fromarray(img, "RGBA").save(os.path.join(d, nome + ".png"))
    # máscaras em tons de cinza (L)
    yy, xx = np.mgrid[0:256, 0:256].astype(np.float32) + 0.5
    rr = np.sqrt((xx - 128) ** 2 + (yy - 128) ** 2) / 128
    anel = np.exp(-((rr - 0.78) / 0.09) ** 2) * (rr < 0.98)
    anel *= cl((0.98 - rr) / 0.04)
    Image.fromarray((anel * 255).round().astype(np.uint8), "L").save(os.path.join(d, "mascara_anel_256.png"))
    yy, xx = np.mgrid[0:128, 0:128].astype(np.float32) + 0.5
    rr = np.sqrt((xx - 64) ** 2 + (yy - 64) ** 2) / 64
    br = cl(1 - rr) ** 2.2
    Image.fromarray((br * 255).round().astype(np.uint8), "L").save(os.path.join(d, "mascara_brilho_128.png"))
    yy, xx = np.mgrid[0:64, 0:256].astype(np.float32) + 0.5
    u = xx / 256
    meia = 0.08 + 0.38 * u ** 0.7                      # faixa engrossa da cauda (esq.) para a ponta (dir.)
    dy = np.abs(yy - 32) / 32
    fx = cl(1 - dy / meia) ** 1.5 * cl(u / 0.15) * cl((1 - u) / 0.04)
    Image.fromarray((fx * 255).round().astype(np.uint8), "L").save(os.path.join(d, "mascara_faixa_256x64.png"))
    print("ok texturas em", os.path.relpath(d, raiz))


def main():
    if len(sys.argv) < 2:
        print(__doc__)
        sys.exit(1)
    raiz = os.path.abspath(sys.argv[1])
    so = set(sys.argv[2:]) or None
    gera_skills(raiz, so)
    if not so:
        gera_proprios(raiz)
        gera_texturas(raiz)


if __name__ == "__main__":
    main()
