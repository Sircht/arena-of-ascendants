extends RefCounted
## Barra de vida sobre o personagem: fina, reta, moldura clara, tiques
## escuros e, colada embaixo, uma segunda faixa. O jogo não tem
## mana, então ela mostra a passiva que enche (Areia do Aion, Ritmo Glacial do Boreas, Placas do Atlas).
## Tamanho, cores e passivas: data/nome_jogador.json, bloco barra_vida. Passiva nova que enche =
## uma linha em barra_vida.passivas. Herói que atira e recarrega (bloco municao) mostra ali um cartucho por tiro. Cor da vida: data/cores_leitura.json (azul aliado,
## vermelho inimigo). A barra do jogador local é amarela, cor em
## data/nome_jogador.json, barra_vida.cor_jogador, pedido de Christopher em 28/12/2026.

const CORES := preload("res://interface/cores_leitura.gd")


static func cfg(nome_cfg: Dictionary) -> Dictionary:
	return nome_cfg.get("barra_vida", {})


static func _cor(c: Dictionary, chave: String, reserva: String) -> Color:
	return Color.html(str(c.get(chave, reserva)))


## Passiva que enche deste herói: {atual, maximo, cor}. Vazio se ele não tem.
static func passiva(g, m, c: Dictionary) -> Dictionary:
	var p: Dictionary = c.get("passivas", {}).get(m.cls, {})
	if p.is_empty():
		return {}
	var maximo := maxi(1, int(g.sk(m, "b").get(str(p["maximo"]), 5.0)))
	return {"atual": clampi(int(m.get(str(p["campo"]))), 0, maximo), "maximo": maximo,
		"cor": Color.html(str(p.get("cor", "ffffff")))}


## Tiros carregados deste herói, contados pela regra dele em herois/ (função municao). Vazio se ele não recarrega.
static func municao(g, m, c: Dictionary) -> Dictionary:
	return g.SK[m.cls].municao(g, m) if c.get("municao", {}).has(m.cls) else {}


## Do topo da barra até o fim do que é desenhado embaixo dela. Quem ancora na cabeça usa isto
## para a barra inteira caber acima do personagem.
static func altura_total(m, c: Dictionary) -> float:
	var h := float(c.get("altura", 7.0)) + float(c.get("moldura_px", 1.0))
	if c.get("passivas", {}).has(m.cls):
		h += float(c.get("passiva_altura", 4.0)) + 1.0
	elif c.get("energia", {}).has(m.cls):
		h += float(c.get("passiva_altura", 4.0)) + 1.0
	elif c.get("municao", {}).has(m.cls):
		h += float(c["municao"][m.cls].get("altura", 6.0)) + 1.0
	return h + float(c.get("respiro_px", 6.0))


## `topo` = meio do topo da barra, em coordenadas de tela.
static func desenhar(g, m, is_player: bool, topo: Vector2, c: Dictionary) -> void:
	var larg := float(c.get("largura", 72.0))
	var alt := float(c.get("altura", 7.0))
	var pas := passiva(g, m, c)
	var mun := municao(g, m, c)
	var alt_p := float(c["municao"][m.cls].get("altura", 6.0)) if not mun.is_empty() else float(c.get("passiva_altura", 4.0))
	var vida := Rect2(topo.x - larg * 0.5, topo.y, larg, alt)
	var caixa := vida
	var ene: Dictionary = c.get("energia", {}).get(m.cls, {})
	if not pas.is_empty() or not mun.is_empty() or not ene.is_empty():
		caixa.size.y += 1.0 + alt_p
	# sombra, moldura clara e fundo
	var mold := float(c.get("moldura_px", 1.0))
	g.draw_rect(caixa.grow(mold + 1.0), _cor(c, "cor_sombra", "05070db0"))
	g.draw_rect(caixa.grow(mold), _cor(c, "cor_moldura", "c9b98f"))
	g.draw_rect(caixa, _cor(c, "cor_fundo", "1a1c22"))
	_vida(g, m, is_player, vida, c)
	if not pas.is_empty():
		_passiva(g, Rect2(vida.position.x, vida.end.y + 1.0, larg, alt_p), pas, c)
	if not ene.is_empty():
		_energia(g, m, Rect2(vida.position.x, vida.end.y + 1.0, larg, alt_p), ene, c)
	if not mun.is_empty():
		_municao(g, Rect2(vida.position.x, vida.end.y + 1.0, larg, alt_p), mun, c["municao"][m.cls], c)
	_marcadores(g, m, Vector2(vida.position.x, caixa.end.y + mold + 2.0), larg)


## Energia contínua, 0 a 100, com um traço no mínimo para trocar de forma (Sirius). A cor diz em que forma ele está.
static func _energia(g, m, r: Rect2, ene: Dictionary, c: Dictionary) -> void:
	var valor: float = m.sirius_energia
	var cor := _cor(ene, "cor_forma" if m.sirius_forma == 1 else "cor", "2f8cff")
	if m.sirius_forma == 1 and valor < float(ene.get("acabando", 20.0)):
		cor = cor.lerp(Color.WHITE, 0.4 + 0.4 * sin(g.gtime * 11.0))
	_faixa(g, _fatia(r, 0.0, clampf(valor / 100.0, 0.0, 1.0)), cor, c)
	var marca := float(g.sk(m, "f").get("energia_minima", 40.0)) / 100.0
	g.draw_rect(Rect2(r.position.x + r.size.x * marca - 0.5, r.position.y, 1.5, r.size.y), Color(1.0, 0.84, 0.42))


## Mesma barra dentro da interface fixa: `r` é a área da vida. Espelhada, a vida esvazia para o
## outro lado. Usada nos jogadores do topo da partida (interface/ui_board.gd).
static func desenhar_painel(g, m, is_player: bool, r: Rect2, c: Dictionary, espelhada := false) -> void:
	var mold := float(c.get("moldura_px", 1.0))
	g.draw_rect(r.grow(mold + 1.0), _cor(c, "cor_sombra", "05070db0"))
	var cor_mold := _cor(c, "cor_moldura", "c9b98f")
	g.draw_rect(r.grow(mold), cor_mold.darkened(0.45) if m.hp <= 0.0 else cor_mold)   # eliminado: apagada
	g.draw_rect(r, _cor(c, "cor_fundo", "1a1c22"))
	_vida(g, m, is_player, r, c, espelhada)


## Só a barra do jogador local muda de cor, amarela por padrão. Aliado azul e inimigo
## vermelho seguem em data/cores_leitura.json, anel e seta não mudam.
static func _cor_vida(g, m, is_player: bool, c: Dictionary) -> Color:
	if CORES.relacao(g, m, is_player) == "proprio":
		return _cor(c, "cor_jogador", "ffd21f")
	return CORES.cor(g, m, is_player)


static func _vida(g, m, is_player: bool, r: Rect2, c: Dictionary, espelhada := false) -> void:
	var total := maxf(1.0, m.maxhp)
	var pct := clampf(m.hp / total, 0.0, 1.0)
	var fantasma := clampf(m.ghost_hp / total, pct, 1.0)
	var escudo_pct := clampf(m.escudo / total, 0.0, 1.0)
	# pedaço que acabou de perder: claro, some devagar
	if fantasma > pct:
		g.draw_rect(_fatia(r, pct, fantasma, espelhada), _cor(c, "cor_perda", "fff4dc"))
	_faixa(g, _fatia(r, 0.0, pct, espelhada), _cor_vida(g, m, is_player, c), c)
	if escudo_pct > 0.0:
		# escudo segue depois da vida; com a vida cheia, cobre o fim da barra para nunca sumir
		var ini := minf(pct, 1.0 - escudo_pct)
		_faixa(g, _fatia(r, ini, ini + escudo_pct, espelhada), _cor(c, "cor_escudo", "bfe6ff"), c)
	_tiques(g, r, maxi(1, int(c.get("segmentos", 5))), c)


## Uma casa por acúmulo. Cheia por completo, a faixa inteira pulsa: a passiva está pronta.
static func _passiva(g, r: Rect2, pas: Dictionary, c: Dictionary) -> void:
	var cor: Color = pas["cor"]
	if pas["atual"] >= pas["maximo"]:
		cor = cor.lerp(Color.WHITE, 0.15 + 0.15 * sin(g.gtime * 8.0))
	if pas["atual"] > 0:
		_faixa(g, _fatia(r, 0.0, float(pas["atual"]) / pas["maximo"]), cor, c)
	_tiques(g, r, pas["maximo"], c)


## Um cartucho por tiro, deitado: base escura e corpo cheio quando está pronto. O vazio fica escuro e enche
## apagado durante a recarga, um depois do outro.
static func _municao(g, r: Rect2, mun: Dictionary, est: Dictionary, c: Dictionary) -> void:
	var cor := _cor(est, "cor", "f7c948")
	var base := _cor(est, "cor_base", "a8641c")
	var vazio := _cor(est, "cor_vazio", "3a3222")
	var vao := float(est.get("vao_px", 3.0))
	var maximo := int(mun["maximo"])
	var casa := (r.size.x - vao * (maximo - 1)) / maximo
	var vazios := maxi(1, maximo - int(mun["atual"]))
	for k in maximo:
		var q := Rect2(r.position.x + k * (casa + vao), r.position.y, casa, r.size.y)
		if k < int(mun["atual"]):
			_faixa(g, q, cor, c)
			g.draw_rect(Rect2(q.position, Vector2(casa * 0.2, q.size.y)), base)
			continue
		g.draw_rect(q, vazio)
		var cheio := clampf(float(mun["enchendo"]) * vazios - (k - int(mun["atual"])), 0.0, 1.0)
		g.draw_rect(_fatia(q, 0.0, cheio), cor.darkened(0.45))


static func _fatia(r: Rect2, de: float, ate: float, espelhada := false) -> Rect2:
	if espelhada:
		return Rect2(r.end.x - r.size.x * ate, r.position.y, r.size.x * (ate - de), r.size.y)
	return Rect2(r.position.x + r.size.x * de, r.position.y, r.size.x * (ate - de), r.size.y)


## Preenchimento com fio de luz em cima e sombra embaixo.
static func _faixa(g, r: Rect2, cor: Color, c: Dictionary) -> void:
	if r.size.x <= 0.0:
		return
	var brilho := float(c.get("brilho", 0.35))
	g.draw_rect(r, cor)
	g.draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.35)), cor.lightened(brilho))
	g.draw_rect(Rect2(r.position + Vector2(0, r.size.y * 0.75), Vector2(r.size.x, r.size.y * 0.25)), cor.darkened(brilho * 0.8))


static func _tiques(g, r: Rect2, partes: int, c: Dictionary) -> void:
	var cor := _cor(c, "cor_tique", "0b0d12cc")
	for k in range(1, partes):
		g.draw_rect(Rect2(r.position.x + r.size.x * k / partes - 0.5, r.position.y, 1.0, r.size.y), cor)


## Frio acumulado (à esquerda) e buffs do mapa (à direita), numa linha só embaixo da barra.
static func _marcadores(g, m, p: Vector2, larg: float) -> void:
	if m.cold > 0.0:
		for k in range(3):
			g.draw_rect(Rect2(p.x + k * 9.0, p.y, 7.0, 3.0), Color(0.5, 0.88, 1.0) if k < int(m.cold) else Color(0, 0, 0, 0.5))
	var x := p.x + larg - 7.0
	for b in [[m.buff_dano_t, Color(1, 0.55, 0.25)], [m.buff_vel_t, Color(0.4, 0.85, 1.0)], [m.regen_t, Color(0.4, 0.9, 0.5)]]:
		if float(b[0]) > 0.0:
			g.draw_rect(Rect2(x, p.y, 7.0, 3.0), b[1])
			x -= 9.0
