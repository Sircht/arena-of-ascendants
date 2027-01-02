extends RefCounted

## Regressao: skins exclusivas Atlas Alpha/Beta, resgate e inventario.
static func rodar(_sim) -> Array:
	var erros: Array = []
	var skins = load("res://nucleo/skins_atlas.gd")
	var colecao = load("res://nucleo/colecao.gd")
	for id in ["alpha", "beta"]:
		var s: Dictionary = skins.skin(id)
		if s.is_empty(): erros.append("skin Atlas ausente: " + id)
		if not FileAccess.file_exists(skins.splash(id)): erros.append("splash skin ausente: " + id)
	var p: Dictionary = {"colecao": [], "equip": {}, "ouro": 0, "codigos_resgatados": []}
	colecao.conceder_pacote_alpha(p)
	if not colecao.possui(p, "skin_atlas_alpha"): erros.append("inventario sem Atlas Alpha apos conceder")
	for alvo in ["skin_atlas_alpha", "skin_atlas_beta"]:
		if alvo == "skin_atlas_beta":
			colecao.conceder_pacote_beta(p)
			if not colecao.possui(p, alvo): erros.append("pacote beta sem Atlas Beta")
		var item: Dictionary = {}
		for it in colecao.itens(p, "skins", "Teste", {}, ""):
			if str(it.get("id", "")) == alvo: item = it
		colecao.equipar(p, "skins", item, "")
		var esperado := "alpha" if alvo.ends_with("alpha") else "beta"
		if skins.equipada(p) != esperado: erros.append(alvo + " nao equipou")
	if colecao.itens(p, "skins", "Teste", {}, "").size() != 11: erros.append("categoria skins deveria ter 11 itens")
	# Regressao 21/12/2026: meta da skin tem que nascer no pilar, senao o pool
	# recria o pilar todo frame e a indentacao errada derruba o preload do teste.
	var fonte := FileAccess.get_file_as_string("res://arena3d/jogo_base.gd")
	var inicio := fonte.find("func _criar_pilar_atlas")
	var trecho := fonte.substr(inicio, 6000) if inicio >= 0 else ""
	if not trecho.contains("no.set_meta(\"skin\", skin)"):
		erros.append("pilar Atlas sem meta de skin na funcao criadora")
	_pilares(erros)
	return erros


# Regressao 22/12/2026: os tres pilares saiam iguais. Mesma forma, cor diferente em cada skin.
static func _pilares(erros: Array) -> void:
	var cena = load("res://arena3d/jogo_base.gd").new()
	var vistos := {}
	var pontos := -1
	for id in ["", "alpha", "beta"]:
		var no: Node3D = cena._criar_pilar_atlas(id)
		var pedra: Mesh = (no.get_child(0) as MeshInstance3D).mesh
		var malha: Array = pedra.surface_get_arrays(0)
		var n: int = (malha[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		if pontos >= 0 and n != pontos: erros.append("pilar Atlas mudou de forma na skin " + id)
		pontos = n
		# Regressao 22/12/2026: os veios eram riscos soltos no ar. Agora sao pintados na propria pedra.
		var veio: StandardMaterial3D = (no.get_child(0) as MeshInstance3D).material_override
		if no.get_child_count() != 1: erros.append("pilar Atlas com veio solto da pedra na skin '%s'" % id)
		if veio.emission_texture == null or veio.detail_albedo == null: erros.append("pilar Atlas sem a imagem dos veios na skin '%s'" % id)
		var com_veio := 0
		for uv in (malha[Mesh.ARRAY_TEX_UV2] as PackedVector2Array):
			if uv.distance_to(Vector2(0.999, 0.999)) > 0.001: com_veio += 1
		if com_veio == 0 or com_veio == n: erros.append("veios do pilar Atlas fora dos blocos certos na skin '%s'" % id)
		var cor := "%s %s" % [(malha[Mesh.ARRAY_COLOR] as PackedColorArray)[0].to_html(), veio.emission.to_html()]
		if vistos.has(cor): erros.append("pilar Atlas igual em '%s' e '%s'" % [vistos[cor], id])
		vistos[cor] = id
	cena.free()
