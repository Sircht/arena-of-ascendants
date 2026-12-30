extends RefCounted
# Status V1: um rótulo na placa, todos no HUD local. Dados em data/status_personagem.json.
# A cor da interface é independente da família usada nos efeitos 3D.

const IDIOMA := preload("res://interface/idioma.gd")
const CORES := preload("res://interface/cores_leitura.gd")
const CAMINHO := "res://data/status_personagem.json"
const ICONES_V1 := {
	"stun": preload("res://assets/ui/status_v1/stun.svg"),
	"frz": preload("res://assets/ui/status_v1/frz.svg"),
	"root": preload("res://assets/ui/status_v1/root.svg"),
	"slow": preload("res://assets/ui/status_v1/slow.svg"),
	"ferida": preload("res://assets/ui/status_v1/ferida.svg"),
	"fraqueza": preload("res://assets/ui/status_v1/fraqueza.svg"),
	"armor": preload("res://assets/ui/status_v1/armor.svg"),
	"contra": preload("res://assets/ui/status_v1/contra.svg"),
	"luz": preload("res://assets/ui/status_v1/luz.svg"),
	"aceleracao": preload("res://assets/ui/status_v1/aceleracao.svg"),
}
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
			"cor_ui": Color.html(str(s["cor_ui"])), "icone_ui": str(s["icone_ui"]),
			"hud_rotulo": str(s["hud_rotulo"]),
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
	if ICONES_V1.has(icone):
		g.draw_texture_rect(ICONES_V1[icone], Rect2(c - Vector2.ONE * r, Vector2.ONE * r * 2.0), false, col)
		return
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


# A lista visual do HUD preserva a prioridade e mostra também os efeitos secundários.
static func hud_itens(m) -> Array:
	var itens: Array = []
	for e in quadro(m):
		itens.append({"tipo": "status", "icone": e.icone_ui, "col": e.cor_ui,
			"frac": e.fracao, "numero": int(ceilf(float(e.restante))), "status": e})
	return itens


static func texto_placa(principal: Dictionary, nome: String) -> String:
	var rotulo := str(principal.rotulo)
	return nome if rotulo.is_empty() else IDIOMA.t(rotulo)


# Substitui apenas a linha do nome; a barra de vida e os VFX ficam independentes.
# Retorna false quando a placa normal deve ser desenhada.
static func desenhar(g, m, anchor: Vector2, bw: float, by: float, fonte: Font, nome: String, larg: float) -> bool:
	var rotulos := quadro(m)
	if rotulos.is_empty():
		return false
	var e := estilo()
	var principal: Dictionary = rotulos[0]
	var cor: Color = principal.cor_ui
	var tam := int(e.rotulo_fonte)
	var icone_w := float(e.icone_largura_px)
	var respiro := float(e.rotulo_respiro_px)
	var texto := texto_placa(principal, nome)
	var tw := minf(larg - icone_w - respiro, fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x)
	tw = maxf(1.0, tw)
	var grupo := icone_w + respiro + tw
	var esquerda := anchor.x - grupo * 0.5
	var gr := maxf(bw, grupo + 10.0)
	var ybase := by - 2.0
	var r := Rect2(anchor.x - gr * 0.5, ybase - float(e.gradiente_altura_px), gr, float(e.gradiente_altura_px))
	var meio := r.position.y + r.size.y * 0.7
	var transparente := Color(cor, 0.0)
	# Mantém o destaque de aplicação, sem recolorir o nome nem piscar em renovação.
	var flash := clampf(float(principal.flash) / maxf(0.01, float(cfg().get("flash_s", 0.55))), 0.0, 1.0)
	var alpha := float(e.gradiente_alpha) + flash * 0.06
	var suave := Color(cor, alpha * 0.4)
	var intenso := Color(cor, alpha)
	g.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), Vector2(r.end.x, meio), Vector2(r.position.x, meio)]), PackedColorArray([transparente, transparente, suave, suave]))
	g.draw_polygon(PackedVector2Array([Vector2(r.position.x, meio), Vector2(r.end.x, meio), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([suave, suave, intenso, intenso]))
	var sombra := Color(0.02, 0.04, 0.07, float(e.sombra_alpha))
	var centro := Vector2(esquerda + icone_w * 0.5, by - 17.0)
	desenhar_icone(g, principal.icone_ui, centro + Vector2.ONE * float(e.sombra_deslocamento_px), icone_w * 0.5, sombra)
	desenhar_icone(g, principal.icone_ui, centro, icone_w * 0.5, cor)
	var pos := Vector2(esquerda + icone_w + respiro, by - 12.0)
	g.draw_string_outline(fonte, pos, texto, HORIZONTAL_ALIGNMENT_LEFT, tw, tam, int(e.sombra_contorno_px), sombra)
	g.draw_string(fonte, pos, texto, HORIZONTAL_ALIGNMENT_LEFT, tw, tam, CORES.cor_nome())
	var alt := float(e.barra_altura_px)
	var yb := by - alt - float(e.barra_respiro_px)
	var bx := anchor.x - bw * 0.5
	g.draw_rect(Rect2(bx, yb, bw, alt), sombra)
	var restante := bw * float(principal.fracao)
	if restante > 0.0:
		g.draw_rect(Rect2(bx, yb, restante, alt), Color(cor, float(e.barra_alpha)))
	return true
