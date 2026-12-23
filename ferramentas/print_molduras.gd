extends SceneTree
# Prints das molduras (todas) e dos adornos de nome Beta e Primeira Luz, com conta de teste local:
#   XDG_DATA_HOME=/tmp/pb xvfb-run -s "-screen 0 1600x900x24" godot --path . --resolution 1600x900 -s res://ferramentas/print_molduras.gd -- <pasta>
# Fluxo: Coleção sem os pacotes, equipar cada um, perfil, prova de leitura em 24/32/48 px,
# seleção, versus e fim de partida.
const CONTA := "BetaTeste"
const COL := preload("res://nucleo/colecao.gd")
const UIH := preload("res://interface/ui_hub.gd")
var g
var out := "/tmp/molduras"
var falhas: Array = []


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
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
	if nome != "":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(nome + ".png"))
		print("print: ", nome)


func _equipar(cat: String, id: String) -> void:
	for it in UIH.D.itens(g, cat):
		if str(it["id"]) == id:
			UIH.D.equipar(g, cat, it)
			return
	falhas.append("%s sumiu da categoria %s" % [id, cat])


# Prova de leitura: cada moldura em 24, 32 e 48 px de tela, lado a lado, a mesma imagem
# ampliada 4x sem suavizar e a versão grande. Usa o mesmo desenho do jogo (UI.avatar_moldura);
# aqui o tamanho pedido é o da moldura inteira.
func _leitura() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 100
	root.add_child(camada)
	var tela := TelaLeitura.new()
	tela.g = g
	tela.escala = root.get_final_transform().get_scale().x
	tela.scale = Vector2.ONE / tela.escala
	camada.add_child(tela)
	await _quadros(6)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	for i in tela.IDS.size():
		var o: Vector2 = tela.canto(i)
		var px := int(o.x)
		var x := int(o.x)
		for t in tela.TAMS:
			var rec := img.get_region(Rect2i(x, int(o.y) + 34, t, t))
			rec.resize(t * 4, t * 4, Image.INTERPOLATE_NEAREST)
			img.blit_rect(rec, Rect2i(0, 0, t * 4, t * 4), Vector2i(px, int(o.y) + 112))
			px += t * 4 + 12
			x += t + 40
	img.save_png(out.path_join("04_leitura_24_32_48.png"))
	camada.queue_free()


class TelaLeitura extends Node2D:
	const TAMS := [24, 32, 48]
	const IDS := ["moldura_beta_tester", "moldura_primeira_luz", "moldura_gelo_eterno", "moldura_lua_crescente", "moldura_pedra_viva", "moldura_chama"]
	const HEROIS := ["war", "war", "mag", "ves", "brom", "vorana"]
	var g
	var escala := 1.0
	var ORDER: Array:
		get: return g.ORDER
	func ui_tex(p: String) -> Texture2D: return g.ui_tex(p)
	func canto(i: int) -> Vector2: return Vector2(20 + (i % 2) * 800, 8 + (i / 2) * 298)
	func _moldura(i: int, r: Rect2) -> void:
		var fo := float(COL.item_exclusivo(IDS[i]).get("folga", 1.0))
		g.UI.avatar_moldura(self, "", HEROIS[i], Rect2(r.get_center() - r.size / fo * 0.5, r.size / fo), IDS[i])
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 1600, 900), Color("0a1842"))
		for i in IDS.size():
			var o := canto(i)
			g.UI.text(self, str(COL.item_exclusivo(IDS[i])["nome_curto"]), o + Vector2(0, 20), 18, Color.WHITE)
			var x := o.x
			for t in TAMS:
				_moldura(i, Rect2(x, o.y + 34, t, t))
				g.UI.text(self, "%d px" % t, Vector2(x, o.y + 102), 14, Color.WHITE)
				x += t + 40
			_moldura(i, Rect2(o.x + 480, o.y + 2, 290, 290))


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
	# 1) Coleção sem os pacotes: os itens aparecem bloqueados
	g.hub_tab = "colecao"
	UIH.COLECAO.categoria = "molduras"
	await _quadros(30, "01_molduras_bloqueadas")
	COL.conceder_pacote_beta(g.prof)
	COL.compras(g.prof).append("skin_atlas_alpha")   # o prêmio da carta Primeira Luz
	# 2) equipa pela Coleção: primeiro a Primeira Luz, por último o Beta (fica para as outras telas)
	for par in [["primeira_luz", "moldura_primeira_luz", "adorno_primeira_luz"], ["beta", "moldura_beta_tester", "adorno_nome_beta"]]:
		_equipar("molduras", par[1])
		_equipar("adornos", par[2])
		for cat in ["molduras", "adornos"]:
			g.hub_tab = "colecao"
			UIH.COLECAO.categoria = cat
			await _quadros(24, "02_%s_%s" % [cat, par[0]])
		g.hub_tab = "perfil"
		await _quadros(24, "03_perfil_" + par[0])
	var vis := COL.visual(g.prof)
	if str(vis["moldura"]) != "moldura_beta_tester" or str(vis["adorno"]) != "adorno_nome_beta":
		falhas.append("equipar não refletiu no visual: " + str(vis))
	await _leitura()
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
