#!/usr/bin/env python3
# Aion polido, direcao de Christopher em 16/12/2026: nem tudo e bloco 3D,
# muito se faz na pintura. Geometria so silhueta, volume grande e o que le
# de lado e de costas. Olho, sobrancelha separada, fio de cabelo e barba,
# dobra e costura do casaco, brilho do relogio e detalhe da luva vem da
# textura pintada a mao assets/aion/3d/pintura_aion.png, UV organico por
# peca, editavel trocando o arquivo. Pintura procedural proibida por
# Christopher em 16/12/2026: nenhum gerador de pintura neste pacote. Cabelo e barba
# sao mechas com volume e ponta afiada, metodo reutilizavel nos outros
# bonecos. Mantem esqueleto, clipes e nomes de malha do GLB atual
# (Aion_espada_ponteiro, Aion_anel_costas, ossos hand.L/hand.R), entao aura,
# lancas, circulos das maos e animacoes continuam funcionando sem codigo novo.
# Mao direita, grip e espada comprida do pacote aion-maos-espada intactos.
# Uso: python3 ferramentas/gerar_aion_3d.py [glb_base] [glb_saida]
import json, math, os, struct, sys
from collections import defaultdict
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from uv_aion import uv_ilha

BASE = sys.argv[1] if len(sys.argv) > 1 else "assets/aion/3d/aion.glb"
SAIDA = sys.argv[2] if len(sys.argv) > 2 else BASE

def hx(s): return tuple(int(s[i:i+2], 16)/255 for i in (0, 2, 4))
# Paleta da sheet oficial
NAVY   = hx("1b2148")  # casaco azul royal fundo
ROYAL  = hx("27316f")
VIOLET = hx("3a2a5e")
IVORY  = hx("f2ddba")  # paineis marfim
GOLD   = hx("e8a81f")
GOLD_D = hx("c47f16")
CREAM  = hx("ffe9a8")
SKIN   = hx("e8b08a")
HAIR   = hx("3a2418")
BEARD  = hx("4a382a")
WHITE  = hx("f4f1ea")
DARK   = hx("1c1a26")  # luva, bota
GLOVE  = hx("37304d")  # dedos, separa da palma escura
BROWN  = hx("4a2f1d")
CYAN   = hx("5fe3f5")
SAND   = hx("ffd76a")
HAIR_L = hx("5d3a20")
HAIR_D = hx("2a180e")
GREY   = hx("9a8a76")
AMBER  = hx("b06a1e")
EYE_W  = hx("fff6e8")
PUPIL  = hx("14100e")

# Cor base chapada por face: luz e sombra vem da pintura handpainted
# no UV organico, nunca de variacao procedural por face.
def pintar(cor, n, centro):
    return cor

class Parte:
    """Triangulos com cor pintada por face, um osso so (peso 1)."""
    def __init__(self, nome, osso):
        self.nome, self.osso = nome, osso
        self.tris = []  # (a,b,c,cor_pintada)
    def tri(self, a, b, c, cor, plano=False, uv=None, pesos=None):
        u = [b[i]-a[i] for i in range(3)]; v = [c[i]-a[i] for i in range(3)]
        n = (u[1]*v[2]-u[2]*v[1], u[2]*v[0]-u[0]*v[2], u[0]*v[1]-u[1]*v[0])
        l = math.sqrt(sum(x*x for x in n)) or 1.0
        n = tuple(x/l for x in n)
        centro = tuple(sum(q[i] for q in (a, b, c))/3 for i in range(3))
        self.tris.append((a, b, c, cor if plano else pintar(cor, n, centro), n,
                          cor, uv, pesos))
    def quad(self, a, b, c, d, cor, plano=False, uv=None, pesos=None):
        if uv: self.tri(a, b, c, cor, plano, (uv[0], uv[1], uv[2]),
                        (pesos[0], pesos[1], pesos[2]) if pesos else None)
        else: self.tri(a, b, c, cor, plano, None,
                       (pesos[0], pesos[1], pesos[2]) if pesos else None)
        if uv: self.tri(a, c, d, cor, plano, (uv[0], uv[2], uv[3]),
                        (pesos[0], pesos[2], pesos[3]) if pesos else None)
        else: self.tri(a, c, d, cor, plano, None,
                       (pesos[0], pesos[2], pesos[3]) if pesos else None)

def rot(p, rx=0.0, ry=0.0, rz=0.0):
    x, y, z = p
    if rx: y, z = y*math.cos(rx)-z*math.sin(rx), y*math.sin(rx)+z*math.cos(rx)
    if ry: x, z = x*math.cos(ry)+z*math.sin(ry), -x*math.sin(ry)+z*math.cos(ry)
    if rz: x, y = x*math.cos(rz)-y*math.sin(rz), x*math.sin(rz)+y*math.cos(rz)
    return (x, y, z)

SECAO = [(0.45,1),(0.0,1.05),(-0.45,1),(-0.85,0.78),(-1,0.35),(-1.03,0.0),
         (-1,-0.35),(-0.85,-0.78),(-0.45,-1),(0.0,-1.05),(0.45,-1),(0.85,-0.78),
         (1,-0.35),(1.03,0.0),(1,0.35),(0.85,0.78)]

def loft(pc, aneis, cor, tampa_ini=True, tampa_fim=True):
    """aneis: lista de (centro, raio_x, raio_z) ao longo de Y, ou
    (centro, raio_y, raio_z, 'x') ao longo de X. Quad limpo, secao octogonal."""
    pts = []
    for anel in aneis:
        c, rx_, rz_ = anel[:3]
        eixo_x = len(anel) > 3
        anel_pts = []
        for sx, sz in SECAO:
            if eixo_x: anel_pts.append((c[0], c[1]+sx*rx_, c[2]+sz*rz_))
            else:      anel_pts.append((c[0]+sx*rx_, c[1], c[2]+sz*rz_))
        pts.append(anel_pts)
    for k in range(len(pts)-1):
        for i in range(len(SECAO)):
            j = (i+1) % len(SECAO)
            pc.quad(pts[k][j], pts[k][i], pts[k+1][i], pts[k+1][j], cor)
    if tampa_ini:
        c = aneis[0][0]
        for i in range(len(SECAO)):
            j = (i+1) % len(SECAO)
            pc.tri(c, pts[0][i], pts[0][j], cor)
    if tampa_fim:
        c = aneis[-1][0]
        for i in range(len(SECAO)):
            j = (i+1) % len(SECAO)
            pc.tri(c, pts[-1][j], pts[-1][i], cor)

def caixa(pc, centro, tam, cor, rx=0.0, ry=0.0, rz=0.0, plano=False):
    w, h, d = (t/2 for t in tam)
    base = [(-w,-h,-d),(w,-h,-d),(w,-h,d),(-w,-h,d)]
    v = [tuple(centro[i]+q[i] for i in range(3))
         for q in [rot(p, rx, ry, rz) for p in base+[(x, h, z) for x, _, z in base]]]
    for i in range(4):
        j = (i+1) % 4
        pc.quad(v[j], v[i], v[i+4], v[j+4], cor, plano)
    pc.quad(v[7], v[6], v[5], v[4], cor, plano)
    pc.quad(v[0], v[1], v[2], v[3], cor, plano)

def painel(pc, poligono_xy, z, espessura, cor):
    """Painel de tecido: poligono no plano XY extrudado em z, com quina."""
    frente = [(x, y, z+espessura/2) for x, y in poligono_xy]
    tras = [(x, y, z-espessura/2) for x, y in poligono_xy]
    n = len(poligono_xy)
    for i in range(1, n-1):
        pc.tri(frente[0], frente[i], frente[i+1], cor)
        pc.tri(tras[0], tras[i+1], tras[i], cor)
    for i in range(n):
        j = (i+1) % n
        pc.quad(tras[j], tras[i], frente[i], frente[j], cor)

def anel(pc, centro, r_in, r_out, espessura, cor, seg=16, plano=False):
    """Anel no plano XY (relogio de frente/costas)."""
    for i in range(seg):
        a0, a1 = 2*math.pi*i/seg, 2*math.pi*(i+1)/seg
        def P(r, a, dz): return (centro[0]+r*math.cos(a), centro[1]+r*math.sin(a), centro[2]+dz)
        e = espessura/2
        pc.quad(P(r_in,a0,e), P(r_out,a0,e), P(r_out,a1,e), P(r_in,a1,e), cor, plano)
        pc.quad(P(r_out,a0,-e), P(r_in,a0,-e), P(r_in,a1,-e), P(r_out,a1,-e), cor, plano)
        pc.quad(P(r_out,a0,e), P(r_out,a0,-e), P(r_out,a1,-e), P(r_out,a1,e), cor, plano)
        pc.quad(P(r_in,a0,-e), P(r_in,a0,e), P(r_in,a1,e), P(r_in,a1,-e), cor, plano)

def disco(pc, centro, r, espessura, cor, seg=16, plano=False):
    e = espessura/2
    cf = (centro[0], centro[1], centro[2]+e); ct = (centro[0], centro[1], centro[2]-e)
    for i in range(seg):
        a0, a1 = 2*math.pi*i/seg, 2*math.pi*(i+1)/seg
        p0 = (centro[0]+r*math.cos(a0), centro[1]+r*math.sin(a0))
        p1 = (centro[0]+r*math.cos(a1), centro[1]+r*math.sin(a1))
        pc.tri(cf, (p0[0],p0[1],centro[2]+e), (p1[0],p1[1],centro[2]+e), cor, plano)
        pc.tri(ct, (p1[0],p1[1],centro[2]-e), (p0[0],p0[1],centro[2]-e), cor, plano)
        pc.quad((p0[0],p0[1],centro[2]+e), (p0[0],p0[1],centro[2]-e),
                (p1[0],p1[1],centro[2]-e), (p1[0],p1[1],centro[2]+e), cor, plano)

def estrela(pc, centro, r_out, r_in, espessura, cor, pontas=8, giro=0.0):
    pol = []
    for i in range(pontas*2):
        a = giro + math.pi*i/pontas
        r = r_out if i % 2 == 0 else r_in
        pol.append((centro[0]+r*math.cos(a), centro[1]+r*math.sin(a)))
    painel(pc, pol, centro[2], espessura, cor)

def espinho(pc, base, ponta, largura, cor):
    """Ponta de cabelo/barba/lanca: piramide quad."""
    d = [ponta[i]-base[i] for i in range(3)]
    eixo = (0,0,1) if abs(d[2]) < 0.8*math.sqrt(sum(x*x for x in d)) else (1,0,0)
    u = (d[1]*eixo[2]-d[2]*eixo[1], d[2]*eixo[0]-d[0]*eixo[2], d[0]*eixo[1]-d[1]*eixo[0])
    l = math.sqrt(sum(x*x for x in u)) or 1; u = tuple(x/l*largura for x in u)
    v = (d[1]*u[2]-d[2]*u[1], d[2]*u[0]-d[0]*u[2], d[0]*u[1]-d[1]*u[0])
    l = math.sqrt(sum(x*x for x in v)) or 1; v = tuple(x/l*largura for x in v)
    cantos = [tuple(base[i]+s1*u[i]+s2*v[i] for i in range(3))
              for s1, s2 in ((1,1),(-1,1),(-1,-1),(1,-1))]
    for i in range(4):
        pc.tri(cantos[i], cantos[(i+1)%4], ponta, cor)
    pc.quad(cantos[3], cantos[2], cantos[1], cantos[0], cor)


def segmento(pc, a, b, largura, cor, largura_fim=None, pesos=None):
    """Trecho de dedo: prisma quad de a ate b, afunilando se pedido."""
    d=[b[i]-a[i] for i in range(3)]
    eixo=(0,0,1) if abs(d[2])<0.8*math.sqrt(sum(x*x for x in d)) else (1,0,0)
    u=(d[1]*eixo[2]-d[2]*eixo[1], d[2]*eixo[0]-d[0]*eixo[2], d[0]*eixo[1]-d[1]*eixo[0])
    l=math.sqrt(sum(x*x for x in u)) or 1; u=tuple(x/l for x in u)
    v=(d[1]*u[2]-d[2]*u[1], d[2]*u[0]-d[0]*u[2], d[0]*u[1]-d[1]*u[0])
    l=math.sqrt(sum(x*x for x in v)) or 1; v=tuple(x/l for x in v)
    lf=largura if largura_fim is None else largura_fim
    ca=[tuple(a[i]+s1*u[i]*largura+s2*v[i]*largura for i in range(3)) for s1,s2 in ((1,1),(-1,1),(-1,-1),(1,-1))]
    cb=[tuple(b[i]+s1*u[i]*lf+s2*v[i]*lf for i in range(3)) for s1,s2 in ((1,1),(-1,1),(-1,-1),(1,-1))]
    for i in range(4):
        j=(i+1)%4
        pc.quad(ca[j],ca[i],cb[i],cb[j],cor,pesos=[pesos]*4 if pesos else None)
    pc.quad(ca[3],ca[2],ca[1],ca[0],cor,pesos=[pesos]*4 if pesos else None)
    pc.quad(cb[0],cb[1],cb[2],cb[3],cor,pesos=[pesos]*4 if pesos else None)

def dedo_curvado(pc, pontos, largura, cor, pesos_lista=None):
    for k in range(len(pontos)-1):
        f0=1-0.18*k/(len(pontos)-1); f1=1-0.18*(k+1)/(len(pontos)-1)
        segmento(pc,pontos[k],pontos[k+1],largura*f0,cor,largura*f1,
                 pesos_lista[k] if pesos_lista else None)


# ---------- mechas, tubo, elipsoide, tecido curvo ----------
# Metodo reutilizavel de cabelo em mechas: cada mecha e uma fita com volume
# (secao de 6 lados) seguindo uma curva, larga no meio e ponta afiada.
# O fio fino e a sombra entre mechas vem da pintura, UV corre ao longo da
# mecha (v) e ao redor da secao (u), entao a textura nao distorce.
def _sub(a,b): return tuple(a[i]-b[i] for i in range(3))
def _add(a,b): return tuple(a[i]+b[i] for i in range(3))
def _mul(a,k): return tuple(x*k for x in a)
def _cross(a,b): return (a[1]*b[2]-a[2]*b[1], a[2]*b[0]-a[0]*b[2], a[0]*b[1]-a[1]*b[0])
def _norm(a):
    l=math.sqrt(sum(x*x for x in a)) or 1.0
    return tuple(x/l for x in a)

SECAO_MECHA=[(1,0),(0.55,0.82),(-0.55,0.82),(-1,0),(-0.55,-0.82),(0.55,-0.82)]
def mecha(pc, pontos, largura, espessura, cor, bloco=(1,0), plano=False, pesos=None):
    aneis=[]; n=len(pontos)
    for k,pt in enumerate(pontos):
        t=k/(n-1)
        tang=_norm(_sub(pontos[min(k+1,n-1)], pontos[max(k-1,0)]))
        ref=(0,0,1) if abs(tang[2])<0.85 else (0,1,0)
        lado=_norm(_cross(tang,ref)); normal=_norm(_cross(lado,tang))
        perfil=(0.72+0.45*math.sin(math.pi*min(t*1.15,1.0))) if t<0.85 else max(0.06,1-(t-0.85)/0.15*0.94)
        anel=[]
        for su,sv in SECAO_MECHA:
            anel.append(_add(pt,_add(_mul(lado,su*largura*0.5*perfil),
                                     _mul(normal,sv*espessura*0.5*perfil))))
        aneis.append(anel)
    for k in range(n-1):
        for i in range(6):
            j=(i+1)%6
            uv=[uv_bloco(bloco[0],bloco[1],i/6,k/(n-1)),
                uv_bloco(bloco[0],bloco[1],(i+1)/6,k/(n-1)),
                uv_bloco(bloco[0],bloco[1],(i+1)/6,(k+1)/(n-1)),
                uv_bloco(bloco[0],bloco[1],i/6,(k+1)/(n-1))]
            pc.quad(aneis[k][j],aneis[k][i],aneis[k+1][i],aneis[k+1][j],cor,plano,uv=uv,pesos=[pesos]*4 if pesos else None)
    for i in range(6):
        j=(i+1)%6
        pc.tri(pontos[0],aneis[0][i],aneis[0][j],cor,plano,
               uv=(uv_bloco(bloco[0],bloco[1],0.5,0),uv_bloco(bloco[0],bloco[1],i/6,0),
                   uv_bloco(bloco[0],bloco[1],(i+1)/6,0)),
               pesos=[pesos]*3 if pesos else None)
        pc.tri(pontos[-1],aneis[-1][j],aneis[-1][i],cor,plano,
               uv=(uv_bloco(bloco[0],bloco[1],0.5,1),uv_bloco(bloco[0],bloco[1],(i+1)/6,1),
                   uv_bloco(bloco[0],bloco[1],i/6,1)),
               pesos=[pesos]*3 if pesos else None)

def cabelo_em_mechas(pc, lista):
    """lista: (pontos, largura, espessura, cor, bloco). Reusar nos outros
    bonecos trocando so a lista de curvas e as cores."""
    for pontos,largura,espessura,cor,bloco in lista:
        mecha(pc,pontos,largura,espessura,cor,bloco)

def tubo(pc, pontos, raio, cor, bloco=(2,1), plano=False, pesos=None):
    mecha(pc,pontos,raio*2,raio*2,cor,bloco,plano,pesos)

def elipsoide(pc, centro, raios, cor, seg=11, aneis=7, plano=False, pesos=None):
    pts=[]
    for r in range(aneis+1):
        theta=math.pi*r/aneis
        linha=[]
        for i in range(seg):
            phi=2*math.pi*i/seg
            linha.append((centro[0]+raios[0]*math.sin(theta)*math.cos(phi),
                          centro[1]+raios[1]*math.cos(theta),
                          centro[2]+raios[2]*math.sin(theta)*math.sin(phi)))
        pts.append(linha)
    for r in range(aneis):
        for i in range(seg):
            j=(i+1)%seg
            pc.quad(pts[r][i],pts[r][j],pts[r+1][j],pts[r+1][i],cor,plano,pesos=[pesos]*4 if pesos else None)

def painel_curvo(pc, linhas, cor, bloco=(0,1), espessura=0.022, pesos_linhas=None):
    """Tecido com queda: grade de pontos com dobra, frente e verso, UV em
    grade para a pintura de dobra acompanhar. pesos_linhas liga a barra
    aos ossos cape que ja existem no rig, movimento secundario de verdade."""
    rows=len(linhas); cols=len(linhas[0])
    sinal=1 if linhas[0][0][2]>=0 else -1
    verso=[[(x,y,z-sinal*espessura) for x,y,z in linha] for linha in linhas]
    def peso(r):
        return pesos_linhas[r] if pesos_linhas else None
    for r in range(rows-1):
        for c in range(cols-1):
            uv=[uv_bloco(bloco[0],bloco[1],c/(cols-1),r/(rows-1)),
                uv_bloco(bloco[0],bloco[1],(c+1)/(cols-1),r/(rows-1)),
                uv_bloco(bloco[0],bloco[1],(c+1)/(cols-1),(r+1)/(rows-1)),
                uv_bloco(bloco[0],bloco[1],c/(cols-1),(r+1)/(rows-1))]
            pe=[peso(r),peso(r),peso(r+1),peso(r+1)] if pesos_linhas else None
            if sinal>0:
                pc.quad(linhas[r][c],linhas[r][c+1],linhas[r+1][c+1],linhas[r+1][c],cor,uv=uv,pesos=pe)
                pc.quad(verso[r][c+1],verso[r][c],verso[r+1][c],verso[r+1][c+1],cor,uv=uv,pesos=pe)
            else:
                pc.quad(linhas[r][c+1],linhas[r][c],linhas[r+1][c],linhas[r+1][c+1],cor,uv=uv,pesos=pe)
                pc.quad(verso[r][c],verso[r][c+1],verso[r+1][c+1],verso[r+1][c],cor,uv=uv,pesos=pe)
    for c in range(cols-1):
        pc.quad(linhas[-1][c],linhas[-1][c+1],verso[-1][c+1],verso[-1][c],cor)
    for r in range(rows-1):
        pc.quad(linhas[r][0],verso[r][0],verso[r+1][0],linhas[r+1][0],cor)
        pc.quad(verso[r][-1],linhas[r][-1],linhas[r+1][-1],verso[r+1][-1],cor)

# ---------- UV da pintura, ilhas organicas por peca ----------
def uv_bloco(tx,ty,u,v):
    u=0.012+0.976*(u%1.0); v=0.012+0.976*max(0.0,min(1.0,v))
    return ((tx+u)/4.0,(ty+v)/4.0)
def _perto(cor,alvo): return sum((cor[i]-alvo[i])**2 for i in range(3))<0.004
def uv_para(nome,cor,p):
    x,y,z=p
    if nome=="Aion_head":
        if z>0.0 and 1.28<y<1.72 and abs(x)<0.16:
            return uv_bloco(0,0,(x+0.14)/0.28,(1.68-y)/0.36)
        return uv_bloco(0,2,0.5+x*2.2,(1.70-y)*1.4)
    if nome=="Aion_relogio_peito" and _perto(cor,CREAM):
        return uv_bloco(2,2,0.5+x/0.135,0.5-(y-1.205)/0.135)
    if nome=="Aion_mecha_branca" or _perto(cor,WHITE):
        return uv_bloco(2,0,0.5+x*2.2,(1.82-y)/0.75)
    if nome=="Aion_cabelo_longo" or _perto(cor,HAIR) or _perto(cor,HAIR_L) or _perto(cor,HAIR_D):
        return uv_bloco(1,0,0.5+x*2.4+abs(z), (1.84-y)/0.80)
    if nome=="Aion_barba" or _perto(cor,BEARD) or _perto(cor,GREY):
        return uv_bloco(3,0,0.5+x*3.0,(1.46-y)/0.42)
    if _perto(cor,IVORY): return uv_bloco(1,1,0.5+x*1.7,(0.96-y)*1.25)
    if _perto(cor,GOLD) or _perto(cor,GOLD_D) or _perto(cor,CREAM):
        return uv_bloco(2,1,x*2.0+y*0.7,y*1.4)
    if _perto(cor,SAND): return uv_bloco(2,3,x*2.0,y*1.5)
    if _perto(cor,CYAN) or _perto(cor,AMBER): return uv_bloco(3,2,0.5+x,0.5-y*0.3)
    if _perto(cor,EYE_W): return uv_bloco(1,3,0.5+x*2,0.5)
    if _perto(cor,SKIN): return uv_bloco(0,2,0.5+x*2.2,(1.70-y)*1.4)
    if _perto(cor,VIOLET): return uv_bloco(1,2,0.5+x*2.4,(0.90-y)*1.6)
    if _perto(cor,NAVY): return uv_bloco(0,3,0.5+x*1.8,(1.35-y)*1.1)
    if _perto(cor,ROYAL): return uv_bloco(0,1,0.5+x*1.8,(1.35-y)*1.1)
    return uv_bloco(3,1,0.5+x*1.8,(1.35-y)*1.1)  # couro, luva, bota, cabo

# ================= construcao (bind pose do rig atual) =================
# Ossos: hips .84, spine .96, chest 1.10, head 1.32, ombro x.16 y1.27,
# cotovelo x.42, mao x.645, quadril perna x.09, joelho .48, pe .10.
# Proporcao BAPBAP: cabeca grande (~1/3), tronco compacto, perna curta,
# ombro e mao grandes. Altura total ~1.86 com cabelo.
# Rig da mao: punho e dedos de verdade. Pose de ligacao e mao aberta,
# palma para a frente, polegar do lado certo de cada mao. As poses por
# forma vao em clipes mao_tecelao e mao_ponteiro no GLB, so com canais
# de punho e dedos, para o jogo e o visualizador aplicarem por cima de
# parado, andando, ataque e ult sem brigar com o clipe do corpo.
DEDOS = [("indicador",0.105),("medio",0.120),("anelar",0.110),("minimo",0.088)]
def dados_mao(s,lado):
    ossos=[(f"punho.{lado}",f"hand.{lado}",(s*0.625,1.27,0.0))]
    dedos=[]
    for i,(nome,comp) in enumerate(DEDOS):
        # Anatomia nas duas maos, palma para a frente na pose de ligacao:
        # indicador em cima, minimo embaixo. Antes a direita era espelhada,
        # indicador e polegar embaixo, leitura de mao de costas no grip.
        y=1.27+(0.048-0.032*i) if i<2 else 1.27-(0.016+0.030*(i-2))
        base=(s*0.712,y,0.0)
        pontos=[base]
        for frac in (0.42,0.75,1.0):
            pontos.append((s*(0.712+comp*frac), y+(y-1.27)*0.38*frac, 0.004*frac))
        dedos.append((nome,pontos))
        pai=f"punho.{lado}"
        for k in range(3):
            ossos.append((f"dedo_{nome}_{k+1}.{lado}",pai,pontos[k]))
            pai=f"dedo_{nome}_{k+1}.{lado}"
    # Polegar em cima e na frente da palma nas duas maos.
    polegar=[(s*0.652,1.27+0.060,0.018),
             (s*0.700,1.27+0.088,0.034),
             (s*0.742,1.27+0.104,0.042),
             (s*0.776,1.27+0.112,0.044)]
    pai=f"punho.{lado}"
    for k in range(3):
        ossos.append((f"polegar_{k+1}.{lado}",pai,polegar[k]))
        pai=f"polegar_{k+1}.{lado}"
    return ossos,dedos,polegar
OSSOS_MAO = dados_mao(1,"R")[0] + dados_mao(-1,"L")[0]
# Tecido fluido (ordem de Christopher, mesmo padrao da toga do Atlas e da
# capa do cavaleiro Valeron): cadeia de 3 elos com pivo no alto. A capa
# ganha o terceiro elo cape*_3 e a tunica marfim ganha cadeia propria
# tunicaL/tunicaR, em vez de pesar 55 a 88 por cento no quadril e andar
# como tabua. A mola amortecida do runtime gira cada elo com atraso
# crescente, barra pesando e voltando sem atravessar a perna.
OSSOS_TECIDO = [
  ("capeL_3","capeL_2",(-0.20,0.44,-0.06)),
  ("capeC_3","capeC_2",(0.0,0.44,-0.20)),
  ("capeR_3","capeR_2",(0.20,0.44,-0.06)),
  ("tunicaL_1","hips",(-0.10,0.92,0.12)),
  ("tunicaL_2","tunicaL_1",(-0.13,0.64,0.14)),
  ("tunicaL_3","tunicaL_2",(-0.15,0.38,0.15)),
  ("tunicaR_1","hips",(0.10,0.92,0.12)),
  ("tunicaR_2","tunicaR_1",(0.13,0.64,0.14)),
  ("tunicaR_3","tunicaR_2",(0.15,0.38,0.15)),
]
# Rotacoes em graus (x,y,z) por osso, aplicadas por cima do clipe do corpo.
# Tecelao: punho direito gira a mao aberta para baixo e para a frente,
# dedos estendidos com curva suave, runas na frente da palma. Ponteiro:
# punho alinhado com a espada, dedos fecham ao redor do cabo, polegar
# cruza a frente. Esquerda: punho vira a palma para dentro do corpo,
# polegar em cima, dedos fechando para a palma, nunca costas para a frente.
def _pose_mao(curva_r, curva_l, punho_r, polegar_r):
    # Fechamento: dedos direitos apontam +X e fecham girando +Y para a
    # palma. Dedos esquerdos apontam -X, o mesmo +Y abria para as costas,
    # entao a esquerda fecha com -Y. Punho esquerdo sem giro de 180 graus,
    # que virava palma para tras e polegar para baixo, mao de costas.
    pose={f"punho.R":punho_r, "punho.L":(0,0,-7)}
    for nome,_ in DEDOS:
        for k,ang in enumerate(curva_r): pose[f"dedo_{nome}_{k+1}.R"]=(0,ang,0)
        for k,ang in enumerate(curva_l): pose[f"dedo_{nome}_{k+1}.L"]=(0,-ang,0)
    for k,ang in enumerate(polegar_r): pose[f"polegar_{k+1}.R"]=ang
    for k in range(3): pose[f"polegar_{k+1}.L"]=(0,-16,0)
    return pose
POSES_MAO = {
  "mao_tecelao": _pose_mao((13,19,13),(16,22,16),(0,-14,-82),
                           [(0,-22,-16),(0,-16,0),(0,-10,0)]),
  "mao_ponteiro": _pose_mao((50,63,50),(20,26,20),(0,0,-5),
                            [(0,-34,-40),(0,-26,-12),(0,-16,0)]),
}
# Gesto proprio de cada skill, por cima do clipe do corpo. Basico, Q, E,
# dash e ult mudam punho e dedos sem trocar o clipe inteiro.
def _variante(base,punho_r,curva_r,polegar_r,curva_l=None,punho_l=None):
    pose=dict(POSES_MAO[base]); pose["punho.R"]=punho_r
    if punho_l: pose["punho.L"]=punho_l
    for nome,_ in DEDOS:
        for k,ang in enumerate(curva_r): pose[f"dedo_{nome}_{k+1}.R"]=(0,ang,0)
        if curva_l:
            for k,ang in enumerate(curva_l): pose[f"dedo_{nome}_{k+1}.L"]=(0,-ang,0)
    for k,ang in enumerate(polegar_r): pose[f"polegar_{k+1}.R"]=ang
    return pose
POSES_MAO.update({
  "mao_tecelao_basico": _variante("mao_tecelao",(0,-22,-76),(8,12,8),
                                  [(0,-26,-20),(0,-18,0),(0,-10,0)]),
  "mao_tecelao_q": _variante("mao_tecelao",(-28,-32,-62),(22,29,20),
                             [(0,-14,-8),(0,-10,0),(0,-6,0)]),
  "mao_tecelao_e": _variante("mao_tecelao",(12,-4,-90),(5,8,5),
                             [(0,-28,-24),(0,-18,0),(0,-10,0)],
                             curva_l=(6,9,6),punho_l=(0,0,-18)),
  "mao_tecelao_dash": _variante("mao_tecelao",(0,28,-52),(29,35,25),
                                [(0,-8,-4),(0,-6,0),(0,-4,0)]),
  "mao_tecelao_ult": _variante("mao_tecelao",(-38,-12,-68),(4,7,4),
                               [(0,-30,-26),(0,-20,0),(0,-12,0)],
                               curva_l=(5,8,5),punho_l=(0,0,-30)),
  "mao_ponteiro_basico": _variante("mao_ponteiro",(0,0,-12),(54,66,52),
                                   [(0,-36,-42),(0,-27,-12),(0,-16,0)]),
  "mao_ponteiro_q": _variante("mao_ponteiro",(0,30,-20),(52,64,50),
                              [(0,-34,-40),(0,-26,-12),(0,-16,0)]),
  "mao_ponteiro_e": _variante("mao_ponteiro",(20,0,10),(50,62,48),
                              [(0,-32,-38),(0,-24,-10),(0,-14,0)],
                              curva_l=(34,42,34),punho_l=(0,0,8)),
  "mao_ponteiro_dash": _variante("mao_ponteiro",(0,-20,-24),(58,70,56),
                                 [(0,-38,-44),(0,-29,-14),(0,-18,0)]),
  "mao_ponteiro_ult": _variante("mao_ponteiro",(-24,0,-30),(56,68,54),
                                [(0,-36,-42),(0,-27,-12),(0,-16,0)],
                                curva_l=(40,48,38),punho_l=(0,0,-20)),
})

partes = []
def P(nome, osso):
    p = Parte(nome, osso); partes.append(p); return p

# ---- cabeca: rosto com volume, olho de verdade, sobrancelha separada ----
# Geometria: cranio, macas, nariz, amendoa do olho, iris e brilho.
# Pintura: cavidade, palpebra, cilios, iris, sobrancelha e sombra no
# bloco do rosto da textura. Nada de monocelha, nada de olho adesivo.
cab = P("Aion_head", "head")
loft(cab, [((0,1.285,0.005),0.070,0.068), ((0,1.365,0.015),0.102,0.096),
           ((0,1.455,0.018),0.118,0.106), ((0,1.545,0.008),0.116,0.104),
           ((0,1.625,-0.012),0.096,0.094), ((0,1.685,-0.028),0.052,0.058)], SKIN)
for s_ in (-1,1):
    elipsoide(cab,(s_*0.072,1.452,0.072),(0.052,0.046,0.045),SKIN)      # maca
    elipsoide(cab,(s_*0.058,1.548,0.082),(0.052,0.026,0.038),SKIN)      # arco da sobrancelha
    elipsoide(cab,(s_*0.118,1.478,-0.002),(0.020,0.042,0.034),SKIN)     # orelha
    elipsoide(cab,(s_*0.132,1.478,0.004),(0.008,0.024,0.018),hx("c47f52"))  # dentro da orelha
# nariz com ponte, ponta e narinas, sem caixa
mecha(cab,[(0,1.548,0.104),(0,1.505,0.122),(0,1.462,0.132),(0,1.432,0.118)],
      0.034,0.030,SKIN,bloco=(0,2))
elipsoide(cab,(0,1.438,0.120),(0.030,0.020,0.024),SKIN)
for s_ in (-1,1):
    elipsoide(cab,(s_*0.016,1.428,0.128),(0.009,0.006,0.008),hx("6e3d24"),plano=True)
# olhos: cavidade escura, amendoa branca, iris, pupila, brilho, palpebra
for s_, iris in ((-1,AMBER),(1,CYAN)):
    cx=s_*0.056
    elipsoide(cab,(cx,1.505,0.094),(0.034,0.025,0.018),hx("8a5636"))
    elipsoide(cab,(cx,1.505,0.100),(0.030,0.020,0.015),EYE_W,plano=True)
    elipsoide(cab,(cx,1.505,0.111),(0.0155,0.0175,0.007),iris,plano=True)
    elipsoide(cab,(cx,1.505,0.117),(0.007,0.008,0.004),PUPIL,plano=True)
    elipsoide(cab,(cx+0.006,1.514,0.121),(0.0042,0.0042,0.003),WHITE,plano=True)
    # palpebra superior em arco e linha inferior, volume fino sobre o olho
    tubo(cab,[(cx-s_*0.030,1.510,0.112),(cx-s_*0.014,1.525,0.118),
              (cx+s_*0.012,1.526,0.118),(cx+s_*0.030,1.512,0.110)],
         0.0065,hx("5d3a20"),bloco=(1,0))
    tubo(cab,[(cx-s_*0.026,1.492,0.110),(cx,1.486,0.114),(cx+s_*0.026,1.493,0.108)],
         0.0035,hx("a8643c"),bloco=(0,2))
# boca curta, a barba cobre o resto
tubo(cab,[(-0.026,1.408,0.096),(0,1.402,0.104),(0.026,1.408,0.096)],
     0.005,hx("7a4630"),bloco=(0,2))

# olho relogio: anel fino ao redor da iris direita, sem cobrir o olho
olho = P("Aion_olho_relogio", "head")
anel(olho, (0.056,1.505,0.116), 0.020, 0.027, 0.007, GOLD, seg=20, plano=True)
for i in range(12):
    a=2*math.pi*i/12
    caixa(olho,(0.056+0.030*math.cos(a),1.505+0.030*math.sin(a),0.116),
          (0.005,0.009,0.005),GOLD,rz=a-math.pi/2,plano=True)
caixa(olho, (0.056,1.512,0.121), (0.004,0.016,0.004), CREAM, plano=True)
caixa(olho, (0.062,1.505,0.121), (0.014,0.004,0.004), CREAM, plano=True)

# barba em mechas: massa de base, fios com ponta, bigode em duas asas,
# costeletas ligando no cabelo, fios grisalhos na pintura e em mecha
bar = P("Aion_barba", "head")
loft(bar, [((0,1.205,0.045),0.052,0.052), ((0,1.315,0.062),0.104,0.078),
           ((0,1.405,0.058),0.118,0.082), ((0,1.445,0.040),0.104,0.070)], BEARD)
mechas_barba=[]
for dx,comp,cor in ((-0.092,0.17,HAIR_D),(-0.064,0.23,BEARD),(-0.034,0.27,HAIR),
                    (-0.006,0.30,BEARD),(0.024,0.26,GREY),(0.054,0.22,HAIR),
                    (0.084,0.18,BEARD),(0.104,0.13,HAIR_D),(-0.108,0.12,BEARD)):
    mechas_barba.append(([(dx,1.405,0.082),(dx*1.08,1.405-comp*0.55,0.096),
                          (dx*1.18,1.405-comp,0.082)],0.038,0.032,cor,(3,0)))
for s_ in (-1,1):
    mechas_barba.append(([(s_*0.012,1.425,0.108),(s_*0.052,1.418,0.112),
                          (s_*0.092,1.398,0.096)],0.040,0.030,BEARD,(3,0)))  # bigode
    mechas_barba.append(([(s_*0.116,1.545,0.010),(s_*0.122,1.455,0.030),
                          (s_*0.112,1.375,0.052)],0.050,0.042,HAIR,(3,0)))   # costeleta
cabelo_em_mechas(bar,mechas_barba)

# cabelo em mechas com volume: topo varrido para tras em camadas, franja
# de lado sem cobrir o olho, laterais emoldurando o rosto, costas longas
# com nuca trabalhada. Silhueta e mecha, fio fino e sombra na pintura.
cab2 = P("Aion_cabelo_longo", "head")
elipsoide(cab2,(0,1.610,-0.045),(0.145,0.125,0.130),HAIR_D,seg=18,aneis=12)
loft(cab2, [((0,1.315,-0.105),0.118,0.062), ((0,1.450,-0.105),0.150,0.080),
            ((0,1.570,-0.095),0.162,0.095), ((0,1.680,-0.060),0.140,0.100)], HAIR_D)
mechas=[]
# topo: da linha da testa por cima da cabeca ate as costas
for dx,larg,cor in ((-0.105,0.075,HAIR_D),(-0.065,0.082,HAIR),(-0.022,0.088,HAIR_L),
                    (0.022,0.088,HAIR),(0.065,0.082,HAIR_L),(0.105,0.075,HAIR_D)):
    mechas.append(([(dx,1.655,0.078),(dx*1.12,1.735,0.010),(dx*1.18,1.715,-0.105),
                    (dx*1.22,1.585,-0.168),(dx*1.26,1.430,-0.175)],
                   larg,0.052,cor,(1,0)))
# franja varrida de lado, pontas acima da sobrancelha
for dx,dy,cor in ((-0.095,1.618,HAIR),(-0.045,1.632,HAIR_L),(0.010,1.628,HAIR),
                  (0.060,1.614,HAIR_D)):
    mechas.append(([(dx-0.040,dy+0.045,0.062),(dx,dy+0.012,0.100),
                    (dx+0.052,dy-0.020,0.104)],0.074,0.042,cor,(1,0)))
# laterais emoldurando, tres camadas de cada lado
for s_ in (-1,1):
    for k,(dy,comp,larg,cor) in enumerate(((1.640,0.30,0.072,HAIR),
                                           (1.600,0.36,0.066,HAIR_L),
                                           (1.555,0.30,0.058,HAIR_D))):
        x=s_*(0.128+0.014*k)
        mechas.append(([(x,dy,0.045-0.030*k),(x+s_*0.022,dy-comp*0.45,0.030-0.035*k),
                        (x+s_*0.010,dy-comp,0.005-0.030*k)],larg,0.046,cor,(1,0)))
# costas: camadas longas de comprimentos diferentes, nuca em pontas
for dx,comp,larg,cor in ((-0.130,0.42,0.078,HAIR_D),(-0.088,0.50,0.084,HAIR),
                         (-0.044,0.55,0.088,HAIR_L),(0.0,0.58,0.090,HAIR),
                         (0.044,0.53,0.088,HAIR_D),(0.088,0.48,0.084,HAIR_L),
                         (0.130,0.40,0.078,HAIR)):
    mechas.append(([(dx,1.690,-0.105),(dx*1.18,1.520,-0.178),
                    (dx*1.24,1.690-comp*0.72,-0.185),(dx*1.30,1.690-comp,-0.160)],
                   larg,0.052,cor,(1,0)))
# sobrancelhas: duas mechas separadas, arco, grossa perto do nariz e
# cauda fina, vao livre no meio. Nunca monocelha.
for s_ in (-1,1):
    mecha(cab2,[(s_*0.020,1.552,0.112),(s_*0.048,1.568,0.114),
                (s_*0.076,1.566,0.106),(s_*0.100,1.550,0.092)],
          0.021,0.014,HAIR_D,bloco=(1,0))
cabelo_em_mechas(cab2,mechas)

# mecha branca bem visivel: tres fios grossos na frente, ate o peito
mec = P("Aion_mecha_branca", "head")
cabelo_em_mechas(mec,[
    ([(0.082,1.700,0.055),(0.118,1.585,0.096),(0.132,1.445,0.104),(0.126,1.300,0.096)],
     0.040,0.032,WHITE,(2,0)),
    ([(0.112,1.685,0.035),(0.148,1.565,0.072),(0.160,1.425,0.078),(0.152,1.320,0.066)],
     0.034,0.028,hx("e8e2d4"),(2,0)),
    ([(0.058,1.710,0.070),(0.090,1.610,0.108),(0.102,1.480,0.116),(0.098,1.375,0.108)],
     0.028,0.024,WHITE,(2,0)),
])

# ---- gola alta + ombreiras douradas grandes (sheet) ----
omb = P("Aion_ombreiras_gola", "chest")
# Gola ABERTA na frente: so costas e laterais baixas, sem anel fechado
# subindo ate a barba (era isso que lia bugado). Frente livre em V.
painel(omb, [(-0.17,1.27),(0.17,1.27),(0.15,1.43),(0.0,1.47),(-0.15,1.43)], -0.115, 0.045, NAVY)
painel(omb, [(-0.15,1.43),(0.0,1.47),(0.15,1.43),(0.15,1.395),(0.0,1.435),(-0.15,1.395)], -0.115, 0.055, GOLD)
for s in (-1,1):
    # lateral da gola descendo em diagonal ate a lapela, longe do rosto
    painel(omb, [(s*0.155,1.43),(s*0.185,1.30),(s*0.13,1.24),(s*0.075,1.30)], -0.02, 0.16, NAVY)
    painel(omb, [(s*0.155,1.43),(s*0.075,1.30),(s*0.095,1.275),(s*0.17,1.405)], 0.065, 0.03, GOLD)
    # ombreira arredondada em loft, sem espinho e sem faixa pontuda
    loft(omb, [((s*0.13,1.32,0),0.095,0.105,'x'), ((s*0.24,1.34,0),0.115,0.125,'x'),
               ((s*0.335,1.31,0),0.085,0.100,'x')], ROYAL)
    loft(omb, [((s*0.33,1.31,0),0.090,0.105,'x'), ((s*0.365,1.305,0),0.075,0.090,'x')], GOLD)
    loft(omb, [((s*0.20,1.435,0),0.028,0.115,'x'), ((s*0.30,1.42,0),0.024,0.100,'x')], GOLD)
    elipsoide(omb,(s*0.255,1.335,0),(0.105,0.098,0.118),ROYAL)
    tubo(omb,[(s*0.175,1.405,0.105),(s*0.260,1.430,0.112),(s*0.340,1.385,0.095)],
         0.014,GOLD)
    # Carving na ombreira: sulcos escuros embutidos na forma, com labio
    # claro extrudado ao lado. Fissura e relevo na geometria, pintura so
    # reforca, ordem de Christopher em 16/12/2026.
    tubo(omb,[(s*0.185,1.365,0.112),(s*0.265,1.388,0.118),(s*0.335,1.350,0.100)],
         0.007,hx("141a3d"))
    tubo(omb,[(s*0.185,1.352,0.114),(s*0.265,1.375,0.120),(s*0.335,1.337,0.102)],
         0.005,GOLD)
    tubo(omb,[(s*0.205,1.300,0.118),(s*0.275,1.315,0.122),(s*0.340,1.292,0.102)],
         0.006,hx("141a3d"))

# ---- torso: casaco em V, peito largo cintura fina ----
tor = P("Aion_chest", "chest")
loft(tor, [((0,0.98,0),0.135,0.105), ((0,1.12,0.01),0.175,0.125),
           ((0,1.26,0.01),0.195,0.130), ((0,1.34,0),0.150,0.110)], ROYAL)
for s in (-1,1):  # lapela dourada em V
    painel(tor, [(s*0.02,1.34),(s*0.16,1.30),(s*0.10,1.06),(s*0.015,1.02)], 0.125, 0.025, GOLD)
    painel(tor, [(s*0.03,1.30),(s*0.13,1.26),(s*0.085,1.08),(s*0.02,1.05)], 0.140, 0.012, NAVY)
esp = P("Aion_spine", "spine")
loft(esp, [((0,0.86,0),0.140,0.105), ((0,0.98,0),0.135,0.105)], NAVY)
caixa(esp, (0,0.925,0), (0.30,0.075,0.23), BROWN)  # cinto
qua = P("Aion_hips", "hips")
loft(qua, [((0,0.74,0),0.150,0.115), ((0,0.86,0),0.145,0.110)], VIOLET)

# relogio do peito + pendulo (sheet): anel, face creme, ponteiros, corrente
# Reduzido para nao dominar o tronco, luz e sombra vem da pintura.
rel = P("Aion_relogio_peito", "chest")
anel(rel, (0,1.205,0.142), 0.056, 0.080, 0.034, GOLD, seg=28)
disco(rel, (0,1.205,0.147), 0.056, 0.018, CREAM, seg=28)
for i in range(12):
    a = 2*math.pi*i/12
    caixa(rel, (0.046*math.cos(a),1.205+0.046*math.sin(a),0.159),
          (0.010,0.020,0.006), GOLD_D, rz=a-math.pi/2, plano=True)
caixa(rel, (0,1.228,0.162), (0.011,0.048,0.006), DARK, plano=True)
caixa(rel, (0.018,1.205,0.162), (0.040,0.011,0.006), DARK, plano=True)
tubo(rel,[(-0.036,1.168,0.164),(-0.008,1.208,0.168),(0.030,1.244,0.164)],
     0.007,WHITE,bloco=(1,3),plano=True)  # brilho do vidro
disco(rel, (0,1.205,0.162), 0.011, 0.010, GOLD, seg=8, plano=True)
# Sulco circular esculpido entre face e anel, e fissura fina extrudada
# no aro, relevo de verdade e nao linha pintada.
anel(rel, (0,1.205,0.156), 0.052, 0.058, 0.008, GOLD_D, seg=28)
tubo(rel,[(0.058,1.255,0.158),(0.070,1.232,0.156),(0.066,1.208,0.158)],
     0.004,hx("6b4a10"))
for i in range(8):  # dentes de engrenagem
    a = 2*math.pi*i/8 + 0.2
    caixa(rel, (0.085*math.cos(a),1.205+0.085*math.sin(a),0.140),
          (0.024,0.024,0.026), GOLD, rz=a)
pen = P("Aion_pendulo", "spine")
estrela(pen, (0,0.925,0.135), 0.062, 0.030, 0.030, GOLD, pontas=8)
anel(pen, (0,0.925,0.130), 0.055, 0.072, 0.024, GOLD_D, seg=14)
for k in range(5):  # corrente de elos ate o pendulo
    caixa(pen, (0,0.845-k*0.055,0.150), (0.045,0.020,0.018), GOLD)
anel(pen, (0,0.52,0.155), 0.062, 0.082, 0.030, GOLD, seg=16)
estrela(pen, (0,0.52,0.160), 0.058, 0.024, 0.020, SAND, pontas=8)
espinho(pen, (0,0.47,0.155), (0,0.34,0.155), 0.026, GOLD)

# ---- casaco longo: tecido curvo com dobra, barra nos ossos cape ----
# Dobra, costura e sombra vem da pintura. A barra das costas pesa nos
# ossos capeL/capeC/capeR que ja existem no rig e ja animam nos clipes,
# entao o tecido acompanha o corpo com movimento secundario.
def linhas_tecido(larguras, ys, z_base, dobra=0.022, centro_x=0.0):
    linhas=[]
    for li,(larg,y,zb) in enumerate(zip(larguras,ys,z_base)):
        linha=[]
        queda=0.35+0.65*li/max(1,len(ys)-1)   # dobra cresce para a barra
        for k in range(11):
            f=k/10-0.5
            linha.append((centro_x+f*larg, y,
                          zb+math.sin(f*math.pi*4.4+li*0.35)*dobra*queda*(0.35+abs(f))))
        linhas.append(linha)
    return linhas
def pesos_cadeia(prefixo, linhas_n, forca=1.0):
    """Peso gradiente quadril -> elo1 -> elo2 -> elo3, barra 100 por cento
    no ultimo elo. E isso que faz a barra atrasar atras do corpo."""
    pesos=[]
    for li in range(linhas_n):
        t=li/max(1,linhas_n-1)*forca
        if t<0.34:
            f=t/0.34; pesos.append([("hips",1-0.75*f),(prefixo+"_1",0.75*f)])
        elif t<0.67:
            f=(t-0.34)/0.33; pesos.append([(prefixo+"_1",1-0.8*f),(prefixo+"_2",0.8*f)])
        else:
            f=(t-0.67)/0.33; pesos.append([(prefixo+"_2",1-f),(prefixo+"_3",f)])
    return pesos
cas = P("Aion_coat", "hips")
painel_curvo(cas, linhas_tecido([0.34,0.38,0.43,0.48,0.52,0.54,0.52],
                                [0.92,0.81,0.70,0.59,0.48,0.38,0.30],
                                [-0.125,-0.140,-0.155,-0.168,-0.180,-0.188,-0.190]),
             ROYAL, bloco=(0,1), pesos_linhas=pesos_cadeia("capeC",7))
painel_curvo(cas, linhas_tecido([0.52,0.54],[0.335,0.265],[-0.190,-0.188]),
             GOLD, bloco=(2,1), pesos_linhas=[[("capeC_3",1.0)]]*2)
for s_ in (-1,1):
    lado="L" if s_<0 else "R"
    painel_curvo(cas, linhas_tecido([0.20,0.23,0.26,0.28,0.30,0.30],
                                    [0.90,0.79,0.68,0.57,0.45,0.34],
                                    [-0.105,-0.118,-0.130,-0.142,-0.154,-0.162],centro_x=s_*0.155),
                 NAVY, bloco=(0,3), pesos_linhas=pesos_cadeia(f"cape{lado}",6))
for s_ in (-1,1):
    lado="L" if s_<0 else "R"
    linhas=[]
    for y,zb,larg in zip([0.94,0.85,0.76,0.66,0.56,0.47,0.38],
                         [-0.145,-0.160,-0.175,-0.190,-0.205,-0.216,-0.225],
                         [0.055,0.059,0.062,0.066,0.070,0.073,0.076]):
        linhas.append([(s_*0.115-larg,y,zb),(s_*0.115-larg*0.35,y,zb-0.014),
                       (s_*0.115+larg*0.35,y,zb-0.014),(s_*0.115+larg,y,zb)])
    painel_curvo(cas,linhas,ROYAL,bloco=(0,1),
                 pesos_linhas=pesos_cadeia(f"cape{lado}",7))
    painel_curvo(cas,[linhas[-1],[(x,y-0.055,z) for x,y,z in linhas[-1]]],
                 GOLD,bloco=(2,1),pesos_linhas=[[("cape"+lado+"_3",1.0)]]*2)
pan = P("Aion_paineis_marfim", "hips")
for s_ in (-1,1):
    linhas=[]
    for li,(larg,y,zb) in enumerate(zip(
            [0.135,0.142,0.150,0.158,0.167,0.179,0.190],
            [0.92,0.82,0.72,0.62,0.52,0.42,0.32],
            [0.118,0.123,0.129,0.135,0.141,0.147,0.152])):
        linha=[]
        for k in range(7):
            f=k/6
            linha.append((s_*(0.028+f*larg), y,
                          zb+math.sin(f*math.pi*3.0+li*0.3)*0.016*(0.4+0.6*li/6)))
        linhas.append(linha)
    lado_p="L" if s_<0 else "R"
    painel_curvo(pan,linhas,IVORY,bloco=(1,1),
                 pesos_linhas=pesos_cadeia(f"tunica{lado_p}",7))
    painel_curvo(pan,[[(s_*0.085,0.335,0.150),(s_*0.150,0.330,0.158),(s_*0.218,0.335,0.150)],
                      [(s_*0.095,0.255,0.148),(s_*0.158,0.250,0.156),(s_*0.228,0.255,0.148)]],
                 GOLD,bloco=(2,1),
                 pesos_linhas=[[("tunica"+lado_p+"_3",1.0)]]*2)
    for (p0,p1,elo) in [((s_*0.030,0.92,0.140),(s_*0.045,0.70,0.152),"_1"),
                        ((s_*0.045,0.70,0.152),(s_*0.065,0.48,0.162),"_2"),
                        ((s_*0.065,0.48,0.162),(s_*0.088,0.30,0.166),"_3")]:
        tubo(pan,[p0,p1],0.011,GOLD,pesos=[("tunica"+lado_p+elo,1.0)])

# emblema estrela das costas (base da aura/lancas, menor que antes)
ane = P("Aion_anel_costas", "chest")
anel(ane, (0,1.22,-0.165), 0.115, 0.145, 0.030, GOLD, seg=16)
estrela(ane, (0,1.22,-0.170), 0.115, 0.045, 0.025, GOLD, pontas=8)
for s in (-1,1):  # faixa dourada em V nas costas (sheet)
    painel(ane, [(s*0.02,1.36),(s*0.20,1.28),(s*0.20,1.21),(s*0.02,1.27)], -0.145, 0.025, GOLD)

# ---- bracos grossos, faixa dourada, luva grande ----
for s, lado in ((-1,"L"),(1,"R")):
    ua = P(f"Aion_upper_arm.{lado}", f"upper_arm.{lado}")
    loft(ua, [((s*0.17,1.27,0),0.085,0.085,'x'), ((s*0.30,1.27,0),0.095,0.095,'x'),
              ((s*0.415,1.27,0),0.075,0.075,'x')], ROYAL)
    loft(ua, [((s*0.395,1.27,0),0.082,0.082,'x'), ((s*0.435,1.27,0),0.078,0.078,'x')], GOLD)
    fa = P(f"Aion_forearm.{lado}", f"forearm.{lado}")
    loft(fa, [((s*0.435,1.27,0),0.070,0.070,'x'), ((s*0.53,1.27,0),0.082,0.082,'x'),
              ((s*0.615,1.27,0),0.062,0.062,'x')], NAVY)
    loft(fa, [((s*0.50,1.27,0),0.088,0.088,'x'), ((s*0.555,1.27,0),0.088,0.088,'x')], GOLD)
    for dx in (0.455,0.485):
        tubo(fa,[(s*dx,1.205,0.045),(s*dx,1.27,0.072),(s*dx,1.335,0.045)],
             0.009,ROYAL,bloco=(0,1))
    tubo(ua,[(s*0.285,1.195,0.055),(s*0.300,1.27,0.085),(s*0.285,1.345,0.055)],
         0.010,NAVY,bloco=(0,3))
    ha = P(f"Aion_hand.{lado}", f"hand.{lado}")
    # punho da luva e palma aberta. Palma para a frente na pose de
    # ligacao, polegar em cima nas duas maos, indicador em cima.
    loft(ha, [((s*0.578,1.27,0),0.066,0.066,'x'), ((s*0.620,1.27,0),0.074,0.074,'x')], GOLD)
    loft(ha, [((s*0.612,1.27,0),0.068,0.068,'x'), ((s*0.645,1.27,0),0.064,0.062,'x')], NAVY)
    peso_punho=[(f"punho.{lado}",1.0)]
    elipsoide(ha,(s*0.672,1.27,0),(0.058,0.070,0.031),DARK,pesos=peso_punho)
    elipsoide(ha,(s*0.676,1.27,0.024),(0.050,0.060,0.015),GLOVE,pesos=peso_punho)  # palma
    elipsoide(ha,(s*0.672,1.27,-0.026),(0.052,0.062,0.014),hx("241f33"),pesos=peso_punho)  # costas
    tubo(ha,[(s*0.712,1.205,-0.034),(s*0.720,1.27,-0.038),(s*0.712,1.335,-0.034)],
         0.011,GOLD,pesos=peso_punho)  # placa dos nos dos dedos
    # Sulcos entre os nos esculpidos nas costas da luva.
    for gy in (1.238,1.270,1.302):
        tubo(ha,[(s*0.690,gy,-0.040),(s*0.718,gy,-0.042)],
             0.004,hx("100e1a"),pesos=peso_punho)
    _,dedos,polegar=dados_mao(s,lado)
    for nome,pontos in dedos:
        for k in range(3):
            peso=[(f"dedo_{nome}_{k+1}.{lado}",1.0)]
            mecha(ha,[pontos[k],pontos[k+1]],0.033-0.003*k,0.030-0.003*k,
                  GLOVE if k<2 else DARK,bloco=(3,1),pesos=peso)
            elipsoide(ha,pontos[k],(0.018,0.018,0.016),DARK,pesos=peso)
    for k in range(3):
        peso=[(f"polegar_{k+1}.{lado}",1.0)]
        mecha(ha,[polegar[k],polegar[k+1]],0.036-0.004*k,0.032-0.004*k,
              GLOVE,bloco=(3,1),pesos=peso)
        elipsoide(ha,polegar[k],(0.019,0.019,0.017),DARK,pesos=peso)

# ---- pernas curtas, bota com biqueira dourada ----
for s, lado in ((-1,"L"),(1,"R")):
    th = P(f"Aion_thigh.{lado}", f"thigh.{lado}")
    loft(th, [((s*0.09,0.46,0),0.082,0.086), ((s*0.09,0.64,0),0.098,0.100),
              ((s*0.09,0.84,0),0.090,0.094)], VIOLET)
    elipsoide(th,(s*0.09,0.475,0.045),(0.068,0.058,0.052),VIOLET)
    sh = P(f"Aion_shin.{lado}", f"shin.{lado}")
    loft(sh, [((s*0.09,0.12,0),0.064,0.068), ((s*0.09,0.30,0),0.080,0.084),
              ((s*0.09,0.46,0),0.074,0.078)], DARK)
    elipsoide(sh,(s*0.09,0.345,-0.035),(0.066,0.095,0.055),DARK)
    loft(sh, [((s*0.09,0.40,0),0.078,0.080), ((s*0.09,0.465,0),0.074,0.076)], GOLD)
    ft = P(f"Aion_foot.{lado}", f"foot.{lado}")
    loft(ft, [((s*0.09,0.015,0.02),0.062,0.105), ((s*0.09,0.075,0.02),0.058,0.098),
              ((s*0.09,0.13,0.0),0.052,0.075)], DARK)
    painel(ft, [(s*0.09-0.055,0.015),(s*0.09+0.055,0.015),(s*0.09+0.045,0.085),
                (s*0.09-0.045,0.085)], 0.115, 0.035, GOLD)
    elipsoide(ft,(s*0.09,0.045,0.105),(0.058,0.042,0.055),GOLD)
    caixa(ft,(s*0.09,0.018,-0.055),(0.105,0.036,0.070),DARK)
    tubo(sh,[(s*0.09,0.44,0.068),(s*0.09,0.30,0.078),(s*0.09,0.16,0.066)],
         0.013,GOLD)

# ---- espada ponteiro na mao direita: cabo no centro do punho, lamina longa ----
# Eixo x=0.685/z=0 e o centro do grip; dedos enrolam esse eixo.
esw = P("Aion_espada_ponteiro", "punho.R")
caixa(esw, (0.685,1.265,0), (0.040,0.23,0.040), BROWN)                   # cabo
for gy in (1.185,1.225,1.265,1.305,1.345):                               # aneis do grip
    caixa(esw, (0.685,gy,0), (0.038,0.010,0.038), GOLD_D)
espinho(esw, (0.685,1.15,0), (0.685,1.06,0), 0.028, GOLD)                # pomo
anel(esw, (0.685,1.435,0), 0.046, 0.066, 0.026, GOLD, seg=16)            # guarda engrenagem, perpendicular ao cabo
for i in range(8):
    a = 2*math.pi*i/8
    caixa(esw, (0.685+0.073*math.cos(a),1.435+0.073*math.sin(a),0),
          (0.020,0.020,0.020), GOLD, rz=a)
estrela(esw, (0.685,1.435,0.010), 0.050, 0.020, 0.022, SAND, pontas=8)
disco(esw, (0.685,1.435,0.022), 0.017, 0.018, CYAN, seg=8, plano=True)
# Lamina de esgrimista: comprida (ponta em 2.44) e ESTREITA. Antes tinha
# 0.104 m de largura e lia como bandeira de lado na mao, cobranca de
# Christopher em 16/12/2026. Agora 0.060 m na base afunilando para a
# ponta, espessura 0.020, sulco central e fio claro nas duas arestas
# para a direcao do corte ler em qualquer quadro.
loft(esw, [((0.685,1.50,0),0.030,0.010), ((0.685,1.80,0),0.025,0.009),
           ((0.685,2.10,0),0.017,0.007), ((0.685,2.32,0),0.009,0.004),
           ((0.685,2.44,0),0.002,0.002)], GOLD)
caixa(esw, (0.685,1.94,0.008), (0.007,0.78,0.005), GOLD_D, plano=True)
for sinal_fio in (-1,1):   # fio da lamina, aresta clara dos dois lados
    tubo(esw,[(0.685+sinal_fio*0.029,1.52,0),(0.685+sinal_fio*0.024,1.82,0),
              (0.685+sinal_fio*0.016,2.12,0),(0.685+sinal_fio*0.008,2.34,0),
              (0.685,2.44,0)],0.0035,CREAM,plano=True)
anel(esw, (0.685,1.62,0), 0.020, 0.034, 0.024, GOLD_D, seg=12)

# Rotacao da espada no punho: gira tudo ao redor do eixo do cabo
# (x=0.685, z=0). Antes a lamina ficava chata de frente, parecendo
# bandeira de lado na mao. Agora o fio aponta para a frente do golpe
# e a parte chata fica de lado, guarda e engrenagem perpendiculares.
def _gira_espada(pt):
    dx,dz=pt[0]-0.685,pt[2]
    return (0.685+dz,pt[1],-dx)
def _gira_normal(n):
    return (n[2],n[1],-n[0])
esw.tris=[(_gira_espada(a),_gira_espada(b),_gira_espada(c),cor,
           _gira_normal(n),base,uv,pesos)
          for a,b,c,cor,n,base,uv,pesos in esw.tris]

# areia na barra das costas: graos presos ao ultimo elo da capa,
# acompanhando o tecido, nada de debris solto voando no pe
are = P("Aion_areia_barra", "hips")
for i in range(16):
    x = -0.20 + 0.40 * i / 15
    y = 0.30 + 0.05 * math.sin(i * 1.7)
    tubo(are, [(x, y, -0.205), (x + 0.012, y - 0.035, -0.208)],
         0.008, SAND if i % 3 else GOLD, pesos=[("capeC_3", 1.0)])

# ================= grava GLB mantendo rig/clipes =================
d = open(BASE, 'rb').read()
ln = struct.unpack('<I', d[12:16])[0]
j = json.loads(d[20:20+ln])
off = 20+ln
bln = struct.unpack('<I', d[off:off+4])[0]
bin_antigo = d[off+8:off+8+bln]
joints = [j['nodes'][i]['name'] for i in j['skins'][0]['joints']]
joint_idx = {n: i for i, n in enumerate(joints)}

# buffer novo: comeca com o binario antigo (animacoes, inverse bind)
buf = bytearray(bin_antigo)
def alinhar():
    while len(buf) % 4: buf.append(0)
def add_buffer(dados):
    alinhar(); ini = len(buf); buf.extend(dados)
    j['bufferViews'].append({"buffer":0, "byteOffset":ini, "byteLength":len(dados)})
    return len(j['bufferViews'])-1

# Pintura modular: PNG separado ao lado do GLB, embutido aqui para o
# visualizador abrir um arquivo so. Editou o PNG, rode o gerador de novo.
caminho_pintura = os.environ.get("PINTURA_AION") or os.path.join(
    os.path.dirname(os.path.abspath(SAIDA)), "pintura_aion.png")
textura_pintura = None
view_pintura = None
if os.path.exists(caminho_pintura):
    dados_png = open(caminho_pintura,'rb').read()
    view_pintura = add_buffer(dados_png)
    j['images'] = [{"name":"pintura_aion","mimeType":"image/png",
                    "bufferView":view_pintura}]
    j['samplers'] = [{"magFilter":9729,"minFilter":9987,
                      "wrapS":10497,"wrapT":10497}]
    j['textures'] = [{"name":"pintura_aion","sampler":0,"source":0}]
    textura_pintura = 0
    print(f"PINTURA embutida {caminho_pintura} {len(dados_png)} bytes")
else:
    print(f"SEM PINTURA {caminho_pintura} nao existe, cor por face")

materiais = {}
def material(cor, base):
    chave = (tuple(round(c,3) for c in cor), tuple(round(c,3) for c in base))
    if chave not in materiais:
        materiais[chave] = len(j['materials'])
        if textura_pintura is not None:
            fator = [1.0,1.0,1.0,1.0]
            pbr = {"baseColorFactor":fator,
                   "baseColorTexture":{"index":textura_pintura,"texCoord":0},
                   "metallicFactor":0.0, "roughnessFactor":0.85}
        else:
            pbr = {"baseColorFactor":[cor[0],cor[1],cor[2],1.0],
                   "metallicFactor":0.0, "roughnessFactor":0.85}
        j['materials'].append({
            "name": "aion_%02x%02x%02x" % tuple(int(c*255) for c in cor),
            "doubleSided": True, "pbrMetallicRoughness": pbr})
    return materiais[chave]

# ---------- ossos de punho e dedos + clipes de pose por forma ----------
def _mat_trs(t,q,esc):
    x,y,z,w=q
    m=[[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w),t[0]],
       [2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w),t[1]],
       [2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y),t[2]],
       [0,0,0,1]]
    for i in range(3):
        for k in range(3): m[i][k]*=esc[k]
    return m
def _mat_mul(a,b):
    return [[sum(a[i][k]*b[k][j] for k in range(4)) for j in range(4)] for i in range(4)]
def _mat_inv(m):
    # inversa rigida com escala uniforme perto de 1, suficiente para os ossos
    r=[[m[j][i] for j in range(3)] for i in range(3)]
    t=[m[i][3] for i in range(3)]
    ti=[-sum(r[i][k]*t[k] for k in range(3)) for i in range(3)]
    return [r[0]+[ti[0]],r[1]+[ti[1]],r[2]+[ti[2]],[0,0,0,1]]
def _quat_de_mat(m):
    m=[linha[:] for linha in m]
    for k in range(3):
        l=math.sqrt(m[0][k]**2+m[1][k]**2+m[2][k]**2) or 1
        for r in range(3): m[r][k]/=l
    tr=m[0][0]+m[1][1]+m[2][2]
    if tr>0:
        f=math.sqrt(tr+1)*2; w=0.25*f
        x=(m[2][1]-m[1][2])/f; y=(m[0][2]-m[2][0])/f; z=(m[1][0]-m[0][1])/f
    elif m[0][0]>m[1][1] and m[0][0]>m[2][2]:
        f=math.sqrt(1+m[0][0]-m[1][1]-m[2][2])*2; w=(m[2][1]-m[1][2])/f
        x=0.25*f; y=(m[0][1]+m[1][0])/f; z=(m[0][2]+m[2][0])/f
    elif m[1][1]>m[2][2]:
        f=math.sqrt(1+m[1][1]-m[0][0]-m[2][2])*2; w=(m[0][2]-m[2][0])/f
        x=(m[0][1]+m[1][0])/f; y=0.25*f; z=(m[1][2]+m[2][1])/f
    else:
        f=math.sqrt(1+m[2][2]-m[0][0]-m[1][1])*2; w=(m[1][0]-m[0][1])/f
        x=(m[0][2]+m[2][0])/f; y=(m[1][2]+m[2][1])/f; z=0.25*f
    l=math.sqrt(x*x+y*y+z*z+w*w) or 1
    return [x/l,y/l,z/l,w/l]
def _quat_eixo(eixo,graus):
    a=math.radians(graus)/2; s_=math.sin(a)
    return [eixo[0]*s_,eixo[1]*s_,eixo[2]*s_,math.cos(a)]
def _quat_mul(a,b):
    ax,ay,az,aw=a; bx,by,bz,bw=b
    return [aw*bx+ax*bw+ay*bz-az*by, aw*by-ax*bz+ay*bw+az*bx,
            aw*bz+ax*by-ay*bx+az*bw, aw*bw-ax*bx-ay*by-az*bz]
def _quat_euler(graus):
    gx,gy,gz=graus
    q=_quat_mul(_quat_eixo((0,0,1),gz),
        _quat_mul(_quat_eixo((0,1,0),gy),_quat_eixo((1,0,0),gx)))
    return q

nomes_nos={n.get('name'):i for i,n in enumerate(j['nodes'])}
# Sempre recalcula posicao de ligacao dos ossos de mao e tecido: se o GLB
# base ja traz os ossos de uma geracao anterior, reaproveitar a posicao
# velha deixava a malha nova pesada em osso espelhado, mao de costas.
if True:
    pai_de={}
    for i,n in enumerate(j['nodes']):
        for c in n.get('children',[]): pai_de[c]=i
    mundo={}
    def calc_mundo(i):
        if i not in mundo:
            n=j['nodes'][i]
            local=_mat_trs(n.get('translation',[0,0,0]),
                           n.get('rotation',[0,0,0,1]),
                           n.get('scale',[1,1,1]))
            mundo[i]=_mat_mul(calc_mundo(pai_de[i]),local) if i in pai_de else local
        return mundo[i]
    for i in range(len(j['nodes'])): calc_mundo(i)
    # inverse bind atuais
    acc_ibm=j['accessors'][j['skins'][0]['inverseBindMatrices']]
    bv_ibm=j['bufferViews'][acc_ibm['bufferView']]
    ini=bv_ibm.get('byteOffset',0)+acc_ibm.get('byteOffset',0)
    ibms=list(struct.unpack('<%df'%(acc_ibm['count']*16),
              bin_antigo[ini:ini+acc_ibm['count']*64]))
    mundo_novo={}
    for nome,pai,pos in OSSOS_MAO+OSSOS_TECIDO:
        desejado=_mat_trs(pos,[0,0,0,1],[1,1,1])
        mundo_novo[nome]=desejado
        mundo_pai=mundo_novo.get(pai) or mundo[nomes_nos[pai]]
        local=_mat_mul(_mat_inv(mundo_pai),desejado)
        ibm=[1,0,0,0, 0,1,0,0, 0,0,1,0, -pos[0],-pos[1],-pos[2],1]
        if nome in nomes_nos:
            indice=nomes_nos[nome]
            j['nodes'][indice]["translation"]=[local[0][3],local[1][3],local[2][3]]
            j['nodes'][indice]["rotation"]=_quat_de_mat(local)
            if indice in j['skins'][0]['joints']:
                k=j['skins'][0]['joints'].index(indice)
                ibms[k*16:(k+1)*16]=ibm
            else:
                j['skins'][0]['joints'].append(indice)
                ibms.extend(ibm)
        else:
            indice=len(j['nodes'])
            j['nodes'].append({"name":nome,
                               "translation":[local[0][3],local[1][3],local[2][3]],
                               "rotation":_quat_de_mat(local)})
            nomes_nos[nome]=indice
            no_pai=j['nodes'][nomes_nos[pai]]
            no_pai.setdefault('children',[]).append(indice)
            j['skins'][0]['joints'].append(indice)
            ibms.extend(ibm)
    bv=add_buffer(struct.pack('<%df'%len(ibms),*ibms))
    j['accessors'].append({"bufferView":bv,"componentType":5126,
                           "count":len(ibms)//16,"type":"MAT4"})
    j['skins'][0]['inverseBindMatrices']=len(j['accessors'])-1
    print(f"RIG ossos novos mao+tecido juntas={len(j['skins'][0]['joints'])}")
joints=[j['nodes'][i]['name'] for i in j['skins'][0]['joints']]
joint_idx={n:i for i,n in enumerate(joints)}
# clipes de pose da mao, substituindo os antigos se rodar de novo
j['animations']=[a for a in j.get('animations',[])
                 if a.get('name') not in POSES_MAO]
for nome_clipe,pose in POSES_MAO.items():
    canais=[]; amostras=[]
    bv_tempo=add_buffer(struct.pack('<2f',0.0,0.35))
    j['accessors'].append({"bufferView":bv_tempo,"componentType":5126,
                           "count":2,"type":"SCALAR","min":[0.0],"max":[0.35]})
    acc_tempo=len(j['accessors'])-1
    for nome_osso,graus in pose.items():
        q_ligacao=j['nodes'][nomes_nos[nome_osso]].get('rotation',[0,0,0,1])
        q=_quat_mul(q_ligacao,_quat_euler(graus))
        bv=add_buffer(struct.pack('<8f',q_ligacao[0],q_ligacao[1],q_ligacao[2],
                                  q_ligacao[3],q[0],q[1],q[2],q[3]))
        j['accessors'].append({"bufferView":bv,"componentType":5126,
                               "count":2,"type":"VEC4"})
        amostras.append({"input":acc_tempo,"output":len(j['accessors'])-1,
                         "interpolation":"LINEAR"})
        canais.append({"sampler":len(amostras)-1,
                       "target":{"node":nomes_nos[nome_osso],"path":"rotation"}})
    j['animations'].append({"name":nome_clipe,"channels":canais,"samplers":amostras})
    print(f"POSE {nome_clipe} canais={len(canais)}")

# ---------- postura de esgrimista da forma Ponteiro ----------
# Clipe proprio por acao, derivado do clipe do corpo: corpo de lado para
# o alvo, perfil estreito, perna da frente flexionada, perna de tras
# estendida, braco da espada pronto para estocada, braco livre para tras
# e para cima equilibrando, cabeca virada para o alvo. Tecelao continua
# conjurador nos clipes originais, sem misturar as duas posturas.
POSTURA_ESGRIMISTA = {
  "hips":(0,-34,0), "spine":(-8,-12,0), "chest":(-10,-18,4),
  "head":(0,48,-4),
  "upper_arm.R":(42,-10,0), "forearm.R":(18,0,0),
  "upper_arm.L":(38,18,28), "forearm.L":(18,0,18),
  "thigh.R":(-38,-10,0), "shin.R":(34,0,0), "foot.R":(-8,0,0),
  "thigh.L":(30,8,0), "shin.L":(-10,0,0), "foot.L":(18,0,0),
}
# intensidade por quadro, ataque e estocada com pico no impacto
ESGRIMA_CLIPES = {
  "ponteiro_idle":   ("idle",   [1.0,1.0,1.0,1.0], {}),
  "ponteiro_walk":   ("walk",   [0.78,0.72,0.78,0.72], {"thigh.R":0.45,"thigh.L":0.45,"shin.R":0.5}),
  "ponteiro_run":    ("run",    [0.82,0.74,0.82,0.74], {"thigh.R":0.4,"thigh.L":0.4,"shin.R":0.45}),
  "ponteiro_attack": ("attack", [0.72,1.18,1.42,0.92],
                      {"upper_arm.R":0.55,"forearm.R":0.6,"hips":0.55,"spine":0.55,"chest":0.7,"head":0.55,"thigh.R":1.2}),
  "ponteiro_q":      ("q",      [0.85,1.15,1.30,0.95], {"upper_arm.R":1.25,"chest":1.3}),
  "ponteiro_e":      ("wall",   [0.9,1.1,1.05,0.9], {"upper_arm.R":0.8,"forearm.R":1.4}),
  "ponteiro_dash":   ("dash",   [0.8,1.25,1.35,0.9], {"spine":1.8,"chest":1.5,"thigh.R":1.3,"thigh.L":1.3}),
  "ponteiro_ult":    ("ult",    [0.85,1.1,1.2,1.0], {"upper_arm.R":1.15,"head":0.85}),
}
def _ler_acessor(i):
    a=j['accessors'][i]; bv=j['bufferViews'][a['bufferView']]
    fmt={5126:'f',5123:'H',5121:'B',5125:'I'}[a['componentType']]
    n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
    ini=bv.get('byteOffset',0)+a.get('byteOffset',0)
    dados=struct.unpack('<%d%s'%(a['count']*n,fmt),
                        bin_antigo[ini:ini+a['count']*n*struct.calcsize(fmt)])
    return [dados[k*n:(k+1)*n] for k in range(a['count'])]
# acessores novos de pose nao estao no binario antigo, entao guarda os
# clipes originais antes de qualquer leitura e le so deles
_clipes_originais={a['name']:a for a in j['animations']
                   if not a['name'].startswith('ponteiro_')
                   and not a['name'].startswith('mao_')}
j['animations']=[a for a in j['animations'] if not a['name'].startswith('ponteiro_')]
_pai={}
for _i,_n in enumerate(j['nodes']):
    for _c in _n.get('children',[]): _pai[_c]=_i
def _amostrar_clipe(nome,tempo):
    local=[[list(n.get('translation',[0,0,0])),list(n.get('rotation',[0,0,0,1])),
            list(n.get('scale',[1,1,1]))] for n in j['nodes']]
    a=_clipes_originais[nome]
    for ch in a['channels']:
        samp=a['samplers'][ch['sampler']]
        tempos=[t[0] for t in _ler_acessor(samp['input'])]
        vals=_ler_acessor(samp['output'])
        if tempo<=tempos[0]: v=list(vals[0])
        elif tempo>=tempos[-1]: v=list(vals[-1])
        else:
            k=max(i for i in range(len(tempos)-1) if tempos[i]<=tempo)
            f=(tempo-tempos[k])/(tempos[k+1]-tempos[k])
            v=[vals[k][m]*(1-f)+vals[k+1][m]*f for m in range(len(vals[k]))]
            if ch['target']['path']=='rotation':
                l=math.sqrt(sum(x*x for x in v)) or 1; v=[x/l for x in v]
        idx={'translation':0,'rotation':1,'scale':2}[ch['target']['path']]
        local[ch['target']['node']][idx]=v
    return local
for nome_novo,(nome_base,intensidades,ajustes) in ESGRIMA_CLIPES.items():
    a_base=_clipes_originais[nome_base]
    duracao=max(_ler_acessor(samp['input'])[-1][0] for samp in a_base['samplers'])
    quadros=9
    tempos=[duracao*k/(quadros-1) for k in range(quadros)]
    # valores locais novos por no e caminho
    valores={}
    for qi,tempo in enumerate(tempos):
        f=qi/(quadros-1)
        pos=f*(len(intensidades)-1); k0=int(math.floor(pos)); k1=min(k0+1,len(intensidades)-1)
        intensidade=intensidades[k0]*(1-(pos-k0))+intensidades[k1]*(pos-k0)
        local=_amostrar_clipe(nome_base,tempo)
        mundo_antigo={}
        def calc_antigo(i):
            if i not in mundo_antigo:
                m=_mat_trs(local[i][0],local[i][1],local[i][2])
                mundo_antigo[i]=_mat_mul(calc_antigo(_pai[i]),m) if i in _pai else m
            return mundo_antigo[i]
        for i in range(len(j['nodes'])): calc_antigo(i)
        mundo_novo={}; delta_acum={}
        ordem=sorted(range(len(j['nodes'])),
                     key=lambda i: sum(1 for _ in iter(lambda: None,None)) if False else 0)
        # ordem por profundidade na hierarquia
        def profundidade(i):
            dpt=0
            while i in _pai: i=_pai[i]; dpt+=1
            return dpt
        for i in sorted(range(len(j['nodes'])),key=profundidade):
            nome_no=j['nodes'][i].get('name','')
            delta_pai=delta_acum.get(_pai.get(i),_mat_trs([0,0,0],[0,0,0,1],[1,1,1]))
            if nome_no in POSTURA_ESGRIMISTA:
                graus=[g*intensidade*ajustes.get(nome_no,1.0)
                       for g in POSTURA_ESGRIMISTA[nome_no]]
                # rotacao ao redor do pivo do osso ja transformado pelo pai
                pos_antiga=[mundo_antigo[i][0][3],mundo_antigo[i][1][3],mundo_antigo[i][2][3]]
                pos_nova=[sum(delta_pai[r][k]*pos_antiga[k] for k in range(3))+delta_pai[r][3]
                          for r in range(3)]
                rot=_mat_trs([0,0,0],_quat_euler(graus),[1,1,1])
                delta=_mat_mul(_mat_trs(pos_nova,[0,0,0,1],[1,1,1]),
                       _mat_mul(rot,_mat_trs([-x for x in pos_nova],[0,0,0,1],[1,1,1])))
            else:
                delta=_mat_trs([0,0,0],[0,0,0,1],[1,1,1])
            delta_acum[i]=_mat_mul(delta,delta_pai)
            mundo_novo[i]=_mat_mul(delta_acum[i],mundo_antigo[i])
            if i in _pai:
                local_novo=_mat_mul(_mat_inv(mundo_novo[_pai[i]]),mundo_novo[i])
            else:
                local_novo=mundo_novo[i]
            valores.setdefault(i,{'translation':[],'rotation':[],'scale':[]})
            valores[i]['translation'].append([local_novo[0][3],local_novo[1][3],local_novo[2][3]])
            valores[i]['rotation'].append(_quat_de_mat(local_novo))
            valores[i]['scale'].append(local[i][2])
    bv_tempo=add_buffer(struct.pack('<%df'%len(tempos),*tempos))
    j['accessors'].append({"bufferView":bv_tempo,"componentType":5126,
                           "count":len(tempos),"type":"SCALAR",
                           "min":[tempos[0]],"max":[tempos[-1]]})
    acc_tempo=len(j['accessors'])-1
    canais=[]; amostras=[]
    for i in range(len(j['nodes'])):
        if j['nodes'][i].get('name','') in ('AionRig',): continue
        if 'mesh' in j['nodes'][i]: continue
        if j['nodes'][i].get('name','').startswith(('punho.','dedo_','polegar_')): continue
        for caminho,tipo in (('translation','VEC3'),('rotation','VEC4'),('scale','VEC3')):
            lista=valores[i][caminho]
            plano=[x for v in lista for x in v]
            bv=add_buffer(struct.pack('<%df'%len(plano),*plano))
            j['accessors'].append({"bufferView":bv,"componentType":5126,
                                   "count":len(lista),"type":tipo})
            amostras.append({"input":acc_tempo,"output":len(j['accessors'])-1,
                             "interpolation":"LINEAR"})
            canais.append({"sampler":len(amostras)-1,
                           "target":{"node":i,"path":caminho}})
    j['animations'].append({"name":nome_novo,"channels":canais,"samplers":amostras})
    print(f"ESGRIMISTA {nome_novo} de {nome_base} canais={len(canais)}")

# remove materiais antigos de malha? mantem lista e acrescenta (indices velhos
# nao sao mais referenciados pelas malhas novas)
por_nome = {p.nome: p for p in partes}
total_tris = 0
for no in j['nodes']:
    nome = no.get('name','')
    if nome not in por_nome or 'mesh' not in no:
        continue
    parte = por_nome[nome]
    normais_suaves={}
    for a,b,c,cor,n,base,uv,pesos in parte.tris:
        for pt in (a,b,c):
            chave=tuple(round(x,4) for x in pt)
            acc=normais_suaves.setdefault(chave,[0.0,0.0,0.0])
            for k in range(3): acc[k]+=n[k]
    for chave,acc in normais_suaves.items():
        l=math.sqrt(sum(x*x for x in acc)) or 1.0
        normais_suaves[chave]=tuple(x/l for x in acc)
    por_cor = defaultdict(list)
    for a,b,c,cor,n,base,uv,pesos in parte.tris:
        ns=tuple(normais_suaves[tuple(round(x,4) for x in pt)] for pt in (a,b,c))
        por_cor[(cor,base)].append((a,b,c,ns,uv,pesos))
    prims = []
    ji = joint_idx[parte.osso]
    for (cor,base), tris in por_cor.items():
        pos, nor, jnt, wgt, uvs = [], [], [], [], []
        for a,b,c,ns,uv,pesos in tris:
            for k,p in enumerate((a,b,c)):
                pos.extend(p); nor.extend(ns[k])
                uvs.extend(uv_ilha(parte.nome, base, p, {
                    "HAIR":HAIR,"HAIR_L":HAIR_L,"HAIR_D":HAIR_D,"BEARD":BEARD,
                    "GREY":GREY,"IVORY":IVORY,"SKIN":SKIN}))
                lista=pesos[k] if pesos else [(parte.osso,1.0)]
                js=[joint_idx[nome_osso] for nome_osso,_ in lista]
                ws=[w for _,w in lista]
                jnt.extend((js+[0,0,0,0])[:4]); wgt.extend((ws+[0,0,0,0])[:4])
        total_tris += len(tris)
        # solda vertices iguais e indexa, GLB bem menor
        mapa={}; unicos=[]; indices=[]
        for vi in range(len(pos)//3):
            chave=(tuple(round(x,5) for x in pos[vi*3:vi*3+3]),
                   tuple(round(x,4) for x in nor[vi*3:vi*3+3]),
                   tuple(round(x,5) for x in uvs[vi*2:vi*2+2]),
                   tuple(jnt[vi*4:vi*4+4]),tuple(round(x,4) for x in wgt[vi*4:vi*4+4]))
            if chave not in mapa:
                mapa[chave]=len(unicos); unicos.append(vi)
            indices.append(mapa[chave])
        pos=[pos[vi*3+k] for vi in unicos for k in range(3)]
        nor=[nor[vi*3+k] for vi in unicos for k in range(3)]
        uvs=[uvs[vi*2+k] for vi in unicos for k in range(2)]
        jnt=[jnt[vi*4+k] for vi in unicos for k in range(4)]
        wgt=[wgt[vi*4+k] for vi in unicos for k in range(4)]
        def acc(dados, tipo, comp, fmt):
            bv = add_buffer(struct.pack('<%d%s' % (len(dados), fmt), *dados))
            a_ = {"bufferView":bv, "componentType":comp,
                  "count":len(dados)//{'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[tipo], "type":tipo}
            if tipo == 'VEC3' and fmt == 'f' and dados is pos:
                xs,ys,zs = pos[0::3],pos[1::3],pos[2::3]
                a_["min"]=[min(xs),min(ys),min(zs)]; a_["max"]=[max(xs),max(ys),max(zs)]
            j['accessors'].append(a_); return len(j['accessors'])-1
        prims.append({"attributes":{
            "POSITION": acc(pos,'VEC3',5126,'f'),
            "NORMAL":   acc(nor,'VEC3',5126,'f'),
            "JOINTS_0": acc(jnt,'VEC4',5121,'B'),
            "WEIGHTS_0":acc(wgt,'VEC4',5126,'f'),
            "TEXCOORD_0":acc(uvs,'VEC2',5126,'f')},
            "indices": acc(indices,'SCALAR',5125,'I'),
            "material": material(cor,base), "mode":4})
    j['meshes'][no['mesh']] = {"name": nome, "primitives": prims}


# Limpeza: fora acessores/materiais das malhas antigas, fica so o usado
# (animacoes, inverse bind e malhas novas). Sem isso o GLB carrega o corpo velho.
usados = set()
for anim in j.get('animations', []):
    for samp in anim['samplers']:
        usados.add(samp['input']); usados.add(samp['output'])
for skin in j.get('skins', []):
    if 'inverseBindMatrices' in skin: usados.add(skin['inverseBindMatrices'])
for mesh in j['meshes']:
    for prim in mesh['primitives']:
        usados.update(prim['attributes'].values())
        if 'indices' in prim: usados.add(prim['indices'])
views_usadas = {}
novo_buf = bytearray()
def remapear_view(bv_i):
    if bv_i in views_usadas: return views_usadas[bv_i]
    bv = j['bufferViews'][bv_i]
    ini = bv.get('byteOffset', 0)
    while len(novo_buf) % 4: novo_buf.append(0)
    novo = {"buffer":0, "byteOffset":len(novo_buf), "byteLength":bv['byteLength']}
    if 'byteStride' in bv: novo['byteStride'] = bv['byteStride']
    if 'target' in bv: novo['target'] = bv['target']
    novo_buf.extend(buf[ini:ini+bv['byteLength']])
    views_usadas[bv_i] = len(views_usadas)
    j['_views_novas'].append(novo)
    return views_usadas[bv_i]
j['_views_novas'] = []
mapa_acc = {}
acessores_novos = []
for i in sorted(usados):
    a = dict(j['accessors'][i])
    a['bufferView'] = remapear_view(a['bufferView'])
    mapa_acc[i] = len(acessores_novos)
    acessores_novos.append(a)
if view_pintura is not None:
    j['images'][0]['bufferView'] = remapear_view(view_pintura)
j['accessors'] = acessores_novos
j['bufferViews'] = j.pop('_views_novas')
buf = novo_buf
for anim in j.get('animations', []):
    for samp in anim['samplers']:
        samp['input'] = mapa_acc[samp['input']]; samp['output'] = mapa_acc[samp['output']]
for skin in j.get('skins', []):
    if 'inverseBindMatrices' in skin:
        skin['inverseBindMatrices'] = mapa_acc[skin['inverseBindMatrices']]
mats_usados = {}
for mesh in j['meshes']:
    for prim in mesh['primitives']:
        prim['attributes'] = {k: mapa_acc[v] for k, v in prim['attributes'].items()}
        if 'indices' in prim: prim['indices'] = mapa_acc[prim['indices']]
        if prim['material'] not in mats_usados:
            mats_usados[prim['material']] = len(mats_usados)
        prim['material'] = mats_usados[prim['material']]
j['materials'] = [j['materials'][i] for i in sorted(mats_usados, key=mats_usados.get)]

j['buffers'][0]['byteLength'] = len(buf)
js = json.dumps(j, separators=(',',':')).encode()
while len(js) % 4: js += b' '
while len(buf) % 4: buf.append(0)
j['buffers'][0]['byteLength'] = len(buf)
out = struct.pack('<III', 0x46546C67, 2, 12+8+len(js)+8+len(buf))
out += struct.pack('<I', len(js)) + b'JSON' + js
out += struct.pack('<I', len(buf)) + b'BIN\x00' + bytes(buf)
open(SAIDA, 'wb').write(out)
print(f"AION OK tris={total_tris} partes={len(partes)} materiais={len(materiais)} bytes={len(out)}")
