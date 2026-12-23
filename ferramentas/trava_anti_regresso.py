#!/usr/bin/env python3
import json,pathlib,sys
P=pathlib.Path; erros=[]
def ok(c,m):
    print(("OK " if c else "FALHA ")+m)
    if not c: erros.append(m)
d=json.loads(P("data/projeteis.json").read_text()); larg=d["visual"]["larguras_px"]
ok(len(larg)>=7,"classes de projeteis presentes: %d"%len(larg))
ok(d["paleta_modular"]["lyra_arc"]["forma"]=="flecha","Lyra flecha aprovada")
ly=d["paleta_modular"]["lyra_arc"]; cor=ly["aliado"]["cor"]
r,g,b=(int(cor[i:i+2],16) for i in (1,3,5)); ok(g>r and g>b,"Lyra verde folha "+cor)
ok(ly["aliado"]!=ly["inimigo"],"Lyra aliado/inimigo distintos sem mancha")
ok(d.get("aprovados_drive")==["lyra_basico","lyra_q","boreas_basico","boreas_q"],"aprovados Drive sem duvidosos/duplicados")
m=json.loads(P("data/modos_menu.json").read_text())
ok(m["fora_da_sala_personalizada"]==["ffa"],"menu fora da sala so Ascensao")
hub=" ".join(p.read_text() for p in [P("interface/ui_hub.gd"),*P("interface/hub").glob("*.gd"),P("data/hub_textos.json")]); sel=P("interface/ui_select.gd").read_text()
ok(chr(34)+"1 x 1"+chr(34) not in hub and chr(34)+"3 x 3"+chr(34) not in hub,"sem botoes 1x1/3x3 no hub")
ok(chr(34)+"1 X 1"+chr(34) not in sel,"sem botoes 1x1/3x3 na selecao")
ok("ASCENS" in m["rotulos"]["ffa"].upper() and "\"ffa\"" in P("interface/hub/aba_jogar.gd").read_text(),"botao Ascensao presente")
v=P("data/versao.json").read_text(); ok("0.1.45" in v,"versao 0.1.45")
todo=" ".join(p.read_text(errors="ignore").lower() for p in P(".").rglob("*.gd") if ".git" not in str(p))
for termo in ["meteoro","buff","espectador"]: ok(termo in todo,"no aprovado presente: "+termo)
jb=P("arena3d/jogo_base.gd").read_text()
ok("bau_3d.gd" in jb and "add_child(bau3d)" in jb and "bau3d.atualizar(sim, get_process_delta_time())" in jb,"bau 3d religado na cena real da partida")
ok(P("data/bau_3d.json").exists(),"dados modulares do bau")
ok("SELO_ARCANO.new()" in jb and "selo_arcano.atualizar(sim, _mundo)" in jb,"selo arcano do Aion ligado na cena real da partida")
ok("altura_placa" in P("data/nome_jogador.json").read_text(),"placa modular em nome_jogador.json")
ok("altura_placa_de" in P("arena3d/heroi_visual_3d.gd").read_text(),"altura_placa_de no visual 3d")
ok("teste_altura_placa" in P("ferramentas/testar.gd").read_text(),"teste da placa na suite")
logo=P("assets/logo/logo.png").stat().st_size
ok(P("assets/logo/arena-of-ascendants-logo-albion-v2.svg").exists() and P("assets/logo/marca.png").stat().st_size==logo and P("launcher/app/arte/logo.png").stat().st_size==logo and P("assets/interface/login/logo.png").stat().st_size==logo,"logo Albion v2 nas 4 copias, fonte SVG presente")
print("TUDO OK" if not erros else "FALHAS: "+str(erros))
sys.exit(1 if erros else 0)
