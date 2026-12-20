extends RefCounted
# Movimento modular: numeros em data/movimento.json.
static var _dados := {}
static func dados() -> Dictionary:
	if _dados.is_empty():
		var f := FileAccess.open("res://data/movimento.json", FileAccess.READ)
		if f: _dados = JSON.parse_string(f.get_as_text())
	return _dados
static func valor(cls: String, chave: String) -> float:
	var d := dados()
	var h: Dictionary = d.get("herois", {}).get(cls, {})
	if h.has(chave): return float(h[chave])
	return float(d.get("padrao", {}).get(chave, 0.08))
static func oito_direcoes(v: Vector2) -> Vector2:
	if v.length() < 0.01: return Vector2.ZERO
	var passo := PI / 4.0
	var ang: float = round(v.angle() / passo) * passo
	return Vector2.from_angle(ang) * minf(v.length(), 1.0)
