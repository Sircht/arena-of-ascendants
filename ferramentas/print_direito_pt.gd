extends SceneTree
# Prints direitos em PT-BR, estado limpo por tela.
# Uso: godot --path . --resolution 1920x1080 -s res://ferramentas/print_direito_pt.gd -- <pasta>

var g
var out := "user://prints-direitos"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	_rodar()

func _pt() -> void:
	g.settings["idioma"] = "pt"
	g.UI.IDIOMA.definir("pt")
	g.acc_name = "Christopher"
	g.pause_open = false
	g.chat_config_open = false
	g.lan_open = false

func _salvar(nome: String) -> void:
	for i in range(35):
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(out.path_join(nome + ".png"))
	print("print: ", nome, " ", img.get_size())

func _rodar() -> void:
	for i in range(10):
		await process_frame
	_pt()
	g.state = "login"
	g.f_name = "Christopher"
	g.sync_text_inputs()
	await _salvar("01_login_pt")

	_pt()
	g.my_cls = "war"
	g.go_hub()
	g.hub_tab = "jogar"
	g.prof["daily"] = {}
	await _salvar("02_lobby_jogar_pt")

	_pt()
	g.go_hub()
	g.hub_tab = "herois"
	await _salvar("03_lobby_herois_pt")

	var nomes := {"war": "valeron", "arc": "lyra", "mag": "thalion", "dk": "nyxar", "brom": "brom", "ves": "vesper"}
	var n := 4
	for cls in ["war", "arc", "mag", "dk", "brom", "ves"]:
		_pt()
		g.state = "menu"
		g.mode = "ffa"
		g.my_cls = cls
		g.sel_skill = 0
		g.sel_anim = 1.0
		await _salvar("%02d_draft_%s_pt" % [n, nomes[cls]])
		n += 1

	_pt()
	g.go_hub()
	g.hub_tab = "jogar"
	g.pause_open = true
	g.pause_page = "config"
	await _salvar("10_configuracoes_pt")

	_pt()
	g.go_hub()
	g.hub_tab = "cidade"
	g.lan_open = false
	g.chat_config_open = true
	await _salvar("11_chat_config_pt")

	_pt()
	g.go_hub()
	g.hub_tab = "jogar"
	var carga = load("res://nucleo/carregamento_partida.gd").new()
	carga.montar_3d(["war", "dk"])
	carga.concluir("mapa")
	var loading = load("res://interface/tela_versus.gd").new()
	root.add_child(loading)
	loading.abrir_carregando({"mode": "ffa", "acc_name": "Teste", "my_cls": "war", "foe_cls": ["dk"], "bot_names": ["Nara"]}, {}, carga)
	await _salvar("12_loading_pt")
	quit(0)
