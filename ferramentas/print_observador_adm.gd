extends SceneTree
# Prova visual do observador ADM e do Dojo sem menu no canto: entra no Dojo,
# abre o painel ADM com F1, entra no modo fantasma, voa pelo mapa sem
# personagem nenhum e volta ao herói. Salva prints e quadros do GIF.
# Uso: godot --path . -s res://ferramentas/print_observador_adm.gd -- <pasta>
# Precisa de tela (não roda em --headless, use xvfb-run se não tiver monitor).

var cena
var out := "user://prints"
var etapa := 0
var espera := 0
var quadro_gif := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Engine.set_meta("arena3d_partida", {"acc_name": "Saint", "f_name": "Saint",
		"acc_title": "", "favs": [], "is_adm": true, "my_cls": "war", "diff": 1,
		"ffa_n": 2, "mode": "treino", "match_vs": "treino"})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)


func _salvar(nome: String) -> void:
	var img: Image = root.get_texture().get_image()
	img.save_png(out.path_join(nome))
	print("print: ", out.path_join(nome))


func _tecla(codigo: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = codigo
	ev.physical_keycode = codigo
	ev.pressed = true
	cena.sim._input(ev)


func _process(_dt: float) -> bool:
	var sim = cena.sim
	if sim == null or cena.carregando or sim.state != "play" or sim.P.is_empty():
		return false
	espera += 1
	sim.queue_redraw()
	match etapa:
		0:
			if espera >= 25:
				_salvar("print-dojo-sem-menu.png")
				_tecla(KEY_F1)
				etapa = 1
				espera = 0
		1:
			if espera >= 15:
				print("painel ADM aberto: ", sim.adm_open)
				_salvar("print-painel-adm-observador.png")
				sim.adm_obs_acao("fantasma")
				print("fantasma: ", sim.adm_fantasma, " painel aberto: ", sim.adm_open)
				etapa = 2
				espera = 0
		2:
			# voo roteirizado: sobe, afasta o zoom, atravessa o Dojo e volta
			var t := float(espera) / 60.0
			if espera <= 55:
				sim.adm_obs_mover(1.0 / 60.0, Vector2(0.7, -0.7), 0.35, false)
				if espera % 9 == 0:
					sim.adm_aplicar_roda_zoom(-1)
			elif espera <= 110:
				sim.adm_obs_mover(1.0 / 60.0, Vector2(-0.8, 0.35), -0.15, false)
				sim.adm_obs_giro_graus = sin(t) * 35.0
				if espera % 9 == 0:
					sim.adm_aplicar_roda_zoom(1)
			if espera % 3 == 0:
				_salvar("gif_%03d.png" % quadro_gif)
				quadro_gif += 1
			if espera == 65:
				_salvar("print-fantasma-voando.png")
				print("voando: pos ", sim.adm_obs_pos, " altura ", sim.adm_obs_altura_m,
					" zoom ", sim.adm_zoom_pct(), "% heroi em ", Vector2(sim.P[0].x, sim.P[0].y))
			if espera >= 120:
				sim.adm_sair_fantasma()
				etapa = 3
				espera = 0
		3:
			if espera >= 25:
				_salvar("print-voltou-heroi.png")
				print("voltou: fantasma ", sim.adm_fantasma, " zoom ", sim.adm_zoom_pct(), "%")
				return true
	return false
