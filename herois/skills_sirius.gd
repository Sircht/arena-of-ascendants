extends RefCounted
# SIRIUS, o Trovão Ancestral. Humano com cajado à distância, Raijin com garras de perto.
# Os números vêm de data/balance.json -> "sirius". Os do lobo ficam em "raijin", e g.sk() já devolve os da forma atual.
#
# Passiva Despertar da Tempestade: acertar herói inimigo na forma humana dá Energia Arcana. Muito tempo sem acertar, ela cai.
# C  Manifestação de Raijin: com energia suficiente vira o lobo, que gasta energia sem parar e volta a humano no zero.
# Humano  M1 Centelha Arcana, Q Lança do Trovão (segura e solta), E Julgamento Celestial, SHIFT Transposição Voltaica.
# Raijin  M1 Garras de Raijin, Q Rugido Trovejante (Q de novo detona), E Caçada Celestial, SHIFT Salto Fulminante,
#         R Ira de Raijin (feixe que gira devagar; R de novo encerra).
# Cada forma tem as recargas dela em Q, E e SHIFT: as da forma guardada continuam andando em "si_cd".
#
# Visual e som: data/efeitos_skill/sirius.json. Tiros, lança, lobos e feixe: arena3d/sirius_3d.gd.
# Estado que a rede, o HUD, o bot e o desenho leem (nucleo/lutador.gd), horas em g.gtime:
#   sirius_energia, sirius_forma (0 humano, 1 Raijin), sirius_feixe [começa a ferir, acaba] ou [], sirius_feixe_ang, sirius_feixe_comp
#   m.ch  tempo de carga da Lança do Trovão
# Em "meta", só no anfitrião: si_cd, si_usos, si_segura, si_solta, si_seco (tempo sem acertar), si_mao, si_salto, si_tique, si_foco.

const COL := Color(0.30, 0.62, 1.0)
const BOCA := 30.0           # do meio do lobo até a boca, em px
const ABRE_FEIXE := 57.6     # da boca até o feixe ter a largura inteira, em px
const CAJADO := 24.0         # do meio do Sirius até o cristal do cajado
const CAJADO_LADO := -6.0     # o cajado fica do lado contrário da mão livre; medido no cristal, nos clipes de tiro


static func meta(o, k: String, def = null):
	return o.get_meta(k) if o.has_meta(k) else def


static func _p(g) -> Dictionary:
	return g.BAL["sirius"]


static func lobo(m) -> bool:
	return m.sirius_forma == 1


static func na_ult(m) -> bool:
	return not m.sirius_feixe.is_empty()


static func carregando(m) -> bool:
	return m.sirius_forma == 0 and m.ch > 0.0


## Quanto da Lança já carregou, de 0 a 1.
static func carga(g, m) -> float:
	return clampf(m.ch / maxf(0.05, float(_p(g)["skills"]["q"].get("carga_max", 1.4))), 0.0, 1.0)


static func energia_max(g) -> float:
	return float(_p(g).get("energia_max", 100.0))


static func custo(g, m, k: String) -> float:
	return float(g.sk(m, k).get("custo", 0.0)) if lobo(m) else 0.0


## A energia deixa usar esta tecla agora? (HUD e bot perguntam aqui também)
static func pode(g, m, k: String) -> bool:
	if k == "r":
		return lobo(m) and (na_ult(m) or m.sirius_energia >= float(g.sk(m, "r").get("energia_minima", 30.0)))
	if k == "f":
		return lobo(m) or m.sirius_energia >= float(g.sk(m, "f").get("energia_minima", 40.0))
	return m.sirius_energia >= custo(g, m, k)


static func fator_andar(g, m) -> float:
	if lobo(m):
		return float(_p(g).get("velocidade_raijin", 185.0)) / maxf(1.0, float(_p(g).get("velocidade", 170.0)))
	# main.gd já tira 40% de quem carrega (m.ch); aqui volta para o número da Lança
	return float(g.sk(m, "q").get("velocidade_carregando", 0.25)) / 0.6 if m.ch > 0.0 else 1.0


## Mira da Lança: o indicador cresce com a carga.
static func mira_da_lanca(g, m, S: Dictionary) -> Dictionary:
	var out := S.duplicate()
	out["alcance"] = lerpf(float(S.get("alcance", 240.0)), float(S.get("alcance_carregado", 480.0)), carga(g, m))
	return out


## De onde sai a magia: o cristal do cajado ou a boca do lobo. Nunca das mãos.
static func origem(m, a: float) -> Vector2:
	var p := Vector2(m.x, m.y)
	if lobo(m):
		return p + Vector2.from_angle(a) * BOCA
	return p + Vector2.from_angle(a) * CAJADO + Vector2.from_angle(a + PI * 0.5) * CAJADO_LADO


static func _mira(g, m, de: Vector2, perto: float, longe: float) -> Vector2:
	var v := Vector2(m.ax, m.ay) - de
	var dir := v.normalized() if v.length() > 1.0 else Vector2.from_angle(m.f)
	if (Vector2(m.ax, m.ay) - Vector2(m.x, m.y)).length() < 34.0:
		dir = Vector2.from_angle(m.f)   # mouse em cima dele: sai para onde olha
	return de + dir * clampf(v.length(), perto, longe)


# ---------------------------------------------------------------- energia
static func _mudar(g, m, quanto: float) -> void:
	m.sirius_energia = clampf(m.sirius_energia + quanto, 0.0, energia_max(g))


static func _pagar(g, m, k: String) -> void:
	_mudar(g, m, -custo(g, m, k))


static func _novo_uso(g, m, k: String) -> int:
	var usos: Dictionary = meta(m, "si_usos", {})
	for id in usos.keys():
		if g.gtime - float(usos[id]["t"]) > 8.0:
			usos.erase(id)
	var id := int(meta(m, "si_id", 0)) + 1
	m.set_meta("si_id", id)
	var S: Dictionary = g.sk(m, k)
	usos[id] = {"t": g.gtime, "lobo": lobo(m), "ganho": float(S.get("energia", 0.0)), "alvos": {}, "k": k}
	m.set_meta("si_usos", usos)
	return id


## Este golpe pegou num herói: conta a energia, uma vez por alvo em cada uso. Devolve quantas vezes este uso já tinha pego nele.
static func _contar(g, m, id: int, t, golpe: Dictionary) -> int:
	if bool(golpe.get("esquiva", false)) or t.team == m.team:
		return 0
	m.set_meta("si_seco", 0.0)
	var uso: Dictionary = meta(m, "si_usos", {}).get(id, {})
	if uso.is_empty():
		return 0
	var alvos: Dictionary = uso["alvos"]
	var antes := int(alvos.get(t, 0))
	alvos[t] = antes + 1
	if antes > 0 or m.hp <= 0.0 or na_ult(m):
		return antes
	if bool(uso["lobo"]):
		if alvos.size() == 1 and lobo(m):
			_mudar(g, m, float(uso["ganho"]))   # devolve parte do custo, uma vez por ataque
	else:
		_mudar(g, m, float(uso["ganho"]) * (1.0 if alvos.size() == 1 else float(_p(g).get("energia_extra", 0.5))))
	return antes


# ---------------------------------------------------------------- formas
static func _trocar_recargas(m) -> void:
	var outra: Dictionary = meta(m, "si_cd", {})
	var guarda := {}
	for k in ["q", "e", "s"]:
		guarda[k] = m.cd[k]
		m.cd[k] = float(outra.get(k, 0.0))
	m.set_meta("si_cd", guarda)


static func _soltar_carga(m) -> void:
	m.ch = 0.0
	m.set_meta("si_segura", false)
	m.set_meta("si_solta", 0)


static func virar(g, m, sozinho := false) -> void:
	var F: Dictionary = g.sk(m, "f")
	_soltar_carga(m)
	m.sirius_feixe = []
	m.set_meta("si_salto", {})
	m.set_meta("si_preparo", {})
	_trocar_recargas(m)
	m.sirius_forma = 0 if lobo(m) else 1
	if not sozinho:
		m.cd["f"] = float(F.get("recarga", 2.0))
	m.aim = ""
	m.lock = float(F.get("entrada", 0.45) if lobo(m) else F.get("saida", 0.35))
	m.lmv = float(F.get("andar_trocando", 0.5))
	g.set_sp(m, ["vira" if lobo(m) else "volta"], m.lock)
	g.fx.skill("sirius/raijin" if lobo(m) else "sirius/volta", m)


static func zerar(m) -> void:
	m.sirius_energia = 0.0
	m.sirius_forma = 0
	m.sirius_feixe = []
	m.sirius_feixe_comp = 0.0
	_soltar_carga(m)
	m.set_meta("si_pata", false)
	for k in ["si_preparo", "si_usos", "si_cd", "si_salto", "si_foco"]:
		m.set_meta(k, {})
	m.set_meta("si_seco", 0.0)


static func caido(_g, m) -> void:
	if m.sirius_energia != 0.0 or m.sirius_forma != 0 or na_ult(m) or m.ch > 0.0:
		zerar(m)
		m.dash = 0.0
		m.inv = 0.0
		m.aim = ""


# ---------------------------------------------------------------- comandos
## Q humano: segurar carrega, soltar atira. main.gd queue_press avisa aqui (q aperta, qs solta, qc cancela).
static func tecla(m, k: String) -> void:
	if k == "q":
		if not lobo(m):
			m.set_meta("si_segura", true)
			m.set_meta("si_solta", 0)
	elif k == "qs":
		m.set_meta("si_segura", false)
		m.set_meta("si_solta", 1)
	elif k == "qc":
		_soltar_carga(m)


static func act(g, m) -> void:
	if na_ult(m) or not meta(m, "si_preparo", {}).is_empty():
		return
	if lobo(m):
		if m.pr and g.ult_ready(m) and pode(g, m, "r") and m.root <= 0.0:
			r_ira(g, m)
		elif m.pq and orbe(g, m) != null:
			_estourar(g, orbe(g, m))
			m.pq = false
		elif m.pq and m.cd["q"] <= 0.0 and pode(g, m, "q"):
			q_rugido(g, m)
		elif m.pe and m.cd["e"] <= 0.0 and pode(g, m, "e"):
			e_cacada(g, m)
		elif m.fire and m.cd["b"] <= 0.0 and pode(g, m, "b"):
			garras(g, m)
		return
	if m.ch > 0.0:
		return   # carregando a Lança: quem solta é o passo
	if m.pe and m.cd["e"] <= 0.0:
		e_julgamento(g, m)
	elif (m.pq or bool(meta(m, "si_segura", false))) and m.cd["q"] <= 0.0:
		m.ch = 0.001
		g.set_sp(m, ["q_carga"], 0.3)
		g.fx.skill("sirius/q_carga", m)
	elif m.fire and m.cd["b"] <= 0.0:
		centelha(g, m)


# ---- todo passo da simulação, mesmo atordoado
static func passo(g, m, dt: float) -> void:
	if m.hp <= 0.0:
		return
	var guarda: Dictionary = meta(m, "si_cd", {})
	for k in guarda:
		guarda[k] = maxf(0.0, float(guarda[k]) - dt * (1.0 + g.modv(m, "recarga") + g.modv(m, "recarga_dash" if k == "s" else "recarga_" + k)))
	var preso: bool = m.stun > 0.0 or m.frz > 0.0
	_passo_energia(g, m, dt)
	_passo_feixe(g, m, dt, preso)
	_passo_salto(g, m)
	_passo_preparo(g, m, preso)
	if m.pf and not preso and m.cd["f"] <= 0.0 and m.dash <= 0.0 and not na_ult(m) and pode(g, m, "f"):
		virar(g, m)
	if lobo(m) and m.sirius_energia <= 0.0 and m.dash <= 0.0 and meta(m, "si_salto", {}).is_empty() and meta(m, "si_preparo", {}).is_empty():
		virar(g, m, true)   # acabou a energia: a skill que gastou o resto já saiu
	if na_ult(m) or (lobo(m) and not pode(g, m, "s")):
		m.ps = false
	_passo_carga(g, m, dt, preso)


static func _passo_energia(g, m, dt: float) -> void:
	var P := _p(g)
	m.sirius_caindo = false
	if lobo(m):
		var gasto := float(P.get("gasto", 4.0))
		if na_ult(m) and g.gtime >= float(m.sirius_feixe[0]):
			gasto += float(g.sk(m, "r").get("gasto", 8.0))
		_mudar(g, m, -gasto * dt)
		return
	var seco := float(meta(m, "si_seco", 0.0)) + dt
	m.set_meta("si_seco", seco)
	if seco > float(P.get("espera_queda", 8.0)) and m.sirius_energia > 0.0:
		m.sirius_caindo = true
		_mudar(g, m, -float(P.get("queda", 3.0)) * dt)


# ---------------------------------------------------------------- tiros
static func _tiro(g, m, S: Dictionary, de: Vector2, a: float, src: String, id: int, extra := {}) -> void:
	var e := {"src": src, "sirius": str(extra.get("tipo", "centelha")), "si_id": id, "col": COL,
		"origem_x": de.x, "origem_y": de.y, "tam_carta": 1.0 + g.modv(m, "tamanho_projetil"),
		"kb": float(S.get("empurrao", 0.0)), "pierce": int(S.get("perfura", 0)) + int(g.modv(m, "perfura")), "hitsnd": ""}
	e.merge(extra, true)
	g.spawn_proj(m, a, float(S.get("velocidade", 500.0)) * (1.0 + g.modv(m, "velocidade_projetil")),
		float(extra.get("rng", S.get("alcance", 300.0))) * (1.0 + g.modv(m, "alcance")),
		float(S.get("raio", 6.0)) * float(e["tam_carta"]), float(extra.get("dano", S.get("dano", 0.0))), e)


static func curvar(g, p: Dictionary) -> void:
	var resta := float(p.get("si_arco", 0.0))
	if resta <= 0.0:
		return
	var v := Vector2(p["vx"], p["vy"])
	var anda: float = minf(resta, v.length() * g.DT)
	v = v.rotated(float(p["si_giro"]) * anda)
	p["vx"] = v.x
	p["vy"] = v.y
	p["si_arco"] = resta - anda


static func dano_do_tiro(_g, p: Dictionary, t, dm: float) -> float:
	if str(p["sirius"]) != "lobo":
		return dm
	var uso: Dictionary = meta(p["o"], "si_usos", {}).get(int(p["si_id"]), {})
	return dm if int(uso.get("alvos", {}).get(t, 0)) == 0 else float(p["si_extra"]) * dm / maxf(1.0, float(p["si_base"]))


static func acertou(g, p: Dictionary, t, golpe: Dictionary) -> void:
	var m = p["o"]
	_contar(g, m, int(p["si_id"]), t, golpe)
	if bool(golpe.get("esquiva", false)):
		return
	match str(p["sirius"]):
		"garra":
			g.fx.skill_acerto("sirius/garras", m, t)
		"lobo":
			g.fx.skill_acerto("sirius/cacada", m, t)
			g.lentidao(t, float(p["si_lento_s"]), m, float(p["si_lento"]))
		"lanca":
			g.fx.skill_acerto("sirius/q", m, t)
		_:
			g.fx.skill_acerto("sirius/centelha", m, t)


## Projétil sumiu (alvo, parede ou fim do alcance): o orbe estoura, os outros só apagam.
static func projetil_acabou(g, p: Dictionary) -> void:
	if str(p["sirius"]) == "orbe":
		_estourar(g, p)
	elif p["hit"].is_empty():
		g.fx.skill("sirius/apaga", p["o"], {"x": p["x"], "y": p["y"]})


# ---------------------------------------------------------------- humano
# ---- M1: Centelha Arcana
static func centelha(g, m) -> void:
	var S: Dictionary = g.sk(m, "b")
	var n := int(meta(m, "si_mao", 0))
	m.set_meta("si_mao", n + 1)
	m.cd["b"] = S.get("recarga", 0.65)
	m.lock = S.get("trava_movimento_s", 0.15)
	m.lmv = S.get("velocidade_atirando", 0.8)
	g.set_sp(m, ["centelha2" if n % 2 == 1 else "centelha1"], 0.45)
	var de := origem(m, m.f)
	_tiro(g, m, S, de, (_mira(g, m, de, 40.0, 9999.0) - de).angle(), "b", _novo_uso(g, m, "b"))
	g.fx.skill("sirius/centelha", m, {"x": de.x, "y": de.y, "angulo": m.f})


# ---- Q: Lança do Trovão
static func _passo_carga(g, m, dt: float, preso: bool) -> void:
	if lobo(m):
		return
	if m.ch <= 0.0:
		if int(meta(m, "si_solta", 0)) == 1 and not m.pq:
			m.set_meta("si_solta", 0)
		if preso:
			m.set_meta("si_segura", false)
		return
	if preso or m.dash > 0.0:
		_soltar_carga(m)   # interrompida: não atira, não gasta e não dá energia
		return
	var S: Dictionary = g.sk(m, "q")
	m.ch += dt
	if m.lock > 0.0:
		return
	if int(meta(m, "si_solta", 0)) == 1 or m.ch >= float(S.get("carga_max", 1.4)) + float(S.get("segura", 2.0)):
		_lanca(g, m)


static func _lanca(g, m) -> void:
	var S: Dictionary = g.sk(m, "q")
	var c := carga(g, m)
	_soltar_carga(m)
	m.cd["q"] = S.get("recarga", 5.0)
	m.last_cast = "q"
	m.f = m.mira_f
	m.lock = 0.22
	m.lmv = S.get("velocidade_carregando", 0.25)
	g.set_sp(m, ["q"], 0.55)
	var de := origem(m, m.f)
	_tiro(g, m, S, de, (_mira(g, m, de, 40.0, 9999.0) - de).angle(), "q", _novo_uso(g, m, "q"), {"tipo": "lanca", "pierce": 99, "si_carga": c,
		"dano": lerpf(float(S.get("dano", 105.0)), float(S.get("dano_carregado", 210.0)), c),
		"rng": lerpf(float(S.get("alcance", 240.0)), float(S.get("alcance_carregado", 480.0)), c)})
	if g.has_method("revelar_na_moita"):
		g.revelar_na_moita(m)
	g.fx.skill("sirius/q", m, {"x": de.x, "y": de.y, "angulo": m.f})


# ---- E: Julgamento Celestial
static func e_julgamento(g, m) -> void:
	var S: Dictionary = g.sk(m, "e")
	var c: Vector2 = g.cur(m, float(S.get("alcance", 408.0)) * (1.0 + g.modv(m, "alcance")))
	m.cd["e"] = S.get("recarga", 9.0)
	m.lock = S.get("trava_movimento_s", 0.5)   # conjurar quase o segura no lugar
	m.lmv = S.get("velocidade_atirando", 0.15)
	g.set_sp(m, ["e"], 0.7)
	g.fx.skill("sirius/e_sobe", m)
	g.add_area({"o": m, "src": "e", "k": "c", "x": c.x, "y": c.y, "r": S.get("raio", 72.0), "delay": S.get("atraso", 0.7), "col": COL,
		"dmg": S.get("dano", 155.0), "efx": "sirius/e", "cb": _caiu.bind(_novo_uso(g, m, "e"), S)})


static func _caiu(g, a: Dictionary, id: int, S: Dictionary) -> void:
	var m = a["o"]
	for t in g.enemies(m):
		if not g.in_shape(a, t.x, t.y, g.corpo(t)):
			continue
		var centro: bool = Vector2(t.x - a["x"], t.y - a["y"]).length() <= float(S.get("raio_centro", 28.8))
		var golpe: Dictionary = g.dmg(t, float(S.get("dano", 155.0) if centro else S.get("dano_borda", 105.0)), m, {"src": "e", "snd": "",
			"stun": float(S.get("atordoa", 0.8)) if centro else 0.0})
		_contar(g, m, id, t, golpe)
		if bool(golpe.get("esquiva", false)):
			continue
		if not centro:
			g.lentidao(t, float(S.get("lentidao", 1.5)), m, float(S.get("lentidao_forca", 0.35)))
		g.fx.skill_acerto("sirius/e", m, t)


# ---------------------------------------------------------------- SHIFT das duas formas
static func shift(g, m, a: float) -> void:
	m.set_meta("si_preparo", {})
	var S: Dictionary = g.sk(m, "s")
	var extra: float = float(m.cd["s"]) - float(g.CLS["sirius"]["s"])   # main.gd soma quando o dash corta outra ação
	m.cd["s"] = float(S.get("recarga", 12.0)) + maxf(0.0, extra)
	_soltar_carga(m)
	m.dash = float(S.get("duracao", 0.35))
	m.steer = false
	m.dvx = cos(a) * float(S.get("distancia", 120.0)) / m.dash
	m.dvy = sin(a) * float(S.get("distancia", 120.0)) / m.dash
	g.set_sp(m, ["salto" if lobo(m) else "esfera"], m.dash)
	if not lobo(m):
		m.inv = maxf(m.inv, m.dash)
		g.fx.skill("sirius/shift", m, {"angulo": a, "saida": m.dash})
		return
	_pagar(g, m, "s")
	m.set_meta("si_salto", {"id": _novo_uso(g, m, "s"), "feridos": [], "rastro": [], "ult": Vector2(m.x, m.y), "S": S})
	g.fx.skill("sirius/salto", m, {"angulo": a, "saida": m.dash})
	_rastro(g, m, Vector2(m.x, m.y))


static func _passo_salto(g, m) -> void:
	var s: Dictionary = meta(m, "si_salto", {})
	if s.is_empty():
		return
	var aqui := Vector2(m.x, m.y)
	var antes: Vector2 = s["ult"]
	for t in g.enemies(m):
		if t in s["feridos"] or g.distancia_segmento(t.x, t.y, antes.x, antes.y, aqui.x, aqui.y) > float(s["S"].get("raio", 18.0)) + g.corpo(t):
			continue
		s["feridos"].append(t)
		var golpe: Dictionary = g.dmg(t, float(s["S"].get("dano", 65.0)), m, {"src": "s", "snd": ""})
		_contar(g, m, int(s["id"]), t, golpe)
		g.fx.skill_acerto("sirius/salto", m, t)
	var passo_px := float(s["S"].get("raio_rastro", 26.0))
	while antes.distance_to(aqui) >= passo_px:
		antes = antes.move_toward(aqui, passo_px)
		_rastro(g, m, antes)
	s["ult"] = aqui if m.dash <= 0.0 else antes
	if m.dash <= 0.0:
		m.set_meta("si_salto", {})


# cada pedaço do rastro estoura meio segundo depois de ser deixado: a fileira explode em sequência
static func _rastro(g, m, p: Vector2) -> void:
	var s: Dictionary = meta(m, "si_salto", {})
	g.add_area({"o": m, "src": "s", "k": "c", "x": p.x, "y": p.y, "r": float(s["S"].get("raio_rastro", 26.0)), "delay": float(s["S"].get("atraso", 0.5)),
		"col": COL, "dmg": float(s["S"].get("dano_final", 75.0)), "efx": "sirius/rastro", "cb": _rastro_estoura.bind(int(s["id"]), s["rastro"])})


static func _rastro_estoura(g, a: Dictionary, id: int, feridos: Array) -> void:
	for t in g.enemies(a["o"]):
		if t in feridos or not g.in_shape(a, t.x, t.y, g.corpo(t)):
			continue
		feridos.append(t)
		_contar(g, a["o"], id, t, g.dmg(t, float(a["dmg"]), a["o"], {"src": "s", "snd": ""}))
		g.fx.skill_acerto("sirius/salto", a["o"], t)


# ---------------------------------------------------------------- Raijin
# O custo e a recarga começam no comando. A soltura só ocorre uma vez, no contato.
static func _preparar(g, m, k: String, clipe: String, duracao: float) -> void:
	var S: Dictionary = g.sk(m, k)
	var tempo := float(S["preparo_s"] if k == "b" else S["canalizacao"])
	_pagar(g, m, k)
	m.cd[k] = float(S["recarga"])
	m.lock = maxf(tempo, float(S.get("trava_movimento_s", 0.0)))
	m.lmv = float(S["velocidade_atirando"])
	g.set_sp(m, [clipe], duracao)
	m.seq_hit = tempo
	m.set_meta("si_preparo", {"fim": g.gtime + tempo, "k": k, "clipe": clipe, "angulo": m.f,
		"dist": Vector2(m.ax - m.x, m.ay - m.y).length()})


static func _passo_preparo(g, m, preso: bool) -> void:
	var a: Dictionary = meta(m, "si_preparo", {})
	if a.is_empty():
		return
	if preso or not lobo(m) or m.dash > 0.0 or m.hp <= 0.0 or na_ult(m):
		m.set_meta("si_preparo", {})
		if not m.seq.is_empty() and m.seq[0] == a.clipe:
			m.seq_left = 0.0
			m.lock = 0.0
		return
	if g.gtime + .00001 < float(a.fim):
		return
	m.set_meta("si_preparo", {})
	var k := str(a.k)
	var S: Dictionary = g.sk(m, k)
	var id := _novo_uso(g, m, k)
	var ang := float(a.angulo)
	var de := origem(m, ang)
	match k:
		"b":
			de = Vector2(m.x, m.y) + Vector2.from_angle(ang) * 20.0
			_tiro(g, m, S, de, ang, k, id, {"tipo": "garra", "si_direita": a.clipe == "garra_d"})
			g.fx.skill("sirius/garras", m, {"x": de.x, "y": de.y, "angulo": ang})
		"q":
			_tiro(g, m, S, de, ang, k, id, {"tipo": "orbe", "pierce": 0, "dano": 0.0, "si_S": S})
			g.fx.skill("sirius/rugido", m, {"x": de.x, "y": de.y, "angulo": ang})
		"e":
			var ate := de + Vector2.from_angle(ang) * clampf(float(a.dist) - BOCA, 96., float(S["alcance"]))
			_soltar_matilha(g, m, S, id, de, ate)


static func garras(g, m) -> void:
	var direita := not bool(meta(m, "si_pata", false))
	m.set_meta("si_pata", direita)
	_preparar(g, m, "b", "garra_d" if direita else "garra_e", .5)


# ---- Q: Rugido Trovejante
static func orbe(g, m):
	for p in g.proj:
		if p["o"] == m and str(p.get("sirius", "")) == "orbe" and not p["dead"] and not p.get("si_estourou", false):
			return p
	return null


static func q_rugido(g, m) -> void:
	_preparar(g, m, "q", "rugido", .55)


static func _estourar(g, p: Dictionary) -> void:
	if p.get("si_estourou", false):
		return
	p["si_estourou"] = true
	p["dead"] = true
	var m = p["o"]
	if m.hp <= 0.0:
		return
	var S: Dictionary = p["si_S"]
	_pulso(g, {"o": m, "x": p["x"], "y": p["y"], "k": "c", "r": float(S.get("raio_area", 72.0))}, int(p["si_id"]), float(S.get("dano", 190.0)), "sirius/estouro")
	g.fx.skill("sirius/estouro", m, {"x": p["x"], "y": p["y"], "raio": float(S.get("raio_area", 72.0))})
	g.add_area({"o": m, "src": "", "k": "c", "x": p["x"], "y": p["y"], "r": float(S.get("raio_area", 72.0)), "delay": float(S.get("intervalo", 0.25)),
		"col": COL, "dmg": 0.0, "efx": "sirius/descarga", "cb": _descarga.bind(int(p["si_id"]), float(S.get("dano_final", 40.0)))})


static func _descarga(g, a: Dictionary, id: int, dano: float) -> void:
	_pulso(g, a, id, dano, "sirius/descarga")


static func _pulso(g, a: Dictionary, id: int, dano: float, receita: String) -> void:
	for t in g.enemies(a["o"]):
		if g.in_shape(a, t.x, t.y, g.corpo(t)):
			_contar(g, a["o"], id, t, g.dmg(t, dano, a["o"], {"src": "q", "snd": ""}))
			g.fx.skill_acerto(receita, a["o"], t)


# ---- E: Caçada Celestial
static func e_cacada(g, m) -> void:
	_preparar(g, m, "e", "uivo", .6)


static func _soltar_matilha(g, m, S: Dictionary, id: int, de: Vector2, ate: Vector2) -> void:
	var lado := (ate - de).normalized().orthogonal()
	for n in [0, -1, 1]:
		var sai: Vector2 = de + lado * float(S.get("espacamento", 34.0)) * n
		if g.obstacle_at(sai.x, sai.y) != null:
			sai = de
		_tiro(g, m, S, sai, (ate - sai).angle(), "e", id, {"tipo": "lobo", "quantidade": 3, "si_base": float(S.get("dano", 105.0)), "si_extra": float(S.get("dano_extra", 50.0)),
			"si_lento": float(S.get("lentidao_forca", 0.35)), "si_lento_s": float(S.get("lentidao_s", 1.5))})
	g.fx.skill("sirius/cacada", m, {"x": de.x, "y": de.y, "angulo": m.f})


# ---- R: Ira de Raijin
static func r_ira(g, m) -> void:
	var S: Dictionary = g.sk(m, "r")
	g.spend_ult(m)
	var comeca: float = g.gtime + float(S.get("canalizacao", 0.8))
	m.sirius_feixe = [comeca, comeca + float(S.get("duracao", 4.0))]
	m.f = m.mira_f
	m.sirius_feixe_ang = m.f
	m.sirius_feixe_comp = _ate_onde(g, m, float(S.get("alcance", 624.0)))
	m.set_meta("si_tique", comeca)
	m.set_meta("si_foco", {})
	m.set_meta("si_fogo", false)
	m.lock = 0.1
	m.lmv = 0.0
	g.set_sp(m, ["ira"], float(S.get("canalizacao", 0.8)) + float(S.get("duracao", 4.0)))
	g.fx.skill("sirius/r_prepara", m, {"saida": S.get("canalizacao", 0.8)})


static func acabar_feixe(g, m) -> void:
	if not na_ult(m):
		return
	m.sirius_feixe = []
	m.sirius_feixe_comp = 0.0
	m.seq_left = 0.0
	m.lock = 0.15
	g.fx.skill("sirius/r_fim", m)


static func _ate_onde(g, m, alcance: float) -> float:
	var dir := Vector2.from_angle(m.sirius_feixe_ang)
	var de := origem(m, m.sirius_feixe_ang)
	var plano: int = g.plano_de(m)
	var d := 0.0
	while d < alcance:
		var p := de + dir * d
		if (m.duelo_com == null and g.obstacle_at(p.x, p.y) != null) or g.ellipse_u(p.x, p.y) > 1.0:
			return d
		for w in g.walls:
			if int(w.get("plano", -1)) == plano and Vector2(p.x - w["x"], p.y - w["y"]).length() < w["r"]:
				return d
		d += 6.0
	return alcance


static func _passo_feixe(g, m, dt: float, preso: bool) -> void:
	if not na_ult(m):
		return
	var S: Dictionary = g.sk(m, "r")
	var ligado: bool = g.gtime >= float(m.sirius_feixe[0])
	var tocou: bool = m.pr and g.gtime > float(m.sirius_feixe[0]) - float(S.get("canalizacao", 0.8)) + 0.25
	if preso or tocou or m.sirius_energia <= 0.0 or g.gtime >= float(m.sirius_feixe[1]):
		acabar_feixe(g, m)
		return
	m.lock = 0.1
	m.lmv = 0.0
	var quer: float = m.sirius_feixe_ang
	if Vector2(m.ax - m.x, m.ay - m.y).length() > 12.0:
		quer = atan2(m.ay - m.y, m.ax - m.x)
	var giro := deg_to_rad(float(S.get("giro_graus_s", 30.0))) * dt
	m.sirius_feixe_ang = wrapf(m.sirius_feixe_ang + clampf(angle_difference(m.sirius_feixe_ang, quer), -giro, giro), -PI, PI)
	m.f = m.sirius_feixe_ang
	m.sirius_feixe_comp = _ate_onde(g, m, float(S.get("alcance", 624.0)))
	if not ligado:
		return
	if not bool(meta(m, "si_fogo", false)):
		m.set_meta("si_fogo", true)
		g.fx.skill("sirius/r", m, {"saida": S.get("duracao", 4.0)})
	if g.gtime + 0.0001 < float(meta(m, "si_tique", 0.0)):
		return
	var cada := float(S.get("tick", 0.2))
	m.set_meta("si_tique", float(meta(m, "si_tique", g.gtime)) + cada)
	var de := origem(m, m.sirius_feixe_ang)
	var ate: Vector2 = de + Vector2.from_angle(m.sirius_feixe_ang) * m.sirius_feixe_comp
	var foco: Dictionary = meta(m, "si_foco", {})
	var agora := {}
	for t in g.enemies(m):
		# fino na boca, largura inteira a partir de ABRE_FEIXE (o desenho em sirius_luz.gdshader faz a mesma curva)
		var perto := clampf((Vector2(t.x, t.y) - de).dot(Vector2.from_angle(m.sirius_feixe_ang)) / ABRE_FEIXE, 0.0, 1.0)
		var abre := lerpf(0.16, 1.0, smoothstep(0.0, 1.0, perto))
		if g.distancia_segmento(t.x, t.y, de.x, de.y, ate.x, ate.y) > float(S.get("largura", 43.2)) * 0.5 * abre + g.corpo(t):
			continue
		var tempo := float(foco.get(t, 0.0))
		agora[t] = tempo + cada
		var mais: float = minf(float(S.get("bonus_max", 0.45)), float(S.get("bonus_segundo", 0.15)) * floorf(tempo + 0.001))
		g.dmg(t, float(S.get("dano", 32.0)) * (1.0 + mais), m, {"src": "r", "dot": true, "snd": ""})
		g.fx.skill_acerto("sirius/r", m, t)
	m.set_meta("si_foco", agora)   # quem saiu do feixe recomeça a conta
