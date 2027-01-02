extends RefCounted
# Mori Grand Circus: corpo próprio com os mesmos clipes e ossos, lanterna própria no chão, picadeiro e lona,
# confete, cor e desenho dos efeitos, posse e avatar. O Mori normal não muda.
# Devolve a lista de problemas (vazia = tudo certo).

const Skins := preload("res://nucleo/skins_heroi.gd")
const COL := preload("res://nucleo/colecao.gd")
const VAL := preload("res://rede/validacao.gd")
const DOJO := preload("res://nucleo/dojo.gd")
const CONSOLE := preload("res://nucleo/admin_console.gd")
const Visual := preload("res://arena3d/heroi_visual_3d.gd")
const LANTERNA := preload("res://arena3d/mori_lanterna_3d.gd")
const EFEITOS := preload("res://nucleo/efeitos_skill.gd")
const ITEM := "skin_mori_circo"
const TETO_TRIANGULOS := 19000      # o Mori normal tem 25.584


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Mori Grand Circus: " + s)
	var d: Dictionary = Skins.dados("mori", "circo")
	for campo in ["modelo", "splash", "recorte"]:
		if not FileAccess.file_exists(str(d.get(campo, ""))):
			falha.call("arquivo do campo %s não existe" % campo)
	var recorte := Image.load_from_file(ProjectSettings.globalize_path(str(d.get("recorte", ""))))
	if recorte == null or recorte.get_pixel(0, 0).a > 0.0 or recorte.get_width() > recorte.get_height():
		falha.call("recorte precisa ter fundo transparente e não ser deitado")
	var splash := Image.load_from_file(ProjectSettings.globalize_path(str(d.get("splash", ""))))
	if splash == null or splash.get_width() < 1920 or splash.get_height() < 1080:
		falha.call("splash menor que Full HD: aparece borrada no hub")
	_colecao(falha)
	_corpo(sim, falha)
	_lanterna(falha)
	_efeitos(sim, falha)
	if VAL.limpar_skins({"mori": "circo", "war": "circo"}) != {"mori": "circo"}:
		falha.call("a sala em rede não reconhece a skin")
	if DOJO.skins_de("mori").size() != 2:
		falha.call("o simulador do Dojo não lista as skins certas")
	return problemas


static func _colecao(falha: Callable) -> void:
	var p := {"colecao": [], "equip": {}, "gold": 0}
	var achar := func(cat: String, id: String) -> Dictionary:
		for it in COL.itens(p, cat, "Teste", {}, ""):
			if str(it["id"]) == id:
				return it
		return {}
	if COL.equipar(p, "skins", achar.call("skins", ITEM), "")["ok"] or achar.call("icones", "ico_avatar_mestre")["tem"]:
		falha.call("liberada para quem não tem")
	if not CONSOLE.dar_item(p, ITEM)["alterou"]:
		falha.call("o console de admin não entrega a skin")
	COL.equipar(p, "skins", achar.call("skins", ITEM), "")
	if Skins.equipadas(p) != {"mori": "circo"}:
		falha.call("equipada, não valeu só para o Mori")
	if not achar.call("icones", "ico_avatar_mestre")["tem"]:
		falha.call("o avatar não veio junto com a skin")
	if not ResourceLoader.exists(COL.arte_do_item(ITEM)):
		falha.call("sem miniatura na Coleção")


static func _corpo(sim, falha: Callable) -> void:
	var normal = Visual.new()
	var skin = Visual.new()
	sim.add_child(normal)
	sim.add_child(skin)
	normal.configurar("mori")
	if not skin.configurar("mori", "", "circo"):
		falha.call("GLB não carregou")
	else:
		for n in normal.ap.get_animation_list():
			if not skin.ap.has_animation(n) or absf(skin.ap.get_animation(n).length - normal.ap.get_animation(n).length) > 0.001:
				falha.call("clipe %s falta ou dura outro tempo" % n)
		for i in range(normal.esqueleto.get_bone_count()):
			if skin.esqueleto.find_bone(normal.esqueleto.get_bone_name(i)) < 0:
				falha.call("falta o osso %s" % normal.esqueleto.get_bone_name(i))
		if _triangulos(skin) > TETO_TRIANGULOS:
			falha.call("modelo pesado demais: %d triângulos" % _triangulos(skin))
	normal.free()
	skin.free()


## Mesmo obelisco na luta: pedra no Mori normal, malabar na skin.
static func _lanterna(falha: Callable) -> void:
	var normal: Array = LANTERNA.lanterna_de("")
	var skin: Array = LANTERNA.lanterna_de("circo")
	for p in [normal, skin]:
		if p[0] == null or p[1] == null:
			falha.call("a lanterna do chão não foi recortada do modelo")
			return
	if normal[0] == skin[0]:
		falha.call("a lanterna do chão continua a do Mori normal")
	var altura: float = (skin[0] as ArrayMesh).get_aabb().size.y
	if altura < 0.2 or altura > 0.8:
		falha.call("lanterna do chão com altura estranha: %.2f m" % altura)


static func _efeitos(sim, falha: Callable) -> void:
	var receitas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/efeitos_skill/mori.json"))
	var pele: Dictionary = receitas["variantes"]["circo"]
	for cor in receitas["paleta"]:
		if str(pele["paleta"].get(cor, "")) in ["", str(receitas["paleta"][cor])]:
			falha.call("a cor '%s' continua a do Mori normal" % cor)
	var tem := func(r: Dictionary, campo: String, valor: String) -> bool:
		return r.values().any(func(f): return f is Array and f.any(func(c): return c is Dictionary and str(c.get(campo, "")) == valor))
	for sk in receitas["skills"]:
		var normal: Dictionary = EFEITOS.receita("mori/" + sk)
		var skin: Dictionary = EFEITOS.receita("mori/" + sk, "circo")
		if sk in pele["a_mais"] and (not tem.call(skin, "tipo", "confete") or tem.call(normal, "tipo", "confete")):
			falha.call("o confete de %s falta na skin, ou apareceu no Mori normal" % sk)
		for troca in pele["texturas"]:
			if tem.call(skin, "textura", troca["de"]) or tem.call(normal, "textura", troca["textura"]):
				falha.call("desenho trocado errado em %s: %s" % [sk, troca["de"]])
			if not ResourceLoader.exists("res://assets/vfx/%s.png" % troca["textura"]):
				falha.call("desenho que não existe: " + troca["textura"])
		for troca in pele["cenas"]:
			if tem.call(skin, "cena", troca["de"]) or tem.call(normal, "cena", troca["cena"]):
				falha.call("cena trocada errada em %s: %s" % [sk, troca["de"]])
	for caminho in ["jardim_circo", "vigilia_circo", "fantasmas"]:
		var cena = load("res://assets/mori/efeitos/%s.tscn" % caminho).instantiate()
		sim.add_child(cena)
		cena.andar(0.5, 2.0, 0.3)
		if cena.has_method("inimigo"):
			cena.inimigo(true)
		cena.free()


static func _triangulos(raiz: Node) -> int:
	var n := 0
	for mi in raiz.find_children("*", "MeshInstance3D", true, false):
		for s in range(mi.mesh.get_surface_count()):
			n += (mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return n
