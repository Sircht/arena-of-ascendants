extends RefCounted
# Menu principal antigo (seleção rápida de herói). A tela de login agora é interface/tela_login.gd;
# o login antigo foi arquivado em _arquivo/login-antigo/ (fora do Git).

const UI := preload("res://interface/ui.gd")
const GOLD := Color(0.94, 0.7, 0.29)
const DESC := {
	"war": ["Tanque agressivo e lento", "Super armor, parry e combo", "Quebra-Terra em área"],
	"arc": ["Dano à distância, frágil", "Tiro carregado e armadilha", "Rolamento atirando"],
	"mag": ["Controle de espaço e ritmo", "Frio: 3 acúmulos congelam", "Muralha e Zero Absoluto"],
	"dk": ["Controle e mobilidade sombria", "Corrente puxa o alvo", "Passo Sombrio e Eclipse"],
	"brom": ["Tanque de martelo, muita vida", "Bater e apanhar enche a Fúria", "Fúria no ápice: vira o Colosso"],
	"ves": ["Assassina de adagas, pouca vida", "Pelas costas bate 50% mais", "Marca, some e executa"],
	"aion": ["Controle e duelo, dificuldade alta", "Areia amplia a próxima skill", "Para o tempo e volta no tempo"],
	"atlas": ["Tanque controlador de zona", "Puxa para a órbita e levanta pilares", "Parado vira muralha de placas"],
	"daiken": ["Lutador de mobilidade e ritmo", "Três badaladas e dash com escudo de onda", "Explosão de aura na Grande Badalada"],
	"vorana": ["Atiradora de fogo, luta andando", "Q deixa Brasa, o tiro seguinte explode", "Pião de Fogo: 3 dashes com rajada"],
	"mori": ["Tanque que protege o time", "Lanterna liga o time e divide o dano", "Vigília Eterna: ninguém cai lá dentro"],
	"aurelia": ["Cura o time brigando de perto", "Barreira de luz que vira cura", "Ascensão Seráfica: asas que drenam e curam"],
	"gravion": ["Assassino de lâminas, muito móvel", "Crava lâminas e é puxado até elas", "Chama tudo de volta cortando no caminho"],
	"anthares": ["Aguenta muito e bate pesado de perto", "A lâmina cresce enquanto ele acerta", "Duelo Real: leva um inimigo para outro plano"],
	"solenne": ["Cura o time com tiros de espingarda", "O mesmo tiro fere quem está atrás do aliado", "Nascer do Sol: cone enorme que cura e fere"],
	"sirius": ["Ataca de longe nas duas formas", "Acertar inimigos junta energia para virar Raijin", "Ira de Raijin: um feixe que gira devagar"],
	"tekton": ["Ergue obeliscos e controla o espaço", "O tiro dobra no obelisco e sai mais forte", "Pirâmide Celeste: fecha o inimigo numa prisão"]
}


static func button(g, r: Rect2, label: String, size: int, on: bool = false) -> void:
	UI.ornate_button(g, r, label, size, r.has_point(g.get_global_mouse_position()), true, on)


static func gem(g, c: Vector2, r: float, col: Color) -> void:
	UI.gem(g, c, r, col)


static func menu(g) -> void:
	g.draw_bg(0.5)
	if g.marca_tex != null:
		g.draw_texture(g.marca_tex, Vector2(405, 20))
	else:
		UI.text(g, "ARENA OF ASCENDANTS", Vector2(0, 78), 30, GOLD, HORIZONTAL_ALIGNMENT_CENTER, 960.0, true)
	var who: String = g.acc_name
	if g.acc_title != "":
		who += "  <%s>" % g.acc_title
	UI.text(g, "Jogador: " + who, Vector2(24, 30), 14, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	button(g, g.logout_rect(), "Sair da conta", 12)
	if g.res_text != "":
		UI.text(g, g.res_text, Vector2(0, 108), 18, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 960.0, true)
	for i in range(g.ORDER.size()):
		var c: String = g.ORDER[i]
		var r: Rect2 = g.card_rect(i)
		var sel: bool = c == g.my_cls
		var hov: bool = r.has_point(g.get_global_mouse_position())
		UI.hov(g, r, hov)   # som de hover
		g.draw_rect(r, Color(0.05, 0.06, 0.1, 0.9) if not hov else Color(0.1, 0.12, 0.18, 0.92))
		g.draw_rect(r, GOLD if sel else Color(0.28, 0.3, 0.4), false, 3.0 if sel else 1.0)
		g.draw_spr(c, "idle", r.position.x + r.size.x * 0.5, r.position.y + 215.0, 190.0, false, Color.WHITE if sel else Color(0.65, 0.65, 0.7))
		UI.text(g, g.CLS[c]["name"], Vector2(r.position.x, r.position.y + 240.0), 15, GOLD if sel else Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, true)
		UI.text(g, str(g.CLS[c].get("titulo", "")), Vector2(r.position.x, r.position.y + 258.0), 11, GOLD, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
		for k in range(3):
			UI.text(g, DESC[c][k], Vector2(r.position.x, r.position.y + 275.0 + k * 15.0), 10, Color(0.78, 0.8, 0.9), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	for i in range(3):
		button(g, g.diff_rect(i), "Bot: " + g.DIFF_NAMES[i], 14, i == g.diff)
	button(g, g.play_rect(), "JOGAR", 22, true)
	UI.text(g, "Clique para escolher  |  WASD mover  |  mouse mira  |  M1 básico  |  Q/E/R skills  |  ESPAÇO dash (SHIFT também)  |  ENTER chat  |  ESC menu", Vector2(0, 590), 11, Color(0.75, 0.77, 0.87), HORIZONTAL_ALIGNMENT_CENTER, 960.0)
