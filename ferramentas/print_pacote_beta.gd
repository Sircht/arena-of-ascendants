extends SceneTree
# Prints e quadros (GIF) do pacote beta tester, com conta de teste real:
#   XDG_DATA_HOME=/tmp/pb xvfb-run godot --path . --resolution 1600x900 -s res://ferramentas/print_pacote_beta.gd -- <pasta>
# Fluxo: Coleção sem o pacote (moldura bloqueada), concessão, equipar os 3 itens, hub, perfil,
# seleção, versus, fim de partida e sala LAN com moldura e adorno equipados.
const CONTA := "BetaTeste"
const COL := preload("res://nucleo/colecao.gd")
const UIH := preload("res://interface/ui_hub.gd")
var g
var out := "/tmp/pacote_beta"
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
	for i in range(12):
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
	g.hub_msg = ""
	g.hub_msg_t = 0.0


func _quadros(n: int, nome := "") -> void:
	for i in range(n):
		await process_frame
		if i % 3 == 0:
			await RenderingServer.frame_post_draw
			nq += 1
			root.get_texture().get_image().save_png("%s/quadros/pb_%04d.png" % [out, nq])
	if nome != "":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(nome + ".png"))
		print("print: ", nome)


func _rodar() -> void:
	await _abrir()
	# conta limpa: sem pacote, sem equipados
	g.prof["colecao"] = []
	g.prof["equip"] = {}
	g.prof["resgates"] = []
	g.prof["beta_tester"] = false
	g.prof["tester"] = []
	g.acc_title = ""
	g.accounts.set_title(CONTA, "")
	g.accounts.save_profile(CONTA, g.prof)
	# 1) Coleção sem equipar: moldura bloqueada, 7 categorias, campo de resgate no topo
	g.hub_tab = "colecao"
	UIH.COLECAO.categoria = "molduras"
	await _quadros(30, "01_colecao_sem_pacote")
	# 2) concede o pacote (o resgate de código tem print próprio: ferramentas/print_codigos.gd)
	COL.conceder_pacote_beta(g.prof)
	# 4) equipar os 3 itens pela Coleção
	g.hub_tab = "colecao"
	for cat in ["titulos", "molduras", "adornos"]:
		UIH.COLECAO.categoria = cat
		var lista: Array = UIH.D.itens(g, cat)
		var alvo: Dictionary = {}
		for it in lista:
			if str(it["id"]) in COL.ids_beta():
				alvo = it
		if alvo.is_empty():
			falhas.append("item beta sumiu da categoria " + cat)
		else:
			UIH.D.equipar(g, cat, alvo)
		await _quadros(18, "04_colecao_" + cat + "_equipado")
	var vis := COL.visual(g.prof)
	print("visual equipado: ", str(vis), " título: ", g.acc_title)
	if str(vis["moldura"]) == "" or str(vis["adorno"]) == "" or g.acc_title != "Pioneiro da Ascensão":
		falhas.append("equipar os 3 itens não refletiu no visual")
	# 5) hub (chip com moldura e adorno) e perfil completo
	g.hub_tab = "jogar"
	await _quadros(24, "05_hub_equipado")
	g.hub_tab = "perfil"
	await _quadros(24, "06_perfil_equipado")
	g.hub_tab = "config"
	await _quadros(24, "07_config_equipado")
	# 6) sala LAN: anfitrião com o pacote e um convidado sem nada
	g.hub_tab = "jogar"
	g.net.role = "host"
	g.net.players = {
		1: {"n": CONTA, "cls": "war", "title": g.acc_title, "lv": 7, "team": 0, "icone": str(vis["icone"]),
			"emote": "", "moldura": str(vis["moldura"]), "adorno": str(vis["adorno"])},
		2: {"n": "Amigo", "cls": "arc", "title": "", "lv": 3, "team": 1, "icone": "",
			"emote": "", "moldura": "", "adorno": ""}}
	g.net.order = [1, 2]
	g.net.lobby_mode = "1x1"
	g.lan_open = true
	await _quadros(24, "08_sala_lan")
	g.lan_open = false
	g.net.role = ""
	g.net.players = {}
	g.net.order = []
	# 7) seleção de herói: eu com o pacote, aliado e bot sem nada
	g.net.lobby_mode = "3x3"
	g.net.sel_estado = {"v": 1, "tempo": 25.0, "total": 30.0, "fechada": false, "inimigos": 3,
		"bloqueados": ["arc"], "jogadores": [
			{"id": 1, "n": CONTA, "team": 0, "icone": str(vis["icone"]), "moldura": str(vis["moldura"]),
				"adorno": str(vis["adorno"]), "lv": 7, "cls": "war", "estado": "escolhendo", "bot": false},
			{"id": 2, "n": "Amigo", "team": 0, "icone": "", "moldura": "", "adorno": "",
				"lv": 3, "cls": "arc", "estado": "confirmado", "bot": false},
			{"id": -1, "n": "Bram", "team": 0, "icone": "", "moldura": "", "adorno": "",
				"lv": 1, "cls": "", "estado": "escolhendo", "bot": true}]}
	g.state = "selecao"
	g.sync_telas()
	await _quadros(36, "09_selecao")
	# 8) versus contra bots: eu com o pacote
	g.state = "vs"
	g.ally_cls = []
	g.foe_cls = ["dk"]
	g.enemy_cls = "dk"
	g.sync_telas()
	g.tela_versus.t = 1.2
	await _quadros(24, "10_versus")
	# 9) fim de partida: boletim com eu equipado e aliado sem nada
	var fim := {"mapa": "Arena dos Anéis", "modo": "3x3", "caos": false, "mvp": 0, "lista": [
		{"id": 0, "nome": CONTA, "cls": "war", "heroi": "Valeron", "time": 0, "pontos": 3,
			"k": 9, "d": 1, "a": 4, "nota": 52000, "lugar": 1, "icone": str(vis["icone"]),
			"moldura": str(vis["moldura"]), "adorno": str(vis["adorno"])},
		{"id": 1, "nome": "Amigo", "cls": "arc", "heroi": "Lyra", "time": 0, "pontos": 3,
			"k": 5, "d": 2, "a": 1, "nota": 30000, "lugar": 1, "icone": "", "moldura": "", "adorno": ""},
		{"id": 2, "nome": "Rival", "cls": "dk", "heroi": "Nyxar", "time": 1, "pontos": 1,
			"k": 3, "d": 8, "a": 0, "nota": 61000, "lugar": 2, "icone": "", "moldura": "", "adorno": ""}]}
	g.state = "fim"
	g.sync_telas()
	g.tela_fim.abrir(fim, 0)
	g.tela_fim.t = 1.2
	await _quadros(24, "11_fim_partida")
	for x in falhas:
		print("PROBLEMA: ", x)
	print("FIM %d" % falhas.size())
	quit(falhas.size())
