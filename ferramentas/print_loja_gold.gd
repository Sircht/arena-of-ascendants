extends SceneTree
# PROVA DA LOJA DE GOLD com servidor de verdade: compra um conjunto na tela e tira os prints.
# Quem liga o banco descartável e chama este arquivo é supabase/testes/provar_loja_gold.py
# (endereço e acesso de teste chegam por variável de ambiente).

const CONTA := "Saint"
const GOLD := preload("res://nucleo/loja_gold.gd")
var out := OS.get_environment("PROVA_SAIDA")
var api := OS.get_environment("PROVA_API")
var g
var sem_rede := false
var falhas := 0


func _initialize() -> void:
	await process_frame
	# conjuntos de exemplo: a vitrine de verdade está em data/loja_gold.json
	GOLD.cfg()["conjuntos"] = JSON.parse_string(FileAccess.get_file_as_string("res://supabase/testes/conjuntos_teste.json"))["conjuntos"]
	await _jogo()
	print("FIM ", falhas)
	quit(falhas)


func _conferir(ok: bool, nome: String) -> void:
	print("OK     " if ok else "FALHA  ", nome)
	falhas += int(not ok)


func _print(nome: String) -> void:
	for i in range(8):
		await process_frame
	while g.UIH.MINI.carregando():
		await process_frame
	root.warp_mouse(Vector2(root.size) - Vector2.ONE)
	for i in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(nome + ".png"))


func _esperar(pronto: Callable) -> void:
	var fim := Time.get_ticks_msec() + 15000
	while not pronto.call() and Time.get_ticks_msec() < fim:
		await process_frame


# mesmo formato de nucleo/supabase_cliente.gd, apontando para o banco descartável
func _transporte(metodo: String, caminho: String, corpo: Dictionary, _aut: bool) -> Dictionary:
	if sem_rede or not caminho.begins_with("/rest/v1/"):
		return {"codigo": 0, "dados": {}}
	var http := HTTPRequest.new()
	root.add_child(http)
	var cab := PackedStringArray(["Authorization: Bearer " + str(g.supabase.sessao["access_token"]), "Content-Type: application/json",
		"Prefer: resolution=merge-duplicates,return=representation"])
	http.request(api + caminho.trim_prefix("/rest/v1"), cab, {"GET": 0, "POST": 2, "PATCH": 8}[metodo], "" if metodo == "GET" else JSON.stringify(corpo))
	var r: Array = await http.request_completed
	http.queue_free()
	var js := JSON.new()
	return {"codigo": int(r[1]), "dados": js.data if js.parse(r[3].get_string_from_utf8()) == OK else {}}


func _jogo() -> void:
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	for i in range(10):
		await process_frame
	g.settings["idioma"] = "pt"
	g.UI.IDIOMA.definir("pt")
	if not g.accounts.exists(CONTA):
		g.accounts.register(CONTA, "senha12345", "senha12345")
	g.acc_name = CONTA
	g.supabase.transporte = _transporte
	g.supabase.sessao = {"access_token": OS.get_environment("PROVA_JOGADOR"), "refresh_token": "", "user_id": OS.get_environment("PROVA_CONTA")}
	await g.supabase.carregar_perfil()
	g.go_hub()
	var U = g.UIH
	var L = U.LOJA
	var J = U.COMPRA_GOLD
	await _esperar(func(): return GOLD.estado == "ok")
	g.prof["gold"] = 1240
	U.set_tab(g, "loja")
	L.secao = "prata"
	L.vista = "rotacao"
	await _print("1_prata_rotacao")
	L.vista = "mercado"
	await _print("2_prata_mercado")
	U.click(g, L.C.subaba_rect(1, L.opcoes()).get_center())
	_conferir(L.secao == "gold" and GOLD.saldo == 600, "secao Gold com o saldo do servidor: %d" % GOLD.saldo)
	await _print("3_gold")
	var bt: Vector2 = L.GOLD.botao_rect(L.GOLD.conjunto_rect(0, GOLD.conjuntos().size())).get_center()
	U.click(g, bt)
	_conferir(J.aberto(), "preco abre a confirmacao")
	await _print("4_confirmar")
	sem_rede = true
	U.click(g, J.botao_rect(1).get_center())
	await _esperar(func(): return not GOLD.ocupado)
	_conferir(J.erro == "rede" and GOLD.saldo == 600, "sem rede nada e cobrado")
	await _print("5_sem_rede")
	sem_rede = false
	U.click(g, J.botao_rect(1).get_center())
	await _esperar(func(): return not J.aberto())
	_conferir(GOLD.saldo == 350 and "tit_brasa_viva" in g.prof["colecao"], "compra entrou e o saldo caiu para %d" % GOLD.saldo)
	await _print("6_comprado")
	U.click(g, L.GOLD.botao_rect(L.GOLD.conjunto_rect(3, GOLD.conjuntos().size())).get_center())
	_conferir(not J.aberto(), "sem saldo a confirmacao nao abre")
	g.hub_msg_t = 0.0
	g.UI.IDIOMA.definir("en")
	await _print("7_ingles")
	U.click(g, L.GOLD.botao_rect(L.GOLD.conjunto_rect(1, GOLD.conjuntos().size())).get_center())
	await _print("8_ingles_confirmar")
	J.fechar()
	g.UI.IDIOMA.definir("pt")
	g.supabase.sessao = {}
	await GOLD.carregar(g)
	await _print("9_sem_conta")
	GOLD.limpar()
	GOLD._cfg = {}
	GOLD.estado = "ok"
	GOLD.saldo = 600
	GOLD._servidor = GOLD.cfg()
	await _print("10_vitrine")
	GOLD._servidor["vende_gold"] = true
	await _print("11_venda_ligada")
	U.PIX.abrir(GOLD.pacotes()[1])
	U.PIX.maior = true
	await _print("12_pix_confirmar")
	U.PIX._pix = {"gold": 525, "centavos": 990, "codigo": "exemplo"}
	var ex := Image.create_empty(29, 29, false, Image.FORMAT_L8)   # desenho no lugar do QR de verdade: não paga nada
	for i in range(29 * 29):
		ex.set_pixel(i % 29, i / 29, Color.WHITE if (i * 7 + i / 29 * 3) % 5 < 3 else Color.BLACK)
	ex.resize(580, 580, Image.INTERPOLATE_NEAREST)
	U.PIX._qr = ImageTexture.create_from_image(ex)
	U.PIX._proxima = INF
	U.PIX.fase = "pagar"
	await _print("13_pix_pagar")
	U.PIX.fechar()
