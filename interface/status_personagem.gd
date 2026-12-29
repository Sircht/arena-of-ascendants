extends RefCounted
# Status no personagem (data/status_personagem.json): icone e palavra com
# sombra acima do nome, sem caixa e sem fundo. Duracao e um fio fino
# translucido na cor da familia acima da vida. Nome sempre branco, relacao
# so na barra, anel e seta (interface/cores_leitura.gd).
# Controle duro ambar, lentidao ciano, buff verde.

const IDIOMA := preload("res://interface/idioma.gd")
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
	# Registrar antes de escrever o contador, para distinguir renovação de início.
	var anterior := float(m.get(definicao(id)["campo"]))
	if anterior <= 0.0 or duracao > anterior or not m.status_total.has(id):
		m.status_total[id] = duracao
	if anterior <= 0.0 or not m.status_flash.has(id):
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
		if s.id == "armor":
			if restante > float(m.get_meta("armor_anterior", 0.0)):
				m.set_meta("armor_total", restante)
			total = maxf(restante, float(m.get_meta("armor_total", restante)))
			if total < float(cfg().armor_min_s):
				continue
		# Enquanto os pulsos se sobrepõem, só a cauda depois do último pulso esvazia.
		var janela := total
		if s.id in ["ferida", "fraqueza"] and total < 1.0:
			janela = minf(total, 0.35)
		elif s.id == "slow":
			var anterior := float(m.get_meta("slow_anterior", 0.0))
			if anterior > 0.0 and restante > anterior and is_equal_approx(total, float(m.get_meta("slow_total", 0.0))):
				m.set_meta("slow_cauda", anterior)
			elif anterior <= 0.0 or restante > anterior:
				m.set_meta("slow_cauda", total)
			m.set_meta("slow_total", total)
			m.set_meta("slow_anterior", restante)
			janela = float(m.get_meta("slow_cauda", total))
		out.append({
			"id": str(s["id"]), "rotulo": str(s["rotulo"]), "icone": str(s["icone"]),
			"familia": str(s["familia"]), "cor": cor_familia(str(s["familia"])),
			"prioridade": int(s.get("prioridade", 0)), "cc": bool(s.get("cc", false)),
			"restante": restante, "fracao": clampf(restante / maxf(0.01, janela), 0.0, 1.0),
			"flash": float(m.status_flash.get(str(s["id"]), 0.0)),
		})
	if m.slow <= 0 and m.has_meta("slow_anterior"):
		m.remove_meta("slow_anterior")
	if m.armor > 0 or m.has_meta("armor_anterior"):
		m.set_meta("armor_anterior", m.armor)
	return out


static func visivel(g, m) -> bool:
	if m.hp <= 0.0:
		return false
	var eu = g.visao_quem()
	return eu == null or (m.no_plano(eu) and g.seen_by(eu.team, m))


static func visiveis(m) -> Dictionary:
	var todos := ativos(m)
	return {"chips": todos.slice(0, 1), "todos": todos}


static func quadro(m) -> Array:
	var agora := Engine.get_process_frames()
	if m.get_meta("status_quadro", -1) != agora:
		m.set_meta("status_lista", ativos(m))
		m.set_meta("status_quadro", agora)
	return m.get_meta("status_lista")


static func cc_principal(m) -> Dictionary:
	for s in quadro(m):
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


# Um único rótulo acima do nome e o tempo encostado na vida.
static func desenhar(g, m, anchor: Vector2, bw: float, by: float) -> void:
	var rotulos := quadro(m)
	if rotulos.is_empty():
		return
	var e := estilo()
	var principal: Dictionary = rotulos[0]
	var alt := float(e.get("barra_altura_px", 3.0))
	var yb := by - alt - float(e.get("barra_respiro_px", 3.0))
	var sombra := Color(0, 0, 0, float(e.get("sombra_alpha", 0.72)))
	var desloc := Vector2.ONE * float(e.get("sombra_deslocamento_px", 1.0))
	# So a parte restante do fio aparece, translucida, com sombra fina.
	var largura_restante := 0.0 if principal.rotulo == "" else bw * float(principal["fracao"])
	if largura_restante > 0.5:
		g.draw_rect(Rect2(anchor.x - bw * 0.5 + desloc.x, yb + desloc.y, largura_restante, alt), sombra)
		g.draw_rect(Rect2(anchor.x - bw * 0.5, yb, largura_restante, alt),
			Color(principal["cor"], float(e.get("barra_alpha", 0.82))))
	var fonte := ThemeDB.fallback_font
	var tam := int(e.get("rotulo_fonte", 10))
	var icone_w := float(e.get("icone_largura_px", 13.0))
	var respiro := float(e.get("rotulo_respiro_px", 10.0))
	var texto := IDIOMA.t(str(principal.rotulo))
	var largura := 0.0 if texto.is_empty() else fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x + respiro
	var centro := Vector2(anchor.x - largura * 0.5, by - 25.0 - tam * 0.5)
	var raio := icone_w * 0.46
	desenhar_icone(g, principal.icone, centro + desloc, raio, sombra)
	desenhar_icone(g, principal.icone, centro, raio, principal.cor)
	if texto.is_empty():
		return
	var pos := centro + Vector2(icone_w * 0.5 + respiro, tam * 0.36)
	var tom := Color.WHITE.lerp(principal.cor, 0.42 + float(principal.flash) * 0.4)
	g.draw_string_outline(fonte, pos, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, int(e.sombra_contorno_px), sombra)
	g.draw_string(fonte, pos, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, tom)
