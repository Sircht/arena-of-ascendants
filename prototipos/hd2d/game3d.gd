extends "res://prototipos/hd2d/arena3d.gd"
# Jogo completo em HD-2D: a simulação de combate de main.gd roda por baixo (login, menu, VS, HUD e chat iguais)
# e esta cena desenha o mundo em 3D: arena, personagens em sprite 2D, muralhas de gelo, câmera com zoom e tremor.
# Abra hd2d/game3d.tscn e aperte F6 (ou defina como cena principal do projeto).

const PPM := 24.0   # pixels da simulação por metro
const PITCH := 50.0
const CAM_SIZE := 14.0

var sim
var sim_script := "res://main.gd"
var bodies: Array = []
var ice_pool: Array = []


func _ready() -> void:
	build_environment()
	build_arena()
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = CAM_SIZE
	cam.far = 200.0
	add_child(cam)
	for i in range(10):
		var b := make_fighter("war", Vector3.ZERO, false)
		b.visible = false
		bodies.append(b)
	sim = load(sim_script).new()
	sim.render3d = true
	sim.RAD = Vector2(ARENA_W * 0.5 * PPM, ARENA_D * 0.5 * PPM)   # zona/elipse do tamanho do distrito
	sim.obstacles = obstacle_rects()
	sim.proj3d = func(x: float, y: float, h: float) -> Vector2: return cam.unproject_position(w(x, y) + Vector3(0, h, 0))
	add_child(sim)
	process_priority = 100
	update_cam(1.0)


func obstacle_rects() -> Array:
	var out: Array = []
	for sd in solids:
		var pos: Vector3 = sd[0]
		var size: Vector3 = sd[1]
		var c := Vector2(pos.x * PPM, pos.z * PPM) + sim_center()
		out.append(Rect2(c - Vector2(size.x, size.z) * PPM * 0.5, Vector2(size.x, size.z) * PPM))
	return out


func sim_center() -> Vector2:
	return Vector2(468, 334)


func w(x: float, y: float) -> Vector3:
	var c := sim_center()
	return Vector3((x - c.x) / PPM, 0.0, (y - c.y) / PPM)


# o protótipo de movimento do arena3d.gd não é usado aqui
func _physics_process(_dt: float) -> void:
	pass


func _unhandled_input(_event: InputEvent) -> void:
	pass


func update_cam(dt: float) -> void:
	var fighting: bool = (sim.state == "play" or sim.state == "over") and sim.P.size() >= 2
	var target := Vector3.ZERO
	var z := 1.0
	if fighting:
		var p0 = sim.P[0]
		var p1 = sim.foe(p0)
		# segue o jogador, puxando um pouco para o inimigo mais próximo
		var best := INF
		for o in sim.P:
			if o.team != p0.team and o.hp > 0.0:
				var d: float = Vector2(o.x - p0.x, o.y - p0.y).length()
				if d < best:
					best = d
					p1 = o
		var pull := 0.3 if best < 500.0 or sim.mode == "1x1" else 0.0
		target = w(p0.x, p0.y).lerp(w(p1.x, p1.y), pull)
		z = sim.fx.zoom
		if z > 1.01:
			target = target.lerp(w(sim.fx.focus.x, sim.fx.focus.y), clampf((z - 1.0) / 0.4, 0.0, 1.0) * 0.85)
	cam_target = cam_target.lerp(target, minf(1.0, dt * 5.0))
	sim.view_zoom = lerpf(sim.view_zoom, sim.view_zoom_target, minf(1.0, dt * 10.0))
	cam.size = CAM_SIZE / (z * sim.view_zoom)
	var pr := deg_to_rad(PITCH)
	cam.position = cam_target + Vector3(0, sin(pr) * 40.0, cos(pr) * 40.0)
	cam.look_at(cam_target, Vector3.UP)
	var off: Vector2 = sim.fx.offset() / PPM if fighting else Vector2.ZERO
	cam.h_offset = -off.x * 0.6
	cam.v_offset = off.y * 0.6


func _process(dt: float) -> void:
	sim.RAD = Vector2(ARENA_W * 0.5 * PPM, ARENA_D * 0.5 * PPM)   # load_arena pode ter resetado
	var fighting: bool = (sim.state == "play" or sim.state == "over") and sim.P.size() >= 2
	update_cam(dt)
	for i in range(bodies.size()):
		bodies[i].visible = fighting and i < sim.P.size() and sim.body_visible(sim.P[i])
	if not fighting:
		sim.transform = Transform2D.IDENTITY
		for ice in ice_pool:
			ice.visible = false
		return
	# mapeamento exato chão da simulação -> tela (câmera ortográfica = transformação afim)
	var o := cam.unproject_position(w(0, 0))
	var ax := cam.unproject_position(w(100, 0)) - o
	var ay := cam.unproject_position(w(0, 100)) - o
	sim.transform = Transform2D(ax / 100.0, ay / 100.0, o)
	for i in range(mini(bodies.size(), sim.P.size())):
		sync_fighter(bodies[i], sim.P[i], i == 0)
	sync_ice()


func sync_fighter(b: Node3D, m, is_player: bool) -> void:
	var sp: Sprite3D = b.get_node("Sprite")
	sp.set_meta("cls", m.cls)
	set_frame(sp, sim.sprite_name(m), cos(m.f) < 0.0)
	b.position = w(m.x, m.y) + Vector3(0, m.z / PPM * 0.6, 0)
	var mod := Color(1, 1, 1, 0.55 if m.inv > 0.0 else 1.0)
	if m.frz > 0.0:
		mod = Color(0.7, 0.9, 1.0, 1.0)
	if m.flash > 0.0:
		mod = Color(3.0, 3.0, 3.0, mod.a)
	if m.hp <= 0.0 and sim.mode == "3x3":
		mod.a = clampf((m.respawn - (sim.gv("tempo_renascer_3x3", 4.0) - 1.4)) / 0.6, 0.0, 1.0)
	sp.modulate = mod
	# deformação de impacto/corrida parecida com a do 2D
	var sx := 1.0
	var sy := 1.0
	if m.dash > 0.0:
		sx = 1.2
		sy = 0.88
	elif m.seq_left > 0.0 and m.seq_t > 0.0:
		var k := sin((1.0 - m.seq_left / m.seq_t) * PI)
		sx = 1.0 + 0.14 * k
		sy = 1.0 - 0.07 * k
	elif m.hp > 0.0:
		sy = 1.0 + 0.02 * sin(m.anim * 3.0)
	sp.scale = Vector3(sx, sy, 1.0)
	var ring: MeshInstance3D = b.get_child(1)
	var rm: StandardMaterial3D = ring.material_override
	rm.albedo_color = sim.team_col(m)
	ring.visible = m.hp > 0.0


# muralhas de gelo do Mago viram blocos 3D
func sync_ice() -> void:
	var walls: Array = sim.walls
	while ice_pool.size() < walls.size():
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.1, 1.7, 1.1)
		mi.mesh = bm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.65, 0.9, 1.0, 0.8)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.emission_enabled = true
		m.emission = Color(0.4, 0.75, 1.0)
		m.emission_energy_multiplier = 0.4
		mi.material_override = m
		add_child(mi)
		ice_pool.append(mi)
	for i in range(ice_pool.size()):
		var ice: MeshInstance3D = ice_pool[i]
		ice.visible = i < walls.size()
		if ice.visible:
			var wl: Dictionary = walls[i]
			ice.position = w(wl["x"], wl["y"]) + Vector3(0, 0.85, 0)
