# As seis molduras redondas. uso: molduras.py nome px amostras pasta
# nomes: beta, primeira_luz, gelo, lua, pedra, chama
import sys, math, random
import os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pecas import *
random.seed(4)

def beta():
    o = OURO(); ov = OURO_VELHO()
    az = material("esmalte", "#2f74ff", "#071a6a", .25, .2, coat=1, borda="#a8d4ff", grao=.3, escala=5, brilho="#1450ff", forca=.35)
    azf = material("azul_fundo", "#12389e", "#030a2c", .2, .3, coat=.6)
    cr = material("safira", "#5fd0ff", "#0a3fc0", .1, .08, borda="#f0fcff", brilho="#1787ff", forca=.6, coat=1)
    lz = material("luz", "#d8faff", "#36b8ff", 0, .25, brilho="#4fd2ff", forca=1.0)
    torno([(.97, -.05), (.97, .12), (1.0, .18), (1.04, .18), (1.07, .10), (1.07, -.05)], o)
    torno([(1.05, -.05), (1.05, .05), (1.13, .12), (1.21, .05), (1.21, -.05)], az)
    torno([(1.19, -.08), (1.19, .11), (1.225, .19), (1.28, .19), (1.335, .07), (1.335, -.08)], o)
    for a in (28, 54, 126, 152):
        lamina([polar(a, 1.01, .14), polar(a, 1.13, .15), polar(a, 1.29, .15)], [.05, .10, .05], [.06, .12, .06], o)
    for a in (41, 139): gema(*polar(a, 1.13, .11), .062, cr, 4, (1, 1), .8, a0=a)
    # asas: cinco penas de lâmina por lado, de fora para dentro
    for s in (1, -1):
        X = lambda a: a if s == 1 else 180-a
        penas = [(-66, 36, 1.27, 1.58, .15, .10, o), (-66, 17, 1.29, 1.64, .15, .17, az), (-66, -2, 1.31, 1.65, .145, .24, o), (-67, -20, 1.32, 1.65, .13, .31, az), (-68, -38, 1.33, 1.64, .11, .37, o)]
        for (a0, a1, r0, r1, w, z, m) in penas:
            ex, la, al = [], [], []
            for i in range(19):
                t = i/18; a = a0+(a1-a0)*t; r = r0+(r1-r0)*t**1.7
                ex.append(polar(X(a), r, z)); la.append(w*(1-t**3)*(.7+.55*math.sin(min(1, t*1.15)*math.pi))); al.append(.12*(1-t**3)+.004)
            lamina(ex, la, al, m, assim=.3*s)
    placa(poli(4, .27, 0, 1.25, 90, (.95, 1.35)), .0, .22, o, .05)
    placa(poli(4, .205, 0, 1.25, 90, (.95, 1.35)), .18, .25, ov, .02)
    gema(0, 1.25, .24, .17, cr, 4, (.95, 1.4), .6)
    for s in (1, -1):
        lamina([(s*.10, 1.23, .16), (s*.36, 1.30, .17), (s*.74, 1.19, .12)], [.10, .085, 0], [.1, .10, .0], o)
        lamina([(s*.10, 1.34, .12), (s*.30, 1.42, .13), (s*.52, 1.415, .10)], [.07, .055, 0], [.08, .07, .0], o)
    cy = -1.13
    placa(poli(6, .52, 0, cy), .10, .42, o, .06)
    placa(poli(6, .42, 0, cy), .38, .45, ov, .03)
    placa(poli(6, .385, 0, cy), .38, .47, azf, .015)
    letra("β", 0, cy-.005, .51, .68, lz, .05)
    for a in range(30, 390, 60): gema(*polar(a, .47, .41, (0, cy)), .045, cr, 6)

def primeira_luz():
    o = OURO(); ov = OURO_VELHO()
    mf = material("marfim", "#fffaf0", "#b07c46", .0, .25, coat=1, borda="#ffffff", grao=.10, escala=4, brilho="#fff0d0", forca=.16)
    sol = material("sol", "#ffd75a", "#ff8a12", .0, .3, brilho="#ffa726", forca=.8, coat=1)
    rl = material("raio_claro", "#fff2c4", "#e08a1c", .2, .22, borda="#ffffff", brilho="#ffc04a", forca=.32, coat=1)
    torno([(.97, -.05), (.97, .12), (1.0, .18), (1.04, .18), (1.07, .10), (1.07, -.05)], o)
    torno([(1.05, -.05), (1.05, .06), (1.09, .13), (1.15, .13), (1.20, .06), (1.20, -.05)], mf)
    torno([(1.18, -.08), (1.18, .10), (1.21, .17), (1.26, .17), (1.31, .06), (1.31, -.08)], o)
    # duas fileiras de raios largos: claros atrás, ouro na frente
    for i in range(-6, 7):
        a = 90+i*13.5+0; k = max(0, 1-abs(i)/8)
        r1 = 1.33+.31*k**.6; w = .165*(.6+.4*k)
        lamina([polar(a, 1.12, -.02), polar(a, 1.27, .0), polar(a, r1, -.02)], [w, w*.92, 0], [.12, .13, 0], rl)
    for i in range(-6, 6):
        a = 90+(i+.5)*13.5; k = max(0, 1-abs(i+.5)/7.5)
        r1 = 1.33+.17*k**.6; w = .13*(.6+.4*k)
        lamina([polar(a, 1.15, .06), polar(a, 1.25, .08), polar(a, r1, .04)], [w, w*.9, 0], [.12, .13, 0], o)
    c = (0, 1.09)
    for i in range(-3, 4):
        a = 90+i*25; l = .56 if i % 2 == 0 else .46
        lamina([polar(a, .24, .16, c), polar(a, .34, .18, c), polar(a, l, .10, c)], [.11, .10, 0], [.14, .14, 0], o if i % 2 == 0 else rl)
    torno([(.27, .10), (.27, .32), (.30, .39), (.345, .32), (.345, .10)], o, 0, 360, cx=c[0], cy=c[1], seg=96)
    esfera(c[0], c[1], .22, .28, sol, (1, 1, .75))
    # nuvens de ouro que abraçam o sol: volutas
    for s in (1, -1):
        for (ini, ct, r0, esp, z) in ((0, polar(90-s*27, 1.15), .165, .062, .26), (0, polar(90-s*45, 1.14), .125, .05, .22)):
            ex, la, al = [], [], []
            for i in range(41):
                t = i/40; a = 90-s*(27 if r0 > .15 else 45)+s*(100-430*t); r = r0*(1-.72*t)
                ex.append(polar(a, r, z+.05*t, ct)); la.append(esp*(1-.5*t)*min(1, .25+t*5)); al.append(.09*(1-.3*t))
            lamina(ex, la, al, mf if r0 > .15 else o, bisel=.008)
            esfera(ct[0], ct[1], z+.05, r0*.22, o if r0 > .15 else mf)
    lamina([(0, -1.00, .12), (0, -1.20, .16), (0, -1.58, .06)], [.02, .17, .0], [.03, .17, .0], o)
    gema(0, -1.20, .30, .085, sol, 4, (1, 1.5), .6)
    for s in (1, -1):
        for (d0, d1, d2, R, w) in ((4, 14, 32, 1.33, .09), (4, 11, 21, 1.45, .06)):
            lamina([polar(-90+s*d0, 1.24, .12), polar(-90+s*d1, R, .12), polar(-90+s*d2, 1.30+(.10 if R > 1.4 else 0), .06)], [w*.8, w, 0], [.1, .1, 0], o)
        for d in (48, 74): lamina([polar(-90+s*d, 1.03, .15), polar(-90+s*d, 1.13, .16), polar(-90+s*d, 1.27, .15)], [.03, .075, .03], [.05, .11, .05], o)

def gelo():
    aco = material("aco", "#9db8dc", "#0c1736", .7, .32, borda="#f0f8ff", grao=.4)
    esc = material("aco_escuro", "#35589c", "#060d24", .5, .4, borda="#8fc4ff", grao=.4)
    g1 = material("gelo", "#4fb4ff", "#0c3fb0", .0, .10, borda="#dff6ff", brilho="#1468f0", forca=.32, coat=1, grao=.2, raio_ao=.3)
    g2 = material("gelo_claro", "#c8f2ff", "#2f8fe8", .0, .12, borda="#ffffff", brilho="#48b0ff", forca=.25, coat=1, grao=.2, raio_ao=.3)
    lz = material("runa", "#d0f8ff", "#4fc8ff", 0, .3, brilho="#38c0ff", forca=1.6)
    torno([(.97, -.05), (.97, .12), (1.0, .18), (1.05, .18), (1.08, .09), (1.08, -.05)], aco)
    torno([(1.07, -.05), (1.07, .06), (1.21, .06), (1.21, -.05)], esc)
    torno([(1.19, -.08), (1.19, .10), (1.225, .17), (1.28, .17), (1.33, .06), (1.33, -.08)], aco)
    for a in range(8, 360, 16):
        lamina([polar(a, 1.085, .07), polar(a, 1.14, .07), polar(a, 1.195, .07)], [0, .034, 0], [.0, .04, .0], lz, bisel=0)
    def cristal(a, r0, dirc, l, w, z, m):
        b = polar(a, r0, z); d = a+dirc; p = lambda q, dz: (b[0]+math.cos(rad(d))*l*q, b[1]+math.sin(rad(d))*l*q, b[2]+dz)
        lamina([p(-.15, 0), p(.15, .02), p(.66, .02), p(1, 0)], [w*.7, w, w*.95, 0], [w*.9, w*1.25, w*1.15, 0], m, bisel=.006, assim=.35)
    def tufo(a, abre, tam, n):
        # fundo escuro e comprido, meio claro, frente pequena
        for cam, (m, kl, kz, kn) in enumerate(((g1, 1, .02, n), (g2, .74, .13, n-1), (g1, .46, .25, n-2))):
            for i in range(kn):
                t = ((i+.5)/kn-.5)*2; k = (1-abs(t)**1.4*.68)*(1+random.uniform(-.13, .10))
                cristal(a+t*abre, 1.06+.05*cam*0, t*34+random.uniform(-7, 7), (tam+.12)*k*kl, .115*(.55+.55*k)*(1-.12*cam), kz, m)
    tufo(225, 46, .53, 9); tufo(52, 27, .50, 6); tufo(140, 11, .34, 4); tufo(322, 9, .30, 4)

def lua():
    pr = material("prata", "#e6e2f4", "#2a1f52", .62, .27, borda="#ffffff", grao=.30, raio_ao=.26)
    rx = material("roxo", "#6a2cd8", "#12052e", .3, .25, coat=1, borda="#c79bff", grao=.25)
    ga = material("ametista", "#d08cff", "#5a10b8", .1, .08, borda="#fbeaff", brilho="#9a30ff", forca=.65, coat=1)
    lz = material("estrela", "#f6e2ff", "#c070ff", 0, .3, brilho="#b860ff", forca=1.1)
    torno([(.97, -.05), (.97, .10), (1.0, .16), (1.04, .16), (1.065, .09), (1.065, -.05)], pr)
    torno([(1.05, -.05), (1.05, .06), (1.11, .11), (1.17, .06), (1.17, -.05)], rx)
    torno([(1.16, -.05), (1.16, .06), (1.18, .10), (1.205, .10), (1.225, .05), (1.225, -.05)], pr)
    def crescente(mat, eixo, meia, r0, esp, z, alt, crista=.45):
        n = 140; v = []; f = []
        for i in range(n+1):
            t = i/n; a = eixo-meia+2*meia*t; q = math.sin(math.pi*t)**.85; r1 = r0+.01+esp*q
            for u, h in ((0, 0), (.06, .5), (crista, 1), (.94, .42), (1, 0), (.5, -.3)): v.append(polar(a, r0+(r1-r0)*u, z+alt*h*(.15+.85*q)))
        for i in range(n):
            for k in range(6): w = (k+1) % 6; f.append((i*6+k, i*6+w, i*6+6+w, i*6+6+k))
        f.append(tuple(range(6))); f.append(tuple(n*6+k for k in range(6)))
        objeto("lua", v, f, mat, bisel=.010, ang=16)
    crescente(rx, 225, 150, 1.12, .53, .0, .20, .75)
    crescente(pr, 225, 143, 1.08, .43, .10, .27, .42)
    for d, r in ((0, .125), (25, .095), (-25, .095), (47, .07), (-47, .07), (66, .05), (-66, .05)):
        a = 225+d; q = math.sin(math.pi*(d+143)/286)**.85; R = 1.08+.19*q; z = .13+.27*q; c = polar(a, R)
        torno([(r*.95, z-.12), (r*.95, z+.03), (r*1.2, z+.06), (r*1.5, z+.02), (r*1.5, z-.12)], pr, cx=c[0], cy=c[1], seg=48, bisel=.004)
        gema(c[0], c[1], z, r, ga, 8, (1, 1), .6)
        if abs(d) < 60:   # garras gravadas entre as pedras
            for s in (1, -1):
                dd = d+s*12.5
                lamina([polar(225+dd-s*5, R+.02, z-.02), polar(225+dd, R+.0, z), polar(225+dd+s*5.5, R+.01, z-.05)], [0, .03, 0], [0, .035, 0], rx, bisel=.003)
    c = polar(45, 1.17)
    for i in range(8):
        a = 45+i*45; g = i % 2 == 0; l = .47 if g else .25
        lamina([(c[0], c[1], .20), polar(a, l*.26, .20, c), polar(a, l, .12, c)], [.02, .115 if g else .08, 0], [.15, .13, 0], pr if g else ga, bisel=.006)
    gema(c[0], c[1], .32, .12, lz, 8, (1, 1), .5)
    for a, r, l in ((74, 1.40, .15), (16, 1.42, .12)):
        k = polar(a, r)
        for i in range(4): lamina([(k[0], k[1], .1), polar(a+i*90, l*.25, .1, k), polar(a+i*90, l, .08, k)], [.01, .035, 0], [.05, .04, 0], lz, bisel=.003)

def pedra():
    p1 = material("pedra", "#a3abc0", "#141626", .0, .7, borda="#f2f4ff", grao=.65, escala=4.5, raio_b=.035, raio_ao=.3)
    p2 = material("pedra2", "#7c86a0", "#101322", .0, .75, borda="#d8def4", grao=.7, escala=4, raio_b=.035, raio_ao=.3)
    lz = material("veio", "#ffe08a", "#ffa51e", 0, .4, brilho="#ff9a14", forca=2.0)
    o = OURO(); gm = material("turquesa", "#7ffbe6", "#078a90", .1, .08, borda="#f0fffb", brilho="#10d0b8", forca=.5, coat=1)
    torno([(.97, -.05), (.97, .12), (1.0, .18), (1.04, .18), (1.07, .10), (1.07, -.05)], o)
    torno([(1.03, -.05), (1.03, .06), (1.26, .06), (1.26, -.05)], lz)
    larg = [31, 38, 27, 36, 33, 29, 36, 32, 38]; larg = [x*312/sum(larg) for x in larg]; a = 114
    for i, w in enumerate(larg):
        a0 = a+1.5; a1 = a+w-1.5; a += w
        rb = 1.40+random.uniform(-.03, .09); zt = .20+random.uniform(-.03, .05); T = lambda t: a0+(a1-a0)*t
        # cada bloco rachado em dois: a rachadura deixa ver a luz
        ts = random.uniform(.38, .62); zz = [(1.06, ts), (1.14, ts+.07), (1.20, ts-.06), (1.29, ts+.05), (rb*1.02, ts-.02)]
        g = 1.0/w
        e = [polar(T(t), 1.06)[:2] for t in (0, ts*.5)]+[polar(T(t-g), r)[:2] for r, t in zz]+[polar(T(ts*.45), rb*random.uniform(.98, 1.05))[:2], polar(T(.03), rb-.09)[:2], polar(T(0), rb-.17)[:2]]
        d = [polar(T(t+g), r)[:2] for r, t in zz[::-1]]+[polar(T(ts+(1-ts)*.5), 1.06)[:2], polar(T(1), 1.06)[:2], polar(T(1), rb-.17)[:2], polar(T(.97), rb-.09)[:2], polar(T(ts+(1-ts)*.55), rb*random.uniform(.97, 1.04))[:2]]
        placa(e, -.05, zt, p1 if i % 2 else p2, .045, 2); placa(d, -.05, zt+random.uniform(-.05, .03), p1 if i % 2 else p2, .045, 2)
        if i in (1, 3, 5, 7) :
            m = T(.5); placa([polar(m+q, r)[:2] for q, r in ((-4, 1.05), (4, 1.05), (5, rb+.03), (0, rb+.10), (-5, rb+.03))], .0, .33, o, .035)
            gema(*polar(m, 1.24, .33), .065, gm, 4, (1, 1), .7, a0=m)
    placa([(-.24, .95), (.24, .95), (.42, 1.44), (.21, 1.63), (-.21, 1.63), (-.42, 1.44)], -.02, .36, p1, .06)
    placa([(-.165, 1.01), (.165, 1.01), (.29, 1.41), (.145, 1.55), (-.145, 1.55), (-.29, 1.41)], .26, .43, o, .04)
    gema(0, 1.28, .43, .19, gm, 6, (.85, 1.2), .6)
    for s in (1, -1):
        placa([(s*.33, .97), (s*.50, .90), (s*.72, 1.33), (s*.49, 1.40)][::s], .0, .28, o, .04)

def chama():
    fe = material("ferro", "#8a5a50", "#120a10", .7, .4, borda="#ffb489", grao=.45)
    f1 = material("fogo1", "#e8240c", "#7a0408", .0, .3, borda="#ff8a3a", brilho="#e01a04", forca=.5, coat=.5, raio_ao=.3)
    f2 = material("fogo2", "#ff7a12", "#d02a04", .0, .3, borda="#ffd27a", brilho="#ff5a06", forca=.6, coat=.5, raio_ao=.3)
    f3 = material("fogo3", "#ffe07a", "#ff9a14", .0, .3, borda="#fffbe0", brilho="#ffb21e", forca=.75, coat=.5)
    o = OURO()
    torno([(.97, -.05), (.97, .24), (1.0, .32), (1.05, .32), (1.09, .22), (1.09, -.05)], o)
    torno([(1.07, -.08), (1.07, .06), (1.13, .10), (1.22, .09), (1.27, .02), (1.27, -.08)], fe)
    N = 13
    for i in range(N):
        t = i/(N-1); base = -84+278*t; g = math.sin(math.pi*min(1, .10+.80*t))**1.2; alt = i % 2 == 0
        tam = (.20+.40*g)*(1 if alt else .72)
        for (m, ek, wk, z, da) in ((f1, 1, 1, .02, 0), (f2, .74, .66, .10, 3), (f3, .46, .36, .17, 5)):
            tm = tam*ek; ex, la, al = [], [], []
            for j in range(19):
                u = j/18; a = base+da+(20+46*tam)*ek**.7*(u-.28*u*u); r = 1.03+tm*(1.75*u-.75*u*u)*(.55+.45*u)+.05*tam*math.sin(u*math.pi*2)
                ex.append(polar(a, r, z+(.03 if alt else 0)+.06*u)); la.append((.11+.20*tam)*wk*(math.sin(math.pi*(.12+.88*u))**.9 if u < 1 else 0)); al.append(.09*(1-u**2)+.003)
            lamina(ex, la, al, m, bisel=.006, assim=-.35)
    c = polar(-96, 1.17)
    for d in (-1, 1): lamina([polar(-96+d*4, 1.17, .14), polar(-96+d*13, 1.20, .14), polar(-96+d*26, 1.17, .10)], [.12, .09, 0], [.12, .1, 0], o)
    torno([(.15, .10), (.15, .32), (.18, .37), (.235, .31), (.235, .10)], o, cx=c[0], cy=c[1], seg=64)
    gema(c[0], c[1], .28, .155, f2, 8, (1, 1), .6)

if __name__ == "__main__":
    n, px, am, pasta = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), sys.argv[4]
    limpar(); globals()[n](); cena(px, am); render(os.path.join(pasta, n+".png"))
