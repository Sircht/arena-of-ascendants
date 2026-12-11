extends SceneTree
# Lista os textos que ainda aparecem em português quando o jogo está em inglês.
# Passa pelas telas (login, hub, heróis, cidade, mercado, seleção, partidas com bots e cartas),
# deixa o jogo desenhar e anota o que interface/idioma.gd não conseguiu traduzir.
# Uso: godot --headless --path . -s res://ferramentas/conferir_traducao.gd
# Para traduzir o que aparecer: adicione em data/idioma_en.json ("texto": "text").

const IDIOMA := preload("res://interface/idioma.gd")
const QUADROS := 12   # quadros desenhados em cada tela

var g
var frames := 0
var passos: Array = []
var espera := 0


func _initialize() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	Engine.time_scale = 6.0
	passos = [
		func(): IDIOMA.definir("en"); IDIOMA.anotar_faltando = true; g.state = "login"; g.auth_mode = "login",
		func(): g.auth_mode = "register"; g.login_msg = "Esse nome já está em uso. Escolha outro.",
		func(): g.auth_mode = "reset"; g.login_msg = "",
		func(): g.auth_mode = "login"; g.UIPA.open(g); g.pause_page = "config",
		func(): g.pause_page = "teclas",
		func(): g.UIPA.close(g); g.acc_name = "Teste"; g.go_hub(); g.hub_tab = "jogar",
		func(): g.hub_tab = "perfil",
		func(): g.hub_tab = "herois",
		func(): g.hub_tab = "conquistas",
		func(): g.hub_tab = "jogar"; g.lan_open = true,
		func(): g.lan_open = false; g.hub_tab = "cidade"; g.UIH.UICITY.open(g),
		func(): g.UIH.UICITY.open_panel(g, "amigos"),
		func(): g.UIH.UICITY.open_panel(g, "missoes"),
		func(): g.UIH.UICITY.open_panel(g, "lore"),
		func(): g.UIH.UICITY.open_panel(g, "loja"),
		func(): g.UIH.UICITY.close_panel(g) if g.UIH.UICITY.has_method("close_panel") else null; g.hub_tab = "jogar"; g.state = "menu",
		func(): g.sel_skill = 3,
		func(): partida("1x1"),
		func(): g.UIPA.open(g),
		func(): g.UIPA.close(g); ate_o_fim(),
		func(): g.go_hub(),
		func(): partida("3x3"); ate_o_fim(),
		func(): g.go_hub(),
		func(): partida("ffa"); ate_o_fim(),
		func(): g.go_hub(); g.hub_tab = "perfil",
		func(): partida("treino"),
		func(): pass,
	]


var fim := false

# espera a partida acabar (tela de resultado) antes do próximo passo
func ate_o_fim() -> void:
	fim = true


func partida(modo: String) -> void:
	g.auto_play = true
	g.mode = modo
	g.ffa_n = 6
	g.foe_cls = []
	if modo == "treino":
		g.start_training()
	else:
		g.begin()


func _process(_dt: float) -> bool:
	frames += 1
	if frames < 6:
		return false
	if g.card_open and frames % 30 == 0:
		g.choose_card(0)
	espera -= 1
	if fim:
		if g.state != "over" and frames < 200000:
			return false
		fim = false
		espera = 30
		return false
	if espera > 0:
		return false
	if passos.is_empty():
		var lista: Array = IDIOMA.faltando.keys().filter(func(s): return _parece_texto(s) and not s.begins_with("DPS "))
		lista.sort()
		print("\n==== %d texto(s) sem tradução ====" % lista.size())
		for s in lista:
			print(JSON.stringify(s))
		if OS.get_cmdline_user_args().has("todos"):
			print("\n==== textos vistos ====")
			for s in IDIOMA._cache.keys():
				print(JSON.stringify(s), " -> ", JSON.stringify(IDIOMA._cache[s]))
		return true
	var p: Callable = passos.pop_front()
	p.call()
	espera = QUADROS
	return false


# ignora números, teclas e nomes curtos sem letras minúsculas acentuadas típicas
func _parece_texto(s: String) -> bool:
	var letras := 0
	for ch in s:
		if (ch >= "a" and ch <= "z") or (ch >= "A" and ch <= "Z") or ch in "áàâãéêíóôõúçÁÀÂÃÉÊÍÓÔÕÚÇ":
			letras += 1
	return letras >= 3
