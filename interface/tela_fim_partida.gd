extends "res://interface/tela_modular.gd"
# TELA DE FIM DE PARTIDA (aparece antes das estatísticas de interface/ui_pos_partida.gd).
# Palavra gigante no fundo: VITÓRIA (dourado), DERROTA (carmesim) ou EMPATE; placar nos cantos de
# cima; os heróis da SUA equipe em pé lado a lado (arte assets/<classe>/selecao.png); um cartão
# translúcido embaixo de cada um com foto de perfil, herói, jogador, pontuação e K/D/A.
# MVP com selo: "MVP" se o melhor da partida é da sua equipe; senão o melhor da sua equipe ganha
# "MVP DA EQUIPE" (inclusive na derrota).
#
# NÚMEROS REAIS: tudo vem de g.boletim.final (nucleo/pos_partida.gd), fechado pelo anfitrião e
# enviado para cada convidado no h_end. Esta tela não calcula nada de partida, só lê.
# CONTINUAR (ou ENTER / ESPAÇO) abre as estatísticas que já existiam (g.pos_ui.abrir).
#
# Peças: assets/interface/fim_partida/ · Layout: data/fim_partida_layout.json · Textos: data/textos_fim_partida.json
# Guia: assets/interface/fim_partida/COMO-TROCAR.md

const ARQ_LAYOUT := "res://data/fim_partida_layout.json"
const ARQ_TEXTOS := "res://data/textos_fim_partida.json"
const SEL_LAYOUT := "res://data/selecao_layout.json"

var fim := {}          # cópia do boletim final
var eu := 0            # minha linha no boletim
var t := 0.0
var _retratos := {}


func _init(jogo = null) -> void:
	super(jogo, ARQ_LAYOUT, ARQ_TEXTOS)
	_retratos = ler_json(SEL_LAYOUT).get("retratos", {})


func abrir(final: Dictionary, indice: int) -> void:
	fim = final
	eu = indice
	t = 0.0
	carregar_dados()


# ---------------------------------------------------------------- leitura do boletim
func lista() -> Array:
	return fim.get("lista", [])


func minha() -> Dictionary:
	var l := lista()
	return l[eu] if eu >= 0 and eu < l.size() else {}


func meu_time() -> int:
	return int(minha().get("time", 0))


func equipe() -> Array:
	return lista().filter(func(r): return int(r.get("time", -1)) == meu_time())


## [meus pontos, pontos do melhor adversário]
func placar() -> Array:
	var meu := int(minha().get("pontos", 0))
	var outro := 0
	var achou := false
	for r in lista():
		if int(r.get("time", -1)) != meu_time():
			outro = int(r.get("pontos", 0)) if not achou else maxi(outro, int(r.get("pontos", 0)))
			achou = true
	return [meu, outro]


## "vitoria", "derrota" ou "empate"
func resultado() -> String:
	if bool(fim.get("caos", false)):
		return "vitoria" if int(minha().get("lugar", 2)) == 1 else "derrota"
	var p := placar()
	if p[0] == p[1]:
		return "empate"
	return "vitoria" if p[0] > p[1] else "derrota"


## id da linha com selo e qual selo ("mvp" ou "mvp_equipe")
func selo() -> Array:
	var mvp := int(fim.get("mvp", -1))
	for r in equipe():
		if int(r.get("id", -1)) == mvp:
			return [mvp, "mvp"]
	var melhor := -1
	var nota := -1.0
	for r in equipe():
		if float(r.get("nota", 0)) > nota:
			nota = float(r.get("nota", 0))
			melhor = int(r.get("id", -1))
	return [melhor, "mvp_equipe"]


func pontuacao(r: Dictionary) -> int:
	return roundi(float(r.get("nota", 0)) / maxf(1.0, float(L.get("pontuacao_divisor", 100))))


# ---------------------------------------------------------------- entrada
func continuar() -> void:
	if g != null and g.has_method("fim_continuar"):
		g.fim_continuar()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	t += delta
	queue_redraw()


func _gui_input(ev: InputEvent) -> void:
	var mm := ev as InputEventMouseMotion
	if mm != null:
		var h := alvo_em(mm.position)
		if h != hover:
			hover = h
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if h != "" else Control.CURSOR_ARROW
	var mb := ev as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		if alvo_em(mb.position) == "continuar" and t > 0.4:
			continuar()
		accept_event()


func _unhandled_key_input(ev: InputEvent) -> void:
	var ke := ev as InputEventKey
	if ke != null and ke.pressed and not ke.echo and is_visible_in_tree():
		if ke.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE] and t > 0.4:
			continuar()
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- desenho
func _draw() -> void:
	recalcular()
	alvos.clear()
	var res := resultado()
	var fd := peca("fundo")
	fundo_cobrir(textura(str(fd.get("arquivo", ""))) if visivel("fundo") else null, Color.from_string(str(fd.get("veu_" + res, "#061030c8")), Color(0, 0, 0, 0.75)))
	var c_res := cor(res)
	# luz da cor do resultado vindo de cima
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, size.y * 0.6), Vector2(0, size.y * 0.6)]),
		PackedColorArray([Color(c_res, 0.22), Color(c_res, 0.22), Color(c_res, 0.0), Color(c_res, 0.0)]))
	# palavra gigante (entra crescendo e assenta)
	if visivel("palavra"):
		var d := peca("palavra")
		var e := clampf(t / 0.5, 0.0, 1.0)
		var esc := 1.25 - 0.25 * (1.0 - pow(1.0 - e, 3.0))
		texto(tx(res), ponto(d), float(d.get("tamanho", 380)) * esc, Color(c_res, float(d.get("opacidade", 0.88)) * e), str(d.get("fonte", "titulo")), "centro", false)
	# placar
	var p := placar()
	texto_peca("placar_meu", str(p[0]), cor("placar_meu"))
	texto_peca("placar_inimigo", str(p[1]), cor("placar_inimigo"))
	peca_png("enfeite_placar_meu")
	peca_png("enfeite_placar_inimigo")
	peca_png("brilho_chao", Color(c_res, 1.0) if res == "derrota" else Color.WHITE)
	# heróis + cartões
	var eq := equipe()
	var hd: Dictionary = L.get("herois", {})
	var f := fileira(eq.size())
	var sl := selo()
	var k_tela := k
	var base_tela := base
	_reduzir(f["escala_heroi"], f["pe_heroi"], float(hd.get("pe_y", 800)))
	for i in eq.size():
		_heroi(eq[i], f["centro_x"] + (f["x"][i] - f["centro_x"]) / f["escala_heroi"], i, hd)
	k = k_tela
	base = base_tela
	_reduzir(f["escala_cartao"], f["pe_cartao"], f["pe_cartao"])
	for i in eq.size():
		_cartao(eq[i], f["centro_x"] + (f["x"][i] - f["centro_x"]) / f["escala_cartao"], i, res, sl)
	k = k_tela
	base = base_tela
	# botão continuar
	if visivel("botao_continuar"):
		var d := peca("botao_continuar")
		var tb := textura(str(d.get("arquivo", "")))
		var r := rect_de(d, tb)
		alvos["continuar"] = r
		fatiado(tb, r, estado_botao("continuar", t > 0.4))
		texto(tx("continuar"), r.get_center(), float(d.get("tamanho_texto", 36)), cor("texto_botao"), "negrito", "centro")
	texto_peca("rodape", tx("rodape") % [(IDIOMA.t(str(fim.get("mapa", ""))) if idioma() == "en" else str(fim.get("mapa", ""))).to_upper(), tx(res)])


## Lugar e tamanho da equipe para caber inteira na tela (medidas de 1920x1080). Até 3 jogadores nada
## muda; com mais gente os heróis se aproximam e, se ainda faltar espaço, heróis e cartões diminuem.
## x = centro de cada um; pe_cartao = base dos cartões, que não sai do lugar; pe_heroi = pés dos heróis.
func fileira(n: int) -> Dictionary:
	var hd: Dictionary = L.get("herois", {})
	var cd: Dictionary = L.get("cartao", {})
	var espaco := float(hd.get("espaco", 540))
	var centro := float(hd.get("centro_x", 960))
	var largura := float(cd.get("largura", 440))
	var vao := float(hd.get("vao_minimo", 20))
	var util := REF.x - 2.0 * float(hd.get("margem", 40))
	var passo := espaco
	var esc := 1.0
	if n > 1 and espaco * (n - 1) + largura > util:
		esc = minf(1.0, (util - vao * (n - 1)) / (largura * n))
		passo = (util - largura * esc) / (n - 1)
	var x := []
	for i in n:
		x.append(centro + passo * (i - (n - 1) * 0.5))
	var pe_cartao := float(cd.get("y", 700)) + float(cd.get("altura", 250))
	return {"x": x, "centro_x": centro, "escala_cartao": esc, "escala_heroi": passo / espaco,
		"pe_cartao": pe_cartao, "pe_heroi": pe_cartao - (pe_cartao - float(hd.get("pe_y", 800))) * esc}


## Diminui o que for desenhado em seguida, em volta do centro da fileira: a altura `de` do layout cai em `para`.
func _reduzir(esc: float, para: float, de: float) -> void:
	var cx := float(L.get("herois", {}).get("centro_x", 960))
	base += (Vector2(cx, para) - Vector2(cx, de) * esc) * k
	k *= esc


func _heroi(r: Dictionary, cx: float, i: int, hd: Dictionary) -> void:
	var art := arte_heroi(str(r.get("cls", "")))
	if art == null:
		return
	var e := clampf((t - 0.15 - i * 0.12) / float(hd.get("entrada_s", 0.45)), 0.0, 1.0)
	var ease := 1.0 - pow(1.0 - e, 3.0)
	var h := float(hd.get("altura", 640)) * k
	var w := h * art.get_width() / float(art.get_height())
	var pe := base + Vector2(cx, float(hd.get("pe_y", 800)) + (1.0 - ease) * 40.0) * k
	draw_set_transform(pe, 0.0, Vector2(1.0, 0.16))
	draw_circle(Vector2.ZERO, w * 0.3, Color(0, 0, 0, 0.5 * ease))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_texture_rect(art, Rect2(pe.x - w * 0.5, pe.y - h, w, h), false, Color(1, 1, 1, ease))


## Adorno na altura toda de `r`: as pontas não deformam, só o meio liso da arte encurta.
## meio = [início, fim] desse trecho liso, em fração da largura. Devolve o espaço livre para o nome.
func _adorno_curto(id: String, arte: Texture2D, r: Rect2, meio: Array, mod: Color) -> Rect2:
	var ts := arte.get_size()
	var inteira := ts.x * r.size.y / ts.y   # largura que a arte teria sem encurtar
	var esq := inteira * float(meio[0])
	var dir := inteira * (1.0 - float(meio[1]))
	var xs := [r.position.x, r.position.x + esq, r.end.x - dir, r.end.x]
	var us := [0.0, ts.x * float(meio[0]), ts.x * float(meio[1]), ts.x]
	for i in 3:
		draw_texture_rect_region(arte, Rect2(xs[i], r.position.y, xs[i + 1] - xs[i], r.size.y), Rect2(us[i], 0, us[i + 1] - us[i], ts.y), mod)
	var mi: Array = load("res://nucleo/colecao.gd").item_exclusivo(id).get("miolo", [0, 1])
	var x0 := r.position.x + inteira * float(mi[0])
	return Rect2(x0, r.position.y, r.end.x - inteira * (1.0 - float(mi[1])) - x0, r.size.y)


func _cartao(r: Dictionary, cx: float, i: int, res: String, sl: Array) -> void:
	var cd: Dictionary = L.get("cartao", {})
	var w := float(cd.get("largura", 440))
	var h := float(cd.get("altura", 250))
	var e := clampf((t - 0.35 - i * 0.1) / 0.35, 0.0, 1.0)
	var a := e
	var o := Vector2(cx - w * 0.5, float(cd.get("y", 700)) + (1.0 - e) * 30.0)   # canto do cartão (1920x1080)
	var tem_selo := int(r.get("id", -2)) == int(sl[0])
	var arq := "arquivo_mvp" if tem_selo else ("arquivo_derrota" if res == "derrota" else "arquivo")
	var tc := textura(str(cd.get(arq, "")))
	if tc != null:
		draw_texture_rect(tc, Rect2(base + o * k, Vector2(w, h) * k), false, Color(1, 1, 1, a))
	var at := func(nome: String) -> Vector2:
		var d := peca(nome)
		return base + (o + Vector2(float(d.get("x", 0)), float(d.get("y", 0)))) * k
	# foto de perfil
	var fp := peca("foto_cartao")
	var raio := float(fp.get("raio", 42)) * k
	var cf: Vector2 = at.call("foto_cartao")
	# moldura equipada substitui a decorativa, com a foto redonda na abertura
	var moldura := str(r.get("moldura", ""))
	var rects_m := rects_moldura(moldura, cf, raio)
	if rects_m.is_empty():
		foto_perfil(str(r.get("icone", "")), str(r.get("cls", "")), cf, raio, _retratos, Color(1, 1, 1, a))
	else:
		foto_moldura(str(r.get("icone", "")), str(r.get("cls", "")), rects_m[1], _retratos, Color(1, 1, 1, a))
	if not moldura_circulo(moldura, cf, raio, Color(1, 1, 1, a)):
		var tm := textura(str(fp.get("moldura", "")))
		if tm != null:
			draw_texture_rect(tm, Rect2(cf - Vector2.ONE * raio * 1.2, Vector2.ONE * raio * 2.4), false, Color(1, 1, 1, a))
	var c_nome := cor("ouro") if tem_selo else cor("texto_claro")
	# nome do jogador em cima, grande, com o adorno equipado atrás; herói embaixo, pequeno
	var nome := str(r.get("nome", ""))
	var jd := peca("jogador_cartao")
	var fonte_nome := str(jd.get("fonte", "titulo"))
	var ta := tex_item(str(r.get("adorno", "")))
	if ta != null:
		var ad := peca("adorno_cartao")
		var faixa := Rect2(at.call("adorno_cartao"), Vector2(float(ad.get("largura", 300)), float(ad.get("altura", 68))) * k)
		var livre := _adorno_curto(str(r.get("adorno", "")), ta, faixa, ad.get("meio", [0.3, 0.88]), Color(1, 1, 1, a))
		texto(nome, livre.get_center() + Vector2(0, float(ad.get("sobe", -3))) * k, float(ad.get("tamanho", 37)), Color(c_nome, a), fonte_nome, "centro", true, livre.size.x / k * 0.88)
	else:
		texto(nome, at.call("jogador_cartao"), float(jd.get("tamanho", 48)), Color(c_nome, a), fonte_nome, "centro", true, float(jd.get("largura", 300)))
	var hdp := peca("heroi_cartao")
	var heroi := str(r.get("heroi", nome_heroi(str(r.get("cls", ""))))).to_upper() + ("  (" + tx("voce") + ")" if int(r.get("id", -1)) == eu else "")
	texto(heroi, at.call("heroi_cartao"), float(hdp.get("tamanho", 28)), Color(cor("texto_suave"), a), str(hdp.get("fonte", "negrito")), "centro", true, float(hdp.get("largura", 300)))
	var ld := peca("linha_cartao")
	var pl: Vector2 = at.call("linha_cartao")
	draw_line(pl, pl + Vector2(float(ld.get("largura", 368)) * k, 0), Color(0.9, 0.75, 0.45, 0.35 * a), maxf(1.0, 1.5 * k))
	texto(tx("pontuacao") % pontuacao(r), at.call("pontos_cartao"), float(peca("pontos_cartao").get("tamanho", 28)), Color(cor("ouro") if tem_selo else cor("texto_claro"), a), "negrito", "centro")
	texto(tx("kda") % [int(r.get("k", 0)), int(r.get("d", 0)), int(r.get("a", 0))], at.call("kda_cartao"), float(peca("kda_cartao").get("tamanho", 34)), Color(cor("texto_claro"), a), "negrito", "centro")
	texto(tx("legenda_kda"), at.call("legenda_cartao"), float(peca("legenda_cartao").get("tamanho", 18)), Color(cor("texto_suave"), a), "texto", "centro")
	# selo MVP em cima do cartão
	if tem_selo:
		var sd := peca("selo_mvp")
		var ts := textura(str(sd.get("arquivo", "")))
		if ts != null:
			var sw := float(sd.get("largura", 320))
			var sh := sw * ts.get_height() / float(ts.get_width())
			var pul := 1.0 + 0.03 * sin(t * 4.0)
			var cs := base + Vector2(cx, float(sd.get("y", 636)) + sh * 0.5 + (1.0 - e) * 30.0) * k
			var rs := Rect2(cs - Vector2(sw, sh) * 0.5 * k * pul, Vector2(sw, sh) * k * pul)
			draw_texture_rect(ts, rs, false, Color(1, 1, 1, a))
			texto(tx(str(sl[1])), rs.get_center(), float(sd.get("tamanho_texto", 34)), Color(cor("texto_selo"), a), "titulo", "centro", false)
