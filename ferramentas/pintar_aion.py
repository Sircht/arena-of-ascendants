#!/usr/bin/env python3
# Pintura handpainted do Aion em 2048, dentro das ilhas organicas do UV
# de verdade (ferramentas/uv_aion.py): rosto, cabelo em mechas, barba,
# casaco frente, capa e costas, tunica, mangas, calca, botas, luvas,
# gola, relogio e espada, cada ilha com a forma da peca. Nada de grade
# de quadrados por categoria. Edite o PNG a mao e rode o gerador de novo.
# Uso: python3 ferramentas/pintar_aion.py [saida.png]
import math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image, ImageDraw, ImageFilter
from uv_aion import ILHAS, ILHA, TAM

SAIDA = sys.argv[1] if len(sys.argv) > 1 else "assets/aion/3d/pintura_aion.png"
random.seed(16)
img = Image.new("RGB", (TAM, TAM), (18, 16, 26))
def hx(s): return tuple(int(s[i:i+2], 16) for i in (0, 2, 4))

class Ilha:
    """Desenha so dentro da silhueta da ilha, com mascara de recorte."""
    def __init__(self, nome):
        _, self.x, self.y, self.larg, self.alt, forma, _ = ILHA[nome]
        self.nome = nome
        self.camada = Image.new("RGBA", (self.larg, self.alt), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.camada, "RGBA")
        self.mascara = Image.new("L", (self.larg, self.alt), 0)
        ImageDraw.Draw(self.mascara).polygon(
            [(u * self.larg, v * self.alt) for u, v in forma], fill=255)
        self.mascara = self.mascara.filter(ImageFilter.GaussianBlur(1.2))
    def fundo(self, cor, cor2=None):
        cor2 = cor2 or cor
        for i in range(self.alt):
            f = i / max(1, self.alt - 1)
            c = tuple(int(cor[k] * (1 - f) + cor2[k] * f) for k in range(3))
            self.d.line([(0, i), (self.larg, i)], fill=c + (255,))
    def pincelada(self, pts, cor, largura=3, alfa=90):
        self.d.line([(u * self.larg, v * self.alt) for u, v in pts],
                    fill=cor + (alfa,), width=largura, joint="curve")
    def fios(self, cores, n=120, ondulacao=0.03, largura=(2, 5)):
        for _ in range(n):
            base, fase = random.uniform(0, 1), random.uniform(0, 6.28)
            pts = [(base + math.sin(fase + t * 5.2) * ondulacao * (0.4 + t), t)
                   for t in (k / 8 for k in range(9))]
            self.pincelada(pts, random.choice(cores),
                           random.randint(*largura), random.randint(55, 135))
    def dobras(self, sombra, luz, n=7):
        for i in range(n):
            u = (i + 0.5) / n + random.uniform(-0.02, 0.02)
            pts = [(u + math.sin(k * 1.7 + i) * 0.018, k / 8) for k in range(9)]
            self.pincelada(pts, sombra, random.randint(14, 30), 52)
            self.pincelada([(p[0] + 0.035, p[1]) for p in pts], luz,
                           random.randint(5, 11), 58)
    def costura(self, u, cor, v0=0.04, v1=0.96):
        v = v0
        while v < v1:
            self.pincelada([(u, v), (u, v + 0.028)], cor, 4, 200)
            v += 0.055
    def faixa(self, v0, v1, cor, alfa=255):
        self.d.rectangle([0, v0 * self.alt, self.larg, v1 * self.alt],
                         fill=cor + (alfa,))
    def elipse(self, cu, cv, ru, rv, cor, alfa=255, contorno=None, largura=3):
        caixa = [(cu - ru) * self.larg, (cv - rv) * self.alt,
                 (cu + ru) * self.larg, (cv + rv) * self.alt]
        self.d.ellipse(caixa, fill=cor + (alfa,) if cor else None,
                       outline=contorno, width=largura)
    def colar(self):
        img.paste(self.camada, (self.x, self.y), self.mascara)

ilhas = {}
def ilha(nome):
    if nome not in ilhas:
        ilhas[nome] = Ilha(nome)
    return ilhas[nome]

# Rosto: projecao u=(x+0.14)/0.28, v=(1.68-y)/0.36. Olhos x +-0.055
# (u 0.304 e 0.696), y 1.50 (v 0.50). Sobrancelhas y 1.555 (v 0.347).
r = ilha("rosto"); r.fundo(hx("f0c096"), hx("d99a6c"))
for cu, cv, ru, cor, a in ((0.24,0.60,0.17,hx("c47a4e"),70),(0.76,0.60,0.17,hx("c47a4e"),70),
                           (0.28,0.55,0.12,hx("ffd9ae"),80),(0.72,0.55,0.12,hx("ffd9ae"),80),
                           (0.50,0.78,0.14,hx("b96f45"),55)):
    r.elipse(cu, cv, ru, ru * 0.62, cor, a)
r.pincelada([(0.50,0.38),(0.495,0.52),(0.50,0.63)], hx("ffe0b8"), 18, 150)
r.pincelada([(0.44,0.42),(0.435,0.58),(0.46,0.66)], hx("a8643c"), 10, 110)
r.pincelada([(0.56,0.42),(0.565,0.58),(0.54,0.66)], hx("a8643c"), 10, 110)
r.elipse(0.50, 0.67, 0.08, 0.045, hx("c47a4e"), 110)
for cu in (0.465, 0.535):
    r.elipse(cu, 0.675, 0.022, 0.018, hx("6e3d24"), 190)
r.pincelada([(0.41,0.81),(0.50,0.835),(0.59,0.81)], hx("7a4630"), 8, 170)
r.pincelada([(0.44,0.855),(0.50,0.87),(0.56,0.855)], hx("d98d63"), 6, 120)

def olho(cu, iris):
    cv = 0.50
    r.elipse(cu, cv, 0.125, 0.085, hx("b5764a"), 120)
    r.elipse(cu, cv, 0.108, 0.068, hx("8a5636"), 105)
    pts = [(cu-0.10,cv),(cu-0.05,cv-0.055),(cu+0.02,cv-0.062),
           (cu+0.10,cv-0.008),(cu+0.05,cv+0.048),(cu-0.035,cv+0.055)]
    r.d.polygon([(u*r.larg, v*r.alt) for u, v in pts], fill=hx("fff6e8")+(255,))
    r.elipse(cu, cv, 0.048, 0.055, iris, 255, contorno=hx("2a1c12"), largura=4)
    for a in range(0, 360, 30):
        r.pincelada([(cu+0.018*math.cos(math.radians(a)), cv+0.022*math.sin(math.radians(a))),
                     (cu+0.044*math.cos(math.radians(a)), cv+0.052*math.sin(math.radians(a)))],
                    hx("fff0c8"), 3, 90)
    r.elipse(cu, cv, 0.019, 0.024, hx("14100e"), 255)
    r.elipse(cu+0.022, cv-0.028, 0.013, 0.013, hx("ffffff"), 255)
    r.elipse(cu-0.030, cv+0.034, 0.011, 0.011, hx("ffffff"), 170)
    r.d.arc([(cu-0.11)*r.larg,(cv-0.082)*r.alt,(cu+0.11)*r.larg,(cv+0.070)*r.alt],
            180, 355, fill=hx("2e1c12"), width=9)
    r.d.arc([(cu-0.10)*r.larg,(cv-0.115)*r.alt,(cu+0.10)*r.larg,(cv+0.02)*r.alt],
            195, 345, fill=hx("a8643c"), width=5)
olho(0.304, hx("b06a1e")); olho(0.696, hx("1e9db8"))
r.elipse(0.696, 0.50, 0.070, 0.078, None, 0, contorno=hx("e8a81f"), largura=5)
for a in range(0, 360, 45):
    r.elipse(0.696+0.082*math.cos(math.radians(a)),
             0.50+0.090*math.sin(math.radians(a)), 0.011, 0.011, hx("ffd76a"), 255)
def sobrancelha(cu, lado):
    for k in range(30):
        t = k / 29
        pu = cu + lado * (t * 0.21 - 0.03)
        pv = 0.347 - math.sin(t * math.pi * 0.82) * 0.045 + t * 0.028 \
            + random.uniform(-0.006, 0.006)
        comp = random.uniform(0.045, 0.09)
        r.pincelada([(pu, pv), (pu + lado * comp * 0.55, pv - comp * 0.28)],
                    random.choice([hx("2e1c12"), hx("4a2c18"), hx("5d3a20")]),
                    random.randint(5, 9), random.randint(150, 235))
sobrancelha(0.32, -1); sobrancelha(0.68, 1)

c = ilha("cabelo"); c.fundo(hx("4a2c18"), hx("241408"))
c.fios([hx("6b4426"),hx("7d5230"),hx("2e1a0e"),hx("8a6238"),hx("1c0f08")], 220, 0.035, (3, 8))
c.fios([hx("a87948")], 45, 0.025, (2, 4))
for i in range(16):
    u = random.uniform(0, 1)
    c.pincelada([(u+math.sin(k*1.4+i)*0.03, k/8) for k in range(9)],
                hx("120a05"), random.randint(6, 11), 150)
m = ilha("mecha"); m.fundo(hx("f7f2e6"), hx("c9c2b2"))
m.fios([hx("ffffff"),hx("ddd6c6"),hx("b8b2a2"),hx("efe8d8")], 130, 0.05, (3, 7))
m.fios([hx("8f8a7c")], 28, 0.04, (2, 4))
b = ilha("barba"); b.fundo(hx("54382a"), hx("2c1c14"))
b.fios([hx("6e4c34"),hx("3a2418"),hx("8a7a68"),hx("a99a86"),hx("241610")], 230, 0.035, (3, 7))
b.pincelada([(0.30,0.10),(0.50,0.16),(0.70,0.10)], hx("2c1c14"), 16, 160)

f = ilha("casaco_frente"); f.fundo(hx("2c3778"), hx("171d42"))
f.dobras(hx("0e1230"), hx("4a5aa8"), 8)
f.fios([hx("35428a"),hx("202a5e"),hx("46549c")], 60, 0.04, (3, 8))
for lado in (-1, 1):
    f.pincelada([(0.5+lado*0.10,0.04),(0.5+lado*0.30,0.20),(0.5+lado*0.16,0.55)],
                hx("e8a81f"), 12, 220)
    f.pincelada([(0.5+lado*0.07,0.10),(0.5+lado*0.22,0.24),(0.5+lado*0.11,0.55)],
                hx("171d42"), 10, 200)
f.pincelada([(0.50,0.16),(0.50,0.92)], hx("0e1230"), 8, 190)
for v in (0.34, 0.50, 0.66, 0.82):
    f.elipse(0.50, v, 0.028, 0.020, hx("ffd76a"), 255, contorno=hx("8a520a"), largura=3)
f.costura(0.07, hx("e8a81f")); f.costura(0.93, hx("e8a81f"))
f.faixa(0.94, 1.0, hx("e8a81f"), 235)

cp = ilha("capa_costas"); cp.fundo(hx("27316f"), hx("121838"))
cp.dobras(hx("0a0e28"), hx("46549c"), 9)
cp.fios([hx("35428a"),hx("1b2148"),hx("5d6fc0")], 70, 0.04, (3, 8))
cx, cy = 0.50, 0.20
for i in range(16):
    a = 2 * math.pi * i / 16
    rr = 0.13 if i % 2 == 0 else 0.055
    cp.pincelada([(cx, cy), (cx + rr * math.cos(a), cy + rr * 0.75 * math.sin(a))],
                 hx("ffd76a"), 9, 230)
cp.elipse(cx, cy, 0.045, 0.036, hx("5fe3f5"), 255)
cp.faixa(0.93, 1.0, hx("e8a81f"), 240)
cp.costura(0.06, hx("e8a81f")); cp.costura(0.94, hx("e8a81f"))

t = ilha("tunica"); t.fundo(hx("f6e3c0"), hx("d9bd8e"))
t.dobras(hx("b08c58"), hx("fff3d8"), 5)
t.fios([hx("ecd2a4"),hx("c8a878")], 45, 0.06, (3, 7))
t.costura(0.14, hx("c47f16")); t.costura(0.86, hx("c47f16"))
t.faixa(0.92, 1.0, hx("e8a81f"), 240)

for nome in ("manga_l", "manga_r"):
    mg = ilha(nome); mg.fundo(hx("2c3778"), hx("171d42"))
    mg.dobras(hx("0e1230"), hx("4a5aa8"), 6)
    mg.faixa(0.62, 0.72, hx("e8a81f"), 245)
    mg.faixa(0.92, 1.0, hx("e8a81f"), 245)
    mg.costura(0.10, hx("5d6fc0"))
for nome in ("calca_l", "calca_r"):
    cl = ilha(nome); cl.fundo(hx("443266"), hx("241838"))
    cl.dobras(hx("160e28"), hx("5d4a86"), 6)
    cl.elipse(0.50, 0.62, 0.30, 0.13, hx("5d4a86"), 90)
    cl.costura(0.12, hx("8a7ab8"))
for nome in ("bota_l", "bota_r"):
    bt = ilha(nome); bt.fundo(hx("2c2438"), hx("14101c"))
    bt.dobras(hx("0c0a12"), hx("5d5478"), 5)
    bt.faixa(0.30, 0.40, hx("e8a81f"), 245)
    bt.faixa(0.82, 0.92, hx("e8a81f"), 235)
    bt.faixa(0.96, 1.0, hx("0c0a12"), 255)
    bt.costura(0.16, hx("c9a24a"))
lv = ilha("luva"); lv.fundo(hx("3d3654"), hx("17141f"))
lv.dobras(hx("0c0a12"), hx("5d5478"), 4)
for u in (0.30, 0.50, 0.70):
    lv.pincelada([(u, 0.55), (u, 0.98)], hx("0c0a12"), 6, 200)
lv.faixa(0.06, 0.16, hx("e8a81f"), 245)
lv.costura(0.16, hx("c9a24a"))
g = ilha("gola"); g.fundo(hx("f2b62e"), hx("b87412"))
g.fios([hx("ffd76a"),hx("d98f18"),hx("fff0b0"),hx("9c5c0c")], 90, 0.02, (3, 7))
for v in (0.25, 0.50, 0.75):
    g.pincelada([(0, v), (1, v + 0.06)], hx("8a520a"), 5, 120)
    g.pincelada([(0, v + 0.05), (1, v + 0.11)], hx("ffe9a8"), 4, 140)

rl = ilha("relogio"); rl.fundo(hx("fff0c4"), hx("e0bd78"))
rl.elipse(0.50, 0.50, 0.46, 0.46, hx("ffeec0"), 255,
          contorno=hx("b87412"), largura=14)
for i in range(60):
    a = 2 * math.pi * i / 60; grande = i % 5 == 0
    r1 = 0.36 if grande else 0.40
    rl.pincelada([(0.5+r1*math.cos(a), 0.5+r1*math.sin(a)),
                  (0.5+0.435*math.cos(a), 0.5+0.435*math.sin(a))],
                 hx("7a4c0c"), 9 if grande else 3, 255)
rl.pincelada([(0.50,0.50),(0.50,0.24)], hx("2c2438"), 13, 255)
rl.pincelada([(0.50,0.50),(0.66,0.56)], hx("2c2438"), 11, 255)
rl.elipse(0.50, 0.50, 0.035, 0.035, hx("5fe3f5"), 255)
rl.d.polygon([(0.18*rl.larg,0.84*rl.alt),(0.56*rl.larg,0.10*rl.alt),
              (0.74*rl.larg,0.10*rl.alt),(0.40*rl.larg,0.84*rl.alt)],
             fill=(255,255,255,52))

es = ilha("espada"); es.fundo(hx("8a520a"), hx("5d3a08"))
es.d.rectangle([0, 0.30*es.alt, 0.20*es.larg, 0.70*es.alt], fill=hx("4a2f1d")+(255,))
for u in (0.03, 0.07, 0.11, 0.15, 0.19):
    es.pincelada([(u, 0.28), (u, 0.72)], hx("e8a81f"), 6, 255)
es.elipse(0.255, 0.50, 0.035, 0.46, hx("f2b62e"), 255,
          contorno=hx("8a520a"), largura=5)
for i in range(8):
    a = 2 * math.pi * i / 8
    es.elipse(0.255+0.038*math.cos(a), 0.50+0.48*math.sin(a),
              0.012, 0.10, hx("ffd76a"), 255)
es.d.polygon([(0.30*es.larg,0.34*es.alt),(0.97*es.larg,0.46*es.alt),
              (1.0*es.larg,0.50*es.alt),(0.97*es.larg,0.54*es.alt),
              (0.30*es.larg,0.66*es.alt)], fill=hx("f2b62e")+(255,))
es.pincelada([(0.31,0.50),(0.96,0.50)], hx("9c5c0c"), 5, 220)
es.pincelada([(0.30,0.35),(0.97,0.465)], hx("fff3c0"), 4, 255)
es.pincelada([(0.30,0.65),(0.97,0.535)], hx("fff3c0"), 4, 255)
es.elipse(0.255, 0.50, 0.014, 0.16, hx("5fe3f5"), 255)

for nome in ilhas:
    ilhas[nome].colar()
suave = img.filter(ImageFilter.GaussianBlur(0.9))
img = Image.blend(img, suave, 0.30)
img.save(SAIDA)
print(f"PINTURA UV ORGANICA OK {SAIDA} {img.size[0]}x{img.size[1]} ilhas={len(ILHAS)}")
