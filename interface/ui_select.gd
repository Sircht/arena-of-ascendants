extends RefCounted
# TELA "Escolha seu herói" (contra bots), com a mesma cara da aba Personagens do hub: cores, letra e
# peças vêm de interface/hub/estilo.gd e interface/hub/componentes.gd, e a arte do herói é o palco do hub.
#   esquerda: título, equipe (nas runas), filtro por função, grade de retratos, "Como jogar", poções
#   direita: herói escolhido, nome, função, dificuldade e Confirmar
# A largura segue a do hub (estilo.gd -> esq/dir). Colunas e fileiras: data/selecao_layout.json -> selecao_solo.
# Títulos e nome do herói usam a letra forte (Oswald), escolha do Christopher; não a nobre do hub.
# Todos os números mostrados vêm de data/balance.json (mudou lá, muda aqui).

const UI := preload("res://interface/ui.gd")
const E := preload("res://interface/hub/estilo.gd")
const C := preload("res://interface/hub/componentes.gd")
const PALCO := preload("res://interface/hub/palco.gd")
const MINI := preload("res://interface/hub/miniaturas.gd")
const SP := preload("res://interface/seletor_pocao.gd")   # placas de poção
const FF := preload("res://interface/filtro_funcao.gd")   # botões de símbolo do filtro
const SPL := preload("res://interface/splash.gd")
const CARTAS := preload("res://interface/ui_cards.gd")  # arte dos ícones de skill (cartas existentes)
const SK_KEYS := ["b", "q", "e", "r", "s"]
const PASSIVA := 5   # depois das cinco habilidades vêm a passiva e, no Aion, a troca de forma
const FORMA := 6
const LOCK_TIME := 1.3
const DIFICULDADE_MAX := 3
const COLUNA_HEROI := 290.0   # largura da coluna da direita
const VAO_COLUNAS := 20.0     # entre a grade e o herói (a barra de rolagem fica aqui)
const GRADE_Y := 126.0
const VAO_CARTA := 7.0
const PE_DA_TELA := 576.0     # base dos botões de baixo
static var filtro := ""   # função filtrada na grade ("" = todas), só visual
static var grade_scroll := 0   # primeira fileira visivel da grade (rolagem por fileira)
static var arrastando_barra := false   # arrasto do polegar da barra da grade
static var arrasto_desloc := 0.0       # onde o mouse pegou dentro do polegar
# ícone de cada skill no draft: arte das cartas (assets/ui/cartas/<id>.png), ordem b/q/e/r/s
const SK_ICONES := {
	"war": ["lamina_afiada", "sangue_de_vulcao", "broquel", "supernova", "botas_do_vento"],
	"arc": ["skilled_sniper", "labareda", "espinheiro", "chuva_de_flechas", "passo_leve"],
	"mag": ["pedra_lunar", "faisca", "fortaleza_de_pedraluz", "coracao_sem_degelo", "atravessador"],
	"dk": ["enxame_do_eclipse", "olho_do_abismo", "fantasma", "porta_do_eclipse", "bolhas"],
	"brom": ["martelo_atordoante", "pele_de_pedra", "dente_de_lobo", "berserker", "sete_leguas"],
	"ves": ["duelista", "terceiro_ato", "marca_sem_nome", "redemoinho", "caca_sem_rosto"],
	"aion": ["olho_do_abismo", "atravessador", "bolhas", "eco_infinito", "fantasma"],
}


# ---------------------------------------------------------------- áreas clicáveis
static func subtitulo_modo(g) -> String:
	return {"1x1": "Duelo", "3x3": "Times", "ffa": "Ascensão · Pedraluz · Cartas", "runas": "Disputa das Runas · 5 contra 5"}.get(g.mode, "")


static func voltar_rect() -> Rect2:
	return Rect2(E.esq(), PE_DA_TELA - 44.0, 116.0, 44.0)


# colunas e fileiras da grade: data/selecao_layout.json -> selecao_solo
static var _solo := {}
static func solo() -> Dictionary:
	if _solo.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/selecao_layout.json"))
		_solo = d.get("selecao_solo", {}) if d is Dictionary else {}
	return _solo


# grade de retratos: só "linhas_visiveis" fileiras aparecem e o resto rola (rodinha, barra ou ao
# escolher), para uma fileira nova nunca cair em cima do "Como jogar".
static func grade_cfg() -> Dictionary:
	return solo().get("grade", {})

static func grade_cols() -> int:
	return maxi(1, int(grade_cfg().get("colunas", 8)))

static func grade_linhas_vis() -> int:
	return maxi(1, int(grade_cfg().get("linhas_visiveis", 2)))

## Heróis que estão na grade agora: quem não é da função filtrada sai, e o resto se junta no começo.
## A posição na grade (card_rect) e a tecla de número seguem esta lista.
static func na_grade(g) -> Array:
	return g.ORDER.filter(func(c): return carta_visivel(g, c))

static func grade_linhas(g) -> int:
	return int(ceil(float(na_grade(g).size()) / float(grade_cols())))

static func grade_max_scroll(g) -> int:
	return maxi(0, grade_linhas(g) - grade_linhas_vis())

static func grade_largura() -> float:
	return E.largura() - COLUNA_HEROI - VAO_COLUNAS

static func lado_carta() -> float:
	return (grade_largura() - (grade_cols() - 1) * VAO_CARTA) / grade_cols()

# retangulo da area da grade na tela (o limite que nada pode passar)
static func grade_area() -> Rect2:
	return Rect2(E.esq(), GRADE_Y, grade_largura(), grade_linhas_vis() * (lado_carta() + VAO_CARTA) - VAO_CARTA)

static func card_rect(i: int) -> Rect2:
	var lado := lado_carta()
	var passo := lado + VAO_CARTA
	return Rect2(E.esq() + (i % grade_cols()) * passo, GRADE_Y + (i / grade_cols() - grade_scroll) * passo, lado, lado)

# a carta i esta dentro da area visivel da grade agora?
static func card_na_area(i: int) -> bool:
	var linha := i / grade_cols()
	return linha >= grade_scroll and linha < grade_scroll + grade_linhas_vis()

static func grade_scrollbar_rect() -> Rect2:
	var a := grade_area()
	return Rect2(a.end.x + 7.0, a.position.y, 5.0, a.size.y)

static func grade_scrollbar_thumb(g) -> Rect2:
	var tr := grade_scrollbar_rect()
	var total := maxi(1, grade_linhas(g))
	var h := tr.size.y * float(grade_linhas_vis()) / float(total)
	var mx := grade_max_scroll(g)
	var y := tr.position.y + ((tr.size.y - h) * float(grade_scroll) / mx if mx > 0 else 0.0)
	return Rect2(tr.position.x, y, tr.size.x, h)

static func rolar_grade(g, d: int) -> void:
	var novo := clampi(grade_scroll + d, 0, grade_max_scroll(g))
	if novo != grade_scroll:
		grade_scroll = novo
		g.sfx.play("click", -8.0, 1.2)

# rodinha do mouse: em cima da grade ou da barra rola a grade; fora dela troca de heroi.
# Quem chama e o main.gd no estado menu (selecao solo). Sem essa chamada a
# rodinha nao chegava aqui e so o clique na barra rolava (bug 18/12/2026).
static func wheel(g, d: int, mp: Vector2) -> void:
	var na_grade := grade_area().grow(14.0).has_point(mp) \
		or grade_scrollbar_rect().grow_individual(8, 8, 8, 8).has_point(mp)
	if na_grade and grade_max_scroll(g) > 0:
		rolar_grade(g, d * maxi(1, int(grade_cfg().get("passo_rodinha", 1))))
	else:
		cycle(g, d)


# arrasto do polegar da barra: clique pega, mouse move rola, soltar larga
static func arrastar_barra(g, mp: Vector2) -> void:
	if not arrastando_barra:
		return
	var tr := grade_scrollbar_rect()
	var th := grade_scrollbar_thumb(g)
	var viagem := tr.size.y - th.size.y
	if viagem <= 0.0 or grade_max_scroll(g) <= 0:
		return
	var alvo := int(round((mp.y - arrasto_desloc - tr.position.y) / viagem * grade_max_scroll(g)))
	grade_scroll = clampi(alvo, 0, grade_max_scroll(g))


static func soltar_barra() -> void:
	arrastando_barra = false

# rola o minimo para o heroi escolhido aparecer inteiro na area
static func mostrar_escolhido(g) -> void:
	var i: int = na_grade(g).find(g.my_cls)
	if i < 0:
		return
	var linha := i / grade_cols()
	if linha < grade_scroll:
		grade_scroll = linha
	elif linha >= grade_scroll + grade_linhas_vis():
		grade_scroll = linha - grade_linhas_vis() + 1
	grade_scroll = clampi(grade_scroll, 0, grade_max_scroll(g))

static func chip_rect(i: int) -> Rect2:
	return Rect2(E.esq() + i * 41.0, 86.0, 35.0, 30.0)

static func aleatorio_rect() -> Rect2:
	return Rect2(grade_area().end.x - 104.0, 86.0, 104.0, 30.0)

static func funcoes(g) -> Array:
	return FF.funcoes(g.BAL, g.ORDER)

## Liga a função na grade ("" = todas; a mesma de novo desliga) e volta a rolagem para o começo.
static func filtrar(g, f: String) -> void:
	filtro = "" if f == filtro else f
	grade_scroll = 0
	mostrar_escolhido(g)
	g.sfx.play("click", -6.0)

static func carta_visivel(g, cls: String) -> bool:
	return filtro == "" or str(g.BAL.get(cls, {}).get("papel", "")) == filtro

static func info_rect() -> Rect2:
	var y := grade_area().end.y + 13.0
	return Rect2(E.esq(), y, grade_largura(), 509.0 - y)

# ícones dentro do "Como jogar": cinco habilidades, passiva e a troca de forma do Aion
static func skill_rect(i: int) -> Rect2:
	var p := info_rect()
	return Rect2(p.position.x + 20.0 + i * 58.0, p.end.y - 116.0, 42.0, 42.0)

static func pocao_rect(tipo: String) -> Rect2:
	var larg := 146.0
	return Rect2(grade_area().end.x - larg * (2.0 if tipo == "cura" else 1.0) - (10.0 if tipo == "cura" else 0.0), PE_DA_TELA - 60.0, larg, 60.0)

static func centro_heroi() -> float:
	return E.dir() - COLUNA_HEROI * 0.5

static func ready_rect() -> Rect2:
	return Rect2(centro_heroi() - 111.0, PE_DA_TELA - 46.0, 222.0, 46.0)


# ---------------------------------------------------------------- estado
static func reset(g) -> void:
	arrastando_barra = false
	g.sel_phase = "pick"
	g.sel_t = 0.0
	g.foe_cls = []
	g.ally_cls = []


static func choose(g, cls: String) -> void:
	if g.sel_phase != "pick" or cls == g.my_cls:
		return
	g.my_cls = cls
	mostrar_escolhido(g)
	g.sel_anim = 0.0
	g.sfx.play("select", -2.0, 1.0 + g.ORDER.find(cls) * 0.05)


static func aleatorio(g) -> void:
	var livres: Array = g.ORDER.filter(func(c): return c != g.my_cls and carta_visivel(g, c))
	if not livres.is_empty():
		choose(g, str(livres[randi() % livres.size()]))


static func cycle(g, d: int) -> void:
	var i: int = g.ORDER.find(g.my_cls)
	for n in g.ORDER.size():
		i = posmod(i + d, g.ORDER.size())
		if carta_visivel(g, g.ORDER[i]):
			choose(g, g.ORDER[i])
			return


static func lock_in(g) -> void:
	if g.sel_phase != "pick":
		return
	g.pick_teams()
	g.sel_phase = "lock"
	g.sel_t = 0.0
	g.sfx.play("lockin")


static func update(g, dt: float) -> void:
	if g.sel_phase == "lock":
		var before: float = g.sel_t
		g.sel_t += dt
		# "tique" de roleta enquanto os bots escolhem
		if int(before * 12.0) != int(g.sel_t * 12.0) and g.sel_t < LOCK_TIME - 0.3:
			g.sfx.play("click", -10.0, 1.4)
		if g.sel_t >= LOCK_TIME:
			g.sel_phase = "pick"
			g.begin()


static func click(g, mp: Vector2) -> void:
	if grade_max_scroll(g) > 0 and grade_scrollbar_rect().grow_individual(6, 0, 6, 0).has_point(mp):
		var th := grade_scrollbar_thumb(g)
		if th.grow_individual(6, 0, 6, 0).has_point(mp):
			arrastando_barra = true
			arrasto_desloc = mp.y - th.position.y
		elif mp.y < th.position.y:
			rolar_grade(g, -1)
		elif mp.y > th.end.y:
			rolar_grade(g, 1)
		return   # a barra manda no clique dela, sem cair no card
	var lista := na_grade(g)
	for i in range(lista.size()):
		if card_na_area(i) and card_rect(i).has_point(mp):
			choose(g, str(lista[i]))
			break
	if aleatorio_rect().has_point(mp):
		aleatorio(g)
	for i in range(funcoes(g).size() + 1):
		if chip_rect(i).has_point(mp):
			filtrar(g, "" if i == 0 else str(funcoes(g)[i - 1]))
			break
	for i in range(5):
		if skill_rect(i).has_point(mp):
			g.sel_skill = i
			g.sfx.play("click", -4.0, 1.2)
	if pocao_rect("cura").has_point(mp):
		SP.escolher(g, "cura")
	elif pocao_rect("escudo").has_point(mp):
		SP.escolher(g, "escudo")
	if voltar_rect().has_point(mp) and g.sel_phase == "pick":
		g.go_hub()
	elif ready_rect().has_point(mp):
		lock_in(g)


static func key(g, code: int) -> void:
	match code:
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9:
			var i := code - KEY_1
			var lista := na_grade(g)   # o número é o da carta que está na tela
			if i < lista.size():
				choose(g, str(lista[i]))
		KEY_G:
			var ops: Array = [""] + funcoes(g)
			filtrar(g, str(ops[posmod(ops.find(filtro) + 1, ops.size())]))
		KEY_LEFT, KEY_A:
			cycle(g, -1)
		KEY_RIGHT, KEY_D:
			cycle(g, 1)
		KEY_UP, KEY_W:
			g.sel_skill = posmod(g.sel_skill - 1, 5)
		KEY_DOWN, KEY_S:
			g.sel_skill = posmod(g.sel_skill + 1, 5)
		KEY_F:
			SP.trocar(g)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			lock_in(g)
		KEY_ESCAPE:
			if g.sel_phase == "pick":
				g.go_hub()


# ---------------------------------------------------------------- números automáticos
static func stat_values(g, cls: String) -> Array:
	var d: Dictionary = g.BAL.get(cls, {})
	return [
		["VIDA", clampf(float(d.get("vida", 1000)) / 1800.0, 0.05, 1.0), "vida"],
		["FORÇA", clampf(float(d.get("forca", 0)) / 120.0, 0.05, 1.0), "fisico"],
		["MAGIA", clampf(float(d.get("poder_magico", 0)) / 120.0, 0.05, 1.0), "magico"],
		["DEFESA", clampf((float(d.get("defesa_fisica", 0)) + float(d.get("resistencia_magica", 0))) * 0.5 / 80.0, 0.05, 1.0), "defesa"],
	]


# ---------------------------------------------------------------- desenho
static func draw(g) -> void:
	E.medir(g)
	MINI.passo()
	var cls: String = g.my_cls
	var data: Dictionary = g.BAL.get(cls, {})
	var mp: Vector2 = g.get_global_mouse_position()
	g.draw_bg(0.55)
	g.draw_rect(Rect2(-g.scr_off, g.scr_size), Color(E.NOITE, 0.42))
	UI.embers(g, Time.get_ticks_msec() / 1000.0, 20)
	PALCO.heroi(g, cls, Vector2(centro_heroi(), 414.0), 366.0, 100.0, 600.0, g.sel_anim)
	_topo(g)
	_equipe(g, cls)
	_filtros(g, mp)
	_grade(g, cls, mp)
	_como_jogar(g, cls, data, mp)
	_ficha(g, cls, data)
	_botoes(g, mp)
	if g.bal_err != "":
		C.texto(g, g.bal_err, Vector2(E.esq(), 82), E.T_LEGENDA + 1, E.RUIM)


static func _topo(g) -> void:
	UI.title(g, "ESCOLHA SEU HERÓI", Vector2(E.esq(), 49), 34, E.MARFIM)
	C.texto(g, subtitulo_modo(g), Vector2(E.esq() + 1, 69), E.T_CORPO, E.OURO)


# você e os aliados, só no modo de time. Os bots escolhem no fim: "?" até a roleta do Confirmar
static func _equipe(g, cls: String) -> void:
	var n: int = {"3x3": 3, "runas": 5}.get(g.mode, 1)
	if n < 2:
		return
	for i in range(n):
		var r := Rect2(grade_area().end.x - (n - i) * 58.0 + 9.0, 18.0, 40.0, 40.0)
		var c2 := cls if i == 0 else ""
		if i > 0 and g.sel_phase == "lock":
			var saiu: bool = g.sel_t > 0.45 + i * 0.3 and i - 1 < g.ally_cls.size()
			c2 = g.ally_cls[i - 1] if saiu else g.ORDER[int(g.sel_t * 14.0 + i) % g.ORDER.size()]
		if c2 != "":
			UI.avatar_moldura(g, "", c2, r, str(g.prof.get("equip", {}).get("moldura", "")) if i == 0 else "")
		else:
			C.placa(g, r, E.CAMPO, E.CAMPO, E.LINHA, 4.0)
			UI.title(g, "?", Vector2(r.position.x, r.get_center().y + 8), 21, E.APAGADO, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, false)
		C.texto(g, "Você" if i == 0 else (str(g.BAL.get(c2, {}).get("heroi", c2)) if c2 != "" else "Bot"),
			Vector2(r.position.x - 8, 72), E.T_LEGENDA, E.OURO_CLARO if i == 0 else E.APAGADO, HORIZONTAL_ALIGNMENT_CENTER, 56.0)


# um botão de símbolo por função; o nome aparece à direita da fileira
static func _filtros(g, mp: Vector2) -> void:
	var ops: Array = [""] + funcoes(g)
	var nome := filtro
	for i in ops.size():
		var r := chip_rect(i)
		var sobre := r.has_point(mp)
		UI.hov(g, r, sobre)
		if sobre:
			nome = ops[i]
		FF.desenhar_botao(g, ops[i], r, filtro == ops[i], sobre, 1.0)
	var fim := chip_rect(ops.size() - 1)
	C.texto(g, "Todos" if nome == "" else nome, Vector2(fim.end.x + 12.0, fim.get_center().y + 5.0), E.T_DESTAQUE, E.MARFIM)
	C.botao(g, aleatorio_rect(), "Aleatório", mp)


static func retrato(cls: String) -> String:
	var p := SPL.caminho_arte_padronizada(cls, "retrato")
	if p != "" and ResourceLoader.exists(p):
		return p
	p = "res://assets/%s/retrato_padronizado.png" % cls
	return p if ResourceLoader.exists(p) else "res://assets/%s/selecao.png" % cls


# mesmo cartão da fileira de heróis da aba Personagens
static func _grade(g, cls: String, mp: Vector2) -> void:
	grade_scroll = clampi(grade_scroll, 0, grade_max_scroll(g))
	var lista := na_grade(g)
	for i in range(lista.size()):
		if not card_na_area(i):
			continue
		var c3 := str(lista[i])
		var r := card_rect(i)
		var caminho := retrato(c3)
		C.cartao(g, r, {"tex": MINI.cartao(caminho, r.size, Vector2(0.5, 0.12), 1.35), "carregando": MINI.existe(caminho),
			"nome": "", "cor": UI.CLS_COL.get(c3, E.OURO), "sel": false}, mp)
		if c3 == cls:
			for k in range(3):
				g.draw_rect(r.grow(1.0 + k * 1.5), Color(E.OURO_CLARO, 0.95 - k * 0.32), false, 1.6)
		C.texto(g, str(g.BAL.get(c3, {}).get("heroi", c3)), Vector2(r.position.x + 3, r.end.y - 8), E.T_CORPO,
			E.OURO_CLARO if c3 == cls else E.TEXTO, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 6)
	C.rolagem(g, grade_scrollbar_rect(), grade_scroll, grade_max_scroll(g), grade_linhas_vis())


## Quantas linhas o texto ocupa quebrado na largura (fonte e tamanho dados).
static func linhas_texto(f: Font, texto: String, largura: float, tamanho: int) -> int:
	if texto.strip_edges() == "":
		return 0
	var alt := f.get_multiline_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, largura, tamanho).y
	return maxi(1, int(round(alt / maxf(1.0, f.get_height(tamanho)))))


## Corta com reticências para caber no máximo de linhas, sem estourar o painel.
## Frase e descrição do Aion são bem mais longas que as dos outros heróis.
static func cortar_texto(f: Font, texto: String, largura: float, tamanho: int, max_linhas: int) -> String:
	if linhas_texto(f, texto, largura, tamanho) <= max_linhas:
		return texto
	var palavras := texto.split(" ")
	var lo := 1
	var hi := palavras.size()
	while lo < hi:
		var meio := (lo + hi + 1) / 2
		var tentativa := " ".join(palavras.slice(0, meio)) + "…"
		if linhas_texto(f, tentativa, largura, tamanho) <= max_linhas:
			lo = meio
		else:
			hi = meio - 1
	return " ".join(palavras.slice(0, lo)) + "…"


# ícones que o herói tem: cinco habilidades, passiva e, no Aion, a troca de forma
static func _icones(g, cls: String) -> Array:
	var out: Array = []
	for i in range(5):
		var arte: Texture2D = g.ui_tex("res://assets/ui/skills/%s_%s.png" % [cls, SK_KEYS[i]])
		if arte == null and SK_ICONES.has(cls):
			arte = CARTAS.arte_carta(str(SK_ICONES[cls][i]))
		out.append([i, arte if arte != null else UI.arte_skill(g, cls, i), UI.key_name(g, i)])
	var passiva: Texture2D = UI.arte_passiva(g, cls)
	if passiva != null:
		out.append([PASSIVA, passiva, "Passiva"])
	if cls == "aion":
		out.append([FORMA, UI.arte_forma(g, 0), "C"])
	return out


# frase do herói, ícones e o texto da habilidade escolhida (ou a do mouse)
static func _como_jogar(g, cls: String, data: Dictionary, mp: Vector2) -> void:
	var p := info_rect()
	var x := p.position.x + 20.0
	var w := p.size.x - 40.0
	C.painel(g, p)
	UI.title(g, "COMO JOGAR", Vector2(x, p.position.y + 27), E.T_SECAO + 1, E.OURO, HORIZONTAL_ALIGNMENT_LEFT, -1.0, false)
	C.paragrafo(g, str(data.get("frase", "")), Vector2(x, p.position.y + 33), w, E.T_CORPO, E.TEXTO, 2)
	var mostra := shown_skill(g, mp)
	for ic in _icones(g, cls):
		var i: int = ic[0]
		var r := skill_rect(i)
		UI.hov(g, r, r.has_point(mp))
		C.placa(g, r, E.PAINEL_TOPO, E.NOITE, E.OURO_CLARO if i == mostra else E.LINHA, 4.0, 1.8 if i == mostra else 1.0)
		if ic[1] != null:
			g.draw_texture_rect(ic[1], r.grow(-2.0), false)
		else:
			UI.icon(g, i, r.get_center(), UI.CLS_COL.get(cls, E.OURO))
		var tecla := str(ic[2])
		var kr := Rect2(r.position - Vector2(5, 6), Vector2(maxf(16.0, C.largura_texto(tecla, 9) + 8.0), 14))
		C.placa(g, kr, E.NOITE, E.NOITE, E.OURO, 3.0)
		C.texto(g, tecla, Vector2(kr.position.x, kr.end.y - 3.5), 9, E.OURO_CLARO, HORIZONTAL_ALIGNMENT_CENTER, kr.size.x, null, false)
	var sk: Dictionary = data.get("skills", {}).get(SK_KEYS[mostra], {})
	C.texto(g, str(sk.get("nome", "")), Vector2(x, p.end.y - 59), E.T_CORPO + 1, E.OURO)
	C.paragrafo(g, UI.CONTA.descricao(g, cls, SK_KEYS[mostra], sk), Vector2(x, p.end.y - 55), w, E.T_CORPO, E.TEXTO, 3, 1.3)


static func shown_skill(g, mp: Vector2) -> int:
	for i in range(5):
		if skill_rect(i).has_point(mp):
			return i
	return g.sel_skill


# embaixo do herói: nome, título, classe, função e dificuldade
static func _ficha(g, cls: String, data: Dictionary) -> void:
	var x := E.dir() - COLUNA_HEROI
	var nome := str(data.get("heroi", cls)).to_upper()
	UI.title(g, nome, Vector2(x, 468), C.tam_que_cabe(nome, 44, COLUNA_HEROI, E.forte(), 24), E.OURO, HORIZONTAL_ALIGNMENT_CENTER, COLUNA_HEROI)
	var titulo := str(data.get("titulo", ""))
	C.texto(g, titulo, Vector2(x, 488), C.tam_que_cabe(titulo, E.T_CORPO + 1, COLUNA_HEROI, E.corpo(), E.T_LEGENDA), E.OURO, HORIZONTAL_ALIGNMENT_CENTER, COLUNA_HEROI)
	var fichas: Array = [str(data.get("nome", ""))]
	if str(data.get("papel", "")) != fichas[0]:
		fichas.append(str(data.get("papel", "")))
	var larguras := fichas.map(func(t): return C.largura_texto(t, E.T_LEGENDA + 1) + 20.0)
	var total: float = larguras.reduce(func(a, b): return a + b + 6.0) + 10.0 + DIFICULDADE_MAX * 15.0
	var fx := centro_heroi() - total * 0.5
	for i in fichas.size():
		C.etiqueta(g, Rect2(fx, 498, larguras[i], 22), fichas[i], E.OURO if i == 0 else E.INFO, E.T_LEGENDA + 1)
		fx += larguras[i] + 6.0
	for k in range(DIFICULDADE_MAX):   # dificuldade, o mesmo desenho da aba Personagens
		var c := Vector2(fx + 11.0 + k * 15.0, 509.0)
		C.losango(g, c, 5.5, E.LINHA)
		C.losango(g, c, 4.3, E.OURO if k < int(data.get("dificuldade", 1)) else E.NOITE)


static func _botoes(g, mp: Vector2) -> void:
	C.botao(g, voltar_rect(), "Voltar", mp, "comum", g.sel_phase == "pick")
	for tipo in SP.TIPOS:
		var r := pocao_rect(tipo)
		var sobre := r.has_point(mp)
		UI.hov(g, r, sobre)
		SP.desenhar_placa(g, g, tipo, r, sobre, E.forte(), E.corpo())
	var x := voltar_rect().end.x + 10.0
	C.texto(g, SP.dica(g), Vector2(x, voltar_rect().get_center().y + 4), E.T_LEGENDA, E.APAGADO, HORIZONTAL_ALIGNMENT_RIGHT, pocao_rect("cura").position.x - x - 12.0)
	var trancou: bool = g.sel_phase == "lock"
	C.botao(g, ready_rect(), "Buscando" + ".".repeat(1 + int(g.sel_t * 6.0) % 3) if trancou else "Confirmar", mp, "em_uso" if trancou else "principal")
