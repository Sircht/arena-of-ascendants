extends SceneTree
# Processo real do jogo iniciado pelo teste do launcher (perfil descartável).
# O marcador só aparece depois do hub desenhado e dos dois ESC, sem erros.
var falhas: Array[String] = []
var jogo
var desenhos := 0


class Erros extends Logger:
	var falhas: Array[String]
	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _backtrace: Array) -> void:
		if error_type != 1:
			falhas.append("%s:%d: %s %s" % [file, line, code, rationale])


func _initialize() -> void:
	call_deferred("rodar")


func checar(ok: bool, mensagem: String) -> void:
	if not ok:
		falhas.append(mensagem)


func esc() -> void:
	var e := InputEventKey.new()
	e.pressed = true
	e.keycode = KEY_ESCAPE
	root.push_input(e)


func desenhar() -> void:
	var antes := desenhos
	jogo.queue_redraw()
	await process_frame
	await process_frame
	checar(desenhos > antes, "hub não foi desenhado")


func rodar() -> void:
	var args := OS.get_cmdline_user_args()
	# Nunca usar nem substituir as contas reais ao rodar este teste.
	if args.size() != 1 or FileAccess.file_exists("user://accounts.cfg"):
		push_error("Execute com o perfil descartável e marcador do teste do launcher")
		quit(1)
		return
	var marcador := args[0]
	var a = load("res://nucleo/accounts.gd").new()
	checar(a.register_email("regressao@example.invalid", "Regressao", "teste1234", "teste1234") == "", "não criou conta de teste")
	a.remember("Regressao")
	a.set_auto_login(true)
	a.cf.set_value("meta", "config", {"compartilhar": false})
	a.cf.save(a.path)
	var erros := Erros.new()
	erros.falhas = falhas
	OS.add_logger(erros)
	jogo = load("res://main.gd").new()
	root.add_child(jogo)
	# Contagem determinística; eventos e desenho passam pelo motor de verdade.
	jogo.set_process(false)
	jogo.tela_login.set_process(false)
	jogo.tela_login.online_permitido = false # conta local do teste, sem rede
	jogo.supabase.sessao = {"access_token": "teste", "refresh_token": "teste", "user_id": "teste"}
	jogo.supabase.perfil = {"nome": "Regressao"}
	jogo.supabase.modo = "online"
	jogo.draw.connect(func(): desenhos += 1)
	checar(jogo.state == "login" and jogo.tela_login.auto_t > 0.0, "startup não iniciou auto-login")
	checar(jogo.tela_login.campo("email") == "regressao@example.invalid", "conta lembrada não veio preenchida")
	print("[fluxo] JOGAR -> login automático, conta lembrada: ", jogo.tela_login.campo("email") != "")
	esc()
	checar(jogo.state == "login" and not jogo.pause_open and jogo.tela_login.auto_t == 0.0, "ESC durante auto-login abriu pausa ou não cancelou")
	jogo.tela_login._process(2.0)
	checar(jogo.state == "login" and jogo.acc_name == "", "auto-login continuou após cancelar")
	print("[fluxo] ESC durante contagem -> login, sem pausa: ", not jogo.pause_open)
	# Nova inicialização da cena real, mesmo token persistido, sem ESC.
	# Em produção isto é um processo novo. O teste roda no mesmo processo,
	# então reinicia só o estado de abertura da sessão modular.
	jogo.queue_free()
	await process_frame
	load("res://nucleo/sessao_login.gd").reiniciar_abertura()
	jogo = load("res://main.gd").new()
	root.add_child(jogo)
	jogo.set_process(false)
	jogo.tela_login.set_process(false)
	jogo.tela_login.online_permitido = false # conta local do teste, sem rede
	jogo.supabase.sessao = {"access_token": "teste", "refresh_token": "teste", "user_id": "teste"}
	jogo.supabase.perfil = {"nome": "Regressao"}
	jogo.supabase.modo = "online"
	jogo.draw.connect(func(): desenhos += 1)
	checar(jogo.tela_login.auto_t > 0.0, "nova inicialização perdeu auto-login")
	jogo.tela_login._process(2.0)
	checar(jogo.state == "hub" and jogo.acc_name == "Regressao" and not jogo.login_layer.visible, "auto-login não chegou ao hub")
	checar(jogo.P.is_empty(), "teste deve desenhar o hub sem jogadores de combate")
	await desenhar()
	print("[fluxo] auto-login -> ", jogo.state, ", login visível: ", jogo.login_layer.visible)
	esc()
	checar(jogo.state == "hub" and jogo.pause_open, "ESC no hub não abriu pausa")
	await desenhar()
	esc()
	checar(jogo.state == "hub" and not jogo.pause_open and jogo.acc_name == "Regressao", "segundo ESC não retornou ao hub")
	await desenhar()
	print("[fluxo] ESC no hub -> pausa -> hub, desenhos: ", desenhos)
	if not falhas.is_empty():
		for f in falhas:
			print("[fluxo] FALHA: ", f)
		quit(1)
		return
	# O launcher verifica seu estado JOGANDO enquanto o filho segue vivo.
	var arq := FileAccess.open(marcador, FileAccess.WRITE)
	if arq == null:
		quit(1)
		return
	arq.store_string("HUB OK")
	arq.close()
	var limite := Time.get_ticks_msec() + 30000
	while not FileAccess.file_exists(marcador + ".sair") and Time.get_ticks_msec() < limite:
		await create_timer(0.05).timeout
	var autorizado := FileAccess.file_exists(marcador + ".sair")
	OS.remove_logger(erros)
	jogo.queue_free()
	await process_frame
	quit(0 if autorizado else 1)
