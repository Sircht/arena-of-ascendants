extends RefCounted
# PERFIL: resumo da conta, heróis mais jogados e histórico de partidas. Perfil, Conquistas,
# Resgatar código e Configurações formam um grupo com as mesmas subabas (opcoes), aberto pelo
# cartão da conta.
# Dados: nucleo/accounts.gd (get_profile e get_history), gravados ao fim de cada partida.

const GUILD := preload("res://nucleo/guild.gd")
const PRG := preload("res://nucleo/progress.gd")
const E := preload("res://interface/hub/estilo.gd")
const C := preload("res://interface/hub/componentes.gd")
const TX := preload("res://interface/hub/textos.gd")
const D := preload("res://interface/hub/dados.gd")

const PARTIDAS := 7       # partidas visíveis no histórico

static var _pos := 0


static func opcoes() -> Array:
	return [["perfil", TX.t("perfil.titulo"), "perfil"], ["conquistas", TX.t("perfil.conquistas"), "trofeu"],
		["codigo", TX.t("codigo.titulo"), "presente"], ["config", TX.t("config.titulo"), "engrenagem"]]


# subabas do grupo: devolve true se o clique trocou de aba
static func click_subabas(g, mp: Vector2) -> bool:
	var id := C.subaba_em(opcoes(), mp)
	if id == "":
		return false
	g.UIH.set_tab(g, id)
	g.sfx.play("click")
	return true


static func esq_rect() -> Rect2:
	return Rect2(E.esq(), 108.0, 404.0, 476.0)

static func dir_rect() -> Rect2:
	var x := esq_rect().end.x + E.VAO
	return Rect2(x, 108.0, E.dir() - x, 476.0)

static func partida_rect(k: int) -> Rect2:
	var r := dir_rect()
	return Rect2(r.position.x + 14, r.position.y + 46 + k * 60.0, r.size.x - 36, 54)


static func retrato(g, cls: String, r: Rect2, apagado := false) -> void:
	g.UI.avatar(g, "", cls, r, apagado)


static func draw(g, mp: Vector2) -> void:
	C.subabas(g, opcoes(), "perfil", mp)
	_resumo(g)
	_historico(g)


static func _resumo(g) -> void:
	var r := esq_rect()
	C.painel(g, r)
	var p: Dictionary = g.prof
	var eq: Dictionary = p.get("equip", {})
	var x := r.position.x + 18.0
	var w := r.size.x - 36.0
	g.UI.avatar_moldura(g, str(eq.get("icone", "")), D.heroi_favorito(g), Rect2(x, r.position.y + 18, 68, 68), str(eq.get("moldura", "")))
	var tx := x + 84.0
	var tw := r.end.x - tx - 18.0
	var nome_r := Rect2(tx, r.position.y + 16, tw - 50.0, 34)
	var com_adorno := str(eq.get("adorno", "")) != ""
	if com_adorno:
		nome_r = g.UI.adorno_atras(g, str(eq["adorno"]), Rect2(tx - 6, r.position.y + 16, 210, 34))
	C.nobre(g, GUILD.nome(g.acc_guild, g.acc_name), Vector2(nome_r.position.x, r.position.y + (39 if com_adorno else 40)), E.T_TITULO - (3 if com_adorno else 0), Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, nome_r.size.x)
	var pioneiro := D.numero_pioneiro(g)
	var linha := ("<%s>" % g.acc_title) if g.acc_title != "" else C.UI.IDIOMA.t(TX.t("perfil.sem_titulo"))
	if pioneiro > 0:
		linha += "  ·  " + C.UI.IDIOMA.t(TX.t("perfil.pioneiro", [pioneiro]))
	C.texto(g, linha, Vector2(tx, r.position.y + 58), E.T_CORPO, E.OURO, HORIZONTAL_ALIGNMENT_LEFT, tw)
	var nv := D.nivel_conta(g)
	C.texto(g, TX.t("passe.nivel", [nv["nivel"]]), Vector2(tx, r.position.y + 80), E.T_CORPO, E.OURO_CLARO)
	C.barra(g, Rect2(tx + 66, r.position.y + 72, tw - 160, 7), nv["frac"])
	C.texto(g, "%d / %d XP" % [nv["xp"], nv["meta"]], Vector2(tx, r.position.y + 80), E.T_LEGENDA + 1, E.APAGADO, HORIZONTAL_ALIGNMENT_RIGHT, tw)
	var jogos := float(p.get("games", 0))
	var por := maxf(1.0, jogos)
	var dados := [
		["partidas", str(int(jogos))], ["vitorias", "%d (%s)" % [int(p.get("wins", 0)), D.pct(p.get("wins", 0), jogos)]],
		["media", "%.1f / %.1f / %.1f" % [float(p.get("kills", 0)) / por, float(p.get("deaths", 0)) / por, float(p.get("assists", 0)) / por]],
		["kda", "%.2f" % D.kda({"k": p.get("kills", 0), "d": p.get("deaths", 0), "a": p.get("assists", 0)})],
		["dano", str(int(float(p.get("dmg", 0.0)) / por))], ["combo", "x%d" % int(p.get("best_combo", 0))],
		["sequencia", str(int(p.get("streak", 0)))], ["melhor_sequencia", str(int(p.get("best_streak", 0)))]]
	for i in range(dados.size()):
		var q := Rect2(x + (i % 2) * (w * 0.5 + 4), r.position.y + 102 + int(i / 2) * 42, w * 0.5 - 4, 36)
		C.linha(g, q, Vector2.INF, false, false)
		C.texto(g, TX.t("perfil." + dados[i][0]), Vector2(q.position.x + 10, q.get_center().y + 4), E.T_LEGENDA + 1, E.APAGADO)
		var sobra := q.size.x - 28.0 - C.largura_texto(TX.t("perfil." + dados[i][0]), E.T_LEGENDA + 1)
		C.texto(g, dados[i][1], Vector2(q.position.x + 10, q.get_center().y + 5), C.tam_que_cabe(dados[i][1], E.T_DESTAQUE, sobra, E.corpo(), E.T_LEGENDA), E.MARFIM, HORIZONTAL_ALIGNMENT_RIGHT, q.size.x - 20)
	var y := r.position.y + 292.0
	C.nobre(g, TX.t("perfil.mais_jogados"), Vector2(x, y), E.T_DESTAQUE, E.OURO_CLARO, HORIZONTAL_ALIGNMENT_LEFT, 150)
	var colunas := [["partidas", 150.0, 46.0], ["vitoria", 198.0, 46.0], ["kda", 246.0, 40.0], ["maestria", 290.0, w - 290.0]]
	for c in colunas:
		C.texto(g, TX.t("perfil.colunas." + c[0]), Vector2(x + c[1], y), E.T_LEGENDA, E.APAGADO, HORIZONTAL_ALIGNMENT_CENTER, c[2])
	for cls in D.mais_jogados(g, 5):
		var hd: Dictionary = p.get("heroes", {}).get(cls, {})
		var n := int(hd.get("g", 0))
		var cor := E.MARFIM if n > 0 else E.APAGADO
		retrato(g, cls, Rect2(x + 2, y + 9, 26, 26), n == 0)
		C.texto(g, D.nome_heroi(g, cls), Vector2(x + 38, y + 27), E.T_CORPO, cor, HORIZONTAL_ALIGNMENT_LEFT, 108)
		var ml: Array = PRG.mastery_level(int(hd.get("mxp", 0)))
		var v := [str(n), D.pct(hd.get("w", 0), n), "%.1f" % D.kda(hd) if n > 0 else "-", "%d %s" % [ml[0], C.UI.IDIOMA.t(str(ml[1]))]]
		for i in range(4):
			C.texto(g, v[i], Vector2(x + colunas[i][1], y + 27), E.T_CORPO, E.OURO if i == 3 and n > 0 else cor, HORIZONTAL_ALIGNMENT_CENTER, colunas[i][2])
		y += 34.0


static func _historico(g) -> void:
	var r := dir_rect()
	C.painel(g, r)
	C.nobre(g, TX.t("perfil.historico"), r.position + Vector2(18, 30), E.T_SECAO, E.OURO_CLARO)
	if g.hist.is_empty():
		C.vazio(g, r, "espadas", TX.t("perfil.sem_partidas"), TX.t("perfil.sem_partidas_info"))
		return
	C.texto(g, TX.t("perfil.ultimas", [g.hist.size()]), Vector2(r.position.x, r.position.y + 29), E.T_LEGENDA + 1, E.APAGADO, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 22)
	var maximo := maxi(0, g.hist.size() - PARTIDAS)
	_pos = clampi(_pos, 0, maximo)
	for k in range(mini(PARTIDAS, g.hist.size() - _pos)):
		_partida(g, partida_rect(k), g.hist[_pos + k])
	C.rolagem(g, Rect2(r.end.x - 15, r.position.y + 46, 5, PARTIDAS * 60 - 6), _pos, maximo, PARTIDAS)


static func _partida(g, r: Rect2, h: Dictionary) -> void:
	var saiu: bool = h.get("left", false)
	var venceu: bool = h.get("win", false)
	var cor := E.APAGADO if saiu else (E.BOM if venceu else E.RUIM)
	C.linha(g, r, Vector2.INF, false, false)
	g.draw_rect(Rect2(r.position + Vector2(0, 6), Vector2(3, r.size.y - 12)), cor)
	retrato(g, str(h.get("hero", "")), Rect2(r.position.x + 12, r.position.y + 8, 38, 38))
	var x := r.position.x + 62.0
	var w := r.size.x - 62.0
	C.nobre(g, TX.t("perfil.abandono" if saiu else ("perfil.vitoria" if venceu else "perfil.derrota")), Vector2(x, r.position.y + 21), E.T_DESTAQUE, cor)
	var modo := C.UI.IDIOMA.t(str(D.json("modos_menu.json").get("rotulos", {}).get(str(h.get("mode", "")), str(h.get("mode", "")))))
	if str(h.get("vs", "")) == "bots":
		modo += "  ·  " + C.UI.IDIOMA.t(TX.t("perfil.contra_bots")) + " (" + C.UI.IDIOMA.t(str(g.DIFF_NAMES[clampi(int(h.get("diff", 1)), 0, 2)])) + ")"
	C.texto(g, modo, Vector2(x, r.position.y + 35), E.T_LEGENDA + 1, E.TEXTO, HORIZONTAL_ALIGNMENT_LEFT, w * 0.46)
	C.texto(g, D.data_hora(str(h.get("date", ""))), Vector2(x, r.position.y + 48), E.T_LEGENDA, E.APAGADO, HORIZONTAL_ALIGNMENT_LEFT, w * 0.46)
	var dur := int(h.get("dur", 0))
	var blocos := [[str(h.get("score", "")), "%d:%02d" % [dur / 60, dur % 60], E.MARFIM],
		["%d / %d / %d" % [int(h.get("k", 0)), int(h.get("d", 0)), int(h.get("a", 0))], TX.t("perfil.de_dano", [int(h.get("dmg", 0))]), E.MARFIM],
		["+%d XP" % int(h.get("xp", 0)), TX.t("ouro.ganho", [int(h["ouro"])]) if int(h.get("ouro", 0)) > 0 else "", E.INFO]]
	if blocos[0][0] == "":      # a Ascensão não tem placar de rodadas: fica só a duração
		blocos[0] = [blocos[0][1], "", E.TEXTO]
	var bw := w * 0.54 / 3.0
	for i in range(3):
		var bx := x + w * 0.46 + i * bw
		C.texto(g, blocos[i][0], Vector2(bx, r.position.y + 25), E.T_DESTAQUE, blocos[i][2], HORIZONTAL_ALIGNMENT_CENTER, bw - 4)
		C.texto(g, blocos[i][1], Vector2(bx, r.position.y + 42), E.T_LEGENDA + 1, E.APAGADO if i < 2 else E.OURO, HORIZONTAL_ALIGNMENT_CENTER, bw - 4)


static func click(g, mp: Vector2) -> void:
	click_subabas(g, mp)


static func wheel(g, d: int) -> void:
	_pos = C.rolar(_pos, d, g.hist.size() - PARTIDAS)


static func ao_topo() -> void:
	_pos = 0
