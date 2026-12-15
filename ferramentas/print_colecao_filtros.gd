extends SceneTree
# Prints da pesquisa e dos filtros da Coleção e do resgate só nas Configurações:
#   XDG_DATA_HOME=/tmp/cf xvfb-run godot --path . --resolution 1600x900 -s res://ferramentas/print_colecao_filtros.gd -- <pasta>
const CONTA := "FiltroTeste"
const UICOL := preload("res://interface/ui_colecao.gd")
var g
var out := "/tmp/colecao_filtros"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	var acc = load("res://nucleo/accounts.gd").new()
	if not acc.exists(CONTA):
		acc.register(CONTA, "senha12345", "senha12345")
	_rodar()


func _print(nome: String) -> void:
	for i in range(10):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(nome + ".png"))
	print("print: ", nome)


func _rodar() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	for i in range(12):
		await process_frame
	g.settings["idioma"] = "pt"
	g.UI.IDIOMA.definir("pt")
	g.acc_name = CONTA
	g.f_name = CONTA
	g.my_cls = "war"
	g.refresh_profile()
	g.prof["beta_tester"] = true
	g.accounts.save_profile(CONTA, g.prof)
	g.go_hub()
	g.pause_open = false
	UICOL.resgate_msg = ""
	g.hub_tab = "colecao"
	UICOL.categoria = "titulos"
	UICOL.filtro = "todos"
	UICOL.raridade_filtro = ""
	UICOL.ordem = "padrao"
	UICOL.pagina = 0
	await _print("01_colecao_titulos")
	# pesquisa por texto, sem acento, achando o título beta
	UICOL.campo_busca(g).text = "pioneiro"
	UICOL.pagina = 0
	await _print("02_colecao_pesquisa_pioneiro")
	# filtro desbloqueados ordenado por nome, sem pesquisa
	UICOL.campo_busca(g).text = ""
	UICOL.filtro = "desbloqueados"
	UICOL.ordem = "nome"
	UICOL.pagina = 0
	await _print("03_colecao_filtro_desbloqueados")
	# resgate só nas configurações
	UICOL.filtro = "todos"
	UICOL.ordem = "padrao"
	g.hub_tab = "config"
	await _print("04_config_resgatar_codigo")
	quit(0)
