extends SceneTree
# Audita a arte das cartas (assets/ui/cartas/*.png) pela especificação v1.1 e mede a
# coerência das novas com as originais sem esconder nenhum percentual.
# Uso: godot --headless --path . -s res://ferramentas/auditar_cartas.gd -- [--gravar-gabarito]
#   --gravar-gabarito  grava data/cartas_gabarito.json medido SÓ das originais (todas menos a
#                      lista "novas" de data/cartas_arte.json). Rode uma vez com as 69 aprovadas.
# Gera relatorios/cartas_auditoria.md e relatorios/cartas_folha.png (todas em 128 + mini 32
# ampliada 2x, novas com moldura amarela, em ordem alfabética, 6 por linha). REPROVA só por
# formato eliminatório da v1.1: 512x512, grade 128, blocos 4x4 uniformes, alfa binário,
# máximo de 32 cores visíveis e cantos transparentes. Paleta comum e demais medidas de
# coerência são informativas ou atenção de QC, nunca reprovação automática.

const ARTE := preload("res://interface/cartas_arte.gd")
const MEDIDAS := ["cores", "ocupacao", "preenche_caixa", "centro_dx", "centro_dy", "luminancia", "contraste", "borda_escura", "orfaos"]


func _initialize() -> void:
	var gravar := "--gravar-gabarito" in OS.get_cmdline_user_args()
	var novas: Array = ARTE.cfg().get("novas", [])
	var ids := ARTE.ids_com_png()
	if ids.is_empty():
		print("auditar_cartas: nenhum PNG em ", ARTE.PASTA)
		quit(1)
		return
	var dados := {}
	for id in ids:
		var img := ARTE.ler_png(id)
		var g := ARTE.para_grade_conferido(img)
		var na_grade := g != null
		if g == null:
			g = img if img.get_width() == int(ARTE.cfg().get("grade", 128)) else ARTE.para_grade_rapido(img)
		var m := ARTE.metricas(g)
		m["na_grade"] = na_grade
		m["tam"] = "%dx%d" % [img.get_width(), img.get_height()]
		m["_g"] = g
		dados[id] = m
	# gabarito: só das originais
	var originais := ids.filter(func(i): return not i in novas)
	var gab := {"medido_de": originais.size(), "faixas": {}}
	var paleta := {}
	for id in originais:
		for b in dados[id]["_baldes"]:
			paleta[b] = true
	for k in MEDIDAS:
		var vals: Array = originais.map(func(i): return float(dados[i][k]))
		vals.sort()
		gab["faixas"][k] = {"min": vals[0], "p10": _pct(vals, 0.1), "p90": _pct(vals, 0.9), "max": vals[-1]}
	gab["max_cores"] = int(gab["faixas"]["cores"]["max"])
	var pb := paleta.keys()
	pb.sort()
	gab["paleta_baldes"] = pb
	if gravar:
		var f := FileAccess.open(ARTE.GABARITO_PATH, FileAccess.WRITE)
		f.store_string(JSON.stringify(gab, "\t"))
		f.close()
		print("gabarito gravado de %d originais em %s" % [originais.size(), ARTE.GABARITO_PATH])
	else:
		var salvo := ARTE.gabarito()
		if not salvo.is_empty():
			gab = salvo   # compara contra o gabarito congelado, não contra o medido agora
	_relatorio(ids, novas, dados, gab)
	_folha(ids, novas, dados)
	quit()


func _pct(vals: Array, p: float) -> float:
	var i := clampi(int(round(p * (vals.size() - 1))), 0, vals.size() - 1)
	return float(vals[i])


func _relatorio(ids: Array, novas: Array, dados: Dictionary, gab: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://relatorios"))
	var paleta := {}
	for b in gab.get("paleta_baldes", []):
		paleta[int(b)] = true
	var l := PackedStringArray()
	var max_cores := int(ARTE.cfg().get("max_cores_visiveis", 32))
	var referencia_paleta := float(ARTE.cfg().get("referencia_na_paleta", 0.9))
	l.append("# Auditoria da arte das cartas, especificação v1.1\n")
	l.append("Gabarito medido de %d originais. REPROVA só por formato eliminatório: 512x512, grade lógica 128, blocos 4x4 uniformes, alfa binário, no máximo %d cores visíveis e cantos transparentes. Paleta comum é só informativa, com percentual reportado para cada carta e sem reprovar paleta elemental própria. Demais medidas fora das faixas dos originais são atenção para revisão visual de contorno e contraste, não reprovação automática. Leitura a 104 px com mínimo 8,8 é gate visual do QC.\n" % [int(gab.get("medido_de", 0)), max_cores])
	l.append("| # | carta | nova | tamanho | grade | alfa parcial | cantos não transparentes | cores | na paleta comum, informativo | ocupação | luminância | contraste | borda escura | órfãos | resultado |")
	l.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	var reprovadas := 0
	var abaixo_referencia_paleta: Array = []
	for i in range(ids.size()):
		var id: String = ids[i]
		var m: Dictionary = dados[id]
		var notas: Array = []
		var reprova := false
		if not m["na_grade"]:
			reprova = true
			notas.append("fora da grade 512/128")
		if int(m["alfa_parcial"]) > 0:
			reprova = true
			notas.append("alfa parcial")
		if int(m["cores"]) > max_cores:
			reprova = true
			notas.append("cores acima de %d" % max_cores)
		if int(m["cantos_nao_transparentes"]) > 0:
			reprova = true
			notas.append("cantos não transparentes")
		var fp := ARTE.fracao_na_paleta(m["_g"], paleta) if not paleta.is_empty() else 1.0
		if fp < referencia_paleta:
			notas.append("paleta comum %d%%, informativo" % int(round(fp * 100.0)))
			abaixo_referencia_paleta.append("%s %d%%" % [id, int(round(fp * 100.0))])
		for k in MEDIDAS:
			var fx: Dictionary = gab.get("faixas", {}).get(k, {})
			if fx.is_empty():
				continue
			var v := float(m[k])
			if v < float(fx["min"]) or v > float(fx["max"]):
				notas.append(k + " fora da faixa, atenção")
			elif v < float(fx["p10"]) or v > float(fx["p90"]):
				notas.append(k + " atenção")
		if reprova:
			reprovadas += 1
		l.append("| %d | %s | %s | %s | %s | %d | %d | %d | %d%% | %.2f | %.2f | %.2f | %.2f | %.2f | %s |" % [i + 1, id,
			"sim" if id in novas else "", m["tam"], "ok" if m["na_grade"] else "NÃO", int(m["alfa_parcial"]),
			int(m["cantos_nao_transparentes"]), int(m["cores"]),
			int(round(fp * 100.0)), float(m["ocupacao"]), float(m["luminancia"]), float(m["contraste"]),
			float(m["borda_escura"]), float(m["orfaos"]),
			("REPROVA: " if reprova else "ok ") + ", ".join(notas)])
	l.append("\n%d de %d reprovadas por formato eliminatório da v1.1." % [reprovadas, ids.size()])
	l.append("Abaixo da referência de %d%% na paleta comum, só informativo e sem reprovar: %s." % [int(round(referencia_paleta * 100.0)), ", ".join(abaixo_referencia_paleta) if not abaixo_referencia_paleta.is_empty() else "nenhuma"])
	var f := FileAccess.open("res://relatorios/cartas_auditoria.md", FileAccess.WRITE)
	f.store_string("\n".join(l))
	f.close()
	print("relatório: relatorios/cartas_auditoria.md (%d reprovadas por formato de %d; paleta comum só informativa)" % [reprovadas, ids.size()])
	print("abaixo da referência de %d%% na paleta comum, sem reprovar: %s" % [int(round(referencia_paleta * 100.0)), ", ".join(abaixo_referencia_paleta) if not abaixo_referencia_paleta.is_empty() else "nenhuma"])


func _folha(ids: Array, novas: Array, dados: Dictionary) -> void:
	var cw := 128 + 8 + 64 + 16
	var ch := 128 + 16
	var cols := 6
	var linhas := int(ceil(ids.size() / float(cols)))
	var folha := Image.create(cols * cw, linhas * ch, false, Image.FORMAT_RGBA8)
	folha.fill(Color(0.09, 0.09, 0.12))
	for i in range(ids.size()):
		var id: String = ids[i]
		var x0 := (i % cols) * cw + 8
		var y0 := int(i / cols) * ch + 8
		var g: Image = dados[id]["_g"]
		if id in novas:
			folha.fill_rect(Rect2i(x0 - 4, y0 - 4, 128 + 8, 128 + 8), Color(1.0, 0.8, 0.2))
			folha.fill_rect(Rect2i(x0 - 2, y0 - 2, 128 + 4, 128 + 4), Color(0.09, 0.09, 0.12))
		var g128 := g.duplicate() as Image
		if g128.get_width() != 128:
			g128.resize(128, 128, Image.INTERPOLATE_NEAREST)
		folha.blend_rect(g128, Rect2i(0, 0, 128, 128), Vector2i(x0, y0))
		var mi := ARTE.mini(g128)
		mi.resize(64, 64, Image.INTERPOLATE_NEAREST)
		folha.blend_rect(mi, Rect2i(0, 0, 64, 64), Vector2i(x0 + 136, y0 + 32))
	folha.save_png(ProjectSettings.globalize_path("res://relatorios/cartas_folha.png"))
	print("folha: relatorios/cartas_folha.png (ordem = coluna # do relatório)")
