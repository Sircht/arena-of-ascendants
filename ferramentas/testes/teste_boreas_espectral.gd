extends RefCounted
# Boreas Coveiro Espectral: corpo próprio com os mesmos clipes e ossos, cor e cenas dos efeitos, muralha de lápides,
# vulto do Shift, posse e avatar. O Boreas normal não muda e a luta é a mesma com ou sem a skin.
# Devolve a lista de problemas (vazia = tudo certo).

const Skins := preload("res://nucleo/skins_heroi.gd")
const COL := preload("res://nucleo/colecao.gd")
const VAL := preload("res://rede/validacao.gd")
const DOJO := preload("res://nucleo/dojo.gd")
const CONSOLE := preload("res://nucleo/admin_console.gd")
const Visual := preload("res://arena3d/heroi_visual_3d.gd")
const EFEITOS := preload("res://nucleo/efeitos_skill.gd")
const LAPIDES := preload("res://assets/mag/efeitos/muralha_lapides.gd")
const COVA := preload("res://assets/mag/efeitos/cova_das_almas.tscn")
const VULTOS := preload("res://arena3d/boreas_espectral_3d.gd")
const AA_VFX := preload("res://ferramentas/testes/teste_boreas_aa_vfx.gd")
const ITEM := "skin_boreas_espectral"


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Boreas Coveiro Espectral: " + s)
	var d: Dictionary = Skins.dados("mag", "espectral")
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
	_efeitos(falha)
	var basico: Dictionary = sim.BAL["mag"]["skills"]["b"]
	problemas.append_array(AA_VFX.rodar(sim, float(basico["atraso"]), 1.0 - float(basico["ritmo_max"]) * float(basico["ritmo_bonus"])))
	_luta(sim, falha)
	if VAL.limpar_skins({"mag": "espectral", "war": "espectral"}) != {"mag": "espectral"}:
		falha.call("a sala em rede não reconhece a skin")
	if DOJO.skins_de("mag").size() != 2:
		falha.call("o simulador do Dojo não lista as skins certas")
	return problemas


static func _colecao(falha: Callable) -> void:
	var p := {"colecao": [], "equip": {}, "gold": 0}
	var achar := func(cat: String, id: String) -> Dictionary:
		for it in COL.itens(p, cat, "Teste", {}, ""):
			if str(it["id"]) == id:
				return it
		return {}
	if COL.equipar(p, "skins", achar.call("skins", ITEM), "")["ok"] or achar.call("icones", "ico_avatar_coveiro")["tem"]:
		falha.call("liberada para quem não tem")
	if not CONSOLE.dar_item(p, ITEM)["alterou"]:
		falha.call("o console de admin não entrega a skin")
	COL.equipar(p, "skins", achar.call("skins", ITEM), "")
	if Skins.equipadas(p) != {"mag": "espectral"}:
		falha.call("equipada, não valeu só para o Boreas")
	if not achar.call("icones", "ico_avatar_coveiro")["tem"]:
		falha.call("o avatar não veio junto com a skin")
	if not ResourceLoader.exists(COL.arte_do_item(ITEM)):
		falha.call("sem miniatura na Coleção")


static func _corpo(sim, falha: Callable) -> void:
	var normal = Visual.new()
	var skin = Visual.new()
	sim.add_child(normal)
	sim.add_child(skin)
	normal.configurar("mag")
	if not skin.configurar("mag", "", "espectral"):
		falha.call("GLB não carregou")
	else:
		for n in normal.ap.get_animation_list():
			if not skin.ap.has_animation(n) or absf(skin.ap.get_animation(n).length - normal.ap.get_animation(n).length) > 0.001:
				falha.call("clipe %s falta ou dura outro tempo" % n)
		for i in range(normal.esqueleto.get_bone_count()):
			if skin.esqueleto.find_bone(normal.esqueleto.get_bone_name(i)) < 0:
				falha.call("falta o osso %s" % normal.esqueleto.get_bone_name(i))
		if _triangulos(skin) > _triangulos(normal):
			falha.call("a skin ficou mais pesada que o Boreas normal")
		_visual_v3(sim, normal, skin, falha)
		_vulto(sim, skin, falha)
	normal.free()
	skin.free()


## V3: só a skin ganha material mascarado e efeitos, com rastro limitado à corrida.
static func _visual_v3(sim, normal, skin, falha: Callable) -> void:
	if normal._coveiro != null or skin._coveiro == null:
		falha.call("a V3 precisa existir só no Coveiro")
		return
	var visual = skin._coveiro
	if visual._mascaras.size() != 2 or visual._enfeite == null:
		falha.call("faltou o recorte da capa ou dos anéis/filamentos do cajado")
		return
	for mi: MeshInstance3D in skin.malhas:
		for i in range(mi.mesh.get_surface_count()):
			var m := mi.get_active_material(i)
			if m is ShaderMaterial and m.shader == visual.MATERIAL:
				if str(mi.name) not in ["Boreas_tecido", "Boreas_cajado"]:
					falha.call("shader do Coveiro atingiu outra malha")
	var cam := Camera3D.new()
	sim.add_child(cam)
	cam.position = Vector3(0, 4, 5)
	cam.look_at(Vector3.ZERO)
	var antes: Vector3 = skin.position
	for i in range(12):
		skin.position = antes + Vector3(i * .09, 0, 0)
		visual.passo(true, true, cam, .02, 1., skin._brilho)
	if visual._rastro.mesh.get_surface_count() != 1 or visual._rastro.pontos.size() > 12:
		falha.call("rastro curto da lanterna não existe ou cresceu indefinidamente")
	for i in range(15):
		visual.passo(false, true, cam, .02, 1., skin._brilho)
	if not visual._rastro.pontos.is_empty():
		falha.call("rastro não expirou ao parar")
	visual.passo(true, true, cam, .02, 1., skin._brilho)
	skin.position += Vector3(10, 0, 0)
	visual.passo(true, true, cam, .02, 1., skin._brilho)
	if visual._rastro.pontos.size() != 1:
		falha.call("rastro costurou um teleporte")
	skin.hide()
	if not visual._rastro.pontos.is_empty():
		falha.call("rastro não limpou quando o modelo ficou invisível")
	skin.show()
	skin.position = antes
	visual.passo(false, false, cam, .02, 1., skin._brilho)
	if visual._enfeite.visible:
		falha.call("filamentos continuaram acesos no estado oculto/morto")
	visual.passo(false, true, cam, .02, 1., skin._brilho)
	cam.free()


## O vulto nasce no Shift, no lugar de onde ele saiu, e some sozinho.
static func _vulto(sim, corpo, falha: Callable) -> void:
	var m = sim.make_team_fighter("mag", 0, 0)
	m.cls = "mag"
	var falso := {"P": [m]}
	var no = VULTOS.new()
	sim.add_child(no)
	var pele := func(_m): return "espectral"
	var de := func(_m): return corpo
	m.dash = 0.0
	no.atualizar(falso, pele, de, 0.03)
	var v: Dictionary = no._de[m]
	if v["esq"].visible or v["esq"].get_child_count() < 4:
		falha.call("o vulto aparece antes do Shift, ou sem o corpo inteiro")
	m.dash = 0.08
	no.atualizar(falso, pele, de, 0.03)
	if not v["esq"].visible:
		falha.call("o Shift não deixou vulto")
	for i in 30:
		no.atualizar(falso, pele, de, 0.03)
	if v["esq"].visible:
		falha.call("o vulto ficou na cena")
	no.free()


static func _efeitos(falha: Callable) -> void:
	var receitas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/efeitos_skill/mag.json"))
	for cor in receitas["paleta"]:
		if str(receitas["variantes"]["espectral"]["paleta"].get(cor, "")) in ["", str(receitas["paleta"][cor])]:
			falha.call("a cor '%s' continua a do Boreas normal" % cor)
	for par in [["basico", "", "estilhaco_gelo"], ["basico", "espectral", "boreas_aa_queda"], ["r", "", "zero_absoluto"], ["r", "espectral", "cova_das_almas"]]:
		var cenas: Array = (EFEITOS.receita("mag/" + par[0], par[1])["preparo"] as Array).filter(func(c): return c.has("cena"))
		if cenas.size() != 1 or not str(cenas[0]["cena"]).ends_with(par[2] + ".tscn"):
			falha.call("%s da skin '%s' não usa a cena %s" % par)
	var basico_normal: Array = EFEITOS.receita("mag/basico")["impacto"]
	var basico_pele: Array = EFEITOS.receita("mag/basico", "espectral")["impacto"]
	if not basico_normal.any(func(c): return c.get("quantidade", 0) == 12):
		falha.call("impacto do Boreas normal mudou")
	var preparo_pele: Array = EFEITOS.receita("mag/basico", "espectral")["preparo"]
	var queda: Array = preparo_pele.filter(func(c): return str(c.get("cena", "")).ends_with("boreas_aa_queda.tscn"))
	var impactos: Array = basico_pele.filter(func(c): return str(c.get("cena", "")).ends_with("boreas_aa_impacto.tscn"))
	if queda.size() != 1 or not bool(queda[0].get("ate_impacto", false)) or not is_equal_approx(float(queda[0].get("tamanho_raios", 0.0)), .5):
		falha.call("queda espectral não acompanha o raio e o tempo de conjuração")
	if basico_pele.any(func(c): return c.get("quantidade", 0) == 12) or impactos.size() != 1:
		falha.call("impacto da skin não substituiu as lascas do Boreas normal")
	elif not is_equal_approx(float(impactos[0].get("vida", 0.0)), .48) or not is_equal_approx(float(impactos[0].get("tamanho_raios", 0.0)), .5):
		falha.call("impacto não acompanha o raio real ou perdeu sua duração")
	if basico_pele.any(func(c): return str(c.get("tipo", "")) == "anel"):
		falha.call("onda externa duplicada: o shader do impacto já contém a onda")
	if not preparo_pele.any(func(c): return c.get("som", "") == "mag_estilhaco") or not basico_pele.any(func(c): return c.get("som", "") == "gelo_estala"):
		falha.call("o VFX não deve remover os sons anteriores")
	var cova = COVA.instantiate()
	cova.andar(0.1, 5.5, 0.5)
	if cova.cristais_em_pe() > 0:
		falha.call("lápides da ult de pé antes da hora")
	cova.andar(2.0, 5.5, 0.5)
	if cova.cristais_em_pe() != COVA_LAPIDES:
		falha.call("faltam lápides na borda da ult")
	cova.free()


const COVA_LAPIDES := 8


## Mesmos blocos, mesma vida e mesmo tiro: só a aparência muda.
static func _luta(sim, falha: Callable) -> void:
	var antes: Array = [sim.walls.duplicate(), sim.proj.duplicate()]
	var vistos := []
	for pele in ["", "espectral"]:
		var m = sim.make_team_fighter("mag", 0, 0)
		m.cls = "mag"
		m.skin_eq = pele
		sim.walls.clear()
		sim.proj.clear()
		sim.SK["mag"].e_wall(sim, m)
		sim.SK["mag"].q_lance(sim, m)
		var w: Dictionary = sim.walls[0].duplicate()
		if str(w["skin"]) != pele:
			falha.call("a muralha não leva a skin de quem lançou")
		if sim.proj.is_empty() or str(sim.proj[0]["pele"]) != ("mag" if pele == "" else "mag_espectral"):
			falha.call("a Lança com a skin '%s' usa a folha errada" % pele)
		elif sim.proj_visual.textura(str(sim.proj[0]["pele"]), true) == null or sim.proj_visual.textura(str(sim.proj[0]["pele"]), false) == null:
			falha.call("falta a folha da Lança")
		else:
			vistos.append([sim.walls.size(), w["hp"], w["t"], w["r"], sim.proj[0]["dmg"], sim.proj[0]["r"], sim.proj[0]["rng"]])
	if vistos.size() == 2 and vistos[0] != vistos[1]:
		falha.call("a skin mudou números da luta: %s e %s" % vistos)
	# Trocar de heroi no Dojo nao herda a skin da fase anterior: vale a equipada,
	# para modelo e efeito sairem juntos com a Coveiro Espectral.
	var guarda: Array = [sim.P[0], sim.my_cls, sim.skin_solo, sim.prof]
	sim.prof = {"equip": {"skin_mag": ITEM}}
	sim.skin_solo = ""
	sim.swap_hero("mag")
	if Skins.na_luta(sim, sim.P[0]) != "espectral":
		falha.call("trocar para o Boreas no Dojo nao vestiu a skin equipada")
	sim.P[0] = guarda[0]
	sim.my_cls = guarda[1]
	sim.skin_solo = guarda[2]
	sim.prof = guarda[3]
	var no = LAPIDES.new()
	no.sincronizar(sim.walls, func(x, y): return Vector3(x, 0, y) / 24.0, 0.03)
	var mat_lapide := no._mm.mesh.surface_get_material(0) as ShaderMaterial
	if mat_lapide == null or not mat_lapide.shader.resource_path.ends_with("boreas_lapide_alma.gdshader") or mat_lapide.next_pass != null:
		falha.call("E não usa o shader translúcido exclusivo, ou mantém o contorno opaco")
	if no.em_pe() != sim.walls.size():
		falha.call("uma lápide por bloco: %d de %d" % [no.em_pe(), sim.walls.size()])
	no.sincronizar([], func(x, y): return Vector3(x, 0, y), 0.03)
	if no.em_pe() != 0:
		falha.call("a muralha acabou e a lápide ficou")
	no.free()
	sim.walls.assign(antes[0])
	sim.proj.assign(antes[1])


static func _triangulos(raiz: Node) -> int:
	var n := 0
	for mi in raiz.find_children("*", "MeshInstance3D", true, false):
		for s in range(mi.mesh.get_surface_count()):
			n += (mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return n
