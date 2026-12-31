extends RefCounted
## Catálogo compartilhado pelo combate, HUD, seletor e validação de rede.
## Para um novo tipo, registre o id aqui, configure os números em balance.json
## (pocao), implemente efeito/usar e adicione pocao_<id>.png e sua versão _pb.

const IDIOMA := preload("res://interface/idioma.gd")
const CATALOGO := {
	"cura": {"nome": "CURA", "cor": Color("#f54f4d"), "bot": true},
	"escudo": {"nome": "ESCUDO", "cor": Color("#52adff"), "bot": true},
	"agilidade": {"nome": "AGILIDADE", "cor": Color("#59ed8b")},
	"purificacao": {"nome": "PURIFICAÇÃO", "cor": Color("#cc86ff")},
	"inabalavel": {"nome": "INABALÁVEL", "cor": Color("#ff983a")},
	"midas": {"nome": "MIDAS", "cor": Color("#ffc21f")},
}

static func bot() -> String:
	# A IA atual usa poção com pouca vida. Só sorteie efeitos adequados a essa decisão.
	return CATALOGO.keys().filter(func(id): return CATALOGO[id].get("bot", false)).pick_random()


static func recarga(pc: Dictionary, tipo: String) -> float:
	return float(pc.get(tipo + "_recarga", pc.get("recarga", 40.0)))


static func efeito(pc: Dictionary, tipo: String) -> String:
	match tipo:
		"cura":
			return IDIOMA.t("%d%% da vida na hora" % roundi(float(pc.get("cura_pct", 0.20)) * 100))
		"escudo":
			return IDIOMA.t("%d%% da vida por %d s" % [roundi(float(pc.get("escudo_pct", 0.30)) * 100), roundi(pc.get("escudo_duracao", 3.0))])
		"agilidade":
			return IDIOMA.t("+%d%% mov. por %d s" % [roundi(float(pc.get("agilidade_pct", 0.35)) * 100), roundi(pc.get("agilidade_duracao", 3.0))])
		"purificacao":
			return IDIOMA.t("Remove controles")
		"inabalavel":
			return IDIOMA.t("Imune a controle por %d s" % roundi(pc.get("inabalavel_duracao", 4.0)))
		"midas":
			return IDIOMA.t("Petrificado em ouro por %s s" % str(float(pc.get("midas_duracao", 2.5))).replace(".", ","))
	return ""


static func usar(g, m) -> void:
	if m == null or m.hp <= 0.0 or float(m.cd.get("p", 0.0)) > 0.0:
		return
	var tipo: String = m.pocao_tipo
	var pc: Dictionary = g.pocao_cfg()
	var local: bool = not g.P.is_empty() and m == g.P[0]
	var narrar: bool = local and m.hp < m.maxhp * 0.4
	match tipo:
		"cura":
			if m.hp >= m.maxhp - 0.01:
				if local:
					g.sfx.play("block", -6.0)
				return
			g.curar(m, m.maxhp * float(pc.get("cura_pct", 0.20)), true)
			g.IMPACTO.som_cura(g)
		"escudo":
			g.escudar(m, m.maxhp * float(pc.get("escudo_pct", 0.30)))
			m.escudo_t = float(pc.get("escudo_duracao", 3.0))
		"agilidade":
			var duracao := float(pc.get("agilidade_duracao", 3.0))
			g.STATUS.registrar(m, tipo, duracao)
			m.agilidade_t = duracao
		"purificacao":
			if maxf(maxf(m.stun, m.root), maxf(m.frz, m.slow)) <= 0.0:
				if local:
					g.sfx.play("block", -6.0)
				return
			m.stun = 0.0
			m.frz = 0.0
			m.root = 0.0
			m.slow = 0.0
		"inabalavel":
			var duracao := float(pc.get("inabalavel_duracao", 4.0))
			g.STATUS.registrar(m, tipo, duracao)
			m.inabalavel_t = duracao
		"midas":
			# Estase dourada: congela no frame atual da animacao (visual le midas_t),
			# invulneravel e sem agir pelo mesmo tempo. Sem frasco, anel ou bolinha.
			var duracao := float(pc.get("midas_duracao", 2.5))
			g.STATUS.registrar(m, tipo, duracao)
			m.midas_t = duracao
			m.inv = maxf(m.inv, duracao)
			m.imm = maxf(m.imm, duracao)
			m.stun = maxf(m.stun, duracao)
			m.vx = 0.0
			m.vy = 0.0
		_:
			return
	m.cd["p"] = recarga(pc, tipo)
	if tipo != "midas":
		g.fx.ring(m.x, m.y + 12.0, 44.0, CATALOGO[tipo].cor, 0.7, 3.0)
	g.sfx.play("pocao_cura" if tipo == "cura" else "pocao_escudo", -6.0 + g.dist_db(m.x, m.y), 1.0)
	if narrar:
		g.narracao_anunciar("pocao")
