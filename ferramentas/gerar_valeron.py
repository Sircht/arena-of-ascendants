"""Valeron imperial. Executar na raiz com Python, NumPy, SciPy e Pillow."""
from pathlib import Path
import json,struct
import numpy as np
from scipy.spatial.transform import Rotation
from PIL import Image,ImageDraw
from math import sin,cos,pi

destino=Path('assets/war/3d')
dados=bytearray()
g=dict(asset=dict(version='2.0',generator='Arena / Valeron Imperial'),scene=0,
 scenes=[dict(nodes=[0])],nodes=[dict(name='Valeron',children=[])],meshes=[],materials=[],
 animations=[],accessors=[],bufferViews=[],images=[],textures=[])
def bloco(b):
    dados.extend(bytes(-len(dados)%4))
    g['bufferViews'].append(dict(buffer=0,byteOffset=len(dados),byteLength=len(b)))
    dados.extend(b)
    return len(g['bufferViews'])-1
def acesso(a,t='f',tipo=None):
    a=np.array(a,dtype=t)
    d=dict(bufferView=bloco(a.tobytes()),componentType=5126 if t=='f' else 5123,
           type=tipo or ('SCALAR' if a.ndim==1 else 'VEC'+str(a.shape[1])),count=len(a))
    if t=='f' and not tipo:
        d.update(min=np.atleast_1d(a.min(0)).tolist(),max=np.atleast_1d(a.max(0)).tolist())
    g['accessors'].append(d)
    return len(g['accessors'])-1

# Pintura vetorial da capa e gradação de luz das placas.
y,x=np.mgrid[0:1024,0:1024]/1023
for i,nome in enumerate(['Luz','Imperial']):
    luz=.76+.23*(1-y)+.08*np.sin(x*6.28)**2-.06*np.sin(11*y+2*x)+.13*np.exp(-((y-.07)/.036)**2)
    if i: luz=.55+.4*(1-y)+.13*np.cos(4*pi*x)+.08*np.sin(7*x+y)
    im=Image.fromarray(np.clip(luz[:,:,None]*([186,39,58] if i else [255,250,246]),0,255).astype('uint8'))
    if i:
        d=ImageDraw.Draw(im)
        for lado in [1,-1]:
            def pinta(p,cor='#f5ae50'):
                d.polygon([(512+lado*a,b) for a,b in p],fill=cor)
            pinta([(512,0),(490,0),(480,912),(320,857),(104,889),(0,955),(0,1024),(512,1024)])
            pinta([(0,985),(55,829),(226,760),(290,646),(304,761),(418,703),(370,826),(295,811),(90,930)])
            pinta([(0,910),(0,510),(70,424),(150,451),(205,357),(190,522),(143,499),(35,584)])
            pinta([(0,423),(0,136),(30,267),(91,322),(37,341)],'#ffcb73')
            pinta([(0,980),(103,918),(334,880),(510,954),(512,991),(316,915),(80,958)],'#ffe393')
    p=destino/(nome+'.png')
    im.save(p)
    g['images'].append(dict(bufferView=bloco(p.read_bytes()) if i else 0,mimeType='image/png'))
    g['textures'].append(dict(source=i))
cores={'Ouro':('ffc25b',.76),'Vinho':('c0364a',.56),'Aco':('c5d8e8',.83),'Couro':('422738',.07),
 'Sombra':('251927',0),'Pele':('ffbc8a',0),'Marfim':('ffe2ae',0),'Cabelo':('492a32',0),
 'Mel':('ff9b24',.18),'Rubi':('ff253a',.45),'Capa':('ffffff',0),'Bronze':('b45b29',.65)}
for nome,(cor,m) in cores.items():
    g['materials'].append(dict(name=nome,doubleSided=True,pbrMetallicRoughness=dict(
        baseColorFactor=[(v/255)**2.2 for v in bytes.fromhex(cor)]+[1],
        metallicFactor=m,roughnessFactor=.34 if m>.4 else .69,baseColorTexture=dict(index=int(nome=='Capa')))))
ossos={}
def osso(n,p,v):
    k=len(g['nodes'])
    o=np.array(v,float)
    g['nodes'][ossos[p][0] if p else 0]['children'].append(k)
    g['nodes'].append(dict(name=n,translation=(o-ossos[p][1] if p else o).tolist(),children=[]))
    ossos[n]=(k,o)
osso('Root',None,[0,0,0])
osso('Hips','Root',[0,.77,0])
osso('Spine','Hips',[0,.89,0])
osso('Chest','Spine',[0,1.1,0])
osso('Neck','Chest',[0,1.3,0])
osso('Head','Neck',[0,1.34,0])
osso('Manto','Chest',[0,1.29,-.2])
osso('Barra','Manto',[0,.83,-.37])
for s,l in [(1,'D'),(-1,'E')]:
    osso('Coxa'+l,'Hips',[s*.17,.77,0])
    osso('Joelho'+l,'Coxa'+l,[s*.205,.43,.02])
    osso('Pe'+l,'Joelho'+l,[s*.22,.135,0])
    osso('Braco'+l,'Chest',[s*.36,1.22,0])
    osso('Cotovelo'+l,'Braco'+l,[s*.465,.978,.008])
    osso('Mao'+l,'Cotovelo'+l,[s*.52,.767,.17])
osso('Espada','MaoD',[.52,.767,.17])
# Convenção do retarget e do medidor de passada do projeto.
for nome,(k,_) in ossos.items():
    for pt,en in [('Coxa','thigh'),('Joelho','shin'),('Pe','foot'),('Braco','upper_arm'),('Cotovelo','forearm'),('Mao','hand')]:
        if nome[:-1]==pt:
            g['nodes'][k]['name']=en+('.R' if nome[-1]=='D' else '.L')
    if nome in ['Hips','Spine','Chest','Head','Neck']:
        g['nodes'][k]['name']=nome.lower()
inv=[]
for k,o in ossos.values():
    a=np.eye(4)
    a[3,:3]=-o
    inv.append(a.flatten())
g['skins']=[dict(joints=list(range(1,len(ossos)+1)),inverseBindMatrices=acesso(inv,tipo='MAT4'),skeleton=1)]
partes={}
ilhas=[]
def grade(b,m,linhas,fechada=True):
    # Anéis em torno de Y, costura longitudinal atrás.
    v,f,uv,j,w=partes.setdefault(m,([],[],[],[],[]))
    n=len(linhas[0])
    dist=np.linalg.norm(np.diff(linhas,axis=0),axis=2).mean(axis=1).cumsum()
    altura=np.r_[0,dist/dist[-1]]
    if m!='Capa':
        perimetro=np.linalg.norm(np.roll(linhas,-1,axis=1)-linhas,axis=2).sum(axis=1)
        ilhas.append((uv,len(uv),len(linhas)*(n+1),np.mean(perimetro[1:-1]),dist[-1],m,b))
    for i,r in enumerate(linhas):
        for h in range(n+int(fechada)):
            pt=np.array(r[h%n])
            if b=='Espada':
                pt=np.array([.5*pt[0]-.8660254*pt[2],-.8660254*pt[0]-.5*pt[2],pt[1]])+ossos[b][1]
            k=len(v)
            v.append(pt)
            uv.append([h/(n if fechada else n-1),1-altura[i]])
            a=ossos[b][0]-1
            peso=np.clip((.99-pt[1])/.32,0,1) if b=='Manto' else 0
            j.append([a,a+1 if peso else 0,0,0])
            w.append([1-peso,peso,0,0])
            if i and h:
                q=k-n-int(fechada)
                f.extend([q-1,q,k,q-1,k,k-1])
def forma(b,m,perfis,n=14):
    linhas=[]
    for x,y,z,a,c in perfis:
        linhas.append([(x-a*sin(t),y,z-c*cos(t)) for t in np.arange(n)*2*pi/n])
    for i in [0,-1]:
        x,y,z,a,c=perfis[i]
        linhas.insert(0 if i==0 else len(linhas),[(x,y,z)]*n)
    grade(b,m,linhas)
def bola(b,m,x,y,z,a,h,c,n=14):
    forma(b,m,[(x,y+h*sin(t),z,a*cos(t),c*cos(t)) for t in np.linspace(-1.38,1.38,9)],n)
def placa(b,m,x,y,z,a,h,c,n=12):
    forma(b,m,[(x,y+h*t,z,a*u,c*u) for t,u in [(-1,.78),(-.78,1),(.48,.96),(.91,.71),(1,.52)]],n)
def gema(b,m,x,y,z,a,h,c):
    forma(b,m,[(x,y-h,z,.001,.001),(x,y,z,a,c),(x,y+h,z,.001,.001)],4)
def mecha(b,m,p,q,r,a,c):
    forma(b,m,[(*p,a*.62,c*.65),(*q,a,c),(*r,.001,.001)],8)
# Tronco e saias
bola('Hips','Couro',0,.78,0,.292,.2,.208)
placa('Spine','Couro',0,.972,0,.27,.19,.19)
placa('Chest','Vinho',0,1.162,0,.36,.169,.239)
for i in range(3):
    y=.96+.094*i
    for m,dy in [('Ouro',0),('Vinho',.023)]:
        forma('Chest' if i else 'Spine',m,[(0,y+dy+t,.075,.28*u,.172*u) for t,u in [(-.073,.12),(.02,1),(.069,.98)]])
placa('Hips','Ouro',0,.855,0,.305,.055,.222)
placa('Hips','Couro',0,.854,0,.312,.035,.23)
gema('Hips','Ouro',0,.846,.234,.115,.113,.075)
gema('Hips','Rubi',0,.852,.295,.048,.063,.025)
gema('Chest','Ouro',0,1.222,.235,.106,.119,.05)
gema('Chest','Rubi',0,1.224,.276,.065,.071,.027)
placa('Neck','Couro',0,1.313,0,.149,.112,.14)
for s,l in [(1,'D'),(-1,'E')]:
    b='Coxa'+l
    placa(b,'Couro',.184*s,.6,0,.129,.207,.143)
    for m,y in [('Ouro',.638),('Vinho',.664)]:
        forma(b,m,[(.231*s,y,0,.16,.19),(.218*s,y+.045,0,.155,.18),(.15*s,.839,0,.145,.139)])
    b='Joelho'+l
    bola(b,'Sombra',.205*s,.428,0,.115,.117,.12)
    placa(b,'Aco',.215*s,.278,0,.103,.17,.112)
    placa(b,'Vinho',.215*s,.281,.031,.11,.142,.108)
    gema(b,'Ouro',.209*s,.419,.113,.123,.146,.084)
    gema(b,'Bronze',.209*s,.426,.181,.069,.094,.026)
    b='Pe'+l
    placa(b,'Couro',.22*s,.083,.057,.132,.083,.202)
    placa(b,'Ouro',.22*s,.15,0,.131,.033,.146)
    placa(b,'Ouro',.22*s,.068,.171,.134,.059,.103)
    b='Braco'+l
    bola(b,'Couro',.42*s,1.101,0,.107,.194,.114)
    for i in range(2):
        for m,dy in [('Ouro',0),('Vinho' if not i else 'Bronze',.029)]:
            placa(b,m,(.408-.02*i)*s,1.159+.104*i+dy,0,.189+.011*i,.092,.215)
    bola(b,'Ouro',.379*s,1.32,0,.202,.092,.202)
    gema(b,'Ouro',.423*s,1.248,.194,.099,.128,.054)
    b='Cotovelo'+l
    bola(b,'Sombra',.469*s,.97,.029,.091,.113,.105)
    placa(b,'Vinho',.489*s,.903,.092,.112,.107,.115)
    for y,z in [( .966,.044),(.823,.135)]:
        placa(b,'Ouro',.496*s,y,z,.119,.029,.121)
    b='Mao'+l
    bola(b,'Couro',.52*s,.756,.162,.099,.092,.114)
    for i in range(4):
        bola(b,'Sombra',.547*s,.738,.095+.048*i,.067,.064,.028,10)
    bola(b,'Couro',.458*s,.766,.207,.043,.051,.078)
# Capa contínua, vista pelas costas.
grade('Manto','Capa',[[((.562-.207*t)*u,.268+1.046*t+.095*u*u*(1-t),
    -.62+.41*t+.176*u*u-.029*cos(2*pi*u)) for u in np.linspace(-1,1,41)] for t in np.linspace(0,1,25)],False)
for s in [-1,1]:
    for i in range(3):
        mecha('Chest','Marfim',(.22*s,1.322,-.018),(.306*s,1.396,-.116*i),((.51-.025*i)*s,1.466-.027*i,-.126*i),.072,.094)
    gema('Hips','Ouro',s*.086,.858,.251,.052,.065,.045)
    mecha('Hips','Ouro',(s*.069,.875,.247),(s*.082,.82,.248),(s*.058,.759,.246),.039,.028)
    mecha('Hips','Vinho',(s*.041,.81,.204),(s*.041,.69,.216),(s*.043,.478,.247),.064,.023)
    gema('Hips','Ouro',s*.042,.587,.239,.027,.093,.012)
for i in range(19):
    t=i*pi/18
    x,z=.406*cos(t),-.265*sin(t)
    bola('Chest','Marfim',x,1.335,z,.105,.086,.093,10)
    mecha('Chest','Marfim',(x,1.374,z),(x*1.06,1.318,z*1.13),(x*1.24,1.2+.055*(i%2),z*1.48),.081,.069)
# Rosto, mandíbula, sobrancelhas e franja assimétrica
b='Head'
forma(b,'Pele',[(0,1.32,.147,.071,.082),(0,1.39,.069,.205,.204),
 (0,1.52,.035,.27,.25),(0,1.68,.017,.283,.265),(0,1.831,0,.19,.19)],24)
bola(b,'Cabelo',0,1.694,-.06,.323,.256,.288,24)
for s in [-1,1]:
    bola(b,'Pele',.264*s,1.528,.01,.059,.088,.048)
    bola(b,'Marfim',.113*s,1.545,.259,.082,.031,.021)
    bola(b,'Mel',.099*s,1.547,.277,.031,.031,.012)
    bola(b,'Sombra',.097*s,1.548,.287,.013,.025,.007)
    bola(b,'Marfim',.09*s,1.559,.294,.006,.008,.003)
    mecha(b,'Sombra',(.043*s,1.57,.288),(.119*s,1.601,.274),(.216*s,1.631,.212),.066,.017)
    mecha(b,'Cabelo',(.21*s,1.79,.066),(.254*s,1.683,.134),(.241*s,1.467,.128),.071,.086)
    for i in range(4):
        z=.061-.089*i
        mecha(b,'Cabelo',(.164*s,1.839,z),(.268*s,1.724-.037*i,z),(.384*s,1.661-.062*i,z-.144),.092,.099)
    for i in range(3):
        x=s*(.041+.087*i)
        mecha(b,'Cabelo',(x,1.77,-.188),(x,1.604,-.229),(x*1.21,1.426+.038*(i%2),-.314),.108,.099)
for i in range(6):
    x=-.21+.083*i
    mecha(b,'Cabelo',(.112,1.891,.049),(x,1.804+.026*sin(i),.196),
          (x-.153+.037*i,1.563+.057*(i%3),.314),.117,.107)
mecha(b,'Cabelo',(-.179,1.808,0),(.02,1.938,.035),(.24,2,-.073),.147,.14)
mecha(b,'Pele',(0,1.543,.268),(0,1.47,.29),(0,1.453,.278),.034,.035)
bola(b,'Cabelo',0,1.409,.267,.063,.007,.008)
for i in range(3):
    mecha('Head','Cabelo',(.018,1.814,.123),(-.108,1.909-.032*i,.123+.036*i),(-.326,1.811-.067*i,.12+.066*i),.134,.082)
# Espada. Distâncias ao centro da mão no eixo longitudinal, em metros.
b='Espada'
placa(b,'Couro',0,0,0,.044,.226,.044)
gema(b,'Ouro',0,-.241,0,.092,.099,.072)
for h in [-.157,.159]:
    placa(b,'Ouro',0,h,0,.064,.026,.064)
for s in [-1,1]:
    mecha(b,'Ouro',(0,.233,0),(.229*s,.279,0),(.344*s,.152,0),.096,.053)
    mecha(b,'Ouro',(.09*s,.246,0),(.147*s,.37,0),(.171*s,.522,0),.058,.054)
for m,a,c,h in [('Aco',.177,.044,1.86),('Ouro',.143,.054,1.771),('Vinho',.092,.064,1.626)]:
    forma(b,m,[(0,.239,0,a*.61,c),(0,.453,0,a,c),(0,1.536,0,a*.8,c*.65),(0,h,0,.0001,.0001)],4)
gema(b,'Ouro',0,.256,0,.192,.193,.093)
for s in [-1,1]:
    gema(b,'Rubi',0,.257,.084*s,.098,.116,.033)
# Distribuir as ilhas em faixas com escala em texels por metro e margem de sangria.
def pintar_atlas():
    lado=2048
    for densidade in range(440,90,-10):
        x=y=linha=0
        retangulos=[]
        for uv,inicio,q,l,h,m,b in sorted(ilhas,key=lambda i:-i[4]):
            w=max(12,round(l*densidade))
            a=max(12,round(h*densidade))
            if x+w+12>lado:
                y+=linha
                x=linha=0
            retangulos.append((x+6,y+6,w,a,uv,inicio,q,m,b))
            linha=max(linha,a+12)
            x+=w+12
        if y+linha<=lado: break
    assert y+linha<=lado
    print(len(ilhas),'ilhas no atlas,',densidade,'px/m')
    atlas=Image.new('RGB',(lado,lado),'#34293c')
    base=Image.open(destino/'Luz.png')
    for x,y,w,h,uv,inicio,q,m,b in retangulos:
        tinta=base.resize((w,h))
        d=ImageDraw.Draw(tinta)
        if m in ('Vinho','Ouro','Aco','Bronze'):
            # Filetes de luz quebrados nas bordas e sombra quente junto da junta.
            for centro in [.25,.5,.75]:
                def traco(p,cor):
                    d.polygon([((centro+u)*w,v*h) for u,v in p],fill=cor)
                traco([(-.105,.78),(.025,.81),(.11,.75),(.025,.88)],'#ac8a83')
                traco([(-.088,.26),(-.031,.155),(.102,.215),(-.044,.217)],'#fff6d9')
        if m=='Cabelo':
            d.polygon([(.4*w,.27*h),(.46*w,.56*h),(.42*w,.8*h),(.38*w,.58*h)],fill='#ffdfbc')
        if m=='Couro' and b=='Espada':
            for i in range(10):
                d.line([(0,i*h/10),(w,(i+1)*h/10)],fill='#766477',width=2)
        atlas.paste(Image.fromarray(np.pad(np.array(tinta),((6,6),(6,6),(0,0)),mode='edge')),(x-6,y-6))
        for k in range(inicio,inicio+q):
            u,v=uv[k]
            uv[k]=[(x+u*w)/lado,(y+v*h)/lado]
    atlas.save(destino/'Luz.png')
    g['images'][0]['bufferView']=bloco((destino/'Luz.png').read_bytes())
pintar_atlas()
prims=[]
for m,(v,f,uv,j,w) in partes.items():
    v=np.array(v)
    tri=np.reshape(f,(-1,3))
    a,b,c=v[tri].transpose(1,0,2)
    normal=np.cross(b-a,c-a)
    ok=np.linalg.norm(normal,axis=1)>1e-10
    nor=np.zeros_like(v)
    for col in tri.T:
        np.add.at(nor,col,normal)
    nor/=np.maximum(np.linalg.norm(nor,axis=1,keepdims=True),1e-15)
    usado,idx=np.unique(tri[ok],return_inverse=True)
    attrs={k:acesso(np.array(t)[usado],'H' if k=='JOINTS_0' else 'f') for k,t in
           dict(POSITION=v,NORMAL=nor,TEXCOORD_0=uv,JOINTS_0=j,WEIGHTS_0=w).items()}
    prims.append(dict(material=list(cores).index(m),attributes=attrs,indices=acesso(idx.flatten(),'H')))
g['meshes'].append(dict(name='Imperial',primitives=prims))
g['nodes'][0]['children'].append(len(g['nodes']))
g['nodes'].append(dict(name='Armadura',mesh=0,skin=0))
# Poses locais em graus. O movimento no chão pertence à simulação.
duracoes=dict(idle=2,walk=.96,run=.64,dash=.18,attack=.30,attack2=.30,attack3final=.42,
              q_sismico=.75,guarda=2.2,ult_quebra=.95,hurt=.32,die=1.15)
impactos=dict(attack=.1,attack2=.1,attack3final=.1,q_sismico=.4,ult_quebra=.5)
def pose(n,t):
    u=t/duracoes[n]
    onda=sin(2*pi*u)
    p={'Chest':(2*onda,0,0),'Espada':(-25,49,0),'Manto':(4+3*onda,0,0),'Barra':(3*onda,0,0)}
    dy=.008*onda
    if n in ('walk','run','dash'):
        f=1 if n=='run' else .58
        if n=='dash': onda=.92*sin(pi*u)
        dy=.043*onda**2 if n!='dash' else -.09*onda
        for l,s in [('D',1),('E',-1)]:
            p['Coxa'+l]=(-s*onda*39*f,0,0)
            p['Joelho'+l]=(max(0,s*cos(2*pi*u))*48*f,0,0)
            p['Braco'+l]=(s*onda*22*f,0,s*4)
            p['Cotovelo'+l]=(-19*f,0,0)
        p.update(Chest=(13*f,8*onda,0),Manto=(18*f,0,3*onda),Barra=(11+7*onda,0,0),Espada=(-16,54,0))
    if n in impactos:
        hit=impactos[n]
        pesado=n in ('q_sismico','ult_quebra','attack3final')
        sinal=-1 if n=='attack2' else 1
        def curva(a,h,r):
            return np.interp(t,[0,hit*.62,hit,hit+(duracoes[n]-hit)*.28,duracoes[n]],[0,a,h,r,0])
        giro=curva(23,-17,-27)*sinal
        p.update(Chest=(curva(-9,13,16),giro,0),BracoD=(curva(-63 if pesado else -21,-32,-18),0,curva(17,5,8)),
            CotoveloD=(curva(-13,-5,-4),0,0),BracoE=(curva(-30,21,15),0,-13),
            Head=(0,-giro*.72,0),Manto=(curva(12,16,9),0,-giro*.28))
        p['Espada']=(-25+curva(-22 if pesado else 9,61 if pesado else 46,58),
                      49+curva(10 if pesado else 64*sinal,-46,-50-31*sinal),0)
        if n=='ult_quebra':
            # Recolher os joelhos durante o salto e abrir o braço de equilíbrio.
            p['BracoE']=(curva(-55,32,19),0,curva(-47,-22,-13))
            p['Manto']=(curva(31,17,14),0,-giro*.43)
            p['BracoD']=(curva(-82,-32,-24),0,curva(19,5,8))
        dy=curva(.028,-.061,-.046)
        p['JoelhoE']=p['JoelhoD']=(-dy*400,0,0)
        p['CoxaE']=p['CoxaD']=(dy*200,0,0)
        if n=='ult_quebra':
            p['CoxaE']=(curva(-45,-12,-8),0,0)
            p['JoelhoE']=(curva(55,24,15),0,0)
            p['JoelhoD']=(curva(39,22,12),0,0)
    if n=='guarda':
        a=min(t/.09,1)
        p.update(BracoD=(-36*a,0,0),CotoveloD=(-22*a,0,0),BracoE=(-61*a,0,-7*a),
                 Espada=(-21+36*a,42-104*a,0),Chest=(6*a,0,0))
    if n=='hurt':
        p.update(Chest=(-23*sin(pi*u),-12*sin(pi*u),0),Head=(-12*sin(pi*u),0,0))
    if n=='die':
        a=min(1,(u/.81)**2)
        p.update(Hips=(-85*a,0,0),Chest=(9*a,0,0),Manto=(-22*a,0,0),Espada=(-21+31*a,42+38*a,0))
        dy=-.395*a
    # O punho e os dedos acompanham toda a rotação do cabo.
    p['MaoD']=p.pop('Espada')
    return p,dy
for n,d in duracoes.items():
    frames=np.linspace(0,d,round(d*100)+1)
    poses=[pose(n,t) for t in frames]
    entree=acesso(frames)
    anim=dict(name=n,channels=[],samplers=[])
    for b,(k,o) in ossos.items():
        if b=='Root':continue
        rot=Rotation.from_euler('xyz',[p.get(b,(0,0,0)) for p,_ in poses],degrees=True).as_quat()
        canais={'rotation':rot}
        if b=='Hips':canais['translation']=[o+[0,dy,0] for _,dy in poses]
        for caminho,val in canais.items():
            anim['channels'].append(dict(sampler=len(anim['samplers']),target=dict(node=k,path=caminho)))
            anim['samplers'].append(dict(input=entree,output=acesso(val)))
    g['animations'].append(anim)
g['buffers']=[dict(byteLength=len(dados))]
def trecho(b,t):
    return struct.pack('<I4s',len(b),t)+b
cab=json.dumps(g).encode()
conteudo=trecho(cab+b' '*(-len(cab)%4),b'JSON')+trecho(dados,b'BIN\0')
(destino/'imperial.glb').write_bytes(struct.pack('<4sII',b'glTF',2,len(conteudo)+12)+conteudo)
print(sum(g['accessors'][p['indices']]['count']//3 for p in prims),'triângulos')
