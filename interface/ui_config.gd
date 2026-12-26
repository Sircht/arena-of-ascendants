extends RefCounted
# LISTA DE CONFIGURAÇÕES: a mesma lista aparece na aba Configurações do hub (interface/hub/aba_config.gd),
# no menu do ESC (interface/ui_pause.gd) e, com as linhas do Dojo, na aba que o ESC abre no Dojo.
#
# Quer mudar o que aparece, a ordem, o padrão ou o limite? data/configuracoes.json.
# Quer mudar o texto? data/hub_textos.json, bloco "config".
# Aqui fica só o que cada linha FAZ (valor, mudar) e como ela é desenhada. Tudo vale na hora e fica
# salvo neste PC (ui_pause.gd save_settings).

const E := preload("res://interface/hub/estilo.gd")
const C := preload("res://interface/hub/componentes.gd")
const TX := preload("res://interface/hub/textos.gd")
const IDIOMA := preload("res://interface/idioma.gd")
const ARQ := "res://data/configuracoes.json"

const COLUNA := 280.0          # largura de cada coluna da lista (o hub usa menos quando falta espaço)
const ENTRE_COLUNAS := 28.0
const LINHA := 38.0            # altura de cada linha
const TITULO := 34.0           # altura do nome do grupo
const ENTRE_GRUPOS := 16.0
const CONTROLE := 156.0        # largura do controle deslizante, do seletor e do botão
const ROTULO_MIN := 122.0      # espaço do nome da linha, menos nas que têm "largura" própria nos dados
const NUMERO := 50.0           # espaço do "85%"

static var _dados := {}
static var _trilho := Rect2()         # trilho do deslizante que foi pego


# ---------------------------------------------------------------- dados
static func dados() -> Dictionary:
	if _dados.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string(ARQ))
		_dados = d if d is Dictionary else {}
	return _dados


static func padroes() -> Dictionary:
	return dados()["padroes"]


static func info(id: String) -> Dictionary:
	return dados()["linhas"].get(id, {})


## Menor valor, maior valor e o valor que aparece como 100%.
static func limites(id: String) -> Array:
	var i := info(id)
	return [float(i.get("min", 0.0)), float(i.get("max", 1.0)), float(i.get("cem", 1.0))]


# ---------------------------------------------------------------- onde fica cada linha
static func tamanho(conta := "", email := "") -> Vector2:
	var fundo := 0.0
	for l in linhas(Vector2.ZERO, COLUNA, conta, email):
		fundo = maxf(fundo, l["r"].end.y)
	return Vector2(COLUNA * 2.0 + ENTRE_COLUNAS, fundo)


## Linhas da lista geral com o canto em `origem`: [{id, tipo, r (linha inteira), c (controle)}].
## tipo "grupo" é o nome do grupo.
static func linhas(origem: Vector2, coluna := COLUNA, conta := "", email := "") -> Array:
	var out: Array = []
	var y := [0.0, 0.0]
	for grupo in dados()["grupos"]:
		var col := int(grupo["coluna"])
		if y[col] > 0.0:
			y[col] += ENTRE_GRUPOS
		var x := origem.x + col * (coluna + ENTRE_COLUNAS)
		out.append({"id": grupo["id"], "tipo": "grupo", "r": Rect2(x, origem.y + y[col], coluna, TITULO)})
		y[col] += TITULO
		for id in grupo["linhas"]:
			if id == "modo_admin" and conta.strip_edges().to_lower() != "saint" and email.strip_edges().to_lower() != "christopher.jsc@icloud.com":
				continue
			out.append(_linha(id, Rect2(x, origem.y + y[col], coluna, LINHA)))
			y[col] += LINHA
	return out


## Lista de uma coluna só: "dojo" ou "minimapa".
static func linhas_de(chave: String, r: Rect2) -> Array:
	var out: Array = []
	for id in dados()[chave]:
		out.append(_linha(id, Rect2(r.position.x, r.position.y + out.size() * LINHA, r.size.x, LINHA)))
	return out


static func _linha(id: String, r: Rect2) -> Dictionary:
	var tipo := str(info(id).get("tipo", ""))
	var larg := float(info(id).get("largura", minf(CONTROLE, r.size.x - ROTULO_MIN)))
	var c := Rect2(r.end.x - larg, r.position.y + 5.0, larg, r.size.y - 10.0)
	if tipo == "liga":
		c = Rect2(r.end.x - 46.0, r.get_center().y - 11.0, 46.0, 22.0)
	return {"id": id, "tipo": tipo, "r": r, "c": c}


static func trilho_de(l: Dictionary) -> Rect2:
	var c: Rect2 = l["c"]
	return Rect2(c.position.x + 6.0, c.get_center().y - 2.0, c.size.x - 6.0 - NUMERO, 4.0)


static func trilho(id: String, origem: Vector2, coluna := COLUNA) -> Rect2:
	for l in linhas(origem, coluna):
		if l["id"] == id and l["tipo"] == "porcento":
			return trilho_de(l)
	return Rect2()


# ---------------------------------------------------------------- o que cada linha faz
## Valor atual: número (porcento), true/false (liga) ou o nome da opção escolhida (opcoes).
static func valor(g, id: String) -> Variant:
	match id:
		"zoom": return g.view_zoom_target
		"idioma": return IDIOMA.atual
		"dojo_ult": return g.dojo_ult_cheia
		"dojo_cd": return g.tr_nocd
		"dojo_vida": return g.tr_god
		"dojo_inimigo": return g.dojo_inimigo_modo
		"dojo_agressividade", "dojo_limiar_recuo", "dojo_valor_buff": return g.DOJO.controle_bot(g, id.trim_prefix("dojo_"))
	return g.settings.get(id, padroes().get(id))


static func mudar(g, id: String, novo: Variant) -> void:
	match id:
		"zoom":
			g.view_zoom_target = float(novo)
		"dojo_ult", "dojo_cd", "dojo_vida", "dojo_inimigo", "dojo_agressividade", "dojo_limiar_recuo", "dojo_valor_buff":
			g.dojo_acao(id.trim_prefix("dojo_"), novo)
			return
		"compartilhar":
			g.settings[id] = novo
			g.TEL.set_enabled(g, novo)
		_:
			g.settings[id] = novo
	if g.UIPA.CANAIS.has(id):
		g.UIPA.aplicar_volume(g, id)
	elif id in ["qualidade", "tela_cheia", "idioma"]:
		g.UIPA.apply(g)
	if id == "idioma":
		g.update_pass_hint()


static func porcento(g, id: String) -> int:
	return roundi(float(valor(g, id)) / limites(id)[2] * 100.0)


static func fracao(g, id: String) -> float:
	var lim := limites(id)
	return clampf(inverse_lerp(lim[0], lim[1], float(valor(g, id))), 0.0, 1.0)


# ---------------------------------------------------------------- mouse
## Clique numa das linhas. Devolve o id ("" = clicou fora). Botão não faz nada aqui: quem chamou decide.
static func click(g, lista: Array, mp: Vector2) -> String:
	for l in lista:
		var c: Rect2 = l["c"] if l.has("c") else Rect2()
		match l["tipo"]:
			"porcento":
				if trilho_de(l).grow_individual(8, 12, 8, 12).has_point(mp):
					g.slider_ativo = l["id"]
					_trilho = trilho_de(l)
					arrastar(g, mp)
					return l["id"]
			"liga":
				if l["r"].has_point(mp):
					mudar(g, l["id"], not valor(g, l["id"]))
					g.sfx.play("click", -4.0)
					g.UIPA.save_settings(g)
					return l["id"]
			"opcoes":
				var nomes: Array = info(l["id"])["opcoes"]
				var i := C.segmento_em(c, nomes.size(), mp)
				if i >= 0:
					mudar(g, l["id"], nomes[i])
					g.sfx.play("click", -4.0)
					g.UIPA.save_settings(g)
					return l["id"]
			"botao":
				if c.has_point(mp):
					g.sfx.play("click", -4.0)
					return l["id"]
	return ""


static func arrastar(g, mp: Vector2) -> void:
	var id: String = g.slider_ativo
	if id in ["mapa_lugar", "mapa_canto"]:
		g.MINIMAPA.arrastar(g, id, mp)   # o próprio minimapa preso no mouse, na tela de ajuste dele
		g.queue_redraw()
		return
	var r := _trilho
	var lim := limites(id)
	var v := lerpf(lim[0], lim[1], clampf((mp.x - r.position.x) / r.size.x, 0.0, 1.0))
	# anda de 1% em 1%, sem passar do limite
	mudar(g, id, clampf(roundf(v / lim[2] * 100.0) / 100.0 * lim[2], lim[0], lim[1]))
	g.queue_redraw()


static func soltar(g) -> void:
	if g.slider_ativo == "":
		return
	if g.slider_ativo == "zoom":
		g.save_zoom()
	g.slider_ativo = ""
	g.UIPA.save_settings(g)


# ---------------------------------------------------------------- desenho
static func draw(g, lista: Array, mp: Vector2) -> void:
	for l in lista:
		var r: Rect2 = l["r"]
		var id: String = l["id"]
		if l["tipo"] == "grupo":
			C.nobre(g, TX.t("config.grupos." + id), r.position + Vector2(0, 19), E.T_SECAO, E.OURO_CLARO)
			g.draw_line(Vector2(r.position.x, r.end.y - 6.0), Vector2(r.end.x, r.end.y - 6.0), E.LINHA_FRACA, 1.0)
			continue
		var c: Rect2 = l["c"]
		var meio := r.get_center().y
		C.texto(g, TX.t("config.linhas." + id), Vector2(r.position.x, meio + 4.5), E.T_CORPO + 1, E.TEXTO, HORIZONTAL_ALIGNMENT_LEFT, c.position.x - r.position.x - 5.0)
		match l["tipo"]:
			"porcento":
				C.deslizante(g, trilho_de(l), fracao(g, id), g.slider_ativo == id, mp)
				C.texto(g, "%d%%" % porcento(g, id), Vector2(c.end.x - NUMERO + 4.0, meio + 5.0), E.T_DESTAQUE, E.MARFIM, HORIZONTAL_ALIGNMENT_RIGHT, NUMERO - 4.0)
			"liga":
				C.interruptor(g, c, bool(valor(g, id)), r.has_point(mp))
			"opcoes":
				var ids: Array = info(id)["opcoes"]
				C.segmentos(g, c, ids.map(func(o): return TX.t("config.opcoes." + o)), ids.find(valor(g, id)), mp)
			"botao":
				C.botao(g, c, TX.t("config.botoes." + id), mp, "comum", true, E.T_CORPO)
