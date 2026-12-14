extends SceneTree
# Partida de 8 no mapa base 3D para conferir os heróis GLB animados (sem jogar).
# Uso: godot --path . -s res://ferramentas/print_herois_3d.gd -- <pasta> [heroi] [glb] [--aneis]
#   heroi: classe do jogador (padrão war). glb: caminho de um GLB para provar sem mexer no JSON
#   ("teste" = boneco de caixa gerado na hora, só para ver se o encanamento funciona).
# Gera herois3d_1.png, _2, _3 e imprime quantos lutadores estão em 3D e quais animações tocaram.

const HV := preload("res://arena3d/heroi_visual_3d.gd")

var cena
var out := "user://prints"
var frames := 0
var estados := {}


func _initialize() -> void:
	# flags de mapa ("--aneis", "--pedraluz") passam direto para o jogo_base; aqui só os posicionais
	var args := Array(OS.get_cmdline_user_args()).filter(func(a): return not str(a).begins_with("--"))
	out = args[0] if args.size() > 0 else out
	var heroi: String = args[1] if args.size() > 1 and not str(args[1]).begins_with("--") else "war"
	if args.size() > 2 and not str(args[2]).begins_with("--"):
		var glb: String = args[2]
		if glb == "teste":
			load("res://ferramentas/testes/teste_visual_3d.gd")._gerar_glb()
			glb = "user://teste_heroi_3d.glb"
		for c in ["war", "brom"]:
			HV.forcar[c] = glb
	DirAccess.make_dir_recursive_absolute(out)
	Engine.set_meta("arena3d_partida", {"acc_name": "Teste", "f_name": "Teste", "my_cls": heroi,
		"diff": 1, "ffa_n": 8, "ffa_duplas": false})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	# -- ... --graus 75: inclinação da câmera só para o print (padrão: data/camera.json)
	var ig := args.find("--graus")
	if ig >= 0 and ig + 1 < args.size():
		cena.inclinacao_override = float(args[ig + 1])
	# -- ... --largura 20: largura da vista só para o print (comparar zoom antes/depois)
	var il := args.find("--largura")
	if il >= 0 and il + 1 < args.size():
		cena.largura_override = float(args[il + 1])
	root.add_child(cena)


func _process(_dt: float) -> bool:
	frames += 1
	for corpo in cena.corpos:
		var mod = corpo.get_node("Modelo3D")
		if corpo.visible and mod.visible:
			estados[mod.estado] = estados.get(mod.estado, 0) + 1
	if frames in [150, 300, 450]:
		var nome := "herois3d_%d.png" % (frames / 150)
		root.get_texture().get_image().save_png(out.path_join(nome))
		print("print: ", out.path_join(nome))
	if frames >= 460:
		var em_3d := 0
		for corpo in cena.corpos:
			if corpo.get_node("Modelo3D").visible:
				em_3d += 1
		print("lutadores em 3D agora: %d de %d" % [em_3d, cena.sim.P.size()])
		print("animações vistas (quadros): ", estados)
		HV.limpar_cache()
		return true
	return false
