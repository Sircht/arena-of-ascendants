extends Node3D
# Protótipo HD-2D: DISTRITO DE PEDRALUZ — arena 3D grande de exploração (salas abertas e
# fechadas, becos, mercado, templo) com personagens em sprites 2D (billboard). A simulação
# continua em x/y (main.gd); as paredes daqui viram obstáculos dela (solids).
# Abra hd2d/arena3d.tscn e aperte F6. WASD move, mouse mira, SHIFT dash, 1-4 troca de personagem, ESC sai.
# Tudo é montado por código para não depender de arquivos novos de arte: blocos com texturas pixel art geradas.

const ARENA_W := 76.0   # metros (eixo X)
const ARENA_D := 54.0   # metros (eixo Z)
const PX := 1.0 / 40.0  # tamanho de 1 pixel do sprite em metros (personagem de ~1,8 m)
const CLASSES := ["war", "arc", "mag", "dk"]
const RUN := {"war": ["run1", "run2", "run3", "run4", "run5"], "arc": ["run1", "run2", "run3", "run4", "run5"],
	"mag": ["run1", "run2", "run3", "run4"], "dk": ["run1", "run2", "run3", "run4", "run5", "run6"]}
const IDLE := {"war": ["idle"], "arc": ["idle"], "mag": ["idle"], "dk": ["idle", "idle2", "idle3", "idle4"]}
const DASH := {"war": "dash", "arc": "dashshot", "mag": "run4", "dk": "dash"}
const SPD := 7.0

var cam: Camera3D
var player: CharacterBody3D
var bot: Node3D
var p_sprite: Sprite3D
var b_sprite: Sprite3D
var p_cls := "war"
var anim_t := 0.0
var dash_t := 0.0
var dash_cd := 0.0
var dash_dir := Vector3.ZERO
var aim := Vector3.FORWARD
var cam_target := Vector3.ZERO
var texcache := {}
var mats := {}
var solids: Array = []   # [centro, tamanho] de cada bloco sólido (vira obstáculo na simulação)


func _ready() -> void:
	build_environment()
	build_arena()
	player = make_fighter("war", Vector3(-12, 0, 0), true)
	p_sprite = player.get_node("Sprite")
	bot = make_fighter("mag", Vector3(12, 0, 0), false)
	b_sprite = bot.get_node("Sprite")
	cam = Camera3D.new()
	cam.fov = 30.0
	add_child(cam)
	cam_target = player.position
	update_camera(1.0)


# ------------------------------------------------------------------ luz, céu e pós-processamento
func build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.72, 0.9)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.66, 0.8)
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.08
	env.fog_enabled = true
	env.fog_light_color = Color(0.7, 0.8, 0.95)
	env.fog_density = 0.0008
	var we := WorldEnvironment.new()
	we.environment = env
	# profundidade de campo: desfoca perto e longe da câmera (só aparece no renderizador Forward+)
	var attrs := CameraAttributesPractical.new()
	attrs.dof_blur_far_enabled = true
	attrs.dof_blur_far_distance = 34.0
	attrs.dof_blur_far_transition = 14.0
	attrs.dof_blur_near_enabled = true
	attrs.dof_blur_near_distance = 14.0
	attrs.dof_blur_near_transition = 6.0
	attrs.dof_blur_amount = 0.08
	we.camera_attributes = attrs
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.9, 0.75)
	sun.light_energy = 0.95
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-55, -35, 0)
	add_child(sun)


# ------------------------------------------------------------------ texturas pixel art geradas por código
func pixel_tex(kind: String) -> ImageTexture:
	if texcache.has(kind):
		return texcache[kind]
	var n := 32
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind)
	for y in range(n):
		for x in range(n):
			var c := Color()
			match kind:
				"stone":
					# lajotas 16x16 com rejunte escuro e variação por pedra
					var gx := x % 16
					var gy := y % 16
					var tile := (x / 16) + (y / 16) * 2
					var base := 0.36 + 0.05 * float(tile % 3)
					c = Color(base, base * 0.95, base * 0.9)
					if gx == 0 or gy == 0:
						c = Color(0.28, 0.26, 0.24)
					elif gx == 1 or gy == 1:
						c = c.lightened(0.12)
				"dirt":
					var v := 0.3 + rng.randf() * 0.06
					c = Color(v * 1.3, v * 0.95, v * 0.6)
				"wall":
					var row := y / 8
					var off := 8 if row % 2 == 1 else 0
					var bx := (x + off) % 16
					var by := y % 8
					var w := 0.3 + 0.05 * float((((x + off) / 16) + row) % 3)
					c = Color(w * 0.95, w, w * 1.08)
					if bx == 0 or by == 0:
						c = Color(0.17, 0.17, 0.2)
					elif by == 1:
						c = c.lightened(0.15)
				"wood":
					var plank := x / 8
					var wv := 0.45 + 0.05 * float(plank % 2)
					c = Color(wv * 1.3, wv * 0.85, wv * 0.5)
					if x % 8 == 0 or (y % 32 == 0):
						c = Color(0.25, 0.15, 0.08)
					if y % 32 == 4 and x % 8 == 4:
						c = Color(0.3, 0.3, 0.32)
				"bush":
					var bv := 0.25 + rng.randf() * 0.25
					c = Color(bv * 0.6, bv * 1.6, bv * 0.5)
				"gold":
					c = Color(0.95, 0.72, 0.25) if (x + y) % 6 != 0 else Color(1.0, 0.88, 0.5)
				_:
					c = Color(1, 0, 1)
			if kind != "stone" and kind != "wall":
				c = c.darkened(rng.randf() * 0.06)
			img.set_pixel(x, y, c)
	var t := ImageTexture.create_from_image(img)
	texcache[kind] = t
	return t


func mat(kind: String, uv: Vector3 = Vector3.ONE) -> StandardMaterial3D:
	var key := kind + str(uv)
	if mats.has(key):
		return mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = pixel_tex(kind)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	# mapeamento triplanar em coordenadas do mundo: 1 textura (32 px) a cada 1,3 m, igual em todos os blocos
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(0.75, 0.75, 0.75)
	m.roughness = 1.0
	mats[key] = m
	return m


func box(size: Vector3, pos: Vector3, kind: String, solid: bool = true, tiles: float = 1.0) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat(kind, Vector3(maxf(size.x, size.z) * tiles, maxf(size.y, size.z) * tiles, 1.0) / 2.0)
	mi.position = pos
	add_child(mi)
	if solid and pos.y > 0.1:
		solids.append([pos, size])
	if solid:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		sb.add_child(cs)
		sb.position = pos
		add_child(sb)


# ------------------------------------------------------------------ arena grande com cobertura (espelhada)
func build_arena() -> void:
	# chão: terra com caminhos de pedra em cruz e um círculo central
	box(Vector3(ARENA_W + 70, 1, ARENA_D + 60), Vector3(0, -0.5, 0), "dirt", true, 0.5)
	box(Vector3(ARENA_W, 0.04, 4), Vector3(0, 0.02, 0), "stone", false, 0.5)
	box(Vector3(4, 0.04, ARENA_D), Vector3(0, 0.02, 0), "stone", false, 0.5)
	var ring := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 5.0
	cyl.bottom_radius = 5.0
	cyl.height = 0.06
	ring.mesh = cyl
	ring.material_override = mat("stone", Vector3(4, 4, 1))
	ring.position = Vector3(0, 0.04, 0)
	add_child(ring)
	var star := MeshInstance3D.new()
	var cyl2 := CylinderMesh.new()
	cyl2.top_radius = 1.6
	cyl2.bottom_radius = 1.6
	cyl2.height = 0.08
	star.mesh = cyl2
	var gm := mat("gold")
	gm.emission_enabled = true
	gm.emission = Color(1.0, 0.7, 0.2)
	gm.emission_energy_multiplier = 0.2
	star.material_override = gm
	star.position = Vector3(0, 0.06, 0)
	add_child(star)
	# muralhas em volta
	var hw := ARENA_W * 0.5
	var hd := ARENA_D * 0.5
	box(Vector3(ARENA_W + 2, 3, 1), Vector3(0, 1.5, -hd - 0.5), "wall")
	box(Vector3(ARENA_W + 2, 1.2, 1), Vector3(0, 0.6, hd + 0.5), "wall")
	box(Vector3(1, 3, ARENA_D), Vector3(-hw - 0.5, 1.5, 0), "wall")
	box(Vector3(1, 3, ARENA_D), Vector3(hw + 0.5, 1.5, 0), "wall")
	build_distrito()

# parede do distrito: centro (x, z), largura no X, profundidade no Z.
# Paredes ao sul (z grande, perto da câmera) ficam baixas para não esconder quem está atrás.
func parede(x: float, z: float, larg: float, prof: float, altura: float = 3.2, kind: String = "wall") -> void:
	var h := altura if z < 8.0 else minf(altura, 1.3)
	box(Vector3(larg, h, prof), Vector3(x, h * 0.5, z), kind)

# Distrito de Pedraluz: praça central aberta, templo ao norte, mercado a oeste/leste,
# quatro salas fechadas nos cantos (uma ou duas portas) e becos em L ligando tudo.
# Simetria de rotação de 180 graus: nenhum lado nasce com vantagem.
func build_distrito() -> void:
	for s in [-1.0, 1.0]:
		# --- templo / sala norte-sul: parede com duas portas e laterais com uma porta
		parede(13.5 * s, -15, 13, 1)            # frente do templo (portas em x=+-6)
		parede(20 * s, -21, 1, 12)              # lateral externa
		parede(6.5 * s, -21, 1, 4)              # lateral interna (porta entre z=-19 e -23)
		parede(6.5 * s, -25.5, 1, 3)
		box(Vector3(1.4, 3.6, 1.4), Vector3(13 * s, 1.8, -21), "wall")   # pilar do templo
		# --- sala fechada do canto (sala do tesouro): porta única virada para o centro
		parede(30 * s, -15, 16, 1)              # parede interna horizontal
		parede(22 * s, -19.5, 1, 8)             # parede interna vertical (porta em z=-23.5..-27)
		box(Vector3(1.0, 1.0, 1.0), Vector3(34 * s, 0.5, -23), "gold")
		box(Vector3(1.0, 1.0, 1.0), Vector3(34 * s, 0.5, -21.8), "wood")
		# --- mercado: bancas em fileiras com corredores (cobertura baixa, tiro por cima não passa)
		for i in range(3):
			var bx: float = (24.0 + i * 5.0) * s
			parede(bx, -6, 3.4, 1.2, 1.2, "wood")
			parede(bx, 2, 3.4, 1.2, 1.2, "wood")
			parede(bx, 10, 3.4, 1.2, 1.2, "wood")
		# --- becos em L entre o mercado e a praça
		parede(17 * s, -8, 1, 10)
		parede(13 * s, -3, 8, 1)
		parede(17 * s, 8, 1, 10)
		parede(13 * s, 13, 8, 1)
		# --- sala aberta do sul: muretas baixas, entra por qualquer lado
		parede(28 * s, 18, 12, 1, 1.2)
		parede(22 * s, 22.5, 1, 8, 1.2)
		box(Vector3(2.6, 1.0, 1.8), Vector3(30 * s, 0.5, 22), "bush", false)
		# --- pilares da praça e cobertura solta
		box(Vector3(1.2, 3.2, 1.2), Vector3(9 * s, 1.6, -9), "wall")
		box(Vector3(1.2, 3.2, 1.2), Vector3(9 * s, 1.6, 9), "wall")
		box(Vector3(2.4, 1.0, 1.6), Vector3(12 * s, 0.5, 0), "bush", false)
	# plateia (arquibancada de madeira atrás da muralha do fundo)
	for i in range(4):
		box(Vector3(ARENA_W, 0.6, 1.4), Vector3(0, 3.0 + i * 0.6, -hd - 1.7 - i * 1.4), "wood", true, 0.5)
	# tochas com luz quente
	for p in [Vector3(-hw + 0.5, 0, -hd + 0.6), Vector3(hw - 0.5, 0, -hd + 0.6), Vector3(-hw + 0.5, 0, hd - 0.6), Vector3(hw - 0.5, 0, hd - 0.6)]:
		box(Vector3(0.25, 2.2, 0.25), p + Vector3(0, 1.1, 0), "wood", false)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.6, 0.25)
		l.light_energy = 2.5
		l.omni_range = 7.0
		l.position = p + Vector3(0, 2.4, 0)
		add_child(l)


# ------------------------------------------------------------------ personagens em sprite 2D (billboard)
func tex(cls: String, nm: String) -> Texture2D:
	var k := cls + "/" + nm
	if not texcache.has(k):
		texcache[k] = load("res://assets/%s/%s.png" % [cls, nm])
	return texcache[k]


func sprite_scale(cls: String, nm: String) -> float:
	# os frames do jogo têm alturas de referência diferentes; normaliza para ~1,8 m
	var ref := 160.0 if cls == "dk" else (225.0 if nm == "idle" else 132.0)
	return 86.0 / ref


func make_fighter(cls: String, pos: Vector3, is_player: bool) -> Node3D:
	var body: Node3D
	if is_player:
		var cb := CharacterBody3D.new()
		var cs := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.4
		cap.height = 1.6
		cs.shape = cap
		cs.position = Vector3(0, 0.8, 0)
		cb.add_child(cs)
		body = cb
	else:
		body = Node3D.new()
	body.position = pos
	add_child(body)
	var sp := Sprite3D.new()
	sp.name = "Sprite"
	sp.texture = tex(cls, IDLE[cls][0])
	sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.shaded = true
	sp.double_sided = true
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	sp.centered = true
	sp.offset = Vector2(0, sp.texture.get_height() * 0.5)
	sp.pixel_size = PX * sprite_scale(cls, IDLE[cls][0])
	sp.set_meta("cls", cls)
	body.add_child(sp)
	# anel no chão (azul = você, vermelho = inimigo)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.55
	tm.outer_radius = 0.65
	ring.mesh = tm
	ring.scale = Vector3(1, 0.05, 1)
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.albedo_color = Color(0.3, 0.65, 1.0) if is_player else Color(1.0, 0.35, 0.35)
	ring.material_override = rm
	ring.position = Vector3(0, 0.06, 0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(ring)
	return body


func set_frame(sp: Sprite3D, nm: String, flip: bool) -> void:
	var cls: String = sp.get_meta("cls")
	var t := tex(cls, nm)
	if t == null:
		return
	sp.texture = t
	sp.offset = Vector2(0, t.get_height() * 0.5)
	sp.pixel_size = PX * sprite_scale(cls, nm)
	sp.flip_h = flip


func swap_class(cls: String) -> void:
	p_cls = cls
	p_sprite.set_meta("cls", cls)
	var others: Array = CLASSES.filter(func(c): return c != cls)
	b_sprite.set_meta("cls", others[randi() % others.size()])


# ------------------------------------------------------------------ entrada, movimento e câmera
func mouse_ground() -> Vector3:
	var mp := get_viewport().get_mouse_position()
	var from := cam.project_ray_origin(mp)
	var dir := cam.project_ray_normal(mp)
	if absf(dir.y) < 0.001:
		return player.position
	var t := -from.y / dir.y
	return from + dir * t


func _unhandled_input(event: InputEvent) -> void:
	var ke := event as InputEventKey
	if ke == null or not ke.pressed or ke.echo:
		return
	match ke.keycode:
		KEY_1:
			swap_class("war")
		KEY_2:
			swap_class("arc")
		KEY_3:
			swap_class("mag")
		KEY_4:
			swap_class("dk")
		KEY_ESCAPE:
			get_tree().quit()


func _physics_process(dt: float) -> void:
	anim_t += dt
	dash_cd = maxf(0.0, dash_cd - dt)
	var mv := Vector3(float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)), 0,
		float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W)))
	if mv.length() > 0.0:
		mv = mv.normalized()
	var g := mouse_ground()
	var to := g - player.position
	to.y = 0
	if to.length() > 0.1:
		aim = to.normalized()
	if Input.is_key_pressed(KEY_SHIFT) and dash_cd <= 0.0:
		dash_t = 0.2
		dash_cd = 2.5
		dash_dir = mv if mv.length() > 0.0 else aim
	var vel := mv * SPD
	if dash_t > 0.0:
		dash_t -= dt
		vel = dash_dir * 24.0
	player.velocity = vel
	player.move_and_slide()
	player.position.y = 0.0
	# animação do jogador
	var flip := aim.x < 0.0
	if dash_t > 0.0:
		set_frame(p_sprite, DASH[p_cls], flip)
	elif mv.length() > 0.0:
		var r: Array = RUN[p_cls]
		set_frame(p_sprite, r[int(anim_t * 12.0) % r.size()], flip)
	else:
		var i: Array = IDLE[p_cls]
		set_frame(p_sprite, i[int(anim_t * 4.0) % i.size()], flip)
	# bot parado só respirando, olhando para o jogador
	var bc: String = b_sprite.get_meta("cls")
	var bi: Array = IDLE[bc]
	set_frame(b_sprite, bi[int(anim_t * 4.0) % bi.size()], player.position.x < bot.position.x)
	update_camera(dt)


func update_camera(dt: float) -> void:
	# câmera HD-2D: inclinada ~48°, segue o jogador puxando um pouco para onde ele mira
	var want := player.position + aim * 2.0
	cam_target = cam_target.lerp(want, minf(1.0, dt * 6.0))
	var pitch := deg_to_rad(48.0)
	var dist := 23.0
	cam.position = cam_target + Vector3(0, sin(pitch) * dist, cos(pitch) * dist)
	cam.look_at(cam_target + Vector3(0, 0.8, 0), Vector3.UP)
