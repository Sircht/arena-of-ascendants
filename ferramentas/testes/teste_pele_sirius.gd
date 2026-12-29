extends RefCounted
# Pele modular do Sirius e do Raijin (nucleo/pele_heroi.gd): os PNGs existem, o que a skin não traz vem da normal, e trocar de pele
# troca de verdade o que o Raijin veste. Cria uma skin de mentira na memória e apaga no fim.

const PELE := preload("res://nucleo/pele_heroi.gd")
const SKINS := preload("res://nucleo/skins_heroi.gd")
const PNGS := ["sirius_cor", "sirius_brilho", "raijin_cor", "raijin_brilho", "raijin_solidez"]
const CORES := ["raio", "ciano", "violeta", "ouro", "contorno_cheio", "contorno_vazio", "luz_interna", "fio"]


static func rodar(_sim) -> Array:
	var p: Array = []
	var ok := func(c: bool, txt: String) -> void:
		if not c:
			p.append("Pele do Sirius: " + txt)
	var normal: Dictionary = SKINS.normal("sirius")
	ok.call(PELE.tem("sirius") and not PELE.tem("lyra"), "só herói com bloco normal usa pele solta")
	for n in PNGS:
		ok.call(ResourceLoader.exists(str(normal.get("texturas", "")).path_join(n + ".png")), "falta o PNG " + n)
	for id in [""] + SKINS.ids("sirius"):
		var cores: Dictionary = normal.get("cores", {}) if id == "" else SKINS.dados("sirius", id).get("cores", {})
		for c in cores:
			ok.call(CORES.has(c) and Color.html_is_valid(str(cores[c])), "cor desconhecida ou inválida: %s %s" % [id, c])
	for c in CORES:
		ok.call(normal.get("cores", {}).has(c), "falta a cor %s na normal" % c)
	ok.call(ResourceLoader.exists(PELE.valor("sirius", "", "aura")), "falta a aura")

	var skins: Dictionary = SKINS._cfg["sirius"]["skins"]
	skins["_prova"] = {"texturas": "res://assets/sirius/pele/_nao_existe", "cores": {"ouro": "ff0000"}}
	ok.call(PELE.textura("sirius", "_prova", "sirius_cor") == PELE.textura("sirius", "", "sirius_cor"), "PNG que falta não veio da normal")
	ok.call(PELE.cor("sirius", "_prova", "ouro") == Color.RED, "cor da skin não vale")
	ok.call(PELE.cor("sirius", "_prova", "raio") == PELE.cor("sirius", "", "raio"), "cor que falta não veio da normal")
	var lobo = load("res://arena3d/raijin_3d.gd").new()
	ok.call(lobo._mats.size() == 2 and lobo._mats[1].get_shader_parameter("solidez") != null, "Raijin sem os PNGs")
	lobo.vestir_pele("_prova")
	ok.call(lobo._mats.size() == 2 and not lobo._solidos.is_empty(), "Raijin não trocou de pele")
	lobo.free()
	skins.erase("_prova")
	PELE._achadas.clear()
	PELE._cores.clear()
	return p
