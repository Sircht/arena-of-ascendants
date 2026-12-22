extends RefCounted
# Abas COLEÇÃO e LOJA (rotação diária e semanal) do hub, e o painel de ouro do fim de partida.
# A lógica (catálogo, rotação, compra, equipar, ouro) fica em nucleo/colecao.gd; aqui só desenho
# e clique. A LOJA continua a ter o MERCADO de antes (interface/ui_city.gd -> draw_shop) num botão.

const UI := preload("res://interface/ui.gd")
const COL := preload("res://nucleo/colecao.gd")
const UIHE := preload("res://interface/ui_heroes.gd")
const SPL := preload("res://interface/splash.gd")
static var detalhe_idx := -1
const GOLD := Color(0.94, 0.7, 0.29)
const CREAM := Color(0.95, 0.9, 0.8)
const DIM := Color(0.66, 0.68, 0.78)

static var vista_loja := "rotacao"      # "rotacao" ou "mercado"
static var categoria := "skins"
static var pagina := 0
static var painel_ouro := false         # painel do fim de partida aberto no hub
static var resgate_msg := ""            # retorno do último resgate (só nas Configurações)
static var filtro := "todos"            # todos, desbloqueados, bloqueados ou equipado
static var raridade_filtro := ""        # "" = todas as raridades
static var ordem := "padrao"            # padrao, nome ou raridade
static var resgate_ok := false
const POR_PAGINA := 16


# ---------------------------------------------------------------- utilidades
static func _herois(g) -> Dictionary:
	var out := {}
	for c in g.ORDER:
		out[c] = str(g.BAL.get(c, {}).get("heroi", c))
	return out


static func _salvar(g) -> void:
	if g.accounts != null and g.acc_name != "":
		g.accounts.save_profile(g.acc_name, g.prof)


static func _toast(g, s: String, bom: bool) -> void:
	g.hub_msg = s
	g.hub_msg_t = 3.0
	g.sfx.play("lockin" if bom else "block", -4.0)


static func _botao(g, r: Rect2, label: String, mp: Vector2, on: bool = false, size: int = 12, ativo: bool = true) -> void:
	var hov := r.has_point(mp) and ativo
	if on:
		UI.panel_bg(g, r, Color(0.98, 0.76, 0.34), Color(0.74, 0.4, 0.12))
	else:
		g.draw_rect(r, Color(0.16, 0.12, 0.1) if hov else Color(0.07, 0.06, 0.08))
	g.draw_rect(r, Color(1, 0.92, 0.65) if on else (GOLD if hov else Color(0.4, 0.33, 0.25) if ativo else Color(0.25, 0.22, 0.2)), false, 1.5)
	UI.text(g, label, Vector2(r.position.x, r.position.y + r.size.y * 0.5 + size * 0.36), size,
		Color(0.18, 0.07, 0.02) if on else (Color(0.92, 0.88, 0.82) if ativo else Color(0.5, 0.48, 0.46)), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, on)


static func saldo(g, pos: Vector2) -> void:
	var r := Rect2(pos, Vector2(150, 26))
	g.draw_rect(r, Color(0.08, 0.06, 0.04, 0.95))
	g.draw_rect(r, GOLD, false, 1.5)
	g.draw_circle(r.position + Vector2(14, 13), 7.0, GOLD)
	g.draw_circle(r.position + Vector2(14, 13), 4.0, Color(0.75, 0.5, 0.15))
	UI.text(g, "%d de ouro" % int(g.prof.get("gold", 0)), Vector2(r.position.x + 26, r.position.y + 18), 13, CREAM, HORIZONTAL_ALIGNMENT_LEFT, 120.0, true)


static func _tempo(s: int) -> String:
	var d := s / 86400
	var h := (s % 86400) / 3600
	var m := (s % 3600) / 60
	return ("%dd %dh" % [d, h]) if d > 0 else ("%dh %02dm" % [h, m])


# ---------------------------------------------------------------- LOJA
const LOJA := Rect2(40, 92, 880, 470)

static func aba_rect(i: int) -> Rect2:
	return Rect2(LOJA.position.x + 20 + i * 124, LOJA.position.y + 14, 116, 26)

static func card_dia(i: int) -> Rect2:
	return Rect2(LOJA.position.x + 20 + i * 212, LOJA.position.y + 76, 200, 182)

static func card_semana(i: int) -> Rect2:
	return Rect2(LOJA.position.x + 20 + i * 424, LOJA.position.y + 296, 412, 158)

static func botao_compra(r: Rect2) -> Rect2:
	return Rect2(r.end.x - 112, r.end.y - 34, 100, 26)


static func draw_loja(g, mp: Vector2) -> void:
	UI.panel_bg(g, LOJA)
	UI.deco_frame(g, LOJA)
	_botao(g, aba_rect(0), "ROTAÇÃO", mp, vista_loja == "rotacao")
	_botao(g, aba_rect(1), "MERCADO", mp, vista_loja == "mercado")
	_botao(g, aba_rect(2), "VER COLEÇÃO", mp, false, 11)
	saldo(g, Vector2(LOJA.end.x - 170, LOJA.position.y + 14))
	if vista_loja == "mercado":
		g.UIH.UICITY.draw_shop(g, mp)
		return
	var lj := COL.loja()
	UI.text(g, "OFERTAS DO DIA", Vector2(LOJA.position.x + 22, LOJA.position.y + 66), 15, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	UI.text(g, "renova em " + _tempo(int(lj["faltam_dia_s"])), Vector2(LOJA.position.x + 180, LOJA.position.y + 66), 11, DIM)
	for i in range(lj["diaria"].size()):
		_card(g, card_dia(i), COL.item(lj["diaria"][i]), mp, false)
	UI.text(g, "DESTAQUES DA SEMANA", Vector2(LOJA.position.x + 22, LOJA.position.y + 286), 15, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	UI.text(g, "renova em " + _tempo(int(lj["faltam_semana_s"])), Vector2(LOJA.position.x + 240, LOJA.position.y + 286), 11, DIM)
	for i in range(lj["semanal"].size()):
		_card(g, card_semana(i), COL.item(lj["semanal"][i]), mp, true)
	UI.text(g, "Só ouro do jogo. Ouro vem das partidas (Caos e Ascensão pagam mais com vitória, abates e assistências).",
		Vector2(LOJA.position.x, LOJA.end.y - 6), 10, DIM, HORIZONTAL_ALIGNMENT_CENTER, LOJA.size.x)


static func _card(g, r: Rect2, it: Dictionary, mp: Vector2, grande: bool) -> void:
	if it.is_empty():
		return
	var cor := COL.cor_raridade(str(it["raridade"]))
	g.draw_rect(r, Color(0.06, 0.05, 0.07, 0.96))
	g.draw_rect(Rect2(r.position, Vector2(r.size.x, 4)), cor)
	g.draw_rect(r, Color(cor, 0.85), false, 1.5)
	var tem := COL.possui(g.prof, str(it["id"]))
	var nome_r: String = str(COL.raridade(str(it["raridade"])).get("nome", "")).to_upper()
	UI.text(g, nome_r, Vector2(r.position.x + 10, r.position.y + 20), 10, cor, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	UI.text(g, "IMAGEM DE PERFIL" if it["tipo"] == "icone" else "TÍTULO", Vector2(r.position.x, r.position.y + 20), 9, DIM, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 10)
	if it["tipo"] == "icone":
		var lado := 96.0 if not grande else 104.0
		var ar := Rect2(r.position.x + (r.size.x - lado) * 0.5 if not grande else r.position.x + 14, r.position.y + 28, lado, lado)
		UI.avatar(g, str(it["id"]), "war", ar)
		UI.text(g, str(it["nome"]), Vector2(r.position.x + 10 if not grande else ar.end.x + 16, r.position.y + (142 if not grande else 70)), 13, CREAM,
			HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 20, true)
	else:
		UI.text(g, "<%s>" % it["nome"], Vector2(r.position.x + 8, r.position.y + (84 if not grande else 80)), 18 if grande else 15, Color(0.98, 0.86, 0.5),
			HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 16, true)
	var b := botao_compra(r)
	if tem:
		g.draw_rect(b, Color(0.12, 0.3, 0.16))
		g.draw_rect(b, Color(0.45, 0.9, 0.55), false, 1.5)
		UI.text(g, "ADQUIRIDO", Vector2(b.position.x, b.position.y + 17), 11, Color(0.75, 1, 0.8), HORIZONTAL_ALIGNMENT_CENTER, b.size.x, true)
	else:
		var pode := int(g.prof.get("gold", 0)) >= int(it["preco"])
		_botao(g, b, "%d ouro" % int(it["preco"]), mp, false, 12, pode)


static func click_loja(g, mp: Vector2) -> bool:
	if aba_rect(0).has_point(mp):
		vista_loja = "rotacao"
		g.sfx.play("click")
		return true
	if aba_rect(1).has_point(mp):
		vista_loja = "mercado"
		g.sfx.play("click")
		return true
	if aba_rect(2).has_point(mp):
		g.UIH.set_tab(g, "colecao")
		g.sfx.play("click")
		return true
	if vista_loja == "mercado":
		return false
	var lj := COL.loja()
	var alvos: Array = []
	for i in range(lj["diaria"].size()):
		alvos.append([card_dia(i), lj["diaria"][i]])
	for i in range(lj["semanal"].size()):
		alvos.append([card_semana(i), lj["semanal"][i]])
	for a in alvos:
		if botao_compra(a[0]).has_point(mp):
			comprar(g, str(a[1]))
			return true
	return true


static func comprar(g, id: String) -> Dictionary:
	var r := COL.comprar(g.prof, id)
	if r["ok"]:
		var num := COL.garantir_numero_pioneiro(g.prof, g.acc_name)
		if num > 0:
			resgate_msg += " Pioneiro nº %d." % num
		_salvar(g)
		g.TEL.ev(g, "loja_compra", {"item": id, "gold": int(g.prof.get("gold", 0))})
	_toast(g, str(r["msg"]), bool(r["ok"]))
	return r


# ---------------------------------------------------------------- COLEÇÃO
const COLE := Rect2(40, 92, 880, 470)

static func cat_rect(i: int) -> Rect2:
	# 7 categorias em 34 px cada: a última termina antes da prévia EQUIPADO, sem sobrepor
	return Rect2(COLE.position.x + 14, COLE.position.y + 48 + i * 34, 170, 30)

static func cel_rect(k: int) -> Rect2:
	return Rect2(COLE.position.x + 200 + (k % 4) * 168, COLE.position.y + 80 + int(k / 4) * 84, 160, 80)

static func pag_rect(d: int) -> Rect2:
	return Rect2(COLE.position.x + 200 + (0 if d < 0 else 620), COLE.end.y - 34, 46, 24)

static func ir_loja_rect() -> Rect2:
	return Rect2(COLE.position.x + 14, COLE.end.y - 40, 170, 28)


const FILTROS := ["todos", "desbloqueados", "bloqueados", "equipado"]
const FILTRO_NOME := {"todos": "TODOS", "desbloqueados": "DESBLOQUEADOS", "bloqueados": "BLOQUEADOS", "equipado": "EQUIPADO"}
const RARIDADES_FILTRO := ["", "comum", "raro", "epico", "lendario"]
const ORDENS := ["padrao", "nome", "raridade"]
const ORDEM_NOME := {"padrao": "Padrão", "nome": "Nome", "raridade": "Raridade"}


## Barra de filtros: 4 estados, raridade (clique gira), ordem (clique gira) e limpar.
static func filtro_rect(i: int) -> Rect2:
	var larguras := [62.0, 108.0, 94.0, 80.0, 128.0, 104.0, 68.0]
	var x := COLE.position.x + 200.0
	for j in range(i):
		x += larguras[j] + 4.0
	return Rect2(x, COLE.position.y + 48, larguras[i], 24)


static func busca_campo() -> Rect2:
	return Rect2(COLE.position.x + 200, COLE.position.y + 14, 300, 26)


static func _desenhar_filtros(g, mp: Vector2) -> void:
	for i in range(FILTROS.size()):
		_botao(g, filtro_rect(i), FILTRO_NOME[FILTROS[i]], mp, filtro == FILTROS[i], 10)
	var nome_rar: String = "Todas" if raridade_filtro == "" else str(COL.raridade(raridade_filtro).get("nome", raridade_filtro))
	_botao(g, filtro_rect(4), "Raridade: " + nome_rar, mp, raridade_filtro != "", 10)
	_botao(g, filtro_rect(5), "Ordem: " + ORDEM_NOME[ordem], mp, ordem != "padrao", 10)
	_botao(g, filtro_rect(6), "LIMPAR", mp, false, 10)


static func draw_colecao(g, mp: Vector2) -> void:
	UI.panel_bg(g, COLE)
	UI.deco_frame(g, COLE)
	UI.text(g, "COLEÇÃO", Vector2(COLE.position.x + 18, COLE.position.y + 32), 20, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	saldo(g, Vector2(COLE.end.x - 170, COLE.position.y + 14))
	_desenhar_filtros(g, mp)
	for i in range(COL.CATEGORIAS.size()):
		var c: String = COL.CATEGORIAS[i]
		_botao(g, cat_rect(i), COL.NOME_CATEGORIA[c], mp, categoria == c, 12)
	# o que está equipado agora (é isto que os outros veem)
	var eq := COL.visual(g.prof)
	var pr := Rect2(COLE.position.x + 14, COLE.position.y + 292, 170, 128)
	g.draw_rect(pr, Color(0.05, 0.05, 0.07, 0.9))
	g.draw_rect(pr, Color(0.4, 0.33, 0.25), false, 1.0)
	UI.text(g, "EQUIPADO", Vector2(pr.position.x + 8, pr.position.y + 16), 10, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	# foto com a moldura equipada por cima, nome sobre o adorno e título (arte se for o beta)
	UI.avatar_moldura(g, str(eq["icone"]), g.my_cls, Rect2(pr.position.x + 8, pr.position.y + 24, 52, 52), str(eq["moldura"]))
	var adorno := str(eq["adorno"])
	if adorno != "":
		UI.adorno_atras(g, adorno, Rect2(pr.position.x + 62, pr.position.y + 30, 104, 24))
		UI.text(g, g.acc_name, Vector2(pr.position.x + 74, pr.position.y + 46), 10, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 80.0, true)
	else:
		UI.text(g, g.acc_name, Vector2(pr.position.x + 68, pr.position.y + 40), 12, CREAM, HORIZONTAL_ALIGNMENT_LEFT, 96.0, true)
	var tit_beta := COL.item_beta("tit_pioneiro_ascensao")
	if g.acc_title != "" and g.acc_title == str(tit_beta.get("nome", "")):
		UI.arte_item(g, "tit_pioneiro_ascensao", Rect2(pr.position.x + 66, pr.position.y + 68, 96, 26))
	else:
		UI.text(g, ("<%s>" % g.acc_title) if g.acc_title != "" else "sem título", Vector2(pr.position.x + 68, pr.position.y + 62), 10, Color(0.95, 0.85, 0.5), HORIZONTAL_ALIGNMENT_LEFT, 98.0)
	var em := COL.texto_emote(str(eq["emote"]))
	UI.text(g, "Emote (T): " + (em if em != "" else "nenhum"), Vector2(pr.position.x + 8, pr.position.y + 96), 10, DIM, HORIZONTAL_ALIGNMENT_LEFT, 156.0)
	var num_pioneiro := numero_pioneiro(g)
	var extras: Array = []
	if num_pioneiro > 0:
		extras.append("Pioneiro nº %d" % num_pioneiro)
	if str(eq["moldura"]) != "":
		extras.append("Moldura")
	if adorno != "":
		extras.append("Adorno BETA")
	UI.text(g, " + ".join(extras) if not extras.is_empty() else "Sem moldura nem adorno", Vector2(pr.position.x + 8, pr.position.y + 112), 9, DIM, HORIZONTAL_ALIGNMENT_LEFT, 156.0)
	_botao(g, ir_loja_rect(), "IR PARA A LOJA", mp, false, 11)
	var lista := COL.itens(g.prof, categoria, g.acc_name, _herois(g), g.acc_title)
	var tem := lista.filter(func(x): return x["tem"]).size()
	var busca := ""
	if g.city.has("busca_colecao_le") and is_instance_valid(g.city["busca_colecao_le"]):
		busca = g.city["busca_colecao_le"].text
	var filtrada := COL.filtrar(lista, busca, filtro, raridade_filtro, ordem)
	UI.text(g, "%d de %d desbloqueados" % [tem, lista.size()], Vector2(COLE.position.x + 552, COLE.position.y + 32), 11, DIM)
	if lista.is_empty():
		UI.text(g, "Ainda não há %s no jogo." % COL.NOME_CATEGORIA[categoria].to_lower(), Vector2(COLE.position.x + 200, COLE.position.y + 200), 16, CREAM, HORIZONTAL_ALIGNMENT_CENTER, 660.0, true)
		UI.text(g, "A categoria já está pronta: quando houver conteúdo, aparece aqui para equipar.", Vector2(COLE.position.x + 200, COLE.position.y + 224), 12, DIM, HORIZONTAL_ALIGNMENT_CENTER, 660.0)
		return
	if filtrada.is_empty():
		UI.text(g, "Nada encontrado com essa pesquisa e esses filtros.", Vector2(COLE.position.x + 200, COLE.position.y + 200), 15, CREAM, HORIZONTAL_ALIGNMENT_CENTER, 660.0, true)
		UI.text(g, "Aperte LIMPAR para ver a categoria inteira de novo.", Vector2(COLE.position.x + 200, COLE.position.y + 224), 12, DIM, HORIZONTAL_ALIGNMENT_CENTER, 660.0)
	var paginas := maxi(1, ceili(filtrada.size() / float(POR_PAGINA)))
	pagina = clampi(pagina, 0, paginas - 1)
	for k in range(POR_PAGINA):
		var i := pagina * POR_PAGINA + k
		if i >= filtrada.size():
			break
		_celula(g, cel_rect(k), filtrada[i], mp)
	_botao(g, pag_rect(-1), "<", mp, false, 14, pagina > 0)
	_botao(g, pag_rect(1), ">", mp, false, 14, pagina < paginas - 1)
	UI.text(g, "página %d de %d  ·  %d resultados" % [pagina + 1, paginas, filtrada.size()], Vector2(COLE.position.x + 260, COLE.end.y - 16), 11, DIM, HORIZONTAL_ALIGNMENT_CENTER, 560.0)
	draw_detalhe(g, mp)


static func _celula(g, r: Rect2, it: Dictionary, mp: Vector2) -> void:
	var cor := COL.cor_raridade(str(it.get("raridade", "comum")))
	var hov: bool = r.has_point(mp) and it["tem"]
	g.draw_rect(r, Color(0.1, 0.08, 0.08, 0.95) if hov else Color(0.06, 0.05, 0.07, 0.95))
	g.draw_rect(Rect2(r.position, Vector2(3, r.size.y)), cor if it["tem"] else Color(0.3, 0.3, 0.32))
	g.draw_rect(r, GOLD if it.get("equipado", false) else (Color(cor, 0.6) if it["tem"] else Color(0.25, 0.23, 0.24)), false, 2.0 if it.get("equipado", false) else 1.0)
	var x := r.position.x + 8
	if categoria == "icones":
		UI.avatar(g, str(it["id"]), str(it.get("heroi", "war")), Rect2(x, r.position.y + 8, 44, 44), not it["tem"])
		x += 50
	elif str(it.get("arte", "")) != "":
		# miniatura da arte do item (moldura, título beta, adorno de nome)
		var larg := 44.0 if categoria == "molduras" else (86.0 if categoria == "adornos" else 62.0)
		UI.arte_item(g, str(it["id"]), Rect2(x, r.position.y + 6, larg, 46), not it["tem"])
		x += larg + 6
	var nome := str(it["nome"])
	UI.text(g, ("<%s>" % nome) if categoria == "titulos" else nome, Vector2(x, r.position.y + 22), 12, Color(0.98, 0.88, 0.55) if it["tem"] else Color(0.55, 0.53, 0.52), HORIZONTAL_ALIGNMENT_LEFT, r.end.x - x - 6, true)
	var estado := "EQUIPADO" if it.get("equipado", false) else ("clique para usar" if it["tem"] else "BLOQUEADO")
	UI.text(g, estado, Vector2(x, r.position.y + 40), 10, GOLD if it.get("equipado", false) else (Color(0.6, 0.9, 0.65) if it["tem"] else Color(0.9, 0.45, 0.4)), HORIZONTAL_ALIGNMENT_LEFT, r.end.x - x - 6, true)
	UI.text(g, str(it.get("como", "")), Vector2(r.position.x + 8, r.position.y + 68), 9, DIM, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 14)


static func detalhe_lista(g) -> Array:
	var q := str(campo_busca(g).text).strip_edges()
	return COL.filtrar(COL.itens(g.prof, categoria, g.acc_name, _herois(g), g.acc_title), q, filtro, raridade_filtro, ordem)

static func draw_detalhe(g, mp: Vector2) -> void:
	if detalhe_idx < 0: return
	var lista := detalhe_lista(g)
	if lista.is_empty(): detalhe_idx = -1; return
	detalhe_idx = clampi(detalhe_idx, 0, lista.size() - 1)
	var it: Dictionary = lista[detalhe_idx]
	var tela := Rect2(-90, -70, 1140, 680)
	g.draw_rect(tela, Color(0.02, 0.02, 0.05, 0.97))
	var cls := str(it.get("cls", it.get("heroi", "")))
	if cls == "": cls = str(it.get("id", "")).split("_")[0]
	var arte := str(it.get("arte", ""))
	var tex: Texture2D = g.ui_tex(arte) if arte != "" and ResourceLoader.exists(arte) else (SPL.splash_rework(g, cls) if cls != "" else null)
	if tex != null: g.draw_texture_rect(tex, tela, false)
	else: UI.arte_item(g, str(it.get("id", "")), Rect2(280, 60, 400, 360))
	g.draw_rect(Rect2(0, 420, 960, 120), Color(0, 0, 0, 0.72))
	UI.text(g, str(it.get("nome", it.get("id", ""))), Vector2(480, 462), 28, CREAM, HORIZONTAL_ALIGNMENT_CENTER, -1.0, true)
	UI.text(g, str(it.get("raridade", "")), Vector2(480, 486), 14, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	var eq := Rect2(380, 496, 200, 36)
	g.draw_rect(eq, Color(0.16, 0.35, 0.22) if eq.has_point(mp) else Color(0.10, 0.22, 0.15))
	UI.text(g, "EQUIPAR", eq.get_center() + Vector2(0, 6), 16, CREAM, HORIZONTAL_ALIGNMENT_CENTER, -1.0, true)
	UI.text(g, "<", Vector2(36, 286), 42, CREAM, HORIZONTAL_ALIGNMENT_CENTER, -1.0, true)
	UI.text(g, ">", Vector2(924, 286), 42, CREAM, HORIZONTAL_ALIGNMENT_CENTER, -1.0, true)
	UI.text(g, "X", Vector2(924, 42), 26, CREAM, HORIZONTAL_ALIGNMENT_CENTER, -1.0, true)

static func click_colecao(g, mp: Vector2) -> void:
	if detalhe_idx >= 0:
		var lista := detalhe_lista(g)
		if Rect2(896, 14, 56, 56).has_point(mp): detalhe_idx = -1; return
		if Rect2(8, 240, 56, 92).has_point(mp) and not lista.is_empty(): detalhe_idx = posmod(detalhe_idx - 1, lista.size()); return
		if Rect2(896, 240, 56, 92).has_point(mp) and not lista.is_empty(): detalhe_idx = posmod(detalhe_idx + 1, lista.size()); return
		if Rect2(380, 496, 200, 36).has_point(mp) and detalhe_idx < lista.size(): equipar(g, categoria, lista[detalhe_idx]); return
		return
	for i in range(FILTROS.size()):
		if filtro_rect(i).has_point(mp):
			filtro = FILTROS[i]
			pagina = 0
			g.sfx.play("click")
			return
	if filtro_rect(4).has_point(mp):
		raridade_filtro = RARIDADES_FILTRO[(RARIDADES_FILTRO.find(raridade_filtro) + 1) % RARIDADES_FILTRO.size()]
		pagina = 0
		g.sfx.play("click")
		return
	if filtro_rect(5).has_point(mp):
		ordem = ORDENS[(ORDENS.find(ordem) + 1) % ORDENS.size()]
		pagina = 0
		g.sfx.play("click")
		return
	if filtro_rect(6).has_point(mp):
		filtro = "todos"
		raridade_filtro = ""
		ordem = "padrao"
		pagina = 0
		if g.city.has("busca_colecao_le") and is_instance_valid(g.city["busca_colecao_le"]):
			g.city["busca_colecao_le"].text = ""
		g.sfx.play("click")
		return
	for i in range(COL.CATEGORIAS.size()):
		if cat_rect(i).has_point(mp):
			categoria = COL.CATEGORIAS[i]
			pagina = 0
			g.sfx.play("click")
			return
	if ir_loja_rect().has_point(mp):
		vista_loja = "rotacao"
		g.UIH.set_tab(g, "loja")
		g.sfx.play("click")
		return
	if pag_rect(-1).has_point(mp):
		pagina = maxi(0, pagina - 1)
		return
	if pag_rect(1).has_point(mp):
		pagina += 1
		return
	var lista := COL.itens(g.prof, categoria, g.acc_name, _herois(g), g.acc_title)
	var busca := ""
	if g.city.has("busca_colecao_le") and is_instance_valid(g.city["busca_colecao_le"]):
		busca = g.city["busca_colecao_le"].text
	var filtrada := COL.filtrar(lista, busca, filtro, raridade_filtro, ordem)
	for k in range(POR_PAGINA):
		var i := pagina * POR_PAGINA + k
		if i < filtrada.size() and cel_rect(k).has_point(mp):
			detalhe_idx = i
			return


## Equipa pela Coleção, grava no perfil e avisa a sala aberta (rede).
static func equipar(g, cat: String, it: Dictionary) -> Dictionary:
	var r := COL.equipar(g.prof, cat, it, g.acc_title)
	if r["ok"]:
		if r.has("titulo"):
			g.acc_title = str(r["titulo"])
			if g.accounts != null and g.acc_name != "":
				g.accounts.set_title(g.acc_name, g.acc_title)
		_salvar(g)
		if g.net != null and g.net.role != "":
			g.net.avisar_visual()
	_toast(g, str(r["msg"]), bool(r["ok"]))
	return r


# ---------------------------------------------------------------- resgatar código
# Um campo só, mostrado nas Configurações (interface/ui_hub.gd -> draw_config).
# A regra (hash, validade, uso único por conta) fica em nucleo/colecao.gd -> resgatar_codigo.

static func resgate_campo(_onde: String) -> Rect2:
	return Rect2(564, 258, 238, 28)


static func resgate_botao(_onde: String) -> Rect2:
	return Rect2(810, 258, 114, 28)


static func campo_resgate(g) -> LineEdit:
	if g.city.has("resgate_le") and is_instance_valid(g.city["resgate_le"]):
		return g.city["resgate_le"]
	var le := LineEdit.new()
	g.style_le(le, 13, true)
	le.max_length = 40
	le.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	le.placeholder_text = "Código de resgate"
	le.visible = false
	le.text_submitted.connect(func(_t): resgatar(g))
	g.ui_layer.add_child(le)
	g.city["resgate_le"] = le
	return le


static func campo_busca(g) -> LineEdit:
	if g.city.has("busca_colecao_le") and is_instance_valid(g.city["busca_colecao_le"]):
		return g.city["busca_colecao_le"]
	var le := LineEdit.new()
	g.style_le(le, 13, true)
	le.max_length = 40
	le.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	le.placeholder_text = "Pesquisar na coleção..."
	le.clear_button_enabled = true
	le.visible = false
	le.text_changed.connect(func(_t): pagina = 0)
	le.text_submitted.connect(func(_t): le.release_focus())
	g.ui_layer.add_child(le)
	g.city["busca_colecao_le"] = le
	return le


## Chamado a cada quadro pelo main: pesquisa aparece na Coleção, resgate nas Configurações.
static func sync_resgate(g) -> void:
	var no_hub: bool = g.state == "hub" and not g.lan_open and not g.hadm_open and not g.pause_open and not painel_ouro
	if no_hub and g.hub_tab == "colecao" and detalhe_idx < 0:
		var busca_le := campo_busca(g)
		busca_le.visible = true
		var br := busca_campo()
		busca_le.position = br.position
		busca_le.size = br.size
		busca_le.placeholder_text = UI.IDIOMA.t("Pesquisar na coleção...")
	elif g.city.has("busca_colecao_le") and is_instance_valid(g.city["busca_colecao_le"]):
		g.city["busca_colecao_le"].visible = false
		g.city["busca_colecao_le"].release_focus()
	if no_hub and g.hub_tab == "herois":
		var busca_h = UIHE.campo_busca(g)
		busca_h.visible = true
		var bh := UIHE.busca_campo()
		busca_h.position = bh.position
		busca_h.size = bh.size
	elif g.city.has("busca_herois_le") and is_instance_valid(g.city["busca_herois_le"]):
		g.city["busca_herois_le"].visible = false
		g.city["busca_herois_le"].release_focus()
	var onde := "config" if no_hub and g.hub_tab == "config" else ""
	if onde == "" and not g.city.has("resgate_le"):
		return
	var le := campo_resgate(g)
	le.visible = onde != ""
	if onde != "":
		var r := resgate_campo(onde)
		le.position = r.position
		le.size = r.size
		le.placeholder_text = UI.IDIOMA.t("Código de resgate")
	else:
		le.release_focus()


static func draw_resgate(g, mp: Vector2, onde: String) -> void:
	var campo := resgate_campo(onde)
	# nas Configurações o rótulo quebra em duas linhas para caber no painel do perfil
	UI.text(g, "RESGATAR", Vector2(496, campo.position.y + 12), 10, GOLD, HORIZONTAL_ALIGNMENT_LEFT, 64.0, true)
	UI.text(g, "CÓDIGO", Vector2(496, campo.position.y + 24), 10, GOLD, HORIZONTAL_ALIGNMENT_LEFT, 64.0, true)
	_botao(g, resgate_botao(onde), "RESGATAR", mp, false, 12)
	if resgate_msg != "":
		_texto_quebrado(g, resgate_msg, Vector2(496, 304), 10,
			Color(0.6, 0.95, 0.65) if resgate_ok else Color(0.95, 0.55, 0.5), 282.0)


## Texto quebrado em até 2 linhas (retorno do resgate nas Configurações).
static func _texto_quebrado(g, s: String, pos: Vector2, size: int, col: Color, largura: float) -> void:
	var f := ThemeDB.fallback_font
	var traduzido: String = UI.IDIOMA.t(s)
	var linhas: Array = [""]
	for palavra in traduzido.split(" "):
		var tentativa: String = (linhas[-1] + " " + palavra).strip_edges()
		if f.get_string_size(tentativa, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > largura and linhas.size() < 2 and linhas[-1] != "":
			linhas.append(palavra)
		else:
			linhas[-1] = tentativa
	for i in range(linhas.size()):
		# já traduzido: desenha direto para a tradução não rodar de novo no texto quebrado
		g.draw_string(f, pos + Vector2(0, i * (size + 3)), linhas[i], HORIZONTAL_ALIGNMENT_LEFT, largura, size, col)


## Número de pioneiro desta conta (0 = sem pacote). Concede e grava na primeira vez que
## aparece, seja por resgate, fase beta ou painel ADM.
static func numero_pioneiro(g) -> int:
	var antes := int(g.prof.get("pioneiro_numero", 0))
	var num := COL.garantir_numero_pioneiro(g.prof, g.acc_name)
	if num > 0 and num != antes:
		_salvar(g)
	return num


## Resgata o código digitado: grava no perfil, avisa a sala e mostra o retorno.
## codigo e lista servem para a prova visual com código de teste.
static func resgatar(g, codigo: String = "", lista: Array = []) -> Dictionary:
	var le := campo_resgate(g)
	var texto := codigo if codigo != "" else le.text
	var r := COL.resgatar_codigo(g.prof, texto, "", lista)
	resgate_msg = str(r["msg"])
	resgate_ok = bool(r["ok"])
	if r["ok"]:
		_salvar(g)
		le.text = ""
		if g.net != null and g.net.role != "":
			g.net.avisar_visual()
	# toast curto: o retorno completo, com o que liberou, fica escrito na tela
	_toast(g, "Código resgatado." if resgate_ok else resgate_msg, resgate_ok)
	return r


# ---------------------------------------------------------------- painel de ouro do fim de partida
const PAINEL := Rect2(250, 150, 460, 300)

static func painel_botao(i: int) -> Rect2:
	return Rect2(PAINEL.position.x + 20 + i * 146, PAINEL.end.y - 44, 130, 30)


static func draw_painel_ouro(g, mp: Vector2) -> void:
	if not painel_ouro or not (g.last_rec is Dictionary) or not g.last_rec.has("ouro_det"):
		return
	var det: Dictionary = g.last_rec["ouro_det"]
	g.draw_rect(Rect2(-g.scr_off, g.scr_size), Color(0, 0, 0, 0.55))
	UI.panel_bg(g, PAINEL)
	UI.deco_frame(g, PAINEL)
	UI.text(g, "OURO DA PARTIDA", Vector2(PAINEL.position.x, PAINEL.position.y + 32), 20, GOLD, HORIZONTAL_ALIGNMENT_CENTER, PAINEL.size.x, true)
	var y := PAINEL.position.y + 62
	for p in det.get("parcelas", []):
		UI.text(g, str(p[0]), Vector2(PAINEL.position.x + 40, y), 13, CREAM)
		UI.text(g, ("%+d" % int(p[1])), Vector2(PAINEL.position.x + 40, y), 13, Color(0.7, 1, 0.7) if int(p[1]) >= 0 else Color(1, 0.6, 0.55), HORIZONTAL_ALIGNMENT_RIGHT, PAINEL.size.x - 80, true)
		y += 20
	g.draw_line(Vector2(PAINEL.position.x + 40, y - 6), Vector2(PAINEL.end.x - 40, y - 6), Color(GOLD, 0.5), 1.0)
	UI.text(g, "TOTAL", Vector2(PAINEL.position.x + 40, y + 12), 15, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	UI.text(g, "+%d de ouro" % int(det.get("total", 0)), Vector2(PAINEL.position.x + 40, y + 12), 15, GOLD, HORIZONTAL_ALIGNMENT_RIGHT, PAINEL.size.x - 80, true)
	UI.text(g, "Saldo: %d de ouro" % int(g.prof.get("gold", det.get("saldo", 0))), Vector2(PAINEL.position.x, y + 36), 13, CREAM, HORIZONTAL_ALIGNMENT_CENTER, PAINEL.size.x)
	if str(det.get("nota", "")) != "":
		UI.text(g, str(det["nota"]), Vector2(PAINEL.position.x + 20, y + 54), 10, DIM, HORIZONTAL_ALIGNMENT_CENTER, PAINEL.size.x - 40)
	_botao(g, painel_botao(0), "LOJA", mp)
	_botao(g, painel_botao(1), "COLEÇÃO", mp)
	_botao(g, painel_botao(2), "FECHAR", mp)


## Clique com o painel aberto: true = o painel tratou (nada atrás recebe o clique).
static func click_painel_ouro(g, mp: Vector2) -> bool:
	if not painel_ouro:
		return false
	painel_ouro = false
	if painel_botao(0).has_point(mp):
		vista_loja = "rotacao"
		g.UIH.set_tab(g, "loja")
	elif painel_botao(1).has_point(mp):
		g.UIH.set_tab(g, "colecao")
	g.sfx.play("click")
	return true
