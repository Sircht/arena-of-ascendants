extends SceneTree
# Prints do código que libera tudo, com conta de teste limpa e código de TESTE injetado
# (o código válido de verdade nunca aparece na prova):
#   XDG_DATA_HOME=/tmp/lt xvfb-run godot --path . --resolution 1600x900 -s res://ferramentas/print_libera_tudo.gd -- <pasta>
# Fluxo: Coleção bloqueada, resgate (sucesso), Coleção liberada em títulos e imagens, hub.
const CONTA := "TudoTeste"
const COD_TESTE := "TESTE-TUDO-0001"
const COL := preload("res://nucleo/colecao.gd")
const UIH := preload("res://interface/ui_hub.gd")
var g
var out := "/tmp/libera_tudo"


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
	# conta limpa
	g.prof["colecao"] = []
	g.prof["equip"] = {}
	g.prof["resgates"] = []
	g.prof["beta_tester"] = false
	g.prof["tester"] = []
	g.prof["inv"] = {}
	g.prof["owned"] = []
	g.prof["liberadas"] = []
	g.prof.erase("tudo_liberado")
	g.prof.erase("herois_liberados")
	g.prof.erase("cartas_liberadas")
	g.acc_title = ""
	g.accounts.set_title(CONTA, "")
	g.accounts.save_profile(CONTA, g.prof)
	g.go_hub()
	g.pause_open = false
	UIH.CONFIG.retorno = ""
	g.hub_tab = "colecao"
	UIH.COLECAO.categoria = "titulos"
	await _print("01_colecao_bloqueada")
	var lista := [{"id": "libera_tudo", "nome": "Libera tudo",
		"codigo_sha256": COD_TESTE.sha256_text(), "validade": "",
		"recompensa": {"colecao": [], "ouro": 0, "beta_tester": true, "tudo": true}}]
	var r := UIH.CONFIG.resgatar(g, COD_TESTE, lista)
	print("resgate: ", r)
	await _print("02_resgate_sucesso")
	UIH.COLECAO.categoria = "icones"
	await _print("03_colecao_icones_liberados")
	UIH.COLECAO.categoria = "mercado"
	await _print("04_colecao_mercado_liberado")
	print("herois: ", g.prof.get("herois_liberados", []).size(),
		" cartas: ", g.prof.get("cartas_liberadas", []).size(),
		" colecao: ", g.prof.get("colecao", []).size())
	quit(0 if r["ok"] else 1)
