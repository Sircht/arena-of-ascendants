extends SceneTree
# PRINTS DOS VFX DAS SKILLS (prototipos/vfx_skills/preview_vfx.tscn), para conferência visual (QC).
# Precisa de tela (não roda em --headless). Exemplo, numa máquina sem monitor:
#   xvfb-run -a -s "-screen 0 1600x900x24" godot --rendering-driver opengl3 --path . \
#       -s res://ferramentas/vfx_skills/print_vfx.gd -- [pasta] [quadros] [herois separados por vírgula]
# Saída: <pasta>/godot_<heroi>_<graus>.png (padrão /home/user/work/qc), 50° (jogo) e 60° (referência).
# Depois mede o tempo de quadro com 0 e com 8 skills ativas ao mesmo tempo (as 8 de maior orçamento)
# e imprime "DESEMPENHO ..." (software/llvmpipe: número só serve para comparar).

const CENA := "res://prototipos/vfx_skills/preview_vfx.tscn"
const TELA := Vector2i(1600, 900)

var pasta := "/home/user/work/qc"
var quadros := 45                       # quadros rodados antes do print (partículas já pré-aquecidas)
var herois: Array = ["war", "arc", "mag", "dk", "brom", "ves"]
var fila: Array = []                    # [{heroi, graus}] ainda por fotografar
var cena: Node = null
var contador := 0
var fase := "prints"
var medidas := {}
var amostras: Array = []


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0 and a[0] != "":
		pasta = a[0]
	if a.size() > 1:
		quadros = int(a[1])
	if a.size() > 2:
		herois = Array(a[2].split(",", false))
	DirAccess.make_dir_recursive_absolute(pasta)
	DisplayServer.window_set_size(TELA)
	root.size = TELA
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	for h in herois:
		for g in [50, 60]:
			fila.append({"heroi": h, "graus": g})
	_proxima()


func _abrir(args: Array) -> void:
	if cena != null:
		cena.queue_free()
	# a cena lê os argumentos de OS.get_cmdline_user_args(); aqui setamos direto antes do _ready
	cena = load(CENA).instantiate()
	cena.set("heroi", args[0])
	cena.set("graus", float(args[1]))
	if args.size() > 2:
		cena.set("ids_forcados", args[2])
	root.add_child(cena)
	contador = 0


func _proxima() -> void:
	if fila.is_empty():
		fase = "perf_vazio"
		_abrir(["__nenhum__", 50.0, ["__nenhum__"]])
		return
	var f: Dictionary = fila.pop_front()
	_abrir([f["heroi"], f["graus"]])


func _process(_dt: float) -> bool:
	contador += 1
	if fase == "prints":
		if contador == quadros - 3:
			cena.congelar_para_print()
		if contador == quadros:
			var f := pasta.path_join("godot_%s_%d.png" % [cena.heroi, int(cena.graus)])
			root.get_texture().get_image().save_png(f)
			print("print: %s  (%d partículas em %d skills)" % [f, cena.total_particulas(), cena.skills_montadas.size()])
			_proxima()
		return false
	# DESEMPENHO: 60 quadros de aquecimento e 120 de medida
	if contador > 60:
		amostras.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	if contador == 60:
		amostras.clear()
		_tempo_inicio = Time.get_ticks_usec()
	if contador == 180:
		var ms_real := (Time.get_ticks_usec() - _tempo_inicio) / 1000.0 / 120.0
		medidas[fase] = {"ms_quadro": ms_real, "fps": Performance.get_monitor(Performance.TIME_FPS),
			"objetos": Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
			"draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			"particulas": cena.total_particulas(), "skills": cena.skills_montadas.size()}
		if fase == "perf_vazio":
			fase = "perf_8"
			_abrir(["__nenhum__", 50.0, _oito_mais_caras()])
		else:
			for k in medidas:
				var m: Dictionary = medidas[k]
				print("DESEMPENHO %s: %.2f ms/quadro (%.0f fps), %d skills, %d partículas, %d objetos, %d draw calls" % [
					k, m["ms_quadro"], m["fps"], m["skills"], m["particulas"], m["objetos"], m["draw_calls"]])
			return true
	return false


var _tempo_inicio := 0


func _oito_mais_caras() -> Array:
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://assets/vfx/skills/vfx_skills.json"))
	var l: Array = d["skills"].duplicate()
	l.sort_custom(func(a, b): return int(a["orcamento_particulas"]) > int(b["orcamento_particulas"]))
	return l.slice(0, 8).map(func(s): return s["id"])
