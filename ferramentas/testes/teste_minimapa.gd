extends RefCounted
# MINIMAPA (interface/minimapa.gd): fica dentro da tela, norte para cima, e nunca entrega inimigo
# que o time não está vendo. A figura (minimapa.png) existe e o mapa a devolve para a interface.
# Devolve a lista de problemas.

const MINI := preload("res://interface/minimapa.gd")
const MAPA := preload("res://arena3d/mapa_modular.gd")
const PPM := 24.0


static func rodar(sim) -> Array:
	var problemas: Array = []
	var guarda := {}
	for k in ["settings", "pause_open", "pause_page", "slider_ativo", "minimapa_tex", "accounts", "runas", "render3d", "HALF3D", "RAD", "mode", "state", "P", "foe_cls", "my_cls", "match_vs", "los_mapa", "obstacles", "obs_draw", "spawns_mapa", "floor_on"]:
		guarda[k] = sim.get(k)
	var m = MAPA.new()
	if m.minimapa() == null:
		problemas.append("Minimapa: o mapa não tem figura")
	sim.render3d = true
	sim.floor_on = false
	sim.settings = {}
	sim.HALF3D = Vector2(m.larg, m.prof) * 0.5 * PPM
	sim.RAD = sim.HALF3D
	m.free()
	if not Rect2(0, 0, 960, 600).encloses(MINI.QUADRO):
		problemas.append("Minimapa: fora da tela (%s)" % MINI.QUADRO)
	var meio: Vector2 = MINI.ponto(sim, sim.CENTER)
	if meio.distance_to(MINI.QUADRO.get_center()) > 0.5:
		problemas.append("Minimapa: o centro do mapa não cai no centro do quadro")
	var norte: Vector2 = MINI.ponto(sim, sim.CENTER + Vector2(0, -sim.HALF3D.y))
	var leste: Vector2 = MINI.ponto(sim, sim.CENTER + Vector2(sim.HALF3D.x, 0))
	if norte.y >= meio.y or leste.x <= meio.x:
		problemas.append("Minimapa: norte não está para cima ou leste não está à direita")
	if not MINI.QUADRO.grow(0.5).has_point(norte) or not MINI.QUADRO.grow(0.5).has_point(leste):
		problemas.append("Minimapa: a ponta do mapa sai do quadro")
	sim.mode = "duelo"
	sim.match_vs = "bots"
	sim.my_cls = sim.ORDER[0]
	sim.foe_cls = [sim.ORDER[1]]
	sim.begin()
	sim.start_round()
	var rival = sim.P[1]
	sim.los_mapa = func(_t: int, _o) -> bool: return false
	if MINI.visiveis(sim).has(rival):
		problemas.append("Minimapa: mostra inimigo que o time não vê")
	if not MINI.visiveis(sim).has(sim.P[0]):
		problemas.append("Minimapa: não mostra o próprio jogador")
	sim.los_mapa = func(_t: int, _o) -> bool: return true
	rival.x = sim.P[0].x + 60.0
	rival.y = sim.P[0].y
	if not MINI.visiveis(sim).has(rival):
		problemas.append("Minimapa: não mostra inimigo à vista")
	_ajuste(sim, problemas)
	for k in guarda:
		sim.set(k, guarda[k])
	return problemas


static func _mouse(sim, pos: Vector2, tipo: String) -> void:
	var ev: InputEventMouse
	if tipo == "move":
		ev = InputEventMouseMotion.new()
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT
	else:
		ev = InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_WHEEL_UP if tipo == "roda" else MOUSE_BUTTON_LEFT
		ev.pressed = tipo != "solta"
	ev.position = sim.get_canvas_transform() * pos
	sim._input(ev)


# tela de ajuste: arrastar muda o lugar, o canto muda o tamanho, nada sai da tela, fica salvo e restaura
static func _ajuste(sim, problemas: Array) -> void:
	var falha := func(s: String): problemas.append("Minimapa, ajuste: " + s)
	var arq := "user://teste_minimapa_%d.cfg" % OS.get_process_id()
	sim.accounts = sim.ACC.new(arq)
	sim.minimapa_tex = MAPA.new().minimapa()
	sim.UIPA.load_settings(sim)
	if MINI.quadro(sim) != MINI.QUADRO:
		falha.call("o lugar de fábrica mudou: %s" % MINI.quadro(sim))
	sim.pause_open = true
	sim.UIPA.press(sim, "minimapa")
	var pega: Vector2 = MINI.QUADRO.get_center()
	_mouse(sim, pega, "aperta")
	_mouse(sim, pega + Vector2(-500, -300), "move")
	_mouse(sim, pega + Vector2(-500, -300), "solta")
	var q: Rect2 = MINI.quadro(sim)
	if q.position.distance_to(MINI.QUADRO.position + Vector2(-500, -300)) > 1.0 or sim.slider_ativo != "":
		falha.call("arrastar não levou o minimapa junto: %s" % q)
	_mouse(sim, q.position, "aperta")
	_mouse(sim, q.position - Vector2(q.size.x * 0.5, 0), "move")
	_mouse(sim, q.position, "solta")
	if absf(MINI.quadro(sim).size.x / q.size.x - 1.5) > 0.03 or MINI.quadro(sim).end.distance_to(q.end) > 1.0:
		falha.call("puxar o canto devia aumentar 50%% sem sair do lugar: %s" % MINI.quadro(sim))
	for longe in [Vector2(-3000, -3000), Vector2(3000, 3000)]:
		_mouse(sim, MINI.quadro(sim).get_center(), "aperta")
		_mouse(sim, longe, "move")
		_mouse(sim, longe, "solta")
		if not MINI.area().grow(0.5).encloses(MINI.quadro(sim)):
			falha.call("saiu da tela: %s" % MINI.quadro(sim))
	var salvo: Rect2 = MINI.quadro(sim)
	sim.settings = {}
	sim.UIPA.load_settings(sim)
	if MINI.quadro(sim) != salvo:
		falha.call("não voltou igual ao reabrir: %s %s" % [salvo, MINI.quadro(sim)])
	sim.UIPA.press(sim, "mapa_restaurar")
	if MINI.quadro(sim) != MINI.QUADRO:
		falha.call("restaurar não voltou ao de fábrica")
	sim.UIPA.key(sim, KEY_ESCAPE)
	if sim.pause_page != "config" or not sim.pause_open:
		falha.call("ESC devia voltar para as configurações")
	sim.pause_open = false
	# zoom pela rodinha: segue o jogador, sem mostrar fora do mapa, e a câmera não mexe
	var camera: float = sim.view_zoom_target
	for i in range(4):
		_mouse(sim, MINI.QUADRO.get_center(), "roda")
	if float(MINI.ajuste(sim, "mapa_zoom")) != 2.0 or sim.view_zoom_target != camera:
		falha.call("rodinha em cima do minimapa devia mudar só o zoom dele")
	var eu = sim.P[0]
	eu.x = sim.CENTER.x + 40.0
	eu.y = sim.CENTER.y - 30.0
	if MINI.ponto(sim, Vector2(eu.x, eu.y)).distance_to(MINI.QUADRO.get_center()) > 1.0:
		falha.call("com zoom o jogador devia ficar no meio do quadro")
	var canto: Vector2 = sim.CENTER + sim.HALF3D
	eu.x = canto.x
	eu.y = canto.y
	if MINI.ponto(sim, canto).distance_to(MINI.QUADRO.end) > 1.0:
		falha.call("com zoom na beira do mapa o quadro mostrou fora do mapa")
	sim.settings["mapa_on"] = false
	if MINI.aparece(sim):
		falha.call("desligado devia sumir")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(arq))
