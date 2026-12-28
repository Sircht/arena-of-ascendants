extends RefCounted
# ALT + SKILL: usa a skill no próprio herói, na hora, sem abrir a mira.
#
# Vale para skill mirada no chão com "em_si": 1 em data/balance.json (cai nos pés do herói) e para as que já
# saem em volta dele. Skill de direção (linha, cone, muro) não vale: ALT + tecla abre a mira de sempre.
# O jogador só pede (main.gd -> play_press e, na sala online, rede/net.gd -> c_press); quem confere e troca o
# ponto da skill é a simulação, aqui, no passo em que ela sai.


# forma da mira agora: o Aion muda com a forma dele e o Elo do Mori com quem está por perto
static func _forma(g, m, k: String) -> Dictionary:
	var S: Dictionary = g.SK["aion"].numeros(g, m, k) if m.cls == "aion" else g.sk(m, k)
	var ind := str(S.get("indicador", "linha"))
	if m.cls == "mori" and k == "e":
		ind = g.SK["mori"].indicador_do_elo(g, m, ind)
	return {"ind": ind, "em_si": float(S.get("em_si", 0.0)) > 0.0}


# a skill cai num ponto do chão que pode ser o próprio herói?
static func no_chao(g, m, k: String) -> bool:
	var f := _forma(g, m, k)
	return f["ind"] == "area" and f["em_si"]


# ALT + tecla sai na hora? (as que já saem em volta dele não precisam de mira nenhuma)
static func vale(g, m, k: String) -> bool:
	return _forma(g, m, k)["ind"] in ["em_volta", "nenhum"] or no_chao(g, m, k)


# Antes de SK.act: se a skill pedida com ALT está pronta, a mira vai para os pés do herói só nesta chamada.
# fila = comandos guardados deste lutador. Devolve o que mudou ({} = nada), para devolver() desfazer.
static func aplicar(g, m, fila: Dictionary) -> Dictionary:
	for k in m.em_si.keys():
		if not fila.has(k):
			m.em_si.erase(k)   # já saiu ou venceu
	if m.tiro_carregado_carga > 0.0:
		return {}   # Lyra: o tiro guardado sai primeiro e usa a mira de verdade
	for k in m.em_si:
		var pronta: bool = g.ult_ready(m) if k == "r" else float(m.cd.get(k, 0.0)) <= 0.0
		if not pronta or not bool(m.get("p" + k)) or not no_chao(g, m, k):
			continue
		var antes := {"ax": m.ax, "ay": m.ay, "fire": m.fire, "pq": m.pq, "pe": m.pe, "pr": m.pr}
		m.ax = m.x
		m.ay = m.y
		# o resto continua na fila e sai no passo seguinte, com a mira do jogador
		m.fire = false
		for outra in ["q", "e", "r"]:
			if outra != k:
				m.set("p" + outra, false)
		return antes
	return {}


static func devolver(m, antes: Dictionary) -> void:
	for campo in antes:
		m.set(campo, antes[campo])
