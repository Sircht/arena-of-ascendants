extends RefCounted
# Status no personagem (data/status_personagem.json): icone e palavra com
# sombra acima do nome, sem caixa e sem fundo. Duracao e um fio fino
# translucido na cor da familia acima da vida. Nome sempre branco, relacao
# so na barra, anel e seta (interface/cores_leitura.gd).
# Controle duro ambar, lentidao ciano, buff verde.

const CAMINHO := "res://data/status_personagem.json"
static var _cfg := {}


static func cfg() -> Dictionary:
	if _cfg.is_empty() and FileAccess.file_exists(CAMINHO):
		var d = JSON.parse_string(FileAccess.get_file_as_string(CAMINHO))
		_cfg = d if d is Dictionary else {}
	return _cfg


static func estilo() -> Dictionary:
	return cfg().get("estilo_sutil", {})


static func definicao(id: String) -> Dictionary:
	for s in cfg().get("status", []):
		if str(s.get("id", "")) == id:
			return s
	return {}


static func cor_familia(familia: String) -> Color:
	return Color.html(str(cfg().get("familias", {}).get(familia, "ffffff")))


# Registra aplicacao: guarda duracao total e dispara o brilho do rotulo.
static func registrar(m, id: String, duracao: float) -> void:
	if m == null or duracao <= 0.0:
		return
	m.status_total[id] = maxf(float(m.status_total.get(id, 0.0)), duracao)
	m.status_flash[id] = float(cfg().get("flash_s", 0.55))


# Status ativos ordenados por prioridade, com restante, fracao e cor prontos.
static func ativos(m) -> Array:
	var out: Array = []
	if m == null or m.hp <= 0.0:
		return out
	for s in cfg().get("status", []):
		var restante := float(m.get(str(s.get("campo", ""))))
		if restante <= 0.0:
			continue
		var total := maxf(restante, float(m.status_total.get(str(s["id"]), 0.0)))
		out.append({
			"id": str(s["id"]), "rotulo": str(s["rotulo"]), "icone": str(s["icone"]),
			"familia": str(s["familia"]), "cor": cor_familia(str(s["familia"])),
			"prioridade": int(s.get("prioridade", 0)), "cc": bool(s.get("cc", false)),
			"restante": restante, "fracao": clampf(restante / maxf(0.01, total), 0.0, 1.0),
			"flash": float(m.status_flash.get(str(s["id"]), 0.0)),
		})
	out.sort_custom(func(a, b): return int(a["prioridade"]) > int(b["prioridade"]))
	return out


static func visiveis(m) -> Dictionary:
	var todos := ativos(m)
	var maximo := maxi(1, int(cfg().get("max_visiveis", 2)))
	return {"chips": todos.slice(0, maximo), "extras": maxi(0, todos.size() - maximo), "todos": todos}


# Maior CC ativo do jogador, para o HUD proprio mostrar com numero.
static func cc_principal(m) -> Dictionary:
	for s in ativos(m):
		if bool(s["cc"]):
			return s
	return {}


static func desenhar_icone(g, icone: String, c: Vector2, r: float, col: Color) -> void:
	match icone:
		"raiz":
			g.draw_line(c + Vector2(0, -r), c + Vector2(0, r * 0.2), col, 2.0)
			for lado in [-1.0, 0.0, 1.0]:
				g.draw_line(c + Vector2(0, r * 0.1), c + Vector2(lado * r * 0.8, r), col, 1.8)
		"estrela":
			for k in range(4):
				var a := float(k) * PI * 0.5 + PI * 0.25
				g.draw_line(c, c + Vector2(cos(a), sin(a)) * r, col, 2.0)
			g.draw_circle(c, r * 0.28, col)
		"floco":
			for k in range(3):
				var a := float(k) * PI / 3.0
				var d := Vector2(cos(a), sin(a)) * r
				g.draw_line(c - d, c + d, col, 1.8)
		"seta_baixo", "seta_cima":
			var s := 1.0 if icone == "seta_baixo" else -1.0
			g.draw_line(c + Vector2(0, -r * s), c + Vector2(0, r * s), col, 2.2)
			g.draw_line(c + Vector2(0, r * s), c + Vector2(-r * 0.7, r * 0.2 * s), col, 2.2)
			g.draw_line(c + Vector2(0, r * s), c + Vector2(r * 0.7, r * 0.2 * s), col, 2.2)
		"coracao_partido":
			# coração com uma rachadura no meio (carta Ferro em Brasa)
			for lado in [-1.0, 1.0]:
				g.draw_circle(c + Vector2(lado * r * 0.52, -r * 0.3), r * 0.5, col)
				g.draw_colored_polygon(PackedVector2Array([c + Vector2(lado * r * 0.18, -r * 0.1),
					c + Vector2(lado * r, -r * 0.1), c + Vector2(lado * r * 0.12, r)]), col)
			g.draw_polyline(PackedVector2Array([c + Vector2(0, -r * 0.7), c + Vector2(-r * 0.25, -r * 0.2),
				c + Vector2(r * 0.25, r * 0.2), c + Vector2(0, r)]), Color(0.08, 0.02, 0.03, col.a), 1.4)
		"escudo":
			var pts := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.85, -r * 0.55),
				c + Vector2(r * 0.7, r * 0.45), c + Vector2(0, r), c + Vector2(-r * 0.7, r * 0.45),
				c + Vector2(-r * 0.85, -r * 0.55)])
			g.draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[4], pts[5], pts[0]]), col, 2.0)
		_:
			g.draw_circle(c, r * 0.6, col)


# Anel discreto nos pes na cor do status de maior prioridade.
static func desenhar_anel(g, m, centro: Vector2) -> void:
	var todos := ativos(m)
	if todos.is_empty():
		return
	var col: Color = todos[0]["cor"]
	var raio := float(cfg().get("anel_raio", 24.0))
	g.draw_set_transform(centro + Vector2(0, 10), 0.0, Vector2(1.0, 0.42))
	g.draw_arc(Vector2.ZERO, raio, 0.0, TAU, 40, Color(col, 0.55), 2.0)
	g.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# Fio de duracao acima da vida e rotulos acima do nome. Sem retangulo de
# fundo, sem borda, sem faixa e sem selo circular: so icone, palavra e
# sombra. anchor e o centro da barra de vida; by e o topo dela.
static func desenhar(g, m, anchor: Vector2, bw: float, by: float, tem_titulo: bool) -> void:
	var v := visiveis(m)
	var rotulos: Array = v["chips"]
	if rotulos.is_empty():
		return
	var e := estilo()
	var principal: Dictionary = rotulos[0]
	var alt := float(e.get("barra_altura_px", 3.0))
	var yb := by - alt - float(e.get("barra_respiro_px", 3.0))
	var sombra := Color(0, 0, 0, float(e.get("sombra_alpha", 0.72)))
	var desloc := Vector2.ONE * float(e.get("sombra_deslocamento_px", 1.0))
	# So a parte restante do fio aparece, translucida, com sombra fina.
	var largura_restante := bw * float(principal["fracao"])
	if largura_restante > 0.5:
		g.draw_rect(Rect2(anchor.x - bw * 0.5 + desloc.x, yb + desloc.y, largura_restante, alt), sombra)
		g.draw_rect(Rect2(anchor.x - bw * 0.5, yb, largura_restante, alt),
			Color(principal["cor"], float(e.get("barra_alpha", 0.82))))
	var fonte := ThemeDB.fallback_font
	var tam := int(e.get("rotulo_fonte", 10))
	var icone_w := float(e.get("icone_largura_px", 13.0))
	var respiro := float(e.get("rotulo_respiro_px", 10.0))
	var larguras: Array = []
	var total_w := 0.0
	for s in rotulos:
		var w := icone_w + fonte.get_string_size(str(s["rotulo"]), HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		larguras.append(w)
		total_w += w + respiro
	if int(v["extras"]) > 0:
		total_w += fonte.get_string_size("+%d" % int(v["extras"]), HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x + respiro
	total_w -= respiro
	var x := anchor.x - total_w * 0.5
	var y := by - (50.0 if tem_titulo else 38.0)
	for i in range(rotulos.size()):
		var s: Dictionary = rotulos[i]
		var w := float(larguras[i])
		var flash := clampf(float(s["flash"]) / maxf(0.01, float(cfg().get("flash_s", 0.55))), 0.0, 1.0)
		var centro_icone := Vector2(x + icone_w * 0.5, y + tam * 0.42)
		desenhar_icone(g, str(s["icone"]), centro_icone + desloc, 4.5, sombra)
		desenhar_icone(g, str(s["icone"]), centro_icone, 4.5,
			Color(s["cor"], 0.88 + flash * 0.12))
		var cor_texto := Color.WHITE.lerp(Color(s["cor"]), 0.38 + flash * 0.30)
		var pos := Vector2(x + icone_w, y + tam)
		g.draw_string_outline(fonte, pos, str(s["rotulo"]),
			HORIZONTAL_ALIGNMENT_LEFT, -1, tam,
			int(e.get("sombra_contorno_px", 3)), sombra)
		g.draw_string(fonte, pos, str(s["rotulo"]),
			HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor_texto)
		x += w + respiro
	if int(v["extras"]) > 0:
		var pos_extra := Vector2(x, y + tam)
		g.draw_string_outline(fonte, pos_extra, "+%d" % int(v["extras"]),
			HORIZONTAL_ALIGNMENT_LEFT, -1, tam,
			int(e.get("sombra_contorno_px", 3)), sombra)
		g.draw_string(fonte, pos_extra, "+%d" % int(v["extras"]),
			HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(1, 1, 1, 0.88))
