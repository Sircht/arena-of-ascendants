class_name Passos
extends RefCounted
## Passos por superficie (build-549): som sintetizado proprio (sem
## sample externo), curto e discreto, com cadencia pela velocidade
## e audibilidade/pan pela distancia ao ouvinte. Parametros em
## data/audio.json > passos (modular: nao hardcodar numeros aqui).
const MIX = preload("res://nucleo/mixagem.gd")
const SUPERFICIES := ["grama", "gelo", "areia", "lava", "pedra", "madeira"]
const TAXA := 22050
static func cfg() -> Dictionary:
	var d = MIX.cfg().get("passos", {})
	return d if typeof(d) == TYPE_DICTIONARY else {}
static func num(chave: String, padrao: float) -> float:
	return float(cfg().get(chave, padrao))
static func superficie_em(map_id: String, pos: Vector2, centro: Vector2, ppm: float) -> String:
	if map_id == "dojo":
		return "madeira"
	if map_id == "deserto":
		return "areia"
	# Caminho de pedra = laje do kit sob o pe, tambem fora do centro
	# (antes a avenida de laje_pedra caia no quadrante: grama/gelo/areia/lava).
	var laje := superficie_kit(instancias_kit(), (pos - centro) / ppm)
	if laje != "":
		return laje
	if pos.distance_to(centro) <= num("raio_centro_m", 8.0) * ppm:
		return "pedra"
	var oeste := pos.x < centro.x
	var norte := pos.y < centro.y
	if norte:
		return "grama" if oeste else "gelo"
	return "areia" if oeste else "lava"
static func intervalo_s(vel_ms: float) -> float:
	var base := num("cadencia_s", 0.5)
	if vel_ms <= 0.1:
		return base
	var bruto := base * num("velocidade_referencia_ms", 6.5) / vel_ms
	return clampf(bruto, num("cadencia_min_s", 0.42), num("cadencia_max_s", 0.62))
static func audibilidade(dist_m: float, proprio: bool) -> Dictionary:
	if proprio:
		return {"vol_db": num("volume_proprio_db", -15.0), "corte_hz": 12000.0}
	var alcance := num("alcance_m", 18.0)
	if dist_m >= alcance:
		return {"vol_db": -60.0, "corte_hz": 900.0}
	# Longe = mais baixo e abafado (timbre escurece com a distancia).
	var t := clampf((dist_m - 2.0) / 12.0, 0.0, 1.0)
	var corte := lerpf(9000.0, 1400.0, t * t)
	var vol := num("volume_outro_db", -17.0) - maxf(0.0, dist_m - 4.0) * 1.15
	return {"vol_db": vol, "corte_hz": corte}
static func pan_de(delta_m: Vector2) -> float:
	return clampf(delta_m.x / 8.0, -0.85, 0.85)
static func montar(dados: PackedByteArray) -> AudioStreamWAV:
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.stereo = true
	s.mix_rate = TAXA
	s.data = dados
	return s
static func gerar(superficie: String, variante: int, corte_hz: float, pan: float) -> AudioStreamWAV:
	var sups: Dictionary = cfg().get("superficies", {})
	var p: Dictionary = sups.get(superficie, {})
	var dur := float(p.get("dur_s", 0.14))
	var n := int(dur * TAXA)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(hash(superficie)) + variante * 7919 + 17
	var corte := minf(float(p.get("corte_hz", 3500.0)), corte_hz)
	corte *= rng.randf_range(0.94, 1.06)
	var a := clampf(1.0 - exp(-TAU * corte / TAXA), 0.01, 1.0)
	var a2 := clampf(1.0 - exp(-TAU * 300.0 / TAXA), 0.01, 1.0)
	var corpo := float(p.get("corpo", 0.2))
	var tom := float(p.get("tom_hz", 180.0)) * rng.randf_range(0.96, 1.04)
	var ganho := float(p.get("ganho", 0.8))
	var cliques := int(p.get("cliques", 0))
	var clique_hz := float(p.get("clique_hz", 0.0))
	# Pico final configuravel: a normalizacao abaixo apagava o ganho,
	# entao volume discreto por superficie se faz aqui (pedra < padrao).
	var pico_alvo := float(p.get("pico", 0.55))
	var inicios: Array[int] = []
	for c in cliques:
		# 1o clique no contato do pe (t=0); os demais sao grao solto.
		inicios.append(0 if c == 0 else int(rng.randf_range(0.15, 0.75) * n))
	var amostras := PackedFloat32Array()
	amostras.resize(n)
	var lp := 0.0
	var lp2 := 0.0
	var pico := 0.001
	for i in n:
		var t := float(i) / TAXA
		var branco := rng.randf_range(-1.0, 1.0)
		lp += a * (branco - lp)
		lp2 += a2 * (lp - lp2)
		var ruido := lp - lp2 * 0.6
		var env := minf(1.0, t / 0.003) * exp(-t / (dur / 3.2))
		var v := ruido * (1.0 - corpo) + sin(TAU * tom * t) * corpo * exp(-t / (dur / 2.2))
		for ini in inicios:
			if i >= ini:
				var tc := float(i - ini) / TAXA
				v += sin(TAU * clique_hz * tc) * 0.55 * exp(-tc / 0.012)
		v *= env * ganho
		amostras[i] = v
		pico = maxf(pico, absf(v))
	var dados := PackedByteArray()
	dados.resize(n * 4)
	var gl := sqrt(0.5 * (1.0 - clampf(pan, -1.0, 1.0)))
	var gr := sqrt(0.5 * (1.0 + clampf(pan, -1.0, 1.0)))
	for i in n:
		var v := amostras[i] / pico * pico_alvo
		dados.encode_s16(i * 4, int(clampf(v * gl * 1.414, -1.0, 1.0) * 32767.0))
		dados.encode_s16(i * 4 + 2, int(clampf(v * gr * 1.414, -1.0, 1.0) * 32767.0))
	return montar(dados)
static func medir(s: AudioStreamWAV) -> Dictionary:
	var n := s.data.size() / 4
	var pico := 0.0
	var soma := 0.0
	for i in n:
		var v := float(s.data.decode_s16(i * 4)) / 32768.0
		pico = maxf(pico, absf(v))
		soma += v * v
	return {"dur_s": float(n) / TAXA, "pico": pico, "rms": sqrt(soma / maxf(1.0, float(n)))}

## Superficie pela laje do kit modular (2x2 m) sob o pe: caminho de pedra
## fora do centro tambem e pedra (antes so o raio do centro contava, e a
## avenida de laje_pedra soava grama/terra/areia pelo quadrante).
## Retorna "" quando nao ha laje de chao no ponto.
static func superficie_kit(instancias: Array, p: Vector2) -> String:
	for inst in instancias:
		if typeof(inst) != TYPE_DICTIONARY:
			continue
		var peca := String(inst.get("peca", ""))
		if not peca.begins_with("laje_"):
			continue
		var pos: Array = inst.get("pos", [])
		if pos.size() < 3:
			continue
		if absf(p.x - float(pos[0])) > 1.0 or absf(p.y - float(pos[2])) > 1.0:
			continue
		match peca:
			"laje_pedra", "laje_pedra_quente", "laje_clara":
				return "pedra"
			"laje_grama":
				return "grama"
			"laje_terra":
				return "terra"
			_:
				return ""
	return ""

static var _kit_cache: Array = []

## Instancias do kit da ilha (cache; o JSON e a mesma fonte do visual).
static func instancias_kit() -> Array:
	if not _kit_cache.is_empty():
		return _kit_cache
	var f := FileAccess.open("res://data/mapa_ilha_kit.json", FileAccess.READ)
	if f == null:
		return _kit_cache
	var d: Variant = JSON.parse_string(f.get_as_text())
	if typeof(d) == TYPE_DICTIONARY:
		var inst: Variant = (d as Dictionary).get("instancias", [])
		if typeof(inst) == TYPE_ARRAY:
			_kit_cache = inst
	return _kit_cache
