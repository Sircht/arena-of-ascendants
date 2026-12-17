#!/usr/bin/env python3
"""Gera textura editavel da rachadura e prova visual local (print + GIF).
Render de simulacao da geometria e dos tempos, nao e captura do Godot."""
import math, random
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

BASE = Path(__file__).resolve().parent
random.seed(17012)

def jagged(draw, x, y, ang, length, width, color, depth=0):
    pts = [(x, y)]
    steps = max(4, int(length / 26))
    a = ang
    cx, cy = x, y
    for i in range(steps):
        a += random.uniform(-0.28, 0.28)
        seg = length / steps * random.uniform(0.75, 1.25)
        cx += math.cos(a) * seg; cy += math.sin(a) * seg
        pts.append((cx, cy))
        if depth < 2 and i > 1 and random.random() < 0.25:
            jagged(draw, cx, cy, a + random.choice([-1, 1]) * random.uniform(0.5, 1.0),
                   length * random.uniform(0.22, 0.4), max(2, width * 0.55), color, depth + 1)
    for i in range(len(pts) - 1):
        w = max(1.5, width * (1 - i / len(pts) * 0.75))
        draw.line([pts[i], pts[i + 1]], fill=color, width=int(w))
    return pts

def textura():
    S = 1024; c = S / 2
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # crater irregular no centro, onde o pilar nasce
    for r, col in [(150, (52, 44, 38, 235)), (118, (38, 32, 28, 245)), (84, (24, 20, 18, 255))]:
        pts = []
        for i in range(18):
            a = i / 18 * math.tau; rr = r * random.uniform(0.78, 1.18)
            pts.append((c + math.cos(a) * rr, c + math.sin(a) * rr))
        d.polygon(pts, fill=col)
    branches = []
    for i in range(13):
        ang = i / 13 * math.tau + random.uniform(-0.18, 0.18)
        length = random.uniform(300, 470)
        # borda clara da placa levantada, deslocada
        jagged(d, c + 5, c + 7, ang, length, 30, (168, 152, 132, 150))
        branches.append((ang, length))
    for ang, length in branches:
        jagged(d, c, c, ang, length, 24, (30, 25, 22, 255))
    for ang, length in branches[::2]:  # veio ciano fino dentro da fissura
        jagged(d, c, c, ang, length * 0.72, 4, (25, 190, 255, 230))
    # lascas soltas
    for _ in range(70):
        a = random.uniform(0, math.tau); r = random.uniform(120, 470)
        x, y = c + math.cos(a) * r, c + math.sin(a) * r; s = random.uniform(4, 15)
        d.polygon([(x, y), (x + s, y + s * 0.4), (x + s * 0.3, y + s)],
                  fill=(96, 86, 76, random.randint(140, 230)))
    img = img.filter(ImageFilter.GaussianBlur(0.6))
    out = BASE / "pacote/assets/atlas/chao_rachado_atlas.png"
    out.parent.mkdir(parents=True, exist_ok=True)
    img.save(out)
    return img

TEX = textura()

def fundo(w=960, h=720):
    img = Image.new("RGB", (w, h))
    d = ImageDraw.Draw(img)
    for y in range(h):
        t = y / h
        d.line([(0, y), (w, y)], fill=(int(38 + 30 * t), int(30 + 22 * t), int(66 + 26 * t)))
    # chao em perspectiva, lajes de pedra quente
    d.polygon([(0, 430), (w, 430), (w, h), (0, h)], fill=(112, 98, 84))
    for i in range(9):
        y = 430 + (i / 8) ** 1.6 * 290
        d.line([(0, y), (w, y)], fill=(84, 72, 60), width=3)
    for i in range(-6, 13):
        d.line([(w / 2 + i * 70, 430), (w / 2 + i * 190, h)], fill=(88, 76, 64), width=3)
    return img

def pilar(altura=235, largura=132):
    img = Image.new("RGBA", (220, 420), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cx = 110; base = 410
    camadas = [(1.0, 0.34, (118, 116, 118)), (0.88, 0.33, (132, 130, 132)), (0.74, 0.33, (146, 144, 146))]
    y = base
    for k, (wf, hf, col) in enumerate(camadas):
        hh = altura * hf; ww = largura * wf; off = [-6, 7, -3][k]
        pts = [(cx - ww/2 + off, y), (cx - ww/2 + 12 + off, y - hh), (cx + ww/2 - 16 + off, y - hh - 14),
               (cx + ww/2 + off, y - 18)]
        d.polygon(pts, fill=col + (255,), outline=(70, 68, 72, 255))
        d.polygon([(cx + off, y), (cx + 4 + off, y - hh), (cx + ww/2 - 16 + off, y - hh - 14),
                   (cx + ww/2 + off, y - 18)], fill=tuple(max(0, c - 26) for c in col) + (255,))
        # fissura com veio ciano
        fx = cx + off - ww * 0.18
        pts2 = [(fx, y - 6), (fx + 9, y - hh * 0.3), (fx - 3, y - hh * 0.55), (fx + 7, y - hh * 0.82)]
        d.line(pts2, fill=(52, 50, 54, 255), width=6)
        d.line(pts2, fill=(60, 205, 240, 255), width=2)
        y -= hh
    # lascas baixas
    for dx, s in [(-72, 42), (58, 36), (-40, 28)]:
        d.polygon([(cx + dx, base), (cx + dx + s * 0.5, base - s), (cx + dx + s, base)],
                  fill=(104, 102, 104, 255), outline=(66, 64, 68, 255))
    return img

PILAR = pilar()

def quadro(t):
    """t em segundos, ciclo 3.4s: surge, firme, some com fade."""
    img = fundo().convert("RGBA")
    centros = [(245, 590), (410, 612), (575, 612), (735, 590)]
    ordem = [1, 2, 0, 3]
    for pos, idx in enumerate(ordem):
        cx, cy = centros[idx]
        inicio = 0.15 + pos * 0.14
        surgir = min(1.0, max(0.0, (t - inicio) / 0.38))
        surgir = surgir * surgir * (3 - 2 * surgir)
        fade = 1.0
        if t > 2.55:
            fade = max(0.0, 1 - (t - 2.55) / 0.7)
            fade = fade * fade * (3 - 2 * fade)
        if surgir <= 0:
            continue
        deform = surgir * fade
        # marca rachada deformada: textura achatada no chao, placas levantam
        raio = int(185 * (0.55 + 0.45 * surgir) * (1 + 0.06 * math.sin(surgir * math.pi)))
        marca = TEX.resize((raio * 2, int(raio * 0.92)))
        # deformacao visual: fatias verticais sobem perto do centro
        deformada = Image.new("RGBA", marca.size, (0, 0, 0, 0))
        for x in range(marca.width):
            lift = int(16 * deform * math.exp(-((x - raio) / (raio * 0.55)) ** 2))
            fatia = marca.crop((x, 0, x + 1, marca.height))
            deformada.paste(fatia, (x, -lift), fatia)
        alpha = deformada.split()[3].point(lambda a: int(a * fade * 0.97))
        deformada.putalpha(alpha)
        img.alpha_composite(deformada, (cx - raio, cy - int(raio * 0.46)))
        # pilar subindo do chao, some afundando com fade
        sobe = surgir * (0.35 + 0.65 * fade)
        p = PILAR.copy()
        a = p.split()[3].point(lambda v: int(v * min(1.0, fade * 1.15)))
        p.putalpha(a)
        corte = int(410 * (1 - sobe)) + 10
        visivel = p.crop((0, corte, 220, 420))
        img.alpha_composite(visivel, (cx - 110, cy - visivel.height + 12))
        frente = deformada.crop((0, deformada.height // 2, deformada.width, deformada.height))
        img.alpha_composite(frente, (cx - raio, cy - int(raio * 0.46) + deformada.height // 2))
        # poeira no surgir
        if 0 < surgir < 1:
            d = ImageDraw.Draw(img)
            for i in range(14):
                ang = i / 14 * math.tau + pos
                r = 60 + 70 * surgir
                x, y = cx + math.cos(ang) * r, cy + math.sin(ang) * r * 0.32 - 18 * surgir
                d.ellipse([x - 3, y - 2, x + 3, y + 2], fill=(190, 170, 145, int(150 * (1 - surgir))))
    return img.convert("RGB")

frames = [quadro(i / 40 * 3.4) for i in range(40)]
frames[0].save(BASE / "gif-parede-chao-rachado.gif", save_all=True,
               append_images=frames[1:], duration=85, loop=0)
# print em tres tempos
paineis = [quadro(0.55), quadro(1.7), quadro(3.0)]
print_img = Image.new("RGB", (960, 1080), (24, 20, 38))
for i, p in enumerate(paineis):
    print_img.paste(p.crop((0, 300, 960, 660)), (0, i * 360))
d = ImageDraw.Draw(print_img)
for i, rotulo in enumerate(["SURGE, chao racha e deforma", "FIRME, pilares de pedra", "SOME, fade e chao relaxa"]):
    d.rectangle([18, i * 360 + 14, 430, i * 360 + 48], fill=(20, 16, 34))
    d.text((30, i * 360 + 23), rotulo, fill=(255, 226, 160))
print_img.save(BASE / "print-parede-chao-rachado.jpg", quality=90)
print("ok", BASE)
