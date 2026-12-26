extends SceneTree
# Fotos do seletor de poção e do frasco no HUD (interface/seletor_pocao.gd).
# Uso: godot --path . --resolution 1920x1080 -s res://ferramentas/print_pocoes.gd -- <pasta> <solo|sala|hud> [pt|en]

const UIS := preload("res://interface/ui_select.gd")
const UI := preload("res://interface/ui.gd")
const SP := preload("res://interface/seletor_pocao.gd")

var g
var pasta := "user://prints-pocoes"
var qual := "solo"
var lingua := "pt"
var n := 0


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	pasta = a[0] if a.size() > 0 else pasta
	qual = a[1] if a.size() > 1 else qual
	lingua = a[2] if a.size() > 2 else lingua
	DirAccess.make_dir_recursive_absolute(pasta)
	if qual == "hud":
		root.add_child(Hud.new())
		return
	g = load("res://main.tscn").instantiate()
	root.add_child(g)


func salvar(nome: String) -> void:
	root.get_texture().get_image().save_png(pasta.path_join("%s_%s.png" % [nome, lingua]))
	print("print: ", nome)


func _process(_dt: float) -> bool:
	n += 1
	if qual == "hud":
		if n == 5:
			salvar("hud")
		return n > 5
	match n:
		6:
			g.acc_name = "Jogador"
			UI.IDIOMA.definir(lingua)
			g.settings["idioma"] = lingua
			g.my_pocao = "cura"
			if qual == "solo":
				g.state = "menu"
				g.mode = "ffa"
				g.my_cls = "war"
				g.sel_anim = 1.0
				UIS.filtro = ""
			else:
				g.go_hub()
				g.lan_open = true
				g.net.host("Sala de teste", "")
		12:
			if qual == "sala":
				g.net.host_set_cfg({"modo": "caos", "tamanho": 1})
				g.net.host_bot_na_vaga(1)
				g.net.sala_pronto(true)
				print("iniciar: ", g.net.start())
		24:
			if qual == "sala":
				g.tela_selecao.escolher("war")
				g.tela_selecao.anim = 1.0
		34:
			salvar(qual + "_cura")
			SP.trocar(g)
			if qual == "sala":
				print("poção guardada no anfitrião: ", g.net.players[1]["pocao"])
		44:
			salvar(qual + "_escudo")
			return true
	return false


# o botão da poção na partida: pronto e em recarga, bem ampliado
class Hud:
	extends Node2D
	class Lutador:
		var cls := "war"
		var cd := {"b": 0.0, "q": 0.0, "e": 0.0, "r": 0.0, "s": 0.0, "p": 0.0}
		var blk := false
		var ult := 0.0
		var pocao_tipo := "cura"
		var aion_forma := 0
		var chg_t := {}
	var CLS := {"war": {"q": 6.0, "e": 6.0, "s": 6.0, "keys": ["M1", "Q", "E", "R", "SHIFT"]}}
	var BAL := {"pocao": {"recarga": 40.0}}
	var settings := {}

	func sk(_m, _k) -> Dictionary:
		return {"recarga": 6.0}

	func max_charges(_m, _k) -> int:
		return 1

	func modv(_m, _k) -> float:
		return 0.0

	func _draw() -> void:
		draw_rect(Rect2(0, 0, 960, 600), Color(0.24, 0.33, 0.22))
		for i in 4:
			var m := Lutador.new()
			m.pocao_tipo = "cura" if i < 2 else "escudo"
			m.cd["p"] = 0.0 if i % 2 == 0 else 26.0
			UI.slot(self, m, 5, Vector2(120 + i * 60, 80), 17.0, true)
			UI.slot(self, m, 5, Vector2(150 + i * 200, 320), 70.0, true)
