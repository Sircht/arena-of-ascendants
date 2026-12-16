extends RefCounted
# Seleção de heróis padronizada (15/12/2026): retrato da Vesper legível na grade, arte de corpo
# inteiro em escala e contraste parecidos para os 7 (Aion não some no fundo) e painel COMO JOGAR
# sem sobreposição nem vazamento, mesmo com a frase e as descrições longas do Aion.
# Números em data/selecao_layout.json (retratos, artes_destaque, selecao_solo, info_centro).
# Devolve a lista de problemas (vazia = tudo certo).

const UIS := preload("res://interface/ui_select.gd")
const SPL := preload("res://interface/splash.gd")
const UI := preload("res://interface/ui.gd")
const HEROIS := ["war", "arc", "mag", "dk", "brom", "ves", "aion"]
const TELA_SEL := preload("res://interface/tela_selecao.gd")


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Seleção padronizada: " + s)
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/selecao_layout.json"))
	if not d is Dictionary:
		falha.call("data/selecao_layout.json não abriu")
		return problemas
	_retratos(d, falha)
	_artes(d, falha)
	_texto_solo(sim, d, falha)
	_texto_sala(sim, d, falha)
	_grade_sem_sobreposicao(sim, falha)
	_texto_destaque(sim, d, falha)
	print("   seleção padronizada: ok = %s" % str(problemas.is_empty()))
	return problemas


# recorte do rosto de cada herói dentro do canvas 825x1050, e o da Vesper em cima da máscara
static func _retratos(d: Dictionary, falha: Callable) -> void:
	var retratos: Dictionary = d.get("retratos", {})
	for cls in HEROIS:
		var img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/%s/selecao.png" % cls))
		if img == null or img.is_empty():
			falha.call("assets/%s/selecao.png não abriu" % cls)
			continue
		if img.get_width() != 825 or img.get_height() != 1050:
			falha.call("canvas de %s fora do padrão 825x1050 (%dx%d)" % [cls, img.get_width(), img.get_height()])
		var rec: Array = retratos.get(cls, [])
		if rec.size() < 3:
			falha.call("retrato de %s faltando em selecao_layout.json" % cls)
			continue
		var lado := float(rec[2])
		var caixa := Rect2(float(rec[0]) - lado * 0.5, float(rec[1]) - lado * 0.5, lado, lado)
		if not Rect2(0, 0, img.get_width(), img.get_height()).encloses(caixa):
			falha.call("recorte de %s vaza do canvas (%s)" % [cls, str(caixa)])
	# regressão do print de 15/12/2026: Vesper era só o capuz cortado embaixo da carta
	var ves: Array = retratos.get("ves", [0, 0, 0])
	if float(ves[0]) < 400.0 or float(ves[0]) > 550.0 or float(ves[1]) < 120.0 or float(ves[1]) > 230.0 \
			or float(ves[2]) < 160.0:
		falha.call("recorte da Vesper saiu da máscara (%s), ela volta a ser só capuz na grade" % str(ves))


# escala e brilho do destaque dentro de uma faixa sã, com Aion e Vesper reforçados
static func _artes(d: Dictionary, falha: Callable) -> void:
	for cls in HEROIS:
		var pad := SPL.arte_padrao(cls)
		var escala := float(pad.get("escala", 1.0))
		var brilho := float(pad.get("brilho", 1.0))
		if escala < 0.9 or escala > 1.3 or brilho < 0.95 or brilho > 1.3:
			falha.call("arte de %s fora da faixa padronizada (escala %.2f, brilho %.2f)" % [cls, escala, brilho])
	var aion := SPL.arte_padrao("aion")
	if float(aion.get("escala", 1.0)) < 1.05 or float(aion.get("brilho", 1.0)) < 1.05:
		falha.call("Aion sem reforço de escala e brilho, volta a sumir no fundo")
	if float(aion.get("fundo_sem_splash", 0.0)) < 0.4:
		falha.call("painel atrás de quem não tem splash fraco demais")
	var ves := SPL.arte_padrao("ves")
	if float(ves.get("escala", 1.0)) <= 1.0 or float(ves.get("desloca_y_fracao", 0.0)) <= 0.0:
		falha.call("Vesper sem escala e descida, volta a flutuar menor que os outros")


# painel COMO JOGAR solo: frase e descrição de todos os heróis cabem empilhadas no painel
static func _texto_solo(sim, d: Dictionary, falha: Callable) -> void:
	var info: Dictionary = d.get("selecao_solo", {}).get("info", {})
	var f := UI.body_font()
	var largura := float(info.get("largura", 434)) - float(info.get("margem", 14)) * 2.0
	var frase_tam := int(info.get("frase_tamanho", 13))
	var desc_tam := int(info.get("desc_tamanho", 13))
	var frase_max := int(info.get("frase_max_linhas", 2))
	var desc_max := int(info.get("desc_max_linhas", 2))
	# altura empilhada no pior caso (frase e descrição no máximo de linhas)
	var pior := float(info.get("margem", 14)) + float(info.get("titulo_tamanho", 15)) * 0.8 \
		+ f.get_height(frase_tam) * (0.9 + float(frase_max - 1)) \
		+ float(info.get("espaco_antes_skill", 8)) + f.get_height(int(info.get("skill_tamanho", 14))) * 0.9 \
		+ f.get_height(desc_tam) * (0.95 + float(desc_max - 1)) + f.get_height(desc_tam) * 0.3
	if pior > float(info.get("altura", 122)):
		falha.call("texto do painel solo não cabe na altura (%.0f > %.0f)" % [pior, float(info.get("altura", 122))])
	for cls in HEROIS:
		var bd: Dictionary = sim.BAL.get(cls, {})
		var frase := UIS.cortar_texto(f, str(bd.get("frase", "")), largura, frase_tam, frase_max)
		if UIS.linhas_texto(f, frase, largura, frase_tam) > frase_max:
			falha.call("frase de %s passa de %d linhas no painel solo" % [cls, frase_max])
		for chave in ["b", "q", "e", "r", "s"]:
			var desc := UIS.cortar_texto(f, str(bd.get("skills", {}).get(chave, {}).get("desc", "")),
				largura, desc_tam, desc_max)
			if UIS.linhas_texto(f, desc, largura, desc_tam) > desc_max:
				falha.call("descrição %s de %s passa de %d linhas no painel solo" % [chave, cls, desc_max])


# painel COMO JOGAR da sala: mesma conta, em pixels do quadro 1920x1080
static func _texto_sala(sim, d: Dictionary, falha: Callable) -> void:
	var info: Dictionary = d.get("info_centro", {})
	var fonte_path := str(d.get("fontes", {}).get("texto", ""))
	var f: Font = load(fonte_path) if ResourceLoader.exists(fonte_path) else UI.body_font()
	var largura := float(info.get("largura", 724)) - float(info.get("margem_x", 32)) * 2.0
	var frase_tam := int(d.get("frase_heroi", {}).get("tamanho", 26))
	var desc_tam := int(d.get("descricao_habilidade", {}).get("tamanho", 23))
	var frase_max := int(info.get("frase_max_linhas", 2))
	var desc_max := int(info.get("desc_max_linhas", 2))
	var pior := 12.0 + float(info.get("titulo_tamanho", 24)) * 0.8 \
		+ f.get_height(frase_tam) * (0.95 + float(frase_max - 1)) \
		+ float(info.get("espaco_antes_skill", 16)) + f.get_height(int(info.get("skill_tamanho", 24))) * 0.85 \
		+ f.get_height(desc_tam) * (0.95 + float(desc_max - 1)) + f.get_height(desc_tam) * 0.3
	if pior > float(info.get("altura", 184)):
		falha.call("texto do painel da sala não cabe na altura (%.0f > %.0f)" % [pior, float(info.get("altura", 184))])
	for cls in HEROIS:
		var bd: Dictionary = sim.BAL.get(cls, {})
		var frase := UIS.cortar_texto(f, str(bd.get("frase", "")), largura, frase_tam, frase_max)
		if UIS.linhas_texto(f, frase, largura, frase_tam) > frase_max:
			falha.call("frase de %s passa de %d linhas no painel da sala" % [cls, frase_max])
		for chave in ["b", "q", "e", "r", "s"]:
			var desc := UIS.cortar_texto(f, str(bd.get("skills", {}).get(chave, {}).get("desc", "")),
				largura, desc_tam, desc_max)
			if UIS.linhas_texto(f, desc, largura, desc_tam) > desc_max:
				falha.call("descrição %s de %s passa de %d linhas no painel da sala" % [chave, cls, desc_max])


# grade, painel, poções e CONFIRMAR sem se encostar no quadro lógico 960x600
static func _grade_sem_sobreposicao(sim, falha: Callable) -> void:
	var info: Dictionary = UIS.solo().get("info", {})
	var painel := Rect2(float(info.get("x", 176)), float(info.get("y", 378)),
		float(info.get("largura", 434)), float(info.get("altura", 122)))
	for i in range(8):
		var carta := UIS.card_rect(sim, i)
		if carta.intersects(painel):
			falha.call("carta %d da grade sobrepõe o painel COMO JOGAR" % (i + 1))
		if not Rect2(0, 0, 960, 600).encloses(carta):
			falha.call("carta %d da grade vaza da tela" % (i + 1))
	if painel.intersects(UIS.ready_rect()) or painel.intersects(UIS.pocao_rect("cura")) \
			or painel.intersects(UIS.pocao_rect("escudo")):
		falha.call("painel COMO JOGAR sobrepõe poção ou CONFIRMAR")


# destaque da sala: faixa de função, título e nomes das habilidades cabem sem vazar
# nem encostar no vizinho, para todos os heróis (print do Aion cortado em 15/12/2026)
static func _texto_destaque(sim, d: Dictionary, falha: Callable) -> void:
	var fontes: Dictionary = d.get("fontes", {})
	var f_negrito: Font = load(str(fontes.get("negrito", "")))
	var f_texto: Font = load(str(fontes.get("texto", "")))
	if f_negrito == null or f_texto == null:
		falha.call("fontes da seleção não abriram")
		return
	var faixa: Dictionary = d.get("texto_funcao", {})
	var titulo: Dictionary = d.get("titulo_heroi", {})
	var hab: Dictionary = d.get("habilidades", {})
	for cls in HEROIS + ["atlas"]:
		var bd: Dictionary = sim.BAL.get(cls, {})
		var papel := str(bd.get("papel", "")).to_upper()
		var classe := str(bd.get("nome", "")).to_upper()
		var txt_faixa := papel if papel == classe else "%s  ·  %s" % [papel, classe]
		var w := f_negrito.get_string_size(txt_faixa, HORIZONTAL_ALIGNMENT_LEFT, -1, int(faixa.get("tamanho", 29))).x
		if w > float(faixa.get("largura", 0)):
			falha.call("faixa de função de %s vaza (%.0f > %.0f): %s" % [cls, w, float(faixa.get("largura", 0)), txt_faixa])
		var txt_titulo := "%s, %s  ·  dificuldade %d/3" % [str(bd.get("heroi", cls)), str(bd.get("titulo", "")), int(bd.get("dificuldade", 1))]
		# título pode encolher até 80% pelo texto(); abaixo disso lê pequeno demais
		w = f_texto.get_string_size(txt_titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, int(titulo.get("tamanho", 27))).x
		if w > float(titulo.get("largura", 0)) / 0.8:
			falha.call("título de %s vaza mesmo encolhendo: %s" % [cls, txt_titulo])
		for chave in ["b", "q", "e", "s", "r"]:
			var nome_sk := str(bd.get("skills", {}).get(chave, {}).get("nome", "")).to_upper()
			for linha in TELA_SEL.linhas_nome_skill(nome_sk):
				w = f_negrito.get_string_size(linha, HORIZONTAL_ALIGNMENT_LEFT, -1, int(hab.get("tamanho_nome", 16))).x
				if w > float(hab.get("largura_nome", 100)) / 0.8:
					falha.call("nome de skill de %s vaza da coluna: %s" % [cls, linha])
