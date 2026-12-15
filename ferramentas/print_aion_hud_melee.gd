extends SceneTree
# Prova do HUD da tecla C do Aion e do kit melee do Ponteiro: forma atual
# (círculos do Tecelão, espada do Ponteiro), recarga de 6 s em preto e branco
# com varredura e segundos, retorno com flash e pop, tooltip da tecla C e os
# ícones do kit Ponteiro. Usa interface/ui.gd de verdade (slot e skill_tip).
# Uso: xvfb-run godot --path . --resolution 1280x720 -s res://ferramentas/print_aion_hud_melee.gd -- <pasta>

const UI := preload("res://interface/ui.gd")


class Lutador:
	extends RefCounted
	var cls := "aion"
	var cd := {"b": 0.0, "q": 0.0, "e": 0.0, "r": 0.0, "s": 0.0, "p": 0.0, "f": 0.0}
	var blk := false
	var ult := 100.0
	var pocao_tipo := "cura"
	var aion_forma := 0
	var chg_t := {}
	var cards: Array = []


class Tela:
	extends Control
	var CLS := {"aion": {"q": 4.5, "e": 10.0, "s": 10.0, "keys": ["Ponteiro", "Corte do Segundo", "Bolha de Duração", "Fim das Eras", "Passo Anterior"]}}
	var BAL: Dictionary = {}
	var settings := {}
	var fase := 0   # 0 tecelão pronta, 1 ponteiro recarga, 2 quase pronta, 3 pronta flash, 4 tooltip C

	func _init() -> void:
		BAL = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))

	func sk(_m, k: String) -> Dictionary:
		return BAL.get("aion", {}).get("skills", {}).get(k, {})

	func ult_ready(m) -> bool:
		return m.ult >= 100.0

	func max_charges(_m, _k: String) -> int:
		return 1

	func charges(_m, _k: String) -> int:
		return 1

	func modv(_m, _k: String) -> float:
		return 0.0

	func screen_rect() -> Rect2:
		return Rect2(0, 0, 960, 540)

	func ui_tex(caminho: String) -> Texture2D:
		return load(caminho) if ResourceLoader.exists(caminho) else null

	func _lutador(forma: int, recarga_f: float) -> Lutador:
		var m := Lutador.new()
		m.aion_forma = forma
		m.cd["f"] = recarga_f
		return m

	func _fileira(m, y: float, escala: float) -> void:
		# mesma ordem do HUD real: poção, tecla C, básico, Q, E, R, SHIFT
		var ordem := [5, 6, 0, 1, 2, 3, 4]
		for j in range(ordem.size()):
			UI.slot(self, m, ordem[j], Vector2(300.0 + float(j) * 60.0 * escala, y), 21.0 * escala, true)

	func _draw() -> void:
		draw_rect(Rect2(0, 0, 960, 540), Color(0.035, 0.055, 0.11))
		draw_circle(Vector2(860, 40), 220.0, Color(0.10, 0.08, 0.03, 0.6))
		UI.title(self, "AION, TECLA C NO HUD E MELEE DO PONTEIRO", Vector2(36, 42), 26, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 800.0)
		var estados := [
			"TECELÃO DAS ERAS PRONTA: CÍRCULOS, MOLDURA DOURADA",
			"PONTEIRO DO OCASO, RECARGA 4,2 s: PRETO E BRANCO COM VARREDURA",
			"RECARGA 1,1 s: SEGUNDOS NA TELA",
			"PRONTA DE NOVO: COR VOLTA COM FLASH E POP",
			"TOOLTIP DA TECLA C: OS DOIS KITS RESUMIDOS",
		]
		UI.text(self, estados[fase], Vector2(38, 68), 15, Color(0.98, 0.85, 0.45))
		# fileira grande do estado atual
		var forma := 0 if fase == 0 else 1
		var recarga: float = [0.0, 4.2, 1.1, 0.0, 0.0][fase]
		_fileira(_lutador(forma, recarga), 150.0, 1.25)
		UI.text(self, "poção, C da forma, básico, Q, E, R e SHIFT, na ordem do HUD real", Vector2(300, 208), 13, Color(0.75, 0.8, 0.92))
		# as duas formas lado a lado, tamanho real do HUD
		UI.text(self, "Tecelão (círculos)", Vector2(120, 262), 15, Color.WHITE)
		UI.slot(self, _lutador(0, 0.0), 6, Vector2(170, 300), 19.0, true)
		UI.text(self, "Ponteiro (espada)", Vector2(300, 262), 15, Color.WHITE)
		UI.slot(self, _lutador(1, 0.0), 6, Vector2(350, 300), 19.0, true)
		UI.text(self, "Em recarga", Vector2(470, 262), 15, Color.WHITE)
		UI.slot(self, _lutador(1, 3.4), 6, Vector2(510, 300), 19.0, true)
		UI.text(self, "Arte das formas troca em data/icones_hud.json, campo arte. Sem arte, símbolo vetor de reserva.", Vector2(120, 360), 14, Color(0.82, 0.86, 0.96))
		# kit melee do Ponteiro com os números do balance.json
		UI.title(self, "PONTEIRO AGRESSIVO", Vector2(36, 410), 20, Color(0.98, 0.85, 0.45))
		var kit := _lutador(1, 0.0)
		for j in range(4):
			UI.slot(self, kit, j, Vector2(90.0 + float(j) * 150.0, 462.0), 24.0, true)
		var rotulos := ["combo 75, +14 por acerto,\navanço a cada golpe", "Q dash 6 m cortando\natravessando, 120", "E bolha ofensiva\nlenta, 12 a cada 0,5 s", "R 7 ponteiros\ncomo lanças, 70"]
		for j in range(4):
			draw_multiline_string(ThemeDB.fallback_font, Vector2(48.0 + float(j) * 150.0, 512.0), rotulos[j], HORIZONTAL_ALIGNMENT_LEFT, 145.0, 13, -1, Color(0.88, 0.9, 0.97))
		draw_multiline_string(ThemeDB.fallback_font, Vector2(650, 448), "Vida 950 nas duas formas:\nTecelão seguro de longe,\nPonteiro forte mas exposto.\nRecarga da troca: 6 s.", HORIZONTAL_ALIGNMENT_LEFT, 280.0, 14, -1, Color(0.82, 0.86, 0.96))
		if fase == 4:
			UI.skill_tip(self, "aion", 6, Vector2(690, 300), _lutador(1, 0.0))


var tela: Tela
var out := "user://prints-aion-hud-melee"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	tela = Tela.new()
	tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(tela)
	_rodar()


func _salvar(nome: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(nome + ".png"))
	print("print: ", nome)


func _rodar() -> void:
	# sequência da recarga para o GIF: pronta, preto e branco descendo, flash e pop
	var nomes := ["01_tecelao_pronta", "02_ponteiro_recarga", "03_recarga_quase", "04_pronta_flash_pop", "05_tooltip_tecla_c"]
	for i in range(5):
		tela.fase = i
		tela.queue_redraw()
		await process_frame
		await _salvar(nomes[i])
		if i == 3:
			# quadros do pop logo depois do retorno
			for j in range(4):
				await create_timer(0.07).timeout
				tela.queue_redraw()
				await process_frame
				await _salvar("04b_pop_%d" % j)
	quit(0)
