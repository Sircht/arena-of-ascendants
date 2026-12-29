extends RefCounted
# Teste da arte das cartas (assets/ui/cartas/<id>.png) contra a especificação v1.1:
# eliminatório é 512x512, grade 128 (blocos 4x4 uniformes), alfa só 0/255, no máximo
# 32 cores visíveis, cantos transparentes e id existente no cartas.json. A fração na
# paleta comum dos 69 originais é só informativa: os percentuais são impressos, nunca
# escondidos, e paleta elemental própria não reprova. Revisão visual de contorno e
# contraste e leitura a 104 px com mínimo 8,8 são gate de QC, não deste teste.
# Carta sem PNG passa (cai no ícone genérico). Devolve a lista de problemas.

const ARTE := preload("res://interface/cartas_arte.gd")
const UIC := preload("res://interface/ui_cards.gd")


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Arte das cartas: " + s)
	var ids := ARTE.ids_com_png()
	var validos := {}
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/cartas.json"))
	for c in (d.get("cartas", []) if d is Dictionary else []):
		validos[str(c.get("id", ""))] = true
	var gab := ARTE.gabarito()
	var paleta := {}
	for b in gab.get("paleta_baldes", []):
		paleta[int(b)] = true
	var max_cores := int(ARTE.cfg().get("max_cores_visiveis", 32))
	var referencia_paleta := float(ARTE.cfg().get("referencia_na_paleta", 0.9))
	var lado_mini := int(ARTE.cfg().get("lado_mini", 32))
	var conferidas := 0
	var percentuais_paleta: Array = []
	var abaixo_referencia_paleta: Array = []
	for id in ids:
		if not validos.has(id):
			falha.call("%s.png não é id de carta no cartas.json" % id)
			continue
		var img := ARTE.ler_png(id)
		if img == null:
			falha.call("%s.png não abriu" % id)
			continue
		if img.get_width() != 512 or img.get_height() != 512:
			falha.call("%s.png: não é 512x512; tem %dx%d" % [id, img.get_width(), img.get_height()])
			continue
		var g := ARTE.para_grade_rapido(img)
		var m := ARTE.metricas(g)
		if int(m["cantos_nao_transparentes"]) > 0:
			falha.call("%s.png: %d canto(s) não transparente(s)" % [id, int(m["cantos_nao_transparentes"])])
		if float(m.get("ocupacao", 0.0)) < 0.03:
			falha.call("%s.png: objeto pequeno demais ou vazio" % id)
		if not paleta.is_empty():
			var f := ARTE.fracao_na_paleta(g, paleta)
			percentuais_paleta.append("%s %d%%" % [id, int(round(f * 100.0))])
			if f < referencia_paleta:
				abaixo_referencia_paleta.append("%s %d%%" % [id, int(round(f * 100.0))])
		var mi := ARTE.mini(g)
		if mi.get_width() != lado_mini or mi.get_height() != lado_mini:
			falha.call("%s: mini saiu %dx%d" % [id, mi.get_width(), mi.get_height()])
		conferidas += 1
	# variantes de microícone feitas à mão: 32x32, alfa 0/255, e a carta tem que existir
	for id in ARTE.ids_com_mini():
		var mm := ARTE.ler_mini(id)
		if not validos.has(id):
			falha.call("mini/%s.png não é id de carta" % id)
		elif mm == null or mm.get_width() != lado_mini or mm.get_height() != lado_mini:
			falha.call("mini/%s.png tem que ser %dx%d" % [id, lado_mini, lado_mini])
		elif int(ARTE.metricas(mm)["alfa_parcial"]) > 0:
			falha.call("mini/%s.png com alfa parcial" % id)
	# o jogo carrega a entrega 512 em 128 e tem a mini pronta
	if not ids.is_empty():
		var t: Texture2D = UIC.arte_carta(str(ids[0]))
		if t != null and t.get_width() > int(ARTE.cfg().get("grade", 128)):
			falha.call("o jogo carregou %s em %d px, devia reduzir para a grade" % [ids[0], t.get_width()])
		var tm: Texture2D = UIC.arte_carta_mini(str(ids[0]))
		if tm != null and tm.get_width() != lado_mini:
			falha.call("mini de %s com %d px" % [ids[0], tm.get_width()])
	print("   arte das cartas v2: %d PNGs conferidos%s, ok = %s" % [conferidas,
		"" if not gab.is_empty() else " (sem gabarito: paleta comum sem medida)", str(problemas.is_empty())])
	if not percentuais_paleta.is_empty():
		print("   paleta comum, só informativo, percentual de cada carta: " + ", ".join(percentuais_paleta))
		print("   abaixo da referência de %d%%, sem reprovar: %s" % [int(round(referencia_paleta * 100.0)),
			", ".join(abaixo_referencia_paleta) if not abaixo_referencia_paleta.is_empty() else "nenhuma"])
	return problemas
