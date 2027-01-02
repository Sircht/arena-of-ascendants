"""Desenhos 2D do Mori (assets/vfx/mori/): corte largo da pá, pétalas soltas e a tampa de caixão que segura o golpe.
Para a skin Grand Circus: corte_circo, estrelas e alvo, nos mesmos lugares.
O cinza é o TOM (escuro = contorno, médio = cor do herói, claro = núcleo) e o jogo pinta com a paleta
(docs/EFEITOS_SKILL.md, "desenho"). Tira 4 x 2 = 8 quadros. Uso: python ferramentas/mori/pecas_2d.py"""
import sys
from pathlib import Path
import numpy as np
RAIZ = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(RAIZ / "ferramentas/valeron"))
import pecas_2d as base                                      # mesmas contas de traço do Valeron
from pecas_2d import tons, por_cima, linha, poligono, salvar


def petala(cx, cy, tam, ang, abre=1.0):
    """pétala de lírio: gota com ponta, `abre` 0..1 é ela girando de lado"""
    ca, sa = np.cos(ang), np.sin(ang)
    x, y = (base.X - cx) * ca + (base.Y - cy) * sa, -(base.X - cx) * sa + (base.Y - cy) * ca
    u = np.clip(x / tam * .5 + .5, 0, 1)
    larg = tam * .46 * max(.16, abs(abre)) * np.sin(np.pi * u ** .72) ** .85
    d = np.minimum(larg - np.abs(y), tam - np.abs(x))
    return np.where((x < -tam) | (x > tam), -1, d)


def estrela(cx, cy, tam, ang, abre=1.0):
    """estrela de quatro pontas, no lugar da pétala na skin Grand Circus"""
    ca, sa = np.cos(ang), np.sin(ang)
    x, y = ((base.X - cx) * ca + (base.Y - cy) * sa) / max(.45, abs(abre)), -(base.X - cx) * sa + (base.Y - cy) * ca
    return (1 - (np.sqrt(np.abs(x) / tam / 1.5) + np.sqrt(np.abs(y) / tam / 1.5))) * tam * .5


def corte(t, solta=petala):
    """varrida da pá: arco grosso e calmo, com a lâmina larga na cabeça e pétalas ficando para trás"""
    cab = -1.15 + 2.30 * min(1, (t + .16) / .56) ** .85
    ini = -1.15 + 2.20 * max(0, (t - .24) / .76)
    p = np.clip((base.A - ini) / max(cab - ini, .05), 0, 1)
    larg = .40 * p ** .75 * np.clip((1 - p) / .10, 0, 1) ** .5 * (1 - .75 * t)
    d = np.minimum(.90 - base.R, base.R - (.90 - larg))
    d = np.where((base.A < ini) | (base.A > cab) | (larg < .006), -1, d)
    img = tons(d * .9, .018, .085)
    rng = np.random.default_rng(3)
    q = np.full(base.X.shape, -1, np.float32)
    for i in range(6):
        a = -.95 + i * .36 + rng.uniform(-.08, .08)
        if a > cab - .1:
            continue
        k = np.clip((cab - a) / 2.2 + t * .3, 0, 1)
        r = rng.uniform(.62, .84) - .12 * k
        q = np.maximum(q, solta(np.cos(a) * r, np.sin(a) * r + .10 * k, .115 * (1 - t) ** .35, a * 2 + t * 5 + i, np.cos(t * 7 + i)))
    return por_cima(img, tons(q, .012, .026, .008))


def petalas(t, solta=petala):
    """pétalas que se soltam para fora e caem girando"""
    rng = np.random.default_rng(9)
    d = np.full(base.X.shape, -1, np.float32)
    ab = 1 - (1 - t) ** 2.2
    for i in range(9):
        a = i * 2 * np.pi / 9 + rng.uniform(-.25, .25)
        r = .10 + rng.uniform(.50, .78) * ab
        tam = rng.uniform(.10, .16) * (1 - max(0, (t - .45) / .55)) ** .7
        d = np.maximum(d, solta(np.cos(a) * r, np.sin(a) * r * .9 + .16 * t * t, tam, a + t * rng.uniform(1.5, 3.5), np.cos(t * 6 + i * 1.7)))
    return tons(d, .012, .030, .008)


def tampa(t):
    """tampa de caixão de pé, de frente: acende inteira no baque e se abre em linhas"""
    esc = 1.16 - .22 * np.exp(-t * 10) * np.cos(t * 24) + .10 * t
    C = [(-.30, -.86), (.30, -.86), (.52, -.40), (.36, .84), (-.36, .84), (-.52, -.40)]
    X0, Y0 = base.X, base.Y
    base.X, base.Y = X0 * esc, Y0 * esc
    fora = poligono(C)
    some = np.clip((t - .15) / .6, 0, 1)
    anel = np.minimum(fora, (.11 - .075 * some) - fora)
    img = tons(anel, .014, .040, .010)
    dentro = tons(fora - .13, -.5, 9, .010)                    # miolo chapado, que apaga primeiro
    dentro[..., 1] *= .34 * (1 - np.clip(t / .5, 0, 1))
    img = por_cima(dentro, img)
    flor = np.full(base.X.shape, -1, np.float32)
    for k in range(6):
        a = np.pi / 3 * k + .5
        flor = np.maximum(flor, petala(np.cos(a) * .15, -.08 + np.sin(a) * .15, .15 * (1 - .4 * some), a, 1))
    img = por_cima(img, tons(flor, .012, .024, .008))
    img[..., 1] *= (1 - np.clip((t - .62) / .38, 0, 1))
    base.X, base.Y = X0, Y0
    return img


def alvo(t):
    """escudo de alvo de frente: acende inteiro no baque e se abre em aros"""
    R = np.hypot(base.X, base.Y) * (1.16 - .22 * np.exp(-t * 10) * np.cos(t * 24) + .10 * t)
    some = np.clip((t - .15) / .6, 0, 1)
    img = tons(.84 - R, -.5, 9, .010)
    img[..., 1] *= .30 * (1 - np.clip(t / .5, 0, 1))
    for r, l in ((.84, .10), (.60, .075), (.38, .06)):
        img = por_cima(img, tons(np.minimum(r - R, R - r + l * (1 - .6 * some)), .012, .030, .010))
    a = np.arctan2(base.X, -base.Y)
    ponta = np.abs(((a / (2 * np.pi) * 5) % 1) - .5) * 2
    img = por_cima(img, tons((.10 + .15 * ponta ** 1.3) * (1 - .3 * some) - R, .012, .024, .008))
    img[..., 1] *= (1 - np.clip((t - .62) / .38, 0, 1))
    return img


if __name__ == "__main__":
    base.DEST = RAIZ / "assets/vfx/mori"
    base.DEST.mkdir(parents=True, exist_ok=True)
    for nome, n, f in (("corte", 384, corte), ("petalas", 320, petalas), ("tampa", 256, tampa),
                       ("corte_circo", 384, lambda t: corte(t, estrela)), ("estrelas", 320, lambda t: petalas(t, estrela)), ("alvo", 256, alvo)):
        if len(sys.argv) < 2 or nome in sys.argv[1:]:
            salvar(nome, n, f)
    print("desenhos em", base.DEST)
