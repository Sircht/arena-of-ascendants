extends SceneTree
# Evidência HUD topo FFA e chat configurável PT/EN.
var cena
var out := "user://prints-hud-topo-chat"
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
		m.x=cena.CENTRO.x-120+i*110; m.y=cena.CENTRO.y+80-(i%2)*70; m.ax=m.x+220; m.ay=m.y-60; m.pts=[18,12,7,3][i%4]; m.rwins=1 if i==0 else 0
	sim.P[0].title="ADM"; sim.rodada=1; sim.rodada_t=1.0; sim.zone_manager.tempo=1.0; sim.fx.banners.clear()
	cena.cam_alvo=cena._mundo(sim.P[0].x,sim.P[0].y)
	sim.net.chat_msgs=[
		{"id":1,"c":"geral","a":"Mira","tm":1,"x":"foco no centro","t":42.0},
		{"id":2,"c":"equipe","a":"Saint","tm":0,"x":"cobre a ponte","t":48.0},
		{"id":3,"c":"sistema","a":"","tm":-1,"x":"A zona vai fechar.","t":55.0},
		{"id":4,"c":"combate","a":"","tm":-1,"x":"Saint abateu Caio.","t":61.0}]
	sim.chat_ultimo_id=4; sim.chat_nao_lidas={"equipe":2,"combate":1}; sim.chat_tab="geral"
	sim.settings["idioma"]="pt"; sim.UI.IDIOMA.definir("pt")
	await _esperar(45); _salvar("hud_topo_pt")
	sim.settings["chat_fonte_pct"]=120; sim.settings["chat_opacidade"]=0.75; sim.settings["chat_linhas"]=10; sim.chat_config_open=true; await _esperar(25); _salvar("chat_config_pt")
	sim.settings["idioma"]="en"; sim.UI.IDIOMA.definir("en"); await _esperar(25); _salvar("chat_config_en")
	sim.chat_config_open=false; sim.settings["chat_posicao"]="direita"; sim.settings["chat_tamanho"]="compacto"; sim.settings["chat_opacidade"]=0.6
	await _esperar(25); _salvar("hud_topo_en_chat_direita")
	# volta ao padrão para não deixar preferência de evidência no perfil local
	sim.settings["idioma"]="pt"; sim.settings.erase("chat_posicao"); sim.settings.erase("chat_tamanho"); sim.settings.erase("chat_opacidade"); sim.settings.erase("chat_fonte_pct"); sim.settings.erase("chat_linhas")
	quit(0)
