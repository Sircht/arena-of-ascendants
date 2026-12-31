extends RefCounted
# DISPUTA DAS RUNAS (modo 5 x 5): regra pura, só a simulação local/anfitriã roda isto.
#
#   Cada time começa com 150 pontos e perde pontos até um deles zerar.
#   Abate ............ o time de quem caiu perde 6.
#   Runa capturada ... o outro time perde 1. Captura = clicar na runa de perto e canalizar por 4 s,
#                      sem andar, sem agir e sem apanhar. Interrompeu, precisa clicar de novo.
#   Fim do ciclo ..... a cada 120 s, quem tem menos runas perde 20, 30 ou 40 (vantagem de 1, 2 ou 3).
#                      Depois disso as três runas voltam a ser neutras.
#   Base ............. quem é do time se cura aos poucos e não morre lá dentro; o inimigo que entrar perde vida.
#   Quem cai renasce na base depois de um tempo. Não há cartas, rounds nem zona.
#
# Números: data/runas.json. Estado: g.runas (vai inteiro no snapshot da rede). Os pontos moram em
# g.pontos_time, iguais aos dos outros modos. Tela: interface/hud_runas.gd. 3D: arena3d/runas_3d.gd.

const MODO := "runas"
const ARQUIVO := "res://data/runas.json"
const PPM := 24.0            # pixels da simulação por metro
const NEUTRA := -1
const NOMES := ["RUNA DO CENTRO", "RUNA DO LESTE", "RUNA DO OESTE"]

static var _cfg := {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO))
		_cfg = d if d is Dictionary else {}
	return _cfg


static func n(chave: String, padrao: float) -> float:
	return float(cfg().get(chave, padrao))


static func bot(chave: String, padrao: float) -> float:
	return float((cfg().get("bots", {}) as Dictionary).get(chave, padrao))


static func base(chave: String, padrao: float) -> float:
	return float((cfg().get("base", {}) as Dictionary).get(chave, padrao))


# ------------------------------------------------------------------ partida
static func iniciar(g, pontos_m: Array, bases_m: Array = []) -> void:
	var lista: Array = []
	for p in pontos_m:
		lista.append({"x": g.CENTER.x + float(p[0]) * PPM, "y": g.CENTER.y + float(p[1]) * PPM, "dono": NEUTRA,
			"quem": null, "t": 0.0, "px": 0.0, "py": 0.0, "vida": 0.0, "cd": 0.0})
	g.runas = {"lista": lista, "ciclo": 1, "ciclo_t": n("ciclo_s", 120.0), "tempo": 0.0, "avisos": [], "avisos_n": 0,
		"espera": {}, "por": "", "bases": bases_m.map(func(p): return [g.CENTER.x + float(p[0]) * PPM, g.CENTER.y + float(p[1]) * PPM])}
	# luta de dez jogadores: vida extra igual para todos, para a briga durar e o ciclo das runas decidir
	for m in g.P:
		m.maxhp *= n("vida_mult", 1.0)
		m.hp = m.maxhp
		m.ult = n("ult_inicial", 0.0)
		m.cd["r"] = maxf(float(m.cd.get("r", 0.0)), n("ult_cooldown_inicial_s", 8.0))
		m.ghost_hp = m.maxhp
	var inicio := int(n("pontos_iniciais", 150))
	g.pontos_time = [inicio, inicio]
	g.meta_pontos_partida = 1 << 30   # aqui os pontos descem: nada de meta nem de match point


## Lugares das runas (metros), do mesmo arquivo que monta o mapa.
static func pontos_do_mapa(chave := "runas") -> Array:
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/mapas3d/ilhas_runas.json"))
	return d.get(chave, []) if d is Dictionary else []


static func passo(g, dt: float) -> void:
	if g.runas.is_empty() or g.state != "play":
		return
	g.runas["tempo"] = float(g.runas["tempo"]) + dt
	for m in g.P:
		if m.hp <= 0.0 and m.respawn <= 0.0:
			g.respawn(m)
			m.inv = n("protegido_ao_renascer_s", 3.0)
	for m in g.P:
		_na_base(g, m, dt)
	var espera: Dictionary = g.runas["espera"]
	for i in espera.keys():
		espera[i] = float(espera[i]) - dt
		if float(espera[i]) <= 0.0:
			espera.erase(i)
	for i in range(g.runas["lista"].size()):
		_canalizar(g, i, dt)
	for m in g.P:
		m.runa_pedida_t = maxf(0.0, m.runa_pedida_t - dt)
	g.runas["ciclo_t"] = float(g.runas["ciclo_t"]) - dt
	if float(g.runas["ciclo_t"]) <= 0.0:
		_fechar_ciclo(g)
	_conferir_fim(g)


## O time `time` perde `quantos` pontos, sem passar de zero.
static func perder(g, time: int, quantos: int) -> void:
	if g.pontos_encerrada or time < 0 or time > 1:
		return
	g.pontos_time[time] = maxi(0, int(g.pontos_time[time]) - quantos)


## Chamado pelo combate quando alguém cai (combate/combate.gd morte).
static func abate(g, caido, autor) -> void:
	caido.respawn = g.registrar_morte_renascer(caido)
	caido.na_base = false
	# cair na base inimiga também conta: sem isso, morrer para a base sairia de graça
	if autor == null and str(caido.hit_src) != "base":
		return
	var custo := int(n("perda_por_abate", 6))
	perder(g, caido.team, custo)
	avisar(g, "abate", 1 - caido.team, custo)


# ------------------------------------------------------------------ bases
## Time dono da base onde este ponto está; -1 = fora das duas.
static func base_em(g, x: float, y: float, folga_m := 0.0) -> int:
	var bases: Array = g.runas.get("bases", [])
	for i in range(bases.size()):
		if Vector2(x - float(bases[i][0]), y - float(bases[i][1])).length() <= (base("raio_m", 6.5) + folga_m) * PPM:
			return i
	return -1


static func _na_base(g, m, dt: float) -> void:
	var de := base_em(g, m.x, m.y) if m.hp > 0.0 else -1
	m.na_base = de == m.team
	if m.na_base:
		var antes: float = m.hp
		m.hp = minf(m.maxhp, m.hp + base("cura_hp_por_s", 200.0) * dt)
		g.IMPACTO.numero_cura(g, m, m.hp - antes)
		if m.hp > antes:
			g.visual_cura(m, m.hp - antes, dt)
		for efeito in ["stun", "root", "frz", "slow", "cold"]:
			m.set(efeito, 0.0)
	if de < 0 or m.na_base:
		m.base_tique = 0.0
		return
	m.base_tique += dt
	var tique := base("tique_s", 0.5)
	if m.base_tique >= tique:
		m.base_tique -= tique
		m.inv = 0.0   # nem a proteção do dash segura o dano da base
		g.dmg(m, m.maxhp * base("dano_por_s", 0.12) * tique, null, {"src": "base", "snd": "", "dot": true})


# ------------------------------------------------------------------ captura
## Clique na runa `i`: a canalização começa assim que ele estiver parado (o pedido vale por pedido_s).
## Jogador local, convidado (rede/net.gd c_runa) e bot passam todos por aqui.
static func pedir(g, m, i: int) -> void:
	if i < 0 or i >= g.runas.get("lista", []).size() or not pode_pedir(m, g.runas["lista"][i]):
		return
	m.runa_pedida = i
	m.runa_pedida_t = n("pedido_s", 0.35)


## Está perto o bastante de uma runa que ainda não é do time dele?
static func pode_pedir(m, r: Dictionary) -> bool:
	return m.hp > 0.0 and m.duelo_com == null and int(r["dono"]) != m.team and no_circulo(m, r)


## Está parado e livre para canalizar? Andar, atacar, usar skill, dash, bloqueio e controle interrompem.
static func pode_canalizar(m) -> bool:
	return m.hp > 0.0 and absf(m.mx) + absf(m.my) < 0.1 and not m.fire and m.lock <= 0.0 and m.dash <= 0.0 \
		and m.z <= 0.0 and m.ch <= 0.0 and not m.blk and m.stun <= 0.0 and m.frz <= 0.0 and m.seq_left <= 0.0


static func no_circulo(m, r: Dictionary) -> bool:
	return Vector2(m.x - float(r["x"]), m.y - float(r["y"])).length() <= n("raio_m", 3.2) * PPM


static func _canalizar(g, i: int, dt: float) -> void:
	var r: Dictionary = g.runas["lista"][i]
	var m = r["quem"]
	if m != null and not (m in g.P):
		m = null
	if m != null:
		var motivo := _interrompeu(m, r)
		if motivo != "":
			if motivo == "golpe":
				g.runas["espera"][g.P.find(m)] = n("espera_interrompido_s", 0.6)
				avisar(g, "interrompida", m.team, i)
			_soltar(r)
			return
		r["vida"] = m.hp
		r["cd"] = _recargas(m)
		r["t"] = float(r["t"]) + dt
		if float(r["t"]) >= n("capturar_s", 4.0):
			_capturar(g, i, m)
		return
	# livre: começa quem clicou nela; se dois clicaram juntos, o que está mais perto da pedra
	var melhor = null
	var perto := INF
	for o in g.P:
		if o.runa_pedida != i or o.runa_pedida_t <= 0.0 or not pode_pedir(o, r):
			continue
		if g.runas["espera"].has(g.P.find(o)) or not pode_canalizar(o):
			continue
		if o.dummy or (g.adm_fantasma and o == g.P[0]):
			continue
		var d := Vector2(o.x - float(r["x"]), o.y - float(r["y"])).length()
		if d < perto:
			perto = d
			melhor = o
	if melhor != null:
		melhor.runa_pedida_t = 0.0
		r.merge({"quem": melhor, "t": 0.0, "px": melhor.x, "py": melhor.y, "vida": melhor.hp, "cd": _recargas(melhor)}, true)


static func _soltar(r: Dictionary) -> void:
	r["quem"] = null
	r["t"] = 0.0


static func _recargas(m) -> float:
	var s := 0.0
	for k in ["q", "e", "r", "s", "p"]:
		s += float(m.cd.get(k, 0.0))
	return s


# "" = segue canalizando; "golpe" = um inimigo interrompeu; "saiu" = ele mesmo largou
static func _interrompeu(m, r: Dictionary) -> String:
	if m.hp < float(r["vida"]) - 0.5 or m.stun > 0.0 or m.frz > 0.0 or m.flash > 0.12:
		return "golpe"
	if m.duelo_com != null or not pode_canalizar(m) or not no_circulo(m, r) or _recargas(m) > float(r["cd"]) + 0.05:
		return "saiu"
	if Vector2(m.x - float(r["px"]), m.y - float(r["py"])).length() > n("deslize_m", 0.6) * PPM:
		return "golpe"   # foi empurrado ou puxado
	return ""


static func _capturar(g, i: int, m) -> void:
	var r: Dictionary = g.runas["lista"][i]
	r["dono"] = m.team
	_soltar(r)
	m.runas_capturadas += 1
	perder(g, 1 - m.team, int(n("perda_por_captura", 1)))
	avisar(g, "captura", m.team, i)


## Quantas runas cada time tem agora: [time 0, time 1].
static func contagem(g) -> Array:
	var c := [0, 0]
	for r in g.runas.get("lista", []):
		if int(r["dono"]) in [0, 1]:
			c[int(r["dono"])] += 1
	return c


## Quanto o time que está atrás perde se o ciclo fechar com esta vantagem.
static func perda_do_ciclo(vantagem: int) -> int:
	var tabela: Array = cfg().get("perda_no_ciclo", [20, 30, 40])
	return 0 if vantagem <= 0 else int(tabela[mini(vantagem, tabela.size()) - 1])


static func _fechar_ciclo(g) -> void:
	var c := contagem(g)
	var frente := 0 if c[0] > c[1] else 1
	var custo := perda_do_ciclo(absi(c[0] - c[1]))
	if custo > 0:
		perder(g, 1 - frente, custo)
	avisar(g, "ciclo", frente if custo > 0 else NEUTRA, custo)
	for r in g.runas["lista"]:
		r["dono"] = NEUTRA
		_soltar(r)
	g.runas["ciclo"] = int(g.runas["ciclo"]) + 1
	g.runas["ciclo_t"] = n("ciclo_s", 120.0)


static func _conferir_fim(g) -> void:
	if g.pontos_encerrada:
		return
	var a := int(g.pontos_time[0])
	var b := int(g.pontos_time[1])
	var tempo_acabou: bool = float(g.runas["tempo"]) >= n("limite_s", 900.0)
	if a > 0 and b > 0 and not tempo_acabou:
		return
	g.pontos_encerrada = true
	g.pontos_vencedor = -1 if a == b else (0 if a > b else 1)
	g.runas["por"] = "tempo" if a > 0 and b > 0 else "pontos"
	for r in g.runas["lista"]:
		_soltar(r)
	g.state = "over"
	g.msg_t = n("fim_na_tela_s", 5.0)
	avisar(g, "fim", g.pontos_vencedor, 0)


# ------------------------------------------------------------------ avisos
## Os avisos vão no estado, numerados: cada PC monta o texto do seu ponto de vista (interface/hud_runas.gd).
static func avisar(g, tipo: String, time: int, valor: int) -> void:
	g.runas["avisos_n"] = int(g.runas["avisos_n"]) + 1
	var fila: Array = g.runas["avisos"]
	fila.append([g.runas["avisos_n"], tipo, time, valor])
	while fila.size() > 6:
		fila.pop_front()


# ------------------------------------------------------------------ bots
## Para onde o bot deve ir pela disputa: {} = lute normalmente; senão {destino, parar}.
static func plano_bot(g, m, visivel: bool, dist_inimigo: float) -> Dictionary:
	if g.runas.is_empty():
		return {}
	var d_m := dist_inimigo / PPM if visivel else INF
	for r in g.runas["lista"]:
		if r["quem"] == m:
			# já está canalizando: só larga se o inimigo chegou perto
			return {} if d_m < bot("solta_captura_m", 7.5) else {"destino": Vector2(m.x, m.y), "parar": true}
	var pos := Vector2(m.x, m.y)
	var minha_base := Vector2(float(g.runas["bases"][m.team][0]), float(g.runas["bases"][m.team][1])) if g.runas["bases"].size() > 1 else pos
	# na beira da base inimiga: dá meia-volta, mesmo no meio de uma perseguição
	if base_em(g, m.x, m.y, 1.5) == 1 - m.team:
		return {"destino": minha_base, "parar": false}
	# quase sem vida e sem ninguém em cima: volta para se curar
	var vida: float = m.hp / maxf(1.0, m.maxhp)
	m.ai_cura = vida < base("bot_volta_vida", 0.3) or (m.ai_cura and vida < base("bot_sai_vida", 0.85))
	if m.ai_cura and (m.na_base or d_m >= bot("luta_perto_m", 9.0)):
		return {"destino": minha_base + Vector2.from_angle(TAU * m.slot / 5.0) * 3.5 * PPM, "parar": m.na_base}
	if d_m < bot("luta_perto_m", 9.0):
		return {}
	var melhor := -1
	var nota := INF
	var melhor_classe := 9
	for i in range(g.runas["lista"].size()):
		var r: Dictionary = g.runas["lista"][i]
		var p := Vector2(float(r["x"]), float(r["y"]))
		var v := pos.distance_to(p) / PPM
		var dono := int(r["dono"])
		var canal = r["quem"]
		var canal_inimigo: bool = canal != null and canal.team != m.team
		var inimigo_m := INF
		for o in g.P:
			if o.team >= 0 and o.team != m.team and o.hp > 0.0:
				inimigo_m = minf(inimigo_m, Vector2(o.x, o.y).distance_to(p) / PPM)
		# defesa só com ameaça real: inimigo perto da pedra ou já canalizando nela
		var ameaca: bool = dono == m.team and (canal_inimigo or inimigo_m <= bot("ameaca_m", 18.0))
		var segura: bool = dono == m.team and not ameaca
		# classe 0 (ameaçada/contestada/capturável) sempre vence a segura: sem camp na base
		var classe := 1 if segura else 0
		for o in g.P:
			if o != m and o.team == m.team and o.hp > 0.0 and o.ai_runa == i and o.bot:
				v += bot("aliado_na_mesma_m", 16.0)
		if m.ai_runa == i and not segura:
			v -= bot("teimosia_m", 6.0)  # não troca de ideia a cada passo
		if ameaca:
			v -= bot("defende_m", 14.0)
			if canal_inimigo:
				v -= bot("canal_inimigo_m", 20.0)  # captura em risco: interromper vale mais
		elif segura:
			v -= minha_base.distance_to(p) / PPM * bot("frente_segura", 1.25)  # sem disputa: segura a frente longe da base, não campa o ponto seguro
		elif canal_inimigo or inimigo_m <= bot("ameaca_m", 18.0):
			v -= bot("contestada_m", 10.0)  # inimigo nela/perto: rotaciona para a disputa
		if classe < melhor_classe or (classe == melhor_classe and v < nota):
			nota = v
			melhor_classe = classe
			melhor = i
	m.ai_runa = melhor
	var alvo: Dictionary = g.runas["lista"][melhor]
	var centro := Vector2(float(alvo["x"]), float(alvo["y"]))
	# cada um para num lado da pedra, para o time não se empurrar
	var raio := n("raio_m", 3.2) * PPM
	var minha: bool = int(alvo["dono"]) == m.team
	var ponto := centro + Vector2.from_angle(TAU * float(m.slot) / 5.0 + 0.6 * m.team) * (bot("guarda_m", 3.5) * PPM if minha else raio * 0.68)
	if minha:
		return {"destino": ponto, "parar": pos.distance_to(ponto) < 16.0}
	var chegou: bool = no_circulo(m, alvo) and pos.distance_to(ponto) < 14.0
	if chegou:
		pedir(g, m, melhor)
	return {"destino": ponto, "parar": chegou}
