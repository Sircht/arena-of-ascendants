extends MultiMeshInstance3D
# Saída da ult espectral. As distâncias estão em raios da zona.
const COVA := preload("res://assets/mag/efeitos/cova_das_almas.gd")
const TOTAL := 12
var fumo := ShaderMaterial.new()


func _init() -> void:
	fumo.shader = preload("res://shaders/alma.gdshader")
	fumo.set_shader_parameter("cor", Color("4fe6cb"))
	fumo.set_shader_parameter("balanco", 0.16)
	fumo.set_shader_parameter("some_no_pe", 0.42)
	material_override = fumo
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = COVA.malha_alma()
	multimesh.instance_count = TOTAL
	multimesh.custom_aabb = AABB(Vector3(-1.5, -0.4, -1.5), Vector3(3, 2.4, 3))


func andar(t: float, vida: float, _ativa: float) -> void:
	var k := clampf(t / vida, 0.0, 1.0)
	fumo.set_shader_parameter("tempo", t)
	fumo.set_shader_parameter("opacidade", smoothstep(0.0, 0.08, k) * (1.0 - smoothstep(0.64, 1.0, k)))
	for i in TOTAL:
		var fase := float(i * 7 % TOTAL) / TOTAL
		var voo := maxf(0.0, k - fase * 0.14)
		var ang := TAU * i / TOTAL + voo * 1.2
		var raio: float = 0.22 + (0.55 + fase * 0.48) * (1.0 - pow(1.0 - voo, 2.0))
		var altura := -0.12 + voo * (0.78 + fase * 0.42) + voo * voo * 0.48
		var pos := Vector3(cos(ang) * raio, altura, sin(ang) * raio)
		var giro := Basis(Vector3.RIGHT, -0.5) * Basis(Vector3.UP, sin(ang + voo) * 0.65)
		multimesh.set_instance_transform(i, Transform3D(giro.scaled(Vector3.ONE * (0.22 + fase * 0.12)), pos))
