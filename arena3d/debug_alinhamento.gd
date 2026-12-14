extends Node2D
# DEBUG DE ALINHAMENTO (F4 na Ascensão): mostra, para cada herói visível, onde a simulação
# acerta e onde o modelo está, projetado pela câmera de verdade (perspectiva, ponto a ponto):
#   - anel vermelho: hurtbox (raio 14 px da simulação) no chão, na posição do lutador;
#   - cruz amarela: posição do lutador no chão (de onde as skills saem e onde a hitbox está);
#   - cruz ciano: onde o desenho 2D (sim.transform) põe a mesma posição — tem de cair na amarela;
#   - linha verde: eixo do modelo, do pé (raiz do GLB) ao centro do tronco animado;
#   - ponto magenta: origem dos tiros na altura do peito (ALTURA_TIRO_M), 18 px à frente.
# Também serve aos testes: medir() devolve os desvios em pixels de tela.

const RAIO_HURTBOX := 14.0
var jogo   # arena3d/jogo_base.gd


func _process(_dt: float) -> void:
	queue_redraw()


static func medir(jogo, m) -> Dictionary:
	var sim = jogo.sim
	var proj := func(x: float, y: float, h: float) -> Vector2:
		return jogo.cam.unproject_position(jogo._mundo(x, y) + Vector3(0, h, 0))
	var chao: Vector2 = proj.call(m.x, m.y, 0.0)
	var desenho2d: Vector2 = sim.transform * Vector2(m.x, m.y) + sim.scr_off
	var out := {"chao": chao, "desenho2d": desenho2d, "erro_2d_px": chao.distance_to(desenho2d)}
	var d := Vector2(cos(m.f), sin(m.f))
	var origem: Vector2 = Vector2(m.x, m.y) + d * 18.0
	out["origem_tiro"] = proj.call(origem.x, origem.y, jogo.ALTURA_TIRO_M * jogo.escala_heroi())
	var adiante: Vector2 = Vector2(m.x, m.y) + d * 300.0
	out["erro_2d_300px"] = (sim.transform * adiante + sim.scr_off).distance_to(proj.call(adiante.x, adiante.y, 0.0))
	# área de skill a 300 px desenhada com main.chao_local (linearizada no seu centro):
	# erro na borda de um raio de 60 px
	var o: Vector2 = proj.call(adiante.x, adiante.y, 0.0)
	var bx: Vector2 = (proj.call(adiante.x + 8.0, adiante.y, 0.0) - o) / 8.0
	var by: Vector2 = (proj.call(adiante.x, adiante.y + 8.0, 0.0) - o) / 8.0
	var borda: Vector2 = adiante + Vector2(60.0, 0.0).rotated(m.f + 1.0)
	var aprox: Vector2 = o + bx * (borda.x - adiante.x) + by * (borda.y - adiante.y)
	out["erro_area_300px"] = aprox.distance_to(proj.call(borda.x, borda.y, 0.0))
	var modelo = jogo._modelo_do_lutador(m)
	if modelo != null:
		var raiz: Vector3 = modelo.global_position
		var centro: Vector3 = modelo.centro_pose_global()
		var alvo: Vector3 = jogo._mundo(m.x, m.y)
		out["raiz_m"] = Vector2(raiz.x - alvo.x, raiz.z - alvo.z).length()
		out["tronco_m"] = Vector2(centro.x - alvo.x, centro.z - alvo.z).length()
		out["tronco"] = jogo.cam.unproject_position(Vector3(centro.x, centro.y * 0.62, centro.z))
		out["raiz"] = jogo.cam.unproject_position(raiz)
	return out


func _draw() -> void:
	if jogo == null or jogo.sim == null or jogo.cam == null:
		return
	for m in jogo.sim.P:
		if m.hp <= 0.0:
			continue
		var r := medir(jogo, m)
		var pts := PackedVector2Array()
		for i in 25:
			var a := TAU * i / 24.0
			pts.append(jogo.cam.unproject_position(jogo._mundo(m.x + cos(a) * RAIO_HURTBOX, m.y + sin(a) * RAIO_HURTBOX)))
		draw_polyline(pts, Color(1, 0.2, 0.2), 2.0)
		if r.has("raiz"):
			draw_line(r["raiz"], r["tronco"], Color(0.3, 1, 0.4), 3.0)
			draw_circle(r["tronco"], 4.0, Color(0.3, 1, 0.4))
		_cruz(r["chao"], Color(1, 0.9, 0.2), 9.0)
		_cruz(r["desenho2d"], Color(0.2, 0.95, 1.0), 6.0)
		draw_circle(r["origem_tiro"], 5.0, Color(1, 0.3, 1))
		draw_line(r["chao"], r["origem_tiro"], Color(1, 0.3, 1, 0.5), 1.0)


func _cruz(c: Vector2, cor: Color, t: float) -> void:
	draw_line(c - Vector2(t, 0), c + Vector2(t, 0), cor, 2.0)
	draw_line(c - Vector2(0, t), c + Vector2(0, t), cor, 2.0)
