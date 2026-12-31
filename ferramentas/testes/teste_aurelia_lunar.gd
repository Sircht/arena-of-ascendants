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
const EFEITOS := preload("res://nucleo/efeitos_skill.gd")
const JUICE := preload("res://arena3d/efeitos_juice.gd")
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
	for par in [["", "golpe_solar"], ["lunar", "golpe_lunar"]]:
		var cenas: Array = (EFEITOS.receita("aurelia/q", par[0])["impacto"] as Array).filter(func(c): return str(c.get("cena", "")).ends_with(par[1] + ".tscn"))
		if cenas.size() != 1:
			falha.call("o Q da skin '%s' não usa a cena %s" % par)
	_golpes(falha)
	_bolha(sim, falha)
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


# a barreira da Égide segue a skin de quem lançou; sem skin continua dourada
static func _bolha(sim, falha: Callable) -> void:
	if sim.P.is_empty():
		return
	var m = sim.P[0]
	var antes := [m.cls, m.hp, m.chg_t.duplicate()]
	var juice = JUICE.new()
	m.cls = "aurelia"
	m.hp = 1.0
	m.chg_t["au_eg"] = 1.0
	var normal: Color = juice._cor_da_bolha(m, [m])
	juice.pele = func(_m): return "lunar"
	var lunar: Color = juice._cor_da_bolha(m, [m])
	if normal != JUICE.AURELIA.COL or lunar == normal or lunar.b <= lunar.r:
		falha.call("a barreira não trocou o dourado pela cor da skin")
	juice.free()
	m.cls = antes[0]
	m.hp = antes[1]
	m.chg_t = antes[2]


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


# o corte do básico nasce no preparo e sai do osso da maça: um corte solto no impacto volta a ficar fora do tempo
static func _golpes(falha: Callable) -> void:
	for skin in ["", "lunar"]:
		for n in [1, 2, 3]:
			var r: Dictionary = EFEITOS.receita("aurelia/maca%d" % n, skin)
			var solto: Array = (r["impacto"] as Array).filter(func(c): return str(c.get("textura", "")).ends_with("corte_lua"))
			var preso: Array = (r["preparo"] as Array).filter(func(c): return str(c.get("osso", "")) == "maca" and float(c.get("alcance_raios", 0.0)) >= 1.0)
			if not solto.is_empty() or (n < 3 and preso.size() != 1):
				falha.call("o corte do golpe %d da skin '%s' não está preso à maça" % [n, skin])
			var ondas: Array = (r["impacto"] as Array).filter(func(c): return str(c.get("cena", "")).ends_with("/onda_maca.tscn"))
			if ondas.size() != (1 if n == 3 else 0):
				falha.call("onda da maça deve sair uma vez, só no terceiro golpe da skin '%s'" % skin)
			elif n == 3:
				var onda: Node = load(ondas[0]["cena"]).instantiate()
				var malha := onda.get_child(0) as MeshInstance3D
				var mat := malha.mesh.material as ShaderMaterial
				if mat == null or mat.shader == null or not mat.shader.code.contains("fog_disabled") or not mat.shader.code.contains("discard"):
					falha.call("o fundo da onda da maça pode revelar um quadrado na névoa")
				onda.free()
