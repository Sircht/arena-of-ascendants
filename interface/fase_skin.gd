extends RefCounted
# FASE DE SKIN da seleção (pedido de Christopher em 30/12/2026, fluxo tipo
# champion select sem copiar design): confirmou o herói, abre o tempo de
# escolher a skin com apresentação cinematográfica dentro da própria tela de
# seleção. Só a grade de heróis dá lugar às skins, a HUD de equipes, chat e
# preparação de cada tela permanece desenhada e clicável por quem chama.
#
# Este arquivo é o coordenador fino. As peças visuais moram em
# interface/fase_skin/: tema (tokens), dados (foco por skin), splash,
# cartao, carrossel, contagem, confirmar e animacoes. Nenhum componente
# visual inicia partida, envia RPC ou decide resultado: clique, tecla e
# expiração convergem para a finalização que já existia em cada tela
# (ui_select.confirmar_skin no solo, skin_pronta na sala), com trava contra
# confirmação dupla. Equipar é o mesmo caminho da Coleção
# (interface/hub/dados.gd equipar), que salva no perfil e avisa a sala.
# Tempo da fase em data/selecao_layout.json -> regras.fase_skin_tempo_s.
#
# Uso por tela, em duas camadas para a HUD ficar entre a splash e a frente:
#   FASE.desenhar_fundo(ctx)   splash tela cheia, gradientes e vinheta
#   ... HUD da tela (equipes, preparação, logo) ...
#   FASE.desenhar_frente(ctx)  título, contagem, nomes, cartões, confirmar
# ctx é um dicionário com canvas, tela, origem, k, cls, heroi_nome, ops,
# atual, resta, total, mouse e os ajustes de posição de cada tela. Medidas
# no quadro de referência 1920x1080, origem e k convertem para a tela real
# (solo desenha em 960x600, sala usa base e k de tela_modular.gd).

const SKINS := preload("res://nucleo/skins_heroi.gd")
const COL := preload("res://nucleo/colecao.gd")
const DADOS_HUB := preload("res://interface/hub/dados.gd")
const TEMA := preload("res://interface/fase_skin/tema.gd")
const DADOS := preload("res://interface/fase_skin/dados.gd")
const SPLASH := preload("res://interface/fase_skin/splash.gd")
const CARTAO := preload("res://interface/fase_skin/cartao.gd")
const CARROSSEL := preload("res://interface/fase_skin/carrossel.gd")
const CONTAGEM := preload("res://interface/fase_skin/contagem.gd")
const CONFIRMAR := preload("res://interface/fase_skin/confirmar.gd")
const ANIM := preload("res://interface/fase_skin/animacoes.gd")

static var _tempo := -1.0
# estado visual da fase aberta (uma por vez, solo ou sala)
static var _aberta_em := 0.0
static var _trava := false
static var _janela := 0
static var _janela_anim := 0.0
static var _mostrar_selecionada := true
static var _atual_chave := ""
static var _op_anterior := {}
static var _troca_em := 0.0
static var _escalas := {}
static var _ultimo_desenho := 0.0


static func tempo() -> float:
	if _tempo < 0.0:
		_tempo = 8.0
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/selecao_layout.json"))
		if d is Dictionary:
			_tempo = maxf(3.0, float((d.get("regras", {}) as Dictionary).get("fase_skin_tempo_s", 8.0)))
	return _tempo


## Abre a fase: zera janela, trava e animações de entrada.
static func abrir() -> void:
	_aberta_em = ANIM.agora()
	_trava = false
	_janela = 0
	_janela_anim = 0.0
	_mostrar_selecionada = true
	_atual_chave = ""
	_op_anterior = {}
	_troca_em = 0.0
	_escalas = {}


## Trava contra confirmação dupla: o primeiro clique ou expiração passa,
## o segundo no mesmo instante volta falso e a tela ignora.
static func travar_confirmacao() -> bool:
	if _trava:
		return false
	_trava = true
	return true


static func foco_base(cls: String) -> Vector2:
	return DADOS.foco_base(cls)


static func foco_skin(item: String) -> Vector2:
	var f := DADOS.foco_cartao(item)
	return Vector2(f.x, f.y)


static func textura(caminho: String) -> Texture2D:
	return SPLASH.textura(caminho)


## Texto de como desbloquear, o mesmo que a Coleção mostra.
static func _como(item: String) -> String:
	for it in COL.itens_skins_avulsas():
		if str(it.get("id", "")) == item:
			return str(COL.cfg().get("skins_avulsas", {}).get("como", "Em breve"))
	if item.ends_with("alpha"):
		return COL.COMO_ALPHA
	if item.ends_with("beta"):
		return COL.COMO_BETA
	return "Desbloqueie na Coleção"


## Opções da fase: a original primeiro, depois todas as skins do herói.
## Quem não tem a skin vê o cartão bloqueado com cadeado, nunca equipável,
## sem abrir loja nos segundos da fase. Posse é a leitura atual do perfil,
## equipar continua validando pelo caminho da Coleção.
static func opcoes(g, cls: String) -> Array:
	var reserva := "res://assets/%s/cena.webp" % cls
	var out: Array = [{"id": "", "nome": "Original", "item": "", "original": true,
		"tem": true, "bloqueada": false, "como": "",
		"splash": reserva, "splash_reserva": reserva,
		"foco": foco_base(cls),
		"enq": DADOS.enquadramento(cls, "", "", true)}]
	for id in SKINS.ids(cls):
		var dados := SKINS.dados(cls, str(id))
		var item := str(dados.get("item", ""))
		if item == "":
			item = "skin_%s_%s" % [cls, str(id)]   # Atlas: id do item na Coleção
		var tem: bool = g.prof is Dictionary and COL.possui(g.prof, item)
		out.append({"id": str(id), "nome": str(dados.get("nome", id)), "item": item,
			"original": false, "tem": tem, "bloqueada": not tem,
			"como": "" if tem else _como(item),
			"splash": str(dados.get("splash", "")), "splash_reserva": reserva,
			"foco": foco_skin(item),
			"enq": DADOS.enquadramento(cls, str(id), item, false)})
	return out


static func atual(g, cls: String) -> String:
	return SKINS.equipada(cls, g.prof) if g.prof is Dictionary else ""


## Escolhe a opção: equipa de verdade (perfil salvo, sala avisada). Bloqueada
## nunca equipa, nem pelo fim do tempo. Escolher a que já está equipada não
## desequipa, a fase é de confirmar, não de alternar.
static func escolher(g, cls: String, op: Dictionary) -> bool:
	if bool(op.get("bloqueada", false)) or not bool(op.get("tem", true)):
		g.sfx.play("click", -8.0, 0.7)
		return false
	if str(op.get("id", "")) == atual(g, cls):
		return true
	var r: Dictionary = DADOS_HUB.equipar(g, "skins",
		{"id": str(op.get("item", "")), "nome": str(op.get("nome", "")),
		"vaga": SKINS.vaga(cls), "original": bool(op.get("original", false)),
		"tem": true, "equipado": false})
	if bool(r.get("ok", false)):
		g.sfx.play("select", -4.0, 1.15)
		return true
	return false


## Compatibilidade com o desenho antigo: splash cobrindo a tela pelo foco,
## agora com gradientes modulares em vez de faixa escura chapada.
static func desenhar_splash(g, tex: Texture2D, tela: Rect2, foco: Vector2) -> void:
	var enq := {"foco": foco, "destino": Vector2(clampf(foco.x, 0.44, 0.56), 0.24),
		"zoom": 1.0, "destaque": TEMA.OURO}
	g.draw_rect(tela, TEMA.FUNDO)
	SPLASH.desenhar_camada(g, tex, tela, enq)
	SPLASH.desenhar_gradientes(g, tela)


# ------------------------------------------------------------------ contexto
static func _op_atual(ctx: Dictionary) -> Dictionary:
	var ops: Array = ctx.get("ops", [])
	for op in ops:
		if str(op.get("id", "")) == str(ctx.get("atual", "")):
			return op
	return ops[0] if not ops.is_empty() else {}


static func _ref(ctx: Dictionary, r: Rect2) -> Rect2:
	var k := float(ctx.get("k", 1.0))
	var origem: Vector2 = ctx.get("origem", Vector2.ZERO)
	return Rect2(origem + r.position * k, r.size * k)


static func _ponto(ctx: Dictionary, p: Vector2) -> Vector2:
	var k := float(ctx.get("k", 1.0))
	var origem: Vector2 = ctx.get("origem", Vector2.ZERO)
	return origem + p * k


static func _centro_x(ctx: Dictionary) -> float:
	return float(ctx.get("centro_x", 960.0))


static func _largura_carrossel(ctx: Dictionary) -> float:
	return float(ctx.get("carrossel_largura", TEMA.CARROSSEL_LARGURA))


static func _garantir_aberta() -> void:
	if _aberta_em <= 0.0:
		abrir()


# -------------------------------------------------------------------- fundo
## Camada de trás: splash tela cheia sem faixa, brilho da skin, gradientes
## e vinheta. A HUD da tela desenha depois, por cima, e continua clicável
## porque nada decorativo daqui registra alvo de mouse.
static func desenhar_fundo(ctx: Dictionary) -> void:
	_garantir_aberta()
	var canvas = ctx.get("canvas")
	var tela: Rect2 = ctx.get("tela", Rect2(0, 0, 1920, 1080))
	var op := _op_atual(ctx)
	var chave := str(ctx.get("cls", "")) + ":" + str(op.get("id", ""))
	if chave != _atual_chave:
		if _atual_chave != "" and not _op_anterior.is_empty():
			_troca_em = ANIM.agora()
		_atual_chave = chave
	canvas.draw_rect(tela, TEMA.FUNDO)
	var p_troca := ANIM.progresso(_troca_em, TEMA.TRANSICAO_SPLASH_S)
	var enq: Dictionary = op.get("enq", {})
	if p_troca < 1.0 and not _op_anterior.is_empty() \
			and str(_op_anterior.get("id", "")) != str(op.get("id", "")):
		SPLASH.desenhar_camada(canvas,
			SPLASH.textura(str(_op_anterior.get("splash", ""))), tela,
			_op_anterior.get("enq", {}), 1.0, 1.0 + 0.02 * p_troca)
		SPLASH.desenhar_camada(canvas, SPLASH.textura(str(op.get("splash", ""))),
			tela, enq, ANIM.suave(p_troca), 1.035 - 0.035 * ANIM.saida(p_troca))
	else:
		SPLASH.desenhar_camada(canvas, SPLASH.textura(str(op.get("splash", ""))),
			tela, enq)
	_op_anterior = op
	SPLASH.desenhar_brilho(canvas, tela, enq)
	SPLASH.desenhar_gradientes(canvas, tela)
	var p_entrada := ANIM.progresso(_aberta_em, TEMA.ENTRADA_S)
	if p_entrada < 1.0:
		canvas.draw_rect(tela, Color(0.0, 0.0, 0.0, (1.0 - ANIM.saida(p_entrada)) * 0.55))


# ------------------------------------------------------------------- frente
## Geometria clicável da fase na tela real, para clique, roda e testes.
static func geometria(ctx: Dictionary) -> Dictionary:
	var ops: Array = ctx.get("ops", [])
	var total := ops.size()
	var vis := CARROSSEL.visiveis(_largura_carrossel(ctx), total)
	var cartoes := {}
	for i in total:
		cartoes[i] = _ref(ctx, CARROSSEL.retangulo_ref(i, total, _centro_x(ctx),
			_largura_carrossel(ctx), _janela_anim))
	return {"cartoes": cartoes, "visiveis": vis,
		"area_carrossel": _ref(ctx, CARROSSEL.area_ref(total, _centro_x(ctx),
			_largura_carrossel(ctx))),
		"seta_esq": _ref(ctx, CARROSSEL.seta_ref(-1, total, _centro_x(ctx),
			_largura_carrossel(ctx))),
		"seta_dir": _ref(ctx, CARROSSEL.seta_ref(1, total, _centro_x(ctx),
			_largura_carrossel(ctx))),
		"confirmar": _ref(ctx, CONFIRMAR.retangulo_ref(
			float(ctx.get("confirmar_x", _centro_x(ctx))))),
		"contagem": _ponto(ctx, TEMA.CONTAGEM_CENTRO)}


static func _rolar(d: int, total: int, vis: int) -> void:
	_janela = clampi(_janela + d, 0, maxi(0, total - vis))


static func _mostrar(i: int, total: int, vis: int) -> void:
	if i < _janela:
		_janela = i
	elif i >= _janela + vis:
		_janela = i - vis + 1
	_janela = clampi(_janela, 0, maxi(0, total - vis))


## Nome grande da skin sem repetir o herói que já vai pequeno em cima:
## Valeron Alpha vira ALPHA, Guardiã Lunar fica inteira.
static func nome_curto(heroi: String, nome_skin: String) -> String:
	var prefixo := heroi.strip_edges() + " "
	if nome_skin.to_lower().begins_with(prefixo.to_lower()):
		return nome_skin.substr(prefixo.length())
	return nome_skin


static func desenhar_frente(ctx: Dictionary) -> void:
	_garantir_aberta()
	var canvas = ctx.get("canvas")
	var k := float(ctx.get("k", 1.0))
	var ops: Array = ctx.get("ops", [])
	var total := ops.size()
	var vis := CARROSSEL.visiveis(_largura_carrossel(ctx), total)
	var mouse: Vector2 = ctx.get("mouse", Vector2(-9999.0, -9999.0))
	var t := ANIM.agora()
	var dt := clampf(t - _ultimo_desenho, 0.0, 0.1) if _ultimo_desenho > 0.0 else 0.016
	_ultimo_desenho = t
	_janela = clampi(_janela, 0, maxi(0, total - vis))
	if _mostrar_selecionada:
		_mostrar_selecionada = false
		var sel := 0
		for i in total:
			if str(ops[i].get("id", "")) == str(ctx.get("atual", "")):
				sel = i
		_janela = clampi(sel - vis / 2, 0, maxi(0, total - vis))
		_janela_anim = float(_janela)
	_janela_anim = lerpf(_janela_anim, float(_janela), 1.0 - exp(-dt * 14.0))
	if absf(_janela_anim - float(_janela)) < 0.001:
		_janela_anim = float(_janela)
	var geo := geometria(ctx)
	var alvos: Variant = ctx.get("alvos", null)
	var entrada := ANIM.progresso(_aberta_em, TEMA.ENTRADA_S)

	_desenhar_titulo(ctx, entrada)
	CONTAGEM.desenhar(canvas, geo["contagem"], k, float(ctx.get("resta", 0.0)),
		float(ctx.get("total", tempo())), t, entrada)
	_desenhar_nomes(ctx, entrada)

	# cartões: não selecionados primeiro, selecionada por cima de todos
	var pressionado := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var ordem: Array = []
	for i in total:
		if str(ops[i].get("id", "")) != str(ctx.get("atual", "")):
			ordem.append(i)
	for i in total:
		if str(ops[i].get("id", "")) == str(ctx.get("atual", "")):
			ordem.append(i)
	var area: Rect2 = geo["area_carrossel"]
	var tooltip := {}
	for i in ordem:
		var op: Dictionary = ops[i]
		var r_base: Rect2 = geo["cartoes"][i]
		if r_base.get_center().x < area.position.x - 90.0 * k \
				or r_base.get_center().x > area.end.x + 90.0 * k:
			continue
		if alvos is Dictionary and r_base.get_center().x >= area.position.x \
				and r_base.get_center().x <= area.end.x:
			alvos["skin:%d" % i] = r_base
		var selecionada := str(op.get("id", "")) == str(ctx.get("atual", ""))
		var hover := r_base.has_point(mouse)
		var alvo_escala := 1.05 if selecionada else (1.035 if hover else 1.0)
		if hover and pressionado and not selecionada:
			alvo_escala = 0.985
		var chave_escala := str(ctx.get("cls", "")) + ":" + str(op.get("id", ""))
		var escala := lerpf(float(_escalas.get(chave_escala, alvo_escala)), alvo_escala,
			1.0 - exp(-dt / TEMA.TRANSICAO_CARTAO_S * 3.0))
		_escalas[chave_escala] = escala
		var p_entrada := ANIM.progresso(_aberta_em + float(i) * 0.045, 0.3)
		var subida := (1.0 - ANIM.saida(p_entrada)) * 30.0 * k
		var elevacao := (4.0 if selecionada else (2.0 if hover else 0.0)) * k
		var tam := r_base.size * escala
		var r := Rect2(r_base.get_center() - tam * 0.5 + Vector2(0.0, subida - elevacao), tam)
		# cartão saindo da janela apaga na borda em vez de invadir a HUD
		var alfa := ANIM.suave(p_entrada)
		var margem_fade := 130.0 * k
		if r.get_center().x < area.position.x + margem_fade:
			alfa *= clampf((r.get_center().x - area.position.x + 40.0 * k) / margem_fade, 0.0, 1.0)
		if r.get_center().x > area.end.x - margem_fade:
			alfa *= clampf((area.end.x - r.get_center().x + 40.0 * k) / margem_fade, 0.0, 1.0)
		CARTAO.desenhar(canvas, r, k, op, {"selecionada": selecionada, "hover": hover,
			"bloqueada": bool(op.get("bloqueada", false)), "alfa": alfa})
		if hover and bool(op.get("bloqueada", false)):
			tooltip = {"op": op, "r": r_base}

	if total > vis:
		var seta_esq: Rect2 = geo["seta_esq"]
		var seta_dir: Rect2 = geo["seta_dir"]
		if alvos is Dictionary:
			alvos["skin_seta:-1"] = seta_esq
			alvos["skin_seta:1"] = seta_dir
		CARROSSEL.desenhar_seta(canvas, seta_esq, k, -1,
			seta_esq.has_point(mouse), _janela > 0)
		CARROSSEL.desenhar_seta(canvas, seta_dir, k, 1,
			seta_dir.has_point(mouse), _janela < total - vis)
		CARROSSEL.desenhar_indicador(canvas,
			_ponto(ctx, Vector2(_centro_x(ctx), TEMA.CARROSSEL_Y + TEMA.CARTAO.y * 0.5 + 26.0)),
			k, total - vis + 1, _janela)

	# confirmar metálico, confirmado bloqueia e vira aguardando
	var confirmado := bool(ctx.get("confirmado", false)) or _trava
	var r_conf: Rect2 = geo["confirmar"]
	if alvos is Dictionary and not confirmado:
		alvos["skin_ok"] = r_conf
	var hover_conf := r_conf.has_point(mouse) and not confirmado
	var escala_conf := 1.025 if hover_conf else 1.0
	if hover_conf and pressionado:
		escala_conf = 0.975
	var tam_conf := r_conf.size * escala_conf
	var r_conf_desenho := Rect2(r_conf.get_center() - tam_conf * 0.5, tam_conf)
	CONFIRMAR.desenhar(canvas, r_conf_desenho, k,
		str(ctx.get("rotulo_aguardando", "AGUARDANDO")) if confirmado
			else str(ctx.get("rotulo_confirmar", "CONFIRMAR")),
		hover_conf, hover_conf and pressionado, confirmado, t)

	if not tooltip.is_empty():
		_desenhar_tooltip(ctx, tooltip["op"], tooltip["r"])


static func _desenhar_titulo(ctx: Dictionary, entrada: float) -> void:
	var titulo := str(ctx.get("titulo", ""))
	if titulo == "":
		return
	var canvas = ctx.get("canvas")
	var k := float(ctx.get("k", 1.0))
	var pos: Vector2 = ctx.get("titulo_pos", TEMA.TITULO_POS + Vector2(0.0, 42.0))
	var tam := float(ctx.get("titulo_tam", TEMA.TITULO_TAM))
	var alfa := ANIM.suave(entrada)
	var deslize := (1.0 - ANIM.saida(entrada)) * -18.0
	# sombra elíptica atrás do título, para ler sobre splash clara sem caixa chapada
	var centro_veu := _ponto(ctx, pos + Vector2(230.0, -tam * 0.30))
	canvas.draw_set_transform(centro_veu, 0.0, Vector2(1.0, 0.26))
	for i in 5:
		canvas.draw_circle(Vector2.ZERO, (430.0 - float(i) * 62.0) * k,
			Color(TEMA.ABISSAL, alfa * 0.085))
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	TEMA.desenhar_losango(canvas, _ponto(ctx, pos + Vector2(10.0 + deslize, -tam * 0.36)),
		11.0 * k, Color(TEMA.OURO, alfa), Color(TEMA.OURO_REFLEXO, alfa),
		maxf(1.0, 1.5 * k))
	var f := TEMA.titulo()
	var texto_x := pos.x + 32.0 + deslize
	var larg := TEMA.largura_texto(f, titulo, tam * k, 1.0 * k)
	TEMA.texto_centro(canvas, f, titulo,
		_ponto(ctx, Vector2(texto_x, pos.y - tam * 0.36)) + Vector2(larg * 0.5, 0.0),
		tam * k, Color(TEMA.TEXTO, alfa), -1.0, 1.0 * k)
	# fio dourado embaixo do título, com losanguinho na ponta
	var y_fio := _ponto(ctx, Vector2(texto_x, pos.y + 14.0)).y
	var x0 := _ponto(ctx, Vector2(texto_x, pos.y)).x
	canvas.draw_line(Vector2(x0, y_fio), Vector2(x0 + larg * 0.72, y_fio),
		Color(TEMA.OURO, 0.75 * alfa), maxf(1.0, 2.0 * k), true)
	TEMA.desenhar_losango(canvas, Vector2(x0 + larg * 0.72 + 12.0 * k, y_fio),
		5.0 * k, Color(TEMA.OURO_CLARO, alfa))
	var subtitulo := str(ctx.get("subtitulo", ""))
	if subtitulo != "":
		var pos_sub: Vector2 = ctx.get("subtitulo_pos", pos + Vector2(32.0, 36.0))
		var tam_sub := float(ctx.get("subtitulo_tam", TEMA.SUBTITULO_TAM))
		var f_sub := TEMA.corpo()
		var larg_sub := TEMA.largura_texto(f_sub, subtitulo, tam_sub * k)
		TEMA.texto_centro(canvas, f_sub, subtitulo,
			_ponto(ctx, pos_sub) + Vector2(larg_sub * 0.5, 0.0),
			tam_sub * k, Color(TEMA.TEXTO_SUAVE, alfa))


static func _desenhar_nomes(ctx: Dictionary, entrada: float) -> void:
	var canvas = ctx.get("canvas")
	var k := float(ctx.get("k", 1.0))
	var op := _op_atual(ctx)
	var centro_x := _centro_x(ctx)
	var p_troca := ANIM.progresso(_troca_em, TEMA.TRANSICAO_SPLASH_S)
	var alfa := ANIM.suave(entrada) * (0.35 + 0.65 * ANIM.suave(p_troca))
	var subida := (1.0 - ANIM.saida(p_troca)) * 12.0 + (1.0 - ANIM.saida(entrada)) * 18.0
	# sombra elíptica suave atrás dos nomes, leitura sobre qualquer splash
	var centro_sombra := _ponto(ctx, Vector2(centro_x, TEMA.NOME_SKIN_Y - 42.0 + subida))
	canvas.draw_set_transform(centro_sombra, 0.0, Vector2(1.0, 0.30))
	for i in 5:
		canvas.draw_circle(Vector2.ZERO, (360.0 - float(i) * 52.0) * k,
			Color(TEMA.ABISSAL, alfa * 0.11))
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# herói pequeno em cima, com fios e losangos dos lados
	var heroi := str(ctx.get("heroi_nome", "")).to_upper()
	var f_heroi := TEMA.media()
	var tam_heroi := 25.0 * k
	var larg_heroi := TEMA.largura_texto(f_heroi, heroi, tam_heroi, 5.0 * k)
	var centro_heroi := _ponto(ctx, Vector2(centro_x, TEMA.NOME_HEROI_Y - 9.0 + subida))
	for lado_v in [-1.0, 1.0]:
		var lado := float(lado_v)
		var x_ini := centro_heroi.x + lado * (larg_heroi * 0.5 + 26.0 * k)
		var x_fim := centro_heroi.x + lado * (larg_heroi * 0.5 + 118.0 * k)
		canvas.draw_line(Vector2(x_ini, centro_heroi.y), Vector2(x_fim, centro_heroi.y),
			Color(TEMA.OURO, 0.65 * alfa), maxf(1.0, 1.5 * k), true)
		TEMA.desenhar_losango(canvas, Vector2(x_fim + lado * 12.0 * k, centro_heroi.y),
			5.0 * k, Color(TEMA.OURO_CLARO, alfa))
	TEMA.texto_centro(canvas, f_heroi, heroi, centro_heroi, tam_heroi,
		Color(TEMA.OURO_CLARO, alfa), -1.0, 5.0 * k)
	# nome da skin grande, brilho da cor de destaque atrás
	var nome := nome_curto(str(ctx.get("heroi_nome", "")), str(op.get("nome", ""))).to_upper()
	var enq: Dictionary = op.get("enq", {})
	var destaque: Color = enq.get("destaque", TEMA.OURO)
	var centro_skin := _ponto(ctx, Vector2(centro_x, TEMA.NOME_SKIN_Y - 21.0 + subida))
	for desloc in [Vector2(-2.0, 0.0), Vector2(2.0, 0.0), Vector2(0.0, -2.0), Vector2(0.0, 2.0)]:
		TEMA.texto_centro(canvas, TEMA.titulo(), nome, centro_skin + desloc * k,
			60.0 * k, Color(destaque, 0.22 * alfa), TEMA.NOME_SKIN_LARGURA * k, 1.0 * k, false)
	TEMA.texto_centro(canvas, TEMA.titulo(), nome, centro_skin, 60.0 * k,
		Color(TEMA.TEXTO, alfa), TEMA.NOME_SKIN_LARGURA * k, 1.0 * k)


static func _desenhar_tooltip(ctx: Dictionary, op: Dictionary, r_cartao: Rect2) -> void:
	var canvas = ctx.get("canvas")
	var k := float(ctx.get("k", 1.0))
	var texto := "Bloqueada · " + str(op.get("como", "Desbloqueie na Coleção"))
	var f := TEMA.corpo()
	var tam := 17.0 * k
	var larg := TEMA.largura_texto(f, texto, tam) + 36.0 * k
	var r := Rect2(Vector2(r_cartao.get_center().x - larg * 0.5,
		r_cartao.position.y - 52.0 * k), Vector2(larg, 40.0 * k))
	canvas.draw_colored_polygon(TEMA.chanfro(
		Rect2(r.position + Vector2(0.0, 4.0 * k), r.size), 8.0 * k),
		Color(0.0, 0.0, 0.0, 0.5))
	canvas.draw_colored_polygon(TEMA.chanfro(r, 8.0 * k), Color(TEMA.PAINEL, 0.96))
	var borda := TEMA.chanfro(r, 8.0 * k)
	canvas.draw_polyline(borda + PackedVector2Array([borda[0]]),
		Color(TEMA.OURO_ESCURO, 0.9), maxf(1.0, 1.5 * k), true)
	TEMA.texto_centro(canvas, f, texto, r.get_center(), tam, TEMA.TEXTO_SUAVE)


# ------------------------------------------------------------------- entrada
## Clique na fase. Devolve a ação para a tela executar na finalização dela:
## {acao: "escolher", indice}, {acao: "confirmar"}, {acao: "rolar", d},
## {acao: "bloqueada", indice} ou {} quando o clique é da HUD ao redor.
static func clicar(ctx: Dictionary, mp: Vector2) -> Dictionary:
	var ops: Array = ctx.get("ops", [])
	var total := ops.size()
	var vis := CARROSSEL.visiveis(_largura_carrossel(ctx), total)
	var geo := geometria(ctx)
	if total > vis:
		if (geo["seta_esq"] as Rect2).has_point(mp):
			_rolar(-1, total, vis)
			return {"acao": "rolar", "d": -1}
		if (geo["seta_dir"] as Rect2).has_point(mp):
			_rolar(1, total, vis)
			return {"acao": "rolar", "d": 1}
	for i in total:
		var r: Rect2 = geo["cartoes"][i]
		var area: Rect2 = geo["area_carrossel"]
		if r.get_center().x < area.position.x or r.get_center().x > area.end.x:
			continue
		if r.has_point(mp):
			if bool(ops[i].get("bloqueada", false)):
				return {"acao": "bloqueada", "indice": i}
			return {"acao": "escolher", "indice": i}
	if (geo["confirmar"] as Rect2).has_point(mp) and not _trava \
			and not bool(ctx.get("confirmado", false)):
		return {"acao": "confirmar"}
	return {}


## Tecla na fase: setas trocam para a próxima skin que o jogador tem,
## Enter, Espaço e Esc confirmam, número escolhe o cartão da posição.
static func tecla(ctx: Dictionary, code: int) -> Dictionary:
	var ops: Array = ctx.get("ops", [])
	var total := ops.size()
	if total == 0:
		return {}
	var vis := CARROSSEL.visiveis(_largura_carrossel(ctx), total)
	match code:
		KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D:
			var d := -1 if code in [KEY_LEFT, KEY_A] else 1
			var i := 0
			for n in total:
				if str(ops[n].get("id", "")) == str(ctx.get("atual", "")):
					i = n
			for passo_i in total:
				i = posmod(i + d, total)
				if not bool(ops[i].get("bloqueada", false)):
					_mostrar(i, total, vis)
					return {"acao": "escolher", "indice": i}
			return {}
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE:
			return {"acao": "confirmar"} if not _trava else {}
		_:
			var i := code - KEY_1
			if i >= 0 and i < total:
				_mostrar(i, total, vis)
				if bool(ops[i].get("bloqueada", false)):
					return {"acao": "bloqueada", "indice": i}
				return {"acao": "escolher", "indice": i}
	return {}


## Roda do mouse sobre o carrossel rola a janela, nunca reinicia a contagem.
static func roda(ctx: Dictionary, d: int, mp: Vector2) -> bool:
	var ops: Array = ctx.get("ops", [])
	var total := ops.size()
	var vis := CARROSSEL.visiveis(_largura_carrossel(ctx), total)
	if total <= vis:
		return false
	if not (geometria(ctx)["area_carrossel"] as Rect2).has_point(mp):
		return false
	_rolar(d, total, vis)
	return true
