extends RefCounted
# Teste do texto das cartas na escolha da rodada: nenhuma linha pode passar da borda, em nenhuma
# carta, para nenhum herói, em português e em inglês. Também confere o painel "SUA BUILD".
# Quebrou? Encurte o "rotulo" em data/cartas.json (e a tradução em data/idioma_en.json).

const UIC := preload("res://interface/ui_cards.gd")
const CARTAS := preload("res://nucleo/cartas.gd")
const IDIOMA := preload("res://interface/idioma.gd")


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Texto das cartas: " + s)
	var f: Font = UIC.UI.body_font()
	var larg := UIC.CW - 10.0   # miolo da carta, como em ui_cards.gd _front
	var alt := (UIC.CH - 10.0) - 130.0 - 66.0 - UIC.PE_EFEITOS
	var idioma_antes: String = IDIOMA.atual
	for lingua in ["pt", "en"]:
		IDIOMA.atual = lingua
		for c in sim.CARDS:
			var id := str(c["id"])
			for cls in sim.CLS:
				var lay: Dictionary = UIC.layout_efeitos(CARTAS.linhas(sim, CARTAS.efeitos_da_carta(c, str(cls))), larg, alt)
				if float(lay["fim"]) > alt:
					falha.call("%s (%s, %s) passa %.0f px da borda de baixo" % [id, cls, lingua, float(lay["fim"]) - alt])
				var chao := -99.0
				for it in lay["itens"]:
					if float(it["y"]) - chao < 10.0:
						falha.call("%s (%s, %s): linhas em cima uma da outra" % [id, cls, lingua])
					chao = float(it["y"]) + (it["linhas"].size() - 1) * f.get_height(it["tam"])
					for frase in it["linhas"]:
						if f.get_string_size(frase, HORIZONTAL_ALIGNMENT_LEFT, -1, it["tam"]).x > float(it["larg"]):
							falha.call("%s (%s, %s): '%s' passa da lateral" % [id, cls, lingua, frase])
			var nome := IDIOMA.t(str(c["nome"]))
			var tf: Font = UIC.UI.title_font()
			if tf.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, UIC.tam_que_cabe(nome, 19, larg - 8.0, 10, tf)).x > larg - 8.0:
				falha.call("nome '%s' (%s) não cabe na carta" % [nome, lingua])
	IDIOMA.atual = idioma_antes
	var box := Rect2(40, 498, 470, 92)
	for n in range(1, 31):
		var gr: Dictionary = UIC.grade_build(n, box)
		for r in gr["rects"]:
			if not box.encloses(r):
				falha.call("SUA BUILD com %d cartas sai do painel" % n)
				break
		var mostradas: int = gr["rects"].size() - (1 if gr["sobra"] > 0 else 0)
		if mostradas + int(gr["sobra"]) != n:
			falha.call("SUA BUILD com %d cartas conta errado no +N" % n)
	print("   texto das cartas: %d cartas x %d heróis em 2 idiomas, ok = %s" % [sim.CARDS.size(), sim.CLS.size(), str(problemas.is_empty())])
	return problemas
