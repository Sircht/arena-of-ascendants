extends Node2D
# VISUAL DA ZONA que fecha (todos contra todos e 3x3).
# Desenha um retângulo grande no mundo com o shader shaders/zona.gdshader:
# borda verde-água brilhante + chamas de energia subindo do lado de fora.
# Fica logo depois do chão (embaixo dos heróis). A regra da zona (tamanho, dano) continua no main.gd.
# Cores e altura das chamas: mude os "uniform" no topo do shader.

const SHADER := preload("res://shaders/zona.gdshader")
const AREA := 6000.0   # metade do lado do retângulo (cobre a tela com qualquer zoom)

var mat: ShaderMaterial


func montar(_jogo) -> void:
	show_behind_parent = true
	visible = false
	mat = preload("res://mundo/vfx.gd").material(SHADER)
	material = mat


# chamado todo quadro pelo main.gd (update_lighting): liga/desliga e passa o tamanho da zona
func atualizar(g) -> void:
	var on: bool = g.state in ["play", "over"] and g.mode in ["ffa", "3x3"] and not g.render3d and g.zone_k < 0.999
	if visible != on:
		visible = on
		queue_redraw()
	if not on:
		return
	mat.set_shader_parameter("center", g.CENTER)
	mat.set_shader_parameter("rad", g.RAD)
	mat.set_shader_parameter("zone_k", g.zone_k)
	mat.set_shader_parameter("urgencia", clampf(1.0 - g.zone_k, 0.0, 1.0))


func _draw() -> void:
	draw_rect(Rect2(-AREA, -AREA, AREA * 2.0, AREA * 2.0), Color.WHITE)
