extends "res://ferramentas/print_buffs_3d.gd"
# Reutiliza a partida e a câmera de teste dos buffs. Só a última vista abre o mapa.
# godot --fixed-fps 30 --resolution 1280x720 -s res://ferramentas/print_leitura.gd -- /tmp/leitura
const VISTAS := {
	"jardim": Vector2(-24, -24), "gelo": Vector2(24, -24),
	"areia": Vector2(-24, 24), "lava": Vector2(24, 24),
	"moita": Vector2(-10, -20), "agua": Vector2(-18, -5),
	"selo": Vector2(0, 3), "mapa": Vector2.ZERO
}


func _initialize() -> void:
	seed(6015)
	super()


func _process(dt: float) -> bool:
	frames += 1
	if not encenado:
		if cena.carregando or cena.sim == null or cena.sim.P.size() < 2 or cena.buffs3d == null:
			return false
		_encenar()
		encenado = true
		passo = 0
		espera = 0
		return false
	var sim = cena.sim
	var b3 = cena.buffs3d
	b3.visible = true   # o _process da cena (que liga os buffs) está parado no print
	sim.set_process(false)   # a simulação só anda pelo que o print chama
	cena.set_process(false)
	espera += 1
	var nome = VISTAS.keys()[passo]
	if espera == 1:
		var pos: Vector2 = VISTAS[nome]
		_camera(pos, 32.0, 60.0)
		sim.proj.clear()
		sim.shoot(sim.P[0], {}, 0.0, {"col": Color.SKY_BLUE})
		sim.proj[0].x += 90
		_por_buffs([["dano", true, 0.0, pos + Vector2(0, 2.6)]])
		cena._passo_fog()
		cena._suavizar_fog(1.0)
		cena._atualizar_zona()
		_corpos(dt)
		b3.atualizar(sim, dt)
		_de_frente(0.35)
		if nome == "mapa":
			cena.cam.far = 300
			cena.cam.look_at_from_position(Vector3(0, 173.205, 96), Vector3(0, 0, -4), Vector3.UP)
			sim.visible = false
			cena._fog_alvo.fill(0.0)
			cena._suavizar_fog(1.0)
		sim.transform = cena.transformacao_chao(func(x: float, y: float) -> Vector2:
			return cena.cam.unproject_position(cena._mundo(x, y)), sim.scr_off, _px(pos))
		sim.queue_redraw()
	if espera == 4:
		_salvar(nome + ".png")
		espera = 0
		passo += 1
		if passo == VISTAS.size():
			quit()
	return false
