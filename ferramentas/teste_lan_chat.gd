extends SceneTree
# CHAT DA SALA ENTRE DUAS CÓPIAS DO JOGO, com clique e teclado de verdade (nada é chamado direto).
#
#   XDG_DATA_HOME=/tmp/chatA godot --headless --path . -s res://ferramentas/teste_lan_chat.gd -- --papel anfitriao
#   XDG_DATA_HOME=/tmp/chatB godot --headless --path . -s res://ferramentas/teste_lan_chat.gd -- --papel amigo
#
# Dono: clica no campo e manda duas mensagens seguidas, sem clicar de novo.
# Amigo: entra digitando o IP + Enter, abre o chat com Enter e responde.
# Cada um confere que as três mensagens apareceram na sua tela. Fim: "RESULTADO ok/falhou".

const DO_DONO := ["oi amigo", "bora jogar"]
const DO_AMIGO := "fala dono"
const LIMITE := 30.0

var papel := "anfitriao"
var g
var fase := "inicio"
var t := 0.0
var t_fase := 0.0


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var i := a.find("--papel")
	if i >= 0 and i + 1 < a.size():
		papel = a[i + 1]
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	current_scene = g


func muda(f: String) -> void:
	print("PASSO [%s] %.1fs %s" % [papel, t, f])
	fase = f
	t_fase = 0.0


func tecla(codigo: int, letra := 0) -> void:
	for apertada in [true, false]:
		var e := InputEventKey.new()
		e.keycode = codigo
		e.physical_keycode = codigo
		e.unicode = letra if apertada else 0
		e.pressed = apertada
		root.push_input(e)


func digitar(s: String) -> void:
	for i in s.length():
		tecla(s.to_upper().unicode_at(i), s.unicode_at(i))


func clicar_campo(k: String) -> void:
	var campo: LineEdit = g.UILAN.le(g, k)
	for apertado in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = campo.get_global_transform_with_canvas() * (campo.size * 0.5)
		e.global_position = e.position
		e.pressed = apertado
		root.push_input(e, true)


func chegou(quem: String, texto: String) -> bool:
	return g.net.chat_log.has([quem, texto])


func _process(delta: float) -> bool:
	t += delta
	t_fase += delta
	if t > LIMITE:
		return fim(false)
	var dono := papel == "anfitriao"
	match fase:
		"inicio":
			if t_fase > 1.0:
				g.acc_name = "Dono" if dono else "Amigo"
				g.go_hub()
				g.lan_open = true
				muda("entrar")
		"entrar":
			if t_fase < 1.0:
				return false
			if dono:
				g.UILAN.click(g, g.UILAN.host_btn().get_center())
			elif t_fase < 4.0:
				return false      # dá tempo do dono abrir a sala
			else:
				clicar_campo("lan_ip")
				g.UILAN.le(g, "lan_ip").text = ""
				digitar("127.0.0.1")
				tecla(KEY_ENTER)
			muda("esperar_sala")
		"esperar_sala":
			if g.net.players.size() < 2:
				return false
			if t_fase < 1.0:
				return false
			muda("falar" if dono else "ouvir")
		"falar":
			if t_fase < 2.0:
				return false
			clicar_campo("lan_chat")
			for m in DO_DONO:
				digitar(m)
				tecla(KEY_ENTER)
			muda("conferir")
		"ouvir":
			if not chegou("Dono", DO_DONO[1]):
				return false
			tecla(KEY_ENTER)      # sem clicar: o Enter abre o campo
			digitar(DO_AMIGO)
			tecla(KEY_ENTER)
			muda("conferir")
		"conferir":
			if chegou("Dono", DO_DONO[0]) and chegou("Dono", DO_DONO[1]) and chegou("Amigo", DO_AMIGO):
				muda("despedida")
		"despedida":
			if t_fase > 2.0:
				return fim(true)
	return false


func fim(ok: bool) -> bool:
	print("RESULTADO [%s] %s (parou em %s) %s | campo: '%s'" % [papel, "ok" if ok else "falhou", fase, str(g.net.chat_log), g.UILAN.le(g, "lan_chat").text])
	g.net.leave()
	quit(0 if ok else 1)
	return true
