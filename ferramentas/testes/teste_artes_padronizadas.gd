extends RefCounted
# Artes padronizadas (16/12/2026): splash 768x1152 e retrato 768x768 transparentes
# para Lyra, Nyxar, Valeron, Brom, Thalion, Vesper e Aion nas duas formas, mapa em
# data/artes_padronizadas.json. Atlas pendente nomeado, sem quebrar a selecao.
# Emblemas de faccao 512x512 transparentes em data/faccoes.json.
const SPL := preload("res://interface/splash.gd")
const PADRONIZADOS := ["arc", "dk", "war", "brom", "mag", "ves", "aion"]

static func _confere_png(problemas: Array, caminho: String, largura: int, altura: int, rotulo: String) -> void:
	if caminho == "" or not FileAccess.file_exists(caminho):
		problemas.append("Artes padronizadas: %s faltando (%s)" % [rotulo, caminho])
		return
	var img := Image.load_from_file(ProjectSettings.globalize_path(caminho))
	if img == null or img.is_empty():
		problemas.append("Artes padronizadas: %s nao abriu" % rotulo)
		return
	if img.get_width() != largura or img.get_height() != altura:
		problemas.append("Artes padronizadas: %s fora do canvas %dx%d (%dx%d)" % [rotulo, largura, altura, img.get_width(), img.get_height()])
	if not img.detect_alpha():
		problemas.append("Artes padronizadas: %s sem transparencia" % rotulo)

static func rodar(_sim) -> Array:
	var problemas: Array = []
	var d := SPL.artes_padronizadas()
	if d.is_empty():
		return ["Artes padronizadas: data/artes_padronizadas.json nao leu"]
	for cls in PADRONIZADOS:
		if not SPL.tem_arte_padronizada(cls):
			problemas.append("Artes padronizadas: %s nao esta padronizado" % cls)
		_confere_png(problemas, SPL.caminho_arte_padronizada(cls, "splash"), 768, 1152, cls + " splash")
		_confere_png(problemas, SPL.caminho_arte_padronizada(cls, "retrato"), 768, 768, cls + " retrato")
	for forma in ["tecelao", "ponteiro"]:
		_confere_png(problemas, SPL.caminho_arte_padronizada("aion", "splash", forma), 768, 1152, "aion " + forma + " splash")
		_confere_png(problemas, SPL.caminho_arte_padronizada("aion", "retrato", forma), 768, 768, "aion " + forma + " retrato")
	var atlas: Dictionary = d.get("herois", {}).get("atlas", {})
	if not bool(atlas.get("pendente_padronizar", false)):
		problemas.append("Artes padronizadas: Atlas tinha que estar nomeado pendente de padronizar")
	_confere_png(problemas, str(atlas.get("splash", "")), 900, 1350, "atlas arte atual")
	var fac = JSON.parse_string(FileAccess.get_file_as_string("res://data/faccoes.json"))
	if fac is Dictionary:
		for fid in fac.get("faccoes", {}):
			var f: Dictionary = fac["faccoes"][fid]
			_confere_png(problemas, str(f.get("emblema", "")), 512, 512, "emblema " + fid)
			if str(f.get("emblema_nome_novo", "")) == "":
				problemas.append("Artes padronizadas: emblema %s sem nome novo registrado" % fid)
	# Regra de Christopher (16/12/2026): sem quadrado grande delimitando o PNG do destaque; molduras dos cards ficam.
	for arq in ["res://interface/splash.gd", "res://interface/ui_select.gd", "res://interface/tela_selecao.gd", "res://interface/hub/palco.gd", "res://interface/hub/aba_personagens.gd"]:
		var fonte := FileAccess.get_file_as_string(arq)
		for proibido in ["draw_rect(srect", "splash_suave("]:
			if fonte.contains(proibido):
				problemas.append("Artes padronizadas: quadrado atras do boneco voltou em %s (%s)" % [arq, proibido])
	print("   artes padronizadas: ok = %s" % str(problemas.is_empty()))
	return problemas
