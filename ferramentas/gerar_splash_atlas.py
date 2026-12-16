# Gera assets/atlas/splash_rework.jpg a partir da arte aprovada do Atlas
# (assets/atlas/arte/atlas_splash_selecao_hub.png, pedra cinza, toga azul).
# A splash antiga misturando biomas (musgo e arenito) foi removida em
# 15/12/2026: ela aparecia na selecao, no hub, no versus e no pos-partida
# brigando com a arte aprovada das outras telas. Para trocar a arte, troque
# o PNG de origem e rode: python ferramentas/gerar_splash_atlas.py
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

RAIZ = Path(__file__).resolve().parent.parent
ORIGEM = RAIZ / "assets/atlas/arte/atlas_splash_selecao_hub.png"
DESTINO = RAIZ / "assets/atlas/splash_rework.jpg"
W, H = 900, 1080  # mesmo canvas das splash_rework dos outros herois

bg = Image.new("RGB", (W, H), (8, 14, 38))
px = bg.load()
for y in range(H):
    for x in range(W):
        d = math.hypot((x - W / 2) / W, (y - H * 0.42) / H)
        glow = max(0.0, 1 - d * 1.9) ** 2
        px[x, y] = (int(8 + 26 * glow), int(14 + 34 * glow), int(38 + 62 * glow))

random.seed(7)
d = ImageDraw.Draw(bg)
for _ in range(160):  # poeira estelar, tema do firmamento
    x, y = random.uniform(0, W), random.uniform(0, H)
    r = random.uniform(0.6, 2.0)
    d.ellipse([x - r, y - r, x + r, y + r], fill=(150, 190, 255))

hero = Image.open(ORIGEM).convert("RGBA")
hero.thumbnail((860, 1040), Image.LANCZOS)
sombra = Image.new("RGBA", (W, H), (0, 0, 0, 0))
ImageDraw.Draw(sombra).ellipse([W / 2 - 300, H - 95, W / 2 + 300, H - 35], fill=(0, 0, 0, 150))
sombra = sombra.filter(ImageFilter.GaussianBlur(18))
bg.paste(sombra, (0, 0), sombra)
bg.paste(hero, ((W - hero.width) // 2, H - hero.height - 18), hero)
bg.save(DESTINO, quality=90)
print("gerado", DESTINO, bg.size)
