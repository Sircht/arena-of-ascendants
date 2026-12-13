extends RefCounted
# CHAT COM ABAS estilo Albion, desenho próprio do Arena.
# A interface só mostra e filtra. Quem recebe cada mensagem continua sendo
# o anfitrião em rede/chat.gd, com antispam, filtro e histórico seguro.

const UI := preload("res://interface/ui.gd")
const CANAIS := ["geral", "equipe", "sussurro", "sistema", "combate"]
const ROTULOS := {"geral": "Geral", "equipe": "Equipe", "sussurro": "Sussurro", "sistema": "Sistema", "combate": "Combate"}
const CORES := {
	"geral": Color(0.94, 0.92, 0.86),
	"equipe": Color(0.45, 0.95, 0.62),
	"sussurro": Color(0.92, 0.58, 1.0),
	"sistema": Color(0.55, 0.82, 1.0),
	"combate": Color(1.0, 0.62, 0.42),
}
const FUNDO := Color(0.025, 0.03, 0.045, 0.88)
const BORDA := Color(0.48, 0.38, 0.22, 0.95)
const OURO := Color(0.94, 0.7, 0.29)


static func painel_partida() -> Rect2:
	return Rect2(12, 356, 404, 190)


static func painel_lobby() -> Rect2:
	# Dentro da sala LAN, no lugar da antiga lista simples de conversa.
	return Rect2(148, 402, 430, 122)


static func aba_rect(painel: Rect2, i: int) -> Rect2:
	var larg := painel.size.x / CANAIS.size()
	return Rect2(painel.position.x + i * larg, painel.position.y, larg, 24)


static func entrada_rect(painel: Rect2) -> Rect2:
	return Rect2(painel.position.x + 6, painel.end.y - 34, painel.size.x - 12, 28)


static func historico_rect(painel: Rect2) -> Rect2:
	return Rect2(painel.position.x + 6, painel.position.y + 28, painel.size.x - 12, painel.size.y - 66)


static func canal_envio(g) -> String:
	return g.chat_tab if g.chat_tab in ["geral", "equipe", "sussurro"] else "geral"


static func mensagens(g) -> Array:
	var out: Array = []
	for m in g.net.chat_msgs:
		if str(m.get("c", "geral")) == g.chat_tab:
			out.append(m)
	return out


static func atualizar_nao_lidas(g) -> void:
	for m in g.net.chat_msgs:
		var id := int(m.get("id", 0))
		if id > g.chat_ultimo_id:
			var canal := str(m.get("c", "geral"))
			if canal != g.chat_tab:
				g.chat_nao_lidas[canal] = int(g.chat_nao_lidas.get(canal, 0)) + 1
			g.chat_ultimo_id = maxi(g.chat_ultimo_id, id)


static func selecionar(g, canal: String) -> void:
	if not canal in CANAIS:
		return
	g.chat_tab = canal
	g.chat_scroll = 0
	g.chat_nao_lidas[canal] = 0
	if g.le_chat != null:
		g.le_chat.placeholder_text = placeholder(g)


static func placeholder(g) -> String:
	match canal_envio(g):
		"equipe":
			return "[Equipe] Mensagem... /g geral, /w nome"
		"sussurro":
			return "[Sussurro] /w Nome mensagem"
		_:
			return "[Geral] Mensagem... /e equipe, /w nome"


static func analisar(texto: String, canal_atual: String, alvo_atual := "") -> Dictionary:
	var s := texto.strip_edges()
	if s == "":
		return {"ok": false, "erro": ""}
	if not s.begins_with("/"):
		var canal := canal_atual if canal_atual in ["geral", "equipe", "sussurro"] else "geral"
		if canal == "sussurro" and alvo_atual.strip_edges() == "":
			return {"ok": false, "erro": "Use /w Nome mensagem para sussurrar."}
		return {"ok": true, "canal": canal, "alvo": alvo_atual, "texto": s}
	var resto := s.substr(1).strip_edges()
	var espaco := resto.find(" ")
	var comando := (resto if espaco < 0 else resto.substr(0, espaco)).to_lower()
	var corpo := "" if espaco < 0 else resto.substr(espaco + 1).strip_edges()
	match comando:
		"g", "geral":
			return {"ok": corpo != "", "canal": "geral", "alvo": "", "texto": corpo, "erro": "Escreva a mensagem depois de /g."}
		"e", "equipe", "party":
			return {"ok": corpo != "", "canal": "equipe", "alvo": "", "texto": corpo, "erro": "Escreva a mensagem depois de /e."}
		"w", "sussurro", "whisper":
			var corte := corpo.find(" ")
			if corte <= 0:
				return {"ok": false, "erro": "Use /w Nome mensagem."}
			return {"ok": true, "canal": "sussurro", "alvo": corpo.substr(0, corte), "texto": corpo.substr(corte + 1).strip_edges()}
		"r", "responder":
			if alvo_atual.strip_edges() == "" or corpo == "":
				return {"ok": false, "erro": "Use /w Nome mensagem."}
			return {"ok": true, "canal": "sussurro", "alvo": alvo_atual, "texto": corpo}
	return {"ok": false, "erro": "Comando de chat desconhecido. Use /g, /e ou /w Nome."}


static func linha(m: Dictionary) -> String:
	var canal := str(m.get("c", "geral"))
	var autor := str(m.get("a", ""))
	var texto := str(m.get("x", ""))
	match canal:
		"equipe":
			return "[Equipe] %s: %s" % [autor, texto]
		"sussurro":
			var alvo := str(m.get("alvo", ""))
			return "[Sussurro] %s para %s: %s" % [autor, alvo, texto] if alvo != "" else "[Sussurro] %s: %s" % [autor, texto]
		"sistema":
			return "[Sistema] %s" % texto
		"combate":
			return "[Combate] %s" % texto
		_:
			return "%s: %s" % [autor, texto] if autor != "" else texto


static func desenhar(g, painel: Rect2, mp: Vector2, compacto := false) -> void:
	atualizar_nao_lidas(g)
	g.draw_rect(painel, FUNDO)
	g.draw_rect(painel, BORDA, false, 1.0)
	for i in CANAIS.size():
		var canal: String = CANAIS[i]
		var r := aba_rect(painel, i)
		var ativa: bool = canal == g.chat_tab
		var cor: Color = CORES[canal]
		g.draw_rect(r, Color(cor.r, cor.g, cor.b, 0.24) if ativa else Color(1, 1, 1, 0.045))
		if r.has_point(mp) and not ativa:
			g.draw_rect(r, Color(1, 1, 1, 0.08))
		g.draw_line(Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.end.y), cor if ativa else Color(0.35, 0.32, 0.28), 2.0 if ativa else 1.0)
		var rotulo: String = ROTULOS[canal]
		var nao_lidas := int(g.chat_nao_lidas.get(canal, 0))
		if nao_lidas > 0:
			rotulo += " %d" % mini(nao_lidas, 99)
		UI.text(g, rotulo, Vector2(r.position.x, r.position.y + 16), 11 if compacto else 12,
			cor if ativa or nao_lidas > 0 else Color(0.72, 0.7, 0.68),
			HORIZONTAL_ALIGNMENT_CENTER, r.size.x, true)
	var hist := historico_rect(painel)
	var lista := mensagens(g)
	var por_pagina := maxi(3, int(hist.size.y / 16.0))
	g.chat_scroll = clampi(g.chat_scroll, 0, maxi(0, lista.size() - por_pagina))
	var fim: int = lista.size() - g.chat_scroll
	var inicio: int = maxi(0, fim - por_pagina)
	if lista.is_empty():
		UI.text(g, "Sem mensagens nesta aba.", Vector2(hist.position.x + 4, hist.position.y + 16), 11, Color(0.62, 0.64, 0.7))
	for i in range(inicio, fim):
		var m: Dictionary = lista[i]
		var canal := str(m.get("c", "geral"))
		UI.text(g, linha(m), Vector2(hist.position.x + 4, hist.position.y + 15 + (i - inicio) * 16),
			11, CORES.get(canal, Color.WHITE), HORIZONTAL_ALIGNMENT_LEFT, hist.size.x - 8, true)
	if g.chat_scroll > 0:
		UI.text(g, "histórico, roda do mouse volta", Vector2(hist.end.x - 150, hist.position.y + 12), 9, OURO,
			HORIZONTAL_ALIGNMENT_RIGHT, 146)
	if not g.chat_open:
		var r := entrada_rect(painel)
		g.draw_rect(r, Color(0, 0, 0, 0.42))
		g.draw_rect(r, Color(0.42, 0.36, 0.26, 0.8), false, 1.0)
		UI.text(g, "ENTER conversa  ·  /e equipe  ·  /w nome sussurro", Vector2(r.position.x + 8, r.position.y + 18),
			11, Color(0.78, 0.76, 0.72), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 16, true)


static func clique(g, painel: Rect2, mp: Vector2) -> bool:
	for i in CANAIS.size():
		if aba_rect(painel, i).has_point(mp):
			selecionar(g, CANAIS[i])
			g.sfx.play("click", -8.0)
			return true
	if entrada_rect(painel).has_point(mp):
		g.open_chat()
		return true
	return painel.has_point(mp)


static func roda(g, painel: Rect2, mp: Vector2, direcao: int) -> bool:
	if not painel.has_point(mp):
		return false
	g.chat_scroll = maxi(0, g.chat_scroll + direcao)
	return true
