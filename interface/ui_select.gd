extends RefCounted
# Tela ESCOLHA SEU HERÓI (solo contra bots), mesmo desenho da seleção da sala
# (interface/tela_selecao.gd): aliados à esquerda, grade de retratos com filtro por função no
# centro, herói em destaque à direita com função, tags e habilidades, CONFIRMAR grande embaixo.
# Fundo novo do hub. Todos os números mostrados vêm de data/balance.json (mudou lá, muda aqui).

const UI := preload("res://interface/ui.gd")
const SP := preload("res://interface/seletor_pocao.gd")   # placas de poção
const FF := preload("res://interface/filtro_funcao.gd")   # botões de símbolo do filtro
const SPL := preload("res://interface/splash.gd")
const CARTAS := preload("res://interface/ui_cards.gd")  # arte dos ícones de skill (cartas existentes)
const ASC_BOTS := preload("res://nucleo/ascensao_bots.gd")
const FASE := preload("res://interface/fase_skin.gd")   # fase de skin depois de confirmar o herói   # Ascensão normal contra bots: quantidade fixa
const GOLD := Color(0.94, 0.7, 0.29)
const INK := Color(0.03, 0.035, 0.06)
const SK_KEYS := ["b", "q", "e", "r", "s"]
const SK_LABEL := ["Básico", "Habilidade", "Habilidade", "Ultimate", "Mobilidade"]
const LOCK_TIME := 1.3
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
static func mode_rect(i: int) -> Rect2:
	return Rect2(676, 12, 264, 30)

const MODES := ["ffa"]
const MODE_LABELS := ["ASCENSÃO"]

static func diff_rect(i: int) -> Rect2:
	return Rect2(676.0 + i * 90.0, 46.0, 84.0, 22.0)

# bloco de modo e bots do topo direito: saiu em 18/12/2026 a pedido do
# Christopher, porque modo e dificuldade ja foram escolhidos antes de entrar
# na selecao, no hub ou na sala. Interruptor em data/selecao_layout.json,
# selecao_solo, nascendo desligado. Desenho, clique e tecla M leem o mesmo
# interruptor, e o subtitulo do modo continua como leitura, nao controle.
static func bloco_modo_bots_visivel() -> bool:
	return bool(solo().get("bloco_modo_bots", false))


static func subtitulo_modo(g) -> String:
	return {"1x1": "DUELO", "3x3": "TIMES", "ffa": "ASCENSÃO · PEDRALUZ · CARTAS", "runas": "DISPUTA DAS RUNAS · 5 CONTRA 5"}.get(g.mode, "")


static func logout_rect() -> Rect2:
	return Rect2(14.0, 552.0, 140.0, 34.0)

# números desta tela em data/selecao_layout.json -> selecao_solo (grade, painel, destaque)
static var _solo := {}
static func solo() -> Dictionary:
	if _solo.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/selecao_layout.json"))
		_solo = d.get("selecao_solo", {}) if d is Dictionary else {}
	return _solo


# grade de cartas no centro: area LIMITADA a 2 fileiras visiveis com rolagem.
# Com 9 herois + aleatorio sao 3 fileiras; sem limite a terceira invadia o
# painel COMO JOGAR (print do Christopher em 17/12/2026). Carta fora da
# area nao desenha e nao clica; rola com rodinha, barra ou ao escolher.
static func grade_cfg() -> Dictionary:
	return solo().get("grade", {})

static func grade_cols() -> int:
	return maxi(1, int(grade_cfg().get("colunas", 4)))

static func grade_linhas_vis() -> int:
	return maxi(1, int(grade_cfg().get("linhas_visiveis", 2)))

## Heróis que estão na grade agora: quem não é da função filtrada sai, e o resto se junta no começo.
## A posição na grade (card_rect) e o número da carta seguem esta lista; depois dela vem o ALEATÓRIO.
static func na_grade(g) -> Array:
	return g.ORDER.filter(func(c): return carta_visivel(g, c))

static func grade_linhas(g) -> int:
	return int(ceil(float(na_grade(g).size() + 1) / float(grade_cols())))

static func grade_max_scroll(g) -> int:
	return maxi(0, grade_linhas(g) - grade_linhas_vis())

# retangulo da area da grade na tela (o limite que nada pode passar)
static func grade_area(g) -> Rect2:
	var gr := grade_cfg()
	var cw := float(gr.get("largura_carta", 102))
	var ch := float(gr.get("altura_carta", 126))
	var larg := grade_cols() * cw + (grade_cols() - 1) * float(gr.get("espaco_x", 8))
	var alt := grade_linhas_vis() * ch + (grade_linhas_vis() - 1) * float(gr.get("espaco_y", 8))
	return Rect2(float(gr.get("x", 176)), float(gr.get("y", 112)), larg, alt)

static func card_rect(g, i: int) -> Rect2:
	var gr := grade_cfg()
	var cw := float(gr.get("largura_carta", 102))
	var ch := float(gr.get("altura_carta", 126))
	var cols := grade_cols()
	return Rect2(float(gr.get("x", 176)) + (i % cols) * (cw + float(gr.get("espaco_x", 8))),
		float(gr.get("y", 112)) + (i / cols - grade_scroll) * (ch + float(gr.get("espaco_y", 8))), cw, ch)

# a carta i esta dentro da area visivel da grade agora?
static func card_na_area(g, i: int) -> bool:
	var linha := i / grade_cols()
	return linha >= grade_scroll and linha < grade_scroll + grade_linhas_vis()

static func grade_scrollbar_rect(g) -> Rect2:
	var a := grade_area(g)
	return Rect2(a.end.x + 6.0, a.position.y, 6.0, a.size.y)

static func grade_scrollbar_thumb(g) -> Rect2:
	var tr := grade_scrollbar_rect(g)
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
	if g.sel_phase == "skin":
		FASE.roda(fase_ctx(g, mp), d, mp)   # roda rola o carrossel, nunca troca herói nem reinicia a contagem
		return
	var na_grade := grade_area(g).grow(14.0).has_point(mp) \
		or grade_scrollbar_rect(g).grow_individual(8, 8, 8, 8).has_point(mp)
	if na_grade and grade_max_scroll(g) > 0:
		rolar_grade(g, d * maxi(1, int(grade_cfg().get("passo_rodinha", 1))))
	else:
		cycle(g, d)


# arrasto do polegar da barra: clique pega, mouse move rola, soltar larga
static func arrastar_barra(g, mp: Vector2) -> void:
	if not arrastando_barra:
		return
	var tr := grade_scrollbar_rect(g)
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

static func chip_rect(_g, i: int) -> Rect2:
	return Rect2(176.0 + i * 40.0, float(solo().get("chips_y", 78)), 34.0, 28.0)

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

# habilidades do destaque, fileira embaixo do nome (direita)
static func skill_rect(i: int) -> Rect2:
	return Rect2(640.0 + i * 62.0, 486.0, 54.0, 54.0)

static func pocao_rect(tipo: String) -> Rect2:
	var d: Dictionary = solo().get("pocao", {})
	var larg := float(d.get("largura", 132))
	return Rect2(float(d.get("x", 176)) + (0.0 if tipo == "cura" else larg + float(d.get("espaco", 8))),
		float(d.get("y", 509)), larg, float(d.get("altura", 58)))

static func ready_rect() -> Rect2:
	return Rect2(458.0, 508.0, 152.0, 60.0)

static func arrow_rect(i: int) -> Rect2:
	return Rect2(612.0 if i == 0 else 916.0, 210.0, 32.0, 70.0)


# setas do destaque ligam e desligam em data/selecao_layout.json, selecao_solo
# destaque. As duas sairam em 18/12/2026 a pedido do Christopher, primeiro
# a da direita e depois a da esquerda, que ele apontou no GIF da prova.
static func seta_visivel(i: int) -> bool:
	var dest: Dictionary = solo().get("destaque", {})
	return bool(dest.get("seta_esquerda" if i == 0 else "seta_direita", true))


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


## Confirmou o herói: abre a fase de skin (contagem em data/selecao_layout.json).
static func lock_in(g) -> void:
	if g.sel_phase != "pick":
		return
	g.sel_phase = "skin"
	g.sel_t = 0.0
	FASE.abrir()
	g.sfx.play("lockin")


## Confirmou a skin ou o tempo acabou: roleta dos bots e partida, como antes.
static func confirmar_skin(g) -> void:
	if g.sel_phase != "skin" or not FASE.travar_confirmacao():
		return   # clique e expiração no mesmo instante finalizam uma vez só
	g.pick_teams()
	g.sel_phase = "lock"
	g.sel_t = 0.0
	g.sfx.play("lockin")


static func skin_opcoes(g) -> Array:
	return FASE.opcoes(g, g.my_cls)


## Contexto da fase de skin nesta tela: splash cobre a tela visível inteira
## (screen_rect inclui as laterais do 16:9), composição no quadro 1920x1080
## deslocada para a direita porque equipe e poção ocupam a esquerda.
static func fase_ctx(g, mp: Vector2) -> Dictionary:
	var tela: Rect2 = g.screen_rect() if g.has_method("screen_rect") else Rect2(0, 0, 960, 600)
	var k := minf(tela.size.x / 1920.0, tela.size.y / 1080.0)
	var origem := tela.position + (tela.size - Vector2(1920.0, 1080.0) * k) * 0.5
	return {"canvas": g, "tela": tela, "origem": origem, "k": k, "cls": g.my_cls,
		"heroi_nome": str(g.BAL.get(g.my_cls, {}).get("heroi", g.my_cls)),
		"ops": skin_opcoes(g), "atual": FASE.atual(g, g.my_cls),
		"resta": maxf(0.0, FASE.tempo() - g.sel_t), "total": FASE.tempo(),
		"mouse": mp, "titulo": "ESCOLHA A SKIN", "titulo_pos": Vector2(382.0, 76.0),
		"titulo_tam": 52.0, "subtitulo": subtitulo_modo(g),
		"subtitulo_pos": Vector2(414.0, 112.0), "subtitulo_tam": 22.0,
		"centro_x": 1140.0, "confirmar_x": 1140.0, "carrossel_largura": 860.0,
		"rotulo_confirmar": "JOGAR", "rotulo_aguardando": "AGUARDANDO"}


static func skin_confirm_rect() -> Rect2:
	return Rect2(470.0, 524.0, 200.0, 42.0)


static func skin_rect(i: int, total: int) -> Rect2:
	var w := 116.0
	var x := 570.0 - (w * total + 10.0 * (total - 1)) * 0.5 + i * (w + 10.0)
	return Rect2(x, 426.0, w, 71.0)


static func update(g, dt: float) -> void:
	if g.sel_phase == "skin":
		var resta_antes: float = FASE.tempo() - float(g.sel_t)
		g.sel_t += dt
		var resta: float = FASE.tempo() - float(g.sel_t)
		if resta > 0.0 and resta <= 3.0 and ceili(resta) != ceili(resta_antes):
			g.sfx.play("click", -10.0, 1.5 if resta <= 1.0 else 1.25)
		if g.sel_t >= FASE.tempo():
			confirmar_skin(g)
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
	if g.sel_phase == "skin":
		# preparação continua clicável na fase, o resto é da fase de skin
		if pocao_rect("cura").has_point(mp):
			SP.escolher(g, "cura")
			return
		if pocao_rect("escudo").has_point(mp):
			SP.escolher(g, "escudo")
			return
		var ctx := fase_ctx(g, mp)
		executar_fase(g, ctx, FASE.clicar(ctx, mp))
		return
	for i in range(3):
		if bloco_modo_bots_visivel() and mode_rect(i).has_point(mp) and g.sel_phase == "pick":
			g.modo3d = true
			g.mode = MODES[i]
			ASC_BOTS.aplicar(g)
			g.sfx.play("click")
	for i in range(3):
		if bloco_modo_bots_visivel() and diff_rect(i).has_point(mp):
			g.diff = i
			g.sfx.play("click")
	if grade_max_scroll(g) > 0 and grade_scrollbar_rect(g).grow_individual(6, 0, 6, 0).has_point(mp):
		var th := grade_scrollbar_thumb(g)
		if th.grow_individual(6, 0, 6, 0).has_point(mp):
			arrastando_barra = true
			arrasto_desloc = mp.y - th.position.y
		elif mp.y < th.position.y:
			rolar_grade(g, -1)
		elif mp.y > th.end.y:
			rolar_grade(g, 1)
		return   # a barra manda no clique dela, sem cair na seta nem no card
	var lista := na_grade(g)
	for i in range(lista.size() + 1):
		if card_na_area(g, i) and card_rect(g, i).has_point(mp):
			if i < lista.size():
				choose(g, str(lista[i]))
			else:
				aleatorio(g)
			break
	for i in range(funcoes(g).size() + 1):
		if chip_rect(g, i).has_point(mp):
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
	for i in range(2):
		if seta_visivel(i) and arrow_rect(i).has_point(mp):
			cycle(g, -1 if i == 0 else 1)
	if logout_rect().has_point(mp) and g.sel_phase == "pick":
		g.go_hub()
	elif ready_rect().has_point(mp):
		lock_in(g)


## Executa a ação que a fase devolveu, na finalização que já existia aqui.
static func executar_fase(g, ctx: Dictionary, acao: Dictionary) -> void:
	match str(acao.get("acao", "")):
		"escolher", "bloqueada":
			var ops: Array = ctx.get("ops", [])
			var i := int(acao.get("indice", -1))
			if i >= 0 and i < ops.size():
				FASE.escolher(g, g.my_cls, ops[i])
		"confirmar":
			confirmar_skin(g)
		"rolar":
			g.sfx.play("click", -8.0, 1.2)


static func key(g, code: int) -> void:
	if g.sel_phase == "skin":
		if code == KEY_F:
			SP.trocar(g)
			return
		var ctx := fase_ctx(g, g.get_global_mouse_position())
		executar_fase(g, ctx, FASE.tecla(ctx, code))
		return
	match code:
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9:
			var i := code - KEY_1
			var lista := na_grade(g)   # o número é o da carta que está na tela
			if i < lista.size():
				choose(g, str(lista[i]))
			elif i == lista.size():
				aleatorio(g)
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
		KEY_M:
			if not bloco_modo_bots_visivel():
				return
			g.modo3d = true
			g.mode = "3x3" if g.mode == "1x1" else ("ffa" if g.mode == "3x3" else "1x1")
			ASC_BOTS.aplicar(g)
			g.sfx.play("click")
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


static func fmt(v) -> String:
	var f := float(v)
	if absf(f - roundf(f)) < 0.001:
		return str(int(roundf(f)))
	return ("%.2f" % f).rstrip("0").replace(".", ",")


static func skill_numbers(S: Dictionary) -> String:
	var parts: Array = []
	var names := {"dano": "Dano", "dano_final": "Golpe final", "dano_carregado": "Carregado", "recarga": "Recarga",
		"alcance": "Alcance", "raio": "Raio", "velocidade": "Velocidade", "duracao": "Duração", "atordoa": "Atordoa",
		"perfura": "Perfura", "quica": "Quica", "salta": "Salta", "quantidade": "Tiros", "frio": "Frio", "prende": "Prende"}
	for k in names:
		if S.has(k) and float(S[k]) != 0.0:
			var v: String = fmt(S[k])
			if k in ["recarga", "duracao", "atordoa", "prende"]:
				v += " s"
			if k == "perfura" and int(S[k]) >= 99:
				v = "todos"
			parts.append("%s %s" % [names[k], v])
		if parts.size() >= 5:
			break
	return "  ·  ".join(parts)


# ---------------------------------------------------------------- desenho
# fundo escuro com grade de pontos e brilho de uma cor (também usado na hub)
static func bg(g, col: Color) -> void:
	# a ilha da arena bem escura ao fundo, brilho da cor do herói e brasas subindo
	g.draw_bg(0.82)
	for k in range(6):
		g.draw_circle(Vector2(260, 360), 330.0 - k * 50.0, Color(col.r, col.g, col.b, 0.02 + k * 0.007))
	g.draw_polygon(PackedVector2Array([Vector2(-400, -300), Vector2(1360, -300), Vector2(1360, 90), Vector2(-400, 90)]),
		PackedColorArray([Color(0.02, 0.02, 0.03, 0.85), Color(0.02, 0.02, 0.03, 0.85), Color(0.02, 0.02, 0.03, 0.0), Color(0.02, 0.02, 0.03, 0.0)]))
	g.draw_line(Vector2(0, 84), Vector2(960, 84), Color(GOLD_LINE, 0.25), 1.0)
	UI.embers(g, Time.get_ticks_msec() / 1000.0, 30)


const GOLD_LINE := Color(0.94, 0.7, 0.29)


static func logo(g) -> void:
	if g.marca_tex != null:
		g.draw_texture(g.marca_tex, Vector2(14, 4))
		return
	var lg := PackedVector2Array([Vector2(24, 18), Vector2(150, 18), Vector2(142, 56), Vector2(16, 56)])
	g.draw_colored_polygon(lg, Color.WHITE)
	g.draw_polyline(lg + PackedVector2Array([lg[0]]), INK, 3.0)
	UI.text(g, "ARENA", Vector2(16, 47), 28, INK, HORIZONTAL_ALIGNMENT_CENTER, 134.0)
	g.draw_rect(Rect2(40, 54, 92, 12), Color(0.2, 0.75, 0.35))
	UI.text(g, "PVP", Vector2(40, 64), 9, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 92.0)


const CREAM := Color(0.98, 0.93, 0.8)          # títulos e barras cheias
const TEAL := Color(0.3, 0.83, 0.85)           # faixa e molduras (cor do Santuário)
const DEEP := Color(0.025, 0.075, 0.09)        # fundo da parte de baixo
const STAT_PT := ["VIDA", "VELOCIDADE", "DANO", "ALCANCE"]


# Layout (960 x 600), igual à seleção da sala:
#   topo: logo, ESCOLHA SEU HERÓI e subtitulo do modo ja escolhido (sem bloco de modo e bots)
#   esquerda: SUA EQUIPE (você e os bots, revelados ao confirmar) e VOLTAR
#   centro: filtro por função, grade de cartas 4 por 2, como jogar + habilidade, poção e CONFIRMAR
#   direita: herói em destaque com nome, função, tags e as 5 habilidades
const CIANO := Color(0.3, 0.89, 1.0)
const PAINEL := Color(0.016, 0.045, 0.14, 0.88)


static func painel(g, r: Rect2, borda := Color(0.91, 0.75, 0.42, 0.55)) -> void:
	g.draw_rect(r, PAINEL)
	g.draw_rect(r, borda, false, 1.5)
	g.draw_rect(r.grow(-2.0), Color(CIANO, 0.14), false, 1.0)


static func draw(g) -> void:
	var t: float = Time.get_ticks_msec() / 1000.0
	var cls: String = g.my_cls
	var col: Color = UI.CLS_COL[cls]
	var data: Dictionary = g.BAL.get(cls, {})
	var mp: Vector2 = g.get_global_mouse_position()
	if g.sel_phase == "skin":
		draw_fase_skin(g, cls, col, mp)
		return
	g.draw_bg(0.55)
	g.draw_rect(Rect2(-400, -300, 1760, 1200), Color(0.01, 0.03, 0.12, 0.35))
	for k in range(6):
		g.draw_circle(Vector2(780, 240), 250.0 - k * 36.0, Color(col.r, col.g, col.b, 0.02 + k * 0.008))
	UI.embers(g, t, 20)
	draw_top(g, mp)
	draw_team(g, cls)
	draw_chips(g, mp)
	draw_roster(g, cls, mp)
	draw_grade_scrollbar(g, mp)
	draw_skill_info(g, cls, col, data, mp)
	draw_hero_art(g, cls, col, t)
	draw_identity(g, cls, col, data)
	draw_band(g, cls, col, mp)
	draw_ready(g, mp, t)
	if g.bal_err != "":
		UI.text(g, g.bal_err, Vector2(0, 74), 11, Color(1, 0.5, 0.45), HORIZONTAL_ALIGNMENT_CENTER, 960.0, true)


static func draw_top(g, mp: Vector2) -> void:
	g.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(960, 0), Vector2(960, 76), Vector2(0, 76)]),
		PackedColorArray([Color(0.01, 0.03, 0.1, 0.95), Color(0.01, 0.03, 0.1, 0.95), Color(0.01, 0.03, 0.1, 0.0), Color(0.01, 0.03, 0.1, 0.0)]))
	logo(g)
	UI.title(g, "ESCOLHA SEU HERÓI", Vector2(176, 42), 32, CREAM, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	UI.text(g, subtitulo_modo(g), Vector2(178, 62), 12, Color(0.7, 0.85, 0.95))
	if not bloco_modo_bots_visivel():
		return   # topo direito limpo, sem elemento substituto
	for i in range(3):
		var r := mode_rect(i)
		var on: bool = g.mode == MODES[i]
		var hov := r.has_point(mp)
		UI.hov(g, r, hov)
		g.draw_rect(r, Color(0.07, 0.23, 0.62) if on else (Color(0.05, 0.12, 0.3) if hov else Color(0.02, 0.05, 0.16, 0.9)))
		g.draw_rect(r, CIANO if on else Color(GOLD, 0.45), false, 1.5)
		UI.title(g, MODE_LABELS[i], Vector2(r.position.x, r.position.y + 21), 12 if i == 2 else 16,
			CREAM if on else Color(0.8, 0.88, 0.95), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	UI.text(g, "BOTS", Vector2(632, 62), 11, Color(0.7, 0.85, 0.95))
	for i in range(3):
		var r := diff_rect(i)
		var on: bool = g.diff == i
		g.draw_rect(r, Color(0.25, 0.2, 0.08) if on else Color(0.02, 0.05, 0.16, 0.9))
		g.draw_rect(r, GOLD if on else Color(GOLD, 0.4), false, 1.0)
		UI.text(g, g.DIFF_NAMES[i], Vector2(r.position.x, r.position.y + 16), 13, GOLD if on else CREAM, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)


# esquerda: você e os aliados (bots revelados na roleta do confirmar), igual à coluna da sala
static func draw_team(g, cls: String, mostrar_voltar := true) -> void:
	var n: int = {"3x3": 3, "runas": 5}.get(g.mode, 1)
	var passo := 84 if n > 4 else 96
	# na fase de skin o painel encolhe até o último aliado, sem caixa vazia
	var altura_painel := 462.0 if mostrar_voltar else 44.0 + float(n) * float(passo)
	painel(g, Rect2(8, 80, 156, altura_painel))
	UI.title(g, "SUA EQUIPE", Vector2(20, 108), 17, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1.0, false)
	for i in range(n):
		var r := Rect2(16, 120 + i * passo, 140, passo - 8)
		var c2: String = cls
		var known := i == 0
		if i > 0 and g.sel_phase == "lock":
			var reveal: bool = g.sel_t > 0.45 + i * 0.3
			c2 = g.ally_cls[i - 1] if reveal and i - 1 < g.ally_cls.size() else g.ORDER[int(g.sel_t * 14.0 + i) % g.ORDER.size()]
			known = true
		painel(g, r, CIANO if i == 0 else Color(GOLD, 0.4))
		if known:
			UI.avatar_moldura(g, "", c2, Rect2(r.position + Vector2(6, 6), Vector2(46, 46)), str(g.prof.get("equip", {}).get("moldura", "")) if i == 0 else "")
			UI.text(g, str(g.BAL.get(c2, {}).get("heroi", c2)).to_upper(), r.position + Vector2(58, 26), 14, CREAM)
		else:
			g.draw_rect(Rect2(r.position + Vector2(6, 6), Vector2(46, 46)), Color(0.03, 0.06, 0.16))
			UI.title(g, "?", r.position + Vector2(6, 40), 26, Color(0.55, 0.65, 0.8), HORIZONTAL_ALIGNMENT_CENTER, 46.0, false)
			UI.text(g, "BOT", r.position + Vector2(58, 26), 14, CREAM)
		UI.text(g, g.acc_name if i == 0 else "escolhe no fim", r.position + Vector2(58, 44), 11, Color(0.7, 0.82, 0.95))
		var conf: bool = i == 0 and g.sel_phase in ["skin", "lock"]
		UI.text(g, "CONFIRMADO" if conf else "ESCOLHENDO", r.position + Vector2(8, passo - 18), 12,
			Color(0.45, 1.0, 0.6) if conf else GOLD)
	if not mostrar_voltar:
		return
	var lr := logout_rect()
	painel(g, lr, Color(GOLD, 0.5))
	UI.text(g, "< VOLTAR", Vector2(lr.position.x, lr.position.y + 22), 14, CREAM, HORIZONTAL_ALIGNMENT_CENTER, lr.size.x)


# um botão de símbolo por função; o nome aparece à direita da fileira
static func draw_chips(g, mp: Vector2) -> void:
	var ops: Array = [""] + funcoes(g)
	var nome := filtro
	for i in ops.size():
		var r := chip_rect(g, i)
		var hov := r.has_point(mp)
		UI.hov(g, r, hov)
		if hov:
			nome = ops[i]
		FF.desenhar_botao(g, ops[i], r, filtro == ops[i], hov, 1.5)
	var fim := chip_rect(g, ops.size() - 1)
	UI.text(g, "TODOS" if nome == "" else nome.to_upper(), Vector2(fim.end.x + 12.0, fim.position.y + 19.0), 14, CREAM)


# grade de cartas no centro: retrato grande, nome e função embaixo, número no canto
static func draw_roster(g, cls: String, mp: Vector2) -> void:
	grade_scroll = clampi(grade_scroll, 0, grade_max_scroll(g))
	var lista := na_grade(g)
	for i in range(lista.size() + 1):
		if not card_na_area(g, i):
			continue   # fora da area limitada: nao desenha, nao invade o COMO JOGAR
		var aleatorio: bool = i == lista.size()
		var c3: String = "" if aleatorio else str(lista[i])
		var r := card_rect(g, i)
		var sel: bool = not aleatorio and c3 == cls
		var hov := r.has_point(mp)
		UI.hov(g, r, hov)
		if sel:
			for n in 4:
				g.draw_rect(r.grow(6.0 - n * 1.5), Color(0.98, 0.8, 0.4, 0.05 + n * 0.03))
		painel(g, r, GOLD if sel else (CIANO if hov else Color(GOLD, 0.45)))
		var arte := Rect2(r.position + Vector2(3, 3), Vector2(r.size.x - 6, r.size.y - 40))
		if aleatorio:
			g.draw_rect(arte, Color(0.05, 0.1, 0.3))
			UI.title(g, "?", Vector2(arte.position.x, arte.get_center().y + 22), 54, CIANO,
				HORIZONTAL_ALIGNMENT_CENTER, arte.size.x, false)
		else:
			retrato_carta(g, c3, arte, 1.0)
		var nome: String = "ALEATÓRIO" if aleatorio else str(g.BAL.get(c3, {}).get("heroi", c3)).to_upper()
		UI.text(g, nome, Vector2(r.position.x, r.end.y - 22), 15, GOLD if sel else CREAM,
			HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
		var sub := "" if aleatorio else str(g.BAL.get(c3, {}).get("papel", "")).to_upper()
		if sub != "":
			UI.text(g, sub, Vector2(r.position.x, r.end.y - 7), 11, Color(0.7, 0.82, 0.95),
				HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
		var nb := Rect2(r.position + Vector2(4, 4), Vector2(17, 17))
		g.draw_rect(nb, Color(0.02, 0.05, 0.16, 0.85))
		g.draw_rect(nb, Color(GOLD, 0.6), false, 1.0)
		UI.text(g, str(i + 1), Vector2(nb.position.x, nb.end.y - 3), 12, CREAM,
			HORIZONTAL_ALIGNMENT_CENTER, nb.size.x)


static func draw_grade_scrollbar(g, mp: Vector2) -> void:
	if grade_max_scroll(g) <= 0:
		return
	var tr := grade_scrollbar_rect(g)
	g.draw_rect(tr, Color(0.02, 0.05, 0.16, 0.85))
	g.draw_rect(tr, Color(GOLD, 0.35), false, 1.0)
	var hov := tr.grow_individual(6, 0, 6, 0).has_point(mp)
	g.draw_rect(grade_scrollbar_thumb(g), GOLD if hov else Color(0.55, 0.45, 0.32))
	if grade_scroll > 0:
		UI.text(g, "^", Vector2(tr.position.x - 4.0, tr.position.y - 4.0), 12, GOLD, HORIZONTAL_ALIGNMENT_CENTER, 14.0)
	if grade_scroll < grade_max_scroll(g):
		UI.text(g, "v", Vector2(tr.position.x - 4.0, tr.end.y + 12.0), 12, GOLD, HORIZONTAL_ALIGNMENT_CENTER, 14.0)


## Retrato da carta: recorte do rosto da arte da seleção (assets/<classe>/selecao.png),
## mesmo recorte da tela da sala (data/selecao_layout.json -> retratos).
static var _retratos := {}
static func retrato_carta(g, cls: String, r: Rect2, alfa: float) -> void:
	var col: Color = UI.CLS_COL.get(cls, GOLD)
	g.draw_rect(r, Color(0.03, 0.06, 0.16, alfa))
	g.draw_circle(r.get_center(), r.size.x * 0.42, Color(col, 0.2 * alfa))
	var p := SPL.caminho_arte_padronizada(cls, "retrato") if SPL.tem_arte_padronizada(cls) else "res://assets/%s/selecao.png" % cls
	var tex: Texture2D = g.ui_tex(p) if g.has_method("ui_tex") else (load(p) if ResourceLoader.exists(p) else null)
	if tex == null:
		UI.portrait(g, cls, r, false, alfa)
		return
	if _retratos.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/selecao_layout.json"))
		_retratos = d.get("retratos", {}) if d is Dictionary else {}
	var rec: Array = _retratos.get(cls, [])
	var src := Rect2(tex.get_width() * 0.35, 0.0, tex.get_width() * 0.3, tex.get_width() * 0.3)
	if SPL.tem_arte_padronizada(cls):
		var rec_pad: Array = SPL.artes_padronizadas().get("recorte_retrato", [384, 360, 700])
		var lado_pad := float(rec_pad[2]) * float(tex.get_width()) / 768.0
		src = Rect2(float(rec_pad[0]) * float(tex.get_width()) / 768.0 - lado_pad * 0.5, float(rec_pad[1]) * float(tex.get_height()) / 768.0 - lado_pad * 0.5, lado_pad, lado_pad)
	elif rec.size() >= 3:
		var lado := float(rec[2])
		src = Rect2(float(rec[0]) - lado * 0.5, float(rec[1]) - lado * 0.5, lado, lado)
	var asp := r.size.x / r.size.y
	if asp < 1.0:
		src = Rect2(src.position.x + src.size.x * (1.0 - asp) * 0.5, src.position.y, src.size.x * asp, src.size.y)
	g.draw_texture_rect_region(tex, r, src, Color(1, 1, 1, alfa))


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


# embaixo da grade: como jogar e a habilidade escolhida com os números do balance.json.
# O texto empilha medido (título, frase, habilidade, descrição) e corta com reticências:
# frase longa nunca sobrepõe o nome da habilidade nem vaza do painel.
static func draw_skill_info(g, cls: String, col: Color, data: Dictionary, mp: Vector2) -> void:
	var info: Dictionary = solo().get("info", {})
	var r := Rect2(float(info.get("x", 176)), float(info.get("y", 378)),
		float(info.get("largura", 434)), float(info.get("altura", 122)))
	painel(g, r, Color(GOLD, 0.4))
	var f := UI.body_font()
	var margem := float(info.get("margem", 14))
	var largura := r.size.x - margem * 2.0 - (104.0 if cls == "aion" else 56.0)
	var x := r.position.x + margem
	var y := r.position.y + margem + float(info.get("titulo_tamanho", 15)) * 0.8
	UI.title(g, "COMO JOGAR", Vector2(x, y), int(info.get("titulo_tamanho", 15)), GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1.0, false)
	# passiva (6o icone da folha) e, no Aion, o C de trocar de forma
	var arte_p: Texture2D = UI.arte_passiva(g, cls)
	if arte_p != null:
		var rp := Rect2(r.end.x - 52.0, r.position.y + 8.0, 40.0, 40.0)
		g.draw_texture_rect(arte_p, rp, false)
		g.draw_rect(rp, UI.cor_predominante(cls), false, 1.5)
		UI.text(g, "PASSIVA", Vector2(rp.position.x - 14.0, rp.end.y + 12.0), 9, Color(0.72, 0.82, 0.95), HORIZONTAL_ALIGNMENT_CENTER, 68.0)
	if cls == "aion":
		var arte_f: Texture2D = UI.arte_forma(g, 0)
		if arte_f != null:
			var rf := Rect2(r.end.x - 100.0, r.position.y + 8.0, 40.0, 40.0)
			g.draw_texture_rect(arte_f, rf, false)
			g.draw_rect(rf, UI.cor_predominante(cls), false, 1.5)
			UI.text(g, "C · 2 KITS", Vector2(rf.position.x - 14.0, rf.end.y + 12.0), 9, Color(0.72, 0.82, 0.95), HORIZONTAL_ALIGNMENT_CENTER, 68.0)
	var frase_tam := int(info.get("frase_tamanho", 13))
	var frase := cortar_texto(f, UI.IDIOMA.t(str(data.get("frase", ""))), largura, frase_tam,
		int(info.get("frase_max_linhas", 2)))
	y += f.get_height(frase_tam) * 0.9
	if frase != "":
		g.draw_multiline_string(f, Vector2(x, y), frase, HORIZONTAL_ALIGNMENT_LEFT, largura, frase_tam, -1,
			Color(0.88, 0.92, 0.98))
		y += f.get_height(frase_tam) * float(linhas_texto(f, frase, largura, frase_tam) - 1)
	var show := shown_skill(g, mp)
	var sk: Dictionary = data.get("skills", {}).get(SK_KEYS[show], {})
	var skill_tam := int(info.get("skill_tamanho", 14))
	y += float(info.get("espaco_antes_skill", 8)) + f.get_height(skill_tam) * 0.9
	UI.text(g, "%s · %s" % [UI.key_name(g, show), str(sk.get("nome", "?")).to_upper()], Vector2(x, y), skill_tam, CIANO)
	var desc_tam := int(info.get("desc_tamanho", 13))
	var desc := cortar_texto(f, UI.CONTA.descricao(g, cls, SK_KEYS[show], sk), largura, desc_tam,
		int(info.get("desc_max_linhas", 2)))
	y += f.get_height(desc_tam) * 0.95
	if desc != "":
		g.draw_multiline_string(f, Vector2(x, y), desc, HORIZONTAL_ALIGNMENT_LEFT, largura, desc_tam, -1,
			Color(0.78, 0.86, 0.95))


# quadro do boneco exposto: sempre o mesmo, sem troca de arte com o tempo.
# A pose de ataque automatica a cada 4 s saiu em 18/12/2026 porque no Aion
# ela era outra arte, dourada e de outra silhueta, e a troca seca lia como
# bug de flicker no GIF da prova. Vale para os 9 herois.
static func frame_destaque(g, cls: String) -> String:
	var idl = g.FR[cls]["idle"]
	return str(idl[0]) if idl is Array and not idl.is_empty() else str(idl)


# o herói grande do destaque, à direita, estavel o tempo todo, so com a
# flutuacao sutil do pe e o pop de entrada ao trocar de heroi
static func draw_hero_art(g, cls: String, col: Color, t: float) -> void:
	var pop := SPL.back_out(g.sel_anim / 0.35)
	var frame := frame_destaque(g, cls)
	var dest: Dictionary = solo().get("destaque", {})
	var altura_arte := float(dest.get("altura_arte", 290))
	var h: float = (altura_arte + 10.0) * pop
	var cx := float(dest.get("centro_x", 788))
	var pe := float(dest.get("pe_y", 392))
	var foot := pe + sin(t * 2.2) * 3.0
	g.draw_set_transform(Vector2(cx, pe), 0.0, Vector2(1.0, 0.2))
	g.draw_circle(Vector2.ZERO, 118.0, Color(0, 0, 0, 0.45))
	g.draw_arc(Vector2.ZERO, 132.0, 0.0, TAU, 64, Color(GOLD, 0.65), 2.5)
	g.draw_arc(Vector2.ZERO, 120.0, 0.0, TAU, 64, Color(col, 0.5), 1.5)
	g.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if pop > 0.01:
		var fl := maxf(0.0, 1.0 - g.sel_anim / 0.2)
		if not SPL.draw_rework(g, cls, cx, foot, altura_arte * pop, false, 1.0, fl):
			var glow := Color(col.r * 1.5, col.g * 1.5, col.b * 1.5, 0.5)
			for d in [Vector2(-4, 0), Vector2(4, 0), Vector2(0, -4), Vector2(0, 4)]:
				g.draw_spr(cls, frame, cx + d.x, foot + d.y, h, false, glow)
			g.draw_spr(cls, frame, cx, foot, h, false, Color.WHITE)
			if fl > 0.0:
				g.draw_spr(cls, frame, cx, foot, h, false, Color(3, 3, 3, fl))
	for i in range(2):
		if not seta_visivel(i):
			continue
		var r := arrow_rect(i)
		var c := r.get_center()
		var s := -1.0 if i == 0 else 1.0
		var ac := CREAM if r.has_point(mp_of(g)) else Color(0.6, 0.78, 0.9, 0.8)
		g.draw_polyline(PackedVector2Array([c + Vector2(-7 * s, -20), c + Vector2(9 * s, 0), c + Vector2(-7 * s, 20)]), Color(0, 0, 0, 0.6), 8.0)
		g.draw_polyline(PackedVector2Array([c + Vector2(-7 * s, -20), c + Vector2(9 * s, 0), c + Vector2(-7 * s, 20)]), ac, 4.0)


static func painted_art(g, cls: String) -> Texture2D:
	return SPL.arte_rework(g, cls)


static func mp_of(g) -> Vector2:
	return g.get_global_mouse_position()


# nome enorme do destaque, função, classe, dificuldade e título
static func draw_identity(g, cls: String, col: Color, data: Dictionary) -> void:
	var slide := SPL.ease_out(g.sel_anim / 0.3)
	var hero: String = str(data.get("heroi", cls)).to_upper()
	UI.title(g, hero, Vector2(624, 436), 44, Color(GOLD, slide), HORIZONTAL_ALIGNMENT_CENTER, 328.0, true)
	var dif := int(data.get("dificuldade", 1))
	var estrelas := "dificuldade %d/3" % dif
	var papel_txt := str(data.get("papel", "")).to_upper()
	var classe_txt := str(data.get("nome", "")).to_upper()
	var sub := papel_txt + "  ·  " + estrelas if papel_txt == classe_txt else "%s  ·  %s  ·  %s" % [papel_txt, classe_txt, estrelas]
	UI.text(g, sub, Vector2(624, 458), 15, Color(col.lightened(0.4), slide), HORIZONTAL_ALIGNMENT_CENTER, 328.0)
	var titulo := str(data.get("titulo", ""))
	if titulo != "":
		UI.text(g, "%s, %s" % [str(data.get("heroi", cls)), titulo], Vector2(624, 476), 13,
			Color(0.72, 0.82, 0.95, slide), HORIZONTAL_ALIGNMENT_CENTER, 328.0)


# fileira das 5 habilidades do destaque + poção ao lado do CONFIRMAR
static func draw_band(g, cls: String, col: Color, mp: Vector2) -> void:
	var show := shown_skill(g, mp)
	for i in range(5):
		var r := skill_rect(i)
		var on := i == show
		var top := Color(col.r * 0.55, col.g * 0.55, col.b * 0.55) if on else Color(col.r * 0.32, col.g * 0.32, col.b * 0.32)
		UI.panel_bg(g, r, top, Color(col.r * 0.14, col.g * 0.14, col.b * 0.14))
		var arte: Texture2D = g.ui_tex("res://assets/ui/skills/%s_%s.png" % [cls, SK_KEYS[i]])
		if arte == null and SK_ICONES.has(cls):
			arte = CARTAS.arte_carta(str(SK_ICONES[cls][i]))
		if arte == null:
			arte = UI.arte_skill(g, cls, i)   # ícone pintado, o mesmo da barra de skills
		if arte != null:
			g.draw_texture_rect(arte, r.grow(-3.0), false, Color.WHITE if on else Color(0.82, 0.82, 0.86))
		else:
			UI.icon(g, i, r.get_center(), col.lightened(0.45) if on else col.lightened(0.1))
		g.draw_rect(r, UI.cor_predominante(cls) if on else Color(UI.cor_predominante(cls), 0.55), false, 2.5 if on else 1.5)
		var kw := 16.0 if i < 4 else maxf(30.0, UI.body_font().get_string_size(UI.key_name(g, i), HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 8.0)
		var kb := Rect2(r.end.x - kw, r.end.y - 13, kw, 13)
		g.draw_rect(kb, Color(0, 0, 0, 0.75))
		UI.text(g, UI.key_name(g, i), Vector2(kb.position.x, kb.end.y - 2), 11, CREAM, HORIZONTAL_ALIGNMENT_CENTER, kw)
	draw_pocao(g, mp)


## Placas de poção, a preparação que continua visível e clicável na fase de skin.
static func draw_pocao(g, mp: Vector2) -> void:
	for tipo in SP.TIPOS:
		var mr := pocao_rect(tipo)
		var hov := mr.has_point(mp)
		UI.hov(g, mr, hov)
		SP.desenhar_placa(g, g, tipo, mr, hov, UI.title_font(), UI.body_font())
	UI.text(g, SP.dica(g), Vector2(pocao_rect("cura").position.x, pocao_rect("cura").end.y + 12.0), 10, Color(0.72, 0.82, 0.95))


static func shown_skill(g, mp: Vector2) -> int:
	for i in range(5):
		if skill_rect(i).has_point(mp):
			return i
	return g.sel_skill


static func draw_ready(g, mp: Vector2, t: float) -> void:
	var rr := ready_rect()
	var locking: bool = g.sel_phase == "lock"
	var pulse := 0.5 + 0.5 * sin(t * 5.0)
	var bp := PackedVector2Array([rr.position + Vector2(14, 0), Vector2(rr.end.x, rr.position.y),
		rr.end - Vector2(14, 0), Vector2(rr.position.x, rr.end.y)])
	g.draw_colored_polygon(bp, GOLD.lightened(0.15 * pulse) if not locking else Color(0.3, 0.8, 0.45))
	g.draw_polyline(bp + PackedVector2Array([bp[0]]), CREAM if rr.has_point(mp) else INK, 3.0)
	var lbl := "CONFIRMAR" if not locking else ("BUSCANDO" + ".".repeat(1 + int(g.sel_t * 6.0) % 3))
	UI.title(g, lbl, Vector2(rr.position.x, rr.position.y + 38), 23, INK, HORIZONTAL_ALIGNMENT_CENTER, rr.size.x, false)


static func lore_lines(g, cls: String) -> Array:
	if g.dicas_data.is_empty():
		var f := FileAccess.open("res://data/dicas.json", FileAccess.READ)
		if f != null:
			var d = JSON.parse_string(f.get_as_text())
			if d is Dictionary:
				g.dicas_data = d
	return g.dicas_data.get("lore", {}).get(cls, [])

## Fase de skin: apresentação cinematográfica na própria seleção. A splash
## cobre a tela, equipe e poção da tela solo continuam por cima e clicáveis,
## só a grade de heróis dá lugar aos cartões de skin.
static func draw_fase_skin(g, cls: String, col: Color, mp: Vector2) -> void:
	var ctx := fase_ctx(g, mp)
	FASE.desenhar_fundo(ctx)
	logo(g)
	draw_team(g, cls, false)
	draw_pocao(g, mp)
	FASE.desenhar_frente(ctx)
