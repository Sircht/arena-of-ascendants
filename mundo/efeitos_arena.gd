extends RefCounted
## Uma instância por arena. A animação continua no shader e nas partículas.
const FLUID_CFG := {"agua": Vector4(3.0, 2.2, 14.0, 60.0), "lava": Vector4(2.4, 0.9, 18.0, 25.0), "areia": Vector4(1.8, 1.4, 12.0, 40.0)}
const LIMITE := 8

var _material: ShaderMaterial
var _ativo := false
var _tamanho := Vector2.ZERO


# Chamar ao reconstruir os emissores, inclusive em mudanças de escala no editor.
func invalidar() -> void:
	_material = null


func atualizar(material: ShaderMaterial, ativo: bool, tamanho: Vector2, emissores: Array) -> void:
	if material == _material and ativo == _ativo and tamanho == _tamanho:
		return
	_material = material
	_ativo = ativo
	_tamanho = tamanho
	var rects := PackedVector4Array()
	var cfg := PackedVector4Array()
	rects.resize(LIMITE)
	cfg.resize(LIMITE)
	var n := 0
	if ativo:
		for m in emissores:
			if m["tipo"] != "cachoeira":
				continue
			var p: Vector2 = m["p"]
			rects[n] = Vector4(p.x - m["w"] * 0.6, p.y - 6.0, m["w"] * 1.2, m["h"] + 12.0)
			cfg[n] = FLUID_CFG.get(m["cor"], FLUID_CFG["agua"])
			n += 1
			if n == LIMITE:
				break
	material.set_shader_parameter("fluids", rects)
	material.set_shader_parameter("fluid_cfg", cfg)
	material.set_shader_parameter("n_fluids", n)
	material.set_shader_parameter("uv_per_px", Vector2.ONE / tamanho if tamanho.x > 0.0 else Vector2.ZERO)


const EMIT_COLS := {"agua": [Color(0.86, 0.95, 1.0), Color(0.6, 0.82, 1.0)], "lava": [Color(1.0, 0.62, 0.2), Color(1.0, 0.85, 0.4)],
	"areia": [Color(0.93, 0.78, 0.5), Color(0.78, 0.6, 0.36)]}

# partículas do cenário: gotas, respingos e névoa nas cachoeiras (água, lava ou areia) e brilhos nos cristais
func emitir(dt: float, map_emit: Array, fx, cores: Dictionary) -> void:
	if map_emit.is_empty():
		return
	for m in map_emit:
		var p: Vector2 = m["p"]
		if m["tipo"] == "cachoeira":
			var cs: Array = EMIT_COLS.get(m["cor"], EMIT_COLS["agua"])
			var w: float = m["w"]
			var h: float = m["h"]
			m["acc"] += dt * clampf(w / 3.0, 8.0, 34.0)
			while m["acc"] >= 1.0:
				m["acc"] -= 1.0
				var x: float = p.x + randf_range(-0.5, 0.5) * w
				if m["cor"] == "lava":
					# brasas subindo da lava que cai
					fx.parte({"x": x, "y": p.y + randf() * h, "vx": randf_range(-12, 12), "vy": randf_range(-70, -30),
						"life": randf_range(0.8, 1.6), "col": cs[randi() % 2], "size": randf_range(2.0, 3.5), "grav": -10.0})
				else:
					# gota caindo pela cachoeira
					fx.parte({"x": x, "y": p.y + randf() * h * 0.3, "vx": randf_range(-6, 6), "vy": randf_range(60, 120),
						"life": randf_range(0.5, 0.9), "col": cs[randi() % 2], "size": randf_range(2.0, 3.0), "grav": 420.0})
				if randf() < 0.35:
					# respingo / névoa na beirada de cima
					var c0: Color = cs[0]
					fx.parte({"x": p.x + randf_range(-0.6, 0.6) * w, "y": p.y + randf_range(-4, 10), "vx": randf_range(-20, 20), "vy": randf_range(-26, -8),
						"life": randf_range(0.5, 1.0), "col": Color(c0.r, c0.g, c0.b, 0.8), "size": randf_range(3.0, 5.0), "grav": 30.0})
		else:
			m["acc"] += dt * 3.0
			while m["acc"] >= 1.0:
				m["acc"] -= 1.0
				var col: Color = cores.get(m["cor"], Color.WHITE)
				fx.parte({"x": p.x + randf_range(-18, 18), "y": p.y + randf_range(-30, 16), "vx": randf_range(-6, 6), "vy": randf_range(-30, -14),
					"life": randf_range(0.9, 1.6), "col": col.lightened(0.35), "size": randf_range(2.0, 3.0), "grav": -4.0})
