extends "res://interface/tela_modular.gd"
# TELA DE SELEÇÃO DE HERÓI da sala (1x1 e 3x3 em rede).
# Disposição aprovada pelo Christopher: barra de cima com título, MODO, TEMPO e CONFIRMAR; coluna
# SUA EQUIPE à esquerda com cada aliado em tempo real (foto, nome, herói, ESCOLHENDO/CONFIRMADO);
# herói grande no centro com nome enorme, função e habilidades; fileira dos 7 heróis embaixo.
#
# ESTA TELA SÓ MOSTRA. Quem decide é o anfitrião (rede/net.gd + rede/selecao_herois.gd):
# - clique num retrato = pedido "olhar" (net.sel_olhar); clique de novo, ENTER ou CONFIRMAR = "confirmar".
# - herói confirmado por um aliado vem do anfitrião em "bloqueados": fica escuro com cadeado.
# - se o anfitrião recusar (ex.: dois confirmaram juntos), chega o aviso e a faixa vermelha aparece.
#
# Peças: assets/interface/selecao/ · Layout: data/selecao_layout.json · Textos: data/textos_selecao.json
# Guia: assets/interface/selecao/COMO-TROCAR.md

const ARQ_LAYOUT := "res://data/selecao_layout.json"
const ARQ_TEXTOS := "res://data/textos_selecao.json"
const UI := preload("res://interface/ui.gd")
const SK_ORDEM := [["b", 0, "M1"], ["q", 1, "Q"], ["e", 2, "E"], ["s", 4, "SHIFT"], ["r", 3, "R"]]

var olhando := ""          # herói que ESTE jogador está vendo no centro (segue o anfitrião)
var anim := 0.0            # tempo desde a última troca de herói no centro (entrada deslizando)
var t := 0.0


func _init(jogo = null) -> void:
	super(jogo, ARQ_LAYOUT, ARQ_TEXTOS)


# ---------------------------------------------------------------- dados que vêm da rede
func estado() -> Dictionary:
	return g.net.sel_estado if g != null else {}


func meu_id() -> int:
	return g.multiplayer.get_unique_id() if g != null and g.multiplayer.has_multiplayer_peer() else 1


func eu() -> Dictionary:
	for j in estado().get("jogadores", []):
		if int(j["id"]) == meu_id():
			return j
	return {}


func bloqueados() -> Array:
	return estado().get("bloqueados", [])


func confirmei() -> bool:
	return str(eu().get("estado", "")) == "confirmado"


func grade() -> Array:
	return L.get("herois_grade", {}).get("ordem", ["arc", "dk", "war", "brom", "mag", "ves"])


func jogavel(cls: String) -> bool:
	return g != null and cls in g.ORDER


func tempo_restante() -> float:
	var e := estado()
	if e.get("fechada", false):
		return 0.0
	return maxf(0.0, float(e.get("tempo", 0.0)) - g.net.sel_relogio)


# ---------------------------------------------------------------- ações
func escolher(cls: String) -> void:
	if not jogavel(cls) or confirmei():
		return
	if cls in bloqueados():
		g.net._sel_aviso_local("repetido")   # aviso na hora; o anfitrião também recusaria
		return
	if cls == olhando and str(eu().get("cls", "")) == cls:
		confirmar()
		return
	olhando = cls
	anim = 0.0
	g.sfx.play("select", -4.0, 1.0 + grade().find(cls) * 0.04)
	g.net.sel_olhar(cls)


func confirmar() -> void:
	if confirmei():
		return
	var cls := olhando if olhando != "" else str(eu().get("cls", ""))
	if not jogavel(cls):
		return
	g.net.sel_confirmar(cls)


func tecla(code: int) -> void:
	var gr := grade()
	match code:
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			confirmar()
		KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D:
			var d := -1 if code in [KEY_LEFT, KEY_A] else 1
			var i := gr.find(olhando)
			for n in gr.size():
				i = posmod(i + d, gr.size())
				if jogavel(gr[i]):
					escolher(gr[i])
					return
		_:
			var i := code - KEY_1
			if i >= 0 and i < gr.size():
				escolher(gr[i])


# ---------------------------------------------------------------- entrada
func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	t += delta
	anim += delta
	# primeiro estado: o centro mostra o herói que eu já tinha na sala
	if olhando == "" or (confirmei() and olhando != str(eu().get("cls", ""))):
		var c := str(eu().get("cls", ""))
		if c != "":
			olhando = c
			anim = 0.0
	queue_redraw()


func _gui_input(ev: InputEvent) -> void:
	var mm := ev as InputEventMouseMotion
	if mm != null:
		var h := alvo_em(mm.position)
		if h != hover:
			hover = h
			if h != "" and g != null and g.settings.get("som_hover", true):
				g.sfx.play("hover", -12.0)
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if h != "" else Control.CURSOR_ARROW
	var mb := ev as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		var id := alvo_em(mb.position)
		if id == "confirmar":
			confirmar()
		elif id.begins_with("heroi:"):
			escolher(id.trim_prefix("heroi:"))
		accept_event()


func _unhandled_key_input(ev: InputEvent) -> void:
	var ke := ev as InputEventKey
	if ke != null and ke.pressed and not ke.echo and is_visible_in_tree():
		tecla(ke.keycode)
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- desenho
func _draw() -> void:
	recalcular()
	alvos.clear()
	var fd := peca("fundo")
	fundo_cobrir(textura(str(fd.get("arquivo", ""))) if visivel("fundo") else null, Color.from_string(str(fd.get("veu", "#050b1cb0")), Color(0, 0, 0, 0.6)))
	_heroi_centro()
	_topo()
	_equipe()
	_grade()
	_aviso()
	texto_peca("dica_teclas", tx("dica_teclas"), cor("texto_suave"))


func _topo() -> void:
	peca_png("barra_topo")
	texto_peca("titulo_jogo", tx("titulo_jogo"))
	texto_peca("titulo_tela", tx("titulo_tela"))
	peca_png("caixa_modo")
	texto_peca("texto_modo", tx("modo_" + str(g.net.lobby_mode)))
	peca_png("caixa_tempo")
	var s := tempo_restante()
	var alerta := s <= float(L.get("tempo_alerta_s", 10)) and not confirmei()
	var c_tempo := cor("bloqueado") if alerta and fmod(t, 0.6) < 0.3 else cor("ouro")
	texto("00:%02d" % ceili(s), ponto(peca("texto_tempo")), float(peca("texto_tempo").get("tamanho", 52)), c_tempo, "titulo", "centro")
	texto_peca("texto_tempo_rotulo", tx("tempo_rotulo"))
	# CONFIRMAR: some o brilho depois de confirmado
	if visivel("botao_confirmar"):
		var d := peca("botao_confirmar")
		var tb := textura(str(d.get("arquivo", "")))
		var r := rect_de(d, tb)
		var ativo := not confirmei() and jogavel(olhando) and not olhando in bloqueados()
		if ativo:
			alvos["confirmar"] = r
		fatiado(tb, r, estado_botao("confirmar", ativo))
		texto(tx("confirmado") if confirmei() else tx("confirmar"), r.get_center(), float(d.get("tamanho_texto", 40)), cor("texto_botao"), "negrito", "centro", false)


func _equipe() -> void:
	peca_png("painel_equipe")
	texto_peca("titulo_equipe", tx("sua_equipe"))
	var d := peca("cartao_aliado")
	var lista: Array = estado().get("jogadores", [])
	var retratos: Dictionary = L.get("retratos", {})
	for i in lista.size():
		var j: Dictionary = lista[i]
		var mine := int(j["id"]) == meu_id()
		var desloc := Vector2(0, float(d.get("espaco", 174)) * i)
		var arq := str(d.get("arquivo_voce" if mine else "arquivo", ""))
		var r := peca_png("cartao_aliado", Color.WHITE, desloc, arq)
		var o := r.position / k - base / k   # canto do cartão no quadro 1920x1080
		var cls := str(j["cls"])
		var bot := bool(j["bot"])
		var conf: bool = j["estado"] == "confirmado"
		# foto de perfil (Coleção); sem foto, o retrato do herói que ele olha agora
		var fp := peca("foto_aliado")
		var cf := base + (o + Vector2(float(fp.get("x", 84)), float(fp.get("y", 78)))) * k
		var raio := float(fp.get("raio", 56)) * k
		# moldura equipada (pacote beta) substitui a decorativa do layout e cabe no slot da
		# foto, com a foto quadrada na abertura dela. Sem moldura, o desenho é o de antes.
		var moldura := str(j.get("moldura", ""))
		var rects_m := rects_moldura(moldura, cf, raio)
		var mod_foto := Color(1, 1, 1) if cls != "" or not bot else Color(0.5, 0.5, 0.6)
		if rects_m.is_empty():
			foto_perfil(str(j.get("icone", "")), cls, cf, raio, retratos, mod_foto)
		else:
			foto_quadrada(str(j.get("icone", "")), cls, (rects_m[1] as Rect2).grow(2.0), retratos, mod_foto)
		if not moldura_circulo(moldura, cf, raio):
			var tm := textura(str(fp.get("moldura", "")))
			if tm != null:
				draw_texture_rect(tm, Rect2(cf - Vector2.ONE * raio * 1.18, Vector2.ONE * raio * 2.36), false)
		var nome := str(j["n"]) + ("  (" + tx("voce") + ")" if mine else "")
		# adorno de nome (pacote beta) atrás do nome, deslocado para a direita da gema da arte
		var nd := peca("nome_aliado")
		var nome_o := o
		if adorno_atras(str(j.get("adorno", "")), Rect2(base + (o + Vector2(float(nd.get("x", 160)) - 6, 10)) * k, Vector2(260, 58) * k)):
			nome_o = o + Vector2(78, 2)
		texto_peca("nome_aliado", nome, Color.WHITE, nome_o)
		var heroi := nome_heroi(cls).to_upper() if cls != "" else (tx("bot_escolhe") if bot else tx("sem_heroi"))
		texto_peca("heroi_aliado", heroi, Color.WHITE, o)
		# selo: ESCOLHENDO (dourado), CONFIRMADO (verde) ou BOT
		var sd := peca("selo_aliado")
		var chave := "arquivo_bot" if bot and not conf else ("arquivo_confirmado" if conf else "arquivo_escolhendo")
		var ts := textura(str(sd.get(chave, "")))
		var rs := Rect2(base + (o + Vector2(float(sd.get("x", 230)), float(sd.get("y", 108)))) * k, Vector2(float(sd.get("largura", 210)), float(sd.get("altura", 40))) * k)
		var pulsa := 1.0 if conf or bot else 0.82 + 0.18 * sin(t * 5.0 + i)
		fatiado(ts, rs, Color(1, 1, 1, pulsa))
		var rot := tx("bot") if bot and not conf else (tx("confirmado") if conf else tx("escolhendo"))
		texto(rot, rs.get_center(), float(sd.get("tamanho_texto", 20)), cor("texto_selo_confirmado") if conf else cor("texto_selo"), "negrito", "centro", false)


func _heroi_centro() -> void:
	var cls := olhando
	if not jogavel(cls):
		return
	var e := clampf(anim / 0.3, 0.0, 1.0)
	var ease := 1.0 - pow(1.0 - e, 3.0)
	var col: Color = UI.CLS_COL.get(cls, Color(0.9, 0.75, 0.4))
	# splash cheia atrás, bem apagada (a arte que o jogo já tem: assets/<classe>/splash_rework.jpg)
	if visivel("splash_heroi"):
		var sp: Texture2D = load("res://assets/%s/splash_rework.jpg" % cls) if ResourceLoader.exists("res://assets/%s/splash_rework.jpg" % cls) else null
		var d := peca("splash_heroi")
		var r := rect_de(d, sp, Vector2((1.0 - ease) * 60.0, 0))
		if sp != null:
			splash_suave(sp, r, float(d.get("opacidade", 0.45)) * ease)
	# brilho na cor do herói e o herói recortado (assets/<classe>/selecao.png)
	if visivel("arte_heroi"):
		var d := peca("arte_heroi")
		var art := arte_heroi(cls)
		var pe := ponto(d) + Vector2((1.0 - ease) * 80.0 * k, sin(t * 1.6) * 4.0 * k)
		var h := float(d.get("altura_arte", 760)) * k
		for i in 5:
			draw_circle(pe - Vector2(0, h * 0.5), h * (0.42 - i * 0.06), Color(col.r, col.g, col.b, 0.035 + i * 0.012))
		draw_set_transform(pe + Vector2(0, -h * 0.02), 0.0, Vector2(1.0, 0.18))
		draw_circle(Vector2.ZERO, h * 0.28, Color(0, 0, 0, 0.45))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if art != null:
			var w := h * art.get_width() / float(art.get_height())
			draw_texture_rect(art, Rect2(pe.x - w * 0.5, pe.y - h, w, h), false, Color(1, 1, 1, ease))
	# nome enorme, função, título e habilidades
	var bd: Dictionary = g.BAL.get(cls, {})
	var en := idioma() == "en"
	texto_peca("nome_heroi", nome_heroi(cls).to_upper(), Color(1, 1, 1, ease), Vector2((1.0 - ease) * -40.0, 0))
	peca_png("faixa_funcao", Color(1, 1, 1, ease))
	var papel := str(bd.get("papel", ""))
	var funcoes: Dictionary = T.get(idioma(), {}).get("funcoes", {})
	var classe := str(bd.get("nome", ""))
	texto_peca("texto_funcao", "%s  ·  %s" % [str(funcoes.get(papel, papel.to_upper())), (IDIOMA.t(classe) if en else classe).to_upper()])
	var titulo := str(bd.get("titulo", ""))
	texto_peca("titulo_heroi", "%s, %s" % [nome_heroi(cls), IDIOMA.t(titulo) if en else titulo])
	peca_png("painel_habilidades")
	var hd := peca("habilidades")
	if visivel("habilidades"):
		var sks: Dictionary = bd.get("skills", {})
		var raio := float(hd.get("raio", 44)) * k
		for i in SK_ORDEM.size():
			var it: Array = SK_ORDEM[i]
			var c := ponto(hd) + Vector2(float(hd.get("espaco", 132)) * i * k + raio, raio)
			draw_circle(c, raio * 0.92, Color(0.04, 0.1, 0.26))
			var arte: Texture2D = UI.arte_skill(g, cls, int(it[1]))
			if arte != null:
				draw_texture_rect(arte, Rect2(c - Vector2.ONE * raio * 0.72, Vector2.ONE * raio * 1.44), false)
			var tm := textura(str(hd.get("moldura_ultimate" if it[0] == "r" else "moldura", "")))
			if tm != null:
				draw_texture_rect(tm, Rect2(c - Vector2.ONE * raio * 1.12, Vector2.ONE * raio * 2.24), false)
			var nome_sk := str(sks.get(it[0], {}).get("nome", ""))
			var tecla_txt: String = tx("ultimate") if it[0] == "r" else str(it[2])
			texto(tecla_txt, c + Vector2(0, -raio - 12.0 * k), float(hd.get("tamanho_tecla", 16)), cor("ouro_forte"), "negrito", "centro")
			texto((IDIOMA.t(nome_sk) if en else nome_sk).to_upper(), c + Vector2(0, raio + 22.0 * k), float(hd.get("tamanho_nome", 18)), cor("texto_claro"), "negrito", "centro", true, float(hd.get("espaco", 132)) - 6.0)
	var frase := str(bd.get("frase", ""))
	if visivel("frase_heroi") and frase != "":
		var d := peca("frase_heroi")
		var f := fonte(str(d.get("fonte", "texto")))
		var fs := maxi(6, int(float(d.get("tamanho", 23)) * k))
		draw_multiline_string(f, ponto(d) + Vector2(0, fs * 0.4), IDIOMA.t(frase) if en else frase, HORIZONTAL_ALIGNMENT_LEFT, float(d.get("largura", 640)) * k, fs, 2, cor(str(d.get("cor", "texto_claro"))))


## Splash cortada para caber no retângulo (sem distorcer), sumindo nas bordas (sem "caixa" visível).
func splash_suave(tex: Texture2D, r: Rect2, alfa: float) -> void:
	var ts := Vector2(tex.get_width(), tex.get_height())
	var esc := maxf(r.size.x / ts.x, r.size.y / ts.y)
	var src_tam := r.size / esc
	var src := Rect2((ts - src_tam) * Vector2(0.5, 0.25), src_tam)
	var xs := [0.0, 0.28, 0.72, 1.0]
	var ax := [0.0, 1.0, 1.0, 0.0]
	var ys := [0.0, 0.12, 0.7, 1.0]
	var ay := [0.0, 1.0, 1.0, 0.0]
	for i in 3:
		for j in 3:
			var pts := PackedVector2Array()
			var uvs := PackedVector2Array()
			var cs := PackedColorArray()
			for c in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var f := Vector2(xs[c[0]], ys[c[1]])
				pts.append(r.position + r.size * f)
				uvs.append((src.position + src.size * f) / ts)
				cs.append(Color(1, 1, 1, alfa * ax[c[0]] * ay[c[1]]))
			draw_polygon(pts, cs, uvs, tex)


func _grade() -> void:
	peca_png("faixa_herois")
	texto_peca("titulo_grade", tx("herois_titulo"))
	texto_peca("subtitulo_grade", tx("herois_sub"))
	if not visivel("grade"):
		return
	var d := peca("grade")
	var retratos: Dictionary = L.get("retratos", {})
	var em_breve: Dictionary = L.get("herois_grade", {}).get("nomes_em_breve", {})
	var bl := bloqueados()
	var raio := float(d.get("raio", 76)) * k
	var gr := grade()
	for i in gr.size():
		var cls: String = gr[i]
		var c := ponto(d) + Vector2(float(d.get("espaco", 196)) * i * k + raio, 0)
		var ok := jogavel(cls)
		var travado := cls in bl
		var sel := cls == olhando and ok
		var hov := hover == "heroi:" + cls
		var r := Rect2(c - Vector2.ONE * raio, Vector2.ONE * raio * 2.0)
		if ok:
			alvos["heroi:" + cls] = r
		var esc := 1.0 + (0.06 if sel else (0.03 if hov and not travado else 0.0))
		var rr := raio * esc
		if sel:
			for n in 4:
				draw_circle(c, rr * (1.28 - n * 0.06), Color(0.98, 0.8, 0.4, 0.05 + n * 0.03))
		if ok:
			var mod := Color(0.32, 0.32, 0.38) if travado or (confirmei() and not sel) else (Color(1.1, 1.1, 1.1) if hov else Color.WHITE)
			retrato_circulo(cls, c, rr * 0.9, mod, retratos)
		else:
			# herói que ainda não está no jogo (ex.: Aion): círculo escuro com interrogação
			draw_circle(c, rr * 0.9, Color(0.05, 0.08, 0.18))
			texto("?", c, 84.0, Color(0.55, 0.6, 0.75, 0.8), "titulo", "centro")
		var arq := "moldura_bloqueado" if travado or not ok else ("moldura_selecionado" if sel else "moldura")
		var tm := textura(str(d.get(arq, "")))
		if tm != null:
			draw_texture_rect(tm, Rect2(c - Vector2.ONE * rr * 1.12, Vector2.ONE * rr * 2.24), false)
		if travado:
			var tc := textura(str(d.get("cadeado", "")))
			if tc != null:
				var w := rr * 0.6
				var h := w * tc.get_height() / float(tc.get_width())
				draw_texture_rect(tc, Rect2(c + Vector2(-w * 0.5, rr * 0.25), Vector2(w, h)), false)
		var nome: String = nome_heroi(cls).to_upper() if ok else str(em_breve.get(cls, cls)).to_upper()
		var ny := c + Vector2(0, float(d.get("nome_y", 104)) * k)
		texto(nome, ny, float(d.get("tamanho_nome", 26)), cor("ouro") if sel else (cor("texto_suave") if not travado else cor("bloqueado")), "negrito", "centro")
		if travado or not ok:
			texto(tx("bloqueado") if travado else tx("em_breve"), ny + Vector2(0, 24.0 * k), 16.0, cor("bloqueado") if travado else cor("texto_suave"), "negrito", "centro")
		if ok:
			texto(str(i + 1), c + Vector2(raio * 0.72, -raio * 0.72), 18.0, cor("texto_claro"), "negrito", "centro")


func _aviso() -> void:
	if g.net.sel_aviso == "" or g.net.sel_aviso_t <= 0.0 or not visivel("aviso"):
		return
	var a := minf(1.0, g.net.sel_aviso_t * 2.0)
	var r := peca_png("aviso", Color(1, 1, 1, a))
	var avisos: Dictionary = T.get(idioma(), {}).get("avisos", {})
	var msg := str(avisos.get(g.net.sel_aviso, g.net.sel_aviso))
	texto(msg, r.get_center(), float(peca("aviso").get("tamanho_texto", 28)), Color(cor("texto_aviso"), a), "negrito", "centro")
