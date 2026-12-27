class_name ChaoRachadoAtlas
extends Node3D

## Marca de chao rachado e deformado embaixo de cada pilar da parede do Atlas.
## Modular: numeros em data/atlas_parede_chao_rachado.json, desenho editavel em
## assets/atlas/chao_rachado_atlas.png e deformacao no shader ao lado da textura.
## Nao muda gameplay: le sim.walls, so desenha onde atlas_pilar e verdadeiro.
## Gelo do Thalion nunca entra aqui.

const CAMINHO_DADOS := "res://data/atlas_parede_chao_rachado.json"

var _cfg: Dictionary = {}
var _pool: Array[MeshInstance3D] = []
var _malha: PlaneMesh
var _materiais: Array[ShaderMaterial] = []


func _ready() -> void:
	_carregar_dados()


func _carregar_dados() -> void:
	if FileAccess.file_exists(CAMINHO_DADOS):
		var texto := FileAccess.get_file_as_string(CAMINHO_DADOS)
		var lido: Variant = JSON.parse_string(texto)
		if lido is Dictionary:
			_cfg = (lido as Dictionary).get("marca_chao", {})
	if _cfg.is_empty():
		_cfg = {"raio_m": 1.55, "tempo_surgir_s": 0.32, "tempo_fade_sumir_s": 0.65}


func _num(chave: String, padrao: float) -> float:
	return float(_cfg.get(chave, padrao))


func _criar_marca() -> MeshInstance3D:
	if _malha == null:   # a malha é igual em todas as marcas: monta uma vez e divide
		var subdivisoes := int(_cfg.get("subdivisoes", 28))
		_malha = PlaneMesh.new()
		_malha.size = Vector2.ONE * _num("raio_m", 1.55) * 2.0
		_malha.subdivide_width = subdivisoes
		_malha.subdivide_depth = subdivisoes

	var material := ShaderMaterial.new()
	material.shader = load(str(_cfg.get("shader",
		"res://assets/atlas/chao_rachado_atlas.gdshader")))
	material.set_shader_parameter("textura_rachadura",
		load(str(_cfg.get("textura", "res://assets/atlas/chao_rachado_atlas.png"))))
	material.set_shader_parameter("altura_deformacao_m", _num("altura_deformacao_m", 0.16))
	material.set_shader_parameter("placas_por_lado", _num("placas_por_lado", 7.0))
	material.set_shader_parameter("brilho_ciano", _num("brilho_ciano", 0.55))
	material.render_priority = 2

	var marca := MeshInstance3D.new()
	marca.mesh = _malha
	marca.material_override = material
	marca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(marca)
	_materiais.append(material)
	return marca


## Curva unica de surgir e sumir, testavel sem cena.
## idade_s: tempo desde que o pilar nasceu. restante_s: tempo ate a parede acabar.
static func curva(idade_s: float, restante_s: float, tempo_surgir_s: float,
		tempo_fade_s: float) -> Vector2:
	var surgir := clampf(idade_s / maxf(tempo_surgir_s, 0.01), 0.0, 1.0)
	surgir = surgir * surgir * (3.0 - 2.0 * surgir)
	var fade := clampf(restante_s / maxf(tempo_fade_s, 0.01), 0.0, 1.0)
	fade = fade * fade * (3.0 - 2.0 * fade)
	# Ao sumir a deformacao relaxa junto com o fade, o chao volta ao lugar.
	return Vector2(surgir * fade, fade)


## Chamar uma vez por quadro com sim.walls e o conversor _mundo do jogo_base.
## Exemplo no _sincronizar_gelo atual, depois de separar atlas_pilar de gelo:
##   chao_rachado.sincronizar(sim.walls, func(x, y): return _mundo(x, y))
func sincronizar(paredes: Array, converter: Callable) -> void:
	var pilares: Array = []
	for parede in paredes:
		if parede is Dictionary and bool(parede.get("atlas_pilar", false)):
			pilares.append(parede)

	while _pool.size() < pilares.size():
		_pool.append(_criar_marca())

	var tempo_surgir := _num("tempo_surgir_s", 0.32)
	var tempo_fade := _num("tempo_fade_sumir_s", 0.65)
	var escala_inicial := _num("escala_inicial", 0.55)
	var escala_final := _num("escala_final", 1.0)
	var exagero := _num("exagero_surgir", 1.08)
	var alpha_maximo := _num("alpha_maximo", 0.96)
	var altura := _num("altura_sobre_chao_m", 0.025)

	for i in range(_pool.size()):
		var marca := _pool[i]
		marca.visible = i < pilares.size()
		if not marca.visible:
			continue
		var parede: Dictionary = pilares[i]
		var restante := float(parede.get("t", 0.0))
		var total := float(parede.get("t_total", restante))
		var idade := maxf(total - restante, 0.0)
		var estado := curva(idade, restante, tempo_surgir, tempo_fade)

		var posicao: Vector3 = converter.call(float(parede.get("x", 0.0)),
			float(parede.get("y", 0.0)))
		marca.position = posicao + Vector3(0.0, altura, 0.0)
		# Giro fixo por posicao: cada pilar racha num desenho proprio,
		# sem girar durante a partida e sem gastar sorteio por quadro.
		marca.rotation.y = fposmod(float(parede.get("x", 0.0)) * 0.37
			+ float(parede.get("y", 0.0)) * 0.61, TAU)

		var escala := lerpf(escala_inicial, escala_final, estado.x)
		if idade < tempo_surgir:
			escala *= lerpf(1.0, exagero, sin(estado.x * PI))
		marca.scale = Vector3(escala, 1.0, escala)

		var material := _materiais[i]
		material.set_shader_parameter("progresso_surgir", estado.x)
		material.set_shader_parameter("alpha_fade", estado.y * alpha_maximo)
