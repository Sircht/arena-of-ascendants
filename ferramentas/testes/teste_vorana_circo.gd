extends RefCounted
# Ember Grand Circus: corpo próprio com os mesmos clipes e ossos, coelho de fogo no Q, cartola, coelhos e confete
# nas skills, cor dos efeitos, posse e avatar. A Ember normal não muda.
# Devolve a lista de problemas (vazia = tudo certo).

const Skins := preload("res://nucleo/skins_heroi.gd")
const COL := preload("res://nucleo/colecao.gd")
const VAL := preload("res://rede/validacao.gd")
const DOJO := preload("res://nucleo/dojo.gd")
const CONSOLE := preload("res://nucleo/admin_console.gd")
const Visual := preload("res://arena3d/heroi_visual_3d.gd")
const EFEITOS := preload("res://nucleo/efeitos_skill.gd")
const ITEM := "skin_vorana_circo"
const TETO_TRIANGULOS := 16000


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Ember Grand Circus: " + s)
	var d: Dictionary = Skins.dados("vorana", "circo")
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
	_coelho(sim, falha)
	_efeitos(sim, falha)
	if VAL.limpar_skins({"vorana": "circo", "war": "circo"}) != {"vorana": "circo"}:
		falha.call("a sala em rede não reconhece a skin")
	if DOJO.skins_de("vorana").size() != 2:
		falha.call("o simulador do Dojo não lista as skins certas")
	return problemas


static func _colecao(falha: Callable) -> void:
	var p := {"colecao": [], "equip": {}, "gold": 0}
	var achar := func(cat: String, id: String) -> Dictionary:
		for it in COL.itens(p, cat, "Teste", {}, ""):
			if str(it["id"]) == id:
				return it
		return {}
	if COL.equipar(p, "skins", achar.call("skins", ITEM), "")["ok"] or achar.call("icones", "ico_avatar_ilusionista")["tem"]:
		falha.call("liberada para quem não tem")
	if not CONSOLE.dar_item(p, ITEM)["alterou"]:
		falha.call("o console de admin não entrega a skin")
	COL.equipar(p, "skins", achar.call("skins", ITEM), "")
	if Skins.equipadas(p) != {"vorana": "circo"}:
		falha.call("equipada, não valeu só para a Ember")
	if not achar.call("icones", "ico_avatar_ilusionista")["tem"]:
		falha.call("o avatar não veio junto com a skin")
	if not ResourceLoader.exists(COL.arte_do_item(ITEM)):
		falha.call("sem miniatura na Coleção")


static func _corpo(sim, falha: Callable) -> void:
	var normal = Visual.new()
	var skin = Visual.new()
	sim.add_child(normal)
	sim.add_child(skin)
	normal.configurar("vorana")
	if not skin.configurar("vorana", "", "circo"):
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


## O Q sai com a folha do coelho; o básico e a Ember normal seguem com as de sempre.
static func _coelho(sim, falha: Callable) -> void:
	var folhas: Dictionary = Skins.dados("vorana", "circo")["tiro_folha"]
	if folhas.keys() != ["q"]:
		falha.call("só o Q troca de folha")
	for lado in ["aliado", "inimigo"]:
		var tex = load("res://assets/vfx/projeteis/%s_%s.png" % [folhas["q"], lado])
		if tex == null or tex.get_width() != 2048:
			falha.call("a folha do coelho (%s) precisa de 8 quadros" % lado)
	var visual: Dictionary = sim.projeteis_cfg()["visual"]
	if not visual["larguras_px"].has(folhas["q"]) or not folhas["q"] in visual["de_pe"]:
		falha.call("o coelho do Q precisa de largura e de ficar de pé nos dois lados")
	var guarda: Array = [sim.P, sim.proj]
	sim.P = []
	sim.proj = []
	for skin in ["", "circo"]:
		var m = sim.Fighter.new()
		m.cls = "vorana"
		m.skin_eq = skin
		for src in ["q", "b"]:
			sim.spawn_proj(m, 0.0, 100.0, 100.0, 8.0, 1.0, {"src": src})
			var quer := "vorana" if src == "b" else ("vorana_q" if skin == "" else "vorana_circo_q")
			if sim.proj.is_empty() or str(sim.proj[-1]["pele"]) != quer:
				falha.call("folha errada no tiro %s da skin '%s'" % [src, skin])
	sim.P = guarda[0]
	sim.proj = guarda[1]


static func _efeitos(sim, falha: Callable) -> void:
	var receitas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/efeitos_skill/vorana.json"))
	var pele: Dictionary = receitas["variantes"]["circo"]
	for cor in receitas["paleta"]:
		if str(pele["paleta"].get(cor, "")) in ["", str(receitas["paleta"][cor])]:
			falha.call("a cor '%s' continua a da Ember normal" % cor)
	var tem := func(r: Dictionary, campo: String, valor: String) -> bool:
		return r.values().any(func(f): return f is Array and f.any(func(c): return c is Dictionary and str(c.get(campo, "")) == valor))
	for sk in receitas["skills"]:
		var normal: Dictionary = EFEITOS.receita("vorana/" + sk)
		var skin: Dictionary = EFEITOS.receita("vorana/" + sk, "circo")
		# a Brasa bate várias vezes: ali só entra o coelho, sem papel
		if sk in pele["a_mais"] and sk != "brasa" and (not tem.call(skin, "tipo", "confete") or tem.call(normal, "tipo", "confete")):
			falha.call("o confete de %s falta na skin, ou apareceu na Ember normal" % sk)
	for caminho in ["cartola", "cartola_gigante", "coelhos_roda"]:
		var cena = load("res://assets/vorana/efeitos/%s.tscn" % caminho).instantiate()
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
