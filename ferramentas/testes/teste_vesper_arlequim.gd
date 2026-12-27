extends RefCounted
# Vesper Reflexo da Loucura: corpo próprio com os mesmos clipes e impactos da normal, cor dos efeitos,
# posse, avatar que vem junto e mais leve que a Vesper normal. A Vesper normal não muda.
# Devolve a lista de problemas (vazia = tudo certo).

const Skins := preload("res://nucleo/skins_heroi.gd")
const COL := preload("res://nucleo/colecao.gd")
const VAL := preload("res://rede/validacao.gd")
const DOJO := preload("res://nucleo/dojo.gd")
const CONSOLE := preload("res://nucleo/admin_console.gd")
const Visual := preload("res://arena3d/heroi_visual_3d.gd")
const ITEM := "skin_vesper_arlequim"


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Vesper Reflexo da Loucura: " + s)
	var d: Dictionary = Skins.dados("ves", "arlequim")
	for campo in ["modelo", "splash", "recorte"]:
		if not FileAccess.file_exists(str(d.get(campo, ""))):
			falha.call("arquivo do campo %s não existe" % campo)
	var recorte := Image.load_from_file(ProjectSettings.globalize_path(str(d.get("recorte", ""))))
	if recorte == null or recorte.get_pixel(0, 0).a > 0.0 or recorte.get_width() > recorte.get_height():
		falha.call("recorte precisa ter fundo transparente e não ser deitado")
	_colecao(falha)
	_corpo(sim, falha)
	_marca(sim, falha)
	var splash := Image.load_from_file(ProjectSettings.globalize_path(str(d.get("splash", ""))))
	if splash == null or splash.get_width() < 1920 or splash.get_height() < 1080:
		falha.call("splash menor que Full HD: aparece borrada no hub")
	var receitas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/efeitos_skill/ves.json"))
	for cor in receitas["paleta"]:
		if not (receitas["variantes"]["arlequim"]["paleta"] as Dictionary).has(cor):
			falha.call("a cor '%s' continua a da Vesper normal" % cor)
	if VAL.limpar_skins({"ves": "arlequim", "war": "arlequim"}) != {"ves": "arlequim"}:
		falha.call("a sala em rede não reconhece a skin")
	if DOJO.skins_de("ves").size() != 2 or DOJO.skins_de("atlas").size() != 3:
		falha.call("o simulador do Dojo não lista as skins certas")
	return problemas


static func _colecao(falha: Callable) -> void:
	var p := {"colecao": [], "equip": {}, "gold": 0}
	var achar := func(cat: String, id: String) -> Dictionary:
		for it in COL.itens(p, cat, "Teste", {}, ""):
			if str(it["id"]) == id:
				return it
		return {}
	if COL.equipar(p, "skins", achar.call("skins", ITEM), "")["ok"] or achar.call("icones", "ico_avatar_reflexo")["tem"]:
		falha.call("liberada para quem não tem")
	if not CONSOLE.dar_item(p, ITEM)["alterou"]:
		falha.call("o console de admin não entrega a skin")
	COL.equipar(p, "skins", achar.call("skins", ITEM), "")
	if Skins.equipada("ves", p) != "arlequim" or Skins.equipadas(p) != {"ves": "arlequim"}:
		falha.call("equipada, não valeu só para a Vesper")
	if not achar.call("icones", "ico_avatar_reflexo")["tem"]:
		falha.call("o avatar não veio junto com a skin")
	if not ResourceLoader.exists(COL.arte_do_item(ITEM)):
		falha.call("sem miniatura na Coleção")


# a marca do E leva a skin de quem marcou, e volta à normal quando outra Vesper marca
static func _marca(sim, falha: Callable) -> void:
	var antes := [sim.P, sim.state, sim.mode]
	sim.mode = "1x1"
	sim.state = "play"
	var c: Vector2 = sim.CENTER
	var lutador := func(cls: String, time: int, x: float):
		var m = sim.make_team_fighter(cls, time, 0)
		m.x = x
		m.y = c.y
		return m
	var ves = lutador.call("ves", 0, c.x)
	var alvo = lutador.call("war", 1, c.x + 80.0)
	sim.P = [ves, alvo]
	for skin in ["arlequim", ""]:
		ves.skin_eq = skin
		ves.ax = alvo.x
		ves.ay = alvo.y
		sim.SK["ves"].e_marca(sim, ves)
		if alvo.ves_marcado_t <= 0.0 or alvo.ves_marca_skin != skin:
			falha.call("marca do E com a skin errada (esperava '%s')" % skin)
	if not ResourceLoader.exists(str(Skins.dados("ves", "arlequim").get("marca", ""))):
		falha.call("símbolo da marca não existe")
	sim.P = antes[0]
	sim.state = antes[1]
	sim.mode = antes[2]


static func _corpo(sim, falha: Callable) -> void:
	var normal = Visual.new()
	var skin = Visual.new()
	sim.add_child(normal)
	sim.add_child(skin)
	normal.configurar("ves")
	if not skin.configurar("ves", "", "arlequim"):
		falha.call("GLB não carregou")
	else:
		for n in normal.ap.get_animation_list():
			if not skin.ap.has_animation(n) or absf(skin.ap.get_animation(n).length - normal.ap.get_animation(n).length) > 0.001:
				falha.call("clipe %s falta ou dura outro tempo" % n)
		for i in range(normal.esqueleto.get_bone_count()):
			if skin.esqueleto.find_bone(normal.esqueleto.get_bone_name(i)) < 0:
				falha.call("falta o osso %s" % normal.esqueleto.get_bone_name(i))
		if _triangulos(skin) > _triangulos(normal):
			falha.call("a skin ficou mais pesada que a Vesper normal")
	normal.free()
	skin.free()


static func _triangulos(raiz: Node) -> int:
	var n := 0
	for mi in raiz.find_children("*", "MeshInstance3D", true, false):
		for s in range(mi.mesh.get_surface_count()):
			n += (mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return n
