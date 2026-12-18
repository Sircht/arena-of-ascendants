extends Node3D
## Escudos orbitais da passiva do Atlas.
## Coloque este nó como filho dedicado do Atlas, atribua escudo.glb em
## shield_scene e chame set_charges(0..3) quando a passiva mudar.
@export var shield_scene: PackedScene
@export var raio_orbita_m := 1.2075
@export var altura_m := 1.0
@export var velocidade_rad_s := 0.85
@export var tamanho_escudo := 0.78
@export var opacidade := 0.92
@export var brilho := 1.35
@export var comprimento_rastro_m := 0.85
@export var tempo_entrada_s := 0.28
@export var tempo_saida_s := 0.22
@export var pulso := 0.14
@export var caminho_config := "res://data/atlas_escudos_orbitais.json"
## Regra de oclusão: escudo e rastro nunca aparecem através de parede.
## Sem xray, sem prioridade de render atravessando geometria e com fog
## escondendo o conjunto inteiro quando o Atlas não é visível ao inimigo.
@export var respeitar_fog := true
@export var xray := false
@export var render_priority := 0

var cargas := 0
var visivel_no_fog := true
var angulo := 0.0
var espacos: Array[Node3D] = []
var visuais: Array[Node3D] = []
var rastros: Array[MeshInstance3D] = []
var pesos: Array[float] = [0.0, 0.0, 0.0]
var fases: Array[float] = [0.0, TAU / 3.0, TAU * 2.0 / 3.0]


func _ready() -> void:
	_carregar_config()
	if shield_scene == null:
		push_warning("Atlas: atribua escudo.glb como shield_scene")
		set_process(false)
		return
	for i in range(3):
		var espaco := Node3D.new()
		espaco.name = "Carga %d" % (i + 1)
		add_child(espaco)
		var visual := shield_scene.instantiate() as Node3D
		espaco.add_child(visual)
		_aplicar_materiais(visual)
		espacos.append(espaco)
		visuais.append(visual)
		espaco.hide()

		var rastro := MeshInstance3D.new()
		rastro.name = "Rastro carga %d" % (i + 1)
		rastro.mesh = ImmediateMesh.new()
		var material_rastro := StandardMaterial3D.new()
		material_rastro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material_rastro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material_rastro.cull_mode = BaseMaterial3D.CULL_DISABLED
		material_rastro.vertex_color_use_as_albedo = true
		material_rastro.no_depth_test = xray
		material_rastro.render_priority = render_priority
		material_rastro.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
		rastro.material_override = material_rastro
		add_child(rastro)
		rastros.append(rastro)


func set_charges(valor: int) -> void:
	cargas = clampi(valor, 0, 3)


## Chame com o mesmo resultado de visibilidade do Atlas no fog of war.
## Para inimigo sem visão do Atlas, false esconde escudos e rastros.
## Para o dono e aliados que enxergam o Atlas, true mantém a leitura.
func definir_visivel_no_fog(visivel: bool) -> void:
	visivel_no_fog = visivel or not respeitar_fog
	visible = visivel_no_fog
	if not visivel_no_fog:
		for rastro in rastros:
			rastro.visible = false


func _process(delta: float) -> void:
	if respeitar_fog and not visivel_no_fog:
		visible = false
		return
	visible = true
	angulo = fposmod(angulo + velocidade_rad_s * delta, TAU)
	for i in range(3):
		var ativa := i < cargas
		var alvo := 1.0 if ativa else 0.0
		var tempo := tempo_entrada_s if ativa else tempo_saida_s
		pesos[i] = move_toward(pesos[i], alvo, delta / maxf(0.001, tempo))
		if ativa:
			var fase_alvo := TAU * float(i) / maxf(1.0, float(cargas))
			fases[i] = lerp_angle(fases[i], fase_alvo, minf(1.0, delta * 7.0))
		var peso := pesos[i]
		var a := angulo + fases[i]
		var espaco := espacos[i]
		espaco.position = Vector3(
			sin(a) * raio_orbita_m,
			altura_m + sin(Time.get_ticks_msec() * 0.0024 + float(i) * 2.1) * 0.045,
			-cos(a) * raio_orbita_m
		)
		espaco.rotation.y = PI - a
		espaco.visible = peso > 0.001
		var curva := smoothstep(0.0, 1.0, peso)
		var escala := tamanho_escudo * curva * (1.0 + pulso * sin(PI * peso))
		var e := maxf(0.001, escala)
		visuais[i].scale = Vector3(e, e * 1.18, e)
		_atualizar_rastro(i, a, peso)


func _carregar_config() -> void:
	if not FileAccess.file_exists(caminho_config):
		push_warning("Atlas: config.json ausente, usando valores do inspetor")
		return
	var dados = JSON.parse_string(FileAccess.get_file_as_string(caminho_config))
	if not dados is Dictionary:
		push_warning("Atlas: config.json inválido")
		return
	raio_orbita_m = maxf(0.1, float(dados.get("raio_orbita_m", raio_orbita_m)))
	altura_m = float(dados.get("altura_m", altura_m))
	velocidade_rad_s = float(dados.get("velocidade_rad_s", velocidade_rad_s))
	tamanho_escudo = maxf(0.01, float(dados.get("tamanho_escudo", tamanho_escudo)))
	opacidade = clampf(float(dados.get("opacidade", opacidade)), 0.0, 1.0)
	brilho = maxf(0.0, float(dados.get("brilho", brilho)))
	comprimento_rastro_m = maxf(0.0, float(dados.get("comprimento_rastro_m", comprimento_rastro_m)))
	tempo_entrada_s = maxf(0.001, float(dados.get("tempo_entrada_s", tempo_entrada_s)))
	tempo_saida_s = maxf(0.001, float(dados.get("tempo_saida_s", tempo_saida_s)))
	pulso = float(dados.get("pulso", pulso))
	respeitar_fog = bool(dados.get("respeitar_fog", respeitar_fog))
	xray = bool(dados.get("xray", xray))
	render_priority = int(dados.get("render_priority", render_priority))


func _aplicar_materiais(no: Node) -> void:
	if no is MeshInstance3D and no.mesh != null:
		for i in range(no.mesh.get_surface_count()):
			var original = no.mesh.surface_get_material(i)
			if original is StandardMaterial3D:
				var material := original.duplicate() as StandardMaterial3D
				material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				material.albedo_color.a = opacidade
				material.no_depth_test = xray
				material.render_priority = render_priority
				material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
				var nome := material.resource_name.to_lower()
				if nome.contains("ciano") or nome.contains("fissura"):
					material.emission_enabled = true
					material.emission_energy_multiplier = brilho
				no.set_surface_override_material(i, material)
	for filho in no.get_children():
		_aplicar_materiais(filho)


func _atualizar_rastro(indice: int, angulo_atual: float, peso: float) -> void:
	var rastro := rastros[indice]
	rastro.visible = peso > 0.001 and comprimento_rastro_m > 0.0
	if not rastro.visible:
		return
	var malha := rastro.mesh as ImmediateMesh
	malha.clear_surfaces()
	malha.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for j in range(17):
		var t := float(j) / 16.0
		var a := angulo_atual - signf(velocidade_rad_s) * t * comprimento_rastro_m / raio_orbita_m
		var posicao := Vector3(sin(a) * raio_orbita_m, altura_m, -cos(a) * raio_orbita_m)
		var largura := lerpf(0.10, 0.012, t)
		var alfa := opacidade * 0.52 * peso * pow(1.0 - t, 1.45)
		malha.surface_set_color(Color(1.0, 0.48, 0.05, alfa))
		malha.surface_add_vertex(posicao + Vector3.UP * largura)
		malha.surface_set_color(Color(1.0, 0.34, 0.02, alfa * 0.72))
		malha.surface_add_vertex(posicao - Vector3.UP * largura)
	malha.surface_end()
