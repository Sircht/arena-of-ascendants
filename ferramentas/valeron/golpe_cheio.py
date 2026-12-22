"""Rascunho das peças do Golpe Sísmico (Q do Valeron): formas grandes e cheias, com preto.

Gera em assets/vfx/valeron/, vistas de cima, com o golpe indo para a direita (+X) a partir do centro:
  sismo_golpe.png   tira 4 x 2: nasce inteiro no quadro 1 e some quebrando em lascas, sem transparência
  sismo_mancha.png  1 quadro: chão queimado que fica depois, apagado
  sismo_aviso.png   1 quadro: contorno fino e liso do cone, só para avisar
  contato.png       tira 4 x 1: estrela branca com preto na vítima, some encolhendo

As cores já estão na imagem ("colorido": true na receita). Para trocar as cores, mude as constantes abaixo.
Uso: python3 ferramentas/valeron/golpe_cheio.py
"""
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw

DEST = Path(__file__).resolve().parents[2] / "assets/vfx/valeron"
N, SS = 512, 3
PRETO, VINHO, FOGO, OURO, BRANCO = (22, 10, 16), (150, 24, 30), (246, 84, 18), (255, 196, 64), (255, 250, 232)
MEIO_ARCO = 65.0   # metade do arco do Q em graus (data/balance.json: war > skills > q > arco 130)
# pontas do golpe: ângulo, alcance (1 = raio do dano) e meia largura da base em graus
PONTAS = [(-58, .72, 10), (-41, .97, 17), (-20, .80, 11), (2, .99, 21), (24, .78, 10), (42, .95, 16), (59, .74, 10)]


def polar(ang, r):
    a = np.radians(ang)
    return (float(np.cos(a) * r), float(np.sin(a) * r))


def px(pts):
    return [((x + 1) * N * SS / 2, (y + 1) * N * SS / 2) for x, y in pts]


def nova():
    im = Image.new("RGBA", (N * SS, N * SS), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def leque(d, cor, escala, gordo, vale):
    """leque de pontas numa silhueta só: escala = alcance, gordo = largura, vale = fundo entre as pontas"""
    pts = [(-.07, 0)]
    for ang, alc, meia in PONTAS:
        pts += [polar(ang - meia * gordo, vale), polar(ang - meia * gordo * .38, alc * escala * .72),
                polar(ang, alc * escala), polar(ang + meia * gordo * .30, alc * escala * .66)]
    pts.append(polar(PONTAS[-1][0] + PONTAS[-1][2] * gordo, vale))
    d.polygon(px(pts), fill=cor)


def lasca(d, cor, ang, r, comp, larg, torto=0.0):
    """losango pontudo que aponta para fora"""
    c = np.array(polar(ang, r))
    u = np.array(polar(ang + torto, 1))
    v = np.array([-u[1], u[0]])
    d.polygon(px([c - u * comp * .45, c + v * larg, c + u * comp * .55, c - v * larg]), fill=cor)


def estrela(d, c, raio, cor, n=6, giro=0.0):
    pts = []
    for i in range(n * 2):
        a = giro + i * 180 / n
        r = raio * ((1.0 if i % 4 == 0 else .62) if i % 2 == 0 else .20)
        x, y = polar(a, r)
        pts.append((c[0] + x, c[1] + y))
    d.polygon(px(pts), fill=cor)


def quadro(i):
    im, d = nova()
    rng = np.random.default_rng(11)
    if i < 3:   # inteiro: tamanho máximo desde o primeiro quadro
        leque(d, PRETO, 1.0, 1.0, .60)
        leque(d, FOGO, .90, .80, .50)
        leque(d, OURO, [.66, .56, .40][i], [.62, .52, .40][i], [.34, .28, .20][i])
        if i < 2:   # branco só no ponto de contato
            estrela(d, polar(0, .17), [.34, .24][i], BRANCO, giro=12)
        else:       # começa a rachar
            for a in (-47, -26, -6, 15, 34, 51):
                lasca(d, (0, 0, 0, 0), a, .62, .95, .030)
        return im
    u = (i - 3) / 4                       # 0 a 1 enquanto quebra
    for ang, alc, meia in PONTAS:
        for k, r in enumerate((.36, .62, .84)):
            torto, desvio, var = rng.uniform(-9, 9), rng.uniform(-6, 6), rng.uniform(.75, 1.2)
            if (k == 0 and u > .2) or (k == 1 and u > .6):
                continue                  # o miolo some primeiro
            comp = (.50 - .09 * k) * (1 - .70 * u) * var
            larg = (.052 + .0016 * meia - .014 * k) * (1 - u) ** 1.2 * var + .004
            r2 = min((r + .08 * u) * alc, .97 - comp * .7)
            lasca(d, PRETO, ang + desvio, r2, comp * 1.25, larg * 1.8, torto)
            lasca(d, FOGO if u < .6 else VINHO, ang + desvio, r2, comp, larg, torto)
            if u < .2:
                lasca(d, OURO, ang + desvio, r2 - .02, comp * .55, larg * .45, torto)
    return im


def mancha():
    """queimado no chão: escuro, com poucas rachaduras em brasa"""
    im, d = nova()
    leque(d, PRETO + (120,), .86, .80, .40)
    for ang, alc, _ in PONTAS[1::2]:
        lasca(d, PRETO + (190,), ang, alc * .38, alc * .56, .018)
        lasca(d, VINHO + (220,), ang, alc * .33, alc * .34, .007)
    return im


def aviso():
    im, d = nova()
    borda = [polar(a, .985) for a in np.linspace(-MEIO_ARCO, MEIO_ARCO, 60)]
    d.polygon(px([(0, 0)] + borda), fill=PRETO + (46,))
    d.line(px([(0, 0)] + borda + [(0, 0)]), fill=OURO + (235,), width=int(3.4 * SS), joint="curve")
    return im


def contato(i):
    im, d = nova()
    k = (1.0, .92, .62, .30)[i]
    estrela(d, (0, 0), .97 * k, PRETO, 7, 9)
    estrela(d, (0, 0), .74 * k, FOGO, 7, 9)
    if i < 3:
        estrela(d, (0, 0), (.62, .46, .22)[i], BRANCO, 5, 24)
    return im


def reduz(im):
    """reduz com a cor já multiplicada pelo alfa, para a borda não ganhar halo escuro"""
    a = np.asarray(im, np.float32) / 255
    a[..., :3] *= a[..., 3:]
    a = a.reshape(N, SS, N, SS, 4).mean((1, 3))
    a[..., :3] /= np.maximum(a[..., 3:], 1e-4)
    return Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8))


if __name__ == "__main__":
    folha = Image.new("RGBA", (N * 4, N * 2))
    for i in range(8):
        folha.paste(reduz(quadro(i)), (i % 4 * N, i // 4 * N))
    folha.save(DEST / "sismo_golpe.png")
    tira = Image.new("RGBA", (N * 2, N // 2))
    for i in range(4):
        tira.paste(reduz(contato(i)).resize((N // 2, N // 2), Image.LANCZOS), (i * N // 2, 0))
    tira.save(DEST / "contato.png")
    reduz(mancha()).save(DEST / "sismo_mancha.png")
    reduz(aviso()).save(DEST / "sismo_aviso.png")
