extends SceneTree
# Fotos e quadros da arca de cartas (arena3d/bau_3d.gd) na partida 3D de verdade, na câmera do jogo.
# Uso: xvfb-run godot --path . --fixed-fps 30 --resolution 1280x720 -s res://ferramentas/print_bau_3d.gd -- <pasta> [largura] [x,y] [raridades]
#   largura ..... metros de mapa na tela (0 = câmera do jogo; 11 = de perto)
#   x,y ......... onde a arca cai, em metros a partir do centro (ex.: -20,-14)
#   raridades ... "comum,rara,lendaria,maldita"; cada uma vira <pasta>/<raridade>_NNN.jpg (cai, abre, mostra)

const PPM := 24.0
const CAI := 16        # quadros caindo
const ESPERA := 26     # até começar a abrir
const ABRE := 44       # abrindo
const MOSTRA := 96     # aberta
var cena
var out := "user://prints-bau3d"
var largura := 0.0
var onde := Vector2(-7, 6)
var raridades := ["comum", "rara", "lendaria", "maldita"]
var t := -1


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else out
	largura = float(args[1]) if args.size() > 1 else 0.0
	if args.size() > 2:
		var p := args[2].split(",")
		onde = Vector2(float(p[0]), float(p[1]))
	if args.size() > 3:
		raridades = Array(args[3].split(","))
	DirAccess.make_dir_recursive_absolute(out)
	Engine.set_meta("arena3d_partida", {"acc_name": "Jogador", "f_name": "Jogador", "my_cls": "war",
		"diff": 1, "ffa_n": 2, "ffa_duplas": false})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)
	RenderingServer.render_loop_enabled = false   # nada a ver enquanto carrega; precisa de --fixed-fps


func _process(_dt: float) -> bool:
	if cena.sim == null or cena.carregando or cena.sim.state != "play" or cena.sim.P.size() < 2:
		return false
	var s = cena.sim
	if s.card_open:
		if s.card_pick < 0:
			s.choose_card(0)
		return false
	RenderingServer.render_loop_enabled = true
	t += 1
	if t == 0:
		s.adm["freeze"] = true
		onde = _livre(s, onde)
		print("arca em ", onde)
	if largura > 0.0:
		cena.largura_override = largura
	s.fx.banners.clear()
	s.bau_sorteado = true
	s.rodada_t = 5.0
	var c: Vector2 = cena.CENTRO + onde * PPM
	var eu = s.P[0]
	eu.x = c.x + 1.2 * PPM
	eu.y = c.y + 0.7 * PPM
	eu.hp = eu.maxhp
	s.P[1].x = c.x + 60.0 * PPM
	s.P[1].y = c.y
	if t < 12:             # a câmera chega
		return false
	var ciclo := CAI + ESPERA + ABRE + MOSTRA
	var i := int((t - 12) / float(ciclo))
	if i >= raridades.size():
		print("prints da arca prontos em ", out)
		return true
	var q := (t - 12) % ciclo
	var rar: String = raridades[i]
	if q < CAI + ESPERA + ABRE:
		var k := clampf(float(q - CAI - ESPERA) / ABRE, 0.0, 1.0)
		s.bau = {"x": c.x, "y": c.y, "cai": clampf(float(q) / CAI, 0.0, 1.0),
			"abre": k * s.ccfg("bau_segundos_para_abrir", 2.5) * 0.98, "quem": eu if k > 0.0 else null, "qual": rar}
	elif q == CAI + ESPERA + ABRE:
		s.bau = {}
		s.bau_fim = {"rar": rar, "n": int(s.bau_fim.get("n", 0)) + 1}
	RenderingServer.render_loop_enabled = q % 2 == 1   # só desenha o quadro que vai para a foto
	if q % 2 == 0:
		root.get_texture().get_image().save_jpg(out.path_join("%s_%03d.jpg" % [rar, q]), 0.92)
	return false


# o ponto livre de pedra e muro mais perto do pedido
func _livre(s, p: Vector2) -> Vector2:
	for i in range(400):
		var x := p + Vector2.from_angle(i * 2.4) * sqrt(i) * 0.5
		var q: Vector2 = cena.CENTRO + x * PPM
		if not s.obstacles.any(func(o): return o.grow(66.0).has_point(q + Vector2(0, 40))):
			return x
	return p
