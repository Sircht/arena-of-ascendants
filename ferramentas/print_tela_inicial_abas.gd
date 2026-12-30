extends SceneTree
# PRINTS DO HUB: todas as abas, o detalhe da Coleção, as pesquisas e o Correio, em tela inteira.
# Uso: xvfb-run godot --path . --resolution 1920x1080 -s res://ferramentas/print_tela_inicial_abas.gd -- <pasta> [pt|en] [filtro]
# Usa uma conta de teste local. O Correio passa pelo código de verdade (nucleo/correio.gd), mas a
# resposta do servidor é simulada aqui, no formato de supabase/correio.sql.

const CONTA := "Saint"
const SENHA := "senha12345"
var g
var out := "user://prints-abas"
var idioma := "pt"
var filtro := ""
var caixa: Array = []       # cartas do servidor simulado


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out = args[0]
	if args.size() > 1: idioma = args[1]
	if args.size() > 2: filtro = args[2]
	DirAccess.make_dir_recursive_absolute(out)
	_rodar()


func _salvar(nome: String) -> void:
	if filtro != "" and not nome.contains(filtro):
		return
	root.warp_mouse(Vector2(root.size) - Vector2.ONE)     # fora dos botões, para nada sair aceso
	for i in range(12): await process_frame
	while g.state == "hub" and g.UIH.MINI.carregando():   # espera a arte que ainda está chegando
		await process_frame
	g.hub_msg_t = 0.0
	for i in range(6): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(nome + ".png"))
	print("print: ", nome)


# servidor simulado: mesma resposta do Supabase para listar, marcar como lida e resgatar
func _servidor(metodo: String, caminho: String, corpo: Dictionary, _aut: bool) -> Dictionary:
	if metodo == "GET" and "/correio?" in caminho:
		return {"codigo": 200, "dados": caixa.duplicate(true)}
	if metodo == "PATCH" and "/correio?" in caminho:
		caixa[0]["lido"] = true
		return {"codigo": 200, "dados": []}
	if "resgatar_correio" in caminho:
		var livre: bool = caixa[0]["resgatado_em"] == null and str(corpo.get("p_id", "")) == str(caixa[0]["id"])
		if livre:
			caixa[0]["resgatado_em"] = Time.get_datetime_string_from_system(true)
		return {"codigo": 200, "dados": caixa[0]["recompensas"] if livre else null}
	return {"codigo": 0, "dados": {}}


func _conta() -> void:
	var acc = g.accounts
	if not acc.exists(CONTA):
		acc.register(CONTA, SENHA, SENHA)
	var herois := ["atlas", "war", "atlas", "mag", "atlas", "arc", "war", "atlas"]
	for i in range(herois.size() if acc.get_history(CONTA).is_empty() else 0):
		acc.record_match(CONTA, {"hero": herois[i], "win": i % 3 != 1, "left": false, "mode": "ffa", "vs": "bots", "diff": 1,
			"k": 4 + i % 5, "d": 2 + i % 3, "a": 3 + i % 4, "dmg": 4200 + i * 310, "dur": 320 + i * 17, "score": "", "st": {"partidas": 1, "abates": 4 + i % 5}})
	g.acc_name = CONTA
	g.acc_title = ""
	g.my_cls = "atlas"
	caixa = [{"id": "00000000-0000-0000-0000-000000000001", "titulo": "Primeira Luz", "corpo": "", "recompensas": {"skins": ["skin_atlas_alpha"]},
		"lido": false, "resgatado_em": null, "expira_em": null, "criado_em": Time.get_datetime_string_from_system(true)}]
	g.supabase.transporte = _servidor
	g.supabase.sessao = {"access_token": "teste", "user_id": "teste"}


func _aba(id: String) -> void:
	g.UIH.set_tab(g, id)


func _clicar(r: Rect2) -> void:
	g.UIH.click(g, r.get_center())
	await process_frame


func _rodar() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	for i in range(10): await process_frame
	g.settings["idioma"] = idioma
	g.UI.IDIOMA.definir(idioma)
	g.state = "login"
	g.sync_text_inputs()
	await _salvar("login")
	_conta()
	g.go_hub()
	for aba in ["jogar", "herois", "missoes", "colecao", "loja"]:
		_aba(aba)
		await _salvar("aba_" + aba)
	var U = g.UIH
	_aba("herois")
	U.CAMPOS.de(g, "herois").text = "ly"
	await _salvar("interacao_personagens_pesquisa")
	U.CAMPOS.de(g, "herois").text = "xyz"
	await _salvar("interacao_personagens_nada")
	U.CAMPOS.limpar(g, "herois")
	U.PERSONAGENS.abrir_skill(g, 4)
	await _salvar("interacao_personagens_habilidade")
	for ficha in ["historia", "voce"]:
		U.PERSONAGENS.skill_aberta = -1
		U.PERSONAGENS.aba_interna = ficha
		await _salvar("interacao_personagens_" + ficha)
	U.PERSONAGENS.aba_interna = "habilidades"
	U.PERSONAGENS.pick_hero(g, "war")
	await _salvar("interacao_personagens_valeron")
	U.PERSONAGENS.animado = true
	await _salvar("interacao_personagens_animacao")
	U.PERSONAGENS.pick_hero(g, "aion")
	await _salvar("interacao_personagens_aion")
	# Correio: não lida, aberta e resgatada
	_aba("jogar")
	U.CORREIO.abrir(g)
	await _salvar("correio_nao_lida")
	await _clicar(U.CORREIO.linha_rect(0))
	await _salvar("correio_primeira_luz")
	await _clicar(U.CORREIO.resgatar_rect())
	await _salvar("correio_resgatada")
	U.CORREIO.aberto = false
	# Coleção: filtro, detalhe, fileira, equipar e volta para a grade
	_aba("colecao")
	U.CAMPOS.de(g, "colecao").text = "a"
	await _salvar("interacao_colecao_busca_filtro")
	U.COLECAO.limpar_filtros(g)
	U.DETALHE.abrir(g, "skins", U.COLECAO.lista(g)[0])
	await _salvar("interacao_colecao_detalhe")
	await _clicar(U.DETALHE.seta_rect(-1))
	await _salvar("interacao_colecao_carrossel")
	await _clicar(U.DETALHE.seta_rect(1))
	await _clicar(U.DETALHE.botao_rect())
	await _salvar("interacao_colecao_equipar")
	await _clicar(U.DETALHE.fechar_rect())
	await _salvar("interacao_colecao_fechar")
	U.DETALHE.abrir(g, "skins", U.COLECAO.lista(g).filter(func(x): return x["id"] == "original_arc")[0])
	await _salvar("interacao_colecao_detalhe_lyra")
	U.DETALHE.fechar()
	for cat in ["titulos", "molduras", "icones", "adornos", "emotes", "mercado"]:
		U.COLECAO.categoria = cat
		await _salvar("colecao_" + cat)
		if cat in ["titulos", "icones"]:
			U.DETALHE.abrir(g, cat, U.COLECAO.lista(g)[1])
			await _salvar("colecao_detalhe_" + cat)
			U.DETALHE.fechar()
	U.COLECAO.categoria = "skins"
	_aba("loja")
	U.LOJA.vista = "mercado"
	await _salvar("loja_mercado")
	U.LOJA.vista = "rotacao"
	U.LOJA.secao = "gold"
	await _salvar("loja_gold")
	U.LOJA.secao = "prata"
	for aba in ["perfil", "conquistas", "codigo", "config"]:
		_aba(aba)
		await _salvar("aba_" + aba)
	_aba("jogar")
	U.AMIGOS.abrir(g)
	await _salvar("painel_amigos")
	U.AMIGOS.aberto = false
	g.logout_confirm = true
	await _salvar("painel_sair")
	g.logout_confirm = false
	g.open_settings()
	await _salvar("painel_engrenagem")
	g.pause_open = false
	g.lan_open = true
	await _salvar("sala_personalizada")
	g.lan_open = false
	quit(0)
