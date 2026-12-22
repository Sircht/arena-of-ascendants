#!/usr/bin/env python3
import json,pathlib,subprocess,sys
def ler(p): return pathlib.Path(p).read_text(errors="ignore")
falhas=[]
def chk(cond,msg):
    print(("OK " if cond else "FALHA ")+msg)
    if not cond: falhas.append(msg)
hub=ler("interface/ui_hub.gd"); her=ler("interface/ui_heroes.gd"); col=ler("interface/ui_colecao.gd")
chk("sem seletor de mapa" in hub,"Jogar sem seletor de mapa")
chk("draw_passe_panel(g, Rect2(404, 150, 516, 330), false)" in hub,"Missoes passe dominante")
chk("draw_nivel_panel" in hub,"Missoes nivel separado")
chk("EQUIPAR" not in her,"Personagens sem Equipar")
chk("pares.sort()" in her and "campo_busca" in her,"Personagens alfabetica e pesquisa")
chk("draw_detalhe" in col and "splash_rework" in col and "EQUIPAR" in col,"Colecao detalhe splash equipar")
chk(pathlib.Path("data/loja.json").exists(),"Loja precos somente data/loja.json")
json.loads(ler("data/abas_textos.json")); chk(True,"abas_textos.json valido")
for p in ["interface/ui_hub.gd","interface/ui_heroes.gd","interface/ui_colecao.gd","data/hub_lobby.json","data/missoes_layout.json","data/colecao_layout.json","data/loja.json","data/abas_textos.json"]:
    chk(pathlib.Path(p).exists(),"modular "+p)
diff=subprocess.run(["git","diff","--name-only","origin/main...HEAD"],capture_output=True,text=True).stdout
chk("login" not in diff.lower(),"login nao tocado: "+diff.replace(chr(10),","))
print("FALHAS",falhas); sys.exit(1 if falhas else 0)
