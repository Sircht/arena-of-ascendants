extends SceneTree
# Mede o loading da Arena 3D (arena3d/carregando.gd) e os engasgos da primeira partida.
# Uso: godot --path . --resolution 1600x900 -s res://ferramentas/medir_loading.gd -- <pasta> [--direto]
#   sem --direto: passa pelo loading (como o jogo), salva prints do loading com as etapas
#   --direto: abre a partida sem loading (o "antes"), para comparar os engasgos
# Imprime: tempo do loading por etapa, e nos primeiros 300 quadros da partida o pior quadro,
# quantos passaram de 50 ms e de 100 ms (engasgo de compilação aparece como quadro longo).

var out := "user://loading"
var direto := false
var frames := 0
var na_partida := 0
var t0 := 0
var tempos: Array = []
var prints := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and not str(args[0]).begins_with("--"):
		out = args[0]
	direto = args.has("--direto")
	DirAccess.make_dir_recursive_absolute(out)
	Engine.max_fps = 0
	Engine.set_meta("arena3d_partida", {"acc_name": "Teste", "f_name": "Teste", "my_cls": "war",
		"diff": 1, "ffa_n": 8, "ffa_duplas": false})
	change_scene_to_file("res://arena3d/jogo_base.tscn" if direto else "res://arena3d/carregando.tscn")


func _process(_dt: float) -> bool:
	frames += 1
	var agora := Time.get_ticks_usec()
	var cena := current_scene
	if cena != null and cena.name == "Carregando" and frames % 4 == 0 and prints < 12:
		prints += 1
		root.get_texture().get_image().save_png(out.path_join("loading_%02d.png" % prints))
	if cena != null and cena.name == "JogoBase":
		na_partida += 1
		if na_partida > 1:
			tempos.append((agora - t0) / 1000.0)
		if na_partida == 120:
			root.get_texture().get_image().save_png(out.path_join("primeira_partida.png"))
	t0 = agora
	if na_partida >= 301:
		var pior := 0.0
		var acima50 := 0
		var acima100 := 0
		var soma := 0.0
		for t in tempos:
			pior = maxf(pior, t)
			soma += t
			acima50 += 1 if t > 50.0 else 0
			acima100 += 1 if t > 100.0 else 0
		if Engine.has_meta("arena3d_loading_ms"):
			var l: Dictionary = Engine.get_meta("arena3d_loading_ms")
			print("LOADING total %.0f ms" % float(l["total"]))
			for e in l["etapas"]:
				print("   %-22s %7.1f ms" % [e, float(l["etapas"][e])])
		print("%s: primeiros 300 quadros da partida: média %.1f ms, pior %.1f ms, %d acima de 50 ms, %d acima de 100 ms" % [
			"SEM loading" if direto else "COM loading", soma / tempos.size(), pior, acima50, acima100])
		return true
	if frames > 20000:
		print("tempo esgotado")
		return true
	return false
