extends SceneTree
# Prova do tooltip sem emoji: símbolos PNG próprios inline na fórmula.
const UI := preload("res://interface/ui.gd")

class Tela:
	extends Control
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 960, 540), Color(0.025, 0.02, 0.045))
		UI.title(self, "TOOLTIP SEM EMOJI", Vector2(40, 52), 30, Color.WHITE)
		UI.text(self, "Símbolos vetor próprios em PNG transparente, modulares em data/simbolos_atributos.json", Vector2(42, 80), 15, Color(0.82, 0.86, 0.96))
		var r := Rect2(70, 120, 430, 230)
		UI.panel_bg(self, r)
		draw_rect(r, UI.GOLD, false, 1.5)
		var rows := [
			["DANO", "120 + 30% [icone:fisico] + 35% [icone:magico] = 172,3 [icone:magico] mágico"],
			["PENETRA", "5 de penetração"],
			["RECARGA", "4,5 s"],
			["ALCANCE", "12 m"],
			["EFEITOS", "atravessa"],
			["CURA", "[icone:vida] 10% da vida + 20% [icone:fisico] = 240"],
		]
		UI.draw_skill_rows(self, rows, Vector2(92, 158), 386.0, Color(0.94, 0.7, 0.29))
		var nomes := [["fisico", "Físico"], ["magico", "Mágico"], ["defesa", "Defesa"], ["vida", "Vida"], ["velocidade", "Velocidade"], ["verdadeiro", "Verdadeiro"]]
		for i in range(nomes.size()):
			var x := 560.0 + float(i % 2) * 190.0
			var y := 150.0 + float(i / 2) * 92.0
			UI.simbolo(self, nomes[i][0], Vector2(x + 28, y), 54.0)
			UI.text(self, nomes[i][1], Vector2(x + 68, y + 6), 17, Color.WHITE)

var out := "/tmp/print-tooltip-simbolos"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var tela := Tela.new()
	tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(tela)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("print-tooltip-simbolos.png"))
	print("print: ", out.path_join("print-tooltip-simbolos.png"))
	quit(0)
