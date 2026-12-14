extends SceneTree
# Mede o loading do Ascension (etapas reais de arena3d/jogo_base.gd + interface/loading_ascensao.gd)
# e os engasgos da primeira partida.
# Uso: godot --path . --resolution 1600x900 -s res://ferramentas/medir_loading.gd -- <pasta> [--aneis]
# Imprime o tempo de cada etapa e, nos primeiros 300 quadros da luta, o pior quadro e quantos
# passaram de 2x a média (engasgo de compilação aparece como quadro bem mais longo que os outros).
# Salva prints da tela de loading (loading_NN.png) e da primeira partida.

var out := "user://loading"
var cena
var frames := 0
var na_luta := 0
var t0 := 0
var tempos: Array = []
var prints := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and not str(args[0]).begins_with("--"):
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Engine.max_fps = 0
	Engine.set_meta("arena3d_partida", {"acc_name": "Teste", "f_name": "Teste", "my_cls": "war",
		"diff": 1, "ffa_n": 8, "ffa_duplas": false})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)


func _process(_dt: float) -> bool:
	frames += 1
	var agora := Time.get_ticks_usec()
	var pronto: bool = cena.tempos_loading.has("total")
	if not pronto and frames % 3 == 0 and prints < 12:
		prints += 1
		root.get_texture().get_image().save_png(out.path_join("loading_%02d.png" % prints))
	if pronto:
		na_luta += 1
		if na_luta > 1:
			tempos.append((agora - t0) / 1000.0)
		if na_luta == 120:
			root.get_texture().get_image().save_png(out.path_join("primeira_partida.png"))
	t0 = agora
	if na_luta >= 301:
		var soma := 0.0
		for t in tempos:
			soma += t
		var media := soma / tempos.size()
		var pior := 0.0
		var picos := 0
		for t in tempos:
			pior = maxf(pior, t)
			picos += 1 if t > media * 2.0 else 0
		print("LOADING: ", JSON.stringify(cena.tempos_loading))
		print("primeiros 300 quadros da luta: média %.1f ms, pior %.1f ms, %d quadros acima de 2x a média" % [media, pior, picos])
		return true
	return frames > 20000
