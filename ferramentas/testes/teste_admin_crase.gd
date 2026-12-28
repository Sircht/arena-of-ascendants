extends RefCounted
# Console ADM: simula os InputEventKey que cada layout entrega para a tecla
# crase. No ABNT2 ela e a dead key a direita do P (fisico BRACKETLEFT): sem
# Shift o acento agudo (180), com Shift a crase (96), e como dead key o
# Windows pode mandar unicode 0/keycode 0. Nao pode roubar o colchete US,
# nem reativar F1, nem disparar em eco/soltura.
const ADMINC := preload("res://nucleo/admin_console.gd")

static func _ev(kc: int, fis: int, rot: int, uni: int, shift := false) -> InputEventKey:
	var k := InputEventKey.new()
	k.pressed = true
	k.keycode = kc as Key
	k.physical_keycode = fis as Key
	k.key_label = rot as Key
	k.unicode = uni
	k.shift_pressed = shift
	return k

static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("AdminCrase: " + s)
	var casos_ok := [
		["US crase", _ev(KEY_QUOTELEFT, KEY_QUOTELEFT, KEY_QUOTELEFT, 96)],
		["US til com shift", _ev(KEY_QUOTELEFT, KEY_QUOTELEFT, KEY_QUOTELEFT, 126, true)],
		["ABNT2 agudo", _ev(180, KEY_BRACKETLEFT, 180, 180)],
		["ABNT2 crase shift", _ev(96, KEY_BRACKETLEFT, 180, 96, true)],
		["ABNT2 dead unicode 0", _ev(0, KEY_BRACKETLEFT, 180, 0)],
		["ABNT2 dead shift unicode 0", _ev(0, KEY_BRACKETLEFT, 96, 0, true)],
		["ABNT2 so fisico", _ev(KEY_NONE, KEY_BRACKETLEFT, KEY_NONE, 0)],
		["so unicode 96", _ev(KEY_NONE, KEY_NONE, KEY_NONE, 96)],
		["so rotulo 180", _ev(KEY_NONE, KEY_NONE, 180, 0)],
	]
	for c in casos_ok:
		if not ADMINC.eh_tecla_crase(c[1]):
			falha.call("nao reconheceu " + String(c[0]))
	var casos_nao := [
		["colchete US", _ev(KEY_BRACKETLEFT, KEY_BRACKETLEFT, KEY_BRACKETLEFT, 91)],
		["chave US shift", _ev(KEY_BRACKETLEFT, KEY_BRACKETLEFT, KEY_BRACKETLEFT, 123, true)],
		["colchete ABNT2", _ev(91, KEY_BRACKETRIGHT, 91, 91)],
		["F1", _ev(KEY_F1, KEY_F1, KEY_F1, 0)],
		["letra P", _ev(KEY_P, KEY_P, KEY_P, 112)],
	]
	for c in casos_nao:
		if ADMINC.eh_tecla_crase(c[1]):
			falha.call("reconheceu indevidamente " + String(c[0]))
	var eco := _ev(180, KEY_BRACKETLEFT, 180, 180)
	eco.echo = true
	if ADMINC.eh_tecla_crase(eco):
		falha.call("eco da tecla disparou")
	var solta := _ev(180, KEY_BRACKETLEFT, 180, 180)
	solta.pressed = false
	if ADMINC.eh_tecla_crase(solta):
		falha.call("soltura da tecla disparou")
	if not ADMINC.hint_rect().has_point(Vector2(900.0, 587.0)):
		falha.call("hint clicavel nao cobre o texto do canto")
	if ADMINC.hint_rect().has_point(Vector2(480.0, 300.0)):
		falha.call("hint clicavel cobre o meio da tela")
	var main_src := FileAccess.get_file_as_string("res://main.gd")
	if not main_src.contains("ADMINC.eh_tecla_crase(event)"):
		falha.call("main nao usa o detector de crase")
	if not main_src.contains("admin_clique_hint(event)"):
		falha.call("main nao liga o clique no hint")
	_abrir(sim, falha)
	print("   admin crase: ABNT2/US/dead key reconhecidos, colchete e F1 fora, %d problema(s)" % problemas.size())
	return problemas

# Abre de verdade: no hub e na partida com a conta online; so neste PC mostra a aba Admin com o motivo.
static func _abrir(sim, falha: Callable) -> void:
	var antes := {}
	for k in ["state", "acc_name", "is_adm", "pause_open", "pause_page", "settings", "admin_console_aberto", "admin_linhas", "admin_cargo_servidor", "supabase"]:
		antes[k] = sim.get(k)
	var cfg = sim.UIPA.CFG
	var aba: String = cfg.aba
	var cliente := preload("res://nucleo/supabase_cliente.gd")
	var sessao: Dictionary = cliente.sessao
	if sim.supabase == null:
		sim.supabase = cliente.new()
	var crase := _ev(KEY_QUOTELEFT, KEY_QUOTELEFT, KEY_QUOTELEFT, 96)
	sim.acc_name = "Saint"
	sim.is_adm = true
	sim.admin_cargo_servidor = ""
	sim.settings = {"modo_admin": true}
	sim.pause_open = false
	for tela in ["hub", "play"]:
		sim.state = tela
		cliente.sessao = {"access_token": "x", "user_id": "x", "email": ""}
		sim.admin_console_aberto = false
		sim.admin_tecla(crase)
		if not sim.admin_console_aberto:
			falha.call("a crase nao abriu o console em " + tela)
		var caixa: Rect2 = sim.UIADMIN.caixa_rect(sim)
		if caixa.size.x < 600.0 or caixa.size.y < 300.0 or not caixa.encloses(sim.UIADMIN.fechar_rect(sim)):
			falha.call("console sem lugar na tela em " + tela)
		var x := InputEventMouseButton.new()
		x.button_index = MOUSE_BUTTON_LEFT
		x.pressed = true
		x.position = sim.get_canvas_transform() * sim.UIADMIN.fechar_rect(sim).get_center()
		if not sim.admin_clique_hint(x) or sim.admin_console_aberto:
			falha.call("o X nao fechou o console em " + tela)
		cliente.sessao = {}
		sim.admin_console_aberto = false
		sim.admin_tecla(crase)
		if not sim.admin_console_aberto:
			falha.call("Saint offline nao abriu painel local em " + tela)
		sim.admin_console_aberto = false
		sim.pause_open = false
	sim.acc_name = "Jogador"
	sim.is_adm = false
	sim.admin_tecla(crase)
	if sim.admin_console_aberto or sim.pause_open:
		falha.call("jogador comum abriu algo com a crase")
	cliente.sessao = sessao
	cfg.aba = aba
	for k in antes:
		sim.set(k, antes[k])
