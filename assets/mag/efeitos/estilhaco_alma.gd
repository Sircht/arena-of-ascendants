extends Node3D
## Básico do Boreas na skin Coveiro Espectral: a alma cadente original da V1
## (boreas_alma_cadente.gdshader em quad billboard), sem núcleo de cristal.
## A receita mag/basico manda altura, queda e impacto; aqui é só o desenho.

var _mat: ShaderMaterial


func _ready() -> void:
	var alma := $Alma as MeshInstance3D
	_mat = (alma.mesh.surface_get_material(0) as ShaderMaterial).duplicate()
	alma.material_override = _mat


# Cor de perigo: dono do outro time ganha contorno vermelho, igual ao sinal do Q.
func inimigo(sim: bool) -> void:
	if _mat == null:
		_ready()
	_mat.set_shader_parameter("inimigo", 1.0 if sim else 0.0)


# t: segundos desde o clique; vida: quando cai (impacto); ativa: tempo até o impacto.
func andar(t: float, vida: float, _ativa: float) -> void:
	if _mat == null:
		_ready()
	var k := clampf(t / maxf(0.05, vida), 0.0, 1.0)
	# Erosão só no fim da queda, a alma se dissipa ao encostar no chão.
	_mat.set_shader_parameter("idade", smoothstep(0.82, 1.0, k) * 0.55)
