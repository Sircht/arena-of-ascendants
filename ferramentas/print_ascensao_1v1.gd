extends SceneTree
# Print da tela JOGAR EM REDE: lista de salas (LAN/Radmin) e a sala CAOS 1v1 com REVANCHE.
# Uso: xvfb-run godot --path . --resolution 1600x900 -s res://ferramentas/print_lan_salas.gd -- <pasta>
# As salas da lista são de exemplo (preenchidas aqui); o teste de verdade, com duas cópias do
# jogo, é ferramentas/teste_lan_duas_instancias.gd.

var g
var out := "user://prints-lan"
var frames := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)


func _process(_dt: float) -> bool:
	frames += 1
	if frames == 6:
		g.acc_name = "Amigo"
		g.go_hub()
		g.lan_open = true
	if frames > 6 and frames < 60:
		var d = g.net.descoberta
		var agora := Time.get_ticks_msec()
		d.salas = {
			"a": {"id": "a", "ip": "26.41.112.9", "n": "Christopher", "mapa": "ceu", "modo": "ascensao1v1", "jog": 1, "max": 2, "v": g.net.VERSION, "partida": false, "ping": 38, "visto": agora},
			"b": {"id": "b", "ip": "26.77.3.140", "n": "Bruno", "mapa": "ceu", "modo": "3x3", "jog": 3, "max": 6, "v": g.net.VERSION, "partida": false, "ping": 112, "visto": agora},
			"c": {"id": "c", "ip": "192.168.0.23", "n": "Sala da Ana", "mapa": "ceu", "modo": "1x1", "jog": 2, "max": 2, "v": g.net.VERSION, "partida": true, "ping": 6, "visto": agora},
			"d": {"id": "d", "ip": "26.5.9.200", "n": "Rafa", "mapa": "ceu", "modo": "1x1", "jog": 1, "max": 2, "v": "aoa-lan-4", "partida": false, "ping": 190, "visto": agora}}
	if frames == 50:
		root.get_texture().get_image().save_png(out.path_join("ascensao_1v1_lista_salas.png"))
		print("print: ascensao_1v1_lista_salas.png")
		print("host: ", g.net.host(), " role=", g.net.role, " players=", g.net.players.keys())
		g.net.host_set_mode("ascensao1v1")
		g.net.partidas_na_sala = 0
		g.net.players[2] = {"n": "Amigo", "cls": "arc", "title": "", "lv": 3, "team": 1, "v": g.net.VERSION}
		g.net.order.append(2)
	if frames == 90:
		root.get_texture().get_image().save_png(out.path_join("ascensao_1v1_sala.png"))
		print("print: ascensao_1v1_sala.png")
		g.net.leave()
		return true
	return false
