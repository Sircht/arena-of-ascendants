extends SceneTree
# Prova dos icones simples de vetor do HUD: todos os herois, cooldown preto e
# branco com varredura e retorno com flash e pop. Salva quadros PNG na pasta dada.
# Uso: godot --path . --resolution 1280x720 -s res://ferramentas/print_icones_vetor_hud.gd -- <pasta>

const UI := preload("res://interface/ui.gd")
const HEROIS := ["war", "arc", "mag", "dk", "brom", "ves", "aion"]


class Lutador:
	extends RefCounted
	var cls := "ves"
	var cd := {"b": 0.0, "q": 0.0, "e": 0.0, "r": 0.0, "s": 0.0, "p": 0.0}
	var blk := false
	var ult := 100.0
	var pocao_tipo := "cura"
	var aion_forma := 0
	var chg_t := {}


class Tela:
	extends Control
	var CLS := {}
	var BAL := {"pocao": {"recarga": 40.0}}
	var settings := {}
	var fase := 0.0

	func _init() -> void:
		for cls in HEROIS:
			CLS[cls] = {"q": 6.0, "e": 6.0, "s": 6.0, "keys": ["M1", "Q", "E", "R", "SHIFT"]}

	func sk(_m, _k: String) -> Dictionary:
		return {"recarga": 6.0}

	func ult_ready(m) -> bool:
		return m.ult >= 100.0

	func max_charges(_m, _k: String) -> int:
		return 1

	func charges(_m, _k: String) -> int:
		return 1

	func modv(_m, _k: String) -> float:
		return 0.0

	func _lutador(cls: String, pronto: bool) -> Lutador:
		var m := Lutador.new()
		m.cls = cls
		if not pronto:
			m.cd = {"b": 0.25, "q": 3.6, "e": 5.1, "r": 18.0, "s": 1.8, "p": 12.0}
			m.ult = 64.0
		return m

	func _draw() -> void:
		draw_rect(Rect2(0, 0, 960, 540), Color(0.035, 0.055, 0.11))
		draw_circle(Vector2(820, 60), 210.0, Color(0.08, 0.13, 0.28, 0.55))
		draw_circle(Vector2(80, 520), 230.0, Color(0.16, 0.07, 0.2, 0.5))
		UI.title(self, "ÍCONES DE SKILL, VETOR SIMPLES", Vector2(36, 40), 27, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 620.0)
		UI.text(self, "Moldura na cor predominante do herói. Cooldown preto e branco com varredura.", Vector2(38, 64), 15, Color(0.82, 0.86, 0.96))
		for linha in range(HEROIS.size()):
			var cls: String = HEROIS[linha]
			var y := 102.0 + linha * 54.0
			var nome := str(UI.heroi_icones(cls).get("nome", cls))
			UI.text(self, nome, Vector2(38, y + 5.0), 17, UI.cor_predominante(cls).lightened(0.35))
			var m := _lutador(cls, true)
			for idx in range(5):
				UI.slot(self, m, idx, Vector2(152.0 + idx * 54.0, y), 21.0, true)
		# HUD grande animada: varredura do cooldown e retorno com flash e pop.
		draw_rect(Rect2(452, 88, 480, 390), Color(0.02, 0.03, 0.07, 0.72))
		draw_rect(Rect2(452, 88, 480, 390), Color(0.94, 0.7, 0.29, 0.65), false, 2.0)
		UI.title(self, "VESPER NO HUD", Vector2(482, 126), 24, Color.WHITE)
		var estado := "PRONTA, COR VOLTA COM FLASH E POP" if fase >= 1.0 else "COOLDOWN, PRETO E BRANCO COM VARREDURA"
		UI.text(self, estado, Vector2(482, 152), 15, Color(0.85, 0.9, 1.0))
		var ves := Lutador.new()
		if fase < 1.0:
			var restante := lerpf(4.8, 0.15, fase)
			ves.cd = {"b": 0.0, "q": restante, "e": restante * 1.25, "r": 0.0, "s": restante * 0.55, "p": restante * 2.0}
			ves.ult = lerpf(58.0, 96.0, fase)
		for idx in range(5):
			UI.slot(self, ves, idx, Vector2(512.0 + idx * 88.0, 248.0), 35.0, true)
		UI.slot(self, ves, 5, Vector2(512.0, 378.0), 28.0, true)
		UI.text(self, "Poção segue a mesma regra de cooldown.", Vector2(556, 386), 15, Color(0.82, 0.86, 0.96))
		UI.text(self, "Cores e símbolos: data/icones_hud.json", Vector2(38, 522), 14, Color(0.72, 0.76, 0.88))


var tela: Tela
var out := "user://prints-icones-vetor-hud"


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
	var img: Image = root.get_texture().get_image()
	img.save_png(out.path_join(nome + ".png"))
	print("print: ", out.path_join(nome + ".png"))


func _rodar() -> void:
	# 18 quadros de cooldown, depois quadros reais do flash e do pop.
	for i in range(30):
		tela.fase = float(i) / 17.0 if i < 18 else 1.0
		tela.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		_salvar("quadro_%02d" % i)
		if i >= 18:
			await create_timer(0.055).timeout
	quit(0)
