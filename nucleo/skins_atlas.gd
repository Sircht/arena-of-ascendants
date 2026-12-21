extends RefCounted

## Skins exclusivas do Atlas (data/skins_atlas.json): remapeia os materiais
## nomeados do modelo base aprovado, sem tocar na geometria nem no GLB.

static var _cfg: Dictionary = {}

static func cfg() -> Dictionary:
	if _cfg.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/skins_atlas.json"))
		_cfg = d if d is Dictionary else {}
	return _cfg

static func skin(id: String) -> Dictionary:
	return cfg().get("skins", {}).get(id, {})

static func splash(id: String) -> String:
	return str(skin(id).get("splash", ""))

## Skin equipada no inventario (categoria skin_atlas), ou vazio.
static func equipada(p: Dictionary) -> String:
	var eq: Dictionary = p.get("equip", {})
	var item: String = str(eq.get("skin", ""))
	if item == "skin_atlas_alpha":
		return "alpha"
	if item == "skin_atlas_beta":
		return "beta"
	return ""

## Aplica a paleta nos materiais nomeados de todas as malhas do modelo.
## Retorna quantos materiais foram remapeados.
static func aplicar(raiz: Node, id: String) -> int:
	var mats: Dictionary = skin(id).get("materiais", {})
	if mats.is_empty() or raiz == null:
		return 0
	var total := 0
	var pilha: Array = [raiz]
	while not pilha.is_empty():
		var n: Node = pilha.pop_back()
		for filho in n.get_children():
			pilha.append(filho)
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.mesh == null:
				continue
			for i in mi.mesh.get_surface_count():
				var mat: Material = mi.get_surface_override_material(i)
				if mat == null:
					mat = mi.mesh.surface_get_material(i)
				if mat == null or not mats.has(mat.resource_name):
					continue
				var copia: Material = mat.duplicate()
				var cor := Color.html(str(mats[mat.resource_name]))
				if copia is StandardMaterial3D:
					var sm := copia as StandardMaterial3D
					sm.albedo_color = Color(cor, sm.albedo_color.a)
					if sm.emission_enabled:
						sm.emission = cor
				mi.set_surface_override_material(i, copia)
				total += 1
	return total

static func modelo(id: String) -> String:
	return str(skin(id).get("modelo", ""))

static func escudo(id: String) -> String:
	return str(skin(id).get("escudo", ""))

static func pilar(id: String) -> String:
	return str(skin(id).get("pilar", ""))
