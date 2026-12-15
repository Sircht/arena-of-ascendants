extends RefCounted
# RODA DE EMOTES (segurar T na partida)
#
# Como funciona: segurar T abre a roda no centro da tela com 6 emoções do herói,
# o mouse aponta a direção, soltar T confirma, Esc ou soltar no centro cancela.
# A roda NÃO trava movimento nem skills: é só desenho por cima (main.gd segue lendo
# WASD, mouse e Q/E/R/SHIFT normalmente enquanto ela está aberta).
# O emote escolhido vira balão acima da cabeça por data/emotes.json -> duracao_balao.
#
# Rede: convidado manda net.send_emote(id); o anfitrião valida em rede/validacao.gd
# (id conhecido + antispam) e grava no lutador; o snapshot leva emote/emote_t para
# todos, igual ao emote de texto da Coleção que já existia.
#
# Arte: hoje usa o mascote AOA (assets/emotes/mascote_aoa.png) com cor e símbolo da
# emoção. Arte por herói depois: assets/emotes/<classe>/<emocao>.png entra sozinha.

const UI := preload("res://interface/ui.gd")
const DADOS := "res://data/emotes.json"
# ordem da roda, começando no topo e girando no sentido horário; igual ao data/emotes.json
const IDS := ["feliz", "rindo", "chorando", "bravo", "chocado", "provocacao"]

static var aberta := false       # roda aberta agora (só neste PC)
static var _cfg := {}
static var _tex := {}            # caminho -> Texture2D (ou null se não existe)


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		var f := FileAccess.open(DADOS, FileAccess.READ)
		if f != null:
			var d = JSON.parse_string(f.get_as_text())
			if d is Dictionary:
				_cfg = d
	return _cfg


static func num(chave: String, padrao: float) -> float:
	return float(cfg().get("config", {}).get(chave, padrao))


static func emocao(id: String) -> Dictionary:
	for e in cfg().get("emocoes", []):
		if str(e.get("id", "")) == id:
			return e
	return {}


static func cor_de(id: String) -> Color:
	var c: Array = emocao(id).get("cor", [1.0, 0.85, 0.3])
	return Color(float(c[0]), float(c[1]), float(c[2])) if c.size() >= 3 else Color(1.0, 0.85, 0.3)


# direção do mouse a partir do centro -> emoção escolhida ("" = centro, cancela)
static func escolha_por_vetor(v: Vector2, centro_morto: float) -> String:
	if v.length() < centro_morto:
		return ""
	var passo := TAU / float(IDS.size())
	var i := int(round((v.angle() + PI * 0.5) / passo)) % IDS.size()
	return IDS[i]


static func angulo_do_slot(i: int) -> float:
	return -PI * 0.5 + float(i) * TAU / float(IDS.size())


# imagem do emote: arte do herói se existir, senão o mascote AOA
static func tem_arte_propria(cls: String, id: String) -> bool:
	var conf: Dictionary = cfg().get("config", {})
	var caminho := str(conf.get("caminho_heroi", "")).replace("{heroi}", cls).replace("{emocao}", id)
	return caminho != "" and ResourceLoader.exists(caminho)


static func textura(cls: String, id: String) -> Texture2D:
	var conf: Dictionary = cfg().get("config", {})
	var caminho := str(conf.get("caminho_heroi", "")).replace("{heroi}", cls).replace("{emocao}", id)
	if not _tex.has(caminho):
		_tex[caminho] = load(caminho) if caminho != "" and ResourceLoader.exists(caminho) else null
	if _tex[caminho] != null:
		return _tex[caminho]
	var base := str(conf.get("imagem_base", "res://assets/emotes/mascote_aoa.png"))
	if not _tex.has(base):
		_tex[base] = load(base) if ResourceLoader.exists(base) else null
	return _tex[base]


# ---------------------------------------------------------------- roda (segurar T)
static func abrir(g) -> void:
	if aberta or g.P.is_empty():
		return
	aberta = true
	g.sfx.play("ping_roda", -10.0, 1.2)


static func cancelar() -> void:
	aberta = false


# soltar T: confirma a direção do mouse ou cancela no centro. Devolve o id ou "".
static func soltar(g) -> String:
	if not aberta:
		return ""
	aberta = false
	var centro := Vector2(480.0, 300.0)
	return escolha_por_vetor(g.get_global_mouse_position() - centro, num("roda_centro_morto", 34.0))


static func desenhar_roda(g) -> void:
	if not aberta or g.P.is_empty():
		return
	var centro := Vector2(480.0, 300.0)
	var raio := num("roda_raio", 118.0)
	var slot_r := num("roda_slot_raio", 34.0)
	var esc := escolha_por_vetor(g.get_global_mouse_position() - centro, num("roda_centro_morto", 34.0))
	g.draw_circle(centro, raio + slot_r + 14.0, Color(0.02, 0.02, 0.05, 0.62))
	g.draw_arc(centro, raio + slot_r + 14.0, 0.0, TAU, 48, Color(0.94, 0.7, 0.29, 0.65), 2.0)
	g.draw_arc(centro, num("roda_centro_morto", 34.0), 0.0, TAU, 32, Color(1, 1, 1, 0.35), 1.0)
	var cls := str(g.P[0].cls)
	for i in range(IDS.size()):
		var id: String = IDS[i]
		var cor := cor_de(id)
		var on: bool = id == esc
		var pos := centro + Vector2.from_angle(angulo_do_slot(i)) * raio
		var r := slot_r * (1.18 if on else 1.0)
		g.draw_circle(pos, r, Color(cor.r * 0.35, cor.g * 0.35, cor.b * 0.35, 0.96) if on else Color(0.05, 0.05, 0.08, 0.92))
		g.draw_arc(pos, r, 0.0, TAU, 32, cor if on else Color(cor.r, cor.g, cor.b, 0.65), 3.0 if on else 2.0)
		var tex := textura(cls, id)
		if tex != null:
			var lado := r * 1.55
			g.draw_texture_rect(tex, Rect2(pos - Vector2(lado, lado) * 0.5, Vector2(lado, lado)), false, Color.WHITE if tem_arte_propria(cls, id) else cor.lerp(Color.WHITE, 0.45))
		# selo com o símbolo da emoção no canto do slot
		var selo := pos + Vector2(r * 0.72, r * 0.72)
		g.draw_circle(selo, 11.0, Color(0.04, 0.04, 0.07, 0.95))
		g.draw_arc(selo, 11.0, 0.0, TAU, 20, cor, 1.5)
		UI.text(g, str(emocao(id).get("simbolo", "")), Vector2(selo.x - 16.0, selo.y + 4.0), 9, cor, HORIZONTAL_ALIGNMENT_CENTER, 32.0, true)
	UI.text(g, str(emocao(esc).get("nome", "Solte no centro para cancelar")) if esc != "" else "Solte no centro para cancelar",
		Vector2(centro.x - 110.0, centro.y + 5.0), 14, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 220.0, true)


# ---------------------------------------------------------------- balão acima da cabeça
# chamado por interface/ui.gd -> name_tag quando o emote é uma das 6 emoções
static func desenhar_balao(g, f, anchor: Vector2, ny: float) -> void:
	var id := str(f.emote)
	var cor := cor_de(id)
	var dur := num("duracao_balao", 2.0)
	var idade := clampf(dur - float(f.emote_t), 0.0, dur)
	# pop elástico de entrada (ease-out-back) e sumiço suave no fim
	var t := clampf(idade / 0.35, 0.0, 1.0)
	var esc := 1.0 + 2.2 * pow(t - 1.0, 3.0) + 1.2 * pow(t - 1.0, 2.0)
	var a := clampf(float(f.emote_t) / 0.35, 0.0, 1.0)
	var lado := num("balao_tamanho", 54.0) * maxf(esc, 0.01)
	var c := Vector2(anchor.x, ny - 16.0 - lado * 0.5)
	g.draw_colored_polygon(PackedVector2Array([
		Vector2(anchor.x - 6.0, c.y + lado * 0.42), Vector2(anchor.x + 6.0, c.y + lado * 0.42),
		Vector2(anchor.x, ny - 8.0)]), Color(1, 1, 1, 0.94 * a))
	g.draw_circle(c, lado * 0.58, Color(1, 1, 1, 0.94 * a))
	g.draw_arc(c, lado * 0.58, 0.0, TAU, 36, Color(cor.r, cor.g, cor.b, a), 3.0)
	var tex := textura(str(f.cls), id)
	if tex != null:
		g.draw_texture_rect(tex, Rect2(c - Vector2(lado, lado) * 0.5, Vector2(lado, lado)), false,
			Color(1, 1, 1, a) if tem_arte_propria(str(f.cls), id) else Color(cor.lerp(Color.WHITE, 0.35), a))
	var selo := c + Vector2(lado * 0.42, lado * 0.42)
	g.draw_circle(selo, 10.0 * esc, Color(0.04, 0.04, 0.07, 0.95 * a))
	g.draw_arc(selo, 10.0 * esc, 0.0, TAU, 20, Color(cor.r, cor.g, cor.b, a), 1.5)
	UI.text(g, str(emocao(id).get("simbolo", "")), Vector2(selo.x - 16.0, selo.y + 3.5), 9,
		Color(cor.r, cor.g, cor.b, a), HORIZONTAL_ALIGNMENT_CENTER, 32.0, true)
