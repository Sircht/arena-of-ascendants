extends SceneTree
# PROVA DA LOJA EM 3 ABAS: Prata, Gold e Comprar Gold dentro do jogo, com prints e quadros
# para o GIF trocando de aba e rolando a parte geral.
#   XDG_DATA_HOME=/tmp/loja3 xvfb-run godot --path . --resolution 1920x1080 -s res://ferramentas/print_loja_3abas.gd -- <pasta>
const CONTA := "LojaTresAbas"
const UIH := preload("res://interface/ui_hub.gd")
const GOLD := preload("res://nucleo/loja_gold.gd")
var g
var out := "/tmp/loja_3abas"
var nq := 0


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	DirAccess.make_dir_recursive_absolute(out + "/quadros")
	var acc = load("res://nucleo/accounts.gd").new()
	if not acc.exists(CONTA):
		acc.register(CONTA, "senha12345", "senha12345")
	_rodar()


func _quadros(n: int, nome := "") -> void:
	for i in range(n):
		await process_frame
		if i % 3 == 0:
			await RenderingServer.frame_post_draw
			nq += 1
			root.get_texture().get_image().save_png("%s/quadros/l3_%04d.png" % [out, nq])
	if nome != "":
		for i in range(6):
			await process_frame
		while UIH.MINI.carregando():
			await process_frame
		root.warp_mouse(Vector2(root.size) - Vector2.ONE)
		for i in range(4):
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(nome + ".png"))
		print("print: ", nome)


func _rodar() -> void:
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	for i in range(10):
		await process_frame
	g.settings["idioma"] = "pt"
	g.UI.IDIOMA.definir("pt")
	g.acc_name = CONTA
	g.f_name = CONTA
	g.my_cls = "war"
	g.refresh_profile()
	g.acc_title = g.accounts.get_title(CONTA)
	g.go_hub()
	g.pause_open = false
	g.prof["gold"] = 1240
	g.accounts.save_profile(CONTA, g.prof)
	# saldo de Gold só para desenhar a vitrine nesta prova, sem servidor e sem cobrança
	GOLD.estado = "ok"
	GOLD.saldo = 600
	GOLD._servidor = {"saldo": 600, "vende_gold": false, "pacotes": GOLD.cfg()["pacotes"],
		"conjuntos": GOLD.cfg()["conjuntos"].map(func(c): return {"id": c["id"], "preco": int(c["preco"]), "recompensa": c["recompensa"]}),
		"entregas": []}
	UIH.set_tab(g, "loja")
	UIH.LOJA.secao = "prata"
	UIH.LOJA.filtro = "todos"
	await _quadros(36, "1_loja_prata")
	UIH.LOJA.wheel(g, 1)
	await _quadros(18, "2_loja_prata_geral_rolada")
	UIH.LOJA.wheel(g, -1)
	UIH.LOJA.click(g, UIH.LOJA.C.subaba_rect(1, UIH.LOJA.opcoes()).get_center())
	await _quadros(36, "3_loja_gold")
	UIH.LOJA.wheel(g, 1)
	await _quadros(18, "4_loja_gold_geral_rolada")
	UIH.LOJA.click(g, UIH.LOJA.C.subaba_rect(2, UIH.LOJA.opcoes()).get_center())
	await _quadros(36, "5_loja_comprar_gold")
	UIH.LOJA.click(g, UIH.LOJA.C.subaba_rect(0, UIH.LOJA.opcoes()).get_center())
	await _quadros(24)
	print("FIM 0 secao=", UIH.LOJA.secao)
	quit(0)
