extends SceneTree
# PROVA DOS CÓDIGOS PROMOCIONAIS com servidor de verdade: a janela admin gera um lote, o jogo resgata
# e as telas viram print. Quem liga o banco descartável e chama este arquivo é
# supabase/testes/provar_telas.py (endereço e logins de teste chegam por variável de ambiente).

const CONTA := "Saint"
const COD := preload("res://nucleo/codigos.gd")
const PREMIO := ["Arauto da Fênix", "Moldura Beta Tester", "Aura de Brasas"]
var out := OS.get_environment("PROVA_SAIDA")
var api := OS.get_environment("PROVA_API")
var g
var sem_rede := false
var falhas := 0


func _initialize() -> void:
	await process_frame
	var codigos: Array = await _admin()
	await _jogo(codigos)
	print("FIM ", falhas)
	quit(falhas)


func _conferir(ok: bool, nome: String) -> void:
	print("OK     " if ok else "FALHA  ", nome)
	falhas += int(not ok)


func _print(nome: String) -> void:
	for i in range(14):
		await process_frame
	while g != null and g.UIH.MINI.carregando():
		await process_frame
	if g != null:
		root.warp_mouse(Vector2(root.size) - Vector2.ONE)
		for i in range(4):
			await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(nome + ".png"))


func _esperar(pronto: Callable) -> void:
	var fim := Time.get_ticks_msec() + 15000
	while not pronto.call() and Time.get_ticks_msec() < fim:
		await process_frame


# ---------------------------------------------------------------- janela admin
# a janela admin abre em 1280x720 (ferramentas/codigos_admin/abrir.gd); o jogo volta para 1920x1080
func _tela_admin(sim: bool) -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED if sim else Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280, 720) if sim else Vector2i(1920, 1080)


func _admin() -> Array:
	_tela_admin(true)
	var j = load("res://ferramentas/codigos_admin/janela.gd").new()
	root.add_child(j)
	j.srv.base = api
	j.chave.text = "sb_publishable_teste"
	await j.conectar()
	_conferir("chave secreta" in j.status.text, "admin recusa a chave publica")
	j.chave.text = OS.get_environment("PROVA_ADMIN")
	await j.conectar()
	_conferir(j.status.text == "Conectado.", "admin conecta: " + j.status.text)
	j.nome.text = "Presente do adm"
	j.mensagem.text = "Um presente do adm para você. Obrigado por jogar!"
	j.quantidade.value = 5
	j.ouro.value = 150
	for grupo in j.itens.get_root().get_children():
		for f in grupo.get_children():
			if f.get_text(0) in PREMIO:
				f.set_checked(0, true)
				grupo.collapsed = false
	j._resumir()
	await _print("admin_1_novo_lote")
	await j.gerar()
	_conferir(j.novos.size() == 5 and j.bt_salvar.visible and j.bt_gerar.disabled, "admin gera o lote: " + j.status.text)
	await _print("admin_2_lote_gerado")
	var lista: Array = j.novos.map(func(c): return c["codigo"])
	_conferir(not j.salvar(ProjectSettings.globalize_path("res://codigos.csv")) and not FileAccess.file_exists("res://codigos.csv"), "admin nao salva dentro do projeto")
	_conferir(j.salvar(out.path_join("lote.csv")) and j.novos.is_empty(), "admin salva o arquivo uma vez")
	var csv := FileAccess.get_file_as_string(out.path_join("lote.csv"))
	_conferir(lista.all(func(c): return c in csv) and "150 de Prata" in csv, "arquivo tem os 5 codigos e o premio")
	DirAccess.remove_absolute(out.path_join("lote.csv"))
	j.lotes.get_root().get_child(0).select(0)
	await j.abrir_lote()
	j.codigos.get_root().get_child(4).select(0)
	await j.revogar(false)
	_conferir("1 código" in j.status.text, "admin revoga um codigo: " + j.status.text)
	j.queue_free()
	return lista


func _admin_depois() -> void:
	_tela_admin(true)
	g.visible = false
	g.ui_layer.visible = false
	var jogo = g
	g = null
	var j = load("res://ferramentas/codigos_admin/janela.gd").new()
	var camada := CanvasLayer.new()
	camada.layer = 100
	root.add_child(camada)
	camada.add_child(j)
	j.srv.base = api
	j.chave.text = OS.get_environment("PROVA_ADMIN")
	await j.conectar()
	j.lotes.get_root().get_child(0).select(0)
	await j.abrir_lote()
	_conferir(j.codigos.get_root().get_child(0).get_text(1) == "Usado" and j.codigos.get_root().get_child(0).get_text(2) == CONTA, "admin mostra quem usou")
	await _print("admin_3_estados")
	g = jogo


# ---------------------------------------------------------------- jogo
# mesmo formato de nucleo/supabase_cliente.gd, apontando para o banco descartável
func _transporte(metodo: String, caminho: String, corpo: Dictionary, _aut: bool) -> Dictionary:
	if sem_rede or not caminho.begins_with("/rest/v1/"):
		return {"codigo": 0, "dados": {}}
	var http := HTTPRequest.new()
	root.add_child(http)
	var cab := PackedStringArray(["Authorization: Bearer " + str(g.supabase.sessao["access_token"]), "Content-Type: application/json",
		"Prefer: resolution=merge-duplicates,return=representation"])
	http.request(api + caminho.trim_prefix("/rest/v1"), cab, {"GET": 0, "POST": 2, "PATCH": 8}[metodo], "" if corpo.is_empty() else JSON.stringify(corpo))
	var r: Array = await http.request_completed
	http.queue_free()
	var js := JSON.new()
	return {"codigo": int(r[1]), "dados": js.data if js.parse(r[3].get_string_from_utf8()) == OK else {}}


func _resgatar(codigo: String) -> void:
	var U = g.UIH
	U.CAMPOS.de(g, "codigo").text = codigo
	for i in range(3):
		await process_frame
	U.click(g, U.CODIGO.botao_rect(U.ABA_CODIGO.painel_rect()).get_center())
	await _esperar(func(): return not COD.ocupado and not U.CODIGO.retorno.is_empty())


func _jogo(codigos: Array) -> void:
	_tela_admin(false)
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
	g.UIH.set_tab(g, "codigo")
	var P = g.UIH.CODIGO
	var ouro := int(g.prof["gold"])
	P.retorno = {}
	g.UIH.CAMPOS.de(g, "codigo").text = "XXXX-XXXX-XXXX-XXXX"
	await _print("jogo_1_campo")
	COD.ocupado = true
	await _print("jogo_2_conferindo")
	COD.ocupado = false
	await _resgatar("XXXX-XXXX-XXXX-XXXX")
	_conferir(P.retorno["motivo"] == "invalido", "codigo inventado: " + P.mensagem(P.retorno))
	await _print("jogo_3_erro")
	await _resgatar(codigos[4])
	_conferir(P.retorno["motivo"] == "invalido", "codigo revogado da o mesmo erro")
	sem_rede = true
	await _resgatar(codigos[0])
	_conferir(P.retorno["motivo"] == "rede" and int(g.prof["gold"]) == ouro, "sem rede nao entrega nada")
	sem_rede = false
	await _resgatar(codigos[0].to_lower())
	_conferir(P.retorno["ok"] and int(g.prof["gold"]) == ouro + 150 and "moldura_beta_tester" in g.prof["colecao"]
		and "skin_solenne_fenix" in g.prof["colecao"], "resgate entrou no jogo aberto, com a skin do presente")
	_conferir(P.mensagem_presente(P.retorno["recompensa"]).contains("presente do adm"), "recado do adm aparece no sucesso")
	await _print("jogo_4_sucesso")
	await _esperar(func(): return int(g.supabase.perfil.get("versao", 0)) >= 3)
	_conferir(int(g.supabase.perfil["progresso"].get("gold", 0)) == ouro + 150, "conta online com o mesmo ouro, sem conflito de versao")
	await _resgatar(codigos[0])
	_conferir(P.retorno["motivo"] == "ja_seu" and int(g.prof["gold"]) == ouro + 150, "segunda vez: " + P.mensagem(P.retorno))
	g.UIH.set_tab(g, "colecao")
	g.UIH.COLECAO.categoria = "molduras"
	_conferir(g.UIH.D.itens(g, "molduras").any(func(x): return x["id"] == "moldura_beta_tester" and x["tem"]), "Colecao mostra a moldura desbloqueada")
	await _print("jogo_5_colecao")
	# este PC perdeu o progresso: ao entrar no hub o recibo repõe o prêmio, uma vez só
	g.prof["entregas_codigo"] = []
	g.prof["colecao"] = []
	g.prof["gold"] = ouro
	await COD.repor(g)
	await COD.repor(g)
	_conferir(int(g.prof["gold"]) == ouro + 150 and "moldura_beta_tester" in g.prof["colecao"], "recibo repoe o premio uma vez")
	g.UIH.set_tab(g, "codigo")
	for i in range(4):
		await _resgatar("XXXX-XXXX-XXXX-XXXX")
	_conferir(P.retorno["motivo"] == "bloqueado", "chute bloqueado: " + P.mensagem(P.retorno))
	await _print("jogo_6_bloqueado")
	await _admin_depois()
