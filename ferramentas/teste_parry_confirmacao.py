import json, pathlib, sys
R=pathlib.Path('.')
def ler(p): return (R/p).read_text(errors='ignore')
erros=[]
def ok(cond,msg):
    print(('OK  ' if cond else 'FALHA ')+msg)
    if not cond: erros.append(msg)
ogg=R/'assets/sfx/parry_confirmacao.ogg'
ok(ogg.exists() and ogg.stat().st_size>5000,'ogg existe e nao e vazio')
ok((R/'assets/sfx/parry_confirmacao.ogg.import').exists(),'.import existe')
txt=json.dumps(json.loads(ler('data/efeitos_skill/war.json')))
ok('parry_confirmacao' in txt and 'valeron_parry' not in txt,'receita e_parry usa parry_confirmacao')
imp=ler('combate/impacto.gd'); com=ler('combate/combate.gd'); sfx=ler('mundo/sfx.gd')
ok('play("parry_confirmacao"' in imp,'fallback de impacto.parry')
ok(com.count('IMPACTO.parry')==1 and 'res["parry"]' in com,'um unico disparo, no acerto confirmado')
ok('parry_confirmacao' not in com,'combate nao toca direto (via impacto/receita)')
audio=json.loads(ler('data/audio.json')); v=audio.get('variacao_sons',{}).get('parry_confirmacao',{})
ok(0.9<v.get('pitch_min',0)<1<v.get('pitch_max',0)<1.1 and 0<v.get('volume_var_db',9)<=1.0,'variacao discreta pitch/volume')
ok('variacao_sons' in sfx and 'volume_var_db' in sfx,'sfx aplica variacao por dados')
doc=ler('docs/AUDIO.md')
ok('fantasy-game-sword-cut-339824' in doc and 'credito nao obrigatorio' in doc,'proveniencia Pixabay em AUDIO.md')
print('RESULTADO:', 'PASS' if not erros else f'FAIL {erros}')
sys.exit(1 if erros else 0)
