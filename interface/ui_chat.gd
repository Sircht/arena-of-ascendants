extends RefCounted
# CHAT COM ABAS estilo Albion, desenho próprio do Arena.
# Configurável pela engrenagem: abas visíveis, cor por canal, tamanho, opacidade,
# posição, linhas do histórico, horário, prefixo e aviso de não lidas.
# Tudo fica em g.settings (salvo por ui_pause.save_settings) e vale na hora.
# Quem recebe cada mensagem continua sendo o anfitrião em rede/chat.gd.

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
const PALETA := [Color(0.94, 0.92, 0.86), Color(0.45, 0.95, 0.62), Color(0.92, 0.58, 1.0),
	Color(0.55, 0.82, 1.0), Color(1.0, 0.62, 0.42), Color(1.0, 0.82, 0.35), Color(0.45, 0.92, 0.92)]
const OURO := Color(0.94, 0.7, 0.29)
const TAMANHOS := {
	"compacto": {"w": 340.0, "h": 150.0, "fonte": 10},
	"normal": {"w": 404.0, "h": 190.0, "fonte": 11},
	"grande": {"w": 470.0, "h": 232.0, "fonte": 13},
}
const PADRAO := {
	"chat_tamanho": "normal", "chat_fonte_pct": 100, "chat_opacidade": 0.9, "chat_posicao": "esquerda",
	"chat_linhas": 7, "chat_horario": false, "chat_prefixo": true, "chat_nao_lidas": true,
	"chat_canais": ["geral", "equipe", "sussurro", "sistema", "combate"], "chat_cores": {},
}


static func cfg(g) -> Dictionary:
	var out := PADRAO.duplicate(true)
	if g != null and g.get("settings") is Dictionary:
		for k in PADRAO:
			if g.settings.has(k):
				out[k] = g.settings[k]
	if not TAMANHOS.has(str(out.chat_tamanho)):
		out.chat_tamanho = "normal"
	out.chat_fonte_pct = clampi(int(roundf(float(out.chat_fonte_pct) / 5.0) * 5.0), 80, 140)
	out.chat_opacidade = clampf(roundf(float(out.chat_opacidade) * 20.0) / 20.0, 0.4, 1.0)
	out.chat_linhas = clampi(int(out.chat_linhas), 3, 12)
	if not str(out.chat_posicao) in ["esquerda", "direita"]:
		out.chat_posicao = "esquerda"
	var canais: Array = []
	if out.chat_canais is Array:
		for c in out.chat_canais:
			if str(c) in CANAIS and not str(c) in canais:
				canais.append(str(c))
	out.chat_canais = canais if not canais.is_empty() else ["geral"]
	if not out.chat_cores is Dictionary:
		out.chat_cores = {}
	return out


static func salvar(g, chave: String, valor) -> void:
	g.settings[chave] = valor
	if g.get("UIPA") != null:
		g.UIPA.save_settings(g)
	aplicar_layout(g)


static func canais_visiveis(g) -> Array:
	return cfg(g).chat_canais


static func cor(g, canal: String) -> Color:
	var cores: Dictionary = cfg(g).chat_cores
	if cores.has(canal):
		return Color.html(str(cores[canal])) if Color.html_is_valid(str(cores[canal])) else CORES.get(canal, Color.WHITE)
	return CORES.get(canal, Color.WHITE)


static func fonte(g) -> int:
	var c := cfg(g)
	return maxi(8, roundi(float(TAMANHOS[c.chat_tamanho].fonte) * float(c.chat_fonte_pct) / 100.0))


static func painel_partida(g = null) -> Rect2:
	var c := cfg(g)
	var t: Dictionary = TAMANHOS[c.chat_tamanho]
	var x := 12.0 if c.chat_posicao == "esquerda" else 948.0 - float(t.w)
	return Rect2(x, 546.0 - float(t.h), float(t.w), float(t.h))


static func painel_lobby(g = null) -> Rect2:
	# Lobby tem layout próprio, mas respeita tamanho e opacidade escolhidos.
	var t: Dictionary = TAMANHOS[cfg(g).chat_tamanho]
	var h := minf(float(t.h), 150.0)
	return Rect2(148, 524.0 - h, minf(float(t.w) + 26.0, 470.0), h)


static func engrenagem_rect(painel: Rect2) -> Rect2:
	return Rect2(painel.end.x - 27, painel.position.y + 2, 24, 20)


static func aba_rect(g, painel: Rect2, i: int) -> Rect2:
	var n := maxi(1, canais_visiveis(g).size())
	var larg := (painel.size.x - 29.0) / n
	return Rect2(painel.position.x + i * larg, painel.position.y, larg, 24)


static func entrada_rect(painel: Rect2) -> Rect2:
	return Rect2(painel.position.x + 6, painel.end.y - 34, painel.size.x - 12, 28)


static func historico_rect(painel: Rect2) -> Rect2:
	return Rect2(painel.position.x + 6, painel.position.y + 28, painel.size.x - 12, painel.size.y - 66)


static func aplicar_layout(g) -> void:
	if g == null or g.get("le_chat") == null:
		return
	var painel: Rect2 = g.chat_painel() if g.has_method("chat_painel") else painel_partida(g)
	var entrada := entrada_rect(painel)
	g.le_chat.position = entrada.position
	g.le_chat.size = entrada.size
	g.le_chat.add_theme_font_size_override("font_size", fonte(g) + 1)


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
			if canal != g.chat_tab and canal in canais_visiveis(g):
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


static func linha(m: Dictionary, prefixo := true, horario := false) -> String:
	var canal := str(m.get("c", "geral"))
	var autor := str(m.get("a", ""))
	var texto := str(m.get("x", ""))
	var pre := ""
	if horario:
		var t := maxi(0, int(m.get("t", 0)))
		pre += "[%d:%02d] " % [t / 60, t % 60]
	if prefixo and canal != "geral":
		pre += "[%s] " % ROTULOS.get(canal, canal)
	match canal:
		"sussurro":
			var alvo := str(m.get("alvo", ""))
			return pre + ("%s para %s: %s" % [autor, alvo, texto] if alvo != "" else "%s: %s" % [autor, texto])
		"sistema", "combate":
			return pre + texto
		_:
			return pre + ("%s: %s" % [autor, texto] if autor != "" else texto)


# ---------------------------------------------------------------- configurações
static func config_rect(painel: Rect2) -> Rect2:
	var w := minf(430.0, painel.size.x + 26.0)
	var x := clampf(painel.position.x, 8.0, 952.0 - w)
	var h := 309.0
	var y := maxf(8.0, painel.position.y - h - 8.0)
	return Rect2(x, y, w, h)


static func _linhas_config() -> Array:
	return [
		["tamanho", "Tamanho"], ["fonte", "Fonte"], ["opacidade", "Opacidade"], ["posicao", "Posição"],
		["linhas", "Linhas do histórico"], ["horario", "Mostrar horário"],
		["prefixo", "Prefixo do canal"], ["nao_lidas", "Aviso de não lidas"],
	]


static func _valor_config(g, id: String) -> String:
	var c := cfg(g)
	match id:
		"tamanho": return str(c.chat_tamanho).capitalize()
		"fonte": return "%d%%" % int(c.chat_fonte_pct)
		"opacidade": return "%d%%" % roundi(float(c.chat_opacidade) * 100.0)
		"posicao": return "Esquerda" if c.chat_posicao == "esquerda" else "Direita"
		"linhas": return "%d" % int(c.chat_linhas)
		"horario": return "Ligado" if c.chat_horario else "Desligado"
		"prefixo": return "Ligado" if c.chat_prefixo else "Desligado"
		"nao_lidas": return "Ligado" if c.chat_nao_lidas else "Desligado"
	return ""


static func _alternar(g, id: String, dir: int) -> void:
	var c := cfg(g)
	match id:
		"tamanho":
			var ordem := ["compacto", "normal", "grande"]
			salvar(g, "chat_tamanho", ordem[(ordem.find(c.chat_tamanho) + dir + 3) % 3])
		"opacidade":
			salvar(g, "chat_opacidade", clampf(roundf((float(c.chat_opacidade) + 0.1 * dir) * 10.0) / 10.0, 0.4, 1.0))
		"posicao":
			salvar(g, "chat_posicao", "direita" if c.chat_posicao == "esquerda" else "esquerda")
		"linhas":
			salvar(g, "chat_linhas", clampi(int(c.chat_linhas) + dir, 3, 12))
		"horario": salvar(g, "chat_horario", not c.chat_horario)
		"prefixo": salvar(g, "chat_prefixo", not c.chat_prefixo)
		"nao_lidas": salvar(g, "chat_nao_lidas", not c.chat_nao_lidas)
	g.sfx.play("click", -8.0)
	g.queue_redraw()



static func _slider_frac(g, id: String) -> float:
	var c := cfg(g)
	match id:
		"fonte": return (float(c.chat_fonte_pct) - 80.0) / 60.0
		"opacidade": return (float(c.chat_opacidade) - 0.4) / 0.6
		"linhas": return (float(c.chat_linhas) - 3.0) / 9.0
	return 0.0


static func _slider_rect(r: Rect2, y: float) -> Rect2:
	return Rect2(r.end.x - 202.0, y + 7.0, 138.0, 7.0)


static func _definir_slider(g, id: String, frac: float) -> void:
	frac = clampf(frac, 0.0, 1.0)
	match id:
		"fonte": salvar(g, "chat_fonte_pct", clampi(int(roundf((80.0 + frac * 60.0) / 5.0) * 5.0), 80, 140))
		"opacidade": salvar(g, "chat_opacidade", clampf(roundf((0.4 + frac * 0.6) * 20.0) / 20.0, 0.4, 1.0))
		"linhas": salvar(g, "chat_linhas", clampi(roundi(3.0 + frac * 9.0), 3, 12))
	g.queue_redraw()


static func arrastar_slider(g, painel: Rect2, mp: Vector2) -> bool:
	var id := str(g.get("chat_slider_ativo"))
	if not id in ["fonte", "opacidade", "linhas"]:
		return false
	var r := config_rect(painel)
	var y := r.position.y + 48.0
	for item in _linhas_config():
		if item[0] == id:
			var trilho := _slider_rect(r, y)
			_definir_slider(g, id, (mp.x - trilho.position.x) / trilho.size.x)
			return true
		y += 23.0
	return false


static func soltar_slider(g) -> void:
	if str(g.get("chat_slider_ativo")) != "":
		g.chat_slider_ativo = ""
		if g.get("UIPA") != null:
			g.UIPA.save_settings(g)
		g.queue_redraw()

static func desenhar_config(g, painel: Rect2, mp: Vector2) -> void:
	var r := config_rect(painel)
	g.draw_rect(r, Color(0.025, 0.03, 0.05, 0.97))
	g.draw_rect(r, Color(OURO, 0.85), false, 1.2)
	UI.text(g, "CONFIGURAR CHAT", Vector2(r.position.x + 14, r.position.y + 22), 14, OURO, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	UI.text(g, "arraste os sliders, fica salvo", Vector2(r.position.x + 14, r.position.y + 38), 10, Color(0.72, 0.74, 0.82))
	var y := r.position.y + 48.0
	for item in _linhas_config():
		var linha_r := Rect2(r.position.x + 12, y, r.size.x - 24, 21)
		if linha_r.has_point(mp):
			g.draw_rect(linha_r, Color(1, 1, 1, 0.06))
		UI.text(g, item[1], Vector2(linha_r.position.x + 4, y + 15), 12, Color.WHITE)
		if item[0] in ["fonte", "opacidade", "linhas"]:
			var trilho := _slider_rect(r, y)
			var frac := _slider_frac(g, item[0])
			var ativo: bool = str(g.get("chat_slider_ativo")) == item[0] or trilho.grow(6).has_point(mp)
			g.draw_rect(trilho, Color(0.08, 0.09, 0.13, 0.98))
			g.draw_rect(Rect2(trilho.position, Vector2(trilho.size.x * frac, trilho.size.y)), Color(OURO, 0.95))
			g.draw_rect(trilho, Color(OURO, 0.75 if ativo else 0.42), false, 1.0)
			var botao := Vector2(trilho.position.x + trilho.size.x * frac, trilho.get_center().y)
			g.draw_circle(botao, 8.0 if ativo else 7.0, Color(1, 0.9, 0.68))
			g.draw_circle(botao, 8.0 if ativo else 7.0, Color(0.28, 0.18, 0.05), false, 1.4)
			UI.text(g, _valor_config(g, item[0]), Vector2(r.end.x - 58, y + 15), 11, Color(1, 0.92, 0.78), HORIZONTAL_ALIGNMENT_RIGHT, 42, true)
		else:
			var valor := Rect2(linha_r.end.x - 126, y + 1, 122, 19)
			g.draw_rect(valor, Color(0.16, 0.12, 0.05, 0.95))
			g.draw_rect(valor, Color(OURO, 0.55), false, 1.0)
			UI.text(g, "<  %s  >" % _valor_config(g, item[0]), Vector2(valor.position.x, y + 15), 11, Color(1, 0.92, 0.78), HORIZONTAL_ALIGNMENT_CENTER, valor.size.x, true)
		y += 23.0
	y += 4.0
	UI.text(g, "ABAS E CORES", Vector2(r.position.x + 14, y + 12), 11, OURO, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	UI.text(g, "olho mostra ou esconde, bolinha troca a cor", Vector2(r.position.x + 112, y + 12), 10, Color(0.72, 0.74, 0.82))
	y += 18.0
	var visiveis := canais_visiveis(g)
	for i in CANAIS.size():
		var canal: String = CANAIS[i]
		var col := i % 3
		var row := i / 3
		var cr := Rect2(r.position.x + 12 + col * ((r.size.x - 24) / 3.0), y + row * 27.0, (r.size.x - 32) / 3.0, 24)
		var ativa: bool = canal in visiveis
		g.draw_rect(cr, Color(1, 1, 1, 0.07) if ativa else Color(0, 0, 0, 0.35))
		g.draw_rect(cr, Color(cor(g, canal), 0.8 if ativa else 0.3), false, 1.0)
		g.draw_circle(Vector2(cr.position.x + 13, cr.get_center().y), 6.0, cor(g, canal))
		UI.text(g, ROTULOS[canal], Vector2(cr.position.x + 24, cr.position.y + 16), 11, Color.WHITE if ativa else Color(0.55, 0.56, 0.6), HORIZONTAL_ALIGNMENT_LEFT, cr.size.x - 48, true)
		UI.text(g, "◉" if ativa else "○", Vector2(cr.end.x - 24, cr.position.y + 16), 12, OURO if ativa else Color(0.6, 0.6, 0.62), HORIZONTAL_ALIGNMENT_CENTER, 20.0, true)


static func clique_config(g, painel: Rect2, mp: Vector2) -> bool:
	var r := config_rect(painel)
	if not r.has_point(mp):
		return false
	var y := r.position.y + 48.0
	for item in _linhas_config():
		if item[0] in ["fonte", "opacidade", "linhas"]:
			var trilho := _slider_rect(r, y)
			if trilho.grow(7).has_point(mp):
				g.chat_slider_ativo = item[0]
				_definir_slider(g, item[0], (mp.x - trilho.position.x) / trilho.size.x)
				return true
		else:
			var valor := Rect2(r.end.x - 138, y + 1, 122, 19)
			if valor.has_point(mp):
				_alternar(g, item[0], -1 if mp.x < valor.get_center().x else 1)
				return true
		y += 23.0
	y += 22.0
	var visiveis := canais_visiveis(g).duplicate()
	for i in CANAIS.size():
		var canal: String = CANAIS[i]
		var col := i % 3
		var row := i / 3
		var cr := Rect2(r.position.x + 12 + col * ((r.size.x - 24) / 3.0), y + row * 27.0, (r.size.x - 32) / 3.0, 24)
		if not cr.has_point(mp):
			continue
		if mp.x < cr.position.x + 22.0:
			var atual := cor(g, canal)
			var idx := 0
			for j in PALETA.size():
				if PALETA[j].is_equal_approx(atual):
					idx = j
			var cores: Dictionary = cfg(g).chat_cores.duplicate()
			cores[canal] = PALETA[(idx + 1) % PALETA.size()].to_html(false)
			salvar(g, "chat_cores", cores)
		else:
			if canal in visiveis:
				if visiveis.size() > 1:
					visiveis.erase(canal)
			else:
				visiveis.append(canal)
				visiveis.sort_custom(func(a, b): return CANAIS.find(a) < CANAIS.find(b))
			salvar(g, "chat_canais", visiveis)
			if not g.chat_tab in visiveis:
				selecionar(g, visiveis[0])
		g.sfx.play("click", -8.0)
		g.queue_redraw()
		return true
	return true


# ---------------------------------------------------------------- desenho
static func desenhar(g, painel: Rect2, mp: Vector2, compacto := false) -> void:
	atualizar_nao_lidas(g)
	var c := cfg(g)
	var visiveis := canais_visiveis(g)
	if not g.chat_tab in visiveis:
		g.chat_tab = visiveis[0]
	var op := float(c.chat_opacidade)
	g.draw_rect(painel, Color(0.025, 0.03, 0.045, op))
	g.draw_rect(painel, Color(0.48, 0.38, 0.22, minf(1.0, op + 0.1)), false, 1.0)
	for i in visiveis.size():
		var canal: String = visiveis[i]
		var r := aba_rect(g, painel, i)
		var ativa: bool = canal == g.chat_tab
		var cor_canal := cor(g, canal)
		g.draw_rect(r, Color(cor_canal.r, cor_canal.g, cor_canal.b, 0.24) if ativa else Color(1, 1, 1, 0.045))
		if r.has_point(mp) and not ativa:
			g.draw_rect(r, Color(1, 1, 1, 0.08))
		g.draw_line(Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.end.y), cor_canal if ativa else Color(0.35, 0.32, 0.28), 2.0 if ativa else 1.0)
		var rotulo: String = ROTULOS[canal]
		var nao_lidas := int(g.chat_nao_lidas.get(canal, 0)) if c.chat_nao_lidas else 0
		if nao_lidas > 0:
			rotulo += " %d" % mini(nao_lidas, 99)
		UI.text(g, rotulo, Vector2(r.position.x, r.position.y + 16), maxi(10, fonte(g) - (1 if compacto else 0)),
			cor_canal if ativa or nao_lidas > 0 else Color(0.72, 0.7, 0.68),
			HORIZONTAL_ALIGNMENT_CENTER, r.size.x, true)
	var gear := engrenagem_rect(painel)
	g.draw_rect(gear, Color(OURO, 0.22) if gear.has_point(mp) or g.chat_config_open else Color(1, 1, 1, 0.05))
	# engrenagem recortada da folha de elementos do Chat, fundo limpo
	g.draw_texture_rect(preload("res://assets/ui/hud/engrenagem.png"), gear.grow(-2.0), false, Color.WHITE if gear.has_point(mp) or g.chat_config_open else Color(1, 1, 1, 0.8))
	var hist := historico_rect(painel)
	var lista := mensagens(g)
	var altura_linha := float(fonte(g) + 5)
	var cabem := maxi(3, int(hist.size.y / altura_linha))
	var por_pagina := mini(cabem, int(c.chat_linhas))
	g.chat_scroll = clampi(g.chat_scroll, 0, maxi(0, lista.size() - por_pagina))
	var fim: int = lista.size() - g.chat_scroll
	var inicio: int = maxi(0, fim - por_pagina)
	if lista.is_empty():
		UI.text(g, "Sem mensagens nesta aba.", Vector2(hist.position.x + 4, hist.position.y + 16), fonte(g), Color(0.62, 0.64, 0.7))
	for i in range(inicio, fim):
		var m: Dictionary = lista[i]
		var canal := str(m.get("c", "geral"))
		UI.text(g, linha(m, c.chat_prefixo, c.chat_horario), Vector2(hist.position.x + 4, hist.position.y + fonte(g) + 4 + (i - inicio) * altura_linha),
			fonte(g), cor(g, canal), HORIZONTAL_ALIGNMENT_LEFT, hist.size.x - 8, true)
	if g.chat_scroll > 0:
		UI.text(g, "histórico, roda do mouse volta", Vector2(hist.end.x - 150, hist.position.y + 12), 9, OURO,
			HORIZONTAL_ALIGNMENT_RIGHT, 146)
	if not g.chat_open:
		var r := entrada_rect(painel)
		g.draw_rect(r, Color(0, 0, 0, 0.42))
		g.draw_rect(r, Color(0.42, 0.36, 0.26, 0.8), false, 1.0)
		UI.text(g, "ENTER conversa  ·  /e equipe  ·  /w nome sussurro", Vector2(r.position.x + 8, r.position.y + 18),
			fonte(g), Color(0.78, 0.76, 0.72), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 16, true)
	if g.chat_config_open:
		desenhar_config(g, painel, mp)


static func clique(g, painel: Rect2, mp: Vector2) -> bool:
	if g.chat_config_open and clique_config(g, painel, mp):
		return true
	if engrenagem_rect(painel).has_point(mp):
		g.chat_config_open = not g.chat_config_open
		g.sfx.play("click", -8.0)
		g.queue_redraw()
		return true
	var visiveis := canais_visiveis(g)
	for i in visiveis.size():
		if aba_rect(g, painel, i).has_point(mp):
			selecionar(g, visiveis[i])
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
