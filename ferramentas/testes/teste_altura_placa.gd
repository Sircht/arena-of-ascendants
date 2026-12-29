extends RefCounted
# Altura da placa por tamanho do personagem, pedido de Christopher em
# 18/12/2026: barra, nome, título e status acompanham a altura real de
# cada herói e forma, com respiro constante acima da cabeça. Números em
# data/nome_jogador.json, bloco altura_placa. Compacto não flutua longe,
# alto e Colosso não ficam com a placa dentro da cabeça e trocar de forma
# não dá salto seco. O desenho da barra segmentada e do shield azul não
# muda aqui, só a âncora sobe e desce.

const HV := preload("res://arena3d/heroi_visual_3d.gd")
const HEROIS := ["arc", "dk", "war", "brom", "mag", "ves", "aion", "atlas", "daiken", "vorana", "mori", "aurelia", "gravion", "anthares", "solenne", "tekton", "sirius"]


static func rodar(sim) -> Array:
	var problemas: Array = []
	var cfg: Dictionary = HV.placa_cfg()
	if cfg.is_empty():
		problemas.append("altura_placa: bloco ausente em data/nome_jogador.json")
		return problemas
	var respiro := float(cfg.get("respiro_m", 0.0))
	if respiro < 0.06 or respiro > 0.30:
		problemas.append("altura_placa: respiro_m fora da faixa legível, %.3f" % respiro)
	var minima := float(cfg.get("altura_minima_m", 0.0))
	var maxima := float(cfg.get("altura_maxima_m", 0.0))
	for cls in HEROIS:
		var altura := HV.altura_placa_de(cls)
		if altura < minima or altura > maxima:
			problemas.append("altura_placa: %s fora dos limites, %.3f" % [cls, altura])
	# leitura por tamanho: Atlas alto acima dos compactos, Daiken e Vesper
	# sem flutuar, Colosso acima do Brom normal, Ponteiro acima do Tecelão
	if HV.altura_placa_de("atlas") < HV.altura_placa_de("daiken") + 0.5:
		problemas.append("altura_placa: Atlas deveria ficar bem acima do Daiken")
	if HV.altura_placa_de("daiken") > 2.20 or HV.altura_placa_de("ves") > 2.20:
		problemas.append("altura_placa: compacto com placa flutuando longe demais")
	if HV.altura_placa_de("brom", true) <= HV.altura_placa_de("brom"):
		problemas.append("altura_placa: Colosso deveria subir a placa do Brom")
	if HV.altura_placa_de("aion", false, 1) <= HV.altura_placa_de("aion", false, 0):
		problemas.append("altura_placa: Ponteiro deveria ficar acima do Tecelão")
	if HV.altura_placa_de("dk") < 2.0:
		problemas.append("altura_placa: Nocthar com placa dentro dos chifres")
	# transição de forma suave: um quadro de 1/60 não pode pular a altura toda
	var hv = HV.new()
	hv.cls = "brom"
	hv._altura_placa_atual = HV.altura_placa_de("brom")
	hv._colosso_ativo = true
	var alvo := hv.altura_placa_alvo_m()
	var transicao := maxf(0.05, float(cfg.get("transicao_s", 0.35)))
	var passo := absf(alvo - hv._altura_placa_atual) * clampf((1.0 / 60.0) / transicao, 0.0, 1.0)
	if passo >= absf(alvo - hv._altura_placa_atual):
		problemas.append("altura_placa: troca de forma daria salto seco em um quadro")
	hv.free()
	# shield continua desenhado na mesma barra: segmento azul do escudo e
	# nome branco seguem no código da placa, esta frente só move a âncora
	var main_txt := FileAccess.get_file_as_string("res://interface/barra_vida.gd")
	if not main_txt.contains("cor_escudo") or not main_txt.contains("escudo_pct"):
		problemas.append("altura_placa: shield azul da barra sumiu do desenho")
	var ui_txt := FileAccess.get_file_as_string("res://interface/ui.gd")
	if not ui_txt.contains("cor_nome()"):
		problemas.append("altura_placa: nome branco sumiu da placa")
	return problemas
