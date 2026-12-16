#!/usr/bin/env python3
# Prova visual do Aion polido: amostra os clipes do GLB, aplica a pose de
# mao da forma por cima, desenha circulos com runas, aura relogio e lancas
# como o jogo e o visualizador fazem, e gera print e GIF.
# Uso: python3 ferramentas/prova_aion.py [aion.glb] [pasta_saida]
import io, json, math, os, struct, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont

GLB = sys.argv[1] if len(sys.argv) > 1 else "assets/aion/3d/aion.glb"
SAIDA = sys.argv[2] if len(sys.argv) > 2 else "."
d = open(GLB,'rb').read(); ln = struct.unpack('<I',d[12:16])[0]
j = json.loads(d[20:20+ln]); off = 20+ln
bln = struct.unpack('<I',d[off:off+4])[0]; buf = d[off+8:off+8+bln]

def acc(i):
    a=j['accessors'][i]; bv=j['bufferViews'][a['bufferView']]
    comp={5126:'f4',5123:'u2',5121:'u1',5125:'u4'}[a['componentType']]
    n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
    arr=np.frombuffer(buf,dtype=comp,count=a['count']*n,
        offset=bv.get('byteOffset',0)+a.get('byteOffset',0)).reshape(a['count'],n)
    return arr.astype(np.float64) if comp=='f4' else arr

tex=None
if j.get('images'):
    bv=j['bufferViews'][j['images'][0]['bufferView']]
    ini=bv.get('byteOffset',0)
    tex=np.asarray(Image.open(io.BytesIO(buf[ini:ini+bv['byteLength']])).convert('RGB')).astype(float)/255

def quat_m(q):
    x,y,z,w=q; return np.array([
    [1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w),0],
    [2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w),0],
    [2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y),0],[0,0,0,1]],float)
def trs(t,q,s):
    m=quat_m(q); m[:3,:3]*=np.array(s); m[:3,3]=t; return m
pai={}
for i,n in enumerate(j['nodes']):
    for c in n.get('children',[]): pai[c]=i
nomes={n.get('name'):i for i,n in enumerate(j['nodes'])}
anims={a['name']:a for a in j.get('animations',[])}

def duracao(nome):
    if nome not in anims: return 0
    return max(acc(s['input'])[:,0].max() for s in anims[nome]['samplers'])

def aplicar(local,nome,tempo):
    if nome not in anims: return
    a=anims[nome]
    for ch in a['channels']:
        samp=a['samplers'][ch['sampler']]
        tempos=acc(samp['input'])[:,0]; vals=acc(samp['output'])
        if tempo<=tempos[0]: v=vals[0]
        elif tempo>=tempos[-1]: v=vals[-1]
        else:
            k=np.searchsorted(tempos,tempo)-1
            f=(tempo-tempos[k])/(tempos[k+1]-tempos[k])
            v=vals[k]*(1-f)+vals[k+1]*f
            if ch['target']['path']=='rotation': v/=np.linalg.norm(v)
        idx={'translation':0,'rotation':1,'scale':2}[ch['target']['path']]
        local[ch['target']['node']][idx]=np.array(v,float)

def mundos(clipe=None,tempo=0,pose=None,tempo_pose=0.35):
    local=[[np.array(n.get('translation',[0,0,0]),float),
            np.array(n.get('rotation',[0,0,0,1]),float),
            np.array(n.get('scale',[1,1,1]),float)] for n in j['nodes']]
    aplicar(local,clipe,tempo)
    aplicar(local,pose,tempo_pose)
    W=[None]*len(j['nodes'])
    def calc(i):
        if W[i] is None:
            m=trs(*local[i])
            W[i]=calc(pai[i])@m if i in pai else m
        return W[i]
    for i in range(len(W)): calc(i)
    return W

ibm=acc(j['skins'][0]['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
juntas=j['skins'][0]['joints']

def pele(W):
    return np.array([W[juntas[k]]@ibm[k] for k in range(len(juntas))])

def triangulos(clipe,tempo,forma,pose=None):
    W=mundos(clipe,tempo,pose); S=pele(W)
    blocos_P=[]; blocos_N=[]; blocos_C=[]; blocos_U=[]
    for no in j['nodes']:
        if 'mesh' not in no: continue
        nome=no.get('name','')
        if forma=='tecelao' and nome=='Aion_espada_ponteiro': continue
        for prim in j['meshes'][no['mesh']]['primitives']:
            at=prim['attributes']
            pos=acc(at['POSITION']); nor=acc(at['NORMAL'])
            uv=acc(at['TEXCOORD_0']) if 'TEXCOORD_0' in at else np.zeros((len(pos),2))
            jnt=acc(at['JOINTS_0']).astype(int); wgt=acc(at['WEIGHTS_0'])
            P=np.zeros((len(pos),3)); N=np.zeros((len(pos),3))
            for k in range(4):
                M=S[jnt[:,k]]
                P+=wgt[:,k:k+1]*(np.einsum('nij,nj->ni',M[:,:3,:3],pos)+M[:,:3,3])
                N+=wgt[:,k:k+1]*np.einsum('nij,nj->ni',M[:,:3,:3],nor)
            mat=j['materials'][prim['material']]['pbrMetallicRoughness']
            fator=np.array(mat.get('baseColorFactor',[1,1,1,1])[:3])
            idx=acc(prim['indices'])[:,0].astype(int) if 'indices' in prim else np.arange(len(pos))
            idx=idx[:len(idx)//3*3].reshape(-1,3)
            cor=np.tile(fator,(len(idx),1))
            uvs=uv[idx] if 'baseColorTexture' in mat and tex is not None else np.full((len(idx),3,2),-1.0)
            blocos_P.append(P[idx]); blocos_N.append(N[idx]); blocos_C.append(cor); blocos_U.append(uvs)
    tris_P=list(blocos_P); tris_N=list(blocos_N); tris_C=list(blocos_C); tris_U=list(blocos_U)
    def juntar():
        return (np.concatenate(tris_P),np.concatenate(tris_N),
                np.concatenate(tris_C),np.concatenate(tris_U))
    # elementos da forma, como no jogo e no visualizador
    def ponto_skin(nome_osso,pt):
        if nome_osso not in nomes: nome_osso='hand.'+nome_osso[-1]
        k=juntas.index(nomes[nome_osso]); M=S[k]
        return M[:3,:3]@np.array(pt)+M[:3,3], M[:3,:3]
    def anel(centro,eixo_x,eixo_y,r1,r2,cor,seg=36):
        for i in range(seg):
            a0,a1=2*math.pi*i/seg,2*math.pi*(i+1)/seg
            def P(r,a): return centro+eixo_x*(r*math.cos(a))+eixo_y*(r*math.sin(a))
            tris_P.append(np.array([[P(r1,a0),P(r2,a0),P(r2,a1)]])); tris_N.append(np.array([[np.cross(eixo_x,eixo_y)]*3])); tris_C.append(np.array([cor],float)); tris_U.append(np.full((1,3,2),-1.0))
            tris_P.append(np.array([[P(r1,a0),P(r2,a1),P(r1,a1)]])); tris_N.append(np.array([[np.cross(eixo_x,eixo_y)]*3])); tris_C.append(np.array([cor],float)); tris_U.append(np.full((1,3,2),-1.0))
    def marcas(centro,eixo_x,eixo_y,raio,cor,n=12,comp=0.035,larg=0.010):
        for i in range(n):
            a=2*math.pi*i/n; dirv=eixo_x*math.cos(a)+eixo_y*math.sin(a)
            perp=-eixo_x*math.sin(a)+eixo_y*math.cos(a)
            c=centro+dirv*raio
            tris_P.append(np.array([[c-dirv*comp/2-perp*larg,c+dirv*comp/2-perp*larg,
                                   c+dirv*comp/2+perp*larg]])); tris_N.append(np.array([[np.cross(eixo_x,eixo_y)]*3])); tris_C.append(np.array([cor],float)); tris_U.append(np.full((1,3,2),-1.0))
            tris_P.append(np.array([[c-dirv*comp/2-perp*larg,c+dirv*comp/2+perp*larg,
                                   c-dirv*comp/2+perp*larg]])); tris_N.append(np.array([[np.cross(eixo_x,eixo_y)]*3])); tris_C.append(np.array([cor],float)); tris_U.append(np.full((1,3,2),-1.0))
    if forma=='tecelao':
        for lado,sinal,cor1,cor2 in (('R',1,(1,0.78,0.25),(0.35,0.9,1)),
                                     ('L',-1,(0.35,0.9,1),(1,0.78,0.25))):
            centro,R=ponto_skin(f'punho.{lado}',(sinal*0.72,1.27,0.13))
            normal=R@np.array([0,0,1.]); normal/=np.linalg.norm(normal)
            ex=np.cross([0,1,0],normal)
            if np.linalg.norm(ex)<0.1: ex=np.array([1.,0,0])
            ex/=np.linalg.norm(ex); ey=np.cross(normal,ex)
            anel(centro,ex,ey,0.118,0.145,cor1)
            anel(centro,ex,ey,0.060,0.080,cor2)
            marcas(centro,ex,ey,0.132,cor2,12,0.036,0.009)   # runas
            marcas(centro,ex,ey,0.070,cor1,8,0.024,0.007)
        centro,R=ponto_skin('chest',(0,1.24,-0.44))
        ex=R@np.array([1.,0,0]); ex/=np.linalg.norm(ex)
        ey=R@np.array([0,1.,0]); ey/=np.linalg.norm(ey)
        anel(centro,ex,ey,0.365,0.410,(0.35,0.9,1),48)
        anel(centro,ex,ey,0.270,0.300,(1,0.78,0.25),48)
        marcas(centro,ex,ey,0.388,(1,0.78,0.25),12,0.070,0.016)
        for ang,comp,larg in ((0.9,0.30,0.040),(2.4,0.39,0.028)):
            dirv=ex*math.cos(ang)+ey*math.sin(ang)
            perp=-ex*math.sin(ang)+ey*math.cos(ang)
            tris_P.append(np.array([[centro-perp*larg/2,centro+perp*larg/2,centro+dirv*comp]]))
            tris_N.append(np.array([[np.cross(ex,ey)]*3])); tris_C.append(np.array([[1,0.85,0.4]],float)); tris_U.append(np.full((1,3,2),-1.0))
    else:
        centro,R=ponto_skin('chest',(0,1.18,-0.40))
        ex=R@np.array([1.,0,0]); ex/=np.linalg.norm(ex)
        ey=R@np.array([0,1.,0]); ey/=np.linalg.norm(ey)
        for i in range(7):
            frac=i/6; ang=math.radians(-66+132*frac)
            dirv=ex*math.sin(ang)+ey*math.cos(ang)
            perp=ex*math.cos(ang)-ey*math.sin(ang)
            comp=0.44*(1-0.34*abs(frac-0.5)*2); larg=0.040
            base=centro+dirv*0.10
            tris_P.append(np.array([[base-perp*larg,base+perp*larg,base+dirv*comp]]))
            tris_N.append(np.array([[np.cross(ex,ey)]*3])); tris_C.append(np.array([[1,0.72,0.18]],float)); tris_U.append(np.full((1,3,2),-1.0))
            tris_P.append(np.array([[base-perp*larg*0.45,base+perp*larg*0.45,base+dirv*comp*0.92]]))
            tris_N.append(np.array([[np.cross(ex,ey)]*3])); tris_C.append(np.array([[1,0.88,0.45]],float)); tris_U.append(np.full((1,3,2),-1.0))
    return juntar()

def render(tris,larg,alt,giro=0,inclinacao=12,alvo=(0,1.05,0),escala=None,fundo=(24,22,38),detalhe=24):
    P,N,C,U=tris
    SS=2
    img=Image.new('RGB',(larg*SS,alt*SS),fundo); dr=ImageDraw.Draw(img)
    gy=math.radians(giro); gp=math.radians(inclinacao)
    Ry=np.array([[math.cos(gy),0,math.sin(gy)],[0,1,0],[-math.sin(gy),0,math.cos(gy)]])
    Rx=np.array([[1,0,0],[0,math.cos(gp),-math.sin(gp)],[0,math.sin(gp),math.cos(gp)]])
    R=Rx@Ry
    if escala is None: escala=min(larg,alt)*0.42
    Q=(P-np.array(alvo))@R.T
    n=N@R.T
    # subdivide triangulo grande na tela para a pintura interpolar
    for _ in range(4):
        sx=larg/2+Q[:,:,0]*escala; sy=alt/2-Q[:,:,1]*escala
        aresta=np.maximum(np.hypot(sx[:,0]-sx[:,1],sy[:,0]-sy[:,1]),
                          np.hypot(sx[:,1]-sx[:,2],sy[:,1]-sy[:,2]))
        grandes=aresta>detalhe
        if not grandes.any() or len(Q)>260000: break
        def meio(A): return (A[:,0]+A[:,1])/2,(A[:,1]+A[:,2])/2,(A[:,2]+A[:,0])/2
        def dividir(A):
            ab,bc,ca=meio(A)
            return np.concatenate([
                np.stack([A[:,0],ab,ca],axis=1),np.stack([ab,A[:,1],bc],axis=1),
                np.stack([ca,bc,A[:,2]],axis=1),np.stack([ab,bc,ca],axis=1)])
        Qg,ng,Cg,Ug=Q[grandes],n[grandes],C[grandes],U[grandes]
        Q=np.concatenate([Q[~grandes],dividir(Qg)])
        n=np.concatenate([n[~grandes],dividir(ng)])
        C=np.concatenate([C[~grandes],np.tile(Cg,(4,1))])
        U=np.concatenate([U[~grandes],dividir(Ug)])
    nm=n.mean(axis=1); nn=np.linalg.norm(nm,axis=1,keepdims=True)
    nm=nm/np.maximum(nn,1e-9)
    luz=np.array([0.45,0.75,0.65]); luz/=np.linalg.norm(luz)
    dif=np.maximum(0,nm@luz)
    cores=C.copy()
    if tex is not None:
        com_tex=U[:,0,0]>=0
        uvm=U[com_tex].mean(axis=1)
        px=((uvm[:,0]%1)*(tex.shape[1]-1)).astype(int)
        py=((uvm[:,1]%1)*(tex.shape[0]-1)).astype(int)
        cores[com_tex]=cores[com_tex]*tex[py,px]
    cores=np.clip(cores*(0.72+0.48*dif)[:,None],0,1)
    ordem=np.argsort(Q[:,:,2].mean(axis=1))
    sx=larg*SS/2+Q[:,:,0]*escala*SS; sy=alt*SS/2-Q[:,:,1]*escala*SS
    for i in ordem:
        dr.polygon([(sx[i,0],sy[i,0]),(sx[i,1],sy[i,1]),(sx[i,2],sy[i,2])],
                   fill=tuple(int(x*255) for x in cores[i]))
    return img.resize((larg,alt),Image.LANCZOS)

def fonte(tam):
    for caminho in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
                    "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"):
        if os.path.exists(caminho): return ImageFont.truetype(caminho,tam)
    return ImageFont.load_default()

if __name__=="__main__":
    os.makedirs(SAIDA,exist_ok=True)
    paineis=[
        ("TECELAO conjurador frente","idle",0.5,"tecelao","mao_tecelao",0,10,(0,1.02,0),None),
        ("PONTEIRO esgrimista frente","ponteiro_idle",0.5,"ponteiro","mao_ponteiro",0,10,(0,1.02,0),None),
        ("PONTEIRO esgrimista 60 graus","ponteiro_idle",0.5,"ponteiro","mao_ponteiro",60,14,(0,1.02,0),None),
        ("PONTEIRO esgrimista lado","ponteiro_idle",0.5,"ponteiro","mao_ponteiro",90,12,(0,1.0,0),None),
        ("TECELAO lado andando","walk",0.38,"tecelao","mao_tecelao",90,12,(0,1.0,0),None),
        ("ROSTO E CABELO","idle",0.5,"tecelao","mao_tecelao",18,6,(0,1.50,0),1050),
        ("MAOS TECELAO abertas","idle",0.5,"tecelao","mao_tecelao",0,18,(0,0.92,0.18),760),
        ("GRIP PONTEIRO espada","ponteiro_idle",0.5,"ponteiro","mao_ponteiro",35,14,(0,1.28,0.30),680),
        ("PONTEIRO estocada ataque","ponteiro_attack",0.34,"ponteiro","mao_ponteiro_basico",82,12,(0,1.05,0),None),
        ("TECELAO ult frente","ult",0.5,"tecelao","mao_tecelao_ult",0,12,(0,1.08,0),None),
    ]
    larg,alt=420,560
    folha=Image.new('RGB',(larg*5,alt*2+64),(16,14,28))
    dr=ImageDraw.Draw(folha)
    dr.text((18,14),"AION POLIDO, cabelo em mechas, pintura, mao por forma, espada rotacionada",
            font=fonte(25),fill=(255,220,150))
    for i,(rotulo,clipe,tempo,forma,pose,giro,inc,alvo,esc) in enumerate(paineis):
        img=render(triangulos(clipe,tempo,forma,pose),larg,alt-34,giro,inc,alvo,esc,detalhe=15 if esc else 24)
        x=(i%5)*larg; y=64+(i//5)*alt
        folha.paste(img,(x,y+34))
        dr.text((x+12,y+6),rotulo,font=fonte(19),fill=(255,220,150))
    caminho=os.path.join(SAIDA,"print-aion-polido.png")
    folha.save(caminho); print("PRINT",caminho,folha.size)
    # mapa UV ampliado ao lado do modelo pintado, ilhas nomeadas
    if tex is not None:
        mapa=Image.fromarray((tex*255).astype('uint8')).resize((1024,1024),Image.NEAREST)
        dm=ImageDraw.Draw(mapa,'RGBA')
        rotulos=[["ROSTO","CABELO","MECHA BRANCA","BARBA"],
                 ["CASACO","MARFIM","DOURADO","LUVAS E BOTAS"],
                 ["PELE","CALCA","RELOGIO","GEMA"],
                 ["GOLA E SOMBRA","OLHO","AREIA","COURO ESCURO"]]
        for ty in range(4):
            for tx in range(4):
                dm.rectangle([tx*256,ty*256,tx*256+255,ty*256+255],outline=(255,255,255,90),width=2)
                dm.rectangle([tx*256+6,ty*256+6,tx*256+150,ty*256+34],fill=(10,8,20,170))
                dm.text((tx*256+12,ty*256+11),rotulos[ty][tx],font=fonte(17),fill=(255,230,160))
        # malha UV de verdade por cima da pintura
        for no in j['nodes']:
            if 'mesh' not in no: continue
            for prim in j['meshes'][no['mesh']]['primitives']:
                at=prim['attributes']
                if 'TEXCOORD_0' not in at: continue
                uv=acc(at['TEXCOORD_0'])
                idx=acc(prim['indices'])[:,0].astype(int) if 'indices' in prim else np.arange(len(uv))
                for k in range(0,len(idx)-2,3):
                    pts=[(float(uv[idx[k+m],0]%1)*1024,float(uv[idx[k+m],1]%1)*1024) for m in range(3)]
                    if max(abs(pts[0][0]-pts[1][0]),abs(pts[1][0]-pts[2][0]))>300: continue
                    dm.line(pts+[pts[0]],fill=(255,255,255,42),width=1)
        modelo=render(triangulos('ponteiro_idle',0.5,'ponteiro','mao_ponteiro'),
                      620,1024,60,14,(0,1.02,0),330,detalhe=18)
        folha_uv=Image.new('RGB',(1644,1088),(16,14,28))
        du=ImageDraw.Draw(folha_uv)
        du.text((18,14),"MAPA UV PINTADO, ilhas editaveis em pintura_aion.png",
                font=fonte(25),fill=(255,220,150))
        folha_uv.paste(mapa,(0,64)); folha_uv.paste(modelo,(1024,64))
        caminho=os.path.join(SAIDA,"print-mapa-uv-aion.png")
        folha_uv.save(caminho); print("MAPA UV",caminho,folha_uv.size)
    # GIF girando e trocando de forma na frente
    quadros=[]
    for i in range(32):
        f=i/32
        giro=math.sin(f*2*math.pi)*150
        forma='tecelao' if f<0.5 else 'ponteiro'
        pose='mao_tecelao' if f<0.5 else 'mao_ponteiro'
        clipe='idle' if f<0.5 else 'ponteiro_idle'
        img=render(triangulos(clipe,0.5,forma,pose),520,620,giro,13,(0,1.03,0))
        dr=ImageDraw.Draw(img)
        dr.text((16,14),"TECELAO" if forma=='tecelao' else "PONTEIRO",
                font=fonte(26),fill=(255,220,150))
        quadros.append(img)
    caminho=os.path.join(SAIDA,"gif-aion-polido.gif")
    quadros[0].save(caminho,save_all=True,append_images=quadros[1:],
                    duration=90,loop=0)
    print("GIF",caminho,len(quadros))
