"""Audita o binário exportado, sem executar o gerador."""
from pathlib import Path
import numpy as np
import json
import struct

arquivo=Path('assets/war/3d/imperial.glb').read_bytes()
fim=20+struct.unpack_from('<I',arquivo,12)[0]
g=json.loads(arquivo[20:fim])
def ler(i):
    a=g['accessors'][i]
    b=g['bufferViews'][a['bufferView']]
    tipo={5123:'<u2',5126:'<f4'}[a['componentType']]
    return np.frombuffer(arquivo,tipo,b['byteLength']//np.dtype(tipo).itemsize,fim+8+b['byteOffset']).reshape(a['count'],-1)

ossos=np.array([g['nodes'][i]['name'] for i in g['skins'][0]['joints']])
pontos=[]
nomes=[]
tri=0
for prim in g['meshes'][0]['primitives']:
    a=prim['attributes']
    pos=ler(a['POSITION'])
    uv=ler(a['TEXCOORD_0'])
    pesos=ler(a['WEIGHTS_0'])
    assert np.allclose(pesos.sum(axis=1),1) and pesos.min()>=0
    assert np.isfinite(pos).all() and uv.min()>=0 and uv.max()<=1
    indices=ler(prim['indices']).reshape(-1,3)
    tri+=len(indices)
    ab,ac=(pos[indices[:,i]]-pos[indices[:,0]] for i in (1,2))
    assert np.all(np.linalg.norm(np.cross(ab,ac),axis=1)>1e-10)
    pontos.extend(pos)
    nomes.extend(ossos[ler(a['JOINTS_0'])[:,0]])
p=np.array(pontos)
n=np.array(nomes)
h=np.ptp(p[n!='Espada',1])
cabeca=np.ptp(p[n=='head',1])
arma=np.ptp(p[n=='Espada',2])
print(tri,'triângulos',len(ossos),'ossos',len(g['animations']),'clipes')
print('Altura %.4f m | cabeça %.4f m (%.2f%%) | espada %.4f m (%.2f%%)'%(h,cabeca,100*cabeca/h,arma,100*arma/h))
assert .33<=cabeca/h<=.35 and abs(arma/h-1.1)<1e-5

# A deformação suave está na capa. As placas de armadura são rígidas.
from scipy.spatial.transform import Rotation
juntas=g['skins'][0]['joints']
pais={filho:i for i,no in enumerate(g['nodes']) for filho in no.get('children',[])}
repouso=ler(g['skins'][0]['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
capa=next(s for s in g['meshes'][0]['primitives'] if g['materials'][s['material']]['name']=='Capa')
a=capa['attributes']
v=ler(a['POSITION'])
faces=ler(capa['indices']).reshape(-1,3)
def lados(x):
    return np.linalg.norm(x[faces]-x[faces[:,[1,2,0]]],axis=2)
original=lados(v)
homo=np.column_stack([v,np.ones(len(v))])
for anim in g['animations']:
    trilhas={}
    for canal in anim['channels']:
        alvo=canal['target']
        trilhas[alvo['node'],alvo['path']]=ler(anim['samplers'][canal['sampler']]['output'])
    N=len(next(iter(trilhas.values())))
    mundo={0:np.tile(np.eye(4),(N,1,1))}
    for no in juntas:
        local=mundo[0].copy()
        local[:,:3,3]=trilhas.get((no,'translation'),g['nodes'][no]['translation'])
        if (no,'rotation') in trilhas:
            local[:,:3,:3]=Rotation.from_quat(trilhas[no,'rotation']).as_matrix()
        mundo[no]=mundo[pais[no]]@local
    minimo,maximo=1,1
    for i in range(N):
        pos=np.zeros_like(homo)
        for nome in ('Manto','Barra'):
            k=list(ossos).index(nome)
            w=(ler(a['WEIGHTS_0'])*(ler(a['JOINTS_0'])==k)).sum(axis=1)
            pos+=w[:,None]*(homo@(mundo[juntas[k]][i]@repouso[k]).T)
        razao=lados(pos[:,:3])/original
        minimo=min(minimo,razao.min())
        maximo=max(maximo,razao.max())
    print('%s — %d poses, razão de comprimentos da capa %.3f a %.3f'%(anim['name'],N,minimo,maximo))
    assert .8<minimo and maximo<1.2
