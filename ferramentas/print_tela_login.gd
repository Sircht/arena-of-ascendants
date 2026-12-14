extends SceneTree
# Prints e quadros do GIF da tela de login (interface/tela_login.gd), com um arquivo de contas só do print.
# Uso: godot --path . --resolution 1920x1080 -s res://ferramentas/print_tela_login.gd -- <pasta> [gif]
# Sem "gif": salva login_<largura>x<altura>.png (e as telas Criar conta, Esqueci e Vincular).
# Com "gif": salva quadros numerados (q0000.png...) mostrando digitar, olhinho, checks e entrar.

const ACC := preload("res://nucleo/accounts.gd")
const ARQ := "user://print_login_contas.cfg"

var g
var tela
var out := "user://prints-login"
var n_quadro := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	_rodar(args.size() > 1 and args[1] == "gif")


func _esperar(n: int) -> void:
	for i in range(n):
		await process_frame


func _salvar(nome: String) -> void:
	await _esperar(4)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(nome + ".png"))
	print("print: ", nome)


func _quadro(repetir: int = 1) -> void:
	await _esperar(2)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	for i in repetir:
		img.save_png(out.path_join("q%04d.png" % n_quadro))
		n_quadro += 1


# clique de mouse de verdade (movimento, apertar e soltar) no meio da peça id
func _clique(id: String, segurar: int = 2) -> void:
	# alvos estão em coordenadas da tela do jogo; o evento entra em pixels da janela
	var pos: Vector2 = root.get_final_transform() * tela.alvos[id].get_center()
	var mm := InputEventMouseMotion.new()
	mm.position = pos
	mm.global_position = pos
	root.push_input(mm)
	await _quadro(3)
	for apertar in [true, false]:
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_LEFT
		mb.pressed = apertar
		mb.position = pos
		mb.global_position = pos
		root.push_input(mb)
		if apertar:
			await _quadro(segurar)


# conta de exemplo só do print (as contas de verdade não são tocadas)
func _preparar() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQ))
	var a = ACC.new(ARQ)
	a.register_email("christopher@arena.gg", "Christopher", "senha123", "senha123")
	tela = g.tela_login
	tela.contas = a
	tela.ao_entrar = func(n): g.f_name = n   # o print não abre o lobby
	g.settings["idioma"] = "pt"
	g.UI.IDIOMA.definir("pt")
	g.state = "login"
	g.pause_open = false
	g.sync_text_inputs()
	tela.abrir()
	tela._set_campo("email", "")
	tela.lembrar = false
	tela.automatico = false
	tela._atualizar_dicas()


func _rodar(gif: bool) -> void:
	await _esperar(20)
	_preparar()
	var res := "%dx%d" % [root.size.x, root.size.y]
	if not gif:
		await _salvar("login_" + res)
		tela._set_campo("email", "christopher@arena.gg")
		tela._set_campo("senha", "senha123")
		tela.mostrar_senha = true
		tela.lembrar = true
		tela._atualizar_dicas()
		await _salvar("login_preenchido_" + res)
		tela.mostrar_senha = false
		tela.mudar_modo("criar")
		await _salvar("criar_conta_" + res)
		tela.mudar_modo("esqueci")
		await _salvar("esqueci_senha_" + res)
		tela.pendente = "Christopher"
		tela.mudar_modo("vincular")
		await _salvar("vincular_email_" + res)
		g.settings["idioma"] = "en"
		g.UI.IDIOMA.definir("en")
		tela.mudar_modo("login")
		await _salvar("login_en_" + res)
		quit(0)
		return
	# GIF: digitar e-mail e senha, olhinho, checks, passar o mouse e entrar
	await _quadro(8)
	tela._le("email").grab_focus()
	var email := "christopher@arena.gg"
	for i in range(1, email.length() + 1):
		tela._set_campo("email", email.substr(0, i))
		await _quadro()
	tela._le("senha").grab_focus()
	for i in range(1, 9):
		tela._set_campo("senha", "senha123".substr(0, i))
		await _quadro()
	await _quadro(4)
	await _clique("olho")
	await _quadro(10)
	await _clique("olho")
	await _quadro(5)
	await _clique("check_lembrar")
	await _quadro(5)
	await _clique("check_automatico")
	await _quadro(5)
	await _clique("entrar", 3)
	# o clique em ENTRAR NA ARENA chamou o login de verdade (ao_entrar); agora abre o lobby
	if g.f_name != "Christopher":
		push_error("print: o clique em ENTRAR NA ARENA não entrou")
	g.entrar_conta("Christopher")
	for i in range(6):
		await _esperar(6)
		await _quadro()
	await _quadro(10)
	quit(0)
