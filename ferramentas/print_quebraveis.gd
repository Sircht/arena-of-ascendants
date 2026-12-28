extends SceneTree
# Foto da mini barra do que dá para quebrar (interface/barra_quebravel.gd): lanterna, obeliscos, muralha e pilares
# na mesma tela da partida 3D, uns inteiros e outros gastos.
# Uso: xvfb-run -a godot --path . --fixed-fps 60 --resolution 1280x720 -s res://ferramentas/print_quebraveis.gd -- <pasta>

const PPM := 24.0
const LUGARES := [Vector2(-1.0, 1.0), Vector2(6.5, -3.0), Vector2(9.0, 3.5), Vector2(-9.0, -3.5)]
var cena
var out := "user://prints-quebraveis"
var t := -1


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else out
	DirAccess.make_dir_recursive_absolute(out)
	Engine.set_meta("arena3d_partida", {"acc_name": "Jogador", "f_name": "Jogador", "my_cls": "mori",
		"diff": 1, "ffa_n": 4, "ffa_duplas": false})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)
	RenderingServer.render_loop_enabled = false


func _ponto(x: float, y: float) -> Vector2:
	return cena.CENTRO + Vector2(x, y) * PPM


func _process(_dt: float) -> bool:
	if cena.sim == null or cena.carregando:
		return false
	var s = cena.sim
	if s.state != "play" or s.P.size() < 4:
		return false
	if s.card_open:
		if s.card_pick < 0:
			s.choose_card(0)
		return false
	if s.fx != null:
		s.fx.banners.clear()
	t += 1
	RenderingServer.render_loop_enabled = t > 30   # sem placa de vídeo, só desenha os quadros perto da foto
	s.adm["freeze"] = true
	for i in 4:
		var m = s.P[i]
		m.x = _ponto(LUGARES[i].x, LUGARES[i].y).x
		m.y = _ponto(LUGARES[i].x, LUGARES[i].y).y
		m.hp = m.maxhp
	var mori = s.P[0]
	var tk = s.P[1]
	var l := _ponto(-4.0, 3.0)
	for par in [["ml", 6.0], ["ml_n", 0.0], ["ml_x", l.x], ["ml_y", l.y], ["ml_v", mori.maxhp * float(s.sk(mori, "e")["vida_lanterna"]) * 0.6]]:
		mori.chg_t[par[0]] = par[1]
	if t == 0:
		tk.cls = "tekton"   # o herói inimigo é sorteado: aqui só importa de quem são os obeliscos
	var obes := []
	for i in 3:
		var o := _ponto([2.5, 6.0, 3.5][i], [-3.5, 0.5, 3.0][i])
		obes.append([o.x, o.y, s.gtime - [9.0, 8.0, 0.3][i], [0, 3, 0][i]])
	tk.tekton_obes = obes
	s.walls = []
	for i in 5:
		var w := _ponto(-7.0 + i * 1.08, -1.5)
		s.walls.append({"x": w.x, "y": w.y, "r": 15.0, "hp": [280.0, 280.0, 90.0, 180.0, 280.0][i], "hp_max": 280.0, "t": 2.0, "t_total": 3.5, "gelo": true, "ang": 0.0, "plano": -1})
	for i in 3:
		var w := _ponto(-5.0 + i * 2.2, 6.0)
		s.walls.append({"x": w.x, "y": w.y, "r": 26.0, "hp": [320.0, 200.0, 60.0][i], "hp_max": 320.0, "t": 3.0, "t_total": 6.0, "atlas_pilar": true, "plano": -1, "skin": "", "dono_time": 2})
	if t == 60:
		root.get_texture().get_image().save_png(out.path_join("quebraveis.png"))
		return true
	return false
