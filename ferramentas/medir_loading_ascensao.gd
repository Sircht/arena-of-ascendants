extends SceneTree
# Mede a entrada no Ascension: tempo até a cena responder, pior frame e
# tempos por etapa quando o loading instrumentado estiver ativo.
# Uso: godot --path . --resolution 1280x720 -s res://ferramentas/medir_loading_ascensao.gd -- <pasta> [rotulo]

var cena
var out := "/tmp/arena-loading"
var rotulo := "medida"
var t0 := 0
var ultimo := 0
var frames := 0
var pior_ms := 0.0
var pior_frame := 0
var tempos_frame: Array = []
var liberou_em := -1
var salvo_loading := false

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	if args.size() > 1:
		rotulo = args[1]
	DirAccess.make_dir_recursive_absolute(out)
	Engine.set_meta("arena3d_partida", {"acc_name": "Teste", "f_name": "Teste", "my_cls": "war", "diff": 1, "ffa_n": 8})
	t0 = Time.get_ticks_msec()
	ultimo = t0
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)
	print("[loading-medida] cena instanciada em %d ms" % (Time.get_ticks_msec() - t0))

func _salvar(nome: String) -> void:
	var img: Image = root.get_texture().get_image()
	if img != null and not img.is_empty():
		img.save_png(out.path_join(nome))
		print("[loading-medida] print ", out.path_join(nome))

func _process(_dt: float) -> bool:
	var agora := Time.get_ticks_msec()
	var ms := float(agora - ultimo)
	ultimo = agora
	frames += 1
	if frames > 1:
		tempos_frame.append(ms)
		if ms > pior_ms:
			pior_ms = ms
			pior_frame = frames
	if frames == 3 and not salvo_loading:
		salvo_loading = true
		_salvar(rotulo + "_loading.png")
	var carregando: bool = bool(cena.get("carregando")) if cena.get("carregando") != null else false
	if liberou_em < 0 and not carregando and cena.sim != null and cena.sim.P.size() > 0:
		liberou_em = agora - t0
		print("[loading-medida] input liberado em %d ms, frame %d" % [liberou_em, frames])
		_salvar(rotulo + "_liberou.png")
	if liberou_em >= 0 and (frames > 180 or agora - t0 > liberou_em + 8000):
		_salvar(rotulo + "_partida.png")
		tempos_frame.sort()
		var p95: float = tempos_frame[int(tempos_frame.size() * 0.95)] if not tempos_frame.is_empty() else 0.0
		var rel := {
			"rotulo": rotulo,
			"tempo_ate_liberar_ms": liberou_em,
			"pior_frame_ms": pior_ms,
			"pior_frame_numero": pior_frame,
			"p95_frame_ms": p95,
			"frames": frames,
			"etapas_ms": cena.get("tempos_loading") if cena.get("tempos_loading") != null else {},
		}
		var f := FileAccess.open(out.path_join(rotulo + ".json"), FileAccess.WRITE)
		f.store_string(JSON.stringify(rel, "\t"))
		print("[loading-medida] ", JSON.stringify(rel))
		return true
	if agora - t0 > 60000:
		push_error("[loading-medida] timeout")
		return true
	return false
