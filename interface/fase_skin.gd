extends RefCounted
## Coordenadas locais 960 x 540. O dono da fase fornece o tempo e inicia a partida.
const V := preload("res://interface/skins/visual.gd")
const Lista := preload("res://interface/skins/carrossel.gd")
const DURACAO := preload("res://rede/selecao_skins.gd").DURACAO
var lista := Lista.new()
var nome := ""
var pronto := false
var restante := DURACAO
var anterior: Texture2D
var mistura := 1.0
var pulso := 0.0

func abrir(g, cls: String) -> void:
	lista.abrir(g, cls)
	nome = str(g.BAL.get(cls, {}).get("heroi", cls)).to_upper()
	pronto = false
	restante = DURACAO
	anterior = null
	mistura = 1
	pulso = 0

func escolha() -> String:
	return lista.opcoes[lista.indice].id

func atualizar(g, tempo: float, dt: float) -> void:
	lista.atualizar_artes()
	var antes := ceili(restante)
	restante = clampf(tempo, 0, restante)
	if lista.opcoes[lista.indice].arte != null:
		mistura = minf(1, mistura + dt / 0.24)
	if mistura >= 1:
		anterior = null
	pulso = maxf(0, pulso - dt)
	var n := ceili(restante)
	if not pronto and n != antes and n in [1,2,3]:
		pulso = 0.22
		g.sfx.play("click", -12.0, 1.0 + (3-n)*0.08)

func entrada(g, p: Vector2, tecla := 0, solo := false) -> bool:
	if pronto or restante <= 0:
		return false
	if tecla in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] or (tecla == 0 and V.BOTAO.has_point(p - (Vector2(54,41) if solo else Vector2.ZERO))):
		pronto = true
		g.sfx.play("lockin", -6.0)
		return true
	var antes := lista.indice
	if tecla in [KEY_LEFT, KEY_RIGHT]:
		lista.mover(-1 if tecla == KEY_LEFT else 1)
	elif tecla == 0:
		lista.clicar(p)
	if lista.indice != antes:
		if lista.opcoes[antes].arte != null:
			anterior = lista.opcoes[antes].arte
		mistura = 0
		g.sfx.play("select", -8.0)
	return false

func desenhar(c, area: Rect2, mouse: Vector2, solo := false) -> void:
	var atual: Dictionary = lista.opcoes[lista.indice]
	V.fundo(c, area, atual.arte, anterior, mistura)
	V.texto(c, "ESCOLHA A SKIN", Vector2(102,40), 23, 182)
	c.draw_line(Vector2(24,50), Vector2(180,50), V.OURO, 1.5)
	var centro := Vector2(730,54)
	var cor := V.OURO if restante > 3 else Color("#ff9852") if restante > 1 else Color("#ff6257")
	var raio := 30.0 + sin(PI * pulso / 0.22) * 3
	c.draw_circle(centro, raio, Color(V.NOITE,0.88))
	c.draw_arc(centro, raio, 0, TAU, 96, V.BRONZE, 1,true)
	var fim := -PI/2 + TAU*restante/DURACAO
	c.draw_arc(centro, raio, -PI/2, fim, 96, Color(cor,0.25), 7,true)
	c.draw_arc(centro, raio, -PI/2, fim, 96, cor, 3,true)
	V.texto(c, str(ceili(restante)), centro + Vector2(0,10), 29, 54)
	V.texto(c, nome, Vector2(480,331), 15, 240, V.OURO)
	V.texto(c, str(atual.nome).to_upper(), Vector2(480,369), 32, 460)
	for i in range(lista.inicio, mini(lista.inicio + Lista.VISIVEIS, lista.opcoes.size())):
		var r := lista.cartao(i)
		V.cartao(c, r, lista.opcoes[i], i == lista.indice, r.has_point(mouse) and not pronto)
	if lista.opcoes.size() > Lista.VISIVEIS:
		for d in [-1, 1]:
			var p := lista.seta(d).get_center()
			V.texto(c, "<" if d < 0 else ">", p + Vector2(0,8), 24, 28, V.OURO)
	if solo:
		c.draw_set_transform(Vector2(54,41))
	V.confirmar(c, V.BOTAO.has_point(mouse - (Vector2(54,41) if solo else Vector2.ZERO)), pronto)
	if solo:
		c.draw_set_transform(Vector2.ZERO)
