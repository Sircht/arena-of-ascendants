extends RefCounted
# Aurelia Guardiã Lunar: corpo próprio com os mesmos clipes da normal, cor dos efeitos, posse,
# avatar que vem junto e mais leve que a Aurelia normal. A Aurelia normal não muda.
# Devolve a lista de problemas (vazia = tudo certo).

const Skins := preload("res://nucleo/skins_heroi.gd")
const COL := preload("res://nucleo/colecao.gd")
const VAL := preload("res://rede/validacao.gd")
const DOJO := preload("res://nucleo/dojo.gd")
const CONSOLE := preload("res://nucleo/admin_console.gd")
const Visual := preload("res://arena3d/heroi_visual_3d.gd")
const Efeitos := preload("res://nucleo/efeitos_skill.gd")
const ITEM := "skin_aurelia_lunar"


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Aurelia Guardiã Lunar: " + s)
	var d: Dictionary = Skins.dados("aurelia", "lunar")
	for campo in ["modelo", "splash", "recorte"]:
		if not FileAccess.file_exists(str(d.get(campo, ""))):
			falha.call("arquivo do campo %s não existe" % campo)
	var recorte := Image.load_from_file(ProjectSettings.globalize_path(str(d.get("recorte", ""))))
	if recorte == null or recorte.get_pixel(0, 0).a > 0.0 or recorte.get_width() > recorte.get_height():
		falha.call("recorte precisa ter fundo transparente e não ser deitado")
	_colecao(falha)
	_corpo(sim, falha)
	var splash := Image.load_from_file(ProjectSettings.globalize_path(str(d.get("splash", ""))))
	if splash == null or splash.get_width() < 1920 or splash.get_height() < 1080:
		falha.call("splash menor que Full HD: aparece borrada no hub")
	var receitas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/efeitos_skill/aurelia.json"))
	for cor in receitas["paleta"]:
		if cor != "cura" and str(receitas["variantes"]["lunar"]["paleta"].get(cor, receitas["paleta"][cor])) == str(receitas["paleta"][cor]):
			falha.call("a cor '%s' continua a da Aurelia normal" % cor)
	# Q da lunar desenha a lua crescente do cajado em azul prata; a normal segue com o sol dourado
	var cena_q := func(variante: String) -> Dictionary:
		for c in Efeitos.receita("aurelia/q", variante)["impacto"]:
			if str(c.get("tipo", "")) == "cena":
				return c
		return {}
	var q_lunar: Dictionary = cena_q.call("lunar")
	var q_normal: Dictionary = cena_q.call("")
	if not str(q_lunar.get("cena", "")).ends_with("golpe_lunar.tscn"):
		falha.call("o Q da lunar não troca o sol pela lua: " + str(q_lunar.get("cena", "")))
	if not str(q_normal.get("cena", "")).ends_with("golpe_solar.tscn"):
		falha.call("o Q da Aurelia normal perdeu o sol")
	if not (q_lunar.get("cor") is Color) or (q_lunar["cor"] as Color).b <= (q_lunar["cor"] as Color).r:
		falha.call("a cor do Q da lunar não é azul")
	if not (q_normal.get("cor") is Color) or (q_normal["cor"] as Color).r <= (q_normal["cor"] as Color).b:
		falha.call("a cor do Q da normal não é dourada")
	# bolha da Égide: azul prata na lunar (escudo_cor), ouro na normal
	if str(d.get("escudo_cor", "")) == "" or Color(str(d["escudo_cor"])).b <= Color(str(d["escudo_cor"])).r:
		falha.call("a bolha da Égide da lunar não é azul prata")
	if VAL.limpar_skins({"aurelia": "lunar", "war": "lunar"}) != {"aurelia": "lunar"}:
		falha.call("a sala em rede não reconhece a skin")
	if DOJO.skins_de("aurelia").size() != 2:
		falha.call("o simulador do Dojo não lista as skins certas")
	return problemas


static func _colecao(falha: Callable) -> void:
	var p := {"colecao": [], "equip": {}, "gold": 0}
	var achar := func(cat: String, id: String) -> Dictionary:
		for it in COL.itens(p, cat, "Teste", {}, ""):
			if str(it["id"]) == id:
				return it
		return {}
	if COL.equipar(p, "skins", achar.call("skins", ITEM), "")["ok"] or achar.call("icones", "ico_avatar_lunar")["tem"]:
		falha.call("liberada para quem não tem")
	if not CONSOLE.dar_item(p, ITEM)["alterou"]:
		falha.call("o console de admin não entrega a skin")
	COL.equipar(p, "skins", achar.call("skins", ITEM), "")
	if Skins.equipada("aurelia", p) != "lunar" or Skins.equipadas(p) != {"aurelia": "lunar"}:
		falha.call("equipada, não valeu só para a Aurelia")
	if not achar.call("icones", "ico_avatar_lunar")["tem"]:
		falha.call("o avatar não veio junto com a skin")
	if not ResourceLoader.exists(COL.arte_do_item(ITEM)):
		falha.call("sem miniatura na Coleção")


static func _corpo(sim, falha: Callable) -> void:
	var normal = Visual.new()
	var skin = Visual.new()
	sim.add_child(normal)
	sim.add_child(skin)
	normal.configurar("aurelia")
	if not skin.configurar("aurelia", "", "lunar"):
		falha.call("GLB não carregou")
	else:
		for n in normal.ap.get_animation_list():
			if not skin.ap.has_animation(n) or absf(skin.ap.get_animation(n).length - normal.ap.get_animation(n).length) > 0.001:
				falha.call("clipe %s falta ou dura outro tempo" % n)
		for i in range(normal.esqueleto.get_bone_count()):
			if skin.esqueleto.find_bone(normal.esqueleto.get_bone_name(i)) < 0:
				falha.call("falta o osso %s" % normal.esqueleto.get_bone_name(i))
		if _triangulos(skin) > _triangulos(normal):
			falha.call("a skin ficou mais pesada que a Aurelia normal")
	normal.free()
	skin.free()


static func _triangulos(raiz: Node) -> int:
	var n := 0
	for mi in raiz.find_children("*", "MeshInstance3D", true, false):
		for s in range(mi.mesh.get_surface_count()):
			n += (mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return n
