extends RefCounted
# Dash preciso medido: pouso no mouse, limite do alcance e rastro do Nocthar.
static func rodar(sim) -> Array:
	var falhas: Array = []
	var origem := Vector2(400.0, 300.0)
	var dentro: Vector2 = sim.destino_dash_preciso(origem, Vector2(460.0, 340.0), 120.0)
	if dentro.distance_to(Vector2(460.0, 340.0)) > 0.001:
		falhas.append("dash preciso dentro do alcance nao para no mouse: " + str(dentro))
	var alem: Vector2 = sim.destino_dash_preciso(origem, Vector2(700.0, 300.0), 120.0)
	if alem.distance_to(Vector2(520.0, 300.0)) > 0.001:
		falhas.append("dash preciso alem do alcance nao para no limite: " + str(alem))
	var bal = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	if float(bal.get("geral", {}).get("dash_preciso", 0.0)) < 0.5:
		falhas.append("dash_preciso desligado em data/balance.json")
	for cls in ["war", "arc", "mag", "dk", "brom", "ves", "daiken", "vorana", "mori", "aurelia", "gravion", "tekton"]:
		var s: Dictionary = bal.get(cls, {}).get("skills", {}).get("s", {})
		var alcance := float(s.get("distancia", float(s.get("velocidade", 0.0)) * float(s.get("duracao", 0.0))))
		if alcance <= 0.0:
			falhas.append(cls + " sem alcance modular do dash preciso")
		else:
			var curto: Vector2 = sim.destino_dash_preciso(origem, origem + Vector2(alcance * 0.5, 0.0), alcance)
			var erro_curto := curto.distance_to(origem + Vector2(alcance * 0.5, 0.0))
			var longo: Vector2 = sim.destino_dash_preciso(origem, origem + Vector2(alcance * 2.0, 0.0), alcance)
			var erro_longo := longo.distance_to(origem + Vector2(alcance, 0.0))
			print("  dash preciso %s alcance %.1f px erro curto %.3f erro limite %.3f" % [cls, alcance, erro_curto, erro_longo])
			if erro_curto > 0.001 or erro_longo > 0.001:
				falhas.append(cls + " com erro de pouso no dash preciso")
	# Nocthar: em dash curto de 60 px, a zona inteira fica entre 400 e 460.
	var destino_curto := Vector2(460.0, 300.0)
	var pontos: Array = sim.pontos_rastro_dash(origem, destino_curto, 28.0)
	if pontos.size() != 3:
		falhas.append("rastro do Nocthar sem tres pontos no dash curto")
	var inicio_zona := 999999.0
	var fim_zona := -999999.0
	for ponto in pontos:
		inicio_zona = minf(inicio_zona, ponto.x - ponto.z)
		fim_zona = maxf(fim_zona, ponto.x + ponto.z)
	print("  rastro Nocthar curto inicio %.1f fim %.1f destino %.1f comprimento %.1f" % [inicio_zona, fim_zona, destino_curto.x, fim_zona - inicio_zona])
	if absf(inicio_zona - origem.x) > 0.001 or absf(fim_zona - destino_curto.x) > 0.001:
		falhas.append("zona de slow do Nocthar nao acompanha o dash curto")
	var main_gd := FileAccess.get_file_as_string("res://main.gd")
	if not main_gd.contains('const DASH_PRECISO_HEROIS := ["war", "arc", "mag", "dk", "brom", "ves", "daiken", "vorana", "mori", "aurelia", "gravion", "tekton"]'):
		falhas.append("heroi fora do dash preciso todos")
	if not main_gd.contains("tempo_dash := minf(dt, m.dash)"):
		falhas.append("ultimo quadro do dash ainda pode passar do destino")
	if not main_gd.contains("m.steer = false   # WASD"):
		falhas.append("WASD ainda pode curvar o dash preciso")
	var mag_gd := FileAccess.get_file_as_string("res://herois/skills_mag.gd")
	if not mag_gd.contains("m.dash_destino_x"):
		falhas.append("blink do Boreas sem destino medido do mouse")
	var dk_gd := FileAccess.get_file_as_string("res://herois/skills_dk.gd")
	if not dk_gd.contains("pontos_rastro_dash(origem, destino") or dk_gd.contains("30.0 + i * 50.0"):
		falhas.append("rastro do Nocthar ainda usa comprimento fixo")
	var ves_gd := FileAccess.get_file_as_string("res://herois/skills_ves.gd")
	if not ves_gd.contains("if t != null and g.hyp(t.x - m.ax") or not ves_gd.contains("m.dash_destino_x"):
		falhas.append("Vesper sem excecao do marcado ou sem pouso medido sem marcado")
	if not main_gd.contains("dash timer decrementa"):
		falhas.append("dash ainda herda velocidade e desliza")
	if not main_gd.contains("parede encerra dash"):
		falhas.append("dash parede nao encerra sem deslizar")
	if not main_gd.contains("destino parede"):
		falhas.append("destino dash dentro parede")
	return falhas
