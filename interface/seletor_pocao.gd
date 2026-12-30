extends RefCounted
# SELETOR DE POÇÃO: frasco equipado e janela de escolha da escolha de herói.
# A mesma peça serve a tela contra bots (interface/ui_select.gd) e a da sala (interface/tela_selecao.gd).
#
# SÓ MOSTRA E GUARDA A ESCOLHA. O que cada poção faz fica em main.gd (use_pocao); os números escritos na
# placa vêm de data/balance.json, bloco "pocao". Lugar e tamanho: data/selecao_layout.json, blocos
# "selecao_solo" -> "pocao" e "pocao_sala". Arte: assets/ui/icones/pocao_*.png (ferramentas/arte_pocoes/).

const UI := preload("res://interface/ui.gd")
const VAL := preload("res://rede/validacao.gd")
const TIPOS := VAL.POCOES
const NOMES := {"cura": "CURA", "escudo": "ESCUDO"}
const COR := {"cura": Color(0.96, 0.31, 0.30), "escudo": Color(0.32, 0.68, 1.0)}
const OURO := Color(0.98, 0.8, 0.4)
const CLARO := Color(0.98, 0.95, 0.88)
const LARGURA_BASE := 132.0   # a placa foi desenhada com esta largura; as outras escalam por ela

static var _trocou_ms := -9999   # quando a escolha mudou: o frasco dá um pulinho


# ---------------------------------------------------------------- escolha
static func escolher(g, tipo: String) -> void:
	if not VAL.escolha_valida("pocao", tipo, []) or g.my_pocao == tipo:
		return
	g.my_pocao = tipo
	_trocou_ms = Time.get_ticks_msec()
	g.sfx.play("click", -2.0, 1.0 if tipo == "cura" else 1.12)
	# lembrar para a próxima partida
	if g.get("settings") is Dictionary:
		g.settings["pocao_escolhida"] = tipo
		load("res://interface/ui_pause.gd").save_settings(g)
	# em sala, quem guarda a escolha de cada um é o anfitrião
	if g.get("net") != null:
		g.net.set_me("pocao", tipo)


static func trocar(g) -> void:
	escolher(g, TIPOS[(TIPOS.find(g.my_pocao) + 1) % TIPOS.size()])


## A última escolha guardada nas configurações; arquivo estragado ou antigo vira cura.
static func guardada(settings: Dictionary) -> String:
	var v = settings.get("pocao_escolhida", "cura")
	return v if VAL.escolha_valida("pocao", v, []) else "cura"


# ---------------------------------------------------------------- textos
static func efeito(g, tipo: String) -> String:
	var pc: Dictionary = g.BAL.get("pocao", {})
	if tipo == "escudo":
		return UI.IDIOMA.t("%d%% da vida por %d s" % [roundi(float(pc.get("escudo_pct", 0.30)) * 100.0), roundi(float(pc.get("escudo_duracao", 3.0)))])
	return UI.IDIOMA.t("%d%% da vida na hora" % roundi(float(pc.get("cura_pct", 0.20)) * 100.0))


static func dica(g) -> String:
	return UI.IDIOMA.t("POÇÃO DA PARTIDA  ·  recarga %d s" % roundi(float(g.BAL.get("pocao", {}).get("recarga", 40.0))))


# ---------------------------------------------------------------- desenho
## tela = quem desenha (o jogo ou a tela da sala); r = placa em pixels de quem desenha.
static func desenhar_placa(tela, g, tipo: String, r: Rect2, em_cima: bool, fonte_titulo: Font, fonte_texto: Font) -> void:
	var s := r.size.x / LARGURA_BASE
	var sel: bool = g.my_pocao == tipo
	var cor: Color = COR[tipo]
	# placa com cantos cortados; a escolhida acende na cor da poção e ganha halo dourado
	if sel:
		for n in 3:
			tela.draw_colored_polygon(_chanfro(r.grow((5.0 - n * 1.6) * s), 8.0 * s), Color(OURO, 0.06 + n * 0.04))
	var pts := _chanfro(r, 7.0 * s)
	var topo := Color(0.03, 0.07, 0.2, 0.95).lerp(cor, 0.34 if sel else (0.16 if em_cima else 0.05))
	var pe := Color(0.012, 0.03, 0.1, 0.95).lerp(cor, 0.12 if sel else 0.02)
	var cores := PackedColorArray()
	for p in pts:
		cores.append(topo.lerp(pe, clampf((p.y - r.position.y) / r.size.y, 0.0, 1.0)))
	tela.draw_polygon(pts, cores)
	var borda := OURO if sel else (cor.lightened(0.25) if em_cima else Color(0.91, 0.75, 0.42, 0.4))
	tela.draw_polyline(pts + PackedVector2Array([pts[0]]), borda, (2.2 if sel else 1.3) * s, true)
	# frasco: salta um pouco da placa quando escolhido
	var c := r.position + Vector2(28.0 * s, r.size.y * 0.5)
	var lado := minf(r.size.y * (1.06 if sel else 0.86), 58.0 * s)
	if sel:
		var passou := clampf((Time.get_ticks_msec() - _trocou_ms) / 260.0, 0.0, 1.0)
		lado *= 1.0 + 0.2 * sin(passou * PI)
		for n in 4:
			tela.draw_circle(c, (25.0 - n * 5.0) * s, Color(cor, 0.09))
	var arte := UI.arte_pocao(tipo)
	if arte != null:
		tela.draw_texture_rect(arte, Rect2(c - Vector2(lado, lado) * 0.5, Vector2(lado, lado)), false,
			Color.WHITE if sel else (Color(0.92, 0.92, 0.96) if em_cima else Color(0.76, 0.77, 0.84)))
	# nome e efeito, encolhendo se a tradução for mais comprida
	var x := r.position.x + 55.0 * s
	var cabe := r.end.x - x - 5.0 * s
	var meio := r.position.y + r.size.y * 0.5
	_linha(tela, fonte_titulo, UI.IDIOMA.t(NOMES[tipo]), Vector2(x, meio - 3.0 * s), cabe, 17.0 * s, OURO if sel else CLARO)
	_linhas(tela, fonte_texto, efeito(g, tipo), Vector2(x, meio + 9.0 * s), cabe, 9.5 * s,
		CLARO if sel else Color(0.68, 0.77, 0.9))
	if sel:   # visto no canto: a escolha não depende só da cor
		var v := Vector2(r.end.x - 12.0 * s, r.position.y + 11.0 * s)
		tela.draw_polyline(PackedVector2Array([v + Vector2(-4, 0) * s, v + Vector2(-1, 3.5) * s, v + Vector2(5, -4) * s]), OURO, 2.2 * s, true)


static func _linha(tela, f: Font, t: String, p: Vector2, cabe: float, tam: float, cor: Color) -> void:
	var fs := maxi(6, roundi(tam))
	while fs > 6 and f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > cabe:
		fs -= 1
	tela.draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, cor)


static func _linhas(tela, f: Font, t: String, p: Vector2, cabe: float, tam: float, cor: Color) -> void:
	tela.draw_multiline_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, cabe, maxi(6, roundi(tam)), 2, cor)


static func _chanfro(r: Rect2, k: float) -> PackedVector2Array:
	return PackedVector2Array([r.position + Vector2(k, 0), Vector2(r.end.x, r.position.y), Vector2(r.end.x, r.end.y - k),
		Vector2(r.end.x - k, r.end.y), Vector2(r.position.x, r.end.y), Vector2(r.position.x, r.position.y + k)])


# Cada tela mantém a própria janela. O botão ocupa o espaço das duas placas antigas.
var aberto := false


func opcao(area: Rect2, i: int) -> Rect2:
	var s := area.size.x / 272.0
	var linhas := ceili(TIPOS.size() / 2.0)
	var pos := Vector2((i % 2) * 140, -12 - (linhas - floori(i / 2.0)) * 68)
	return Rect2(area.position + pos * s, Vector2(132, 58) * s)


func clicar(g, area: Rect2, mp: Vector2) -> bool:
	if aberto:
		aberto = false
		for i in TIPOS.size():
			if opcao(area, i).has_point(mp):
				escolher(g, TIPOS[i])
				break
		return true  # clique fora fecha sem ativar o herói ou botão atrás
	if not area.has_point(mp):
		return false
	aberto = true
	g.sfx.play("click")
	return true


func tecla_menu(g, code: int) -> bool:
	if code == KEY_F:
		aberto = false
		trocar(g)
		return true
	if not aberto:
		return false
	if code == KEY_ESCAPE:
		aberto = false
	elif code >= KEY_1 and code <= KEY_9 and code - KEY_1 < TIPOS.size():
		escolher(g, TIPOS[code - KEY_1])
		aberto = false
	return true


func desenhar(tela, g, area: Rect2, mp: Vector2, titulo: Font, corpo: Font) -> void:
	var s := area.size.x / 272.0
	var tipo: String = g.my_pocao
	var cor: Color = COR[tipo]
	var meio := Vector2(area.position.x, area.get_center().y)
	var pts := _chanfro(area, 7 * s)
	tela.draw_colored_polygon(pts, Color("#08142c").lerp(cor, 0.22 if aberto or area.has_point(mp) else 0.10))
	tela.draw_polyline(pts + PackedVector2Array([pts[0]]), OURO, 1.4 * s, true)
	var arte := UI.arte_pocao(tipo)
	if arte != null:
		var lado := minf(area.size.y, 54 * s)
		tela.draw_texture_rect(arte, Rect2(meio + Vector2(30 * s, 0) - Vector2.ONE * lado / 2, Vector2.ONE * lado), false)
	_linha(tela, titulo, UI.IDIOMA.t(NOMES[tipo]), meio + Vector2(62, -2) * s, 150*s, 17*s, OURO)
	_linha(tela, corpo, efeito(g, tipo), meio + Vector2(62, 15) * s, 160*s, 12*s, CLARO)
	var ponta := meio + Vector2(250, 0) * s
	var dy := (4 if aberto else -4) * s
	tela.draw_polyline(PackedVector2Array([ponta + Vector2(-7*s,-dy), ponta + Vector2(0,dy), ponta + Vector2(7*s,-dy)]), OURO, 2*s, true)
	_linha(tela, corpo, dica(g), Vector2(area.position.x, area.end.y + 12*s), area.size.x, 10*s, Color("#c1d4ee"))
	if not aberto:
		return
	var painel := opcao(area, 0).merge(opcao(area, 1)).grow(10*s)
	painel.end.y = area.position.y - 12*s
	tela.draw_rect(painel, Color("#040c20"))
	tela.draw_rect(painel, OURO, false, s)
	for i in TIPOS.size():
		var r := opcao(area, i)
		desenhar_placa(tela, g, TIPOS[i], r, r.has_point(mp), titulo, corpo)
