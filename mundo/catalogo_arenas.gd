extends RefCounted
const ARENA_PATH := "res://data/arena.json"
const MAPS_DIR := "res://data/mapas/"

static func convert_old_prop(o: Dictionary) -> void:
	var tipo := str(o.get("tipo", "bloco"))
	if tipo == "muro":
		var l := float(o.get("largura", 112))
		var a := float(o.get("profundidade", 30))
		o["tipo"] = "muro_ruina" if l >= a else "rochas_musgo"
		if l < a and not o.has("escala"):
			o["escala"] = minf(3.0, a / maxf(l, 1.0) * 0.6)  # pedras em pé: desenha do tamanho do muro
	elif tipo == "bloco":
		o["tipo"] = "rochas_musgo"


static func map_path(n: String) -> String:
	return ARENA_PATH if n == "arena" else MAPS_DIR + n + ".json"


static func list_maps() -> Array:
	var out := ["arena"]
	var d := DirAccess.open(MAPS_DIR)
	if d != null:
		var names: Array = []
		for f in d.get_files():
			if f.ends_with(".json"):
				names.append(f.get_basename())
		names.sort()
		out.append_array(names)
	return out


static func arena_options(arena_opts: Array) -> Array:
	if arena_opts.is_empty():
		arena_opts.append_array([{"id": "", "nome": "Padrão", "fundo": "ceu" if FileAccess.file_exists(map_path("ceu")) else ""}, {"id": "aleatoria", "nome": "Aleatória", "fundo": ""}])
		for n in list_maps():
			var nome: String = "Santuário" if n == "arena" else n.capitalize()
			var fundo := ""
			var f := FileAccess.open(map_path(n), FileAccess.READ)
			if f != null:
				var d = JSON.parse_string(f.get_as_text())
				if d is Dictionary:
					nome = str(d.get("nome", nome))
					fundo = str(d.get("fundo", ""))
			arena_opts.append({"id": n, "nome": nome, "fundo": fundo})
	return arena_opts
