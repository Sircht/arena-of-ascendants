extends SceneTree
var cena
var n:=0
func cap(nome:String) -> void:
	await create_timer(0.35).timeout
	var img:=root.get_texture().get_image()
	img.save_png("/tmp/prova2-%02d-%s.png" % [n,nome]); n+=1; print("CAP ",nome)
func entrar(heroi:String,skin:String) -> Variant:
	cena.my_cls=heroi
	load("res://interface/ui_hub.gd").go_select(cena,"treino")
	await create_timer(2.0).timeout
	cena.my_cls=heroi; cena.begin(); cena.hide()
	await create_timer(2.0).timeout
	var sim=current_scene.sim
	sim.state="play"; sim.card_open=false
	if skin!="":
		if not sim.prof.has("equip"): sim.prof["equip"]={}
		sim.prof["equip"]["skin"]="skin_atlas_"+skin
	await create_timer(1.0).timeout
	return sim
func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(960,540))
	cena=load("res://main.tscn").instantiate()
	root.add_child.call_deferred(cena)
	await create_timer(4.0).timeout
	var msgs=[{"id":"prova-alpha","titulo":"Atlas Alpha chegou pelo correio","corpo":"Resgate sua skin exclusiva e equipe no inventario.","recompensas":{"skins":["skin_atlas_alpha"]},"lido":false,"resgatado_em":null},{"id":"prova-beta","titulo":"Atlas Beta chegou pelo correio","corpo":"Globo vermelho, prata e obsidiana.","recompensas":{"skins":["skin_atlas_beta"]},"lido":false,"resgatado_em":null}]
	cena.set_meta("correio_mensagens",msgs); cena.set_meta("correio_aberto",true)
	if "state" in cena: cena.state="hub"
	cena.queue_redraw(); await cap("correio-caixa")
	var prof_local:={}; var ok=load("res://nucleo/correio.gd").aplicar_recompensas(prof_local,"prova-alpha",msgs[0]["recompensas"])
	var dup=load("res://nucleo/correio.gd").aplicar_recompensas(prof_local,"prova-alpha",msgs[0]["recompensas"])
	print("CORREIO_RESGATE=",ok," DUP=",dup," PROF=",prof_local)
	msgs[0]["resgatado_em"]="agora"; msgs[0]["lido"]=true; cena.set_meta("correio_mensagens",msgs); cena.queue_redraw(); await cap("correio-resgatado")
	var sim=await entrar("atlas","alpha")
	await cap("atlas-alpha-dojo")
	var m=sim.P[0]; m.ax=m.x+140; m.ay=m.y; if sim.has_method("do_e"): sim.do_e(m)
	await cap("atlas-alpha-pilar")
	sim=await entrar("daiken","")
	m=sim.P[0]
	for i in 3:
		m.ax=m.x+160; m.ay=m.y; m.cd["q"]=0.0; m.lock=0.0
		if sim.has_method("do_q"): sim.do_q(m)
		else: m.pq=true
		await cap("daiken-q"+str(i+1))
		await create_timer(0.8).timeout
	print("PROVA2_OK frames=",n)
	quit()
