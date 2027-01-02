extends RefCounted
# Tekton Grand Circus: corpo próprio com os mesmos clipes e ossos, malabares no lugar dos obeliscos, vidro do globo,
# confete, cor dos efeitos, posse e avatar. O Tekton normal não muda.
# Devolve a lista de problemas (vazia = tudo certo).

const Skins := preload("res://nucleo/skins_heroi.gd")
const COL := preload("res://nucleo/colecao.gd")
const VAL := preload("res://rede/validacao.gd")
const DOJO := preload("res://nucleo/dojo.gd")
const CONSOLE := preload("res://nucleo/admin_console.gd")
const Visual := preload("res://arena3d/heroi_visual_3d.gd")
const OBELISCOS := preload("res://arena3d/tekton_obeliscos_3d.gd")
const CONFETE := preload("res://arena3d/confete_3d.gd")
const EFEITOS := preload("res://nucleo/efeitos_skill.gd")
const ITEM := "skin_tekton_circo"
const TETO_TRIANGULOS := 15000      # corpo + vidro do globo; o Tekton normal tem 12.726


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Tekton Grand Circus: " + s)
	var d: Dictionary = Skins.dados("tekton", "circo")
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
	_malabares(sim, falha)
	_efeitos(sim, falha)
	if VAL.limpar_skins({"tekton": "circo", "war": "circo"}) != {"tekton": "circo"}:
		falha.call("a sala em rede não reconhece a skin")
	if DOJO.skins_de("tekton").size() != 2:
		falha.call("o simulador do Dojo não lista as skins certas")
	return problemas


static func _colecao(falha: Callable) -> void:
	var p := {"colecao": [], "equip": {}, "gold": 0}
	var achar := func(cat: String, id: String) -> Dictionary:
		for it in COL.itens(p, cat, "Teste", {}, ""):
			if str(it["id"]) == id:
				return it
		return {}
	if COL.equipar(p, "skins", achar.call("skins", ITEM), "")["ok"] or achar.call("icones", "ico_avatar_circo")["tem"]:
		falha.call("liberada para quem não tem")
	if not CONSOLE.dar_item(p, ITEM)["alterou"]:
		falha.call("o console de admin não entrega a skin")
	COL.equipar(p, "skins", achar.call("skins", ITEM), "")
	if Skins.equipadas(p) != {"tekton": "circo"}:
		falha.call("equipada, não valeu só para o Tekton")
	if not achar.call("icones", "ico_avatar_circo")["tem"]:
		falha.call("o avatar não veio junto com a skin")
	if not ResourceLoader.exists(COL.arte_do_item(ITEM)):
		falha.call("sem miniatura na Coleção")


static func _corpo(sim, falha: Callable) -> void:
	var normal = Visual.new()
	var skin = Visual.new()
	sim.add_child(normal)
	sim.add_child(skin)
	normal.configurar("tekton")
	if not skin.configurar("tekton", "", "circo"):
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
		if normal._vidro != null or skin._vidro == null:
			falha.call("o vidro do globo precisa existir só na skin")
	normal.free()
	skin.free()


## Mesmo obelisco na luta: pedra no Tekton normal, malabar na skin.
static func _malabares(sim, falha: Callable) -> void:
	var guarda: Array = [sim.P.duplicate(), sim.proj.duplicate()]
	var m = sim.make_team_fighter("tekton", 0, 0)
	m.cls = "tekton"
	m.team = sim.visao_time()
	m.tekton_obes = [[m.x + 40.0, m.y, sim.gtime - 1.0, 0]]
	sim.P.assign([m])
	sim.proj.clear()
	var no = OBELISCOS.new()
	sim.add_child(no)
	var mundo := func(x, y): return Vector3(x, 0, y) / 24.0
	for pele in ["", "circo"]:
		m.skin_eq = pele
		no.atualizar(sim, mundo, 0.03)
		var pedras: int = no._pedras.visible_instance_count
		var clavas: int = no._clavas.visible_instance_count if no._clavas != null else 0
		if [pedras, clavas] != ([1, 0] if pele == "" else [0, 1]):
			falha.call("skin '%s' desenhou %d obeliscos e %d malabares" % [pele, pedras, clavas])
	no.free()
	sim.P.assign(guarda[0])
	sim.proj.assign(guarda[1])


static func _efeitos(sim, falha: Callable) -> void:
	var receitas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/efeitos_skill/tekton.json"))
	var pele: Dictionary = receitas["variantes"]["circo"]
	for cor in receitas["paleta"]:
		if str(pele["paleta"].get(cor, "")) in ["", str(receitas["paleta"][cor])]:
			falha.call("a cor '%s' continua a do Tekton normal" % cor)
	var tem := func(r: Dictionary) -> bool:
		return r.values().any(func(f): return f is Array and f.any(func(c): return c is Dictionary and c.get("tipo", "") == "confete"))
	for sk in pele["a_mais"]:
		if not tem.call(EFEITOS.receita("tekton/" + sk, "circo")) or tem.call(EFEITOS.receita("tekton/" + sk)):
			falha.call("o confete de %s falta na skin, ou apareceu no Tekton normal" % sk)
	var no = CONFETE.new()
	sim.add_child(no)
	no.estourar(Vector3.ZERO, {"quantidade": 400})
	if no.vivos() != CONFETE.MAX:
		falha.call("o confete passou do teto: %d" % no.vivos())
	for i in 60:
		no.passo(0.03)
	if no.vivos() != 0:
		falha.call("o confete não some sozinho")
	no.free()


static func _triangulos(raiz: Node) -> int:
	var n := 0
	for mi in raiz.find_children("*", "MeshInstance3D", true, false):
		for s in range(mi.mesh.get_surface_count()):
			n += (mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return n
