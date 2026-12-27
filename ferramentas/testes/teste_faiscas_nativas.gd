extends RefCounted
# As faíscas têm duas versões: C++ (nativo/src/faiscas.cpp) e GDScript (mundo/fx.gd, para quando a biblioteca não
# abre). As duas têm de dar a mesma luta de faíscas, e o arquivo compilado tem de vir do código que está no projeto.

const FX := preload("res://mundo/fx.gd")
const FONTES := "res://nativo/src"
const MARCA := "res://nativo/bin/fontes.sha256"


static func marca_das_fontes() -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	var nomes := Array(DirAccess.get_files_at(FONTES)).filter(func(n): return n.get_extension() in ["cpp", "h"])
	nomes.sort()
	for n in nomes:
		ctx.update((n + "\n" + FileAccess.get_file_as_string(FONTES.path_join(n)).replace("\r\n", "\n")).to_utf8_buffer())
	return ctx.finish().hex_encode()


static func rodar(_principal) -> Array:
	var problemas: Array = []
	if FileAccess.get_file_as_string(MARCA).strip_edges() != marca_das_fontes():
		problemas.append("Faíscas: nativo/src mudou e a biblioteca não foi compilada de novo (nativo/LEIA-ME.md)")
	var a = FX.new()
	if a.faiscas == null:
		if OS.get_name() in ["Windows", "Linux"]:
			problemas.append("Faíscas: a biblioteca nativa não abriu")
		return problemas
	var b = FX.new()
	b.faiscas = null
	for fx in [a, b]:
		seed(77)
		fx.burst(100.0, 50.0, Color(1, 0.4, 0.2, 0.5), 40, 220.0, 0.5, 3.0, 420.0)
		fx.sparks(-30.0, 12.0, 0.7, Color.CYAN, 20)
		fx.pixel_burst(5.0, 5.0, Color.PURPLE, 30)
	if a.faiscas.quantas() != b.parts.size() or b.parts.is_empty():
		problemas.append("Faíscas: C++ criou %d e o GDScript %d" % [a.faiscas.quantas(), b.parts.size()])
	for q in range(40):
		var dt := 0.004 + 0.0007 * q
		a._passo_partes(dt)
		b._passo_partes(dt)
		var e: PackedFloat64Array = a.faiscas.estado()
		if e.size() != b.parts.size() * 5:
			problemas.append("Faíscas: no passo %d sobraram %d em C++ e %d no GDScript" % [q, e.size() / 5, b.parts.size()])
			break
		var pior := 0.0
		for i in range(b.parts.size()):
			var campos := ["x", "y", "vx", "vy", "t"]
			for c in range(5):
				pior = maxf(pior, absf(e[i * 5 + c] - float(b.parts[i][campos[c]])))
		if pior > 0.000001:
			problemas.append("Faíscas: no passo %d as contas diferem em %f" % [q, pior])
			break
	a.limpar_partes()
	if a.faiscas.quantas() != 0:
		problemas.append("Faíscas: limpar_partes não limpou")
	return problemas
