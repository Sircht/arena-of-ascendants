extends RefCounted
# Valeron Alpha: corpo, asas, halo, cor dos efeitos e vaga própria na Coleção. O Valeron normal não muda.
# A prova triângulo por triângulo é ferramentas/valeron/medir_alpha.py; aqui fica a guarda rápida.
# Devolve a lista de problemas (vazia = tudo certo).

const Skins := preload("res://nucleo/skins_heroi.gd")
const COL := preload("res://nucleo/colecao.gd")
const Visual := preload("res://arena3d/heroi_visual_3d.gd")


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Valeron Alpha: " + s)
	var d: Dictionary = Skins.dados("war", "alpha")
	for campo in ["modelo", "asas", "halo", "pecas", "splash", "recorte"]:
		if not FileAccess.file_exists(str(d.get(campo, ""))):
			falha.call("arquivo do campo %s não existe" % campo)
	# seleção e versus usam o boneco solto: recorte sem canto pintado, nunca um quadro por cima das cartas
	for cls in ["atlas", "war"]:
		var recorte := Image.load_from_file(ProjectSettings.globalize_path(str(Skins.dados(cls, "alpha").get("recorte", ""))))
		if recorte == null or recorte.get_pixel(0, 0).a > 0.0 or recorte.get_width() > recorte.get_height():
			falha.call("recorte da skin alpha de %s precisa ter fundo transparente e não ser deitado" % cls)
	if not Skins.dados("war", "beta").is_empty() or not Skins.dados("mage", "alpha").is_empty():
		falha.call("inventou skin que não existe")
	_colecao(falha)
	_visual(sim, falha)
	_cores(sim, falha)
	return problemas


static func _colecao(falha: Callable) -> void:
	var p := {"colecao": [], "equip": {}, "ouro": 0, "codigos_resgatados": []}
	var item := func(id: String) -> Dictionary:
		for it in COL.itens(p, "skins", "Teste", {}, ""):
			if str(it["id"]) == id:
				return it
		return {}
	if COL.equipar(p, "skins", item.call("skin_valeron_alpha"), "")["ok"]:
		falha.call("equipou sem ter")
	COL.conceder_pacote_alpha(p)
	if not COL.possui(p, "skin_valeron_alpha"):
		falha.call("o pacote alpha não trouxe a skin")
	COL.equipar(p, "skins", item.call("skin_atlas_alpha"), "")
	COL.equipar(p, "skins", item.call("skin_valeron_alpha"), "")
	if Skins.equipada("war", p) != "alpha" or Skins.equipada("atlas", p) != "alpha":
		falha.call("as skins do Atlas e do Valeron deviam ficar equipadas juntas")
	COL.equipar(p, "skins", item.call("skin_valeron_alpha"), "")
	if Skins.equipada("war", p) != "" or Skins.equipada("atlas", p) != "alpha":
		falha.call("tirar a do Valeron mexeu na do Atlas ou não tirou")
	if not COL.possui({"alpha_tester": true, "colecao": ["skin_atlas_alpha"]}, "skin_valeron_alpha"):
		falha.call("quem já tinha o pacote alpha não recebeu a skin nova")
	if not ResourceLoader.exists(COL.arte_do_item("skin_valeron_alpha")):
		falha.call("sem miniatura na Coleção")
	if Skins.equipada("war", {"equip": {"skin_war": "skin_atlas_alpha"}}) != "":
		falha.call("item do Atlas vestiu o Valeron")


static func _visual(sim, falha: Callable) -> void:
	for skin in ["", "alpha"]:
		var v = Visual.new()
		sim.add_child(v)
		v.configurar("war", "", skin)
		if (v._pecas_atlas != null) != (skin == "alpha"):
			falha.call("asas e halo só na Alpha, veio errado em '%s'" % skin)
		elif skin == "alpha":
			_pecas(v, falha)
		v.free()


static func _pecas(v, falha: Callable) -> void:
	var p = v._pecas_atlas
	if p._anexo.bone_name != "chest" or p.malhas.size() != 2:
		falha.call("devia ter duas malhas presas ao osso chest")
	var b: int = p._esq.find_bone("asa_dir")
	var casa: Vector3 = p._esq.get_bone_rest(b).origin
	# parado a asa fica junto do corpo; no R ela tem de ter recuado antes de os braços irem para trás (0,4 s)
	v.ap.play("idle")
	v.ap.seek(0.0, true)
	for i in range(30):
		p.passo(0.016, "idle", true)
	if p._esq.get_bone_pose_position(b).distance_to(casa) > 0.01:
		falha.call("parado, a asa devia ficar junto do corpo")
	for i in range(25):
		p.passo(0.016, "golpe:ult1", true)
	if p._esq.get_bone_pose_position(b).distance_to(casa) < 0.3:
		falha.call("no R a asa não recuou a tempo")
	# a cabeça jogada para trás também empurra a asa, no mesmo quadro
	p.afasta = 0.0
	v.ap.play("dash")
	v.ap.seek(0.2, true)
	p.aplicar()
	if p._esq.get_bone_pose_position(b).distance_to(casa) < 0.3:
		falha.call("com a cabeça para trás a asa ficou no caminho")
	for i in range(40):
		p.passo(0.05, "die", false)
	if p._anexo.visible:
		falha.call("as peças deviam sumir na morte")


static func _cores(sim, falha: Callable) -> void:
	var receitas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/efeitos_skill/war.json"))
	var normal: Dictionary = receitas.get("paleta", {})
	var azul: Dictionary = (receitas.get("variantes", {}) as Dictionary).get("alpha", {})
	azul = azul.get("paleta", azul)
	for cor in normal:
		if not azul.has(cor):
			falha.call("a cor '%s' continua de fogo na Alpha" % cor)
	# cada PC só veste o próprio Valeron
	var antes = sim.prof
	sim.prof = {"equip": {"skin_war": "skin_valeron_alpha"}}
	var eu = sim.P[0]
	var cls: String = eu.cls
	var bot: bool = eu.bot
	eu.cls = "war"
	eu.bot = false
	if Skins.na_luta(sim, eu) != "alpha":
		falha.call("equipada, a skin não valeu na partida")
	if sim.fx == null or not sim.fx.skills.pele.is_valid() or str(sim.fx.skills.pele.call(eu)) != "alpha":
		falha.call("os efeitos não sabem a skin do lutador")
	eu.bot = true
	if Skins.na_luta(sim, eu) != "":
		falha.call("bot vestiu a skin do jogador")
	eu.bot = bot
	eu.cls = cls
	sim.prof = antes
