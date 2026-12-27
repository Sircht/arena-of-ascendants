extends SceneTree
# Prints das abas de Configurações (hub e menu do ESC) e do console de admin (hub e partida).
# A conta online é de mentira e só existe na memória deste script.
# Uso: xvfb-run godot --path . --resolution 1600x900 -s res://ferramentas/print_config.gd -- <pasta> [pt|en]

const INICIO := 45     # a vinheta de abertura já saiu
const ESPERA := 8      # quadros entre arrumar a tela e fotografar

var g
var out := "user://prints-config"
var idioma := "pt"
var frames := 0
var cenas: Array = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	if args.size() > 1:
		idioma = args[1]
	DirAccess.make_dir_recursive_absolute(out)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	for aba in ["jogo", "controles", "video", "graficos", "som"]:
		cenas.append(["hub_" + aba, _hub.bind("Jogador", aba, false)])
	cenas.append(["hub_admin", _hub.bind("Saint", "admin", true)])
	cenas.append(["hub_admin_sem_rede", _hub.bind("Saint", "admin", false)])
	cenas.append(["esc_admin", _esc.bind("admin")])
	cenas.append(["esc_graficos", _esc.bind("graficos")])
	cenas.append(["console_hub", _console.bind("hub")])
	cenas.append(["console_partida", _console.bind("play")])


func _conta(nome: String, online: bool) -> void:
	g.acc_name = nome
	g.is_adm = nome == "Saint"
	g.supabase.sessao = {"access_token": "x", "user_id": "x", "email": ""} if online else {}
	g.pause_open = false
	g.admin_console_aberto = false


func _hub(nome: String, aba: String, online: bool) -> void:
	_conta(nome, online)
	g.go_hub()
	g.hub_tab = "config"
	g.UIPA.CFG.aba = aba


func _esc(aba: String) -> void:
	_hub("Saint", aba, true)
	g.hub_tab = "jogar"
	g.open_settings()


func _console(tela: String) -> void:
	_hub("Saint", "admin", true)
	if tela == "play":
		g.my_cls = "war"
		g.mode = "treino"
		g.start_training()
	g.admin_abrir_console()


func _process(_dt: float) -> bool:
	frames += 1
	if frames < INICIO:
		return false
	if frames == INICIO:
		g.settings["idioma"] = idioma
		g.UI.IDIOMA.definir(idioma)
	var passo := frames - INICIO
	var i := int(passo / ESPERA)
	if passo % ESPERA == 0:
		if i > 0:
			var nome := "%s_%s.png" % [cenas[i - 1][0], idioma]
			root.get_texture().get_image().save_png(out.path_join(nome))
			print("print: ", nome)
		if i == cenas.size():
			return true
		cenas[i][1].call()
	return false
