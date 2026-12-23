# Adornos de nome Beta e Primeira Luz no mesmo estilo das molduras. uso: adornos.py nome largura_px amostras pasta
import sys
import os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pecas
from pecas import *
W = 5.818   # largura; altura 1
def faixa(fundo, fio, x0=.55, ponta=True):
    X = lambda x: x-W/2
    def cont(g):  # contorno com ponta de seta à direita
        return [(X(x0), -.33+g), (X(W-.42-g*.5), -.33+g), (X(W-.09-g*1.5), 0), (X(W-.42-g*.5), .33-g), (X(x0), .33-g)]
    o = OURO(); placa(cont(0), -.05, .10, o, .035); placa(cont(.065), .04, .115, fundo, .012)
    for y in (.215, -.215): lamina([(X(x0+.6), y, .115), (X(W*.55), y, .115), (X(W-.62), y, .115)], [.006, .011, .0], [.01, .012, 0], fio, bisel=0)
    gema(X(W-.30), 0, .115, .085, fio, 4, (1, 1), .6)
    return o
def adorno_beta():
    az = material("azul", "#0a2270", "#030a2c", 0, .6)
    cr = material("safira", "#5fd0ff", "#0a3fc0", .1, .08, borda="#f0fcff", brilho="#1787ff", forca=.6, coat=1)
    lz = material("luz", "#d8faff", "#36b8ff", 0, .25, brilho="#4fd2ff", forca=1.0); pen = material("esmalte", "#2f74ff", "#071a6a", .25, .2, coat=1, borda="#a8d4ff", grao=.3)
    o = faixa(az, cr); c = (-W/2+.56, 0)
    for s in (1, -1):
        for (dx, dy, l, w, z, m) in ((.10, .30, .82, .085, .14, o), (.10, .17, .66, .08, .19, pen)):
            lamina([(c[0]+.1, s*dy*.5, z), (c[0]+.45, s*(dy+.02), z), (c[0]+l+.25, s*(dy+.115), z-.03)], [w*.8, w, 0], [.07, .07, 0], m)
    placa(poli(6, .455, *c), .10, .36, o, .05); placa(poli(6, .345, *c), .3, .39, material("fundo", "#12389e", "#030a2c", .2, .3, coat=.6), .015)
    letra("β", c[0], 0, .43, .60, lz, .05)
def adorno_primeira_luz():
    fd = material("aurora", "#33163a", "#100616", 0, .6)
    rl = material("raio", "#fff2c4", "#e08a1c", .2, .22, borda="#ffffff", brilho="#ffc04a", forca=.32, coat=1)
    sol = material("sol", "#ffd75a", "#ff8a12", .0, .3, brilho="#ffa726", forca=.8, coat=1); mf = material("marfim", "#fffaf0", "#b07c46", 0, .25, coat=1, borda="#ffffff", brilho="#fff0d0", forca=.16)
    o = faixa(fd, rl); c = (-W/2+.56, 0)
    for i in range(16):
        a = i*22.5; g = i % 2 == 0; lamina([polar(a, .20, .10, c), polar(a, .30, .14, c), polar(a, .475 if g else .40, .08, c)], [.075, .07, 0], [.1, .1, 0], o if g else rl)
    torno([(.225, .05), (.225, .27), (.25, .33), (.29, .27), (.29, .05)], o, cx=c[0], cy=c[1], seg=96)
    esfera(c[0], c[1], .18, .235, sol, (1, 1, .75))
    for s in (1, -1):
        ex, la, al = [], [], []; q = (c[0]+.56, s*.13)
        for i in range(33):
            t = i/32; a = s*(200-400*t); r = .13*(1-.7*t); ex.append((q[0]+math.cos(rad(a))*r, q[1]+math.sin(rad(a))*r, .19+.03*t)); la.append(.036*(1-.5*t)*min(1, .3+4*t)); al.append(.05)
        lamina(ex, la, al, mf, bisel=.005)
n, px, am, pasta = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), sys.argv[4]
limpar(); globals()[n](); pecas.MEIO = W/2; cena(px, am); s = bpy.context.scene; s.render.resolution_y = round(px/W); render(os.path.join(pasta, n+".png"))
