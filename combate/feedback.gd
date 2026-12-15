extends RefCounted
# Feedback de combate: contas puras e leitura dos numeros de
# data/feedback_combate.json. Regra de dano continua em combate/combate.gd,
# efeito visual continua em combate/impacto.gd e mundo/fx.gd.
# Escolha da armadilha: sensor local enquanto armada, mais revelacao de quem
# pisar. A Q marca o alvo e o time da Lyra enxerga o marcado pela marca.

const CAMINHO := "res://data/feedback_combate.json"
static var _cfg := {}


static func cfg() -> Dictionary:
	if _cfg.is_empty() and FileAccess.file_exists(CAMINHO):
		var d = JSON.parse_string(FileAccess.get_file_as_string(CAMINHO))
		_cfg = d if d is Dictionary else {}
	return _cfg


static func num(chave: String, reserva: float) -> float:
	return float(cfg().get(chave, reserva))


static func cor(chave: String, reserva: String) -> Color:
	return Color.html(str(cfg().get(chave, reserva)))


static func texto(chave: String, reserva: String) -> String:
	var textos: Dictionary = cfg().get("textos", {})
	return str(textos.get(chave, reserva))


# Mira instantanea, corpo atras: gira no maximo graus_s por segundo.
static func girar_corpo(atual: float, alvo: float, dt: float, graus_s: float) -> float:
	var dif := wrapf(alvo - atual, -PI, PI)
	var passo := deg_to_rad(maxf(1.0, graus_s)) * maxf(0.0, dt)
	return wrapf(atual + clampf(dif, -passo, passo), -PI, PI)


# Quadrante do deserto na Arena dos Aneis: sudoeste, x menor que o centro e
# y maior que o centro nas coordenadas da simulacao.
static func no_deserto(pos: Vector2, centro: Vector2) -> bool:
	return pos.x < centro.x and pos.y > centro.y


# Tracer reto com snap: cabeca na flecha, cauda alinhada na velocidade e um
# deslocamento lateral curto que some na cabeca. Sem curva mole.
static func pontos_tracer(pos: Vector2, vel: Vector2, comprimento: float, snap_px: float) -> Array:
	var dir := vel.normalized() if vel.length() > 0.01 else Vector2.RIGHT
	var lado := Vector2(-dir.y, dir.x)
	var meio := pos - dir * comprimento * 0.55 + lado * snap_px
	var cauda := pos - dir * comprimento
	return [cauda, meio, pos]


# Estado legivel da ult para o HUD: barra de carga, recarga e texto curto.
static func estado_ult(carga: float, recarga: float, recarga_total: float) -> Dictionary:
	var carga_k := clampf(carga / 100.0, 0.0, 1.0)
	if recarga > 0.0:
		return {"pronta": false, "carga": carga_k,
			"recarga_k": clampf(1.0 - recarga / maxf(0.1, recarga_total), 0.0, 1.0),
			"texto": "ULT %.0fs" % ceilf(recarga)}
	if carga >= 100.0:
		return {"pronta": true, "carga": 1.0, "recarga_k": 1.0,
			"texto": str(cfg().get("ult_pronta_texto", "ULT PRONTA"))}
	return {"pronta": false, "carga": carga_k, "recarga_k": 1.0,
		"texto": "ULT %d%%" % int(floorf(carga_k * 100.0))}


static func texto_impacto(tipo: String) -> String:
	match tipo:
		"dano_grande":
			return texto("dano_grande", "IMPACTO!")
		"stun":
			return texto("atordoado", "ATORDOADO!")
		"frz":
			return texto("congelado", "CONGELADO!")
		"root":
			return texto("preso", "PRESO!")
		"ult_lyra":
			return texto("ult_lyra", "CHUVA DE FLECHAS!")
		"abate":
			return texto("abate", "ABATE!")
		"caiu":
			return texto("caiu", "CAIU!")
	return ""
