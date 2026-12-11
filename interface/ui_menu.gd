extends RefCounted
# Telas fora da luta: entrar / criar conta e menu principal.

const UI := preload("res://interface/ui.gd")
const GOLD := Color(0.94, 0.7, 0.29)
const DESC := {
	"war": ["Tanque agressivo e lento", "Super armor, parry e combo", "Quebra-Terra em área"],
	"arc": ["Dano à distância, frágil", "Tiro carregado e armadilha", "Rolamento atirando"],
	"mag": ["Controle de espaço e ritmo", "Frio: 3 acúmulos congelam", "Muralha e Zero Absoluto"],
	"dk": ["Controle e mobilidade sombria", "Corrente puxa o alvo", "Passo Sombrio e Eclipse"],
	"brom": ["Tanque de martelo, muita vida", "Bater e apanhar enche a Fúria", "Fúria no ápice: vira o Colosso"],
	"ves": ["Assassina de adagas, pouca vida", "Pelas costas bate 50% mais", "Marca, some e executa"]
}


static func button(g, r: Rect2, label: String, size: int, on: bool = false) -> void:
	UI.ornate_button(g, r, label, size, r.has_point(g.get_global_mouse_position()), true, on)


static func field(g, idx: int, label: String, value: String, masked: bool) -> void:
	var f: Rect2 = g.field_rect(idx)
	var focused: bool = g.focus == idx
	UI.text(g, label, Vector2(f.position.x + 2, f.position.y - 7.0), 10, GOLD if focused else Color(0.7, 0.68, 0.64), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	g.draw_rect(f, Color(0.04, 0.04, 0.06))
	g.draw_rect(Rect2(f.position, Vector2(f.size.x, 2)), Color(0, 0, 0, 0.5))
	g.draw_rect(f, GOLD if focused else Color(0.36, 0.3, 0.24), false, 2.0 if focused else 1.0)
	# ícone: pessoa no nome, cadeado na senha
	var c := Vector2(f.position.x + 20, f.get_center().y)
	var ic := GOLD if focused else Color(0.6, 0.56, 0.5)
	g.draw_rect(Rect2(f.position.x + 38, f.position.y + 8, 1, f.size.y - 16), Color(0.36, 0.3, 0.24))
	if masked:
		g.draw_arc(c + Vector2(0, -3), 5.0, PI, TAU, 10, ic, 2.0)
		g.draw_rect(Rect2(c.x - 7, c.y - 2, 14, 10), ic)
		g.draw_rect(Rect2(c.x - 1, c.y + 1, 2, 4), Color(0.04, 0.04, 0.06))
	else:
		g.draw_circle(c + Vector2(0, -5), 4.0, ic)
		g.draw_colored_polygon(PackedVector2Array([c + Vector2(-8, 9), c + Vector2(-5, 1), c + Vector2(5, 1), c + Vector2(8, 9)]), ic)
	# o texto em si é mostrado pela caixa de texto nativa (LineEdit) criada em main.gd


static func login(g) -> void:
	var t: float = Time.get_ticks_msec() / 1000.0
	g.draw_bg(0.35)
	var reg: bool = g.auth_mode != "login"
	var rst: bool = g.auth_mode == "reset"
	# escurece o lado direito (atrás do painel) e a base da tela
	var sh := PackedVector2Array([Vector2(380, -300), Vector2(1360, -300), Vector2(1360, 900), Vector2(380, 900)])
	g.draw_polygon(sh, PackedColorArray([Color(0.02, 0.02, 0.05, 0.0), Color(0.02, 0.02, 0.05, 0.75), Color(0.02, 0.02, 0.05, 0.85), Color(0.02, 0.02, 0.05, 0.0)]))
	g.draw_polygon(PackedVector2Array([Vector2(-400, 470), Vector2(1360, 470), Vector2(1360, 900), Vector2(-400, 900)]),
		PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0.02, 0.01, 0.03, 0.7), Color(0.02, 0.01, 0.03, 0.7)]))
	embers(g, t)
	big_logo(g, Vector2(236, 268))
	# frase embaixo do logo, entre dois traços
	var ty := 520.0
	g.draw_line(Vector2(56, ty - 4), Vector2(132, ty - 4), Color(GOLD, 0.6), 1.0)
	g.draw_line(Vector2(340, ty - 4), Vector2(416, ty - 4), Color(GOLD, 0.6), 1.0)
	gem(g, Vector2(140, ty - 4), 3.0, GOLD)
	gem(g, Vector2(332, ty - 4), 3.0, GOLD)
	UI.text(g, "O Rito da Ascensão começa agora", Vector2(136, ty), 11, Color(1.0, 0.9, 0.75), HORIZONTAL_ALIGNMENT_CENTER, 200.0, true)
	# ---- painel
	var panel := Rect2(472, 92, 460, 468 if reg else 404)
	frame(g, panel)
	UI.text(g, "NOVA SENHA" if rst else ("CRIE SEU ASCENDENTE" if reg else "ENTRE NA ARENA"), Vector2(panel.position.x, 128), 21, GOLD, HORIZONTAL_ALIGNMENT_CENTER, panel.size.x, true)
	UI.text(g, "Digite o nome da conta e escolha uma senha nova" if rst else "Escolha um nome de herói e uma senha" if reg else "Bem-vindo de volta, guerreiro", Vector2(panel.position.x, 146), 10, Color(0.78, 0.74, 0.68), HORIZONTAL_ALIGNMENT_CENTER, panel.size.x)
	# abas: controle segmentado
	for i in range(2):
		var r: Rect2 = g.tab_rect(i)
		var on: bool = (not rst) and reg == (i == 1)
		var hov: bool = r.has_point(g.get_global_mouse_position())
		UI.hov(g, r, hov)   # som de hover
		g.draw_rect(r, Color(0.3, 0.2, 0.08) if on else (Color(0.12, 0.11, 0.13) if hov else Color(0.07, 0.07, 0.09)))
		if on:
			g.draw_rect(Rect2(r.position.x, r.end.y - 3, r.size.x, 3), GOLD)
		UI.text(g, ["ENTRAR", "CRIAR CONTA"][i], Vector2(r.position.x, r.position.y + 21), 13, GOLD if on else Color(0.75, 0.75, 0.8), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, on)
	var tr := Rect2(g.tab_rect(0).position, Vector2(g.tab_rect(1).end.x - g.tab_rect(0).position.x, g.tab_rect(0).size.y))
	g.draw_rect(tr, Color(0.45, 0.36, 0.22), false, 1.0)
	field(g, 0, "NOME DO HERÓI", g.f_name, false)
	field(g, 1, "SENHA NOVA" if rst else "SENHA", g.f_pass, true)
	if reg:
		field(g, 2, "CONFIRMAR SENHA", g.f_pass2, true)
	var br: Rect2 = g.auth_btn_rect()
	if not reg:
		remember_box(g)
	if g.login_msg != "":
		var ok_msg: bool = g.login_msg.begins_with("Senha nova")
		UI.text(g, g.login_msg, Vector2(panel.position.x, br.position.y - 10.0), 12, Color(0.55, 1.0, 0.6) if ok_msg else Color(1.0, 0.5, 0.45), HORIZONTAL_ALIGNMENT_CENTER, panel.size.x, true)
	big_button(g, br, "SALVAR SENHA" if rst else ("CRIAR CONTA" if reg else "ENTRAR NA ARENA"), t)
	var hint := ("Senha de 6 a 32 caracteres" if rst else "3 a 16 letras, números, _ ou -  ·  senha de 6 a 32 caracteres") if reg else "TAB troca de campo  ·  ENTER entra"
	UI.text(g, hint, Vector2(panel.position.x, br.end.y + 22.0), 10, Color(0.65, 0.66, 0.74), HORIZONTAL_ALIGNMENT_CENTER, panel.size.x)
	if g.auth_mode != "register":
		var fr: Rect2 = g.forgot_rect()
		var fh: bool = fr.has_point(g.get_global_mouse_position())
		var fl := "Voltar para o login" if rst else "Esqueci minha senha"
		UI.text(g, fl, Vector2(fr.position.x, fr.position.y + 13.0), 11, Color(1.0, 0.85, 0.5) if fh else Color(0.85, 0.7, 0.45), HORIZONTAL_ALIGNMENT_CENTER, fr.size.x, fh)
		g.draw_line(Vector2(fr.get_center().x - 58, fr.end.y), Vector2(fr.get_center().x + 58, fr.end.y), Color(0.85, 0.7, 0.45, 0.6 if fh else 0.3), 1.0)
	elif reg:
		UI.text(g, "A senha fica guardada só como hash, neste computador.", Vector2(panel.position.x, br.end.y + 38.0), 10, Color(0.65, 0.66, 0.74), HORIZONTAL_ALIGNMENT_CENTER, panel.size.x)
	# ---- rodapé
	var ph: String = g.PRG.tester_phase().to_upper()
	if ph != "":
		var pr := Rect2(12, 572, 58, 18)
		g.draw_rect(pr, Color(0.55, 0.12, 0.1))
		g.draw_rect(pr, GOLD, false, 1.0)
		UI.text(g, ph, Vector2(pr.position.x, pr.position.y + 13), 10, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, pr.size.x, true)
	UI.text(g, "Contas salvas neste computador", Vector2(700, 586), 9, Color(0.6, 0.6, 0.68), HORIZONTAL_ALIGNMENT_RIGHT, 248.0)


# caixinha "Lembrar senha (30 dias)" embaixo do campo da senha
static func remember_box(g) -> void:
	var r: Rect2 = g.remember_rect()
	var hov: bool = r.has_point(g.get_global_mouse_position())
	UI.hov(g, r, hov)   # som de hover
	var b := Rect2(r.position.x, r.position.y + 2, 14, 14)
	g.draw_rect(b, Color(0.04, 0.04, 0.06))
	g.draw_rect(b, GOLD if (hov or g.remember_on) else Color(0.45, 0.38, 0.3), false, 1.0)
	if g.remember_on:
		g.draw_polyline(PackedVector2Array([b.position + Vector2(3, 7), b.position + Vector2(6, 10), b.position + Vector2(11, 3)]), GOLD, 2.0)
	UI.text(g, "Lembrar senha (30 dias)", Vector2(b.end.x + 8, r.position.y + 13), 11, Color(1.0, 0.9, 0.7) if hov else Color(0.8, 0.76, 0.7), HORIZONTAL_ALIGNMENT_LEFT, -1.0)


# painel escuro com moldura dourada dupla e cantos enfeitados
static func frame(g, r: Rect2) -> void:
	for i in range(8):
		var k := float(i) / 8.0
		g.draw_rect(Rect2(r.position.x, r.position.y + r.size.y * k, r.size.x, r.size.y / 8.0 + 1.0), Color(0.06, 0.05, 0.07, 0.94).lerp(Color(0.03, 0.03, 0.05, 0.96), k))
	g.draw_rect(r.grow(4), Color(0, 0, 0, 0.35), false, 4.0)
	g.draw_rect(r, GOLD, false, 2.0)
	g.draw_rect(r.grow(-5), Color(GOLD, 0.3), false, 1.0)
	for c in [r.position, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), r.end]:
		gem(g, c, 7.0, GOLD)
		gem(g, c, 3.5, Color(0.75, 0.15, 0.1))
	var top := Vector2(r.get_center().x, r.position.y)
	g.draw_line(top - Vector2(60, 0), top + Vector2(60, 0), Color(1, 0.85, 0.5), 2.0)
	gem(g, top, 9.0, GOLD)
	gem(g, top, 4.5, Color(0.85, 0.2, 0.12))


static func gem(g, c: Vector2, r: float, col: Color) -> void:
	UI.gem(g, c, r, col)


# botão principal dourado com brilho passando
static func big_button(g, r: Rect2, label: String, t: float) -> void:
	UI.ornate_button(g, r, label, 17, r.has_point(g.get_global_mouse_position()), true, true)


static func embers(g, t: float) -> void:
	UI.embers(g, t)


# logo grande flutuando devagar, com um brilho quente por trás
static func big_logo(g, center: Vector2) -> void:
	if g.logo_tex == null:
		UI.text(g, "ARENA OF ASCENDANTS", Vector2(center.x - 220.0, center.y), 30, GOLD, HORIZONTAL_ALIGNMENT_CENTER, 440.0, true)
		return
	var t: float = Time.get_ticks_msec() / 1000.0
	var sz: Vector2 = g.logo_tex.get_size()
	var pos := (center - sz * 0.5 + Vector2(0, sin(t * 1.3) * 5.0)).round()
	for i in range(7):
		var rr := 120.0 + i * 24.0
		g.draw_circle(center + Vector2(0, -10), rr, Color(1.0, 0.5, 0.15, 0.03 + 0.008 * sin(t * 2.0 + i)))
	g.draw_texture(g.logo_tex, pos)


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
	UI.text(g, "Clique para escolher  |  WASD mover  |  mouse mira  |  M1 básico  |  Q/E/R skills  |  SHIFT dash  |  ENTER chat  |  ESC menu", Vector2(0, 590), 11, Color(0.75, 0.77, 0.87), HORIZONTAL_ALIGNMENT_CENTER, 960.0)


# ---------------------------------------------------------------- bandeiras de idioma (tela de login)
# Duas bandeirinhas no canto de cima, ao lado da engrenagem: Brasil = português, EUA = inglês.
# A escolha fica salva nas configurações (settings["idioma"]). Tradução: interface/idioma.gd.
const BANDEIRAS := ["pt", "en"]

static func flag_rect(i: int) -> Rect2:
	return Rect2(838.0 + i * 38.0, 16.0, 30.0, 20.0)


static func flags(g) -> void:
	var mp: Vector2 = g.get_global_mouse_position()
	for i in BANDEIRAS.size():
		var r := flag_rect(i)
		var on: bool = UI.IDIOMA.atual == BANDEIRAS[i]
		var hov: bool = r.has_point(mp)
		UI.hov(g, r, hov)   # som de hover
		g.draw_rect(Rect2(r.position + Vector2(1, 2), r.size), Color(0, 0, 0, 0.5))   # sombra
		if i == 0:
			flag_br(g, r)
		else:
			flag_us(g, r)
		if not on:
			g.draw_rect(r, Color(0.02, 0.02, 0.05, 0.25 if hov else 0.5))   # apagada
		g.draw_rect(r.grow(1.0), GOLD if on else (Color(1.0, 0.85, 0.5) if hov else Color(0.36, 0.3, 0.24)), false, 2.0 if on else 1.0)
		if on:
			gem(g, Vector2(r.get_center().x, r.end.y + 6.0), 2.5, GOLD)


# bandeira do Brasil: verde, losango amarelo, círculo azul com faixa branca
static func flag_br(g, r: Rect2) -> void:
	var c := r.get_center()
	g.draw_rect(r, Color(0.0, 0.6, 0.28))
	var dx := r.size.x * 0.5 - 3.0
	var dy := r.size.y * 0.5 - 2.5
	g.draw_colored_polygon(PackedVector2Array([c + Vector2(-dx, 0), c + Vector2(0, -dy), c + Vector2(dx, 0), c + Vector2(0, dy)]), Color(1.0, 0.86, 0.0))
	g.draw_circle(c, r.size.y * 0.24, Color(0.0, 0.15, 0.5))
	g.draw_line(c + Vector2(-r.size.y * 0.24, -0.5), c + Vector2(r.size.y * 0.24, 1.0), Color(1, 1, 1, 0.9), 1.0)


# bandeira dos EUA: listras vermelhas e brancas, canto azul com estrelinhas
static func flag_us(g, r: Rect2) -> void:
	g.draw_rect(r, Color(1, 1, 1))
	var h := r.size.y / 7.0
	for k in range(0, 7, 2):
		g.draw_rect(Rect2(r.position.x, r.position.y + k * h, r.size.x, h), Color(0.75, 0.1, 0.17))
	var cant := Rect2(r.position, Vector2(r.size.x * 0.45, h * 4.0))
	g.draw_rect(cant, Color(0.12, 0.15, 0.42))
	for yy in range(3):
		for xx in range(4):
			g.draw_rect(Rect2(cant.position.x + 1.5 + xx * 3.2, cant.position.y + 1.5 + yy * 3.6, 1, 1), Color.WHITE)


# clique numa bandeira: troca o idioma e salva. Devolve true se clicou numa.
static func click_flags(g, mp: Vector2) -> bool:
	for i in BANDEIRAS.size():
		if flag_rect(i).has_point(mp):
			if UI.IDIOMA.atual != BANDEIRAS[i]:
				g.settings["idioma"] = BANDEIRAS[i]
				g.UIPA.save_settings(g)
				g.UIPA.apply(g)
				g.update_pass_hint()   # o aviso do campo de senha também troca de idioma
			g.sfx.play("click")
			return true
	return false
