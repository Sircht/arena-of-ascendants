extends RefCounted
# ABA PERSONAGENS (conceito B): herói grande no centro, ficha à esquerda, habilidades e skins à
# direita e a fileira de heróis embaixo, em ordem alfabética, com pesquisa enquanto digita.
# Não há botão de equipar: clicar numa skin que você tem já usa a skin.
# Números: data/balance.json. História: data/personagens_lore.json. Facção: data/faccoes.json.

const UI := preload("res://interface/ui.gd")
const UIS := preload("res://interface/ui_select.gd")
const SPL := preload("res://interface/splash.gd")
const PRG := preload("res://nucleo/progress.gd")
const E := preload("res://interface/hub/estilo.gd")
const C := preload("res://interface/hub/componentes.gd")
const TX := preload("res://interface/hub/textos.gd")
const D := preload("res://interface/hub/dados.gd")
const MINI := preload("res://interface/hub/miniaturas.gd")
const PALCO := preload("res://interface/hub/palco.gd")
const FF := preload("res://interface/filtro_funcao.gd")   # classes do herói, Mori tem duas
const CAMPOS := preload("res://interface/hub/campos.gd")
const ANIM := preload("res://interface/hub/personagens_animacao.gd")

const FICHAS := ["habilidades", "historia", "voce"]
const POSES := ["idle", "run", "hurt", "down"]
const VISIVEIS := 9                 # heróis na fileira de baixo; com mais, ela rola
const TOTAL_DIFICULDADE := 3

static var aba_interna := "habilidades"
static var forma_aion := 0          # 0 Tecelão de longe, 1 Ponteiro de perto
static var skill_aberta := -1       # -1 = lista; 0..4 = detalhe da habilidade
static var skin_previa := ""        # id da skin mostrada no palco; "" = a que está em uso
static var animado := false         # palco com os quadros do herói em vez da arte
static var _faixa := {"busca": "", "itens": []}


# ---------------------------------------------------------------- facção (nome, cidade, lema e emblema)
static func faccao_de(cls: String) -> Dictionary:
	var d := D.json("faccoes.json")
	return d.get("faccoes", {}).get(str(d.get("herois", {}).get(cls, "")), {})


static func desenha_emblema(g, cls: String, centro: Vector2, tamanho: float) -> bool:
	var tex := MINI.cartao(str(faccao_de(cls).get("emblema", "")), Vector2(tamanho, tamanho), Vector2(0.5, 0.5))
	if tex == null:
		return false
	g.draw_texture_rect(tex, Rect2(centro - Vector2(tamanho, tamanho) * 0.5, Vector2(tamanho, tamanho)), false)
	return true


static func lore_canon(cls: String) -> Dictionary:
	return D.json("personagens_lore.json").get("herois", {}).get(cls, {})


# ---------------------------------------------------------------- áreas clicáveis
static func busca_rect() -> Rect2:
	return Rect2(E.esq() + 6.0, 78.0, 212.0, 28.0)

static func painel_rect() -> Rect2:
	return Rect2(E.dir() - 272.0, 76.0, 272.0, 420.0)

static func fichas_rect() -> Rect2:
	var p := painel_rect()
	return Rect2(p.position.x + 12, p.position.y + 12, p.size.x - 24, 26)

static func forma_rect() -> Rect2:
	var f := fichas_rect()
	return Rect2(f.position.x, f.end.y + 7, f.size.x, 22)

static func _topo_lista(g) -> float:
	return (forma_rect().end.y if g.gal_cls in ["aion", "sirius"] else fichas_rect().end.y) + 6.0

static func skill_rect(g, i: int) -> Rect2:
	var p := painel_rect()
	var topo := _topo_lista(g)
	var h := (skins_y() - 16.0 - topo) / 5.0
	return Rect2(p.position.x + 10, topo + i * h, p.size.x - 20, h - 3.0)

static func voltar_rect(g) -> Rect2:
	return Rect2(painel_rect().position.x + 12, _topo_lista(g) + 2.0, 26, 26)

static func skins_y() -> float:
	return painel_rect().end.y - 118.0

static func skin_rect(i: int, n: int) -> Rect2:
	var p := painel_rect()
	var w := 76.0
	var vao := 8.0
	var x0 := p.get_center().x - (n * w + (n - 1) * vao) * 0.5
	return Rect2(x0 + i * (w + vao), skins_y() + 16.0, w, 90.0)

static func faixa_rect(i: int) -> Rect2:
	var w := (E.largura() - 60.0 - (VISIVEIS - 1) * 9.0) / VISIVEIS
	return Rect2(E.esq() + 30.0 + i * (w + 9.0), 514.0, w, 76.0)

static func seta_rect(i: int) -> Rect2:
	return Rect2(E.esq() - 4.0 if i == 0 else E.dir() - 22.0, 539.0, 26.0, 26.0)

static func _centro_x() -> float:
	return (E.esq() + 226.0 + painel_rect().position.x) * 0.5

static func animar_rect() -> Rect2:
	return Rect2(_centro_x() - 66.0, 474.0, 132.0, 24.0)

static func poses_rect() -> Rect2:
	return Rect2(_centro_x() - 190.0, 474.0, 380.0, 24.0)

static func limpar_rect() -> Rect2:
	return Rect2(E.esq() + E.largura() * 0.5 - 80.0, 556.0, 160.0, 28.0)


# ---------------------------------------------------------------- estado
static func open(g) -> void:
	if not g.ORDER.has(g.gal_cls):
		g.gal_cls = g.my_cls if g.ORDER.has(g.my_cls) else g.ORDER[0]
	_limpar_vista(g)
	mostrar_escolhido(g)


static func _limpar_vista(g) -> void:
	skill_aberta = -1
	skin_previa = ""
	animado = false
	pick_anim(g, "auto")


# heróis em ordem alfabética que batem com a pesquisa (sem ligar para acento ou maiúscula)
static func lista(g) -> Array:
	var q := D.COL._normalizar(CAMPOS.texto(g, "herois"))
	var marca := "%s|%d|%s" % [q, g.ORDER.size(), UI.IDIOMA.atual]
	if _faixa["busca"] == marca:
		return _faixa["itens"]
	var pares: Array = []
	for cls in g.ORDER:
		var d: Dictionary = g.BAL.get(cls, {})
		var nome := D.COL._normalizar(D.nome_heroi(g, cls))
		var alvo := " ".join([nome, D.COL._normalizar(str(d.get("nome", ""))), D.COL._normalizar(" ".join(FF.papeis_de(d)))])
		if q == "" or alvo.contains(q):
			pares.append([nome, cls])
	pares.sort()
	_faixa = {"busca": marca, "itens": pares.map(func(p): return p[1])}
	g.gal_list_scroll = 0
	return _faixa["itens"]


static func _rolagem_max(g) -> int:
	return maxi(0, lista(g).size() - VISIVEIS)


static func mostrar_escolhido(g) -> void:
	var i := lista(g).find(g.gal_cls)
	if i >= 0:
		g.gal_list_scroll = clampi(clampi(g.gal_list_scroll, i - VISIVEIS + 1, i), 0, _rolagem_max(g))


static func pick_hero(g, cls: String) -> void:
	if cls == g.gal_cls:
		return
	g.gal_cls = cls
	g.gal_pop = 0.0
	g.gal_skill = 0
	_limpar_vista(g)
	mostrar_escolhido(g)
	g.sfx.play("select")


static func cycle(g, d: int) -> void:
	var l := lista(g)
	if not l.is_empty():
		pick_hero(g, l[posmod(l.find(g.gal_cls) + d, l.size())])


static func wheel(g, d: int, mp: Vector2) -> void:
	if mp.y > 506.0 and _rolagem_max(g) > 0:
		g.gal_list_scroll = C.rolar(g.gal_list_scroll, d, _rolagem_max(g))
	else:
		cycle(g, d)


static func abrir_skill(g, i: int) -> void:
	aba_interna = "habilidades"
	skill_aberta = i
	if i >= 0:
		g.gal_skill = i
		pick_anim(g, UI.SK_KEYS[i])
	else:
		pick_anim(g, "auto")
	g.sfx.play("click")


# quadros do herói (a suíte confere todos por aqui)
static func pick_anim(g, a: String) -> void:
	ANIM.pick_anim(g, a)

static func anim_of(g, cls: String, a: String) -> Array:
	return ANIM.anim_of(g, cls, a)

static func current_frame(g) -> String:
	return ANIM.current_frame(g)

static func update(g, dt: float) -> void:
	if not g.ORDER.has(g.gal_cls):
		open(g)
	ANIM.update(g, dt)


# ---------------------------------------------------------------- desenho
static func draw(g, mp: Vector2) -> void:
	if not g.ORDER.has(g.gal_cls):
		open(g)
	var cls: String = g.gal_cls
	var d: Dictionary = g.BAL.get(cls, {})
	_palco(g, cls, mp)
	_ficha(g, cls, d)
	_painel(g, cls, d, mp)
	_fileira(g, mp)
	C.campo(g, busca_rect(), CAMPOS.foco_em(g) == "herois")
	CAMPOS.mostrar(g, "herois", busca_rect())


static func _skin_no_palco(g, cls: String) -> Dictionary:
	for s in D.skins_do_heroi(g, cls):
		if (skin_previa == "" and s["equipado"]) or s["id"] == skin_previa:
			return s
	return {}


static func _palco(g, cls: String, mp: Vector2) -> void:
	var pe := Vector2(_centro_x(), 462.0)
	if animado and ANIM.tem_quadros(cls):
		PALCO.chao(g, cls, pe, 116.0)
		ANIM.desenhar(g, cls, pe, 300.0)
		C.segmentos(g, poses_rect(), [TX.t("personagens.ver_arte")] + POSES.map(func(p): return TX.t("personagens.poses." + p)), POSES.find(ANIM.current_anim(g)) + 1 if g.gal_anim in POSES else -1, mp, E.T_LEGENDA + 1)
		return
	var forma := D.forma_da_skin(_skin_no_palco(g, cls))
	if cls == "aion":
		forma = "ponteiro" if forma_aion == 1 else "tecelao"
	PALCO.heroi(g, cls, pe, 366.0, 116.0, 504.0, g.gal_pop, forma)



# esquerda: nome, função, dificuldade, resumo e atributos
static func _ficha(g, cls: String, d: Dictionary) -> void:
	var x := E.esq() + 8.0
	var w := 214.0
	var nome := str(d.get("heroi", cls)).to_upper()
	C.nobre(g, nome, Vector2(x, 164), C.tam_que_cabe(nome, E.T_NOME, w, E.nobre(), 24))
	var tit := str(d.get("titulo", ""))
	var tam_tit: int = E.T_SECAO   # título comprido diminui em vez de ser cortado
	while tam_tit > 11 and C.largura_texto(tit, tam_tit) > w:
		tam_tit -= 1
	C.texto(g, tit, Vector2(x, 188), tam_tit, E.OURO, HORIZONTAL_ALIGNMENT_LEFT, w)
	C.divisor(g, x, x + w, 200, true)
	var ex := x
	var vistos: Array = []
	for t in [str(d.get("nome", ""))] + FF.papeis_de(d):
		if t == "" or t in vistos:
			continue
		vistos.append(t)
		var ew := C.largura_texto(t, E.T_LEGENDA + 1) + 20.0
		C.etiqueta(g, Rect2(ex, 212, ew, 22), t, E.OURO if vistos.size() == 1 else E.INFO, E.T_LEGENDA + 1)
		ex += ew + 6.0
	C.texto(g, TX.t("personagens.dificuldade"), Vector2(x, 256), E.T_LEGENDA + 1, E.APAGADO)
	var gx := x + C.largura_texto(TX.t("personagens.dificuldade"), E.T_LEGENDA + 1) + 14.0
	for k in range(TOTAL_DIFICULDADE):
		C.losango(g, Vector2(gx + k * 15, 252), 5.5, E.LINHA)
		C.losango(g, Vector2(gx + k * 15, 252), 4.3, E.OURO if k < int(d.get("dificuldade", 1)) else E.NOITE)
	C.paragrafo(g, str(d.get("frase", "")), Vector2(x, 268), w, E.T_CORPO, E.TEXTO, 7)
	var medidas := UIS.stat_values(g, cls)
	var valores := [str(int(d.get("vida", 0))), str(int(d.get("forca", 0))), str(int(d.get("poder_magico", 0))), "%d / %d" % [int(d.get("defesa_fisica", 0)), int(d.get("resistencia_magica", 0))]]
	for i in range(medidas.size()):
		var y := 404.0 + i * 24.0
		UI.simbolo(g, str(medidas[i][2]), Vector2(x + 7, y), 15.0)
		C.texto(g, TX.t("personagens.atributos." + str(medidas[i][2])), Vector2(x + 20, y + 4), E.T_LEGENDA + 1, E.TEXTO)
		C.barra(g, Rect2(x + 74, y - 3, 92, 7), float(medidas[i][1]))
		C.texto(g, valores[i], Vector2(x + 172, y + 4), E.T_LEGENDA + 1, E.MARFIM, HORIZONTAL_ALIGNMENT_LEFT, w - 172)


static func _painel(g, cls: String, d: Dictionary, mp: Vector2) -> void:
	var p := painel_rect()
	C.painel(g, p)
	C.segmentos(g, fichas_rect(), FICHAS.map(func(f): return TX.t("personagens.fichas." + f)), FICHAS.find(aba_interna), mp, E.T_LEGENDA + 1)
	match aba_interna:
		"historia": _historia(g, cls, d)
		"voce": _voce(g, cls)
		_:
			if cls in ["aion", "sirius"]:
				C.segmentos(g, forma_rect(), ["Sirius", "Raijin"] if cls == "sirius" else [TX.t("personagens.forma_longe"), TX.t("personagens.forma_perto")], forma_aion, mp, E.T_LEGENDA)
			if skill_aberta >= 0:
				_skill_detalhe(g, cls, d, mp)
			else:
				_skills(g, cls, d, mp)
	if not _lendo_skill():
		_skins(g, cls, mp)


# com uma habilidade aberta, o texto dela usa o painel inteiro
static func _lendo_skill() -> bool:
	return aba_interna == "habilidades" and skill_aberta >= 0


static func _skill_texto(g, cls: String, i: int, sk: Dictionary) -> String:
	var chave := "desc"
	if cls == "aion":
		chave = "desc_longe" if forma_aion == 0 else "desc_perto"
	return UI.CONTA.descricao(g, cls, UI.SK_KEYS[i], sk, chave)


# Aion de mentira só para a tabela ler os números da forma escolhida aqui na aba
static func _aion_na_forma(g):
	var m = g.make_fighter(g.gal_cls, 0.0, false)
	m.aion_forma = forma_aion if g.gal_cls == "aion" else 0
	m.sirius_forma = forma_aion if g.gal_cls == "sirius" else 0
	return m


static func _skill_icone(g, cls: String, i: int, r: Rect2) -> void:
	C.placa(g, r, E.PAINEL_TOPO, E.NOITE, E.LINHA, 4.0)
	var tex := UI.arte_skill(g, cls, i, forma_aion if cls in ["aion", "sirius"] else 0)
	if tex != null:
		g.draw_texture_rect(tex, r.grow(-2.0), false)
	else:
		UI.icon(g, i, r.get_center(), UI.CLS_COL.get(cls, E.OURO))
	var tecla := UI.key_name(g, i)
	var kw := maxf(15.0, C.largura_texto(tecla, 9) + 8.0)
	var kr := Rect2(r.position - Vector2(4, 4), Vector2(kw, 14))
	C.placa(g, kr, E.NOITE, E.NOITE, E.OURO, 3.0)
	C.texto(g, tecla, Vector2(kr.position.x, kr.end.y - 3.5), 9, E.OURO_CLARO, HORIZONTAL_ALIGNMENT_CENTER, kr.size.x, null, false)


static func _skills(g, cls: String, d: Dictionary, mp: Vector2) -> void:
	for i in range(5):
		var r := skill_rect(g, i)
		var sobre := r.has_point(mp)
		UI.hov(g, r, sobre)
		if sobre:
			C.placa(g, r, E.CAMPO_HOVER, E.CAMPO_HOVER, E.LINHA, 5.0)
		var sk: Dictionary = d.get("skills", {}).get(UI.SK_KEYS[i], {})
		var lado := minf(38.0, r.size.y - 8.0)
		_skill_icone(g, cls, i, Rect2(r.position.x + 7, r.get_center().y - lado * 0.5 + 1, lado, lado))
		var x := r.position.x + lado + 17.0
		var topo := r.get_center().y - 21.0
		C.texto(g, str(sk.get("nome", "")), Vector2(x, topo + 12), E.T_CORPO + 1, E.MARFIM, HORIZONTAL_ALIGNMENT_LEFT, r.end.x - x - 6)
		C.paragrafo(g, _skill_texto(g, cls, i, sk), Vector2(x, topo + 16), r.end.x - x - 8, E.T_LEGENDA, E.APAGADO, 2 if r.size.y >= 42.0 else 1, 1.3)


static func _skill_detalhe(g, cls: String, d: Dictionary, mp: Vector2) -> void:
	var p := painel_rect()
	var vr := voltar_rect(g)
	C.botao_icone(g, vr, "esquerda", mp)
	var i := skill_aberta
	var sk: Dictionary = d.get("skills", {}).get(UI.SK_KEYS[i], {})
	var x := p.position.x + 16.0
	var w := p.size.x - 32.0
	_skill_icone(g, cls, i, Rect2(vr.end.x + 14, vr.position.y - 3, 34, 34))
	C.texto(g, str(sk.get("nome", "")), Vector2(vr.end.x + 58, vr.position.y + 12), E.T_DESTAQUE, E.MARFIM, HORIZONTAL_ALIGNMENT_LEFT, p.end.x - vr.end.x - 70)
	C.texto(g, UI.SK_LABEL[i], Vector2(vr.end.x + 58, vr.position.y + 27), E.T_LEGENDA + 1, E.OURO)
	var y := vr.end.y + 12.0
	var linhas := UI.skill_rows(g, cls, i, _aion_na_forma(g) if cls in ["aion", "sirius"] else null, UI.CONTA.detalhe())
	# os números vêm primeiro no espaço: a descrição usa o que sobrar
	var alt := UI.rows_height(linhas, w)
	var maximo := maxi(2, int((p.end.y - 34.0 - y - alt) / 14.0))
	y += C.paragrafo(g, _skill_texto(g, cls, i, sk), Vector2(x, y), w, E.T_LEGENDA + 1, E.TEXTO, maximo, 1.3)
	UI.draw_skill_rows(g, linhas, Vector2(x, y + 18), w, E.OURO)
	if not UI.CONTA.detalhe() and linhas.any(func(l): return l[0] in ["DANO", "CURA"]):
		C.texto(g, "Segure CTRL para ver a conta", Vector2(x, p.end.y - 10), E.T_LEGENDA, E.APAGADO, HORIZONTAL_ALIGNMENT_RIGHT, w)


static func _historia(g, cls: String, d: Dictionary) -> void:
	var p := painel_rect()
	var x := p.position.x + 16.0
	var w := p.size.x - 32.0
	var y := fichas_rect().end.y + 12.0
	var canon := lore_canon(cls)
	var fac := faccao_de(cls)
	var com := desenha_emblema(g, cls, Vector2(x + 24, y + 26), 48.0)
	var tx := x + (58.0 if com else 0.0)
	C.texto(g, str(fac.get("nome", TX.t("personagens.sem_faccao"))), Vector2(tx, y + 15), E.T_CORPO + 1, E.OURO_CLARO, HORIZONTAL_ALIGNMENT_LEFT, p.end.x - 14 - tx)
	var terra := str(canon.get("terra", fac.get("cidade", "")))
	var largura_terra := p.end.x - 14 - tx
	var tam_terra := C.tam_que_cabe(terra, E.T_LEGENDA + 1, largura_terra, E.corpo(), E.T_LEGENDA)
	C.texto(g, terra, Vector2(tx, y + 31), tam_terra, E.TEXTO, HORIZONTAL_ALIGNMENT_LEFT, largura_terra)
	if str(fac.get("lema", "")) != "":
		C.paragrafo(g, "“%s”" % UI.IDIOMA.t(str(fac["lema"])), Vector2(tx, y + 36), p.end.x - 14 - tx, E.T_LEGENDA, E.APAGADO, 2, 1.25)
	y += 68.0
	C.divisor(g, x, x + w, y - 2)
	y += 6.0
	var resumo := str(canon.get("resumo", ""))
	if resumo == "":
		C.vazio(g, Rect2(p.position.x, y, p.size.x, skins_y() - y), "titulos", TX.t("personagens.sem_historia"))
		return
	y += C.paragrafo(g, resumo, Vector2(x, y), w, E.T_LEGENDA + 1, E.TEXTO, int((skins_y() - 20.0 - y) / 15.0), 1.4) + 6.0
	for fala in falas_de(g, cls):
		var falta := int((skins_y() - 20.0 - y) / 14.0)
		if falta < 2:
			break
		y += C.paragrafo(g, "“%s”" % UI.IDIOMA.t(str(fala)), Vector2(x, y), w, E.T_LEGENDA + 1, E.APAGADO, falta, 1.3) + 5.0


# frases de cada herói (data/dicas.json -> lore)
static func falas_de(_g, cls: String) -> Array:
	return D.json("dicas.json").get("lore", {}).get(cls, [])


# seus números com este herói
static func _voce(g, cls: String) -> void:
	var p := painel_rect()
	var y := fichas_rect().end.y + 12.0
	var hd: Dictionary = g.prof.get("heroes", {}).get(cls, {})
	var jogos := int(hd.get("g", 0))
	var ml: Array = PRG.mastery_level(int(hd.get("mxp", 0)))
	if jogos == 0:
		C.vazio(g, Rect2(p.position.x, y, p.size.x, skins_y() - y - 20), "espadas", TX.t("personagens.sem_partidas"), TX.t("personagens.sem_partidas_info", [D.nome_heroi(g, cls)]))
		return
	var x := p.position.x + 16.0
	var w := p.size.x - 32.0
	C.texto(g, TX.t("personagens.maestria"), Vector2(x, y + 14), E.T_CORPO, E.APAGADO)
	C.nobre(g, "%d · %s" % [ml[0], UI.IDIOMA.t(str(ml[1]))], Vector2(x, y + 38), 20, E.OURO_CLARO, HORIZONTAL_ALIGNMENT_LEFT, w)
	C.barra(g, Rect2(x, y + 48, w, 6), 1.0 if int(ml[3]) == 0 else float(ml[2]) / float(ml[3]))
	C.texto(g, TX.t("personagens.maximo") if int(ml[3]) == 0 else "%d / %d" % [ml[2], ml[3]], Vector2(x, y + 69), E.T_LEGENDA + 1, E.APAGADO)
	var dados := [["partidas", str(jogos)], ["vitorias", "%d (%s)" % [int(hd.get("w", 0)), D.pct(hd.get("w", 0), jogos)]], ["kda", "%.2f" % D.kda(hd)]]
	for i in range(dados.size()):
		var r := Rect2(x, y + 84 + i * 40, w, 34)
		C.linha(g, r, Vector2.INF, false, false)
		C.texto(g, TX.t("perfil." + dados[i][0]), Vector2(r.position.x + 12, r.get_center().y + 4), E.T_CORPO, E.APAGADO)
		C.texto(g, dados[i][1], Vector2(r.position.x + 12, r.get_center().y + 5), E.T_DESTAQUE, E.MARFIM, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 24)


static func _skins(g, cls: String, mp: Vector2) -> void:
	var p := painel_rect()
	C.secao(g, TX.t("personagens.skins"), p, skins_y() + 5.0, E.T_CORPO + 1)
	var l := D.skins_do_heroi(g, cls)
	var mostrada := _skin_no_palco(g, cls)
	for i in range(l.size()):
		var s: Dictionary = l[i]
		var r := skin_rect(i, l.size())
		var f := D.foco(s)
		var tex := MINI.cartao(str(s.get("arte", "")), r.size, Vector2(f[0], f[1]), f[2])
		C.cartao(g, r, {"tex": tex, "carregando": MINI.existe(str(s.get("arte", ""))), "nome": "", "cor": D.cor_item(s), "sel": s["equipado"], "bloqueado": not s["tem"]}, mp)
		if s["id"] == mostrada.get("id", "") and not s["equipado"]:
			g.draw_rect(r.grow(2.0), E.INFO, false, 1.5)
		C.texto(g, TX.t("colecao.original") if s.get("original", false) else str(s["nome"]), Vector2(r.position.x + 3, r.end.y - 7), E.T_LEGENDA, E.MARFIM, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 6)


static func _fileira(g, mp: Vector2) -> void:
	var tela := Rect2(-g.scr_off, g.scr_size)
	g.draw_rect(Rect2(tela.position.x, 504, tela.size.x, tela.end.y - 504), Color(E.NOITE, 0.80))
	g.draw_line(Vector2(tela.position.x, 504), Vector2(tela.end.x, 504), E.LINHA_FRACA, 1.0)
	var l := lista(g)
	if l.is_empty():
		var q := CAMPOS.texto(g, "herois")
		C.nobre(g, TX.t("personagens.nada", [q.left(24)]), Vector2(E.esq(), 542), E.T_SECAO, E.MARFIM, HORIZONTAL_ALIGNMENT_CENTER, E.largura())
		C.botao(g, limpar_rect(), TX.t("personagens.limpar"), mp, "comum", true, 0, "limpar")
		return
	var x0 := maxf(0.0, (VISIVEIS - l.size()) * 0.5) * (faixa_rect(1).position.x - faixa_rect(0).position.x)
	for i in range(mini(VISIVEIS, l.size() - g.gal_list_scroll)):
		var cls: String = l[i + g.gal_list_scroll]
		var r := faixa_rect(i)
		r.position.x += x0
		var caminho := retrato(cls)
		C.cartao(g, r, {"tex": MINI.cartao(caminho, r.size, Vector2(0.5, 0.12), 1.35), "carregando": MINI.existe(caminho), "nome": "", "cor": UI.CLS_COL.get(cls, E.OURO), "sel": false}, mp)
		var sel: bool = cls == g.gal_cls
		if sel:
			for k in range(3):
				g.draw_rect(r.grow(1.0 + k * 1.5), Color(E.OURO_CLARO, 0.95 - k * 0.32), false, 1.6)
			C.losango(g, Vector2(r.get_center().x, r.end.y + 1), 5.0, E.OURO_CLARO)
		C.texto(g, D.nome_heroi(g, cls), Vector2(r.position.x + 4, r.end.y - 8), E.T_CORPO, E.OURO_CLARO if sel else E.TEXTO, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 8)
	for i in range(2):
		C.botao_icone(g, seta_rect(i), "esquerda" if i == 0 else "direita", mp)


static func retrato(cls: String) -> String:
	var p := SPL.caminho_arte_padronizada(cls, "retrato")
	if p != "" and ResourceLoader.exists(p):
		return p
	p = "res://assets/%s/retrato_padronizado.png" % cls
	return p if ResourceLoader.exists(p) else "res://assets/%s/selecao.png" % cls


# ---------------------------------------------------------------- entrada
static func click(g, mp: Vector2) -> void:
	var l := lista(g)
	if l.is_empty() and limpar_rect().has_point(mp):
		CAMPOS.limpar(g, "herois")
		g.sfx.play("click")
		return
	var x0 := maxf(0.0, (VISIVEIS - l.size()) * 0.5) * (faixa_rect(1).position.x - faixa_rect(0).position.x)
	for i in range(mini(VISIVEIS, l.size() - g.gal_list_scroll)):
		if Rect2(faixa_rect(i).position + Vector2(x0, 0), faixa_rect(i).size).has_point(mp):
			pick_hero(g, l[i + g.gal_list_scroll])
			return
	for i in range(2):
		if seta_rect(i).has_point(mp):
			cycle(g, -1 if i == 0 else 1)
			return
	var f := C.segmento_em(fichas_rect(), FICHAS.size(), mp)
	if f >= 0:
		aba_interna = FICHAS[f]
		skill_aberta = -1
		g.sfx.play("click")
		return
	var skins: Array = [] if _lendo_skill() else D.skins_do_heroi(g, g.gal_cls)
	for i in range(skins.size()):
		if skin_rect(i, skins.size()).has_point(mp):
			_escolher_skin(g, skins[i])
			return
	if ANIM.tem_quadros(g.gal_cls):
		if animado:
			var k := C.segmento_em(poses_rect(), POSES.size() + 1, mp)
			if k == 0:
				animado = false
				pick_anim(g, "auto")
			elif k > 0:
				pick_anim(g, POSES[k - 1])
			if k >= 0:
				g.sfx.play("click")
				return
		elif animar_rect().has_point(mp):
			animado = true
			pick_anim(g, "auto" if skill_aberta < 0 else UI.SK_KEYS[skill_aberta])
			g.sfx.play("click")
			return
	if aba_interna != "habilidades":
		return
	if g.gal_cls in ["aion", "sirius"]:
		var k := C.segmento_em(forma_rect(), 2, mp)
		if k >= 0:
			forma_aion = k
			g.sfx.play("select")
			return
	if skill_aberta >= 0:
		if voltar_rect(g).has_point(mp):
			abrir_skill(g, -1)
		return
	for i in range(5):
		if skill_rect(g, i).has_point(mp):
			abrir_skill(g, i)
			return


# skin que você tem: usa na hora. Bloqueada: mostra no palco e diz como conseguir.
static func _escolher_skin(g, s: Dictionary) -> void:
	animado = false
	g.gal_pop = 0.0
	if not s["tem"]:
		skin_previa = str(s["id"])
		g.UIH.toast(g, str(s["como"]))
		return
	skin_previa = ""
	if s["equipado"]:
		g.sfx.play("click")
		return
	g.UIH.toast(g, str(D.equipar(g, "skins", s)["msg"]), true)


static func key(g, code: int) -> void:
	match code:
		KEY_LEFT, KEY_A: cycle(g, -1)
		KEY_RIGHT, KEY_D: cycle(g, 1)
		KEY_UP, KEY_W: abrir_skill(g, posmod(skill_aberta - 1, 5) if skill_aberta >= 0 else 4)
		KEY_DOWN, KEY_S: abrir_skill(g, posmod(skill_aberta + 1, 5))


# ESC dentro da aba: fecha o detalhe da habilidade. Devolve true se fechou algo.
static func voltar(g) -> bool:
	if skill_aberta < 0 and not animado:
		return false
	_limpar_vista(g)
	return true
