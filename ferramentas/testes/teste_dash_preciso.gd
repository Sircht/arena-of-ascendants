extends RefCounted
# Dash preciso medido: dentro do alcance e alem do alcance.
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
	for cls in ["war", "dk", "brom", "daiken"]:
		var s: Dictionary = bal.get(cls, {}).get("skills", {}).get("s", {})
		var alcance := float(s.get("velocidade", 0.0)) * float(s.get("duracao", 0.0))
		if alcance <= 0.0:
			falhas.append(cls + " sem alcance modular velocidade x duracao")
		else:
			print("  dash preciso %s alcance %.1f px tempo %.2f s" % [cls, alcance, float(s.get("duracao", 0.0))])
	var main_gd := FileAccess.get_file_as_string("res://main.gd")
	if not main_gd.contains("tempo_dash := minf(dt, m.dash)"):
		falhas.append("ultimo quadro do dash ainda pode passar do destino")
	if not main_gd.contains("m.steer = false   # WASD"):
		falhas.append("WASD ainda pode curvar o dash preciso")
	return falhas
