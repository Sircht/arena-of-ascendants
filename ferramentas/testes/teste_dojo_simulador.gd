extends RefCounted
# Simulador do Dojo (nucleo/dojo.gd): trazer herói com vida e defesas reais, medidor de dano,
# faixa de buffs e dummies aliados e inimigos em raias, atirando reto.

const DOJO := preload("res://nucleo/dojo.gd")


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Simulador do Dojo: " + s)
	var antes := {}
	for campo in ["mode", "match_vs", "state", "P", "my_cls", "tr_god", "tr_nocd", "dojo_ult_cheia", "dojo_inimigo_modo",
			"dojo_sim_cls", "dojo_sim_skin", "buffs", "proj", "pick_open", "pause_open", "obstacles", "gtime"]:
		antes[campo] = sim.get(campo)
	sim.mode = "treino"
	sim.match_vs = "treino"
	sim.my_cls = "war"
	sim.dojo_sim_cls = ""
	sim.dojo_sim_skin = ""
	sim.dojo_ult_cheia = false
	sim.dojo_inimigo_modo = "parado"
	sim.start_training()
	_planta(sim, falha)
	_times(sim, falha)
	_raias(sim, falha)
	_firme(sim, falha)
	_trazer(sim, falha)
	_medidor(sim, falha)
	_carga(sim, falha)
	_recarga(sim, falha)
	_buffs(sim, falha)
	_responde(sim, falha)
	_avisos(sim, falha)
	_terminal(sim, falha)
	for campo in antes:
		sim.set(campo, antes[campo])
	return problemas


# planta organizada: terminal junto do altar, dummies frente a frente e buffs em linha
static func _planta(sim, falha: Callable) -> void:
	var S := DOJO.bloco(sim, "simulador")
	var altar := DOJO.ponto(sim, S, "plataforma_x", "plataforma_y")
	if DOJO.ponto(sim, S).distance_to(altar) > 110.0:
		falha.call("terminal longe do altar")
	var aliados := {}
	var inimigos := {}
	for m in sim.P:
		if m.dummy and not m.dojo_sim:
			(aliados if m.team == sim.P[0].team else inimigos)[m.dhome.y] = m.dhome.x
	if aliados.keys() != inimigos.keys():
		falha.call("dummies não estão frente a frente")
	for y in aliados:
		if not (aliados[y] < sim.CENTER.x and float(inimigos.get(y, 0.0)) > sim.CENTER.x):
			falha.call("dummy do lado errado na raia %s" % y)
	var y_buff := DOJO.ponto(sim, DOJO.bloco(sim, "carga_suprema")).y
	if DOJO.ponto(sim, DOJO.bloco(sim, "recarga")).y != y_buff or sim.buffs.size() != 3 or not sim.buffs.all(func(b): return b["y"] == y_buff):
		falha.call("buffs desalinhados")
	for r in sim.obstacles:
		if r.grow(14.0).has_point(Vector2(sim.P[0].x, sim.P[0].y)):
			falha.call("jogador nasce dentro de uma peça")


# os tiros atravessam a raia em linha reta, não machucam o dummy inimigo e machucam o jogador no caminho
# (o aliado leva dano de verdade: teste_dojo_aliados.gd)
static func _raias(sim, falha: Callable) -> void:
	var eu = sim.P[0]
	var palha: Array = sim.P.filter(func(m): return m.dummy and not m.dojo_sim)
	sim.dojo_inimigo_modo = "parado"
	sim.proj.clear()
	for i in range(int(3.0 / sim.DT)):
		sim.gtime += sim.DT
		DOJO.passo(sim)
	if not sim.proj.is_empty():
		falha.call("dummy parado atirou")
	sim.dojo_inimigo_modo = "atirando"
	var donos := {}
	for i in range(int(6.0 / sim.DT)):
		sim.gtime += sim.DT
		DOJO.passo(sim)
		for p in sim.proj:
			donos[p["o"]] = true
			if absf(p["vy"]) > 0.01 or absf(p["y"] - p["o"].dhome.y) > 0.01:
				falha.call("tiro de dummy saiu da raia")
				return
		sim.step_proj()
	if donos.size() != palha.size():
		falha.call("só %d de %d dummies atiraram" % [donos.size(), palha.size()])
	for m in palha:
		if m.dtotal != 0.0 or (m.team != eu.team and m.hp != m.maxhp):
			falha.call("tiro de um dummy sujou o medidor do outro ou tirou vida do inimigo")
	sim.proj.clear()
	sim.dojo_tiros.clear()
	sim.tr_god = false   # o Dojo nasce com vida infinita ligada
	var vida: float = eu.hp
	var de := Vector2(eu.x, eu.y)
	eu.x = sim.CENTER.x
	eu.y = palha[0].dhome.y
	for i in range(int(3.0 / sim.DT)):
		sim.gtime += sim.DT
		DOJO.passo(sim)
		sim.step_proj()
	if eu.hp >= vida:
		falha.call("tiro inimigo atravessou o jogador")
	eu.hp = eu.maxhp
	eu.x = de.x
	eu.y = de.y
	sim.proj.clear()
	sim.dojo_inimigo_modo = "parado"


static func _firme(sim, falha: Callable) -> void:
	var m = DOJO.boneco_simulado(sim)
	sim.dmg(m, 10.0, sim.P[0], {"src": "b", "kb": 900.0, "ka": 0.4, "snd": ""})
	m.x += 50.0
	m.y -= 30.0
	sim.training_step()
	if Vector2(m.x, m.y) != m.dhome or m.kx != 0.0 or m.ky != 0.0:
		falha.call("herói simulado saiu do altar com empurrão")


static func _recarga(sim, falha: Callable) -> void:
	var eu = sim.P[0]
	var c := DOJO.ponto(sim, DOJO.bloco(sim, "recarga"))
	eu.x = c.x
	eu.y = c.y
	eu.ult = 40.0
	eu.cd["q"] = 8.0
	eu.cd["s"] = 5.0
	eu.cd["r"] = 30.0
	sim.dojo_recarga_t = 0.0
	DOJO.passo(sim)
	if eu.cd["q"] != 0.0 or eu.cd["s"] != 0.0 or sim.dojo_recarga_t <= 0.0:
		falha.call("círculo de recarga não zerou as habilidades")
	if eu.cd["r"] != 0.0:
		falha.call("círculo de recarga do Dojo não zerou o tempo da ult")
	if eu.ult != 40.0:
		falha.call("círculo de recarga mexeu na carga da ult")


# com tudo cheio o círculo também responde, uma vez por pisada
static func _responde(sim, falha: Callable) -> void:
	var eu = sim.P[0]
	for nome in ["carga_suprema", "recarga"]:
		var timer: String = {"carga_suprema": "dojo_carga_t", "recarga": "dojo_recarga_t"}[nome]
		var c := DOJO.ponto(sim, DOJO.bloco(sim, nome))
		eu.ult = 100.0
		for k in eu.cd:
			eu.cd[k] = 0.0
		eu.chg.clear()
		sim.set(timer, 0.0)
		eu.x = sim.CENTER.x
		eu.y = sim.CENTER.y
		DOJO.passo(sim)
		eu.x = c.x
		eu.y = c.y
		DOJO.passo(sim)
		if sim.get(timer) <= 0.0:
			falha.call("%s não respondeu a quem pisou com tudo cheio" % nome)
		sim.set(timer, 0.0)
		DOJO.passo(sim)
		if sim.get(timer) > 0.0:
			falha.call("%s repetiu com o jogador parado em cima e tudo cheio" % nome)


# um aviso de buff por vez, e ícones ativos embaixo do herói mesmo com margem de tela (16:9)
static func _avisos(sim, falha: Callable) -> void:
	var eu = sim.P[0]
	var txt_antes: Array = sim.txt
	sim.txt = []
	for tipo in ["dano", "vel", "regen"]:
		sim.aplicar_buff(eu, tipo)
	if sim.txt.filter(func(t): return str(t.get("fonte", "")) == "buff").size() != 1:
		falha.call("avisos de buff empilhados")
	elif not str(sim.txt[-1]["s"]).contains("%"):
		falha.call("aviso de buff sem o valor do bônus")
	sim.txt = txt_antes
	eu.buff_dano_t = 0.0
	eu.buff_vel_t = 0.0
	eu.regen_t = 0.0
	var margem: Vector2 = sim.scr_off
	var r3d: bool = sim.render3d
	sim.scr_off = Vector2(53.0, 0.0)
	sim.render3d = true
	if preload("res://mundo/buffs_visual.gd")._centro(sim, Vector2(700, 500)) != Vector2(700, 500):
		falha.call("ícones de buff fora do pé do herói em tela 16:9")
	sim.scr_off = margem
	sim.render3d = r3d


static func _buffs(sim, falha: Callable) -> void:
	var eu = sim.P[0]
	for b in sim.buffs:
		var tipo: String = b["tipo"]
		eu.buff_dano_t = 0.0
		eu.buff_vel_t = 0.0
		eu.regen_t = 0.0
		eu.x = b["x"]
		eu.y = b["y"]
		sim.step_buffs()
		if {"dano": eu.buff_dano_t, "vel": eu.buff_vel_t, "regen": eu.regen_t}[tipo] <= 0.0 or b["ativo"]:
			falha.call("buff %s não foi pego" % tipo)
		eu.x = sim.CENTER.x
		eu.y = sim.CENTER.y
		for i in range(int(4.0 / sim.DT)):
			sim.step_buffs()
		if not b["ativo"] or b["tipo"] != tipo:
			falha.call("buff %s não voltou igual no mesmo lugar" % tipo)
	eu.buff_dano_t = 0.0
	eu.buff_vel_t = 0.0
	eu.regen_t = 0.0


static func _times(sim, falha: Callable) -> void:
	var eu = sim.P[0]
	var palha: Array = sim.P.filter(func(m): return m.dummy and not m.dojo_sim)
	var aliados: Array = palha.filter(func(m): return m.team == eu.team)
	if aliados.is_empty() or aliados.size() == palha.size():
		falha.call("faltou dummy aliado ou dummy inimigo")
	for a in aliados:
		if a in sim.enemies(eu):
			falha.call("dummy aliado conta como inimigo: o golpe do jogador acertaria nele")
	# bonecos atacando: o aliado fica quieto
	sim.dojo_inimigo_modo = "atacando"
	for a in aliados:
		a.x = eu.x + 40.0
		a.y = eu.y
		sim.dummy_ai(a)
		if a.fire:
			falha.call("dummy aliado atacou o jogador")
		a.x = a.dhome.x
		a.y = a.dhome.y
	sim.dojo_inimigo_modo = "parado"
	# empurrado, volta para casa
	var b = palha[0]
	b.x = b.dhome.x + 60.0
	b.dlast_t = -99.0
	sim.dummy_ai(b)
	if b.mx >= 0.0:
		falha.call("dummy empurrado não volta para o lugar dele")
	b.x = b.dhome.x


static func _trazer(sim, falha: Callable) -> void:
	for cls in sim.ORDER:
		DOJO.trazer(sim, cls)
		var m = DOJO.boneco_simulado(sim)
		if m == null or m.cls != cls or m.maxhp != float(sim.CLS[cls]["hp"]) or m.hp != m.maxhp:
			falha.call("%s não veio com a vida dele" % cls)
			continue
		if sim.P.filter(func(o): return o.dojo_sim).size() != 1:
			falha.call("ficou mais de um herói na plataforma")
		if not m in sim.enemies(sim.P[0]):
			falha.call("%s simulado não é inimigo do jogador" % cls)
		# o dano que entra passa pela defesa do herói escolhido
		var r: Dictionary = sim.dmg(m, 100.0, sim.P[0], {"src": "b", "tipo_dano": "fisico", "sem_escala": true, "snd": ""})
		var defesa := maxf(0.0, float(sim.BAL[cls]["defesa_fisica"]) - float(sim.BAL["war"].get("penetracao_fisica", 0.0)))   # Valeron fura um pouco
		var k := float(sim.gv("constante_defesa", 100.0))
		if absf(float(r["aplicado"]) - 100.0 * k / (k + defesa)) > 0.1:
			falha.call("%s tomou %.1f de 100: não usou a defesa dele" % [cls, r["aplicado"]])
	DOJO.trazer(sim, "atlas", "beta")
	if sim.SKINS_HEROI.na_luta(sim, DOJO.boneco_simulado(sim)) != "beta":
		falha.call("skin escolhida não vai para o herói simulado")


static func _medidor(sim, falha: Callable) -> void:
	DOJO.trazer(sim, "mag")
	var m = DOJO.boneco_simulado(sim)
	var o := {"src": "b", "tipo_dano": "verdadeiro", "sem_escala": true, "snd": ""}
	sim.gtime = 100.0
	sim.dmg(m, 100.0, sim.P[0], o)
	sim.gtime = 101.0
	sim.dmg(m, 300.0, sim.P[0], o)
	if m.dtotal != 400.0 or m.dbig != 300.0 or m.dgolpes != 2 or m.dqueda_t >= 0.0:
		falha.call("medidor errou a conta: total %s, maior %s, golpes %s" % [m.dtotal, m.dbig, m.dgolpes])
	sim.gtime = 102.5
	sim.dmg(m, m.maxhp, sim.P[0], o)
	if absf(m.dqueda_t - 2.5) > 0.01 or absf(m.dultima_queda_t - 2.5) > 0.01 or m.hp != m.maxhp or m.dgolpes != 3:
		falha.call("queda errada: %s s, vida %s, golpes %s" % [m.dqueda_t, m.hp, m.dgolpes])
	sim.gtime = 103.0
	sim.dmg(m, 50.0, sim.P[0], o)
	if m.dtotal != 50.0 or m.dgolpes != 1 or m.dqueda_t >= 0.0:
		falha.call("sequência nova não zerou o medidor depois da queda")
	if absf(m.dultima_queda_t - 2.5) > 0.01:
		falha.call("tempo da última queda sumiu ao começar sequência nova: %s" % m.dultima_queda_t)
	var linhas := DOJO.linhas_medidor(sim, m)
	if linhas.size() != 5 or not str(linhas[4][1]).begins_with("2,5"):
		falha.call("linha do tempo da última queda errada: %s" % str(linhas))
	sim.gtime = 120.0
	sim.training_step()
	if m.hp != m.maxhp:
		falha.call("herói simulado não curou depois da pausa")
	sim.dmg(m, 70.0, sim.P[0], o)
	if m.dtotal != 70.0:
		falha.call("sequência nova não zerou o medidor depois da pausa")


static func _carga(sim, falha: Callable) -> void:
	var eu = sim.P[0]
	var c := DOJO.ponto(sim, DOJO.bloco(sim, "carga_suprema"))
	eu.dash = 0.0
	eu.lock = 0.0
	sim.dojo_carga_t = 0.0
	eu.ult = 10.0
	eu.x = c.x + 200.0
	eu.y = c.y
	DOJO.passo(sim)
	if eu.ult != 10.0:
		falha.call("carga suprema encheu a ult de longe")
	eu.x = c.x
	eu.cd["r"] = 30.0
	DOJO.passo(sim)
	if not sim.ult_ready(eu) or sim.dojo_carga_t <= 0.0:
		falha.call("carga suprema não deixou a ult pronta na hora")
	eu.ult = 0.0
	DOJO.passo(sim)
	if eu.ult != 0.0:
		falha.call("carga suprema não respeitou a recarga")
	for i in range(int(3.0 / sim.DT)):
		DOJO.passo(sim)
	if eu.ult != 100.0:
		falha.call("carga suprema não voltou depois da recarga")


static func _terminal(sim, falha: Callable) -> void:
	var eu = sim.P[0]
	var t := DOJO.ponto(sim, DOJO.bloco(sim, "simulador"))
	eu.x = t.x
	eu.y = t.y + 34.0   # encostado na frente dele
	if not DOJO.perto_terminal(sim):
		falha.call("terminal não responde a quem está na frente dele")
	_tecla(sim, DOJO.TECLA)
	if not sim.pick_open or sim.pick_alvo != "simulador":
		falha.call("F no terminal não abriu a escolha do simulador")
	var meu: String = eu.cls
	sim.UIP.choose(sim, "brom")
	sim.UIP.confirm(sim)
	if sim.pick_open or DOJO.boneco_simulado(sim).cls != "brom" or sim.P[0].cls != meu:
		falha.call("a escolha do simulador não trouxe o herói ou trocou o do jogador")
	eu.x = sim.CENTER.x
	eu.y = sim.CENTER.y
	_tecla(sim, DOJO.TECLA)
	if sim.pick_open:
		falha.call("F longe do terminal abriu o simulador")
	sim.pick_open = false


static func _tecla(sim, codigo: int) -> void:
	var ev := InputEventKey.new()
	ev.keycode = codigo
	ev.pressed = true
	sim._input(ev)
