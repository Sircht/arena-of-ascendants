extends RefCounted
# Regras de habilidades compartilhadas pelo controle local e simulação.

static func destino_dash_preciso(origem: Vector2, mouse: Vector2, alcance: float) -> Vector2:
	var delta := mouse - origem
	var dist := delta.length()
	if dist <= 0.001 or alcance <= 0.0:
		return origem
	return origem + delta * (minf(dist, alcance) / dist)

static func pontos_rastro_dash(origem: Vector2, destino: Vector2, raio_maximo: float) -> Array:
	var distancia := origem.distance_to(destino)
	if distancia <= 0.001 or raio_maximo <= 0.0:
		return []
	var direcao := (destino - origem) / distancia
	var raio := minf(raio_maximo, distancia * 0.25)
	var meio := origem.lerp(destino, 0.5)
	return [
		Vector3(origem.x + direcao.x * raio, origem.y + direcao.y * raio, raio),
		Vector3(meio.x, meio.y, raio),
		Vector3(destino.x - direcao.x * raio, destino.y - direcao.y * raio, raio),
	]

static func queue_press(g, m, k: String, em_si := false) -> void:
	if k == "p":
		if g.net.is_client_match() and not g.P.is_empty() and m == g.P[0]:
			g.net.send_press("p")   # em rede quem usa a poção é o anfitrião
			return
		g.use_pocao(m)
		return
	if g.net.is_client_match() and not g.P.is_empty() and m == g.P[0]:
		g.net.send_press(k, em_si)   # em rede quem usa a skill é o anfitrião
		return
	if m.cls == "sirius" and k in ["q", "qs", "qc"]:
		g.SK["sirius"].tecla(m, k)
	if k in ["qs", "qc"]:
		return   # soltar e cancelar a Lança não são skill
	if em_si:
		m.em_si[k] = true
	else:
		m.em_si.erase(k)
	m.set("p" + k, true)
	if not g.P.is_empty() and m == g.P[0]:
		g.in_buf[k] = g.BUF_T
	elif m.peer != 0:
		m.buf[k] = g.BUF_T

static func press_skill(g, m, k: String) -> void:
	var ind: String = g.sk(m, k).get("indicador", "linha")
	var instant: bool = ind == "nenhum" or g.gv("conjurar_ao_soltar", 1.0) < 0.5 or (m.cls == "dk" and k == "e" and m.mark_t > 0.0) \
		or (m.cls == "aurelia" and k == "r" and g.SK["aurelia"].na_ult(m)) \
		or (m.cls == "sirius" and ((k == "r" and g.SK["sirius"].na_ult(m)) or (k == "q" and g.SK["sirius"].lobo(m) and g.SK["sirius"].orbe(g, m) != null))) \
		or (m.cls == "gravion" and k == "q" and g.SK["gravion"].esfera(g, m) != null)   # o segundo toque sai na hora
	if m.cls == "sirius" and k == "r" and not g.SK["sirius"].lobo(m):
		g.sfx.play("click", -8.0, 0.7)   # a ult só existe como Raijin
		return
	if instant:
		g.queue_press(m, k)
	else:
		m.aim = k
		if m.cls == "sirius" and k == "q" and not g.SK["sirius"].lobo(m):
			g.lanca_segura = true
			g.queue_press(m, "q")   # a Lança carrega enquanto a tecla está presa
