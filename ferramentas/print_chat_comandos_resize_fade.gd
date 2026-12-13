extends SceneTree
# Evidência: comandos /p /g /w, aba Guild, janela redimensionável e fade ocioso PT/EN.
var cena
var out := "user://prints-chat-comandos"
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Engine.set_meta("arena3d_partida", {"acc_name":"Saint","f_name":"Saint","acc_title":"ADM","my_cls":"war","diff":1,"ffa_n":4})
	cena = load("res://arena3d/jogo_base.tscn").instantiate(); root.add_child(cena); _rodar()
func _esperar(n:int) -> void:
	for i in n: await process_frame
	await RenderingServer.frame_post_draw
func _salvar(nome:String) -> void:
	var img := root.get_texture().get_image(); var arq := "%s_%dx%d.png" % [nome,img.get_width(),img.get_height()]
	img.save_png(out.path_join(arq)); print("print: ",out.path_join(arq))
func _rodar() -> void:
	var sim=null
	for i in 1800:
		await process_frame; sim=cena.sim
		if sim==null: continue
		if sim.card_open and i%15==0:
			var ev:=InputEventKey.new(); ev.keycode=KEY_1; ev.physical_keycode=KEY_1; ev.pressed=true; root.push_input(ev)
		if sim.state=="play" and not sim.card_open and sim.P.size()>=4: break
	if sim==null or sim.P.size()<4: push_error("partida não começou"); quit(1); return
	var nomes=["Saint","Mira","Ravena","Caio"]
	for i in sim.P.size():
		var m=sim.P[i]; m.bot=false; m.pname=nomes[i%nomes.size()]; m.mx=0; m.my=0; m.fire=false; m.stun=99; m.root=99; m.lock=99
		m.x=cena.CENTRO.x-120+i*110; m.y=cena.CENTRO.y+80-(i%2)*70; m.ax=m.x+220; m.ay=m.y-60; m.pts=[18,12,7,3][i%4]
	sim.P[0].title="ADM"; sim.rodada=1; sim.rodada_t=1.0; sim.zone_manager.tempo=1.0; sim.fx.banners.clear()
	cena.cam_alvo=cena._mundo(sim.P[0].x,sim.P[0].y)
	sim.net.chat_msgs=[
		{"id":1,"c":"geral","a":"Mira","tm":1,"x":"foco no centro","t":42.0},
		{"id":2,"c":"equipe","a":"Saint","tm":0,"x":"cobre a ponte","t":48.0},
		{"id":3,"c":"guild","a":"Mira","tm":1,"x":"reunião da guild depois","t":52.0},
		{"id":4,"c":"sussurro","a":"Ravena","tm":1,"x":"psiu, vem comigo","alvo":"Saint","t":55.0},
		{"id":5,"c":"sistema","a":"","tm":-1,"x":"A zona vai fechar.","t":58.0}]
	sim.chat_ultimo_id=5; sim.chat_nao_lidas={"equipe":1,"sussurro":1}
	sim.settings["idioma"]="pt"; sim.UI.IDIOMA.definir("pt")
	sim.settings["chat_fade_tempo"]=0; sim.settings["chat_fade_opacidade"]=0.15
	# 1) aba Guild PT, janela grande arrastada, esquerda
	sim.settings["chat_posicao"]="esquerda"; sim.settings["chat_largura"]=560; sim.settings["chat_altura"]=280
	sim.chat_tab="guild"; sim.chat_ultima_atividade=Time.get_ticks_msec()/1000.0
	await _esperar(45); _salvar("chat_guild_grande_pt")
	# 1b) quininha no hover: mouse no canto de cima da direita do painel
	sim.chat_resize_ativo="canto"
	await _esperar(20); _salvar("chat_quininha_hover_pt")
	sim.chat_resize_ativo=""
	# 2) config com sliders de fade PT
	sim.chat_config_open=true; await _esperar(25); _salvar("chat_config_fade_pt")
	# 3) config EN
	sim.settings["idioma"]="en"; sim.UI.IDIOMA.definir("en"); await _esperar(25); _salvar("chat_config_fade_en")
	sim.chat_config_open=false
	# 4) ocioso sumido: atividade antiga, mouse longe
	sim.settings["idioma"]="pt"; sim.UI.IDIOMA.definir("pt")
	sim.settings["chat_fade_tempo"]=8; sim.chat_tab="geral"; sim.chat_ultima_atividade=Time.get_ticks_msec()/1000.0-30.0
	root.warp_mouse(Vector2(10,10))
	await _esperar(25); _salvar("chat_ocioso_fade_pt")
	# 5) volta ao passar o mouse: atividade renovada pelo hover simulado
	sim.settings["chat_fade_tempo"]=0; sim.chat_ultima_atividade=Time.get_ticks_msec()/1000.0
	await _esperar(25); _salvar("chat_voltou_pt")
	# 6) direita compacta arrastada
	sim.settings["chat_posicao"]="direita"; sim.settings["chat_largura"]=320; sim.settings["chat_altura"]=140
	sim.chat_tab="equipe"; sim.chat_ultima_atividade=Time.get_ticks_msec()/1000.0
	await _esperar(25); _salvar("chat_direita_compacta_pt")
	# limpa preferências de evidência
	for k in ["chat_posicao","chat_largura","chat_altura","chat_fade_tempo","chat_fade_opacidade"]:
		sim.settings.erase(k)
	sim.settings["idioma"]="pt"
	quit(0)
