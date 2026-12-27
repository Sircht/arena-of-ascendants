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


# bloco numero_cura: quando a cura sobe na hora e quando soma os pulsos
static func cura(chave: String, reserva: float) -> float:
	return float(cfg().get("numero_cura", {}).get(chave, reserva))


static func cor(chave: String, reserva: String) -> Color:
	return Color.html(str(cfg().get(chave, reserva)))


static func texto(chave: String, reserva: String) -> String:
	var textos: Dictionary = cfg().get("textos", {})
	return str(textos.get(chave, reserva))


# Nivel de peso de um golpe, do mais leve ao mais forte: continuo (queimadura, zona), basico,
# final (fim de combo ou tiro carregado), skill e ult. So escolhe a sensacao, nunca muda o dano.
# skill_b = numeros do basico do heroi em data/balance.json.
static func nivel_golpe(src: String, valor: float, skill_b: Dictionary, continuo: bool) -> String:
	if continuo:
		return "continuo"
	if src == "r":
		return "ult"
	if src in ["q", "e", "s", "meteoro", "explosao"]:
		return "skill"
	var forte := float(skill_b.get("dano_final", skill_b.get("dano_carregado", 0.0)))
	return "final" if src == "b" and forte > 0.0 and valor >= forte * 0.95 else "basico"


static func peso(nivel: String) -> Dictionary:
	var padrao := {"pausa_s": 0.025, "tremor": 0.0, "empurrao": 2.5, "faiscas": 5, "tom": 0.92, "som_pesado": false}
	padrao.merge((cfg().get("peso_golpe", {}) as Dictionary).get(nivel, {}), true)
	return padrao


# Contador de combo na tela (main.gd draw_combo): so aparencia, a contagem fica em impacto.gd.
static func combo_tela() -> Dictionary:
	var padrao := {"minimo": 5, "x_direita": 950.0, "y": 430.0, "tamanho": 13, "barra_px": 60.0, "cor": "ffd27a", "opacidade": 0.85}
	padrao.merge(cfg().get("combo_tela", {}) as Dictionary, true)
	return padrao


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


# Estado da ult para o HUD, sem texto e sem barra: o icone mostra carga em
# porcentagem e segundos, e pronta vira brilho, anel dourado e som curto.
static func estado_ult(carga: float, recarga: float, recarga_total: float) -> Dictionary:
	var carga_k := clampf(carga / 100.0, 0.0, 1.0)
	if recarga > 0.0:
		return {"pronta": false, "carga": carga_k,
			"recarga_k": clampf(1.0 - recarga / maxf(0.1, recarga_total), 0.0, 1.0)}
	if carga >= 100.0:
		return {"pronta": true, "carga": 1.0, "recarga_k": 1.0}
	return {"pronta": false, "carga": carga_k, "recarga_k": 1.0}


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
		"abate":
			return texto("abate", "ABATE!")
		"caiu":
			return texto("caiu", "CAIU!")
	return ""
