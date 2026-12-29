extends RefCounted
# Solenne Arauto da Fênix: corpo próprio com os mesmos clipes e impactos da normal, cor dos efeitos,
# posse, avatar que vem junto e mais leve que a Solenne normal. A Solenne normal não muda.
# Devolve a lista de problemas (vazia = tudo certo).

const Skins := preload("res://nucleo/skins_heroi.gd")
const COL := preload("res://nucleo/colecao.gd")
const VAL := preload("res://rede/validacao.gd")
const DOJO := preload("res://nucleo/dojo.gd")
const CONSOLE := preload("res://nucleo/admin_console.gd")
const Visual := preload("res://arena3d/heroi_visual_3d.gd")
const Solenne3D := preload("res://arena3d/solenne_3d.gd")
const Plumas := preload("res://arena3d/solenne_fenix_3d.gd")
const EFEITOS := preload("res://nucleo/efeitos_skill.gd")
class Boneca:
	var hp := 100.0


const ITEM := "skin_solenne_fenix"


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Solenne Arauto da Fênix: " + s)
	var d: Dictionary = Skins.dados("solenne", "fenix")
	for campo in ["modelo", "splash", "recorte", "ult"]:
		if not FileAccess.file_exists(str(d.get(campo, ""))):
			falha.call("arquivo do campo %s não existe" % campo)
	var recorte := Image.load_from_file(ProjectSettings.globalize_path(str(d.get("recorte", ""))))
	if recorte == null or recorte.get_pixel(0, 0).a > 0.0 or recorte.get_width() > recorte.get_height():
		falha.call("recorte precisa ter fundo transparente e não ser deitado")
	_colecao(falha)
	_corpo(sim, falha)
	_ult(sim, str(d.get("ult", "")), falha)
	_q_fogo(sim, d, falha)
	var splash := Image.load_from_file(ProjectSettings.globalize_path(str(d.get("splash", ""))))
	if splash == null or splash.get_width() < 1920 or splash.get_height() < 1080:
		falha.call("splash menor que Full HD: aparece borrada no hub")
	var receitas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/efeitos_skill/solenne.json"))
	# a cura fica verde de propósito: é por ela que o time lê o tiro
	for cor in receitas["paleta"]:
		if cor != "cura" and not (receitas["variantes"]["fenix"]["paleta"] as Dictionary).has(cor):
			falha.call("a cor '%s' continua a da Solenne normal" % cor)
	if VAL.limpar_skins({"solenne": "fenix", "war": "fenix"}) != {"solenne": "fenix"}:
		falha.call("a sala em rede não reconhece a skin")
	if DOJO.skins_de("solenne").size() != 2:
		falha.call("o simulador do Dojo não lista as skins certas")
	return problemas


static func _colecao(falha: Callable) -> void:
	var p := {"colecao": [], "equip": {}, "gold": 0}
	var achar := func(cat: String, id: String) -> Dictionary:
		for it in COL.itens(p, cat, "Teste", {}, ""):
			if str(it["id"]) == id:
				return it
		return {}
	if COL.equipar(p, "skins", achar.call("skins", ITEM), "")["ok"] or achar.call("icones", "ico_avatar_fenix")["tem"]:
		falha.call("liberada para quem não tem")
	if not CONSOLE.dar_item(p, ITEM)["alterou"]:
		falha.call("o console de admin não entrega a skin")
	COL.equipar(p, "skins", achar.call("skins", ITEM), "")
	if Skins.equipada("solenne", p) != "fenix" or Skins.equipadas(p) != {"solenne": "fenix"}:
		falha.call("equipada, não valeu só para a Solenne")
	if not achar.call("icones", "ico_avatar_fenix")["tem"]:
		falha.call("o avatar não veio junto com a skin")
	if not ResourceLoader.exists(COL.arte_do_item(ITEM)):
		falha.call("sem miniatura na Coleção")


static func _corpo(sim, falha: Callable) -> void:
	var normal = Visual.new()
	var skin = Visual.new()
	sim.add_child(normal)
	sim.add_child(skin)
	normal.configurar("solenne")
	if not skin.configurar("solenne", "", "fenix"):
		falha.call("GLB não carregou")
	else:
		for n in normal.ap.get_animation_list():
			if not skin.ap.has_animation(n) or absf(skin.ap.get_animation(n).length - normal.ap.get_animation(n).length) > 0.001:
				falha.call("clipe %s falta ou dura outro tempo" % n)
		for i in range(normal.esqueleto.get_bone_count()):
			if skin.esqueleto.find_bone(normal.esqueleto.get_bone_name(i)) < 0:
				falha.call("falta o osso %s" % normal.esqueleto.get_bone_name(i))
		if _triangulos(skin) > _triangulos(normal):
			falha.call("a skin ficou mais pesada que a Solenne normal")
	normal.free()
	skin.free()


## A fênix da ult é só da skin: a Solenne normal segue com os feixes de luz, sem nada a mais na cena.
static func _ult(sim, arte: String, falha: Callable) -> void:
	var no = Solenne3D.new()
	sim.add_child(no)
	var normal: Dictionary = no._nova_dona()
	var skin: Dictionary = no._nova_dona("", arte)
	if normal["ave"] != null or (normal["mira"].material_override as ShaderMaterial).shader != Solenne3D.LUZ:
		falha.call("a ult da Solenne normal mudou")
	if skin["ave"] == null or skin["ave"].visible or (skin["mira"].material_override as ShaderMaterial).shader != Solenne3D.FENIX:
		falha.call("a fênix da ult não entrou, ou aparece antes do disparo")
	no.free()
	# penas no impacto só nesta skin
	for sk in ["tiro", "q", "s", "r"]:
		if EFEITOS.receita("solenne/" + sk, "fenix")["acerto"].size() != EFEITOS.receita("solenne/" + sk)["acerto"].size() + 1:
			falha.call("o impacto de %s não solta penas, ou a Solenne normal também solta" % sk)
	_plumas(sim, arte, falha)


## Q em fogo só na skin: paleta quente sem verde, raio com fogo ligado; a normal volta ao de sempre.
static func _q_fogo(sim, d: Dictionary, falha: Callable) -> void:
	var q: Dictionary = d.get("q_fogo", {})
	for campo in ["fundo", "beira", "cor", "nucleo"]:
		var c := Color(str(q.get(campo, "")))
		if not (c.r > c.g and c.g > c.b):
			falha.call("a cor %s do Q não tem cara de fogo" % campo)
	if Color(str(q.get("nucleo", ""))).g < 0.85:
		falha.call("o núcleo do Q não é branco quente")
	var no = Solenne3D.new()
	sim.add_child(no)
	var diss: Dictionary = q.get("dissolve", {})
	if float(diss.get("forca", 0.0)) <= 0.0 or float(diss.get("borda", 0.0)) <= 0.0 or float(diss.get("nasce_s", 0.0)) <= 0.0 or float(diss.get("some_s", 0.0)) <= 0.0 or float(diss.get("grossura", 0.0)) < 1.3:
		falha.call("o dissolve queimando do Q não tem números, ou a chama segue fina")
	var cinza := Color(str(diss.get("cinza", "")))
	if not (cinza.r > cinza.g and cinza.g > cinza.b and cinza.r < 0.35):
		falha.call("a cinza do dissolve não é escura e quente")
	var shader := FileAccess.get_file_as_string("res://shaders/solenne_risco.gdshader")
	for marca in ["frente", "borda_queimando", "faixa_cinza", "nasce"]:
		if not marca in shader:
			falha.call("o shader do Q perdeu o dissolve queimando: " + marca)
	no._raio_de(1, Vector3(6, 1, 0), Vector3(0, 1, 0), str(d.get("tiro", "")), q)
	var mat: ShaderMaterial = no._raios[0]["mat"]
	if float(mat.get_shader_parameter("fogo")) != 1.0 or mat.get_shader_parameter("beira") != Color(str(q["beira"])):
		falha.call("o raio do Q da skin não acendeu em fogo")
	if float(mat.get_shader_parameter("dissolve")) != float(diss["forca"]) or float(mat.get_shader_parameter("nasce")) != 0.0 or float(no._raios[0]["some_s"]) != float(diss["some_s"]):
		falha.call("o Q da skin não nasceu em dissolve queimando")
	no._raio_de(1, Vector3(6, 1, 0), Vector3(0, 1, 0), str(d.get("tiro", "")), q, 1.0)
	if float(mat.get_shader_parameter("nasce")) != 1.0:
		falha.call("o dissolve de entrada do Q não termina de revelar")
	no._raio_de(1, Vector3(6, 1, 0), Vector3(0, 1, 0), "")
	if float(mat.get_shader_parameter("fogo")) != 0.0 or mat.get_shader_parameter("beira") != Color(0.40, 0.97, 0.70):
		falha.call("o Q da Solenne normal mudou")
	if float(mat.get_shader_parameter("dissolve")) != 0.0 or float(mat.get_shader_parameter("nasce")) != 1.0:
		falha.call("o dissolve vazou para o Q da Solenne normal")
	no.free()
	if EFEITOS.receita("solenne/q", "fenix")["preparo"].size() != EFEITOS.receita("solenne/q")["preparo"].size() + 1:
		falha.call("o preparo do Q da skin não solta brasas, ou a normal também solta")


## Rastro do Shift, teto de penas, e a fênix que sobe uma vez quando ela cai e some depois.
static func _plumas(sim, arte: String, falha: Callable) -> void:
	var no = Plumas.new(load(arte))
	sim.add_child(no)
	var m := Boneca.new()
	no.passo_dona(m, Vector3.ZERO, true, false, 0.03)
	no.passo_dona(m, Vector3(1, 0, 0), true, false, 0.03)
	if not no._vivas.is_empty():
		falha.call("andar sem o Shift soltou pena")
	for i in 90:
		no.passo_dona(m, Vector3(1.0 + i, 0, 0), true, true, 0.03)
	if no._vivas.is_empty() or no._vivas.size() > Plumas.MAX_PENAS:
		falha.call("rastro do Shift sem penas ou acima do teto: %d" % no._vivas.size())
	m.hp = 0.0
	var viu := false
	for i in 100:
		no.passo_dona(m, Vector3(90, 0, 0), true, false, 0.03)
		no.passo_penas(0.03)
		viu = viu or (no._de.values()[0]["alma"] != null and no._de.values()[0]["alma"].visible)
	if not viu or no._de.values()[0]["alma"].visible or not no._vivas.is_empty():
		falha.call("a fênix da morte não subiu, ou algo ficou na cena depois")
	no.free()


static func _triangulos(raiz: Node) -> int:
	var n := 0
	for mi in raiz.find_children("*", "MeshInstance3D", true, false):
		for s in range(mi.mesh.get_surface_count()):
			n += (mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return n
