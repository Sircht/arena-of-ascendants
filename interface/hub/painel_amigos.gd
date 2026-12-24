extends RefCounted
# AMIGOS: janela aberta pelo rodapé do Jogar. Pedidos, amigos, pedidos enviados e adicionar por
# nome. A regra e os dados são de nucleo/amigos.gd (contas deste computador, por enquanto).

const AO := preload("res://nucleo/amigos_online.gd")
const UiLan := preload("res://interface/ui_lan.gd")
const AM := preload("res://nucleo/amigos.gd")
const E := preload("res://interface/hub/estilo.gd")
const C := preload("res://interface/hub/componentes.gd")
const TX := preload("res://interface/hub/textos.gd")
const CAMPOS := preload("res://interface/hub/campos.gd")

const PAINEL := Rect2(230, 92, 500, 430)
const VISIVEIS := 6

static var aberto := false
static var _pos := 0
static var _linhas: Array = []
static var _aviso := ""
static var _online: Array = []
static var _online_ok := false
static var _buscando := false
static var _ultima_busca := 0      # [[tipo, nome], ...]: pedido, amigo ou enviado


static func abrir(g) -> void:
	aberto = true
	_pos = 0
	atualizar(g)
	g.sfx.play("click")


static func fechar(g) -> void:
	aberto = false
	g.sfx.play("click")


static func atualizar(g) -> void:
	var nomes: Array = AM.friends(g).keys()
	nomes.sort_custom(func(a, b): return str(a).to_lower() < str(b).to_lower())
	atualizar_online(g)
	if _online_ok:
		_linhas = _online
		return
	_linhas = AM.incoming(g).map(func(n): return ["pedido", str(n)]) + nomes.map(func(n): return ["amigo", str(n)]) + AM.outgoing(g).map(func(n): return ["enviado", str(n)])


# ---------------------------------------------------------------- áreas clicáveis
static func fechar_rect() -> Rect2:
	return Rect2(PAINEL.end.x - 46, PAINEL.position.y + 16, 30, 30)

static func nome_rect() -> Rect2:
	return Rect2(PAINEL.position.x + 20, PAINEL.position.y + 70, 320, 32)

static func adicionar_rect() -> Rect2:
	return Rect2(PAINEL.end.x - 150, PAINEL.position.y + 70, 130, 32)

static func linha_rect(k: int) -> Rect2:
	return Rect2(PAINEL.position.x + 20, PAINEL.position.y + 116 + k * 48, PAINEL.size.x - 46, 42)

# i = 0: botão da direita; 1: o da esquerda
static func acao_rect(k: int, i: int) -> Rect2:
	var r := linha_rect(k)
	return Rect2(r.end.x - 96 - i * 94, r.position.y + 8, 88, 26)


# ---------------------------------------------------------------- desenho
static func draw(g, mp: Vector2) -> void:
	C.cortina(g)
	C.painel(g, PAINEL, true)
	C.icone(g, "amigos", PAINEL.position + Vector2(38, 32), 27.0)
	C.nobre(g, TX.t("amigos.titulo"), PAINEL.position + Vector2(62, 40), E.T_TITULO)
	C.divisor(g, PAINEL.position.x + 20, PAINEL.end.x - 20, PAINEL.position.y + 56)
	C.botao_icone(g, fechar_rect(), "fechar", mp)
	C.campo(g, nome_rect(), CAMPOS.foco_em(g) == "amigo", "amigos")
	CAMPOS.mostrar(g, "amigo", nome_rect())
	C.botao(g, adicionar_rect(), TX.t("amigos.adicionar"), mp, "comum", CAMPOS.texto(g, "amigo") != "")
	if _linhas.is_empty():
		C.vazio(g, Rect2(PAINEL.position + Vector2(0, 116), PAINEL.size - Vector2(0, 140)), "amigos", TX.t("amigos.nenhum"), TX.t("amigos.nenhum_info"))
		return
	var maximo := maxi(0, _linhas.size() - VISIVEIS)
	_pos = clampi(_pos, 0, maximo)
	for k in range(mini(VISIVEIS, _linhas.size() - _pos)):
		_linha(g, k, _linhas[_pos + k], mp)
	C.rolagem(g, Rect2(PAINEL.end.x - 20, PAINEL.position.y + 116, 4, VISIVEIS * 48 - 6), _pos, maximo, VISIVEIS)


static func _linha(g, k: int, l: Array, mp: Vector2) -> void:
	var r := linha_rect(k)
	C.linha(g, r, mp, false, false)
	var st: Array = AM.status(g, l[1])
	var online: bool = (l[0] == "amigo" and str(l[3]) != "offline") if l.size() > 3 else (l[0] == "amigo" and st[0])
	C.losango(g, Vector2(r.position.x + 18, r.get_center().y), 6.0, E.BOM if online else (E.OURO if l[0] == "pedido" else E.LINHA_FRACA))
	var w := (acao_rect(k, 2 if l.size() > 3 and l[0] == "amigo" else (1 if l[0] in ["pedido", "convite"] else 0)).position.x) - r.position.x - 46.0
	C.texto(g, l[1], Vector2(r.position.x + 34, r.position.y + 19), E.T_DESTAQUE, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, w)
	var apoio: String = (str(l[3]) if l[0] == "amigo" else ("convite para a sala " + str(l[3]) if l[0] == "convite" else TX.t("amigos." + l[0]))) if l.size() > 3 else (str(st[1]) if l[0] == "amigo" else TX.t("amigos." + l[0]))
	C.texto(g, apoio, Vector2(r.position.x + 34, r.position.y + 34), E.T_LEGENDA + 1, E.BOM if online else E.APAGADO, HORIZONTAL_ALIGNMENT_LEFT, w)
	match l[0]:
		"pedido":
			C.botao(g, acao_rect(k, 1), TX.t("amigos.aceitar"), mp, "principal")
			C.botao(g, acao_rect(k, 0), TX.t("amigos.recusar"), mp)
		"convite":
			C.botao(g, acao_rect(k, 1), "Entrar", mp, "principal")
			C.botao(g, acao_rect(k, 0), TX.t("amigos.recusar"), mp)
		"bloqueado":
			C.botao(g, acao_rect(k, 0), "Desbloquear", mp)
		"amigo":
			C.botao(g, acao_rect(k, 0), TX.t("amigos.remover"), mp)
			if l.size() > 3:
				C.botao(g, acao_rect(k, 1), "Convidar", mp, "principal")
				C.botao(g, acao_rect(k, 2), "Bloquear", mp)
		_:
			C.botao(g, acao_rect(k, 0), TX.t("amigos.cancelar"), mp)
			if l.size() > 3:
				C.botao(g, acao_rect(k, 1), "Bloquear", mp)


# ---------------------------------------------------------------- entrada
static func adicionar(g) -> void:
	var nome := CAMPOS.texto(g, "amigo")
	if nome == "":
		return
	if AO.disponivel(g):
		_enviar_online(g, nome)
	else:
		g.UIH.toast(g, AM.send_request(g, nome), true)
	CAMPOS.limpar(g, "amigo")
	atualizar(g)


static func click(g, mp: Vector2) -> void:
	if fechar_rect().has_point(mp) or not PAINEL.has_point(mp):
		fechar(g)
		return
	if adicionar_rect().has_point(mp):
		adicionar(g)
		return
	for k in range(mini(VISIVEIS, _linhas.size() - _pos)):
		var l: Array = _linhas[_pos + k]
		var i := 0 if acao_rect(k, 0).has_point(mp) else (1 if acao_rect(k, 1).has_point(mp) else (2 if acao_rect(k, 2).has_point(mp) else -1))
		if i < 0:
			continue
		if l.size() > 3:
			var mapa := {"pedido": ["recusar", "aceitar"], "amigo": ["remover", "convidar", "bloquear"], "convite": ["recusar_convite", "entrar"], "enviado": ["cancelar", "bloquear"], "bloqueado": ["desbloquear"]}
			var opcoes: Array = mapa.get(l[0], [])
			if i < opcoes.size():
				_agir_online(g, str(opcoes[i]), l)
		else:
			match l[0]:
				"pedido": AM.accept(g, l[1]) if i == 1 else AM.decline(g, l[1])
				"amigo": AM.remove(g, l[1])
				_: AM.cancel(g, l[1])
		g.sfx.play("click")
		atualizar(g)
		return


static func wheel(_g, d: int) -> void:
	_pos = C.rolar(_pos, d, _linhas.size() - VISIVEIS)

static func atualizar_online(g) -> void:
	if _buscando or not AO.disponivel(g):
		return
	var agora := int(Time.get_unix_time_from_system())
	if agora - _ultima_busca < 20:
		return
	_ultima_busca = agora
	_buscando = true
	_buscar_online(g)

static func _buscar_online(g) -> void:
	await AO.marcar_presenca(g, false)
	var r: Dictionary = await AO.listar(g)
	_buscando = false
	if bool(r.get("ok", false)):
		_online = r.get("linhas", [])
		_online_ok = true
	else:
		_online_ok = false
		_aviso = str(r.get("erro", "amigos online indisponivel"))

static func _agir_online(g, acao: String, l: Array) -> void:
	var r: Dictionary = {"ok": false, "erro": "acao desconhecida"}
	match acao:
		"aceitar": r = await AO.aceitar_pedido(g, str(l[2]))
		"recusar", "remover", "cancelar": r = await AO.recusar_ou_remover(g, str(l[2]))
		"bloquear": r = await AO.bloquear(g, str(l[2]))
		"desbloquear": r = await AO.desbloquear(g, str(l[2]))
		"convidar":
			var codigo := str(g.net.sala_cfg.get("codigo", "")) if g.net != null else ""
			r = await AO.convidar_sala(g, str(l[2]), codigo)
		"entrar":
			r = await AO.responder_convite(g, str(l[2]))
			if bool(r.get("ok", false)):
				UiLan.le(g, "lan_ip").text = str(l[3])
				UiLan.do_join(g)
		"recusar_convite": r = await AO.responder_convite(g, str(l[2]))
	_aviso = "feito" if bool(r.get("ok", false)) else str(r.get("erro", "falhou"))
	_ultima_busca = 0
	atualizar_online(g)

static func _enviar_online(g, nome: String) -> void:
	var r: Dictionary = await AO.enviar_pedido(g, nome)
	g.UIH.toast(g, "pedido enviado para " + str(r.get("nome", nome)) if bool(r.get("ok", false)) else str(r.get("erro", "falhou")), true)
	_ultima_busca = 0
	atualizar_online(g)
