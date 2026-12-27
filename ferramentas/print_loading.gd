extends SceneTree
# Prints da tela de loading sem precisar carregar a partida: livre com 8, equipes, um contra um, Dojo e erro.
# Uso: godot --path . --resolution 1920x1080 -s res://ferramentas/print_loading.gd -- <pasta> [en]

const TELA := preload("res://interface/tela_versus.gd")
const CARGA := preload("res://nucleo/carregamento_partida.gd")


func _initialize() -> void:
	_rodar()


func _rodar() -> void:
	var a := OS.get_cmdline_user_args()
	var pasta := a[0] if a.size() > 0 else "/tmp/loading"
	DirAccess.make_dir_recursive_absolute(pasta)
	if a.size() > 1:
		load("res://interface/idioma.gd").atual = a[1]
	await process_frame
	var nomes := ["Nara", "Torin", "Kaz", "Mira", "Bolt", "Nyx", "Zed"]
	var cfg := {"mode": "ffa", "acc_name": "Christopher", "acc_title": "Pioneiro da Ascensão", "visual": {"icone": "ico_avatar_brasa"}, "my_cls": "war", "foe_cls": ["atlas", "dk", "arc", "mag", "ves", "aion", "daiken"], "bot_names": nomes}
	var j := func(n: String, cls: String, time: int, titulo := "", icone := "") -> Dictionary: return {"n": n, "cls": cls, "team": time, "title": titulo, "icone": icone, "skins": {"war": "alpha"}, "guild": "AOA" if titulo != "" else ""}
	var sala := {"sala_cfg": {"meta_pontos": 900}, "order": [1, 2, 3, 4, 5, 6], "players": {1: j.call("Christopher", "war", 0, "Pioneiro da Ascensão", "ico_avatar_brasa"), 2: j.call("Amigo", "brom", 0),
		3: j.call("Luma", "arc", 0), 4: j.call("Rival com nome bem comprido", "dk", 1, "Ascendido", "ico_avatar_eclipse"), 5: j.call("Dante", "atlas", 1), 6: j.call("Sora", "ves", 1)}}
	var duelo := cfg.duplicate()
	duelo["foe_cls"] = ["brom"]
	var dojo := {"mode": "treino", "acc_name": "Christopher", "my_cls": "atlas"}
	for caso in [["livre_8", cfg, {}, ""], ["equipes_sala", cfg, sala, ""], ["duelo", duelo, {}, ""], ["dojo", dojo, {}, ""],
			["erro", duelo, {}, "A conexão com a sala caiu durante o carregamento."]]:
		var c := CARGA.new()
		var t := TELA.new()
		root.add_child(t)
		t.abrir_carregando(caso[1], caso[2], c)
		c.montar_3d(t.dados["jogadores"].map(func(x): return x["cls"]))
		c.concluir("mapa")
		c.concluir("cenario", "", 99)
		c.concluir("simulacao")
		c.concluir("audio")
		c.concluir("heroi", "", 5)
		t.erro = caso[3]
		t.t = 5.0
		for i in 3:
			await process_frame
		root.get_texture().get_image().save_png(pasta.path_join(caso[0] + ".png"))
		t.queue_free()
	quit()
