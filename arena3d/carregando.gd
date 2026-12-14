extends Control
# LOADING DA ARENA 3D: prepara tudo antes da primeira partida, para ela não engasgar.
# Quem abre: main.gd (begin, ASCENSÃO 3D) troca para arena3d/carregando.tscn; no fim, esta cena
# troca para arena3d/jogo_base.tscn (a mesma meta "arena3d_partida" segue intacta).
#
# Etapas reais (cada uma só conta quando termina de verdade):
#  1. cena da arena (scripts e cena, em segundo plano)
#  2. texturas do mapa      3. peças do mapa (GLB)      4. heróis 3D (GLB)
#  5. VFX e HUD (texturas)  6. montar o mapa (o mesmo que a partida vai usar)
#  7. aquecer shaders: desenha, fora da tela, o mapa com ambiência, água, lava, gelo, poeira,
#     heróis e um quadro de cada textura de VFX/HUD, para o driver compilar tudo agora.
# Tempo de cada etapa vai para o console (e para ferramentas/medir_loading.gd).
# Onde mudar: listas de pastas em PASTAS_*; quadros de aquecimento em QUADROS_AQUECER.

const IDIOMA := preload("res://interface/idioma.gd")
const JOGO := "res://arena3d/jogo_base.tscn"
const PASTAS_MAPA := ["res://assets/arena3d"]
const PASTAS_PECAS := ["res://assets/arena3d/kit"]
const PASTAS_VFX_HUD := ["res://assets/vfx/proprios", "res://assets/fx", "res://assets/ui/indicadores", "res://assets/ui/cursores"]
const QUADROS_AQUECER := 6

# guardados aqui para o cache do Godot não soltar nada antes da partida (vive na meta do Engine)
var _guardados: Array = []
var _etapas: Array = []          # [rótulo, Label]
var _barra: ProgressBar
var _titulo_etapa: Label
var tempos: Dictionary = {}       # rótulo -> ms
var total_ms := 0.0
var _cena_jogo: PackedScene


func _ready() -> void:
	_montar_tela()
	_executar()


func _executar() -> void:
	var t_inicio := Time.get_ticks_msec()
	await get_tree().process_frame
	await _etapa(0, "Cena da arena", func(): return await _carregar_em_fundo([JOGO]))
	_cena_jogo = load(JOGO)
	await _etapa(1, "Texturas do mapa", func(): return await _carregar_em_fundo(_arquivos(PASTAS_MAPA, ["png"])))
	await _etapa(2, "Peças do mapa", func(): return await _carregar_em_fundo(_arquivos(PASTAS_PECAS, ["glb"])))
	await _etapa(3, "Heróis 3D", func(): return await _carregar_em_fundo(_modelos_herois()))
	await _etapa(4, "Efeitos (VFX) e HUD", func(): return await _carregar_em_fundo(_arquivos(PASTAS_VFX_HUD, ["png"])))
	var palco := {}
	await _etapa(5, "Montar o mapa", func():
		palco.merge(_montar_palco())   # merge: a lambda não pode trocar a variável de fora
		await get_tree().process_frame
		return true)
	await _etapa(6, "Aquecer shaders", func(): return await _aquecer(palco))
	total_ms = Time.get_ticks_msec() - t_inicio
	print("Loading da arena: %d ms no total" % int(total_ms))
	_barra.value = 100.0
	_titulo_etapa.text = IDIOMA.t("Pronto!")
	Engine.set_meta("arena3d_pre_carregados", _guardados)
	Engine.set_meta("arena3d_loading_ms", {"total": total_ms, "etapas": tempos})
	await get_tree().process_frame
	get_tree().change_scene_to_packed(_cena_jogo)


func _etapa(i: int, rotulo: String, trabalho: Callable) -> void:
	_titulo_etapa.text = IDIOMA.t(rotulo) + "…"
	var lb: Label = _etapas[i][1]
	lb.add_theme_color_override("font_color", Color("ffe6a8"))
	var t0 := Time.get_ticks_usec()
	await trabalho.call()
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	tempos[rotulo] = ms
	print("  loading: %-22s %7.1f ms" % [rotulo, ms])
	lb.text = "✓ " + IDIOMA.t(rotulo)
	lb.add_theme_color_override("font_color", Color("9fd98a"))
	_barra.value = 100.0 * float(i + 1) / float(_etapas.size())


# carrega em segundo plano (a tela continua viva) e mostra o avanço dentro da etapa
func _carregar_em_fundo(lista: Array) -> bool:
	var pendentes: Array = []
	for p in lista:
		if ResourceLoader.exists(p) and ResourceLoader.load_threaded_request(p) == OK:
			pendentes.append(p)
	var n := maxi(1, pendentes.size())
	var base := _barra.value
	var passo := 100.0 / float(_etapas.size())
	while not pendentes.is_empty():
		var prontos := 0.0
		for p in pendentes.duplicate():
			var st := ResourceLoader.load_threaded_get_status(p)
			if st == ResourceLoader.THREAD_LOAD_LOADED:
				_guardados.append(ResourceLoader.load_threaded_get(p))
				pendentes.erase(p)
			elif st != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				pendentes.erase(p)   # falhou: a partida trata como hoje (sem o arquivo)
		prontos = float(n - pendentes.size())
		_barra.value = base + passo * prontos / float(n)
		await get_tree().process_frame
	return true


func _arquivos(pastas: Array, extensoes: Array) -> Array:
	var saida: Array = []
	for pasta in pastas:
		for f in ResourceLoader.list_directory(pasta):
			if f.ends_with("/"):
				continue
			if f.get_extension().to_lower() in extensoes:
				saida.append(pasta.path_join(f))
	return saida


func _modelos_herois() -> Array:
	var saida: Array = []
	var cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/herois_3d.json")) \
		if FileAccess.file_exists("res://data/herois_3d.json") else {}
	if cfg is Dictionary:
		for c in cfg:
			if cfg[c] is Dictionary and str(cfg[c].get("modelo", "")) != "":
				saida.append(str(cfg[c]["modelo"]))
	return saida


# palco fora da tela: SubViewport com mundo próprio, o mesmo mapa e a mesma ambiência da partida
func _montar_palco() -> Dictionary:
	var vp := SubViewport.new()
	vp.size = Vector2i(640, 360)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var jogo_script = load("res://arena3d/jogo_base.gd")
	var mapa = jogo_script.criar_mapa(OS.get_cmdline_user_args())
	vp.add_child(mapa)
	mapa.construir()
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 40.0
	cam.far = 220.0
	vp.add_child(cam)
	var amb = load("res://arena3d/ambiente_arena.gd").new()
	vp.add_child(amb)
	amb.montar(mapa, cam)
	# heróis: um de cada modelo, lado a lado perto do centro
	var HV = load("res://arena3d/heroi_visual_3d.gd")
	var x := -6.0
	for c in HV.config():
		if c.begins_with("_") or not HV.tem_modelo(c):
			continue
		var h = HV.new()
		vp.add_child(h)
		if h.configurar(c):
			h.position = Vector3(x, 0, 2)
			x += 2.0
	# VFX e HUD: um quadro de cada textura, com os dois jeitos de desenhar dos efeitos (soma e mistura)
	var k := 0
	for r in _guardados:
		if not (r is Texture2D):
			continue
		var sp := Sprite3D.new()
		sp.texture = r
		sp.pixel_size = 0.004
		sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sp.position = Vector3(-10 + (k % 10) * 2.0, 1.5, -4 - int(k / 10) * 1.5)
		if k % 2 == 0:
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_texture = r
			sp.material_override = m
		vp.add_child(sp)
		k += 1
	return {"vp": vp, "cam": cam, "mapa": mapa}


# desenha o palco de vários pontos (centro e os 4 quadrantes) até tudo ter passado pelo driver
func _aquecer(palco: Dictionary) -> bool:
	var cam: Camera3D = palco["cam"]
	var alvos := [Vector3(0, 0, 0), Vector3(-26, 0, -26), Vector3(26, 0, -26), Vector3(-26, 0, 26), Vector3(26, 0, 26), Vector3(0, 0, -50)]
	var base := _barra.value
	for i in range(QUADROS_AQUECER):
		var a: Vector3 = alvos[i % alvos.size()]
		var pr := deg_to_rad(55.0)
		cam.position = a + Vector3(0, sin(pr) * 46.0, cos(pr) * 46.0)
		cam.look_at(a, Vector3.UP)
		_barra.value = base + (100.0 / _etapas.size()) * float(i) / QUADROS_AQUECER
		await RenderingServer.frame_post_draw
	(palco["vp"] as Node).queue_free()
	await get_tree().process_frame
	return true


# ---------------------------------------------------------------- tela
func _montar_tela() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var fundo := ColorRect.new()
	fundo.color = Color("120e1c")
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_CENTER)
	col.custom_minimum_size = Vector2(520, 0)
	col.position = Vector2(-260, -170)
	col.add_theme_constant_override("separation", 8)
	add_child(col)
	var t := Label.new()
	t.text = IDIOMA.t("A preparar a Arena")
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 30)
	t.add_theme_color_override("font_color", Color("e8c77a"))
	col.add_child(t)
	_titulo_etapa = Label.new()
	_titulo_etapa.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_titulo_etapa.add_theme_color_override("font_color", Color("fff3dc"))
	col.add_child(_titulo_etapa)
	_barra = ProgressBar.new()
	_barra.custom_minimum_size = Vector2(520, 18)
	_barra.show_percentage = false
	var cheio := StyleBoxFlat.new()
	cheio.bg_color = Color("c9a25a")
	var vazio := StyleBoxFlat.new()
	vazio.bg_color = Color("2a2236")
	vazio.border_color = Color("c9a25a")
	vazio.set_border_width_all(1)
	_barra.add_theme_stylebox_override("fill", cheio)
	_barra.add_theme_stylebox_override("background", vazio)
	col.add_child(_barra)
	for r in ["Cena da arena", "Texturas do mapa", "Peças do mapa", "Heróis 3D", "Efeitos (VFX) e HUD", "Montar o mapa", "Aquecer shaders"]:
		var lb := Label.new()
		lb.text = "· " + IDIOMA.t(r)
		lb.add_theme_font_size_override("font_size", 15)
		lb.add_theme_color_override("font_color", Color("8a8296"))
		col.add_child(lb)
		_etapas.append([r, lb])
