extends RefCounted
# Testes do kit modular do mapa (mapa definitivo parte 1): dados validos,
# cenario fora da area jogavel (sem colisao invisivel nem parede falsa),
# moitas iguais as de gameplay e montagem em poucos MultiMesh.

const KIT := preload("res://arena3d/mapa_kit.gd")
const MAPA := preload("res://arena3d/mapa_ilha.gd")
# retangulos "vazio" de mapa_ilha.gd: dentro deles o corpo ja e bloqueado,
# entao vegetacao ali e honesta
const VAZIOS := [
	Rect2(28.0, 22.0, 5.0, 5.0), Rect2(-33.0, 22.0, 5.0, 5.0),
	Rect2(28.0, -27.0, 5.0, 5.0), Rect2(-33.0, -27.0, 5.0, 5.0),
	Rect2(16.5, -27.0, 7.0, 2.0), Rect2(-23.5, 25.0, 7.0, 2.0),
	Rect2(-33.0, -16.5, 2.0, 6.0), Rect2(31.0, 10.5, 2.0, 6.0),
]


static func rodar(_sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Mapa kit: " + s)
	var dados: Dictionary = KIT.carregar()
	if dados.is_empty():
		falha.call("data/mapa_ilha_kit.json nao carregou")
		return problemas
	for p in KIT.validar(dados):
		falha.call(str(p))
	var instancias: Array = dados.get("instancias", [])
	if instancias.size() < 150:
		falha.call("so %d instancias, kit de borda sumiu" % instancias.size())
	for inst in instancias:
		var nome := str(inst.get("peca", ""))
		if nome == "moita" or nome.begins_with("laje_") or nome in ["praca_solar", "raio_solar"]:
			continue   # moita andavel e pecas de chao: podem ficar dentro
		var pos := Vector2(float(inst.get("x", 0.0)), float(inst.get("z", 0.0)))
		if absf(pos.x) < 33.0 and absf(pos.y) < 27.0:
			var em_vazio := false
			for v in VAZIOS:
				if (v as Rect2).grow(0.6).has_point(pos):
					em_vazio = true
			if not em_vazio:
				falha.call("peca %s dentro da area jogavel em %s (parede falsa)" % [nome, pos])
	# moitas do JSON = moitas de gameplay do mapa (posicao e tamanho)
	var mapa = MAPA.new()
	var do_json: Array = KIT.moitas_de(dados)
	if do_json.size() != mapa.moitas.size():
		falha.call("moitas do JSON %d, do mapa %d" % [do_json.size(), mapa.moitas.size()])
	else:
		for i in range(do_json.size()):
			for k in range(4):
				if absf(float(do_json[i][k]) - float(mapa.moitas[i][k])) > 0.01:
					falha.call("moita %d diverge do gameplay" % i)
	# montagem real: muitas instancias, poucos MultiMesh
	mapa.construir()
	var stats: Dictionary = mapa.kit_stats
	if int(stats.get("instancias", 0)) != instancias.size():
		falha.call("montou %d de %d instancias" % [int(stats.get("instancias", 0)), instancias.size()])
	if int(stats.get("multimeshes", 999)) > 40:
		falha.call("%d multimeshes, agrupamento quebrou" % int(stats.get("multimeshes", 0)))
	print("   mapa kit: %d instancias, %d subpartes, %d multimeshes, pecas %s, ok = %s" % [
		int(stats.get("instancias", 0)), int(stats.get("subpartes", 0)),
		int(stats.get("multimeshes", 0)), str(stats.get("por_peca", {}).keys()),
		problemas.is_empty()])
	mapa.free()
	return problemas
