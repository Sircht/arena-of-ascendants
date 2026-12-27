extends SceneTree
# FOTOS do fim de partida com equipes de 3, 4 e 5 (números de exemplo, sem jogar a partida):
#   godot --path . --resolution 1920x1080 -s res://ferramentas/print_fim_partida.gd -- <pasta>

const ELENCO := ["mori", "dk", "arc", "ves", "mag", "war", "brom", "atlas", "aion", "vorana"]


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var pasta: String = a[0] if a.size() > 0 else "user://prints-fim"
	DirAccess.make_dir_recursive_absolute(pasta)
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	current_scene = g
	for i in 5:
		await process_frame
	var tela = load("res://interface/tela_fim_partida.gd").new(g)
	var camada := CanvasLayer.new()
	camada.layer = 120
	root.add_child(camada)
	camada.add_child(tela)
	for caso in [[5, "derrota"], [5, "vitoria"], [4, "vitoria"], [3, "derrota"]]:
		var n: int = caso[0]
		var ganhou: bool = caso[1] == "vitoria"
		var lista := []
		for i in n * 2:
			var cls: String = ELENCO[i % ELENCO.size()]
			lista.append({"id": i, "nome": ["Saint", "[AOA] NomeCompridoTeste", "Sora", "Torin", "[AOA] Nara"][i % 5], "cls": cls,
				"heroi": tela.nome_heroi(cls), "time": 0 if i < n else 1, "pontos": 69 if (i < n) == ganhou else 0,
				"k": i + 8, "d": 12, "a": 14, "nota": 30000 + i * 4000, "icone": "",
				"adorno": {0: "adorno_nome_beta", 3: "adorno_primeira_luz", 4: "adorno_nome_beta"}.get(i, ""), "moldura": ""})
		tela.abrir({"lista": lista, "mvp": n * 2 - 1, "caos": false, "mapa": "Ilhas Partidas"}, 0)
		tela.t = 5.0
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(pasta.path_join("fim_%d_%s_%d.png" % [n, caso[1], root.size.x]))
	quit()
