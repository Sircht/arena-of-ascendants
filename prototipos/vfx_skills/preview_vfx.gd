extends Node3D
# PREVIEW DOS VFX DAS SKILLS (protótipo, fora do jogo).
# Mostra as 5 skills de UM herói numa grade 3x2, com a mesma câmera do jogo (ortográfica, 26 m de largura,
# 50° de inclinação, números de data/camera.json, mesma conta de arena3d/jogo_base.gd _atualizar_camera).
# A 6ª célula mostra os meshes de apoio (assets/vfx/skills/meshes).
# Cada skill = AnimatedSprite3D (SpriteFrames <id>_frames.tres) + GPUParticles3D (processo <id>_processo.tres
# com o shader shaders/vfx_flipbook.gdshader) + anel fino no raio do balance (referência de tamanho).
#
# Uso:  godot --path . res://prototipos/vfx_skills/preview_vfx.tscn -- --heroi=mag --graus=60
#       --skills=war_r,dk_r,...  (mostra estas skills de qualquer herói, até 8, para medir desempenho)
# Chão: faixas de areia / grama / pedra para conferir contraste e halo de alpha.

const JSON_VFX := "res://assets/vfx/skills/vfx_skills.json"
const SHADER := preload("res://shaders/vfx_flipbook.gdshader")
const MESHES := ["vfx_anel", "vfx_quad_chao", "vfx_cone_telegraph", "vfx_faixa", "vfx_estilhaco", "vfx_coluna"]
const CORES_CHAO := [Color("#d9c49a"), Color("#5f8f4e"), Color("#3a3a44")]   # areia, grama, pedra
const FAIXA_CHAO_M := 26.0 / 9.0   # largura de cada faixa de cor do chão
const CELULA := Vector2(8.6, 8.4)  # tamanho de cada célula da grade (m)
const DISTANCIA_CAMERA := 46.0     # igual jogo_base.gd
# arquétipos com direção (o sheet aponta para +X)
const DIRECIONAIS := ["corte_arco", "corte_x", "impacto_martelo", "onda_cone", "rastro_dash", "corrente",
	"projetil_flecha", "projetil_perfurante", "projetil_orbe", "projetil_lanca"]

var heroi := "war"
var graus := -1.0                  # < 0: lê inclinacao_graus de data/camera.json (50)
var ids_forcados: Array = []       # --skills=a,b,c
var cam: Camera3D
var skills_montadas: Array = []    # [{id, particulas: GPUParticles3D, sprite: AnimatedSprite3D, quantidade}]
var dados: Dictionary = {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--heroi="):
			heroi = a.trim_prefix("--heroi=")
		elif a.begins_with("--graus="):
			graus = float(a.trim_prefix("--graus="))
		elif a.begins_with("--skills="):
			ids_forcados = Array(a.trim_prefix("--skills=").split(",", false))
	dados = JSON.parse_string(FileAccess.get_file_as_string(JSON_VFX))
	_montar_ambiente()
	_montar_camera()
	var lista: Array = []
	for s in dados["skills"]:
		if (ids_forcados.is_empty() and s["heroi"] == heroi) or s["id"] in ids_forcados:
			lista.append(s)
	montar(lista, ids_forcados.is_empty())


# --- câmera: mesma matemática de arena3d/jogo_base.gd (_atualizar_camera) ---
func _cam_cfg() -> Dictionary:
	if FileAccess.file_exists("res://data/camera.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/camera.json"))
		if d is Dictionary:
			return d
	return {}


func _montar_camera() -> void:
	var cfg := _cam_cfg()
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.size = float(cfg.get("largura_m", 26.0))
	cam.far = 220.0
	add_child(cam)
	posicionar_camera(graus if graus > 0.0 else float(cfg.get("inclinacao_graus", 50.0)))


func posicionar_camera(g: float) -> void:
	graus = g
	var pr := deg_to_rad(g)
	var alvo := Vector3.ZERO
	cam.position = alvo + Vector3(0, sin(pr) * DISTANCIA_CAMERA, cos(pr) * DISTANCIA_CAMERA)
	cam.look_at(alvo, Vector3.UP)


func _montar_ambiente() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.08, 0.08, 0.1)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 1, 1)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	# chão: faixas verticais (ao longo de Z) alternando areia / grama / pedra, cor exata (sem luz)
	for i in range(-12, 12):
		var mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(FAIXA_CHAO_M, 40.0)
		mi.mesh = pm
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = CORES_CHAO[posmod(i, 3)]
		mi.material_override = mat
		mi.position = Vector3((i + 0.5) * FAIXA_CHAO_M, 0.0, 0.0)
		add_child(mi)


# --- grade de skills ---
func celula_pos(i: int, colunas: int) -> Vector3:
	var linhas_n := 2
	var c := i % colunas
	var l := i / colunas
	return Vector3((c - (colunas - 1) * 0.5) * CELULA.x * 3.0 / colunas, 0.0, (l - (linhas_n - 1) * 0.5) * CELULA.y)


func montar(lista: Array, com_meshes: bool) -> void:
	var colunas := 3 if lista.size() <= 6 else 4
	for i in range(lista.size()):
		_montar_skill(lista[i], celula_pos(i, colunas), CELULA.x * 3.0 / colunas)
	if com_meshes and lista.size() < 6:
		_montar_meshes(celula_pos(5, colunas), lista[0]["cores"] if not lista.is_empty() else ["#ffffff"])


func _textura_sheet(fb: Dictionary) -> Texture2D:
	var t = load(fb["arquivo"]) if ResourceLoader.exists(fb["arquivo"]) else null
	if t is Texture2D:
		return t
	# sheet ainda não existe: quadriculado numerado provisório (só para o preview não ficar vazio)
	var img := Image.create(int(fb["quadro_w"]) * int(fb["colunas"]), int(fb["quadro_h"]) * int(fb["linhas"]), false, Image.FORMAT_RGBA8)
	for q in range(int(fb["quadros"])):
		var r := Rect2i((q % int(fb["colunas"])) * int(fb["quadro_w"]), (q / int(fb["colunas"])) * int(fb["quadro_h"]), int(fb["quadro_w"]), int(fb["quadro_h"]))
		img.fill_rect(r.grow(-8), Color.from_hsv(float(q) / float(fb["quadros"]), 0.7, 1.0, 0.6))
	return ImageTexture.create_from_image(img)


func _montar_skill(s: Dictionary, pos: Vector3, larg_celula: float) -> void:
	var fb: Dictionary = s["flipbook"]
	var proc: ParticleProcessMaterial = load(s["godot"]["processo"])
	var tex := _textura_sheet(fb)
	var raiz := Node3D.new()
	raiz.name = s["id"]
	raiz.position = pos
	add_child(raiz)
	# tamanho: largura do quadro no mundo (metadata do processo); grande demais para a célula é reduzido e avisado
	var larg_m: float = proc.get_meta("sprite_largura_m", 2.0)
	var fator := minf(1.0, (larg_celula - 0.2) / larg_m)
	var h_m := larg_m * float(fb["quadro_h"]) / float(fb["quadro_w"])
	var no_chao: bool = proc.get_meta("sprite_modo", "billboard") == "chao"
	# sprite principal
	var sp := AnimatedSprite3D.new()
	var sf = load(s["godot"]["spriteframes"]) if ResourceLoader.exists(fb["arquivo"]) else null
	if sf == null:
		sf = _frames_provisorio(fb, tex)
	sp.sprite_frames = sf
	sp.pixel_size = larg_m * fator / float(fb["quadro_w"])
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.shaded = false
	sp.double_sided = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	sp.no_depth_test = false
	if no_chao:
		sp.rotation_degrees.x = -90.0   # deitado; o topo do quadro aponta para longe da câmera (-Z)
		sp.position.y = 0.03
	else:
		# billboard com a BASE do quadro no nó (nada afunda no chão). O nó anda em Z para que o ponto
		# "ancora" do quadro (origem da skill: herói ou centro da elipse de chão) caia, na tela, em cima
		# do ponto do mundo (0, altura, 0). Conta: um ponto (y, z) aparece a y*cos(θ) - z*sin(θ) na vertical da tela.
		var anc: Vector3 = proc.get_meta("ancora", Vector3(0.5, 0.5, 0.7))
		var th := deg_to_rad(graus)
		sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sp.centered = true
		sp.offset = Vector2((0.5 - anc.x) * float(fb["quadro_w"]), float(fb["quadro_h"]) * 0.5)
		sp.position.z = ((1.0 - anc.y) * h_m * fator - anc.z * cos(th)) / sin(th)
	raiz.add_child(sp)
	sp.play("default")
	# partículas
	var gp := GPUParticles3D.new()
	gp.process_material = proc
	gp.amount = int(proc.get_meta("quantidade", 16))
	gp.lifetime = float(proc.get_meta("vida_s", 0.6))
	gp.explosiveness = float(proc.get_meta("explosividade", 0.0))
	gp.one_shot = false              # no preview repete sempre; no jogo use metadata/um_tiro
	gp.preprocess = gp.lifetime
	gp.fixed_fps = 30
	gp.visibility_aabb = AABB(Vector3(-12, -2, -12), Vector3(24, 14, 24))
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, float(fb["quadro_h"]) / float(fb["quadro_w"]))
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	var tex_part: String = proc.get_meta("particula_textura", "sheet")
	if tex_part == "sheet":
		# flipbook da própria skill: o quadro vem de INSTANCE_CUSTOM.z (anim_speed/anim_offset do processo)
		mat.set_shader_parameter("sheet", tex)
		mat.set_shader_parameter("colunas", int(fb["colunas"]))
		mat.set_shader_parameter("linhas", int(fb["linhas"]))
		mat.set_shader_parameter("quadro_inicio", int(proc.get_meta("quadro_inicio", 0)))
		mat.set_shader_parameter("quadros_usados", int(proc.get_meta("quadros_usados", int(fb["quadros"]))))
		mat.set_shader_parameter("repetir", bool(fb["loop"]))
	else:
		# brilho macio em tons de cinza; a cor é a rampa do herói (color_ramp do processo)
		quad.size = Vector2(1.0, 1.0)
		mat.set_shader_parameter("sheet", load(tex_part))
		mat.set_shader_parameter("colunas", 1)
		mat.set_shader_parameter("linhas", 1)
		mat.set_shader_parameter("quadros_usados", 1)
		mat.set_shader_parameter("mascara_luminancia", true)
	mat.set_shader_parameter("aditivo", 0.0 if proc.get_meta("blend", "add") == "mix" else 1.0)
	quad.material = mat
	gp.draw_pass_1 = quad
	# o processo usa a frente do Godot (-Z); os sheets apontam para +X: no preview gira -Z -> +X
	if str(s["arquetipo"]) in DIRECIONAIS:
		gp.rotation_degrees.y = -90.0
	if fator < 0.999:
		# célula pequena demais: encolhe o emissor junto com o sprite (posições e tamanho das partículas)
		gp.local_coords = true
		gp.scale = Vector3.ONE * fator
		proc = proc.duplicate()
		proc.particle_flag_inherit_emitter_scale = true
		gp.process_material = proc
	raiz.add_child(gp)
	# referência: anel fino no raio do balance (mesma redução da célula)
	var r_jogo: float = proc.get_meta("raio_jogo_m", 0.0)
	# (transformação: o raio do balance não é o desenho; anel maior que a célula só atrapalha)
	if r_jogo > 0.0 and s["arquetipo"] != "transformacao" and r_jogo * fator <= larg_celula * 0.62:
		var anel := _instancia_mesh("vfx_anel", Color(1, 1, 1, 0.2))
		var r := r_jogo * fator
		anel.scale = Vector3(r, 1.0, r)
		anel.position.y = 0.015
		raiz.add_child(anel)
	# rótulo (sem teste de profundidade: não some dentro do chão)
	var lb := Label3D.new()
	var reduz := "" if fator >= 0.999 else "  mostrado x%.2f" % fator
	lb.text = "%s  %s\n%s  %d/%d part.  %.1f m%s" % [s["id"], s["nome"], s["arquetipo"], gp.amount,
		int(s["orcamento_particulas"]), larg_m, reduz]
	lb.font_size = 28
	lb.pixel_size = 0.011
	lb.outline_size = 8
	lb.no_depth_test = true
	lb.render_priority = 10
	lb.outline_render_priority = 9
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.position = Vector3(0, 0.05, CELULA.y * 0.44)
	raiz.add_child(lb)
	skills_montadas.append({"id": s["id"], "particulas": gp, "sprite": sp, "quantidade": gp.amount,
		"orcamento": int(s["orcamento_particulas"])})


func _frames_provisorio(fb: Dictionary, tex: Texture2D) -> SpriteFrames:
	var sf := SpriteFrames.new()
	sf.set_animation_speed("default", float(fb["fps"]))
	sf.set_animation_loop("default", bool(fb["loop"]))
	for q in range(int(fb["quadros"])):
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2((q % int(fb["colunas"])) * int(fb["quadro_w"]), (q / int(fb["colunas"])) * int(fb["quadro_h"]), int(fb["quadro_w"]), int(fb["quadro_h"]))
		sf.add_frame("default", at)
	return sf


func _instancia_mesh(nome: String, cor: Color) -> Node3D:
	var cena: PackedScene = load("res://assets/vfx/skills/meshes/%s.gltf" % nome)
	var no := cena.instantiate()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = cor
	for mi in no.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = mat
	if no is MeshInstance3D:
		no.material_override = mat
	return no


func _montar_meshes(pos: Vector3, cores: Array) -> void:
	# os 6 meshes de apoio em tamanho real (1 unidade = 1 m), lado a lado
	var raiz := Node3D.new()
	raiz.name = "meshes"
	raiz.position = pos
	add_child(raiz)
	# anel, quad, cone, faixa, estilhaço, coluna (posições dentro da célula)
	var lugares := [Vector3(-2.7, 0.01, -2.0), Vector3(2.7, 0.01, -2.0), Vector3(0, 0.01, -1.0),
		Vector3(-2.7, 0.01, 2.2), Vector3(0, 0, 1.6), Vector3(2.7, 0, 1.4)]
	for i in range(MESHES.size()):
		var c := Color(cores[i % cores.size()])
		c.a = 0.85
		var no := _instancia_mesh(MESHES[i], c)
		no.position = lugares[i]
		if MESHES[i] == "vfx_estilhaco":
			no.scale = Vector3.ONE * 4.0   # 0,3 m é pequeno demais para ver no preview: mostrado x4
		raiz.add_child(no)
		var lb := Label3D.new()
		lb.text = MESHES[i].trim_prefix("vfx_") + (" x4" if MESHES[i] == "vfx_estilhaco" else "")
		lb.font_size = 32
		lb.pixel_size = 0.01
		lb.outline_size = 8
		lb.no_depth_test = true
		lb.render_priority = 10
		lb.outline_render_priority = 9
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.position = lugares[i] + Vector3(0, 0.1, 1.25)
		raiz.add_child(lb)


# para o print: animação sem loop para no quadro de pico (40%), loop continua tocando
func congelar_para_print() -> void:
	for k in skills_montadas:
		var sp: AnimatedSprite3D = k["sprite"]
		if not sp.sprite_frames.get_animation_loop("default"):
			sp.pause()
			sp.frame = int(sp.sprite_frames.get_frame_count("default") * 0.4)


# soma das partículas por skill (para comparar com o orçamento)
func total_particulas() -> int:
	var t := 0
	for k in skills_montadas:
		t += int(k["quantidade"])
	return t
