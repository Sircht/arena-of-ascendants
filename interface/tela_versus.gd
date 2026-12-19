extends "res://interface/tela_modular.gd"
# TELA DE CARREGAMENTO VERSUS (antes do round 1 do 1x1 e do 3x3, contra bots ou em rede).
# Layout v2 aprovado pelo Christopher: faixas horizontais empilhadas, minha equipe à esquerda (azul e
# dourado) e a inimiga à direita espelhada (carmesim). Cada faixa: retrato do herói na ponta, foto de
# perfil, nome do jogador, herói e a barrinha de carregamento DELE. Centro: nome do mapa, modo e VS,
# com a vista do mapa escurecida no fundo; embaixo a dica e a barra geral.
#
# PROGRESSO REAL, nunca inventado:
# - a sua barra = etapas que o SEU PC já terminou (nucleo/carregamento_partida.gd);
# - em rede, a barra de cada jogador é a que o PC dele mandou (net.carga, via anfitrião);
# - bots rodam no PC do anfitrião: contra bots, a barra do bot é o herói dele carregando no seu PC;
#   em rede, a barra do bot segue a do anfitrião.
# - barra geral = média das barras de todos os jogadores de verdade.
#
# Peças: assets/interface/versus/ · Layout: data/versus_layout.json · Textos: data/textos_versus.json
# Guia: assets/interface/versus/COMO-TROCAR.md

const ARQ_LAYOUT := "res://data/versus_layout.json"
const ARQ_TEXTOS := "res://data/textos_versus.json"
const SEL_LAYOUT := "res://data/selecao_layout.json"

var t := 0.0
var _retratos := {}


func _init(jogo = null) -> void:
	super(jogo, ARQ_LAYOUT, ARQ_TEXTOS)
	_retratos = ler_json(SEL_LAYOUT).get("retratos", {})


func abrir() -> void:
	t = 0.0
	carregar_dados()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	t += delta
	queue_redraw()


# ---------------------------------------------------------------- quem aparece em cada lado
## [{n, icone, moldura, adorno, cls, lado (0 = minha equipe, 1 = inimiga), frac, voce, bot}]
## FFA (todos contra todos): mesma vibe, sem cor de equipe.
func _eh_ffa() -> bool:
	return g != null and str(g.get("mode")) == "ffa"

func jogadores() -> Array:
	var out: Array = []
	if g == null:
		return out
	var carga = g.get("carga_partida")
	if g.net.in_match and not g.net.roster.is_empty():
		var meu_time := 0
		var eu_i: int = 0 if g.net.role == "host" else g.net.my_idx
		if eu_i >= 0 and eu_i < g.net.roster.size():
			meu_time = int(g.net.roster[eu_i]["team"])
		for i in g.net.roster.size():
			var e: Dictionary = g.net.roster[i]
			var bot := int(e["peer"]) == 0
			var frac: float = g.net.carga_de(e)
			if i == eu_i and carga != null:
				frac = carga.fracao()   # a minha barra: direto do meu PC, sem esperar a rede
			out.append({"n": str(e["n"]), "icone": str(e.get("icone", "")), "moldura": str(e.get("moldura", "")), "adorno": str(e.get("adorno", "")), "cls": str(e["cls"]),
				"lado": (i % 2) if _eh_ffa() else (0 if int(e["team"]) == meu_time else 1), "frac": frac, "voce": i == eu_i, "bot": bot})
		return out
	# contra bots (neste PC)
	var COL = load("res://nucleo/colecao.gd")
	var vis: Dictionary = COL.visual(g.prof) if g.prof is Dictionary else {}
	out.append({"n": g.acc_name if g.acc_name != "" else "Jogador", "icone": str(vis.get("icone", "")), "moldura": str(vis.get("moldura", "")), "adorno": str(vis.get("adorno", "")), "cls": g.my_cls,
		"lado": 0, "frac": carga.fracao() if carga != null else 1.0, "voce": true, "bot": false})
	for i in g.ally_cls.size():
		var cls: String = g.ally_cls[i]
		var amigo: Dictionary = g.party[i] if i < g.party.size() and g.party[i] is Dictionary else {}
		out.append({"n": str(amigo.get("n", amigo.get("nome", tx("bot") + " " + str(i + 1)))), "icone": "", "moldura": "", "adorno": "", "cls": cls, "lado": 0,
			"frac": carga.fracao_heroi(cls) if carga != null else 1.0, "voce": false, "bot": amigo.is_empty()})
	for i in g.foe_cls.size():
		var cls: String = g.foe_cls[i]
		out.append({"n": "%s %s" % [tx("bot"), str(g.DIFF_NAMES[g.diff])] if g.foe_cls.size() == 1 else "%s %d" % [tx("bot"), i + 1],
			"icone": "", "moldura": "", "adorno": "", "cls": cls, "lado": ((i + 1) % 2) if _eh_ffa() else 1, "frac": carga.fracao_heroi(cls) if carga != null else 1.0, "voce": false, "bot": true})
	return out


## Barra geral = média das barras dos jogadores de verdade (bots acompanham alguém).
func fracao_geral(lista: Array) -> float:
	var soma := 0.0
	var n := 0
	for j in lista:
		if not j["bot"]:
			soma += float(j["frac"])
			n += 1
	return soma / float(n) if n > 0 else 1.0


# ---------------------------------------------------------------- desenho
var _fundo_blur: Texture2D
var _fundo_blur_de: String = ""

## Mapa desfocado de verdade: reduz a vista do mapa e deixa a GPU ampliar suave.
func _desfocada(tf: Texture2D, chave: String) -> Texture2D:
	if tf == null:
		return null
	if _fundo_blur != null and _fundo_blur_de == chave:
		return _fundo_blur
	var img := tf.get_image()
	if img == null or img.is_empty():
		return tf
	img = img.duplicate()
	img.resize(120, 68, Image.INTERPOLATE_BILINEAR)
	img.resize(60, 34, Image.INTERPOLATE_BILINEAR)
	_fundo_blur = ImageTexture.create_from_image(img)
	_fundo_blur_de = chave
	return _fundo_blur

func _draw() -> void:
	recalcular()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR; alvos.clear()
	var fd := peca("fundo")
	var fundo_mapa := ""
	if g != null and g.get("map_info") is Dictionary:
		fundo_mapa = "res://assets/arena/fundo_%s.png" % str(g.map_info.get("fundo", g.get("map_name")))
	var tf := textura(fundo_mapa) if fundo_mapa != "" and ResourceLoader.exists(fundo_mapa) else textura(str(fd.get("reserva", "")))
	fundo_cobrir(_desfocada(tf, fundo_mapa) if visivel("fundo") else null, Color.from_string(str(fd.get("veu", "#040a1ccc")), Color(0, 0, 0, 0.75)))
	# vinhetas azul (esquerda) e carmesim (direita)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x * 0.45, 0), Vector2(size.x * 0.45, size.y), Vector2(0, size.y)]),
		PackedColorArray([(Color(0.45, 0.32, 0.08, 0.35) if _eh_ffa() else Color(0.05, 0.2, 0.6, 0.35)), Color(0.05, 0.2, 0.6, 0.0), Color(0.05, 0.2, 0.6, 0.0), (Color(0.45, 0.32, 0.08, 0.35) if _eh_ffa() else Color(0.05, 0.2, 0.6, 0.35))]))
	draw_polygon(PackedVector2Array([Vector2(size.x * 0.55, 0), Vector2(size.x, 0), Vector2(size.x, size.y), Vector2(size.x * 0.55, size.y)]),
		PackedColorArray([Color(0.6, 0.05, 0.12, 0.0), (Color(0.45, 0.32, 0.08, 0.35) if _eh_ffa() else Color(0.6, 0.05, 0.12, 0.35)), (Color(0.45, 0.32, 0.08, 0.35) if _eh_ffa() else Color(0.6, 0.05, 0.12, 0.35)), Color(0.6, 0.05, 0.12, 0.0)]))
	var lista := jogadores()
	_centro(lista)
	texto_peca("titulo_aliado", ("TODOS CONTRA TODOS" if _eh_ffa() else tx("minha_equipe")))
	peca_png("enfeite_aliado")
	texto_peca("titulo_inimigo", ("CADA UM POR SI" if _eh_ffa() else tx("equipe_inimiga")))
	peca_png("enfeite_inimigo")
	for lado in [0, 1]:
		var do_lado: Array = lista.filter(func(j): return int(j["lado"]) == lado)
		for i in do_lado.size():
			_faixa(do_lado[i], lado, i, do_lado.size())


func _centro(lista: Array) -> void:
	var nome_mapa := ""
	if g != null and g.get("map_info") is Dictionary:
		nome_mapa = str(g.map_info.get("nome", str(g.get("map_name")).capitalize()))
	texto_peca("nome_mapa", (IDIOMA.t(nome_mapa) if idioma() == "en" else nome_mapa).to_upper())
	peca_png("enfeite_modo")
	var modo: String = str(g.mode) if g != null else "1x1"
	texto_peca("texto_modo", tx("modo_" + modo))
	# VS entra com um "soco" e fica respirando
	if visivel("emblema_vs") and not _eh_ffa():
		var d := peca("emblema_vs")
		var tv := textura(str(d.get("arquivo", "")))
		if tv != null:
			var r := rect_de(d, tv)
			var e := clampf((t - 0.25) / 0.35, 0.0, 1.0)
			var esc := (1.0 + 1.9) * pow(e - 1.0, 3.0) + 1.9 * pow(e - 1.0, 2.0) + 1.0
			esc *= 1.0 + 0.02 * sin(t * 3.0)
			var c := r.get_center()
			var rs := Rect2(c - r.size * 0.5 * esc, r.size * esc)
			draw_texture_rect(tv, rs, false, Color(1, 1, 1, e))
	# dica (data/dicas.json, a mesma do versus antigo)
	if g != null and str(g.vs_tip) != "":
		peca_png("caixa_dica")
		texto_peca("texto_dica", tx("dica") % (IDIOMA.t(g.vs_tip) if idioma() == "en" else str(g.vs_tip)))
	# barra geral e etapa
	var frac := fracao_geral(lista)
	var carga = g.get("carga_partida") if g != null else null
	var etapa := tx("etapa_mapa")
	if carga != null and carga.feitas > 1:
		etapa = tx("etapa_herois")
	if carga != null and carga.pronto() and frac < 1.0:
		etapa = tx("etapa_jogadores")
	var linha := tx("tudo_pronto") if frac >= 1.0 else tx("carregando") % [int(floor(frac * 100.0)), etapa]
	texto_peca("texto_carga", linha)
	if visivel("barra_geral"):
		var d := peca("barra_geral")
		barra(textura(str(d.get("fundo", ""))), textura(str(d.get("cheia", ""))), rect_de(d), frac)
	if frac >= 1.0 and g != null and not g.net.is_client_match():
		texto_peca("pular", tx("pular"))


func _faixa(j: Dictionary, lado: int, i: int, n: int) -> void:
	var f: Dictionary = L.get("faixas", {})
	var w := float(f.get("largura", 820))
	var h := float(f.get("altura", 160))
	var esp := float(f.get("espaco", 188))
	var y0 := float(f.get("centro_y", 600)) - (esp * (n - 1) + h) * 0.5 + esp * i
	var x0 := float(f.get("x_aliada" if lado == 0 else "x_inimiga", 40 if lado == 0 else 1060))
	# entrada: cada faixa desliza de fora para dentro, uma depois da outra
	var e := clampf((t - i * 0.08) / float(f.get("entrada_s", 0.35)), 0.0, 1.0)
	var ease := 1.0 - pow(1.0 - e, 3.0)
	x0 += (1.0 - ease) * (-w if lado == 0 else w)
	var a := ease
	var tb := textura(str(f.get("arquivo_aliada" if (lado == 0 or _eh_ffa()) else "arquivo_inimiga", "")))
	var rb := Rect2(base + Vector2(x0, y0) * k, Vector2(w, h) * k)
	if tb != null:
		draw_texture_rect(tb, rb, false, Color(1, 1, 1, a))
	# posição "local" (medida na faixa da esquerda) -> tela, espelhando a faixa da direita
	var loc := func(px: float, py: float, largura := 0.0) -> Vector2:
		var lx := px if lado == 0 else w - px - largura
		return base + Vector2(x0 + lx, y0 + py) * k
	# retrato do herói na ponta
	var rh := peca("retrato_heroi")
	var lado_r := float(rh.get("lado", 148))
	var pr: Vector2 = loc.call(float(rh.get("x", 8)), float(rh.get("y", 6)), lado_r)
	var rr := Rect2(pr, Vector2.ONE * lado_r * k)
	retrato_ret(str(j["cls"]), rr, Color(1, 1, 1, a), _retratos, lado == 1)
	var tm := textura(str(rh.get("moldura_aliada" if (lado == 0 or _eh_ffa()) else "moldura_inimiga", "")))
	if tm != null:
		draw_texture_rect(tm, rr.grow(4.0 * k), false, Color(1, 1, 1, a))
	# foto de perfil do jogador
	var fp := peca("foto_jogador")
	var raio := float(fp.get("raio", 36))
	var cf: Vector2 = loc.call(float(fp.get("x", 222)) - raio, float(fp.get("y", 54)) - raio, raio * 2.0) + Vector2.ONE * raio * k
	# moldura equipada (pacote beta) substitui a decorativa e cabe no slot da foto
	var moldura := str(j.get("moldura", ""))
	var rects_m := rects_moldura(moldura, cf, raio * k)
	if rects_m.is_empty():
		foto_perfil(str(j["icone"]), str(j["cls"]), cf, raio * k, _retratos, Color(1, 1, 1, a))
	else:
		foto_quadrada(str(j["icone"]), str(j["cls"]), (rects_m[1] as Rect2).grow(2.0), _retratos, Color(1, 1, 1, a))
	if not moldura_circulo(moldura, cf, raio * k, Color(1, 1, 1, a)):
		var tmf := textura(str(fp.get("moldura", "")))
		if tmf != null:
			draw_texture_rect(tmf, Rect2(cf - Vector2.ONE * raio * 1.2 * k, Vector2.ONE * raio * 2.4 * k), false, Color(1, 1, 1, a))
	# nome e herói (alinhados para dentro: esquerda na minha equipe, direita na inimiga)
	var al := "esquerda" if lado == 0 else "direita"
	var nd := peca("nome_jogador")
	var nome := str(j["n"]) + (" (" + tx("voce") + ")" if j["voce"] else "")
	texto(nome, loc.call(float(nd.get("x", 276)), float(nd.get("y", 50))), float(nd.get("tamanho", 44)), Color(cor("texto_claro"), a), str(nd.get("fonte", "negrito")), al, true, float(nd.get("largura", 440)))
	var hd := peca("heroi_jogador")
	texto(tx("heroi") % nome_heroi(str(j["cls"])), loc.call(float(hd.get("x", 276)), float(hd.get("y", 98))), float(hd.get("tamanho", 28)),
		Color(cor(("ouro" if _eh_ffa() else ("heroi_aliado" if lado == 0 else "heroi_inimigo"))), a), str(hd.get("fonte", "negrito")), al)
	# barrinha de carregamento DESTE jogador
	var bd := peca("barra_jogador")
	var bw := float(bd.get("largura", 470))
	var pb: Vector2 = loc.call(float(bd.get("x", 222)), float(bd.get("y", 126)), bw)
	var frac := float(j["frac"])
	var rbar := Rect2(pb, Vector2(bw, float(bd.get("altura", 16))) * k)
	var t_fundo := textura(str(bd.get("fundo", "")))
	var t_cheia := textura(str(bd.get("aliada" if (lado == 0 or _eh_ffa()) else "inimiga", "")))
	if lado == 0:
		barra(t_fundo, t_cheia, rbar, frac, Color(1, 1, 1, a))
	else:
		# do lado inimigo a barra enche da direita para a esquerda (espelhada)
		draw_set_transform(Vector2(rbar.position.x * 2.0 + rbar.size.x, 0), 0.0, Vector2(-1, 1))
		barra(t_fundo, t_cheia, rbar, frac, Color(1, 1, 1, a))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var pd := peca("pct_jogador")
	var rot := tx("pronto") if frac >= 1.0 else "%d%%" % int(floor(frac * 100.0))
	texto(rot, loc.call(float(pd.get("x", 760)), float(pd.get("y", 134))), float(pd.get("tamanho", 24)), Color(cor("texto_claro"), a), "negrito", "esquerda" if lado == 0 else "direita")
