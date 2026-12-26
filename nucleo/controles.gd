extends RefCounted
# CONTROLES: teclas e controle (gamepad) de todas as ações da partida.
#
# - Os padrões ficam em ACOES (abaixo). O jogador muda em Configurações > Teclas e controle
#   (interface/ui_teclas.gd) e a escolha fica salva neste PC (accounts.cfg, meta/config,
#   campos "teclas" e "controle").
# - Cada ação vira uma ação do InputMap do Godot chamada "aoa_<id>" (ex.: "aoa_q").
#   No jogo use A("q") com Input.is_action_pressed / event.is_action_pressed.
# - Controle: analógico esquerdo anda, analógico direito mira. Nos menus o analógico mexe
#   a setinha do mouse, A clica, B volta e START abre/fecha a pausa (fixos).
# - Layout padrão do controle: dash no R3 (sem tirar o polegar da mira), forma no Y,
#   pings diretos no direcional (cima ajuda, esquerda perigo, direita a caminho,
#   baixo sumiu) e a roda de pings segurando o L3.
#
# Formato de uma tecla: ["k", keycode] (teclado), ["m", botão] (mouse), [] (nenhuma).
# Formato de um botão do controle: ["b", botão], ["a", eixo, sinal] (gatilho/analógico), [].

const PREFIXO := "aoa_"
const ZONA_MORTA := 0.25       # analógico: abaixo disso conta como parado
const GATILHO := 0.5           # quanto o gatilho/analógico precisa andar para contar como apertado
const CURSOR_VEL := 620.0      # setinha nos menus (pixels por segundo com o analógico no fim)
const MIRA_MIN := 70.0         # mira pelo analógico direito: distância do herói (pixels do mundo)
const MIRA_MAX := 260.0
const DEV_FALSO := 77          # "device" das teclas que o controle simula (START vira ESC...)

# [id, nome na tela, tecla padrão, botão padrão do controle]
const ACOES := [
	["cima", "Andar para cima", ["k", KEY_W], ["a", JOY_AXIS_LEFT_Y, -1]],
	["baixo", "Andar para baixo", ["k", KEY_S], ["a", JOY_AXIS_LEFT_Y, 1]],
	["esq", "Andar para a esquerda", ["k", KEY_A], ["a", JOY_AXIS_LEFT_X, -1]],
	["dir", "Andar para a direita", ["k", KEY_D], ["a", JOY_AXIS_LEFT_X, 1]],
	["ataque", "Ataque básico", ["m", MOUSE_BUTTON_LEFT], ["a", JOY_AXIS_TRIGGER_RIGHT, 1]],
	["q", "Habilidade Q", ["k", KEY_Q], ["b", JOY_BUTTON_LEFT_SHOULDER]],
	["e", "Habilidade E", ["k", KEY_E], ["b", JOY_BUTTON_RIGHT_SHOULDER]],
	["r", "Ultimate (R)", ["k", KEY_R], ["a", JOY_AXIS_TRIGGER_LEFT, 1]],
	["dash", "Dash (SHIFT também funciona)", ["k", KEY_SPACE], ["b", JOY_BUTTON_RIGHT_STICK]],
	["pocao", "Poção", ["k", KEY_1], ["b", JOY_BUTTON_X]],   # padrão tecla 1 desde 15/12/2026, era F
	["forma", "Trocar de forma (Aion)", ["k", KEY_C], ["b", JOY_BUTTON_Y]],
	["cancelar", "Cancelar mira", ["m", MOUSE_BUTTON_RIGHT], ["b", JOY_BUTTON_B]],
	["ping", "Ping (segure: roda)", ["k", KEY_G], ["b", JOY_BUTTON_LEFT_STICK]],
	["ping_perigo", "Ping: alerta (teclado) / perigo (controle)", ["k", KEY_V], ["b", JOY_BUTTON_DPAD_LEFT]],
	["ping_caminho", "Ping: a caminho", [], ["b", JOY_BUTTON_DPAD_RIGHT]],
	["ping_sumiu", "Ping: inimigo sumiu", [], ["b", JOY_BUTTON_DPAD_DOWN]],
	["ping_ajuda", "Ping: preciso de ajuda", [], ["b", JOY_BUTTON_DPAD_UP]],
	["placar", "Placar (segurar)", ["k", KEY_TAB], ["b", JOY_BUTTON_BACK]],
]

# teclas que não podem ser usadas (já têm função fixa: pausa, chat, ADM F1/F2, filtro F5-F8...)
const RESERVADAS := [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_F1, KEY_F2, KEY_F3, KEY_F4, KEY_F5, KEY_F6,
	KEY_F7, KEY_F8, KEY_F9, KEY_F10, KEY_F11, KEY_F12, KEY_ALT]
const PAD_RESERVADOS := [JOY_BUTTON_START, JOY_BUTTON_GUIDE]

# controle: estado da mira e do cursor virtual (fica aqui para não espalhar variáveis no main.gd)
static var usando_controle := false   # true depois de mexer no controle; o mouse/teclado volta para false
static var mira_dir := Vector2.RIGHT
static var mira_dist := 160.0


static func A(id: String) -> String:
	return PREFIXO + id


static func padrao(id: String, coluna: String) -> Array:
	for a in ACOES:
		if a[0] == id:
			return (a[2] if coluna == "teclas" else a[3]).duplicate()
	return []


# a tecla (coluna "teclas") ou botão (coluna "controle") escolhido para a ação
static func atual(settings: Dictionary, id: String, coluna: String) -> Array:
	var salvo = settings.get(coluna, {})
	if typeof(salvo) == TYPE_DICTIONARY and salvo.has(id) and typeof(salvo[id]) == TYPE_ARRAY:
		return salvo[id]
	return padrao(id, coluna)


# cria/atualiza as ações do InputMap com o que está nas configurações (chamar ao carregar e ao mudar)
static func aplicar(settings: Dictionary) -> void:
	for a in ACOES:
		var nome := A(a[0])
		if not InputMap.has_action(nome):
			InputMap.add_action(nome, GATILHO)
		InputMap.action_erase_events(nome)
		for coluna in ["teclas", "controle"]:
			var ev := evento(atual(settings, a[0], coluna))
			if ev != null:
				InputMap.action_add_event(nome, ev)
		# dash no ESPAÇO (padrão) mantém o SHIFT como alternativa, se nenhuma outra
		# ação usa o SHIFT. Quem já tinha salvo o dash no SHIFT continua no SHIFT.
		if a[0] == "dash" and atual(settings, "dash", "teclas") == ["k", KEY_SPACE]:
			var shift_livre := true
			for outra in ACOES:
				if outra[0] != "dash" and atual(settings, outra[0], "teclas") == ["k", KEY_SHIFT]:
					shift_livre = false
			if shift_livre:
				InputMap.action_add_event(nome, evento(["k", KEY_SHIFT]))


static func evento(b: Array) -> InputEvent:
	if b.size() < 2:
		return null
	match str(b[0]):
		"k":
			var k := InputEventKey.new()
			k.device = -1   # qualquer teclado
			k.keycode = int(b[1])
			return k
		"m":
			var m := InputEventMouseButton.new()
			m.device = -1
			m.button_index = int(b[1])
			return m
		"b":
			var j := InputEventJoypadButton.new()
			j.device = -1   # qualquer controle
			j.button_index = int(b[1])
			return j
		"a":
			if b.size() < 3:
				return null
			var x := InputEventJoypadMotion.new()
			x.device = -1
			x.axis = int(b[1])
			x.axis_value = 1.0 if float(b[2]) > 0.0 else -1.0
			return x
	return null


# evento apertado na tela de troca -> formato salvo. Devolve [] se não serve para essa coluna.
static func de_evento(ev: InputEvent, coluna: String) -> Array:
	if coluna == "teclas":
		var k := ev as InputEventKey
		if k != null and k.pressed and not k.echo:
			var code := int(k.keycode) if k.keycode != KEY_NONE else int(k.physical_keycode)
			return ["k", code]
		var m := ev as InputEventMouseButton
		if m != null and m.pressed and not m.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]:
			return ["m", int(m.button_index)]
	else:
		var j := ev as InputEventJoypadButton
		if j != null and j.pressed:
			return ["b", int(j.button_index)]
		var x := ev as InputEventJoypadMotion
		if x != null and absf(x.axis_value) > 0.6:
			return ["a", int(x.axis), 1 if x.axis_value > 0.0 else -1]
	return []


static func reservada(b: Array) -> bool:
	if b.size() < 2:
		return false
	if b[0] == "k":
		return int(b[1]) in RESERVADAS
	if b[0] == "b":
		return int(b[1]) in PAD_RESERVADOS
	return false


# troca a ação para a tecla nova; se outra ação já usava essa tecla, ela fica com a antiga (troca)
static func trocar(settings: Dictionary, id: String, coluna: String, b: Array) -> String:
	var antiga := atual(settings, id, coluna)
	var tab: Dictionary = settings.get(coluna, {}) if typeof(settings.get(coluna, {})) == TYPE_DICTIONARY else {}
	var aviso := ""
	for a in ACOES:
		if a[0] != id and atual(settings, a[0], coluna) == b:
			tab[a[0]] = antiga
			aviso = "%s agora usa %s" % [a[1], nome(antiga)]
	tab[id] = b
	settings[coluna] = tab
	aplicar(settings)
	return aviso


# Migração do padrão de 15/12/2026: poção F vira tecla 1.
# Só mexe em quem tinha exatamente o padrão antigo salvo. Tecla escolhida pelo
# jogador fica. Se a tecla 1 já era de outra ação, as duas trocam de tecla,
# ninguém fica sem tecla. O marcador próprio impede migrar de novo depois,
# então quem voltar para F de propósito mantém a escolha, e não bloqueia a
# migração do dash de outra frente.
# Devolve true se mudou algo e precisa salvar.
static func migrar(settings: Dictionary) -> bool:
	if int(settings.get("teclas_versao_pocao", 0)) >= 1 and int(settings.get("controle_versao_layout", 0)) >= 1:
		return false
	var mudou := false
	for troca in ([["pocao", KEY_F, KEY_1]] if int(settings.get("teclas_versao_pocao", 0)) < 1 else []):
		var id: String = troca[0]
		if atual(settings, id, "teclas") != ["k", int(troca[1])]:
			continue
		var tab: Dictionary = settings.get("teclas", {}) if typeof(settings.get("teclas", {})) == TYPE_DICTIONARY else {}
		for a in ACOES:
			if a[0] != id and atual(settings, a[0], "teclas") == ["k", int(troca[2])]:
				tab[a[0]] = ["k", int(troca[1])]
		tab[id] = ["k", int(troca[2])]
		settings["teclas"] = tab
		mudou = true
	settings["teclas_versao_pocao"] = 1
	# Layout ideal do controle (22/12/2026): dash R3, forma Y, pings no direcional
	# e roda de pings no L3. Mesma regra: só quem estava no padrão antigo salvo;
	# a ordem libera o botão de destino antes de cada troca.
	if int(settings.get("controle_versao_layout", 0)) < 1:
		for troca_controle in [["ping_ajuda", JOY_BUTTON_Y], ["ping", JOY_BUTTON_DPAD_UP], ["forma", JOY_BUTTON_LEFT_STICK], ["dash", JOY_BUTTON_A]]:
			var id_controle: String = troca_controle[0]
			if atual(settings, id_controle, "controle") != ["b", int(troca_controle[1])]:
				continue
			var novo := padrao(id_controle, "controle")
			var tab_controle: Dictionary = settings.get("controle", {}) if typeof(settings.get("controle", {})) == TYPE_DICTIONARY else {}
			for a in ACOES:
				if a[0] != id_controle and atual(settings, a[0], "controle") == novo:
					tab_controle[a[0]] = ["b", int(troca_controle[1])]
			tab_controle[id_controle] = novo
			settings["controle"] = tab_controle
			mudou = true
		settings["controle_versao_layout"] = 1
	return mudou


static func restaurar(settings: Dictionary) -> void:
	settings.erase("teclas")
	settings.erase("controle")
	aplicar(settings)


# ---------------------------------------------------------------- nomes na tela
const PAD_NOMES := {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB", JOY_BUTTON_LEFT_STICK: "L3",
	JOY_BUTTON_RIGHT_STICK: "R3", JOY_BUTTON_BACK: "SELECT", JOY_BUTTON_START: "START", JOY_BUTTON_GUIDE: "HOME",
	JOY_BUTTON_DPAD_UP: "D-PAD ↑", JOY_BUTTON_DPAD_DOWN: "D-PAD ↓", JOY_BUTTON_DPAD_LEFT: "D-PAD ←",
	JOY_BUTTON_DPAD_RIGHT: "D-PAD →", JOY_BUTTON_MISC1: "SHARE", JOY_BUTTON_PADDLE1: "P1", JOY_BUTTON_PADDLE2: "P2",
	JOY_BUTTON_PADDLE3: "P3", JOY_BUTTON_PADDLE4: "P4", JOY_BUTTON_TOUCHPAD: "TOUCHPAD"}
const MOUSE_NOMES := {MOUSE_BUTTON_LEFT: "MOUSE ESQ", MOUSE_BUTTON_RIGHT: "MOUSE DIR", MOUSE_BUTTON_MIDDLE: "MOUSE MEIO",
	MOUSE_BUTTON_XBUTTON1: "MOUSE 4", MOUSE_BUTTON_XBUTTON2: "MOUSE 5"}


static func nome(b: Array) -> String:
	if b.size() < 2:
		return "—"
	match str(b[0]):
		"k":
			if int(b[1]) == KEY_SPACE:
				return "ESPAÇO"
			return OS.get_keycode_string(int(b[1])).to_upper()
		"m":
			return MOUSE_NOMES.get(int(b[1]), "MOUSE %d" % int(b[1]))
		"b":
			return PAD_NOMES.get(int(b[1]), "BOTÃO %d" % int(b[1]))
		"a":
			var ax := int(b[1])
			var s := float(b[2]) if b.size() > 2 else 1.0
			match ax:
				JOY_AXIS_TRIGGER_LEFT:
					return "LT"
				JOY_AXIS_TRIGGER_RIGHT:
					return "RT"
				JOY_AXIS_LEFT_X:
					return "ANALÓG. ESQ " + ("→" if s > 0.0 else "←")
				JOY_AXIS_LEFT_Y:
					return "ANALÓG. ESQ " + ("↓" if s > 0.0 else "↑")
				JOY_AXIS_RIGHT_X:
					return "ANALÓG. DIR " + ("→" if s > 0.0 else "←")
				JOY_AXIS_RIGHT_Y:
					return "ANALÓG. DIR " + ("↓" if s > 0.0 else "↑")
			return "EIXO %d" % ax
	return "—"


# nome curto para a barra de habilidades (M1, Q, LB...), segue o que o jogador está usando agora
static func curto(settings: Dictionary, id: String) -> String:
	var b := atual(settings, id, "controle" if usando_controle else "teclas")
	if b.size() >= 2 and b[0] == "m" and int(b[1]) == MOUSE_BUTTON_LEFT:
		return "M1"
	if b.size() >= 2 and b[0] == "m" and int(b[1]) == MOUSE_BUTTON_RIGHT:
		return "M2"
	var n := nome(b)
	return n.replace("D-PAD ", "").replace("ANALÓG. ", "")


# ---------------------------------------------------------------- controle (gamepad)
# só controles de verdade: teclados analógicos (ex.: Keychron HE) também aparecem como "joypad"
# para o sistema, mas não estão no banco de controles conhecidos do Godot
static func controles() -> Array:
	return Input.get_connected_joypads().filter(func(d): return Input.is_joy_known(d))


static func valido(device: int) -> bool:
	return Input.is_joy_known(device)


static func tem_controle() -> bool:
	return not controles().is_empty()


static func analogico(esq: bool) -> Vector2:
	var pads := controles()
	if pads.is_empty():
		return Vector2.ZERO
	var dev: int = pads[0]
	var v := Vector2(Input.get_joy_axis(dev, JOY_AXIS_LEFT_X if esq else JOY_AXIS_RIGHT_X),
		Input.get_joy_axis(dev, JOY_AXIS_LEFT_Y if esq else JOY_AXIS_RIGHT_Y))
	if v.length() < ZONA_MORTA:
		return Vector2.ZERO
	return v.limit_length(1.0)


# chamado todo quadro: mira pelo analógico direito e setinha virtual nos menus
static func atualizar(g, delta: float, em_jogo: bool) -> void:
	if not tem_controle()||!FocoJanela.ativo():
		return
	var dir := analogico(false)
	if em_jogo:
		if dir != Vector2.ZERO:
			usando_controle = true
			mira_dir = dir.normalized()
			mira_dist = lerpf(MIRA_MIN, MIRA_MAX, clampf((dir.length() - ZONA_MORTA) / (1.0 - ZONA_MORTA), 0.0, 1.0))
		elif usando_controle:
			# sem mirar: a mira segue para onde o herói anda
			var mv := analogico(true)
			if mv != Vector2.ZERO:
				mira_dir = mira_dir.slerp(mv.normalized(), minf(1.0, delta * 8.0))
		return
	# menus: qualquer analógico mexe a setinha do mouse
	var v := analogico(true)
	if v == Vector2.ZERO:
		v = dir
	if v == Vector2.ZERO:
		return
	usando_controle = true
	var vp: Viewport = g.get_viewport()
	var p: Vector2 = vp.get_mouse_position() + v * v.length() * CURSOR_VEL * delta
	var tam: Vector2 = vp.get_visible_rect().size
	vp.warp_mouse(p.clamp(Vector2.ZERO, tam - Vector2.ONE))


# ponto do mundo para onde o controle está mirando (a partir do herói)
static func mira_mundo(m) -> Vector2:
	return Vector2(m.x, m.y) + mira_dir * mira_dist


# manda para o jogo um clique de mouse onde a setinha está (botão A nos menus)
static func clicar(g, apertado: bool) -> void:
	var vp: Viewport = g.get_viewport()
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = apertado
	ev.position = vp.get_mouse_position()
	ev.global_position = ev.position
	Input.parse_input_event(ev)


# manda uma tecla para o jogo (START = ESC, A no fim do round = ESPAÇO...)
static func tecla(code: int) -> void:
	for apertado in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.device = DEV_FALSO
		ev.pressed = apertado
		Input.parse_input_event(ev)
