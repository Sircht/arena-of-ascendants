extends SceneTree
# Prova dos icones minimalistas do ChatGPT: todos os herois no HUD, cooldown
# preto e branco e Aion trocando de forma com C (icones dos dois kits).
# Uso: godot --path . --resolution 1280x720 -s res://ferramentas/print_icones_minimalistas.gd -- <pasta>

const UI := preload("res://interface/ui.gd")
const HEROIS := ["arc", "dk", "war", "brom", "mag", "ves", "aion"]


class Lutador:
	extends RefCounted
	var cls := "aion"
	var cd := {"b": 0.0, "q": 0.0, "e": 0.0, "r": 0.0, "s": 0.0, "p": 0.0, "f": 0.0}
	var blk := false
	var ult := 100.0
	var pocao_tipo := "cura"
	var aion_forma := 0
	var aion_areia := 3.0
	var chg_t := {}
	var cards := []
	var buff_dano_t := 0.0
	var buff_vel_t := 0.0
	var regen_t := 0.0
	var rage_t := 0.0
	var cold := 0.0


class Tela:
	extends Control
	var CLS := {}
	var BAL := {"pocao": {"recarga": 40.0}, "aion": {"skills": {"f": {"nome": "Trocar de Forma", "recarga": 5.0}}}}
	var settings := {}
	var fase := 0.0
	var _tex_cache := {}

	func _init() -> void:
		for cls in HEROIS:
			CLS[cls] = {"q": 6.0, "e": 6.0, "s": 6.0, "keys": ["M1", "Q", "E", "R", "ESPAÇO"]}

	func ui_tex(path: String) -> Texture2D:
		if not _tex_cache.has(path):
			var img := Image.load_from_file(ProjectSettings.globalize_path(path))
			_tex_cache[path] = ImageTexture.create_from_image(img) if img != null and not img.is_empty() else null
		return _tex_cache[path]

	func screen_rect() -> Rect2:
		return Rect2(0, 0, 960, 540)

	func sk(_m, k: String) -> Dictionary:
		return {"recarga": 5.0 if k == "f" else 6.0, "areia_max": 5.0}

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
			m.cd = {"b": 0.25, "q": 3.6, "e": 5.1, "r": 18.0, "s": 1.8, "p": 12.0, "f": 3.0}
			m.ult = 64.0
		return m

	func _draw() -> void:
		draw_rect(Rect2(0, 0, 960, 540), Color(0.035, 0.055, 0.11))
		UI.title(self, "ÍCONES MINIMALISTAS DAS SKILLS", Vector2(36, 40), 27, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 700.0)
		UI.text(self, "Folhas do ChatGPT recortadas. Moldura na cor do herói, cooldown preto e branco.", Vector2(38, 64), 15, Color(0.82, 0.86, 0.96))
		for linha in range(HEROIS.size()):
			var cls: String = HEROIS[linha]
			var y := 104.0 + linha * 52.0
			UI.text(self, str(UI.heroi_icones(cls).get("nome", cls)), Vector2(38, y + 5.0), 17, UI.cor_predominante(cls).lightened(0.35))
			var m := _lutador(cls, linha % 2 == 0)
			if cls == "aion":
				m.aion_forma = 1 if fase >= 1.0 else 0
				m.cd["f"] = 2.5 if fase >= 1.0 and fase < 2.0 else 0.0
			for idx in range(5):
				UI.slot(self, m, idx, Vector2(152.0 + idx * 54.0, y), 21.0, true)
			# passiva e, no Aion, o C de trocar de forma
			var arte_p: Texture2D = UI.arte_passiva(self, cls, m.aion_forma if cls == "aion" else 0)
			if arte_p != null:
				draw_texture_rect(arte_p, Rect2(442.0, y - 19.0, 38.0, 38.0), false)
				draw_rect(Rect2(442.0, y - 19.0, 38.0, 38.0), UI.cor_predominante(cls), false, 1.5)
			if cls == "aion":
				UI.slot(self, m, 6, Vector2(512.0, y), 21.0, true)
		UI.text(self, "PASSIVA", Vector2(428, 88), 11, Color(0.72, 0.82, 0.95), HORIZONTAL_ALIGNMENT_CENTER, 66.0)
		# painel grande do Aion: forma atual, kit inteiro e C
		draw_rect(Rect2(560, 88, 368, 392), Color(0.02, 0.03, 0.07, 0.72))
		draw_rect(Rect2(560, 88, 368, 392), Color(0.94, 0.7, 0.29, 0.65), false, 2.0)
		var aion := Lutador.new()
		aion.aion_forma = 1 if fase >= 1.0 else 0
		aion.cd["f"] = 2.5 if fase >= 1.0 and fase < 2.0 else 0.0
		if fase >= 2.0:
			aion.cd = {"b": 0.0, "q": 0.0, "e": 0.0, "r": 0.0, "s": 0.0, "p": 0.0, "f": 0.0}
		UI.title(self, "AION, KIT DE ESPADA" if aion.aion_forma == 1 else "AION, KIT DE DISTÂNCIA", Vector2(588, 126), 24, Color.WHITE)
		UI.text(self, "C troca de forma, ícones trocam junto.", Vector2(588, 152), 15, Color(0.85, 0.9, 1.0))
		for idx in range(5):
			UI.slot(self, aion, idx, Vector2(612.0 + idx * 66.0, 228.0), 27.0, true)
		UI.slot(self, aion, 6, Vector2(744.0, 330.0), 30.0, true)
		UI.text(self, "C no HUD, recarga preto e branco.", Vector2(588, 408), 15, Color(0.82, 0.86, 0.96))
		UI.text(self, "Arquivos: assets/ui/skills/<herói>_<tecla>.png, cooldown _pb.", Vector2(38, 522), 14, Color(0.72, 0.76, 0.88))


var tela: Tela
var out := "user://prints-icones-minimalistas"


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
	# ranged, depois C (melee em recarga), depois pronta com flash e pop
	for i in range(24):
		tela.fase = 0.0 if i < 8 else (1.0 if i < 16 else 2.0)
		tela.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		_salvar("quadro_%02d" % i)
		await create_timer(0.05).timeout
	quit(0)
