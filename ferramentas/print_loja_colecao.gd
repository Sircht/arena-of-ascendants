extends SceneTree
# Prints e quadros (GIF) da LOJA rotativa e da COLEÇÃO, com uma conta de teste real:
# loja do dia, compra sem saldo (mensagem), compra com saldo (ADQUIRIDO), compra repetida,
# Coleção com o item comprado, equipar título e ícone, e depois fechar e reabrir o jogo
# (nova instância de main.tscn) para ver que ficou gravado.
#   XDG_DATA_HOME=/tmp/lc xvfb-run godot --path . --resolution 1600x900 -s res://ferramentas/print_loja_colecao.gd -- <pasta>
const CONTA := "Colecionador"
const COL := preload("res://nucleo/colecao.gd")
const UIH := preload("res://interface/ui_hub.gd")
var g
var out := "/tmp/loja_colecao"
var nq := 0
var falhas: Array = []

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	DirAccess.make_dir_recursive_absolute(out + "/quadros")
	var acc = load("res://nucleo/accounts.gd").new()
	if not acc.exists(CONTA):
		acc.register(CONTA, "senha12345", "senha12345")
	_rodar()


func _abrir() -> void:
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


func _quadros(n: int, nome := "") -> void:
	for i in range(n):
		await process_frame
		if i % 3 == 0:
			await RenderingServer.frame_post_draw
			nq += 1
			root.get_texture().get_image().save_png("%s/quadros/lc_%04d.png" % [out, nq])
	if nome != "":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(nome + ".png"))
		print("print: ", nome)


func _rodar() -> void:
	await _abrir()
	# saldo de quem já jogou umas partidas (150 iniciais + ~4 partidas)
	g.prof["gold"] = 420
	g.accounts.save_profile(CONTA, g.prof)
	UIH.LOJA.vista = "rotacao"
	g.hub_tab = "loja"
	await _quadros(30, "loja_rotacao")
	var lj := COL.loja()
	print("loja hoje: diária %s semanal %s" % [str(lj["diaria"]), str(lj["semanal"])])
	# 1) sem saldo: o item semanal mais caro
	var caro := str(lj["semanal"][0])
	var r: Dictionary = UIH.LOJA.comprar(g, caro)
	print("comprar %s (%d) com %d: %s" % [caro, int(COL.item(caro)["preco"]), int(g.prof["gold"]), str(r)])
	if r["ok"]:
		falhas.append("comprou sem saldo")
	await _quadros(24, "loja_sem_saldo")
	# 2) com saldo: o primeiro título da diária
	var alvo := ""
	for id in lj["diaria"]:
		if COL.item(id)["tipo"] == "titulo":
			alvo = str(id)
			break
	var ouro0 := int(g.prof["gold"])
	r = UIH.LOJA.comprar(g, alvo)
	print("comprar %s (%d): %s, ouro %d -> %d" % [alvo, int(COL.item(alvo)["preco"]), str(r), ouro0, int(g.prof["gold"])])
	if not r["ok"] or ouro0 - int(g.prof["gold"]) != int(COL.item(alvo)["preco"]):
		falhas.append("compra com saldo não debitou certo")
	await _quadros(24, "loja_adquirido")
	# 3) repetida
	var ouro1 := int(g.prof["gold"])
	r = UIH.LOJA.comprar(g, alvo)
	print("comprar de novo: %s" % str(r))
	if r["ok"] or int(g.prof["gold"]) != ouro1:
		falhas.append("compra repetida cobrou ou passou")
	await _quadros(12)
	# 4) Coleção -> títulos, página do item comprado, equipar
	g.hub_tab = "colecao"
	UIH.COLECAO.categoria = "titulos"
	var lista: Array = UIH.D.itens(g, "titulos")
	var idx := -1
	for i in range(lista.size()):
		if str(lista[i]["id"]) == alvo:
			idx = i
	UIH.COLECAO._pos["titulos"] = maxi(0, idx) / 3
	await _quadros(24, "colecao_titulo_comprado")
	r = UIH.D.equipar(g, "titulos", lista[idx])
	print("equipar título: %s, título atual '%s'" % [str(r), g.acc_title])
	await _quadros(24, "colecao_titulo_equipado")
	# ícone: um retrato de herói grátis
	UIH.COLECAO.categoria = "icones"
	var icones: Array = UIH.D.itens(g, "icones")
	r = UIH.D.equipar(g, "icones", icones[3])
	print("equipar ícone %s: %s" % [icones[3]["id"], str(r)])
	await _quadros(24, "colecao_icone_equipado")
	var titulo: String = g.acc_title
	var icone := str(g.prof.get("equip", {}).get("icone", ""))
	# 5) fechar e reabrir
	g.queue_free()
	await process_frame
	await _abrir()
	g.hub_tab = "colecao"
	UIH.COLECAO.categoria = "titulos"
	await _quadros(30, "colecao_depois_de_reabrir")
	var p: Dictionary = g.accounts.get_profile(CONTA)
	print("reaberto: título '%s' ícone '%s' compras %s ouro %d" % [g.acc_title, str(p.get("equip", {}).get("icone", "")), str(p.get("colecao", [])), int(p.get("gold", 0))])
	if g.acc_title != titulo:
		falhas.append("título equipado não persistiu")
	if str(p.get("equip", {}).get("icone", "")) != icone:
		falhas.append("ícone equipado não persistiu")
	if not alvo in p.get("colecao", []):
		falhas.append("compra não persistiu")
	for x in falhas:
		print("PROBLEMA: ", x)
	print("FIM %d" % falhas.size())
	quit(falhas.size())
