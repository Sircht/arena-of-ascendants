#!/usr/bin/env python3
"""Reconstroi a identidade da Lyra sobre o rig/clipes existentes.
Uso no Blender: blender -b --python gerar_lyra_identidade.py -- base.glb saida.glb pintura_lyra.png
Referencia oficial: cabelo verde menta longo ondulado, flores brancas e folhas
douradas com fita, olhos verdes, orelhas pontudas, ombreiras de penas brancas,
corpete branco com verde e ouro, gemas verdes em losango, saia de petalas
brancas e verdes, aljava no quadril, arco marrom e dourado com gemas e folhas.
Geometria so para silhueta e volume. Detalhe vem da pintura_lyra.png 2048,
editavel por arquivo, com ilhas por material/peca.
"""
import bpy, math, os, random, sys
from mathutils import Vector

argv = sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
BASE = argv[0] if len(argv) > 0 else 'assets/arc/3d/lyra.glb'
OUT = argv[1] if len(argv) > 1 else 'assets/arc/3d/lyra.glb'
TEX = argv[2] if len(argv) > 2 else 'assets/arc/3d/pintura_lyra.png'

# ---------- pintura handpainted 2048, ilhas por material ----------
REGIOES = {  # nome: (u0, v0, u1, v1, cor base, cor sombra, cor luz)
 'cabelo':   (0.02, 0.55, 0.34, 0.98, (0.42,0.66,0.48), (0.20,0.42,0.30), (0.68,0.84,0.66)),
 'cabelo2':  (0.36, 0.55, 0.52, 0.98, (0.34,0.58,0.42), (0.16,0.36,0.26), (0.58,0.76,0.58)),
 'pele':     (0.54, 0.78, 0.70, 0.98, (0.98,0.76,0.62), (0.88,0.58,0.44), (1.00,0.86,0.72)),
 'branco':   (0.72, 0.55, 0.98, 0.98, (0.96,0.94,0.88), (0.78,0.76,0.68), (1.00,1.00,0.96)),
 'verde':    (0.02, 0.20, 0.34, 0.53, (0.30,0.52,0.30), (0.14,0.32,0.18), (0.48,0.68,0.42)),
 'verde2':   (0.36, 0.20, 0.52, 0.53, (0.55,0.72,0.42), (0.34,0.52,0.28), (0.74,0.86,0.56)),
 'ouro':     (0.54, 0.20, 0.72, 0.53, (0.92,0.70,0.32), (0.66,0.44,0.14), (1.00,0.86,0.52)),
 'couro':    (0.74, 0.20, 0.98, 0.53, (0.42,0.28,0.18), (0.24,0.14,0.08), (0.58,0.42,0.28)),
 'flor':     (0.54, 0.02, 0.72, 0.18, (1.00,0.98,0.94), (0.86,0.82,0.74), (1.00,1.00,1.00)),
 'gema':     (0.74, 0.02, 0.86, 0.18, (0.16,0.82,0.34), (0.04,0.48,0.18), (0.62,1.00,0.68)),
 'olho':     (0.88, 0.02, 0.98, 0.18, (0.30,0.90,0.28), (0.06,0.42,0.10), (0.78,1.00,0.70)),
}

def pintar_textura(path):
    S = 2048
    img = bpy.data.images.new('pintura_lyra', S, S, alpha=False)
    px = [0.08,0.10,0.08,1.0]*(S*S)
    rnd = random.Random(16)
    def setp(x,y,c):
        if 0 <= x < S and 0 <= y < S:
            i=(y*S+x)*4; px[i:i+4]=[c[0],c[1],c[2],1.0]
    def pincelada(x0,y0,x1,y1,larg,c,alpha=0.55):
        passos=max(2,int(math.hypot(x1-x0,y1-y0)))
        for s in range(passos+1):
            t=s/passos; cx=x0+(x1-x0)*t; cy=y0+(y1-y0)*t
            r=larg*(0.7+0.5*math.sin(t*math.pi))
            for dy in range(-int(r)-1,int(r)+2):
                for dx in range(-int(r)-1,int(r)+2):
                    d=math.hypot(dx,dy)
                    if d<r:
                        x,y=int(cx+dx),int(cy+dy)
                        if 0<=x<S and 0<=y<S:
                            i=(y*S+x)*4; a=alpha*(1-d/r)
                            for k in range(3): px[i+k]=px[i+k]*(1-a)+c[k]*a
    for nome,(u0,v0,u1,v1,base,sombra,luz) in REGIOES.items():
        x0,y0,x1,y1=int(u0*S),int(v0*S),int(u1*S),int(v1*S)
        for y in range(y0,y1):
            t=(y-y0)/max(1,y1-y0)
            c=tuple(sombra[k]+(base[k]-sombra[k])*min(1,t*1.6) for k in range(3))
            for x in range(x0,x1): setp(x,y,c)
        # pinceladas curvas: mechas no cabelo, veios nas petalas, costura no corpete
        for n in range(90):
            x=rnd.uniform(x0+14,x1-14); y=rnd.uniform(y0+10,y1-60)
            comp=rnd.uniform(50,190); curva=rnd.uniform(-46,46)
            cor=luz if n%3 else sombra
            pincelada(x,y,x+curva,y+comp,rnd.uniform(2,4.5),cor,0.20)
        for n in range(26):  # brilho curto
            x=rnd.uniform(x0+16,x1-16); y=rnd.uniform(y0+16,y1-90)
            pincelada(x,y,x+rnd.uniform(-18,18),y+rnd.uniform(34,86),1.8,luz,0.32)
        # borda pintada da ilha, margem legivel para editar por cima
        for x in range(x0,x1):
            for d in range(5): setp(x,y0+d,sombra); setp(x,y1-1-d,sombra)
        for y in range(y0,y1):
            for d in range(5): setp(x0+d,y,sombra); setp(x1-1-d,y,sombra)
    img.pixels[:]=px
    img.filepath_raw=os.path.abspath(path); img.file_format='PNG'; img.save()
    return img

# ---------- cena / rig ----------
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.abspath(BASE))
arm = next(o for o in bpy.context.scene.objects if o.type=='ARMATURE')
# apaga o boneco errado inteiro, mantem flecha e corda nas posicoes do rig
for o in list(bpy.context.scene.objects):
    if o.type=='MESH' and o.name not in ('Lyra_arrow','Lyra_string'):
        bpy.data.objects.remove(o, do_unlink=True)

img = pintar_textura(TEX)
MATS={}
NOMES_MATERIAIS = {
    'cabelo': 'Lyra cabelo',
    'cabelo2': 'Lyra cabelo sombra',
    'pele': 'Lyra pele',
    'branco': 'Lyra branco',
    'verde': 'Lyra verde',
    'verde2': 'Lyra verde claro',
    'ouro': 'Lyra ouro',
    'couro': 'Lyra couro',
    'flor': 'Lyra flor',
    'gema': 'Lyra gema',
    'olho': 'Lyra olho',
}
def mat(nome):
    if nome in MATS: return MATS[nome]
    nome_material = NOMES_MATERIAIS[nome]
    # O GLB base importado ja traz materiais com estes nomes. Sem afastar o
    # antigo, o Blender cria "Lyra cabelo.001" e a trava de identidade nao
    # acha o nome exato. Material importado sem uso sai, com uso e renomeado.
    antigo = bpy.data.materials.get(nome_material)
    if antigo is not None:
        if antigo.users == 0:
            bpy.data.materials.remove(antigo)
        else:
            antigo.name = nome_material + ' importado'
    m=bpy.data.materials.new(nome_material); m.use_nodes=True
    bsdf=m.node_tree.nodes['Principled BSDF']
    tex=m.node_tree.nodes.new('ShaderNodeTexImage'); tex.image=img
    m.node_tree.links.new(tex.outputs['Color'], bsdf.inputs['Base Color'])
    bsdf.inputs['Roughness'].default_value=0.55 if nome in ('ouro','gema','olho') else 0.78
    if nome=='ouro': bsdf.inputs['Metallic'].default_value=0.55
    MATS[nome]=m; return m

def finalizar(o, nome, material, osso):
    o.name=nome
    if o.data.materials: o.data.materials[0]=mat(material)
    else: o.data.materials.append(mat(material))
    vg=o.vertex_groups.new(name=osso)
    vg.add(list(range(len(o.data.vertices))),1.0,'REPLACE')
    mod=o.modifiers.new('Armature','ARMATURE'); mod.object=arm
    o.parent=arm
    # UV na ilha organica do material, planar pela caixa da peca
    u0,v0,u1,v1=REGIOES[material][:4]
    me=o.data
    if not me.uv_layers: me.uv_layers.new(name='UVMap')
    uv=me.uv_layers.active.data
    coords=[v.co for v in me.vertices]
    xs=[c.x for c in coords]; ys=[c.y for c in coords]; zs=[c.z for c in coords]
    # eixo de maior extensao vira V, segundo maior vira U
    ext=sorted([(max(xs)-min(xs),0),(max(ys)-min(ys),1),(max(zs)-min(zs),2)],reverse=True)
    au,av=ext[1][1],ext[0][1]
    lo=[min(xs),min(ys),min(zs)]; hi=[max(xs),max(ys),max(zs)]
    for loop in me.loops:
        c=me.vertices[loop.vertex_index].co
        fu=(c[au]-lo[au])/max(1e-6,hi[au]-lo[au]); fv=(c[av]-lo[av])/max(1e-6,hi[av]-lo[av])
        # recorte organico: aperta as bordas em curva, sem grade quadrada
        fu=0.08+0.84*fu; fv=0.05+0.90*fv
        uv[loop.index].uv=(u0+(u1-u0)*fu, v0+(v1-v0)*fv)
    for p in me.polygons: p.use_smooth=True
    return o

def elipsoide(nome,material,osso,centro,raios,rot=(0,0,0)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=14,ring_count=10,location=centro,rotation=rot)
    o=bpy.context.object; o.scale=raios; bpy.ops.object.transform_apply(scale=True)
    return finalizar(o,nome,material,osso)

def segmento(nome,material,osso,a,b,r1,r2=None,achatado=1.0):
    a,b=Vector(a),Vector(b); d=b-a; comp=d.length
    bpy.ops.mesh.primitive_cone_add(vertices=10,radius1=r1,radius2=r1 if r2 is None else r2,depth=comp,location=(a+b)/2)
    o=bpy.context.object
    o.rotation_mode='QUATERNION'; o.rotation_quaternion=Vector((0,0,1)).rotation_difference(d.normalized())
    o.scale=(1,achatado,1); bpy.ops.object.transform_apply(scale=True)
    return finalizar(o,nome,material,osso)

def petala(nome,material,osso,base,ponta,largura,espessura=0.018):
    # cone achatado apontando da base para a ponta, leitura de pena/petala/folha
    return segmento(nome,material,osso,base,ponta,largura,0.004,achatado=max(0.12,espessura/max(largura,1e-4)))

def caixa(nome,material,osso,centro,tamanho,rot=(0,0,0)):
    bpy.ops.mesh.primitive_cube_add(location=centro,rotation=rot)
    o=bpy.context.object; o.dimensions=tamanho; bpy.ops.object.transform_apply(scale=True)
    bev=o.modifiers.new('suave','BEVEL'); bev.width=min(tamanho)*0.28; bev.segments=2
    bpy.context.view_layer.objects.active=o; bpy.ops.object.modifier_apply(modifier=bev.name)
    return finalizar(o,nome,material,osso)

def anel(nome,material,osso,centro,raio,tubo,rot=(0,0,0),escala=(1,1,1)):
    bpy.ops.mesh.primitive_torus_add(major_radius=raio,minor_radius=tubo,major_segments=18,minor_segments=6,location=centro,rotation=rot)
    o=bpy.context.object; o.scale=escala; bpy.ops.object.transform_apply(scale=True)
    return finalizar(o,nome,material,osso)

def losango(nome,material,osso,centro,tam):
    bpy.ops.mesh.primitive_cone_add(vertices=4,radius1=tam,radius2=0,depth=tam*1.5,location=centro,rotation=(math.pi/2,0,math.pi/4))
    o=bpy.context.object; return finalizar(o,nome,material,osso)

# frente do boneco e -Y, costas +Y
# ---------- cabeca, rosto, orelhas ----------
elipsoide('Lyra_cabeca','pele','head',(0,0,1.475),(0.155,0.135,0.175))
segmento('Lyra_queixo','pele','head',(0,-0.055,1.40),(0,-0.045,1.295),0.085,0.028)
for s,sgn in (('L',-1),('R',1)):
    petala(f'Lyra_orelha_{s}','pele','head',(sgn*0.13,0.01,1.50),(sgn*0.30,0.035,1.57),0.045,0.02)
    elipsoide(f'Lyra_olho_branco_{s}','flor','head',(sgn*0.062,-0.124,1.495),(0.032,0.010,0.040))
    elipsoide(f'Lyra_olho_verde_{s}','olho','head',(sgn*0.062,-0.132,1.492),(0.020,0.007,0.029))
    elipsoide(f'Lyra_pupila_{s}','verde','head',(sgn*0.062,-0.138,1.492),(0.008,0.005,0.015))
    caixa(f'Lyra_sobrancelha_{s}','verde','head',(sgn*0.065,-0.137,1.558),(0.085,0.014,0.016),(0,0,sgn*-0.16))
    elipsoide(f'Lyra_bochecha_{s}','pele','head',(sgn*0.098,-0.100,1.420),(0.030,0.012,0.022))
segmento('Lyra_nariz','pele','head',(0,-0.132,1.465),(0,-0.148,1.435),0.014,0.008)
caixa('Lyra_boca','couro','head',(0,-0.122,1.392),(0.045,0.010,0.010))

# ---------- cabelo verde menta longo ondulado, mechas com volume ----------
elipsoide('Lyra_cabelo_topo','cabelo','head',(0,0.035,1.545),(0.185,0.165,0.175))
elipsoide('Lyra_cabelo_topo_luz','cabelo2','head',(-0.055,0.005,1.615),(0.135,0.125,0.105))
for i,x in enumerate((-0.13,-0.065,0.0,0.065,0.13)):  # franja em mechas
    petala(f'Lyra_franja_{i}','cabelo' if i%2 else 'cabelo2','head',
           (x,-0.120,1.650),(x*1.30,-0.148,1.565-0.018*abs(i-2)),0.042,0.022)
for s,sgn in (('L',-1),('R',1)):
    # mecha lateral longa ondulada ate a cintura, tres elos
    pts=[(sgn*0.165,-0.02,1.58),(sgn*0.235,0.03,1.30),(sgn*0.205,0.075,1.02),(sgn*0.265,0.10,0.74)]
    ossos=['head','chest','spine']
    for i in range(3):
        segmento(f'Lyra_mecha_lateral_{s}_{i}','cabelo' if i%2==0 else 'cabelo2',ossos[i],
                 pts[i],pts[i+1],0.082-0.014*i,0.064-0.014*i,achatado=0.62)
    petala(f'Lyra_mecha_ponta_{s}','cabelo2','spine',pts[3],(sgn*0.225,0.11,0.55),0.045,0.024)
    # massa das costas presa aos ossos da capa, acompanha o andar
    segmento(f'Lyra_cabelo_costas_{s}_1','cabelo',f'cape{s}_1',
             (sgn*0.10,0.13,1.56),(sgn*0.17,0.20,1.06),0.105,0.085,achatado=0.55)
    segmento(f'Lyra_cabelo_costas_{s}_2','cabelo2',f'cape{s}_2',
             (sgn*0.17,0.20,1.06),(sgn*0.23,0.24,0.58),0.085,0.040,achatado=0.55)
segmento('Lyra_cabelo_costas_C_1','cabelo2','capeC_1',(0,0.14,1.58),(0,0.22,1.04),0.125,0.10,achatado=0.5)
segmento('Lyra_cabelo_costas_C_2','cabelo','capeC_2',(0,0.22,1.04),(0.03,0.26,0.50),0.10,0.038,achatado=0.5)

# flor branca, folhas douradas e fita, lado direito da tela na referencia
for i,(dx,dz,ang) in enumerate(((-0.02,0.10,0.5),(0.035,0.085,-0.4),(-0.055,0.055,1.0),(0.06,0.03,-1.0))):
    petala(f'Lyra_folha_dourada_{i}','ouro','head',(-0.145,-0.075,1.62),
           (-0.145+dx*2.2,-0.085,1.62+dz*1.7),0.034,0.012)
for f,(cx,cz,r) in enumerate(((-0.165,1.645,0.045),(-0.105,1.615,0.034))):
    for p in range(5):
        a=p/5*math.tau+0.4
        elipsoide(f'Lyra_flor_{f}_petala_{p}','flor','head',
                  (cx+math.cos(a)*r*0.72,-0.128,cz+math.sin(a)*r*0.72),(r*0.62,0.014,r*0.62))
    elipsoide(f'Lyra_flor_{f}_centro','ouro','head',(cx,-0.140,cz),(0.016,0.012,0.016))
segmento('Lyra_fita_dourada_1','ouro','head',(-0.17,-0.01,1.60),(-0.30,0.06,1.34),0.038,0.030,achatado=0.35)
segmento('Lyra_fita_dourada_2','ouro','chest',(-0.30,0.06,1.34),(-0.26,0.10,1.08),0.030,0.012,achatado=0.35)

# ---------- tronco: corpete branco, verde, ouro, gemas ----------
anel('Lyra_gargantilha','ouro','chest',(0,0,1.345),0.082,0.016,escala=(1,0.82,1))
losango('Lyra_gema_gargantilha','gema','chest',(0,-0.085,1.325),0.030)
elipsoide('Lyra_busto_L','verde','chest',(-0.072,-0.055,1.245),(0.088,0.085,0.085))
elipsoide('Lyra_busto_R','verde','chest',(0.072,-0.055,1.245),(0.088,0.085,0.085))
segmento('Lyra_busto_base','verde','chest',(0,0,1.28),(0,0,1.19),0.155,0.145,achatado=0.78)
segmento('Lyra_corpete','branco','spine',(0,0,1.20),(0,0,0.96),0.150,0.128,achatado=0.78)
anel('Lyra_corpete_ouro_cima','ouro','chest',(0,0,1.205),0.148,0.014,escala=(1,0.78,1))
anel('Lyra_corpete_ouro_baixo','ouro','spine',(0,0,0.985),0.132,0.013,escala=(1,0.78,1))
for i,z in enumerate((1.15,1.08,1.01)):
    elipsoide(f'Lyra_botao_ouro_{i}','ouro','spine',(0.045,-0.112,z),(0.013,0.010,0.013))
losango('Lyra_gema_peito','gema','chest',(0,-0.150,1.225),0.040)
segmento('Lyra_cinto','couro','hips',(0,0,0.985),(0,0,0.905),0.155,0.165,achatado=0.80)
losango('Lyra_gema_cinto','gema','hips',(0,-0.148,0.945),0.052)
anel('Lyra_fivela_ouro','ouro','hips',(0,-0.140,0.945),0.055,0.012,rot=(math.pi/2,0,0),escala=(1,1,1))

# ombreiras de penas brancas em leque
for s,sgn in (('L',-1),('R',1)):
    for i in range(5):
        a=-0.55+i*0.27
        base=(sgn*0.150,-0.035,1.345)
        ponta=(sgn*(0.42+0.04*math.cos(a)),-0.055+0.095*math.sin(a),1.34-0.12*i/4)
        petala(f'Lyra_ombreira_pena_{s}_{i}','branco' if i%2==0 else 'verde2',f'upper_arm.{s}',base,ponta,0.066,0.024)
    elipsoide(f'Lyra_ombreira_base_{s}','branco',f'upper_arm.{s}',(sgn*0.175,-0.02,1.335),(0.075,0.070,0.045))

# ---------- bracos, braceletes, maos ----------
for s,sgn in (('L',-1),('R',1)):
    segmento(f'Lyra_braco_{s}','pele',f'upper_arm.{s}',(sgn*0.17,0,1.29),(sgn*0.41,0,1.29),0.058,0.050)
    segmento(f'Lyra_antebraco_{s}','pele',f'forearm.{s}',(sgn*0.42,0,1.29),(sgn*0.64,0,1.29),0.048,0.040)
    segmento(f'Lyra_bracelete_{s}','verde',f'forearm.{s}',(sgn*0.47,0,1.29),(sgn*0.60,0,1.29),0.066,0.060)
    anel(f'Lyra_bracelete_ouro_{s}','ouro',f'forearm.{s}',(sgn*0.60,0,1.29),0.062,0.012,rot=(0,math.pi/2,0))
    losango(f'Lyra_gema_bracelete_{s}','gema',f'forearm.{s}',(sgn*0.53,-0.062,1.29),0.030)
    elipsoide(f'Lyra_mao_{s}','pele',f'hand.{s}',(sgn*0.685,0,1.29),(0.055,0.045,0.050))
    segmento(f'Lyra_luva_{s}','verde',f'hand.{s}',(sgn*0.63,0,1.29),(sgn*0.685,0,1.29),0.052,0.046)

# ---------- saia de petalas, aljava ----------
for i in range(12):
    a=i/12*math.tau
    x,y=math.sin(a)*0.155,-math.cos(a)*0.125
    comp=0.27 if y<0 else 0.44  # frente curta, costas longas como na referencia
    petala(f'Lyra_saia_petala_{i}','branco' if i%2==0 else 'verde2','hips',
           (x,y,0.94),(x*1.85,y*1.9-0.02,0.94-comp),0.082,0.022)
    if i%2==0:
        petala(f'Lyra_saia_petala_verde_{i}','verde','hips',
               (x*0.92,y*0.92,0.90),(x*1.45,y*1.55,0.94-comp*0.72),0.045,0.016)
# aljava no quadril, flechas de pena branca
segmento('Lyra_aljava','couro','hips',(-0.205,-0.055,0.98),(-0.245,-0.035,0.70),0.062,0.052)
anel('Lyra_aljava_borda','ouro','hips',(-0.205,-0.055,0.98),0.064,0.012,rot=(0.18,0.14,0))
petala('Lyra_aljava_folha_ouro','ouro','hips',(-0.245,-0.105,0.72),(-0.225,-0.115,0.90),0.034,0.010)
for i,dx in enumerate((-0.035,0,0.035)):
    segmento(f'Lyra_flecha_aljava_{i}','couro','hips',(-0.205+dx,-0.05,0.96),(-0.19+dx*1.4,-0.045,1.13),0.009,0.009)
    petala(f'Lyra_pena_flecha_{i}','branco','hips',(-0.19+dx*1.4,-0.045,1.06),(-0.185+dx*1.6,-0.045,1.20),0.028,0.008)

# ---------- pernas, grevas, sandalia de salto ----------
for s,sgn in (('L',-1),('R',1)):
    x=sgn*0.085
    segmento(f'Lyra_coxa_{s}','pele',f'thigh.{s}',(x,0,0.88),(x,0,0.52),0.082,0.064)
    segmento(f'Lyra_armadura_coxa_{s}','verde',f'thigh.{s}',(x,-0.018,0.80),(x,-0.012,0.55),0.088,0.070,achatado=0.82)
    anel(f'Lyra_coxa_ouro_{s}','ouro',f'thigh.{s}',(x,0,0.795),0.086,0.012,escala=(1,0.82,1))
    segmento(f'Lyra_canela_{s}','verde',f'shin.{s}',(x,0,0.50),(x,0,0.13),0.066,0.048)
    petala(f'Lyra_greva_branca_{s}','branco',f'shin.{s}',(x,-0.052,0.50),(x,-0.058,0.20),0.050,0.026)
    losango(f'Lyra_greva_losango_{s}','branco',f'shin.{s}',(x,-0.078,0.43),0.042)
    anel(f'Lyra_tornozelo_ouro_{s}','ouro',f'shin.{s}',(x,0,0.16),0.052,0.011,escala=(1,0.85,1))
    caixa(f'Lyra_sandalia_{s}','branco',f'foot.{s}',(x,-0.075,0.055),(0.105,0.24,0.045))
    caixa(f'Lyra_salto_{s}','ouro',f'foot.{s}',(x,0.045,0.035),(0.055,0.055,0.11))
    segmento(f'Lyra_tira_sandalia_{s}','ouro',f'foot.{s}',(x-0.045,-0.16,0.085),(x+0.045,-0.03,0.105),0.014,0.014)
    segmento(f'Lyra_tira_sandalia2_{s}','ouro',f'foot.{s}',(x+0.045,-0.16,0.085),(x-0.045,-0.03,0.105),0.014,0.014)

# ---------- arco marrom e dourado com gemas, folhas e vinha ----------
# mao do arco e a direita do rig, x=+0.68, onde corda e flecha ja vivem
pts=[(0.66,0.0,1.84),(0.78,0.0,1.60),(0.725,0.0,1.38),(0.685,0.0,1.29),
     (0.725,0.0,1.20),(0.78,0.0,0.98),(0.66,0.0,0.74)]
for i in range(len(pts)-1):
    segmento(f'Lyra_arco_{i}','couro','hand.R',pts[i],pts[i+1],0.030,0.026)
for i,z in enumerate((1.72,1.48,1.10,0.86)):
    anel(f'Lyra_arco_ouro_{i}','ouro','hand.R',(0.765,0.0,z),0.042,0.016,rot=(0.25,0,0))
losango('Lyra_gema_arco','gema','hand.R',(0.70,-0.045,1.29),0.052)
anel('Lyra_arco_centro_ouro','ouro','hand.R',(0.69,0.0,1.29),0.070,0.020,rot=(math.pi/2,0,0))
for i,(z,sgn) in enumerate(((1.66,1),(1.56,-1),(1.02,1),(0.92,-1))):
    petala(f'Lyra_folha_arco_{i}','verde2','hand.R',(0.73,0.0,z),(0.73+sgn*0.11,-0.02,z+0.07),0.036,0.012)
    segmento(f'Lyra_vinha_arco_{i}','verde','hand.R',(0.745,0.0,z-0.08),(0.705,0.0,z+0.05),0.010,0.008)

# treino de petalas nas costas, preso aos ossos da capa
for s,sgn in (('L',-1),('R',1)):
    petala(f'Lyra_treino_{s}_1','verde2',f'cape{s}_1',(sgn*0.13,0.16,1.05),(sgn*0.24,0.23,0.62),0.085,0.022)
    petala(f'Lyra_treino_{s}_2','branco',f'cape{s}_2',(sgn*0.20,0.22,0.72),(sgn*0.27,0.27,0.28),0.075,0.020)

grupos={}
for o in list(bpy.context.scene.objects):
    if o.type=='MESH' and o.name.startswith('Lyra_') and o.name not in ('Lyra_arrow','Lyra_string'):
        osso=o.vertex_groups[0].name if o.vertex_groups else 'hips'
        material=o.data.materials[0].name if o.data.materials else 'verde'
        grupos.setdefault((osso,material),[]).append(o)
for (osso,material),objs in grupos.items():
    if len(objs)<2: continue
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active=objs[0]
    bpy.ops.object.join()
    objs[0].name='Lyra_'+osso.replace('.','_')+'_'+material.replace('Lyra ','')
bpy.ops.object.select_all(action='SELECT')
for nome_material in ('Lyra cabelo', 'Lyra flor', 'Lyra branco', 'Lyra gema'):
    assert nome_material in bpy.data.materials, 'material de identidade ausente: ' + nome_material
    assert bpy.data.materials[nome_material].users > 0, 'material de identidade sem uso: ' + nome_material
os.makedirs(os.path.dirname(os.path.abspath(OUT)),exist_ok=True)
bpy.ops.export_scene.gltf(filepath=os.path.abspath(OUT),export_format='GLB',
                          export_animations=True,export_skins=True,export_yup=True)
print('LYRA_IDENTIDADE_OK',OUT,'pecas',len([o for o in bpy.context.scene.objects if o.type=="MESH"]))
