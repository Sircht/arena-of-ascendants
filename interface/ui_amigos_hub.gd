extends RefCounted
# PAINEL DE AMIGOS DO HUB, desenho próprio no mesmo estilo do chat.
# Coluna estreita na direita, sem cobrir as abas nem o Jogar. Nome sempre
# branco, relação lê na bolinha de presença e na barra lateral colorida.
# clique() devolve a ação para o main executar em nucleo/amigos_hub.gd:
# {"acao": "aceitar"|"recusar"|"remover"|"bloquear"|"convidar"|"sussurrar",
#  "nome": nome} ou {} se o clique não foi no painel.

const UI := preload("res://interface/ui.gd")
const AM := preload("res://nucleo/amigos_hub.gd")
const OURO := Color(0.94, 0.7, 0.29)
const CORES_PRESENCA := {
	"online": Color(0.45, 0.95, 0.62),
	"em_partida": Color(1.0, 0.82, 0.35),
	"offline": Color(0.5, 0.52, 0.58),
}
const LARGURA := 216.0
const ALTURA_LINHA := 26.0


static func painel() -> Rect2:
	return Rect2(960.0 - LARGURA - 10.0, 84.0, LARGURA, 330.0)


static func _linhas(estado: Dictionary) -> Array:
	# pedidos recebidos primeiro, com aceitar e recusar, depois a lista
	var out: Array = []
	for nome in estado.get("recebidos", []):
		out.append({"tipo": "pedido", "nome": str(nome)})
	for item in AM.lista(estado):
		out.append({"tipo": "amigo", "nome": item.nome, "presenca": item.presenca})
	for nome in estado.get("enviados", []):
		out.append({"tipo": "enviado", "nome": str(nome)})
	return out


static func _linha_rect(p: Rect2, i: int) -> Rect2:
	return Rect2(p.position.x + 6, p.position.y + 58 + i * ALTURA_LINHA, p.size.x - 12, ALTURA_LINHA - 3)


static func desenhar(g, estado: Dictionary, mp: Vector2, modo_local: bool) -> void:
	var p := painel()
	g.draw_rect(p, Color(0.025, 0.03, 0.045, 0.92))
	g.draw_rect(p, Color(OURO, 0.7), false, 1.0)
	UI.text(g, AM.texto("titulo"), Vector2(p.position.x + 10, p.position.y + 20), 13, OURO,
		HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	var pedidos: int = estado.get("recebidos", []).size()
	if pedidos > 0:
		UI.text(g, "%s: %d" % [AM.texto("pedidos"), pedidos],
			Vector2(p.end.x - 86, p.position.y + 20), 11, Color(0.45, 0.95, 0.62),
			HORIZONTAL_ALIGNMENT_RIGHT, 76.0, true)
	UI.text(g, AM.texto("adicionar") + ": /amigo Nome",
		Vector2(p.position.x + 10, p.position.y + 38), 10, Color(0.72, 0.74, 0.82))
	var linhas := _linhas(estado)
	if linhas.is_empty():
		UI.text(g, AM.texto("sem_amigos"), Vector2(p.position.x + 10, p.position.y + 76),
			11, Color(0.72, 0.74, 0.82), HORIZONTAL_ALIGNMENT_LEFT, p.size.x - 20)
	for i in linhas.size():
		var r := _linha_rect(p, i)
		if r.end.y > p.end.y - 30:
			break
		var linha: Dictionary = linhas[i]
		if r.has_point(mp):
			g.draw_rect(r, Color(1, 1, 1, 0.06))
		match str(linha.tipo):
			"pedido":
				g.draw_rect(Rect2(r.position, Vector2(3, r.size.y)), Color(0.45, 0.95, 0.62))
				UI.text(g, linha.nome, Vector2(r.position.x + 9, r.position.y + 16), 12,
					Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 92, true)
				UI.text(g, AM.texto("aceitar"), Vector2(r.end.x - 84, r.position.y + 16), 11,
					Color(0.45, 0.95, 0.62), HORIZONTAL_ALIGNMENT_CENTER, 44.0, true)
				UI.text(g, "X", Vector2(r.end.x - 36, r.position.y + 16), 11,
					Color(1.0, 0.55, 0.5), HORIZONTAL_ALIGNMENT_CENTER, 30.0, true)
			"enviado":
				g.draw_rect(Rect2(r.position, Vector2(3, r.size.y)), Color(0.5, 0.52, 0.58))
				UI.text(g, linha.nome, Vector2(r.position.x + 9, r.position.y + 16), 12,
					Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 80, true)
				UI.text(g, AM.texto("pedidos") + "...", Vector2(r.end.x - 74, r.position.y + 16),
					10, Color(0.62, 0.64, 0.7), HORIZONTAL_ALIGNMENT_RIGHT, 68.0)
			_:
				var cor: Color = CORES_PRESENCA.get(str(linha.presenca), Color.GRAY)
				g.draw_rect(Rect2(r.position, Vector2(3, r.size.y)), cor)
				g.draw_circle(Vector2(r.position.x + 12, r.get_center().y), 4.0, cor)
				UI.text(g, linha.nome, Vector2(r.position.x + 22, r.position.y + 16), 12,
					Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 104, true)
				UI.text(g, AM.texto(str(linha.presenca)), Vector2(r.end.x - 80, r.position.y + 16),
					10, cor, HORIZONTAL_ALIGNMENT_RIGHT, 74.0)
	if modo_local:
		UI.text(g, AM.texto("fallback_local"), Vector2(p.position.x + 10, p.end.y - 8),
			9, Color(0.62, 0.64, 0.7), HORIZONTAL_ALIGNMENT_LEFT, p.size.x - 20)


static func clique(estado: Dictionary, mp: Vector2) -> Dictionary:
	var p := painel()
	if not p.has_point(mp):
		return {}
	var linhas := _linhas(estado)
	for i in linhas.size():
		var r := _linha_rect(p, i)
		if not r.has_point(mp):
			continue
		var linha: Dictionary = linhas[i]
		if str(linha.tipo) == "pedido":
			if mp.x >= r.end.x - 40:
				return {"acao": "recusar", "nome": linha.nome}
			if mp.x >= r.end.x - 88:
				return {"acao": "aceitar", "nome": linha.nome}
			return {"acao": "sussurrar", "nome": linha.nome}
		if str(linha.tipo) == "amigo":
			# clique no nome sussurra, botão direito no main abre remover/bloquear/convidar
			return {"acao": "sussurrar", "nome": linha.nome}
	return {"acao": "painel", "nome": ""}
