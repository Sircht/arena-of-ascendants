#!/usr/bin/env python3
# Gera assets/atlas/3d/atlas.glb: Atlas humanoide todo de pedra cinza, pecas
# facetadas pintadas por cor de vertice, esfera celestial nas costas e
# animacoes procedurais (idle, walk, run, attack_dir, attack_esq,
# attack_marretada, q, e, ult, dash, hurt, die).
# Cores e proporcoes vem de data/atlas_3d.json. Rode: python3 ferramentas/gerar_atlas_3d.py
# ---- aviso: gerador antigo ----
# O Atlas atual sai de ferramentas/atlas/gerar.py. Este script é da versão anterior e
# escreveria por cima do modelo novo; só roda se for pedido com --antigo.
import sys as _sys
if "--antigo" not in _sys.argv:
    _sys.exit("Gerador antigo do Atlas. Use: python3 ferramentas/atlas/gerar.py (ou --antigo se for isso mesmo).")
_sys.argv.remove("--antigo")

import json, math, os, struct

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CFG = json.load(open(os.path.join(RAIZ, "data/atlas_3d.json")))
COR = {k: tuple(int(v[i:i+2], 16)/255 for i in (0, 2, 4)) for k, v in CFG["cores"].items()}
# Quinas de pedra renderizada igual as pedras do mapa (data/atlas_3d.json):
# chanfro claro no topo, quina da frente iluminada, lateral media, base em
# sombra e quina de tras como contorno escuro. Faceta grande, pouca peca.
Q = CFG.get("quinas", {})
ORG = CFG.get("organico", {})
VEIO_CFG = CFG.get("veios_cavados", CFG.get("veios_pintados", {}))
SELO_CFG = CFG.get("selo_peito", {})
TOGA_CFG = CFG.get("toga", {})
GLOBO_CFG = CFG.get("globo", {})
# Tecido afastado do corpo: a toga nasce fora da pedra, nunca dentro dela.
TOGA_AFAST = float(TOGA_CFG.get("afastamento_m", 0.085))
ASSIM = float(ORG.get("assimetria", 1.0))

def shade(c, f):
    return tuple(min(1.0, x*f) for x in c)

class Peca:
    # acumula triangulos com cor por face (facetado de verdade)
    def __init__(self):
        self.pos, self.col, self.nor = [], [], []
        self.glow_pos, self.glow_col, self.glow_nor = [], [], []
    def tri(self, a, b, c, cor, brilho=False, pintura=False):
        ux, uy, uz = (b[i]-a[i] for i in range(3))
        vx, vy, vz = (c[i]-a[i] for i in range(3))
        n = (uy*vz-uz*vy, uz*vx-ux*vz, ux*vy-uy*vx)
        l = math.sqrt(sum(x*x for x in n)) or 1.0
        n = tuple(x/l for x in n)
        # Luz pintada em bandas grandes, igual pedra renderizada do mapa:
        # topo claro e quente, chanfro inclinado claro, quina da frente
        # iluminada, face da frente media, lateral mais escura, costas e
        # quina de tras como contorno, base em sombra fria.
        centroide = tuple(sum(q[i] for q in (a,b,c))/3 for i in range(3))
        variacao = 0.97 + 0.06*(((int(centroide[0]*37)+int(centroide[1]*53)+int(centroide[2]*71)) % 5)/4)
        nx, ny, nz = n
        quente = frio = 1.0
        if pintura:
            f = 1.0; variacao = 1.0
        elif brilho:
            f = 1.05
        elif ny >= 0.55:
            f = float(Q.get("luz_topo", 1.42)); quente = 1.07
        elif ny >= 0.18:
            f = float(Q.get("chanfro_topo", 1.20)); quente = 1.04
        elif ny <= -0.45:
            f = float(Q.get("sombra_base", 0.40)); frio = 1.10
        elif ny <= -0.15:
            f = 0.62; frio = 1.06
        elif abs(nx) > 0.35 and abs(nz) > 0.35:  # quina chanfrada
            f = float(Q.get("quina_frente", 1.30)) if nz > 0 else float(Q.get("contorno_tras", 0.50))
            quente = 1.05 if nz > 0 else 1.0
        elif nz >= 0.65:
            f = float(Q.get("face_frente", 1.03))
        elif nz <= -0.65:
            f = float(Q.get("costas", 0.64))
        elif nx > 0:
            f = float(Q.get("lateral_luz", 0.86))
        else:
            f = float(Q.get("lateral_sombra", 0.70))
        f *= variacao
        base = shade(cor, round(f*16)/16)
        cc = tuple(round(min(1.0, x*t)*24)/24
                   for x, t in zip(base, (quente, 1.0, frio)))
        P, C, N = (self.glow_pos, self.glow_col, self.glow_nor) if brilho else (self.pos, self.col, self.nor)
        for p in (a, b, c):
            P.append(p); C.append(cc); N.append(n)
    def quad(self, a, b, c, d, cor, brilho=False, pintura=False):
        self.tri(a, b, c, cor, brilho, pintura); self.tri(a, c, d, cor, brilho, pintura)

def rot(p, rx=0.0, ry=0.0, rz=0.0):
    x, y, z = p
    if rx:
        y, z = y*math.cos(rx)-z*math.sin(rx), y*math.sin(rx)+z*math.cos(rx)
    if ry:
        x, z = x*math.cos(ry)+z*math.sin(ry), -x*math.sin(ry)+z*math.cos(ry)
    if rz:
        x, y = x*math.cos(rz)-y*math.sin(rz), x*math.sin(rz)+y*math.cos(rz)
    return (x, y, z)

def secao_quina(corte=None):
    # Secao octogonal de pedra: face principal larga e quina chanfrada
    # estreita. A quina estreita e a faixa que acende na pintura, igual a
    # borda iluminada das pedras do mapa, sem precisar de peca miuda.
    c = float(Q.get("corte_quina", 0.60)) if corte is None else corte
    return [(c, 1), (-c, 1), (-1, c), (-1, -c),
            (-c, -1), (c, -1), (1, -c), (1, c)]

def caixa(pc, centro, tam, cor, topo=1.0, rx=0.0, ry=0.0, rz=0.0, brilho=False):
    # Bloco de pedra com quinas cortadas e chanfro claro no topo: anel da
    # base, anel do ventre e anel de cima recuado. Peca fina (veio, sulco)
    # continua caixa simples para nao virar geometria miuda.
    w, h, d = (t/2 for t in tam)
    if min(w, d) < 0.035 or h < 0.04:
        base = [(-w, -h, -d), (w, -h, -d), (w, -h, d), (-w, -h, d)]
        cima = [(x*topo, h, z*topo) for x, y, z in base]
        v = [tuple(centro[i]+q[i] for i in range(3)) for q in
             [rot(p, rx, ry, rz) for p in base+cima]]
        for i in range(4):
            j = (i+1) % 4
            pc.quad(v[j], v[i], v[i+4], v[j+4], cor, brilho)
        pc.quad(v[7], v[6], v[5], v[4], cor, brilho)
        pc.quad(v[0], v[1], v[2], v[3], cor, brilho)
        return
    aneis = []
    for fy, escala in ((-1.0, 0.94), (0.45, 1.0), (1.0, topo*0.80)):
        pts = []
        for sx, sz in secao_quina():
            q = rot((sx*w*escala, fy*h, sz*d*escala), rx, ry, rz)
            pts.append(tuple(centro[i]+q[i] for i in range(3)))
        aneis.append(pts)
    for nivel in range(2):
        for i in range(8):
            j = (i+1) % 8
            pc.quad(aneis[nivel][j], aneis[nivel][i],
                    aneis[nivel+1][i], aneis[nivel+1][j], cor, brilho)
    for nivel, sinal in ((0, -1), (2, 1)):
        q = rot((0, sinal*h*1.02, 0), rx, ry, rz)
        meio = tuple(centro[i]+q[i] for i in range(3))
        for i in range(8):
            j = (i+1) % 8
            if sinal > 0:
                pc.tri(meio, aneis[nivel][j], aneis[nivel][i], cor, brilho)
            else:
                pc.tri(meio, aneis[nivel][i], aneis[nivel][j], cor, brilho)

def junta(pc, centro, raio_x, raio_z, cor, altura=0.032, semente=0):
    # Separacao de parte como fratura de pedra, nunca anel mecanico: o sulco
    # sobe e desce, afunda mais num trecho que noutro e some em alguns
    # segmentos, como pedra assentada pelo peso. Chanfro claro irregular em
    # cima mantem a leitura de onde a parte comeca e acaba.
    irr = float(ORG.get("junta_irregular", 1.0))
    aneis = []
    for nivel, (fy, escala) in enumerate(((-1.0, 1.02), (-0.35, 0.94), (0.35, 0.94), (1.0, 1.02))):
        pts = []
        for i, (sx, sz) in enumerate(secao_quina()):
            # ruido sem espelho: cada lado da junta quebra de um jeito
            r1 = _ruido(semente, nivel, i, 3)
            r2 = _ruido(semente, i, nivel, 11)
            fundo = 1.0
            if nivel in (1, 2):
                # profundidade do sulco varia ao redor: trecho fundo, trecho raso
                fundo = 0.90 + 0.13*_ruido(semente, i, 23)
            esc = escala*fundo*(1.0 + (r1-0.5)*0.045*irr)
            y = centro[1] + fy*altura + (r2-0.5)*altura*1.15*irr + 0.006*math.sin(i*2.3+semente)
            pts.append((centro[0]+sx*raio_x*esc, y, centro[2]+sz*raio_z*esc))
        aneis.append(pts)
    tons = (float(Q.get("chanfro_junta", 1.28)),
            float(Q.get("sulco_junta", 0.34)),
            float(Q.get("chanfro_junta", 1.28))*0.82)
    for nivel in range(3):
        for i in range(8):
            j = (i+1) % 8
            # tom por segmento: o sulco nao e faixa continua de fabrica
            tom = tons[nivel]*(0.82 + 0.36*_ruido(semente, nivel, i, 37))
            if nivel == 1 and _ruido(semente, i, 41) > 0.78:
                tom = tons[0]*0.72  # trecho onde a pedra encosta, sem sulco
            pc.quad(aneis[nivel][j], aneis[nivel][i],
                    aneis[nivel+1][i], aneis[nivel+1][j],
                    shade(cor, tom))

def _ruido(*valores):
    # Ruido estavel entre geracoes, espelhado quando o chamador usa abs(x).
    n = 2166136261
    for v in valores:
        n ^= int(round(float(v)*1000)) & 0xffffffff
        n = (n*16777619) & 0xffffffff
    return ((n >> 8) & 0xffff)/65535.0

def _mistura(a, b, t):
    return tuple(a[i]+(b[i]-a[i])*t for i in range(3))

def cone(pc, centro, raio, altura, cor, lados=7, rx=0.0, ry=0.0, rz=0.0, brilho=False):
    # Lasca de falesia: aneis irregulares, base escura, chanfro claro e
    # ponta quebrada deslocada. Nao e cone liso de cristal.
    aneis=[]
    for nivel,(fy,fr) in enumerate(((-0.50,1.00),(-0.18,0.82),(0.16,0.62),(0.36,0.42))):
        pts=[]
        for i in range(lados):
            espelho=min(i,lados-i)
            a=i/lados*math.tau+0.12*nivel
            r=raio*fr*(0.82+0.34*_ruido(abs(centro[0]),centro[1],nivel,espelho,raio))
            q=rot((math.cos(a)*r,fy*altura,math.sin(a)*r),rx,ry,rz)
            pts.append(tuple(centro[k]+q[k] for k in range(3)))
        aneis.append(pts)
    ponta_local=rot((raio*0.16,altura/2,raio*-0.08),rx,ry,rz)
    ponta=tuple(centro[k]+ponta_local[k] for k in range(3))
    tons=(0.52,0.78,1.08)
    for nivel in range(3):
        for i in range(lados):
            j=(i+1)%lados
            tom=tons[nivel]*(0.72 if i%2 else 1.0)
            pc.quad(aneis[nivel][j],aneis[nivel][i],aneis[nivel+1][i],aneis[nivel+1][j],shade(cor,tom),brilho)
    for i in range(lados):
        j=(i+1)%lados
        pc.tri(aneis[-1][j],aneis[-1][i],ponta,shade(cor,1.22 if i%2==0 else 0.82),brilho)

def esfera(pc, centro, raio, cor, seg=10, aneis=7, achatar=1.0, brilho=False):
    def pt(i, j):
        th = i/seg*math.tau; ph = j/aneis*math.pi
        return (centro[0]+raio*math.sin(ph)*math.cos(th),
                centro[1]+raio*math.cos(ph)*achatar,
                centro[2]+raio*math.sin(ph)*math.sin(th))
    for i in range(seg):
        for j in range(aneis):
            # variacao pintada por faceta, como pedra pintada em blocos
            f = 0.97 + 0.06*((i*7+j*13) % 5)/4
            pc.quad(pt(i+1, j+1), pt(i, j+1), pt(i, j), pt(i+1, j), shade(cor, f), brilho)

def cilindro(pc, centro, raio, altura, cor, lados=8, rx=0.0, ry=0.0, rz=0.0, brilho=False):
    def pt(i, y):
        a = i/lados*math.tau
        q = rot((math.cos(a)*raio, y, math.sin(a)*raio), rx, ry, rz)
        return tuple(centro[k]+q[k] for k in range(3))
    for i in range(lados):
        pc.quad(pt(i+1, -altura/2), pt(i, -altura/2), pt(i, altura/2), pt(i+1, altura/2), cor, brilho)
    for i in range(1, lados-1):
        pc.tri(pt(0, altura/2), pt(i, altura/2), pt(i+1, altura/2), cor, brilho)
        pc.tri(pt(0, -altura/2), pt(i+1, -altura/2), pt(i, -altura/2), cor, brilho)

def toro(pc, centro, raio, tubo, cor, seg=18, lados=6, rx=0.0, ry=0.0, rz=0.0):
    def pt(i, j):
        a = i/seg*math.tau; b = j/lados*math.tau
        q = rot(((raio+tubo*math.cos(b))*math.cos(a), tubo*math.sin(b),
                 (raio+tubo*math.cos(b))*math.sin(a)), rx, ry, rz)
        return tuple(centro[k]+q[k] for k in range(3))
    for i in range(seg):
        for j in range(lados):
            pc.quad(pt(i+1, j), pt(i, j), pt(i, j+1), pt(i+1, j+1), cor)

def _fita_pintada(pc, pontos, largura, cor, brilho=False, centro=None, recuo=0.0, afina=0.35):
    # Pintura na face, nao geometria: fita plana colada na superficie da
    # pedra (sem espessura, sem tubo), largura afinando nas pontas e nos
    # ramos. centro = centro da esfera quando a pintura vai na esfera, para
    # a fita acompanhar a curvatura em vez de flutuar.
    n = len(pontos)
    for k in range(n-1):
        a, b = pontos[k], pontos[k+1]
        d = tuple(b[i]-a[i] for i in range(3))
        comp = math.sqrt(sum(x*x for x in d)) or 1.0
        d = tuple(x/comp for x in d)
        meio = tuple((a[i]+b[i])/2 for i in range(3))
        if centro is not None:
            normal = tuple(meio[i]-centro[i] for i in range(3))
            nl = math.sqrt(sum(x*x for x in normal)) or 1.0
            normal = tuple(x/nl for x in normal)
        else:
            normal = (0.0, 0.0, 1.0)
        perp = (d[1]*normal[2]-d[2]*normal[1],
                d[2]*normal[0]-d[0]*normal[2],
                d[0]*normal[1]-d[1]*normal[0])
        pl = math.sqrt(sum(x*x for x in perp)) or 1.0
        perp = tuple(x/pl for x in perp)
        # afina nas extremidades da linha inteira, cheio no meio
        fa = afina + (1-afina)*math.sin(math.pi*(k+0.15)/(n-0.7))
        fb = afina + (1-afina)*math.sin(math.pi*(k+1-0.15)/(n-0.7))
        def canto(p, sinal, f):
            return tuple(p[i] + sinal*perp[i]*largura*f/2 + normal[i]*recuo for i in range(3))
        pc.quad(canto(a, -1, fa), canto(b, -1, fb), canto(b, 1, fb), canto(a, 1, fa),
                cor, brilho=brilho, pintura=True)

def veio(pc, pontos, cor, esp=0.016, centro=None):
    # Veio arcano como BURACO na forma: sulco cavado na pedra, nao tubo nem
    # pintura plana. Perfil em U: borda chanfrada pintada clara na superficie,
    # parede descendo em sombra, fundo quase preto e a luz ciano acesa no
    # fundo do sulco. O fundo fica rebaixado em relacao as bordas (o corpo
    # continua atras, sem boolean), e o chanfro claro de um lado com a
    # parede escura do outro vende a profundidade igual a pedra do mapa.
    if not VEIO_CFG.get("ativo", True):
        return
    esc = float(VEIO_CFG.get("largura", 1.0))
    prof = float(VEIO_CFG.get("profundidade", 0.010))
    largura = esp*3.6*esc
    basalto = COR.get("basalto", (0.16, 0.17, 0.22))
    fundo = tuple(c*f for c, f in zip(basalto, (0.25, 0.35, 0.85)))  # preto azulado
    halo = tuple(c*f for c, f in zip(cor, (0.05, 0.30, 0.38)))
    nucleo = tuple(min(1.0, c*1.2+0.25) for c in cor)
    borda_clara = shade(COR["pedra_clara"], 1.12)   # chanfro pintado pegando luz
    borda_sombra = shade(COR["arenito_escuro"], 0.62)
    parede_sombra = shade(basalto, 0.42)
    parede_luz = shade(basalto, 1.05)               # parede interna que pega luz
    # perfil transversal: (fracao da meia-largura, altura, cor da faixa seguinte)
    # altura positiva = borda na superficie, negativa = descendo para o fundo
    perfil = [(-1.00, 0.0045, borda_clara),
              (-0.80, 0.0010, parede_sombra),
              (-0.54, -prof*0.85, fundo),
              (-0.30, -prof, halo),
              (0.30, -prof, fundo),
              (0.54, -prof*0.85, parede_luz),
              (0.80, 0.0010, borda_sombra),
              (1.00, 0.0045, None)]
    n = len(pontos)
    for k in range(n-1):
        a, b = pontos[k], pontos[k+1]
        d = tuple(b[i]-a[i] for i in range(3))
        comp = math.sqrt(sum(x*x for x in d)) or 1.0
        d = tuple(x/comp for x in d)
        meio = tuple((a[i]+b[i])/2 for i in range(3))
        if centro is not None:
            normal = tuple(meio[i]-centro[i] for i in range(3))
            nl = math.sqrt(sum(x*x for x in normal)) or 1.0
            normal = tuple(x/nl for x in normal)
        else:
            normal = (0.0, 0.0, 1.0)
        perp = (d[1]*normal[2]-d[2]*normal[1],
                d[2]*normal[0]-d[0]*normal[2],
                d[0]*normal[1]-d[1]*normal[0])
        pl = math.sqrt(sum(x*x for x in perp)) or 1.0
        perp = tuple(x/pl for x in perp)
        # sulco fecha nas pontas: largura e profundidade afinam ate sumir
        fa = 0.30 + 0.70*math.sin(math.pi*(k+0.15)/(n-0.7))
        fb = 0.30 + 0.70*math.sin(math.pi*(k+1-0.15)/(n-0.7))
        def estacao(p, f):
            # fundo deslocado contra a luz: a parede clara fica mais larga
            return [tuple(p[i] + (frac - 0.10)*perp[i]*largura*f/2
                          + normal[i]*(alt*f if alt < 0 else alt)
                          for i in range(3)) for frac, alt, _c in perfil]
        ea, eb = estacao(a, fa), estacao(b, fb)
        for s in range(len(perfil)-1):
            pc.quad(ea[s], eb[s], eb[s+1], ea[s+1], perfil[s][2], pintura=True)
    # nucleo de luz no fundo do buraco, fino e aceso, afinando nas pontas
    _fita_pintada(pc, pontos, esp*0.95*esc, nucleo, brilho=True,
                  centro=centro, recuo=-prof*0.82, afina=0.18)

def rachadura(pc, pontos, esp=0.018):
    # Rachadura tambem pintada: sulco escuro plano com fio de luz numa borda,
    # igual a pintura das pedras do mapa, sem caixa saliente.
    _fita_pintada(pc, pontos, esp*1.5, shade(COR["basalto"], 0.5), recuo=0.0015)
    desloc = [(x+esp*0.55, y+esp*0.3, z) for x, y, z in pontos]
    _fita_pintada(pc, desloc, esp*0.4, shade(COR["pedra_clara"], 0.8), recuo=0.0025)

def selo_peito(pc, cy, z):
    # Selo embutido na malha do torso: relevo baixo integrado (milimetros),
    # aro dourado PINTADO com luz em cima e sombra embaixo, sulco escuro
    # cavado ao redor, disco de pedra dentro e gema ciano no centro.
    # Nao e peca solta: tudo nasce colado na face plana do peito.
    if not SELO_CFG.get("ativo", True):
        return
    R = float(SELO_CFG.get("raio", 0.175))
    relevo = float(SELO_CFG.get("relevo", 0.006))
    seg = 28
    incl = float(SELO_CFG.get("inclinacao", 0.16))
    def P(x, y, zz):
        return (x, y, zz + (y-cy)*incl)
    def anel(r0, r1, cor_de, zz):
        for i in range(seg):
            a0, a1 = i/seg*math.tau, (i+1)/seg*math.tau
            cor = cor_de((a0+a1)/2) if callable(cor_de) else cor_de
            pc.quad(P(math.cos(a0)*r0, cy+math.sin(a0)*r0, zz),
                    P(math.cos(a1)*r0, cy+math.sin(a1)*r0, zz),
                    P(math.cos(a1)*r1, cy+math.sin(a1)*r1, zz),
                    P(math.cos(a0)*r1, cy+math.sin(a0)*r1, zz),
                    cor, pintura=True)
    def disco(r, cor, zz):
        for i in range(seg):
            a0, a1 = i/seg*math.tau, (i+1)/seg*math.tau
            pc.tri(P(0, cy, zz), P(math.cos(a0)*r, cy+math.sin(a0)*r, zz),
                   P(math.cos(a1)*r, cy+math.sin(a1)*r, zz), cor, pintura=True)
    ouro, ouro_claro = COR["dourado"], COR["dourado_claro"]
    # sulco cavado na pedra ao redor do selo (sombra da emenda)
    anel(R*1.10, R*1.02, shade(COR["basalto"], 0.45), z+0.001)
    anel(R*1.02, R*0.985, shade(COR["pedra_clara"], 0.75), z+0.0015)  # fio de luz da borda
    # aro dourado pintado: topo claro, base em sombra, relevo baixo
    anel(R*0.985, R*0.80,
         lambda a: shade(ouro_claro if math.sin(a) > 0.35 else ouro,
                         0.62+0.55*max(0.0, math.sin(a))), z+relevo)
    anel(R*0.80, R*0.76, shade(ouro, 0.45), z+relevo*0.6)  # sombra interna do aro
    disco(R*0.76, shade(COR["basalto"], 1.15), z+relevo*0.35)  # fundo de pedra do selo
    anel(R*0.60, R*0.52, lambda a: shade(ouro, 0.7+0.45*max(0.0, math.sin(a))),
         z+relevo*0.8)  # aro interno fino
    # marcas cardeais pintadas, integradas ao aro (sem peca saliente)
    for k in range(4):
        a = k*math.pi/2 + 0.0
        dirx, diry = math.cos(a), math.sin(a)
        px, py = -diry, dirx
        for r0, r1, larg, cor in ((R*0.80, R*1.04, R*0.10, shade(ouro, 0.85)),
                                  (R*0.86, R*1.0, R*0.05, ouro_claro)):
            pc.quad(P(dirx*r0-px*larg, cy+diry*r0-py*larg, z+relevo*1.15),
                    P(dirx*r1-px*larg*0.6, cy+diry*r1-py*larg*0.6, z+relevo*1.15),
                    P(dirx*r1+px*larg*0.6, cy+diry*r1+py*larg*0.6, z+relevo*1.15),
                    P(dirx*r0+px*larg, cy+diry*r0+py*larg, z+relevo*1.15),
                    cor, pintura=True)
    # gema losango facetada pintada, nucleo branco pequeno
    g = R*0.34
    cima, baixo = P(0, cy+g, z+relevo*1.6), P(0, cy-g, z+relevo*1.6)
    esq, dir_ = P(-g*0.72, cy, z+relevo*1.6), P(g*0.72, cy, z+relevo*1.6)
    meio = P(0, cy, z+relevo*2.2)
    for p, q, f in ((cima, dir_, 1.25), (dir_, baixo, 0.75), (baixo, esq, 0.5), (esq, cima, 0.95)):
        pc.tri(meio, p, q, shade(COR["ciano"], f), brilho=True, pintura=True)
    disco(R*0.07, (1, 1, 1), z+relevo*2.4)

def pano(pc, grade, barra=True):
    # Tecido da toga pintado em blocos: grade de pontos (linhas de cima para
    # baixo), cada quadra com tom de dobra em bloco grande, crista clara,
    # vale em sombra, sem textura. Desenha dos dois lados (verso mais
    # escuro) e fecha a barra de baixo com faixa dourada pintada.
    if not TOGA_CFG.get("ativo", True):
        return
    base = COR.get("toga", (0.11, 0.26, 0.62))
    tons = [shade(base, f) for f in (1.30, 1.08, 0.80, 0.58)]
    onda = (0, 1, 2, 3, 2, 1)  # crista clara descendo ao vale, sem serrilha
    for r in range(len(grade)-1):
        for c in range(len(grade[r])-1):
            a, b = grade[r][c], grade[r][c+1]
            d, e = grade[r+1][c], grade[r+1][c+1]
            tom = tons[onda[(c + (1 if r > len(grade)//2 else 0)) % len(onda)]]
            if barra and r == len(grade)-2:
                # barra dourada fina so na ponta da ultima faixa, resto tecido
                m1 = tuple(a[i]+(d[i]-a[i])*0.68 for i in range(3))
                m2 = tuple(b[i]+(e[i]-b[i])*0.68 for i in range(3))
                pc.quad(a, b, m2, m1, tom, pintura=True)
                pc.quad(b, a, m1, m2, shade(tom, 0.55), pintura=True)
                ouro = COR["dourado"] if c % 2 == 0 else shade(COR["dourado"], 0.80)
                pc.quad(m1, m2, e, d, ouro, pintura=True)
                pc.quad(m2, m1, d, e, shade(ouro, 0.55), pintura=True)
                continue
            pc.quad(a, b, e, d, tom, pintura=True)
            pc.quad(b, a, d, e, shade(tom, 0.55), pintura=True)  # verso

def _deslocar_grade(grade, pivo):
    return [[(x-pivo[0], y-pivo[1], z-pivo[2]) for x, y, z in linha] for linha in grade]

def toga_ombro_costas(torso, pivo=(0, 0, 0)):
    # Manto da toga: cai do ombro esquerdo pela frente ao lado do peito
    # (sem cobrir o selo, que fica no centro) e painel largo nas costas
    # descendo ate abaixo da cintura, por tras dos pilares da esfera.
    if not TOGA_CFG.get("ativo", True):
        return
    # drapeado do ombro esquerdo: colunas do pescoco ate fora do ombro,
    # linhas do topo do ombro ate a barra diagonal na altura da cintura
    grade = []
    for r in range(6):
        f = r/5
        linha = []
        for c in range(6):
            g = c/5
            x = -0.22 - 0.42*g
            y_topo = 0.74 - 0.16*g*g
            y_barra = 0.30 - 0.34*g
            y = y_topo + (y_barra-y_topo)*f
            # tecido afastado: fica na frente do peito e do braco, sem
            # mergulhar no ombro. So recua um pouco na ponta de fora.
            z = 0.32 + TOGA_AFAST - 0.055*g*g \
                + 0.016*math.sin(g*9.0 + f*2.0)*(0.3+f)
            linha.append((x, y, z))
        grade.append(linha)
    pano(torso, _deslocar_grade(grade, pivo))
    # broche dourado prendendo o manto no ombro, junto ao pescoco
    cilindro(torso, (-0.24-pivo[0], 0.68-pivo[1], 0.31 + TOGA_AFAST-pivo[2]), 0.055, 0.035,
             COR["dourado"], lados=12, rx=math.pi/2)
    esfera(torso, (-0.24-pivo[0], 0.68-pivo[1], 0.335 + TOGA_AFAST-pivo[2]), 0.026, COR["ciano"],
           seg=8, aneis=6, brilho=True)
    # painel das costas afastado da pedra e mais estreito que os ombros:
    # dos ombros ate abaixo da cintura, dobras verticais, sem entrar no
    # torso nem nos bracos e sem encostar nos pilares do globo.
    grade = []
    for r in range(7):
        f = r/6
        linha = []
        for c in range(9):
            g = c/8
            x = -0.46 + 0.92*g
            y = 0.70 - 1.28*f + 0.05*math.sin(g*math.pi) - 0.10*f*abs(g-0.5)
            z = -0.305 - TOGA_AFAST - 0.075*f \
                + 0.018*math.sin(g*12.0 + f*1.5)*(0.25+f)
            linha.append((x, y, z))
        grade.append(linha)
    pano(torso, _deslocar_grade(grade, pivo))

def toga_cintura(quadril, pivo=(0, 0, 0)):
    # Faixa da toga na cintura em diagonal abaixo do selo, com a ponta do
    # tecido caindo na frente da coxa esquerda, fivela dourada livre.
    if not TOGA_CFG.get("ativo", True):
        return
    grade = []
    for r in range(4):
        f = r/3
        linha = []
        for c in range(9):
            g = c/8
            x = -0.42 + 0.84*g
            y = 0.20 + 0.14*g - 0.17*f
            curva = math.cos((g-0.5)*1.9)
            # faixa afastada da cintura e da fivela, mais no meio da frente
            z = 0.30*curva + TOGA_AFAST*max(0.25, curva) \
                + 0.014*math.sin(g*10.0)
            linha.append((x, y, z))
        grade.append(linha)
    pano(quadril, _deslocar_grade(grade, pivo))
    # ponta caindo: painel estreito com barra em ponta, dobras verticais
    grade = []
    for r in range(6):
        f = r/5
        linha = []
        for c in range(5):
            g = c/4
            x = -0.36 + 0.30*g + 0.03*f
            y = 0.10 - 0.46*f - 0.10*f*(1-abs(g-0.5)*2)
            # ponta caindo na frente da coxa, afastada da perna
            z = 0.29 + TOGA_AFAST + 0.04*f + 0.014*math.sin(g*9.0 + f*2.5)
            linha.append((x, y, z))
        grade.append(linha)
    pano(quadril, _deslocar_grade(grade, pivo))

def veio_organico(pc, pontos, cor=None, esp=None):
    # Veio pintado natural: linha principal torta com ramificacoes curtas
    # afinando, nunca zig-zag espelhado de circuito.
    cor = COR["ciano"] if cor is None else cor
    esp = float(ORG.get("veio", 0.02)) if esp is None else esp
    veio(pc, pontos, cor, esp=esp)
    for k in range(1, len(pontos)-1):
        x, y, z = pontos[k]
        sinal = 1 if k % 2 else -1
        ramo = [(x, y, z),
                (x+sinal*0.055, y-0.045, z-0.012),
                (x+sinal*0.085, y-0.105, z-0.025)]
        veio(pc, ramo, cor, esp=esp*0.62)

def rachadura_organica(pc, pontos, esp=None):
    esp = float(ORG.get("rachadura", 0.02)) if esp is None else esp
    rachadura(pc, pontos, esp=esp)
    for k in range(1, len(pontos)-1):
        x, y, z = pontos[k]
        sinal = -1 if k % 2 else 1
        rachadura(pc, [(x, y, z), (x+sinal*0.05, y+0.035, z-0.01),
                       (x+sinal*0.09, y+0.02, z-0.02)], esp=esp*0.65)

def placa(pc,centro,tam,cor,rx=0,ry=0,rz=0,topo=0.82):
    # Fragmento da borda do mapa em forma de placa: secao octogonal com
    # cantos cortados, facetas grandes de altura, base recuada e escura, ventre
    # saliente, faixa de contorno, chanfro grosso claro e topo quebrado.
    # As faces de canto sao bem escuras e funcionam como contorno pintado.
    forma=CFG.get("forma_falesia",{})
    corte=float(forma.get("corte_canto",0.34))
    quebra=float(forma.get("quebra_borda",0.055))
    w,h,d=(t/2 for t in tam)
    cw,cd=w*corte,d*corte
    secao=[(-w+cw,-d),(w-cw,-d),(w,-d+cd),(w,d-cd),
           (w-cw,d),(-w+cw,d),(-w,d-cd),(-w,-d+cd)]
    escala_topo=0.58+0.34*topo
    niveis=[(-0.50,0.88,0.62),(-0.12,1.03,0.88),(0.22,1.09,1.14),
            (0.42,0.90,1.00),(0.50,escala_topo,1.18)]
    aneis=[]
    for nivel,(fy,escala,tom) in enumerate(niveis):
        pts=[]
        for i,(x,z) in enumerate(secao):
            espelho=(0,1,2,3,3,2,1,0)[i]
            r1=_ruido(abs(centro[0]),centro[1],centro[2],tam[0],tam[1],nivel,espelho)
            r2=_ruido(centro[1],abs(centro[0]),tam[2],nivel,espelho,17)
            radial=escala*(1.0+(r1-0.5)*quebra*2.2)
            y=fy*h+(r2-0.5)*h*quebra*(1.5 if nivel>=4 else 0.55)
            q=rot((x*radial,y,z*radial),rx,ry,rz)
            pts.append(tuple(centro[k]+q[k] for k in range(3)))
        aneis.append(pts)
    for nivel in range(len(niveis)-1):
        tom=niveis[nivel][2]
        for i in range(8):
            j=(i+1)%8
            # Cantos escuros: contorno pintado grosso, igual a leitura da costa.
            fator=0.62 if i%2 else (1.04 if i in (0,4) else 0.88)
            pc.quad(aneis[nivel][j],aneis[nivel][i],aneis[nivel+1][i],aneis[nivel+1][j],shade(cor,tom*fator))
    # Topo em leque com centro alto, luz de cima e facetas alternadas.
    topo_q=rot((0,h*0.56,0),rx,ry,rz)
    centro_topo=tuple(centro[k]+topo_q[k] for k in range(3))
    for i in range(8):
        j=(i+1)%8
        pc.tri(centro_topo,aneis[-1][j],aneis[-1][i],shade(cor,1.22 if i%2==0 else 0.98))
    base_q=rot((0,-h*0.52,0),rx,ry,rz)
    centro_base=tuple(centro[k]+base_q[k] for k in range(3))
    for i in range(8):
        j=(i+1)%8
        pc.tri(centro_base,aneis[0][i],aneis[0][j],shade(cor,0.34))

# ------------------------------------------------------------------ o corpo
# Frente = +Z. Atlas forma grande limpa: malha continua por membro (loft de
# secao octogonal, topologia quad, bevel suave no perfil), poucas pecas,
# silhueta clara. Detalhe vai na pintura facetada, nao em geometria miuda.
# Corpo ~1,95 m, esfera do ceu alta atras da cabeca.
def rocha(pc, centro, raios, cor, semente=0, rx=0.0, ry=0.0, rz=0.0, seg=8, aneis=6):
    # Pedregulho limpo: poucos quads grandes, ruido minimo so para nao ler
    # esfera perfeita. Tom facetado por face faz o trabalho da pintura.
    def pt(i, j):
        th = i/seg*math.tau; ph = j/aneis*math.pi
        f = 0.972 + 0.055*_ruido(semente, i, j)
        y = math.cos(ph)
        y = math.copysign(abs(y)**0.72, y)  # topo e base achatados de pedra
        # superelipse: face principal larga e quina estreita, nao bola lisa
        hx, hz = math.cos(th), math.sin(th)
        hx = math.copysign(abs(hx)**0.70, hx)
        hz = math.copysign(abs(hz)**0.70, hz)
        p = (raios[0]*math.sin(ph)**0.85*hx*f,
             raios[1]*y,
             raios[2]*math.sin(ph)**0.85*hz*f)
        q = rot(p, rx, ry, rz)
        return tuple(centro[k]+q[k] for k in range(3))
    for i in range(seg):
        for j in range(aneis):
            f = 0.955 + 0.09*_ruido(semente+7, i, j)
            pc.quad(pt(i+1, j+1), pt(i, j+1), pt(i, j), pt(i+1, j), shade(cor, f))

def membro(pc, perfil, cor, lados=8, semente=0, corte=None):
    # Malha continua quad grande: loft de secao de quina iluminada. Anti-robo:
    # raio, corte e centro vagueiam por anel e por lado sem espelho, degrau de
    # estrato irregular, para a forma ler pedra assentada e nao tubo torneado.
    expandido = []
    for nivel, (y, rx_, rz_, dx, dz) in enumerate(perfil):
        estrato = 1.008 if nivel % 2 else 0.992
        if 0 < nivel < len(perfil)-1 and max(rx_, rz_) >= 0.16:
            salta = 0.010 + 0.008*_ruido(semente, nivel, 53)
            expandido.append((y-salta, rx_*1.016, rz_*1.013, dx, dz, 1.0))
            expandido.append((y+salta*0.8, rx_*0.994, rz_*0.996, dx, dz, estrato))
        else:
            expandido.append((y, rx_, rz_, dx, dz, estrato))
    aneis = []
    for nivel, (y, rx_, rz_, dx, dz, _tom) in enumerate(expandido):
        corte_nivel = None if corte is None else corte*(0.92+0.16*_ruido(semente, nivel, 59))
        if corte is None:
            corte_nivel = float(Q.get("corte_quina", 0.60))*(0.92+0.16*_ruido(semente, nivel, 59))
        vagueio_x = ( _ruido(semente, nivel, 61)-0.5)*0.018*ASSIM
        vagueio_z = (_ruido(semente, nivel, 67)-0.5)*0.014*ASSIM
        pts = []
        for i, (sx, sz) in enumerate(secao_quina(corte_nivel)):
            f = 0.978 + 0.044*_ruido(semente, nivel, i)
            # uma face pode avancar mais que a oposta: pedra, nao cilindro
            avanco = 1.0 + 0.018*math.sin(i*1.7 + semente*0.37 + nivel*0.9)*ASSIM
            pts.append((dx+vagueio_x+sx*rx_*f*avanco,
                        y+(_ruido(semente, i, nivel, 71)-0.5)*0.010*ASSIM,
                        dz+vagueio_z+sz*rz_*f))
        aneis.append(pts)
    for nivel in range(len(expandido)-1):
        tom = expandido[nivel][5]
        for i in range(8):
            j = (i+1) % 8
            f = tom*(0.965 + 0.07*_ruido(semente+13, nivel, i))
            pc.quad(aneis[nivel][j], aneis[nivel][i], aneis[nivel+1][i], aneis[nivel+1][j],
                    shade(cor, f))
    for nivel, sinal in ((0, -1), (len(expandido)-1, 1)):
        y, rx_, rz_, dx, dz, _tom = expandido[nivel]
        centro = (dx+(_ruido(semente, nivel, 73)-0.5)*0.03, y+sinal*0.02, dz)
        for i in range(8):
            j = (i+1) % 8
            if sinal > 0:
                pc.tri(centro, aneis[nivel][j], aneis[nivel][i], cor)
            else:
                pc.tri(centro, aneis[nivel][i], aneis[nivel][j], shade(cor, 0.9))

def montar():
    nos={}
    def no(nome,pai,pos):
        nos[nome]=[pai,pos,Peca()]; return nos[nome][2]

    quadril=no("quadril","raiz",(0.035*ASSIM,0.82,0))  # peso jogado para um lado
    # quadril e saia numa forma so, cinto pintado com fivela
    membro(quadril,[(-0.24,0.30,0.24,0.015,0.01),(-0.10,0.37,0.28,-0.01,0),
                    (0.06,0.34,0.27,0.01,0.01),(0.16,0.30,0.24,-0.02,0)],COR["arenito_escuro"],semente=3)
    # sem cinto-anel: faixa de pedra quebrada so na frente, fivela torta
    caixa(quadril,(-0.13,0.09,0.25),(0.30,0.11,0.09),COR["basalto"],rz=0.06,topo=0.8)
    caixa(quadril,(0.17,0.115,0.24),(0.26,0.09,0.09),COR["basalto"],rz=-0.09,topo=0.8)
    caixa(quadril,(0.025,0.115,0.29),(0.15,0.15,0.07),COR["dourado"],rz=-0.05,topo=0.85)
    rachadura_organica(quadril,[(-0.28,-0.02,0.24),(-0.20,-0.10,0.27),(-0.24,-0.20,0.23)])
    # Tecido em no proprio com pivo no alto: a fisica secundaria do jogo e do
    # visualizador gira a toga atras do corpo sem mover a pedra do quadril.
    toga_quadril = no("toga_quadril", "quadril", (0, 0.20, 0))
    toga_cintura(toga_quadril, (0, 0.20, 0))  # faixa diagonal e ponta, fivela livre

    torso=no("torso","quadril",(0,0.10,0))
    # torso continuo em V: cintura estreita, peito largo, ombros fechando
    # torso inclinado pelo peso da esfera: centro vagueia, peito nao e tubo
    membro(torso,[(-0.06,0.28,0.23,0.02,0),(0.12,0.33,0.25,-0.01,0.01),
                  (0.32,0.45,0.30,-0.035,0.02),(0.52,0.51,0.31,-0.02,0),
                  (0.66,0.42,0.27,0.015,-0.02),(0.74,0.26,0.20,0.03,-0.03)],
           COR["arenito"],semente=5)
    junta(torso,(0.025,0.70,-0.02),0.28,0.23,COR["arenito"],semente=7)  # pescoco
    # selo bussola embutido na malha do peito, relevo baixo e pintura
    # dourada (data/atlas_3d.json: selo_peito). Centro baixo para a barba
    # nao cobrir: topo do selo fica abaixo da ponta central da barba.
    selo_peito(torso, float(SELO_CFG.get("centro_y", 0.34)),
               float(SELO_CFG.get("z_face", 0.302)))
    veio_organico(torso,[(-0.38,0.10,0.21),(-0.29,0.24,0.27),(-0.34,0.39,0.25),(-0.27,0.52,0.22)])
    veio_organico(torso,[(0.40,0.58,0.19),(0.31,0.44,0.26),(0.37,0.29,0.24)])
    rachadura_organica(torso,[(0.24,0.62,0.24),(0.18,0.52,0.28),(0.23,0.43,0.27)])
    rachadura_organica(torso,[(-0.42,0.34,0.18),(-0.36,0.27,0.23),(-0.40,0.18,0.20)])
    toga_torso = no("toga_torso", "torso", (0, 0.70, 0))
    toga_ombro_costas(toga_torso, (0, 0.70, 0))  # manto e costas, selo livre

    cabeca=no("cabeca","torso",(0.035*ASSIM,0.80,0.05))  # cabeca fora do eixo, peso
    # cabeca continua: cranio, rosto e barba em cunha num perfil so
    membro(cabeca,[(-0.28,0.06,0.05,0.025,0.09),(-0.20,0.17,0.14,-0.01,0.09),
                   (-0.14,0.235,0.20,0.015,0.07),(0.02,0.265,0.23,-0.01,0.03),
                   (0.20,0.27,0.24,0.01,0),(0.36,0.225,0.21,-0.025,-0.03),
                   (0.46,0.13,0.12,0.02,-0.05)],COR["pedra"],semente=21,corte=0.36)
    # sobrancelha pesada e olhos ciano: pintura de leitura, nao peca miuda
    # sobrancelha de pedra desigual: um lado mais pesado e baixo que o outro
    caixa(cabeca,(-0.125,0.265,0.20),(0.21,0.085,0.12),COR["arenito_escuro"],rx=0.25,rz=0.16,topo=0.9)
    caixa(cabeca,(0.115,0.24,0.205),(0.19,0.075,0.12),COR["arenito_escuro"],rx=0.30,rz=-0.30,topo=0.9)
    caixa(cabeca,(-0.115,0.19,0.24),(0.12,0.05,0.03),COR["ciano"],rz=0.12,brilho=True)
    caixa(cabeca,(0.105,0.172,0.245),(0.105,0.045,0.03),COR["ciano"],rz=-0.24,brilho=True)
    caixa(cabeca,(0.012,0.11,0.25),(0.09,0.15,0.08),COR["pedra_clara"],rz=0.05,topo=0.6)  # nariz torto
    rachadura_organica(cabeca,[(-0.17,0.40,0.16),(-0.12,0.33,0.20),(-0.16,0.27,0.19)],esp=0.016)
    # barba clara em cunha sobre o perfil, separa rosto de barba na pintura
    membro(cabeca,[(-0.26,0.05,0.04,0.035,0.09),(-0.19,0.15,0.09,0.01,0.11),
                   (-0.12,0.21,0.11,-0.015,0.11),(-0.04,0.19,0.10,0.01,0.10)],
           COR["pedra_clara"],semente=31,corte=0.40)
    junta(cabeca,(0.01,-0.045,0.10),0.215,0.115,COR["pedra_clara"],altura=0.026,semente=33)  # barba
    # mechas da barba: tres pontas de pedra de comprimentos diferentes
    cone(cabeca,(-0.18,-0.18,0.16),0.078,0.18,COR["pedra_clara"],lados=6,rx=math.pi,rz=0.14)
    cone(cabeca,(0.02,-0.18,0.17),0.08,0.18,COR["pedra_clara"],lados=6,rx=math.pi,rz=-0.05)
    cone(cabeca,(0.18,-0.16,0.15),0.068,0.15,COR["pedra_clara"],lados=6,rx=math.pi,rz=-0.20)
    caixa(cabeca,(0.01,0.0,0.24),(0.15,0.03,0.03),COR["basalto"],rz=0.04)  # boca
    # cabelo de pedra varrido em mechas desiguais atras e dos lados do cranio
    rocha(cabeca,(-0.10,0.37,-0.14),(0.19,0.15,0.15),COR["arenito_escuro"],semente=28,rx=-0.3,rz=0.18)
    rocha(cabeca,(0.13,0.33,-0.16),(0.16,0.13,0.14),COR["arenito_escuro"],semente=29,rx=-0.22,rz=-0.24)
    cone(cabeca,(-0.27,0.14,-0.04),0.09,0.38,COR["arenito_escuro"],lados=6,rx=math.pi,rz=0.22)
    cone(cabeca,(0.27,0.19,-0.06),0.075,0.29,COR["arenito_escuro"],lados=6,rx=math.pi,rz=-0.30)
    cone(cabeca,(0.03,0.47,-0.10),0.09,0.24,COR["arenito_escuro"],lados=6,rx=-0.5,rz=0.12)

    # Bracos desiguais de proposito: esquerdo mais alto e macico, direito mais
    # baixo e comprido, como pedra que assentou torta. Nada espelhado.
    bracos = {
        "esq": dict(lado=-1, ombro_pos=(-0.52,0.615,0.01), escala=1.06, semente=41,
                    cotovelo_pos=(-0.19,-0.50,0.04), ante=0.96, punho=1.08),
        "dir": dict(lado=1, ombro_pos=(0.50,0.555,-0.01), escala=0.96, semente=97,
                    cotovelo_pos=(0.22,-0.55,0.01), ante=1.05, punho=0.94),
    }
    for nome, cfg in bracos.items():
        lado, esc, sem = cfg["lado"], cfg["escala"], cfg["semente"]
        ombro=no("ombro_"+nome,"torso",cfg["ombro_pos"])
        membro(ombro,[(-0.52,0.17*esc,0.17*esc,lado*0.20,0.02),(-0.36,0.22*esc,0.215*esc,lado*0.175,0.01),
                      (-0.14,0.27*esc,0.27*esc,lado*0.115,0),(0.08,0.325*esc,0.31*esc,lado*0.075,0),
                      (0.26,0.27*esc,0.26*esc,lado*0.045,-0.01),(0.36,0.15*esc,0.15*esc,lado*0.02,-0.02)],
               COR["arenito"],semente=sem)
        junta(ombro,(lado*0.07,0.17,0),0.305*esc,0.295*esc,COR["arenito"],semente=sem+1)
        junta(ombro,(cfg["cotovelo_pos"][0],-0.47,0.02),0.19*esc,0.19*esc,COR["arenito"],semente=sem+2)
        if nome == "esq":
            caixa(ombro,(lado*0.39,0.05,0.10),(0.06,0.19,0.22),COR["dourado"],rz=lado*0.28,topo=0.8)
            rachadura_organica(ombro,[(-0.34,0.28,0.20),(-0.27,0.16,0.26),(-0.33,0.04,0.22)])
        else:
            caixa(ombro,(lado*0.35,-0.04,0.12),(0.055,0.13,0.17),COR["dourado"],rz=lado*0.12,topo=0.8)
            rachadura_organica(ombro,[(0.30,0.20,0.22),(0.36,0.09,0.20),(0.31,-0.02,0.24)])
        veio_organico(ombro,[(lado*0.37,-0.08,0.15),(lado*0.28,-0.27,0.21),(lado*0.36,-0.45,0.15)])
        cotovelo=no("cotovelo_"+nome,"ombro_"+nome,cfg["cotovelo_pos"])
        ante = cfg["ante"]
        membro(cotovelo,[(-0.50*ante,0.20*esc,0.20*esc,lado*0.05,0.05),(-0.34*ante,0.26*esc,0.255*esc,lado*0.035,0.03),
                         (-0.14,0.27*esc,0.27*esc,lado*0.02,0.01),(0.04,0.20*esc,0.20*esc,0,-0.02),
                         (0.12,0.12*esc,0.12*esc,0,-0.03)],COR["arenito"],semente=sem+4)
        junta(cotovelo,(lado*0.05,-0.45*ante,0.05),0.215*esc,0.215*esc,COR["arenito"],semente=sem+5)
        veio_organico(cotovelo,[(lado*0.27,-0.06,0.15),(lado*0.17,-0.24,0.23),(lado*0.26,-0.40*ante,0.17)])
        punho=no("punho_"+nome,"cotovelo_"+nome,(lado*0.05,-0.50*ante,0.08))
        pe_esc = cfg["punho"]
        rocha(punho,(0,-0.13,0.02),(0.25*pe_esc,0.24*pe_esc,0.26*pe_esc),COR["arenito"],semente=sem+6)
        # sulcos dos dedos irregulares em espacamento e profundidade
        for i, (dx, dy, alt) in enumerate(((-0.115,-0.255,0.14),(-0.015,-0.275,0.11),(0.095,-0.245,0.15))):
            caixa(punho,(dx*pe_esc,dy*pe_esc,0.235*pe_esc),(0.033,alt,0.03),COR["basalto"],rx=0.35,rz=(i-1)*0.07)
        rocha(punho,(lado*-0.21*pe_esc,-0.20,0.13),(0.09,0.15,0.11),COR["arenito_escuro"],semente=sem+19,rz=lado*0.5)
        rachadura_organica(punho,[(lado*0.16,-0.02,0.22),(lado*0.10,-0.12,0.25),(lado*0.15,-0.22,0.21)],esp=0.017)

    # Pernas com peso: esquerda plantada e reta, direita avancada e flexionada.
    pernas = {
        "esq": dict(lado=-1, coxa_pos=(-0.26,-0.12,-0.01), escala=1.05, semente=71,
                    joelho_pos=(0.01,-0.37,0.0), pe_pos=(0,-0.40,0.0), pe_esc=1.06, pe_rz=0.05),
        "dir": dict(lado=1, coxa_pos=(0.23,-0.13,0.05), escala=0.95, semente=113,
                    joelho_pos=(-0.02,-0.34,0.06), pe_pos=(0.02,-0.41,0.03), pe_esc=0.93, pe_rz=-0.10),
    }
    for nome, cfg in pernas.items():
        lado, esc, sem = cfg["lado"], cfg["escala"], cfg["semente"]
        coxa=no("coxa_"+nome,"quadril",cfg["coxa_pos"])
        junta(quadril,(cfg["coxa_pos"][0],-0.15,cfg["coxa_pos"][2]),0.255*esc,0.26*esc,
              COR["arenito_escuro"],semente=sem)
        membro(coxa,[(-0.36,0.17*esc,0.18*esc,0.01*lado,0.02),(-0.20,0.22*esc,0.23*esc,0,0.01),
                     (0.02,0.245*esc,0.25*esc,-0.01*lado,0),(0.14,0.17*esc,0.18*esc,0,0)],
               COR["arenito"],semente=sem+1)
        junta(coxa,(cfg["joelho_pos"][0],-0.32,cfg["joelho_pos"][2]),0.19*esc,0.20*esc,
              COR["arenito"],semente=sem+2)
        joelho=no("joelho_"+nome,"coxa_"+nome,cfg["joelho_pos"])
        membro(joelho,[(-0.40,0.16*esc,0.17*esc,0,0),(-0.22,0.20*esc,0.21*esc,0.01*lado,0.01),
                       (-0.04,0.19*esc,0.20*esc,0,0.05),(0.08,0.13*esc,0.14*esc,0,0.04)],
               COR["arenito"],semente=sem+3)
        junta(joelho,(0,-0.36,0),0.175*esc,0.185*esc,COR["arenito"],semente=sem+4)
        veio_organico(joelho,[(lado*0.18,-0.08,0.13),(lado*0.11,-0.24,0.18),(lado*0.18,-0.37,0.12)])
        if nome == "dir":
            rachadura_organica(coxa,[(0.16,-0.02,0.20),(0.10,-0.14,0.23),(0.15,-0.25,0.19)])
        pe=no("pe_"+nome,"joelho_"+nome,cfg["pe_pos"])
        pe_esc = cfg["pe_esc"]
        rocha(pe,(0,-0.04,0.08),(0.21*pe_esc,0.10,0.31*pe_esc),COR["arenito_escuro"],
              semente=sem+5,rz=cfg["pe_rz"],ry=lado*0.07)
        for i, dx in enumerate((-0.075,0.065)):
            caixa(pe,(dx*pe_esc,-0.06,0.36*pe_esc),(0.03,0.10,0.06),COR["basalto"],rz=(i-0.5)*0.1)

    # Globo e orbita afastados atras da cabeca e com o centro acima dos
    # ombros (data/atlas_3d.json: globo). Os pilares sobem por tras do
    # painel da toga, sem atravessar o tecido nem a cabeca.
    globo_y = float(GLOBO_CFG.get("centro_y_torso_m", 1.34))
    globo_z = float(GLOBO_CFG.get("centro_z_torso_m", -0.83))
    globo_raio = float(GLOBO_CFG.get("raio_m", 0.44))
    suporte=no("suporte","torso",(0.02,0.54,-0.57))
    # pilares de pedra desiguais segurando a esfera, nao hastes de maquina
    membro(suporte,[(0.0,0.085,0.085,-0.34,0),(0.44,0.075,0.075,-0.315,0.01),
                    (0.86,0.06,0.06,-0.29,0)],COR["pedra"],semente=83)
    membro(suporte,[(-0.02,0.08,0.08,0.31,0),(0.40,0.07,0.07,0.33,-0.01),
                    (0.80,0.055,0.055,0.35,0)],COR["pedra"],semente=89)
    cilindro(suporte,(-0.34,0.82,0),0.09,0.08,COR["dourado"],lados=12,rz=math.pi/2)
    cilindro(suporte,(0.38,0.76,0),0.08,0.08,COR["dourado"],lados=12,rz=math.pi/2)
    rocha(suporte,(0,-0.06,-0.08),(0.34,0.14,0.16),COR["pedra"],semente=81)
    cilindro(suporte,(0,-0.06,-0.22),0.10,0.06,COR["dourado"],lados=14,rx=math.pi/2)

    esfera_no=no("esfera","suporte",(0.025,globo_y-0.54,globo_z+0.57))
    esfera(esfera_no,(0,0,0),globo_raio,COR["ceu"],seg=16,aneis=12)
    constelacoes=[[(-0.28,0.20,0.33),(-0.08,0.34,0.30),(0.14,0.26,0.37),(0.28,0.38,0.25)],
                  [(-0.36,-0.12,0.27),(-0.16,-0.28,0.34),(0.08,-0.18,0.40)],
                  [(-0.26,0.08,-0.38),(0.0,0.25,-0.38),(0.26,0.10,-0.37)],
                  [(0.41,0.16,-0.07),(0.42,-0.08,0.14),(0.33,-0.29,0.24)]]
    for linha in constelacoes:
        for p in linha:
            esfera(esfera_no,p,0.032,COR["ciano"],seg=7,aneis=5,brilho=True)
        veio(esfera_no,linha,COR["ciano"],esp=0.014,centro=(0,0,0))
    caixa(esfera_no,(-0.16,0.30,0.40),(0.035,0.22,0.02),COR["ciano"],brilho=True)
    caixa(esfera_no,(-0.16,0.30,0.40),(0.22,0.035,0.02),COR["ciano"],brilho=True)
    # aneis de orbita ao redor do globo afastado, sem fatiar a cabeca
    toro(esfera_no,(0,0,0),globo_raio+0.06,0.042,COR["dourado"],seg=28,lados=7,rx=math.pi/2-0.30,rz=0.16)
    toro(esfera_no,(0,0,0),globo_raio+0.09,0.034,COR["dourado_claro"],seg=28,lados=7,rx=0.55,ry=0.60)
    for lado in (-1,1):
        cilindro(esfera_no,(lado*(globo_raio+0.06),-0.10,0.10),0.09,0.08,COR["dourado"],lados=12,rz=math.pi/2)
    return nos

# ------------------------------------------------------------- animacoes
# cada clipe: duracao + {no: [(tempo, (rx, ry, rz), (dx, dy, dz)), ...]}
def clipes():
    S = math.sin
    idle = {"quadril": [(0, (0, 0, 0), (0, 0, 0)), (1.1, (0, 0, 0), (0, 0.018, 0)), (2.2, (0, 0, 0), (0, 0, 0))],
            "torso": [(0, (0.03, 0, 0.035), (0, 0, 0)), (1.1, (0.05, 0.04, 0.05), (0, 0, 0)), (2.2, (0.03, 0, 0.035), (0, 0, 0))],
            "cabeca": [(0, (0, -0.06, -0.045), (0, 0, 0)), (1.1, (0.03, 0.08, -0.02), (0, 0, 0)), (2.2, (0, -0.06, -0.045), (0, 0, 0))],
            "ombro_esq": [(0, (0.06, 0, 0.10), (0, 0, 0)), (1.1, (-0.04, 0, 0.13), (0, 0, 0)), (2.2, (0.06, 0, 0.10), (0, 0, 0))],
            "ombro_dir": [(0, (-0.04, 0, -0.10), (0, 0, 0)), (1.1, (0.06, 0, -0.13), (0, 0, 0)), (2.2, (-0.04, 0, -0.10), (0, 0, 0))],
            "cotovelo_esq": [(0, (-0.18, 0, 0.04), (0, 0, 0)), (2.2, (-0.22, 0, 0.04), (0, 0, 0))],
            "cotovelo_dir": [(0, (-0.34, 0, -0.03), (0, 0, 0)), (2.2, (-0.30, 0, -0.03), (0, 0, 0))],
            "esfera": [(0, (0, 0, 0), (0, 0, 0)), (2.2, (0, 0, 0), (0, 0.02, 0))]}
    def marcha(dur, amp, salto, inclina):
        ks = {}
        tempos = [0, dur/4, dur/2, 3*dur/4, dur]
        ks["quadril"] = [(t, (0, 0, 0.06*S(i*math.pi)), (0, salto*abs(S(i*math.pi/2)), 0))
                         for i, t in enumerate(tempos)]
        ks["torso"] = [(t, (inclina, 0.10*S(i*math.pi), 0), (0, 0, 0)) for i, t in enumerate(tempos)]
        ks["cabeca"] = [(t, (-inclina*0.6, -0.08*S(i*math.pi), 0), (0, 0, 0)) for i, t in enumerate(tempos)]
        for nome, fase in (("esq", 0), ("dir", 2)):
            ks["coxa_"+nome] = [(t, (amp*S((i+fase)*math.pi/2), 0, 0), (0, 0, 0)) for i, t in enumerate(tempos)]
            ks["joelho_"+nome] = [(t, (max(0.0, -amp*1.3*S((i+fase)*math.pi/2-0.6)), 0, 0), (0, 0, 0))
                                  for i, t in enumerate(tempos)]
            ks["ombro_"+nome] = [(t, (-amp*0.8*S((i+fase)*math.pi/2), 0, 0.12 if nome == "esq" else -0.12),
                                  (0, 0, 0)) for i, t in enumerate(tempos)]
            ks["cotovelo_"+nome] = [(0, (-0.45, 0, 0), (0, 0, 0)), (dur, (-0.45, 0, 0), (0, 0, 0))]
        ks["esfera"] = [(0, (0, 0, 0), (0, 0, 0)), (dur, (0, 0, 0), (0, 0, 0))]  # giro Y continuo e do runtime, sem teleporte no loop
        return ks
    # Soco com vontade, sentido conferido no visualizador em 16/12/2026:
    # a frente do modelo e +Z e o ombro direito fica em +X, entao no soco
    # direito a antecipacao gira quadril e tronco com ry POSITIVO (ombro
    # direito para tras, -Z) e o impacto gira com ry NEGATIVO (ombro
    # direito atravessa para a frente, +Z, cruzando para o centro). A
    # versao anterior tinha esse sinal trocado: o ombro avancava na
    # antecipacao, recuava no impacto e o punho terminava de lado
    # (x 1,55, z 0,53), lendo como soco de tras para frente. O braco de
    # guarda fica em guarda o tempo todo, sem avancar antes do soco.
    # Impacto visual em 0,20 s, casando com o atraso de dano 0,18 s do
    # balance (antes o punho so chegava em 0,30 s, depois do dano).
    # lado=1 direito, lado=-1 esquerdo.
    def soco(lado):
        bate = "dir" if lado > 0 else "esq"
        guarda = "esq" if lado > 0 else "dir"
        return {
            "quadril": [(0, (0, 0, 0), (0, 0, 0)),
                        (0.10, (0.04, 0.18*lado, 0.05*lado), (0, -0.035, -0.03)),
                        (0.20, (0.06, -0.22*lado, -0.06*lado), (0, -0.06, 0.10)),
                        (0.27, (0.06, -0.20*lado, -0.05*lado), (0, -0.055, 0.10)),
                        (0.50, (0, 0, 0), (0, 0, 0))],
            "torso": [(0, (0.03, 0, 0.02), (0, 0, 0)),
                      (0.10, (-0.06, 0.48*lado, 0.14*lado), (0, 0.01, -0.04)),
                      (0.20, (0.18, -0.42*lado, -0.16*lado), (0, -0.04, 0.10)),
                      (0.27, (0.17, -0.38*lado, -0.14*lado), (0, -0.035, 0.10)),
                      (0.50, (0.03, 0, 0.02), (0, 0, 0))],
            "cabeca": [(0, (0, 0, 0), (0, 0, 0)),
                       (0.10, (0.02, -0.32*lado, -0.06*lado), (0, 0, 0)),
                       (0.20, (0.16, 0.30*lado, 0.05*lado), (0, 0, 0)),
                       (0.50, (0, 0, 0), (0, 0, 0))],
            "ombro_"+bate: [(0, (0, 0, -0.10*lado), (0, 0, 0)),
                            (0.10, (0.95, 0.20*lado, -0.38*lado), (0, 0, 0)),
                            (0.20, (-1.78, -0.10*lado, -0.06*lado), (0, 0, 0)),
                            (0.27, (-1.74, -0.08*lado, -0.05*lado), (0, 0, 0)),
                            (0.50, (0, 0, -0.10*lado), (0, 0, 0))],
            "cotovelo_"+bate: [(0, (-0.30, 0, 0), (0, 0, 0)),
                               (0.10, (-1.70, 0, 0), (0, 0, 0)),
                               (0.20, (-0.04, 0, 0), (0, 0, 0)),
                               (0.27, (-0.06, 0, 0), (0, 0, 0)),
                               (0.50, (-0.30, 0, 0), (0, 0, 0))],
            "ombro_"+guarda: [(0, (0, 0, 0.10*lado), (0, 0, 0)),
                              (0.10, (0.18, 0, 0.30*lado), (0, 0, 0)),
                              (0.20, (0.48, 0, 0.36*lado), (0, 0, 0)),
                              (0.50, (0, 0, 0.10*lado), (0, 0, 0))],
            "cotovelo_"+guarda: [(0, (-0.30, 0, 0), (0, 0, 0)),
                                 (0.10, (-1.35, 0, 0), (0, 0, 0)),
                                 (0.20, (-1.10, 0, 0), (0, 0, 0)),
                                 (0.50, (-0.30, 0, 0), (0, 0, 0))],
            "coxa_"+bate: [(0, (0, 0, 0), (0, 0, 0)), (0.10, (0.28, 0, 0), (0, 0, 0)),
                           (0.20, (-0.38, 0, 0), (0, 0, 0)), (0.50, (0, 0, 0), (0, 0, 0))],
            "coxa_"+guarda: [(0, (0, 0, 0), (0, 0, 0)), (0.10, (-0.22, 0, 0), (0, 0, 0)),
                             (0.20, (0.30, 0, 0), (0, 0, 0)), (0.50, (0, 0, 0), (0, 0, 0))],
            "esfera": [(0, (0, 0, 0), (0, 0, 0)), (0.62, (0, 0, 0), (0, 0, 0))]}
    # Terceiro golpe: os dois bracos sobem juntos por cima da cabeca, o
    # corpo arqueia para tras e a marretada desce na frente com o tronco
    # dobrando e o quadril afundando. Dano em volta dele (skills_atlas.gd).
    marretada = {
        "quadril": [(0, (0, 0, 0), (0, 0, 0)), (0.24, (-0.10, 0, 0), (0, 0.07, -0.05)),
                    (0.42, (0.16, 0, 0), (0, -0.16, 0.07)), (0.54, (0.14, 0, 0), (0, -0.14, 0.07)),
                    (0.78, (0, 0, 0), (0, 0, 0))],
        "torso": [(0, (0.03, 0, 0.02), (0, 0, 0)), (0.24, (-0.42, 0, 0), (0, 0.05, -0.06)),
                  (0.42, (0.62, 0, 0), (0, -0.08, 0.12)), (0.54, (0.56, 0, 0), (0, -0.07, 0.11)),
                  (0.78, (0.03, 0, 0.02), (0, 0, 0))],
        "cabeca": [(0, (0, 0, 0), (0, 0, 0)), (0.24, (-0.55, 0, 0), (0, 0, 0)),
                   (0.42, (0.48, 0, 0), (0, 0, 0)), (0.78, (0, 0, 0), (0, 0, 0))],
        "ombro_esq": [(0, (0, 0, 0.10), (0, 0, 0)), (0.24, (-3.05, 0, 0.38), (0, 0, 0)),
                      (0.42, (-0.72, 0, 0.16), (0, 0, 0)), (0.54, (-0.78, 0, 0.16), (0, 0, 0)),
                      (0.78, (0, 0, 0.10), (0, 0, 0))],
        "ombro_dir": [(0, (0, 0, -0.10), (0, 0, 0)), (0.24, (-3.05, 0, -0.38), (0, 0, 0)),
                      (0.42, (-0.72, 0, -0.16), (0, 0, 0)), (0.54, (-0.78, 0, -0.16), (0, 0, 0)),
                      (0.78, (0, 0, -0.10), (0, 0, 0))],
        "cotovelo_esq": [(0, (-0.30, 0, 0), (0, 0, 0)), (0.24, (-0.35, 0, 0), (0, 0, 0)),
                         (0.42, (-0.10, 0, 0), (0, 0, 0)), (0.78, (-0.30, 0, 0), (0, 0, 0))],
        "cotovelo_dir": [(0, (-0.30, 0, 0), (0, 0, 0)), (0.24, (-0.35, 0, 0), (0, 0, 0)),
                         (0.42, (-0.10, 0, 0), (0, 0, 0)), (0.78, (-0.30, 0, 0), (0, 0, 0))],
        "coxa_esq": [(0, (0, 0, 0), (0, 0, 0)), (0.24, (0.18, 0, 0), (0, 0, 0)),
                     (0.42, (-0.42, 0, 0), (0, 0, 0)), (0.78, (0, 0, 0), (0, 0, 0))],
        "coxa_dir": [(0, (0, 0, 0), (0, 0, 0)), (0.24, (0.18, 0, 0), (0, 0, 0)),
                     (0.42, (-0.42, 0, 0), (0, 0, 0)), (0.78, (0, 0, 0), (0, 0, 0))],
        "joelho_esq": [(0, (0, 0, 0), (0, 0, 0)), (0.42, (0.65, 0, 0), (0, 0, 0)),
                       (0.78, (0, 0, 0), (0, 0, 0))],
        "joelho_dir": [(0, (0, 0, 0), (0, 0, 0)), (0.42, (0.65, 0, 0), (0, 0, 0)),
                       (0.78, (0, 0, 0), (0, 0, 0))],
        "esfera": [(0, (0, 0, 0), (0, 0, 0)), (0.24, (0, 0, 0), (0, 0.06, 0)),
                   (0.42, (0, 0, 0), (0, -0.05, 0)), (0.78, (0, 0, 0), (0, 0, 0))]}
    q = {"torso": [(0, (0, 0, 0), (0, 0, 0)), (0.25, (-0.18, 0, 0), (0, 0.04, 0)),
                   (0.45, (0.30, 0, 0), (0, -0.06, 0.05)), (0.8, (0.03, 0, 0), (0, 0, 0))],
         "ombro_esq": [(0, (0, 0, 0.10), (0, 0, 0)), (0.25, (-2.6, 0, 0.7), (0, 0, 0)),
                       (0.45, (-0.5, 0, 0.2), (0, 0, 0)), (0.8, (0, 0, 0.10), (0, 0, 0))],
         "ombro_dir": [(0, (0, 0, -0.10), (0, 0, 0)), (0.25, (-2.6, 0, -0.7), (0, 0, 0)),
                       (0.45, (-0.5, 0, -0.2), (0, 0, 0)), (0.8, (0, 0, -0.10), (0, 0, 0))],
         "cotovelo_esq": [(0, (-0.25, 0, 0), (0, 0, 0)), (0.25, (-0.4, 0, 0), (0, 0, 0)), (0.8, (-0.25, 0, 0), (0, 0, 0))],
         "cotovelo_dir": [(0, (-0.25, 0, 0), (0, 0, 0)), (0.25, (-0.4, 0, 0), (0, 0, 0)), (0.8, (-0.25, 0, 0), (0, 0, 0))],
         "esfera": [(0, (0, 0, 0), (0, 0.10, 0)), (0.45, (0, 0, 0), (0, 0.16, 0)), (0.8, (0, 0, 0), (0, 0, 0))]}
    # E Pilares do Firmamento: ele abre os bracos bem largos para tras,
    # bate as palmas na frente do peito (0,32 s, punhos se encostando) e
    # segura o impacto; a parede emerge no chao no instante da palma.
    e = {"torso": [(0, (0, 0, 0), (0, 0, 0)), (0.18, (-0.16, 0, 0), (0, 0.03, -0.03)),
                   (0.32, (0.24, 0, 0), (0, -0.04, 0.07)), (0.48, (0.18, 0, 0), (0, -0.03, 0.05)),
                   (0.85, (0.03, 0, 0), (0, 0, 0))],
         "cabeca": [(0, (0, 0, 0), (0, 0, 0)), (0.18, (-0.18, 0, 0), (0, 0, 0)),
                    (0.32, (0.22, 0, 0), (0, 0, 0)), (0.85, (0, 0, 0), (0, 0, 0))],
         "ombro_esq": [(0, (0, 0, 0.10), (0, 0, 0)), (0.18, (0.30, 0, -1.25), (0, 0, 0)),
                       (0.32, (-1.62, 0, 0.42), (0, 0, 0)), (0.48, (-1.58, 0, 0.40), (0, 0, 0)),
                       (0.85, (0, 0, 0.10), (0, 0, 0))],
         "ombro_dir": [(0, (0, 0, -0.10), (0, 0, 0)), (0.18, (0.30, 0, 1.25), (0, 0, 0)),
                       (0.32, (-1.76, 0, -0.42), (0, 0, 0)), (0.48, (-1.72, 0, -0.40), (0, 0, 0)),
                       (0.85, (0, 0, -0.10), (0, 0, 0))],
         "cotovelo_esq": [(0, (-0.25, 0, 0), (0, 0, 0)), (0.18, (-0.10, 0, -0.25), (0, 0, 0)),
                          (0.32, (-0.05, 0, 0.18), (0, 0, 0)), (0.48, (-0.05, 0, 0.16), (0, 0, 0)),
                          (0.85, (-0.25, 0, 0), (0, 0, 0))],
         "cotovelo_dir": [(0, (-0.25, 0, 0), (0, 0, 0)), (0.18, (-0.10, 0, 0.25), (0, 0, 0)),
                          (0.32, (-0.05, 0, -0.18), (0, 0, 0)), (0.48, (-0.05, 0, -0.16), (0, 0, 0)),
                          (0.85, (-0.25, 0, 0), (0, 0, 0))],
         "punho_esq": [(0, (0, 0, 0), (0, 0, 0)), (0.32, (0, 0, 0.55), (0, 0, 0)),
                       (0.48, (0, 0, 0.5), (0, 0, 0)), (0.85, (0, 0, 0), (0, 0, 0))],
         "punho_dir": [(0, (0, 0, 0), (0, 0, 0)), (0.32, (0, 0, -0.55), (0, 0, 0)),
                       (0.48, (0, 0, -0.5), (0, 0, 0)), (0.85, (0, 0, 0), (0, 0, 0))],
         "quadril": [(0, (0, 0, 0), (0, 0, 0)), (0.18, (0, 0, 0), (0, 0.04, -0.02)),
                     (0.32, (0, 0, 0), (0, -0.08, 0.05)), (0.85, (0, 0, 0), (0, 0, 0))],
         "esfera": [(0, (0, 0, 0), (0, 0, 0)), (0.32, (0, 0, 0), (0, 0.10, 0)),
                    (0.85, (0, 0, 0), (0, 0, 0))]}
    # Ult Queda do Firmamento: o braco direito sobe alcancando o ceu e
    # segura a gravidade, o corpo arqueia e o globo sobe junto. Depois o
    # braco desce na frente puxando tudo para baixo, o tronco dobra, o
    # quadril afunda e o planeta cai no impacto (0,95 s do clipe).
    ult = {"quadril": [(0, (0, 0, 0), (0, 0, 0)), (0.55, (-0.12, -0.10, 0.06), (0, 0.09, -0.05)),
                       (0.95, (0.18, 0.12, -0.07), (0, -0.15, 0.09)),
                       (1.10, (0.15, 0.18, -0.06), (0, -0.12, 0.08)), (1.5, (0, 0, 0), (0, 0, 0))],
           "torso": [(0, (0.03, 0, 0.02), (0, 0, 0)), (0.55, (-0.48, -0.22, 0.18), (0, 0.06, -0.07)),
                     (0.95, (0.66, 0.26, -0.20), (0, -0.08, 0.13)),
                     (1.10, (0.58, 0.36, -0.17), (0, -0.07, 0.12)), (1.5, (0.03, 0, 0.02), (0, 0, 0))],
           "cabeca": [(0, (0, 0, 0), (0, 0, 0)), (0.55, (-0.62, -0.25, 0), (0, 0, 0)),
                      (0.95, (0.52, 0.20, 0), (0, 0, 0)), (1.5, (0, 0, 0), (0, 0, 0))],
           "ombro_dir": [(0, (0, 0, -0.10), (0, 0, 0)), (0.55, (-3.10, -0.20, -0.30), (0, 0, 0)),
                         (0.95, (-0.55, 0.25, 0.18), (0, 0, 0)),
                         (1.10, (-0.62, 0.22, 0.16), (0, 0, 0)), (1.5, (0, 0, -0.10), (0, 0, 0))],
           "cotovelo_dir": [(0, (-0.30, 0, 0), (0, 0, 0)), (0.55, (-0.12, 0, 0), (0, 0, 0)),
                            (0.95, (-0.35, 0, 0), (0, 0, 0)), (1.5, (-0.30, 0, 0), (0, 0, 0))],
           "ombro_esq": [(0, (0, 0, 0.10), (0, 0, 0)), (0.55, (0.85, 0, 0.65), (0, 0, 0)),
                         (0.95, (-1.15, 0, 0.35), (0, 0, 0)), (1.5, (0, 0, 0.10), (0, 0, 0))],
           "cotovelo_esq": [(0, (-0.30, 0, 0), (0, 0, 0)), (0.55, (-1.20, 0, 0), (0, 0, 0)),
                            (0.95, (-0.45, 0, 0), (0, 0, 0)), (1.5, (-0.30, 0, 0), (0, 0, 0))],
           "coxa_esq": [(0, (0, 0, 0), (0, 0, 0)), (0.55, (0.22, 0, 0), (0, 0, 0)),
                        (0.95, (-0.45, 0, 0), (0, 0, 0)), (1.5, (0, 0, 0), (0, 0, 0))],
           "coxa_dir": [(0, (0, 0, 0), (0, 0, 0)), (0.55, (-0.18, 0, 0), (0, 0, 0)),
                        (0.95, (0.38, 0, 0), (0, 0, 0)), (1.5, (0, 0, 0), (0, 0, 0))],
           "joelho_esq": [(0, (0, 0, 0), (0, 0, 0)), (0.95, (0.70, 0, 0), (0, 0, 0)),
                          (1.5, (0, 0, 0), (0, 0, 0))],
           "joelho_dir": [(0, (0, 0, 0), (0, 0, 0)), (0.95, (0.55, 0, 0), (0, 0, 0)),
                          (1.5, (0, 0, 0), (0, 0, 0))],
           "esfera": [(0, (0, 0, 0), (0, 0.05, 0)), (0.55, (0, 0, 0), (0, 0.30, 0)),
                      (0.95, (0, 0, 0), (0, -0.10, 0)), (1.5, (0, 0, 0), (0, 0, 0))]}
    dash = marcha(0.5, 0.85, 0.03, 0.42)
    dash["ombro_esq"] = [(0, (-1.5, 0, 0.35), (0, 0, 0)), (0.5, (-1.5, 0, 0.35), (0, 0, 0))]
    dash["ombro_dir"] = [(0, (-1.5, 0, -0.35), (0, 0, 0)), (0.5, (-1.5, 0, -0.35), (0, 0, 0))]
    hurt = {"torso": [(0, (0, 0, 0), (0, 0, 0)), (0.1, (-0.22, 0.2, 0), (0, 0, -0.05)), (0.35, (0.03, 0, 0), (0, 0, 0))],
            "cabeca": [(0, (0, 0, 0), (0, 0, 0)), (0.1, (-0.3, 0, 0), (0, 0, 0)), (0.35, (0, 0, 0), (0, 0, 0))]}
    # Morte: as pedras se soltam e caem em blocos com peso (pedido de
    # Christopher). Cada peca do corpo e um no proprio, entao o clipe
    # desmonta braco, ombro, peito, cabeca e perna em tempos diferentes,
    # esfera azul cai atras, toga cai junto. Numeros em data/atlas_3d.json
    # bloco morte. Sem loop: respawn volta ao idle e remonta limpo.
    M = CFG.get("morte", {})
    dur_m = float(M.get("duracao_s", 1.6))
    q_quad = float(M.get("queda_quadril_m", 0.55))
    af_braco = float(M.get("afastamento_bracos_m", 0.45))
    q_cab = float(M.get("queda_cabeca_m", 0.55))
    q_esf = float(M.get("queda_esfera_m", 1.15))
    q_toga = float(M.get("queda_toga_m", 0.5))
    def solta(rot_fim, pos_fim, t_solta=0.35, tremor=(0.03, 0, 0.02)):
        # segura, treme rachando, solta caindo, bate no chao e assenta
        return [(0, (0, 0, 0), (0, 0, 0)),
                (t_solta, tremor, (0, -0.02, 0)),
                (dur_m * 0.68, tuple(r * 0.82 for r in rot_fim),
                 tuple(p * 0.86 for p in pos_fim)),
                (dur_m * 0.86, tuple(r * 1.04 for r in rot_fim),
                 (pos_fim[0], pos_fim[1] + 0.035, pos_fim[2])),
                (dur_m, rot_fim, pos_fim)]
    die = {
        "quadril": solta((0.16, 0, 0.14), (0, -q_quad, -0.06), 0.30),
        "torso": solta((0.38, 0.10, -0.12), (0.05, -0.14, -0.12), 0.38),
        "cabeca": solta((0.45, 0.3, 1.15), (0.52, -q_cab, 0.22), 0.45),
        "ombro_esq": solta((0.2, 0, 0.95), (-af_braco, -0.28, 0.12), 0.34),
        "cotovelo_esq": solta((-0.4, 0, 0.75), (-0.28, -0.22, 0.14), 0.42),
        "punho_esq": solta((0.5, 0.4, 0.6), (-0.18, -0.18, 0.18), 0.50),
        "ombro_dir": solta((-0.15, 0, -0.9), (af_braco, -0.26, -0.04), 0.40),
        "cotovelo_dir": solta((0.45, 0, -0.7), (0.26, -0.20, 0.10), 0.48),
        "punho_dir": solta((-0.5, -0.4, -0.55), (0.16, -0.16, 0.16), 0.55),
        "coxa_esq": solta((0.12, 0, 0.42), (-0.24, 0.16, 0.06), 0.36),
        "joelho_esq": solta((-0.85, 0, 0.25), (-0.14, 0.04, 0.10), 0.44),
        "pe_esq": solta((0.3, 0.5, 0.4), (-0.20, -0.02, 0.14), 0.52),
        "coxa_dir": solta((-0.08, 0, -0.40), (0.22, 0.18, -0.04), 0.42),
        "joelho_dir": solta((-0.75, 0, -0.2), (0.13, 0.05, 0.08), 0.50),
        "pe_dir": solta((-0.25, -0.45, -0.35), (0.18, -0.02, 0.12), 0.57),
        "toga_torso": solta((0.45, 0.1, 0.25), (0.10, -q_toga, 0.18), 0.46),
        "toga_quadril": solta((0.35, -0.15, -0.3), (-0.08, -0.38, 0.14), 0.50),
        "suporte": solta((1.25, 0, 0.3), (0.0, -0.45, -0.10), 0.44),
        "esfera": solta((0.3, 0, 0.4), (0.68, -q_esf, 0.55), 0.40),
    }
    return {"idle": (2.2, idle), "walk": (1.0, marcha(1.0, 0.45, 0.02, 0.10)),
            "run": (0.72, marcha(0.72, 0.70, 0.05, 0.22)),
            "attack": (0.62, soco(1)), "attack_dir": (0.62, soco(1)),
            "attack_esq": (0.62, soco(-1)), "attack_marretada": (0.78, marretada),
            "q": (0.8, q), "e": (0.85, e), "ult": (1.5, ult), "dash": (0.5, dash),
            "hurt": (0.35, hurt), "die": (dur_m, die)}

def quat(rx, ry, rz):
    cx, sx = math.cos(rx/2), math.sin(rx/2)
    cy, sy = math.cos(ry/2), math.sin(ry/2)
    cz, sz = math.cos(rz/2), math.sin(rz/2)
    return (sx*cy*cz+cx*sy*sz, cx*sy*cz-sx*cy*sz, cx*cy*sz+sx*sy*cz, cx*cy*cz-sx*sy*sz)

def gerar():
    nos = montar()
    ordem = ["raiz"] + list(nos.keys())
    indice = {n: i for i, n in enumerate(ordem)}
    filhos = {n: [] for n in ordem}
    for n, (pai, pos, pc) in nos.items():
        filhos[pai].append(n)
    binario = bytearray(); vistas = []; acessores = []
    def guardar(dados, tipo, comp, ncomp):
        while len(binario) % 4:
            binario.append(0)
        ini = len(binario); binario.extend(dados)
        vistas.append({"buffer": 0, "byteOffset": ini, "byteLength": len(dados)})
        acc = {"bufferView": len(vistas)-1, "componentType": comp, "count": len(dados)//(4*ncomp), "type": tipo}
        acessores.append(acc)
        return len(acessores)-1
    def acc_vec3(vetor, com_limites=False):
        dados = b"".join(struct.pack("<3f", *p) for p in vetor)
        a = guardar(dados, "VEC3", 5126, 3)
        if com_limites:
            acessores[a]["min"] = [min(p[i] for p in vetor) for i in range(3)]
            acessores[a]["max"] = [max(p[i] for p in vetor) for i in range(3)]
        return a
    # cor vira material proprio por tom (baseColorFactor): o importador do
    # Godot nao liga cor de vertice como albedo sozinho, material sempre le.
    materiais = []
    mat_indice = {}
    def material_de(cor, brilho):
        chave = (cor, brilho)
        if chave not in mat_indice:
            mat_indice[chave] = len(materiais)
            m = {"name": ("brilho_" if brilho else "pedra_") + "_".join(str(int(c*255)) for c in cor),
                 "pbrMetallicRoughness": {"baseColorFactor": [cor[0], cor[1], cor[2], 1.0],
                                          "metallicFactor": 0.0,
                                          "roughnessFactor": 0.4 if brilho else 0.92}}
            if brilho:
                m["emissiveFactor"] = [cor[0]*0.75, cor[1]*0.75, cor[2]*0.75]
            materiais.append(m)
        return mat_indice[chave]
    malhas = []
    for n in ordem[1:]:
        pc = nos[n][2]
        grupos = {}
        for pos, col, nor, brilho in ((pc.pos, pc.col, pc.nor, False), (pc.glow_pos, pc.glow_col, pc.glow_nor, True)):
            for i in range(0, len(pos), 3):
                chave = (col[i], brilho)
                g = grupos.setdefault(chave, ([], []))
                g[0].extend(pos[i:i+3])
                g[1].extend(nor[i:i+3])
        prims = []
        for (cor, brilho), (pos, nor) in sorted(grupos.items()):
            prims.append({"attributes": {"POSITION": acc_vec3(pos, True),
                                         "NORMAL": acc_vec3(nor)},
                          "material": material_de(cor, brilho)})
        malhas.append({"name": n, "primitives": prims})
    nos_gl = [{"name": "raiz", "children": [indice[f] for f in filhos["raiz"]]}]
    for i, n in enumerate(ordem[1:]):
        pai, pos, pc = nos[n]
        nd = {"name": n, "translation": list(pos), "mesh": i}
        if filhos[n]:
            nd["children"] = [indice[f] for f in filhos[n]]
        nos_gl.append(nd)
    anims = []
    for nome, (dur, canais) in clipes().items():
        samplers, chans = [], []
        for no_nome, chaves in canais.items():
            tempos = [k[0] for k in chaves]
            dados_t = b"".join(struct.pack("<f", t) for t in tempos)
            at = guardar(dados_t, "SCALAR", 5126, 1)
            acessores[at]["min"] = [min(tempos)]; acessores[at]["max"] = [max(tempos)]
            rots = [quat(*k[1]) for k in chaves]
            dados_r = b"".join(struct.pack("<4f", *q) for q in rots)
            ar = guardar(dados_r, "VEC4", 5126, 4)
            samplers.append({"input": at, "output": ar, "interpolation": "LINEAR"})
            chans.append({"sampler": len(samplers)-1,
                          "target": {"node": indice[no_nome], "path": "rotation"}})
            base = nos[no_nome][1]
            poss = [tuple(base[i]+k[2][i] for i in range(3)) for k in chaves]
            ap = acc_vec3(poss)
            samplers.append({"input": at, "output": ap, "interpolation": "LINEAR"})
            chans.append({"sampler": len(samplers)-1,
                          "target": {"node": indice[no_nome], "path": "translation"}})
        anims.append({"name": nome, "samplers": samplers, "channels": chans})
    gltf = {"asset": {"version": "2.0", "generator": "gerar_atlas_3d.py (Arena of Ascendants)"},
            "scene": 0, "scenes": [{"nodes": [0]}],
            "nodes": nos_gl, "meshes": malhas, "animations": anims,
            "materials": materiais,
            "buffers": [{"byteLength": len(binario)}],
            "bufferViews": vistas, "accessors": acessores}
    js = json.dumps(gltf).encode()
    while len(js) % 4:
        js += b" "
    while len(binario) % 4:
        binario.append(0)
    destino = os.path.join(RAIZ, "assets/atlas/3d/atlas.glb")
    os.makedirs(os.path.dirname(destino), exist_ok=True)
    with open(destino, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 12+8+len(js)+8+len(binario)))
        f.write(struct.pack("<I4s", len(js), b"JSON")); f.write(js)
        f.write(struct.pack("<I4s", len(binario), b"BIN\x00")); f.write(binario)
    tris = sum(len(nos[n][2].pos)//3 + len(nos[n][2].glow_pos)//3 for n in nos)
    print("atlas.glb:", os.path.getsize(destino), "bytes,", tris, "triangulos,", len(anims), "clipes")

if __name__ == "__main__":
    gerar()
