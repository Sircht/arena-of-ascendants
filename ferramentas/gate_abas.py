#!/usr/bin/env python3
# Gate do hub: confere no código as regras de cada aba que não podem voltar atrás.
import json,pathlib,re,subprocess,sys
def ler(p): return pathlib.Path(p).read_text(errors="ignore")
falhas=[]
def chk(cond,msg):
    print(("OK " if cond else "FALHA ")+msg)
    if not cond: falhas.append(msg)
H="interface/hub/"
jog=ler(H+"aba_jogar.gd"); per=ler(H+"aba_personagens.gd"); mis=ler(H+"aba_missoes.gd")
col=ler(H+"aba_colecao.gd"); det=ler(H+"colecao_detalhe.gd"); loj=ler(H+"aba_loja.gd"); cor=ler(H+"painel_correio.gd")
txt=json.loads(ler("data/hub_textos.json")); chk(True,"hub_textos.json valido")
chk(not re.search(r"load_arena|mapa_rect|sel_mapa|MAPAS",jog),"Jogar sem seletor de mapa")
chk("func rodape_rect" in jog and "func painel_rect" in jog,"Jogar com o passe no rodape, fora do painel de jogar")
chk("func passe_rect" in mis and "missoes_rect().end.x" in mis,"Missoes passe dominante")
chk("func nivel_rect" in mis,"Missoes nivel separado")
chk("equipar" not in json.dumps(txt["personagens"]).lower() and "colecao.equipar\"" not in per,"Personagens sem Equipar")
chk(".sort" in per and 'CAMPOS.texto(g, "herois")' in per,"Personagens alfabetica e pesquisa")
chk("func fechar_rect" in det and "PALCO.cena" in det and "colecao.equipar" in det,"Colecao detalhe splash equipar")
chk(pathlib.Path("data/loja.json").exists() and not re.search(r'"preco"\s*:',loj),"Loja precos somente dos dados")
chk('"codigo", TX.t("codigo.titulo"), "presente"' in ler(H+"aba_perfil.gd") and pathlib.Path(H+"aba_codigo.gd").exists(),"Resgatar codigo com subaba propria no Perfil")
chk("Primeira Luz" in ler("data/correio.json") and "Primeira Luz" not in cor,"Correio com a carta nos dados")
for p in ["interface/ui_hub.gd"]+[H+n for n in ["estilo.gd","componentes.gd","dados.gd","textos.gd","cabecalho.gd","aba_jogar.gd","aba_personagens.gd","aba_missoes.gd","aba_colecao.gd","colecao_detalhe.gd","aba_loja.gd","painel_correio.gd"]]+["data/colecao_layout.json","data/loja.json","data/hub_textos.json"]:
    chk(pathlib.Path(p).exists(),"modular "+p)
for p in ["interface/ui_heroes.gd","interface/ui_colecao.gd","interface/ui_correio.gd","interface/ui_amigos_hub.gd"]:
    chk(not pathlib.Path(p).exists(),"tela antiga fora do projeto: "+p)
# cor e letra so no estilo: nenhuma aba escreve cor propria
soltas=[p.name for p in pathlib.Path(H).glob("aba_*.gd") if re.search(r'Color\("[0-9a-fA-F]{6}',p.read_text())]
chk(not soltas,"abas sem cor propria "+str(soltas))
diff=subprocess.run(["git","diff","--name-only","origin/main...HEAD"],capture_output=True,text=True).stdout
chk("login" not in diff.lower(),"login nao tocado: "+diff.replace(chr(10),","))
print("FALHAS",falhas); sys.exit(1 if falhas else 0)
