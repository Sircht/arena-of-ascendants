extends RefCounted
# GUILD: janela aberta pelo rodapé do Jogar. Sem guild: criar uma e responder convites. Com guild:
# membros, cargos, convites enviados e sair. Regra e dados: nucleo/guild.gd e supabase/guild.sql.

const GUILD := preload("res://nucleo/guild.gd")
const E := preload("res://interface/hub/estilo.gd")
const C := preload("res://interface/hub/componentes.gd")
const TX := preload("res://interface/hub/textos.gd")
const CAMPOS := preload("res://interface/hub/campos.gd")

const PAINEL := Rect2(210, 82, 540, 460)
const ALTURA := 42.0
const PEDEM_CERTEZA := ["expulsar", "liderar", "sair"]     # precisam de dois cliques

static var aberto := false
static var _pos := 0
static var _certeza := ""      # ação esperando o segundo clique


static func abrir(g) -> void:
	aberto = true
	_pos = 0
	_certeza = ""
	GUILD.carregar(g)
	g.sfx.play("click")


static func fechar(g) -> void:
	aberto = false
	CAMPOS.soltar(g)
	g.sfx.play("click")


static func _eu(g) -> String:
	return str(g.supabase.sessao.get("user_id", "")) if g.supabase != null else ""


# [tipo, dados]: convite recebido, membro ou convite enviado
static func linhas() -> Array:
	if not GUILD.tem():
		return GUILD.dados.get("convites", []).map(func(c): return ["convite", c])
	return GUILD.dados.get("membros", []).map(func(m): return ["membro", m]) + GUILD.dados.get("enviados", []).map(func(c): return ["enviado", c])


# botões da linha, do canto direito para a esquerda
static func _acoes(g, l: Array) -> Array:
	match l[0]:
		"convite": return ["recusar", "aceitar"]
		"enviado": return ["cancelar"]
	return GUILD.acoes(l[1], _eu(g))


# ---------------------------------------------------------------- áreas clicáveis
static func fechar_rect() -> Rect2:
	return Rect2(PAINEL.end.x - 46, PAINEL.position.y + 16, 30, 30)

static func nome_rect() -> Rect2:
	return Rect2(PAINEL.position.x + 20, PAINEL.position.y + 126, 270, 32)

static func tag_rect() -> Rect2:
	return Rect2(nome_rect().end.x + 10, nome_rect().position.y, 100, 32)

static func criar_rect() -> Rect2:
	return Rect2(tag_rect().end.x + 10, nome_rect().position.y, PAINEL.end.x - tag_rect().end.x - 30, 32)

static func convite_rect() -> Rect2:
	return Rect2(PAINEL.position.x + 20, PAINEL.position.y + 110, 370, 32)

static func convidar_rect() -> Rect2:
	return Rect2(PAINEL.end.x - 140, convite_rect().position.y, 120, 32)

static func sair_rect() -> Rect2:
	return Rect2(PAINEL.end.x - 150, PAINEL.end.y - 40, 130, 26)

static func tentar_rect() -> Rect2:
	return Rect2(PAINEL.get_center().x - 80, PAINEL.end.y - 90, 160, 34)

static func _lista_y() -> float:
	return PAINEL.position.y + ((156.0 if GUILD.administra() else 110.0) if GUILD.tem() else 232.0)

static func visiveis() -> int:
	return int((PAINEL.end.y - (50.0 if GUILD.tem() else 14.0) - _lista_y()) / ALTURA)

static func linha_rect(k: int) -> Rect2:
	return Rect2(PAINEL.position.x + 20, _lista_y() + k * ALTURA, PAINEL.size.x - 46, ALTURA - 5.0)

static func acao_rect(k: int, i: int) -> Rect2:
	var r := linha_rect(k)
	return Rect2(r.end.x - 98 - i * 96, r.position.y + 6, 90, 25)


# ---------------------------------------------------------------- desenho
static func draw(g, mp: Vector2) -> void:
	C.cortina(g)
	C.painel(g, PAINEL, true)
	C.icone(g, "guild", PAINEL.position + Vector2(38, 32), 27.0)
	C.nobre(g, TX.t("guild.titulo"), PAINEL.position + Vector2(62, 40), E.T_TITULO)
	C.divisor(g, PAINEL.position.x + 20, PAINEL.end.x - 20, PAINEL.position.y + 56)
	C.botao_icone(g, fechar_rect(), "fechar", mp)
	if GUILD.estado in ["parado", "carregando"]:
		C.carregando(g, Rect2(PAINEL.position + Vector2(0, 180), Vector2(PAINEL.size.x, 60)))
		return
	if GUILD.estado != "ok":
		C.vazio(g, Rect2(PAINEL.position + Vector2(0, 80), PAINEL.size - Vector2(0, 180)), "guild", TX.t("guild.estados." + GUILD.estado), TX.t("guild.estados_info." + GUILD.estado))
		if GUILD.estado != "sem_conta":
			C.botao(g, tentar_rect(), TX.t("guild.tentar"), mp)
		return
	if GUILD.tem():
		_minha(g, mp)
	else:
		_criar(g, mp)
	var ls := linhas()
	var maximo := maxi(0, ls.size() - visiveis())
	_pos = clampi(_pos, 0, maximo)
	for k in range(mini(visiveis(), ls.size() - _pos)):
		_linha(g, k, ls[_pos + k], mp)
	C.rolagem(g, Rect2(PAINEL.end.x - 20, _lista_y(), 4, visiveis() * ALTURA - 5.0), _pos, maximo, visiveis())


static func _criar(g, mp: Vector2) -> void:
	var x := PAINEL.position.x + 20.0
	C.nobre(g, TX.t("guild.criar_titulo"), Vector2(x, PAINEL.position.y + 80), E.T_SECAO)
	C.paragrafo(g, TX.t("guild.criar_info"), Vector2(x, PAINEL.position.y + 86), PAINEL.size.x - 40, E.T_CORPO, E.APAGADO, 2)
	C.campo(g, nome_rect(), CAMPOS.foco_em(g) == "guild_nome", "guild")
	CAMPOS.mostrar(g, "guild_nome", nome_rect())
	C.campo(g, tag_rect(), CAMPOS.foco_em(g) == "guild_tag", "titulos")
	CAMPOS.mostrar(g, "guild_tag", tag_rect())
	var tag := CAMPOS.texto(g, "guild_tag").to_upper()
	C.botao(g, criar_rect(), TX.t("guild.criar"), mp, "principal", not GUILD.ocupado and tag != "" and CAMPOS.texto(g, "guild_nome") != "")
	var previa := TX.t("guild.previa")
	var y := nome_rect().end.y + 20.0
	C.texto(g, previa, Vector2(x, y), E.T_CORPO, E.APAGADO)
	C.texto(g, GUILD.nome(tag if tag != "" else "TAG", g.acc_name), Vector2(x + C.largura_texto(previa, E.T_CORPO) + 8.0, y), E.T_DESTAQUE, Color.WHITE)
	C.secao(g, TX.t("guild.convites"), PAINEL, PAINEL.position.y + 216, E.T_DESTAQUE)
	if linhas().is_empty():
		C.vazio(g, Rect2(PAINEL.position + Vector2(0, 250), PAINEL.size - Vector2(0, 240)), "correio", TX.t("guild.sem_convites"), TX.t("guild.sem_convites_info"))


static func _minha(g, mp: Vector2) -> void:
	var gu: Dictionary = GUILD.dados["guild"]
	var x := PAINEL.position.x + 20.0
	C.nobre(g, GUILD.nome(gu["tag"], gu["nome"]), Vector2(x, PAINEL.position.y + 88), E.T_TITULO - 2, E.OURO_CLARO, HORIZONTAL_ALIGNMENT_LEFT, 360.0)
	C.texto(g, TX.t("guild.membros", [GUILD.dados["membros"].size()]), Vector2(x, PAINEL.position.y + 86), E.T_CORPO, E.APAGADO, HORIZONTAL_ALIGNMENT_RIGHT, PAINEL.size.x - 40)
	if GUILD.administra():
		C.campo(g, convite_rect(), CAMPOS.foco_em(g) == "guild_convite", "amigos")
		CAMPOS.mostrar(g, "guild_convite", convite_rect())
		C.botao(g, convidar_rect(), TX.t("guild.convidar"), mp, "principal", not GUILD.ocupado and CAMPOS.texto(g, "guild_convite") != "")
	C.botao(g, sair_rect(), TX.t("guild.confirmar" if _certeza == "sair" else "guild.sair"), mp, "comum", not GUILD.ocupado)


static func _linha(g, k: int, l: Array, mp: Vector2) -> void:
	var r := linha_rect(k)
	C.linha(g, r, mp, false, false)
	var d: Dictionary = l[1]
	var acoes := _acoes(g, l)
	var nome := str(d["nome"])
	var apoio := TX.t("guild.enviado")
	if l[0] == "convite":
		nome = GUILD.nome(d["tag"], nome)
		apoio = TX.t("guild.convite_de", [d["de"]])
	elif l[0] == "membro":
		apoio = TX.t("guild.cargos." + str(d["cargo"]))
	var lider: bool = d.get("cargo", "") == "lider"
	C.losango(g, Vector2(r.position.x + 18, r.get_center().y), 6.0, E.OURO if lider or l[0] == "convite" else (E.INFO if d.get("cargo", "") == "oficial" else E.LINHA_FRACA))
	var w := acao_rect(k, acoes.size() - 1).position.x - r.position.x - 42.0 if not acoes.is_empty() else r.size.x - 50.0
	C.texto(g, nome, Vector2(r.position.x + 34, r.position.y + 18), E.T_DESTAQUE, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, w)
	C.texto(g, apoio, Vector2(r.position.x + 34, r.position.y + 32), E.T_LEGENDA + 1, E.OURO if lider else E.APAGADO, HORIZONTAL_ALIGNMENT_LEFT, w)
	for i in range(acoes.size()):
		var certeza := _certeza == _chave(acoes[i], d)
		C.botao(g, acao_rect(k, i), TX.t("guild.confirmar") if certeza else TX.t("guild." + str(acoes[i])), mp, "principal" if acoes[i] == "aceitar" or certeza else "comum", not GUILD.ocupado, 11)


static func _chave(acao: String, d: Dictionary) -> String:
	return acao + str(d.get("conta", d.get("id", "")))


# ---------------------------------------------------------------- entrada
static func criar(g) -> void:
	if CAMPOS.texto(g, "guild_nome") != "" and CAMPOS.texto(g, "guild_tag") != "":
		await _pedir(g, "criar", {"p_nome": CAMPOS.texto(g, "guild_nome"), "p_tag": CAMPOS.texto(g, "guild_tag")}, "criar", ["guild_nome", "guild_tag"])


static func convidar(g) -> void:
	if CAMPOS.texto(g, "guild_convite") != "":
		await _pedir(g, "convidar", {"p_nome": CAMPOS.texto(g, "guild_convite")}, "convidar", ["guild_convite"])


# o campo só esvazia se deu certo, para corrigir sem digitar de novo
static func _pedir(g, funcao: String, corpo: Dictionary, feito := "", campos := []) -> void:
	var motivo: String = await GUILD.agir(g, funcao, corpo)
	if motivo != "":
		g.UIH.toast(g, TX.t("guild.erros." + motivo))
		if motivo in ["sem_guild", "convite_nao_existe", "jogador_nao_existe", "ja_tem_guild", "sem_permissao"]:
			GUILD.carregar(g)     # a lista na tela ficou velha
		return
	for c in campos:
		CAMPOS.limpar(g, c)
	if feito != "":
		g.UIH.toast(g, TX.t("guild.feito." + feito), true)


static func click(g, mp: Vector2) -> void:
	var antes := _certeza
	_certeza = ""
	if fechar_rect().has_point(mp) or not PAINEL.has_point(mp):
		fechar(g)
		return
	if GUILD.estado != "ok":
		if tentar_rect().has_point(mp) and not GUILD.estado in ["sem_conta", "carregando"]:
			GUILD.carregar(g)
		return
	if GUILD.ocupado:
		return
	if GUILD.tem():
		if GUILD.administra() and convidar_rect().has_point(mp):
			convidar(g)
			return
		if sair_rect().has_point(mp):
			g.sfx.play("click")
			if antes == "sair":
				_pedir(g, "sair", {}, "sair")
			else:
				_certeza = "sair"
			return
	elif criar_rect().has_point(mp):
		criar(g)
		return
	var ls := linhas()
	for k in range(mini(visiveis(), ls.size() - _pos)):
		var acoes := _acoes(g, ls[_pos + k])
		for i in range(acoes.size()):
			if acao_rect(k, i).has_point(mp):
				g.sfx.play("click")
				_agir(g, acoes[i], ls[_pos + k][1], antes)
				return


static func _agir(g, acao: String, d: Dictionary, antes: String) -> void:
	if acao in PEDEM_CERTEZA and antes != _chave(acao, d):
		_certeza = _chave(acao, d)
		return
	match acao:
		"aceitar": _pedir(g, "responder", {"p_guild": d["id"], "p_aceitar": true}, "aceitar")
		"recusar": _pedir(g, "responder", {"p_guild": d["id"], "p_aceitar": false})
		"cancelar": _pedir(g, "cancelar_convite", {"p_conta": d["conta"]})
		"expulsar": _pedir(g, "expulsar", {"p_conta": d["conta"]})
		"promover": _pedir(g, "cargo", {"p_conta": d["conta"], "p_cargo": "oficial"})
		"rebaixar": _pedir(g, "cargo", {"p_conta": d["conta"], "p_cargo": "membro"})
		"liderar": _pedir(g, "cargo", {"p_conta": d["conta"], "p_cargo": "lider"})


static func wheel(_g, d: int) -> void:
	_certeza = ""
	_pos = C.rolar(_pos, d, linhas().size() - visiveis())
