"""Confere que nenhuma pedra se solta do corpo: em todo clipe (menos a morte), cada pedra continua
encravada na vizinha da junta. Rode depois de gerar.py. Imprime só o que ficar com menos de 2 cm encaixado."""
import os
import pickle
import sys
import tempfile
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import animacao
from modelo import OSSOS,J
G,_=pickle.load(open(os.path.join(tempfile.gettempdir(), 'atlas_malha.pkl'), 'rb'))
C=animacao.Corpo(G);cl,med=animacao.todos(C)
dono=G['W'].argmax(1)
por={}
for i,p in enumerate(G['pecas']):
    if p.planos is None or p.mat!='pedra':continue
    v=np.where(G['peca']==i)[0];b=OSSOS[dono[v[0]]];por.setdefault(b,[]).append((p.nome,p.V-J[b],p.planos[0],p.planos[1]-p.planos[0]@J[b]))
par=[('cabeca','torso'),('quadril','torso')]
for l in('dir','esq'):par+=[('ombreira_'+l,'torso'),('ombro_'+l,'ombreira_'+l),('cotovelo_'+l,'ombro_'+l),('punho_'+l,'cotovelo_'+l),('coxa_'+l,'quadril'),('joelho_'+l,'coxa_'+l),('pe_'+l,'joelho_'+l)]
def fundo(a,b,R,T):
    m=9
    for x,y in((a,b),(b,a)):
        for _,V,_,_ in por[x]:
            W=(V[::3]@R[x].T+T[x]-T[y])@R[y]
            for _,_,N,D in por[y]: m=min(m,(W@N.T-D).max(1).min())
    return m
for n,(S,_) in med.items():
    if n=='die':continue
    r={}
    for i in range(0,len(S),2):
        R,T=S[i]
        for a,b in par:
            d=fundo(a,b,R,T)
            if d>r.get(a,(-9,0))[0]:r[a]=(round(float(d),3),i)
    solto={k:v for k,v in r.items() if v[0]>-.02}
    print('%-17s'%n, solto or 'todas encaixadas, a mais rasa com %.0f cm'%(-100*max(v[0] for v in r.values())))
