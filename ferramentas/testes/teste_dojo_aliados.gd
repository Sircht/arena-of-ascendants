extends RefCounted
# Dummies aliados do Dojo (nucleo/dojo.gd): as skills de aliado do Mori, da Aurelia e do Aion pegam neles
# como pegam num aliado de verdade, e eles ficam feridos para a cura aparecer.

const DOJO := preload("res://nucleo/dojo.gd")
const SM := preload("res://herois/skills_mori.gd")
const SA := preload("res://herois/skills_aurelia.gd")
const SAION := preload("res://herois/skills_aion.gd")
const CAMPOS := ["mode", "match_vs", "state", "P", "my_cls", "tr_god", "tr_nocd", "dojo_ult_cheia", "dojo_inimigo_modo",
	"dojo_sim_cls", "dojo_sim_skin", "buffs", "proj", "areas", "pick_open", "pause_open", "obstacles", "gtime"]


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Dummies aliados: " + s)
	var antes := {}
	for campo in CAMPOS:
		antes[campo] = sim.get(campo)
	_vida(sim, falha)
	_mori(sim, falha)
	_aurelia(sim, falha)
	_aion(sim, falha)
	for campo in antes:
		sim.set(campo, antes[campo])
	return problemas


# abre o Dojo com o herói `cls` ao lado dos aliados. Devolve [eu, aliados, inimigos]
static func _abrir(sim, cls: String) -> Array:
	sim.mode = "treino"
	sim.match_vs = "treino"
	sim.my_cls = cls
	sim.dojo_sim_cls = ""
	sim.dojo_sim_skin = ""
	sim.dojo_ult_cheia = false
	sim.start_training()
	sim.dojo_inimigo_modo = "parado"
	sim.proj = []
	sim.areas = []
	var eu = sim.P[0]
	var palha: Array = sim.P.filter(func(m): return m.dummy and not m.dojo_sim)
	var aliados: Array = palha.filter(func(m): return m.team == eu.team)
	eu.x = aliados[1].x + 50.0
	eu.y = aliados[1].y
	eu.f = PI
	eu.ax = aliados[1].x
	eu.ay = aliados[1].y
	return [eu, aliados, palha.filter(func(m): return m.team != eu.team)]


static func _anda(sim, S, m, s: float) -> void:
	for i in roundi(s / sim.DT):
		sim.gtime += sim.DT
		S.passo(sim, m, sim.DT)
		sim.step_areas()
		DOJO.passo(sim)


static func _bate(sim, alvo, n: float, quem) -> float:
	var antes: float = alvo.hp
	sim.dmg(alvo, n, quem, {"src": "dojo", "tipo_dano": "verdadeiro", "sem_escala": true, "snd": ""})
	return antes - alvo.hp


static func _vida(sim, falha: Callable) -> void:
	var t := _abrir(sim, "war")
	var a = t[1][0]
	var repouso: float = DOJO.vida_repouso(sim, a)
	if a.hp != repouso or a.hp >= a.maxhp:
		falha.call("aliado não começa ferido")
	for grupo in [t[1], t[2]]:
		var vagas := {0: true}   # 0 é a do herói
		for m in grupo:
			if vagas.has(m.slot):
				falha.call("dois lutadores do mesmo time na vaga %d" % m.slot)
			vagas[m.slot] = true
	# a cura fica um tempo e depois a vida volta ao repouso, sem passar dele
	sim.curar(a, 200.0)
	_anda(sim, SM, t[0], 1.0)
	if a.hp != repouso + 200.0:
		falha.call("a cura sumiu antes da hora")
	_anda(sim, SM, t[0], 8.0)
	if a.hp != repouso:
		falha.call("a vida não voltou ao repouso: %s" % a.hp)
	sim.training_step()
	if a.hp != repouso:
		falha.call("o aliado se curou sozinho")
	# tiro do dummy inimigo machuca, sem medidor; o aliado não morre de vez
	if _bate(sim, a, 30.0, t[2][0]) != 30.0 or a.dtotal != 0.0:
		falha.call("tiro inimigo não tirou vida do aliado, ou sujou o medidor")
	_bate(sim, a, a.maxhp, t[2][0])
	if a.hp != repouso:
		falha.call("aliado que caiu não voltou")
	if _bate(sim, t[2][0], 30.0, a) != 0.0:
		falha.call("tiro do aliado tirou vida do dummy inimigo")


static func _mori(sim, falha: Callable) -> void:
	var t := _abrir(sim, "mori")
	var eu = t[0]
	var a = t[1][1]
	var antes: float = a.hp
	SM.e_elo(sim, eu)
	if SM.tem_lanterna(eu) or not SM.ligados(sim, eu).has(a):
		falha.call("o Elo não ligou no aliado")
	_anda(sim, SM, eu, 1.0)
	if a.hp <= antes:
		falha.call("o Elo não curou o aliado")
	if _bate(sim, a, 90.0, t[2][0]) >= 90.0:
		falha.call("o Elo não dividiu o dano do aliado")
	a.hp = 5.0
	_bate(sim, a, 400.0, t[2][0])
	if a.hp != 1.0 or SM.chama_pronta(sim, eu):
		falha.call("a Chama não salvou o aliado ligado")
	t = _abrir(sim, "mori")
	eu = t[0]
	a = t[1][1]
	SM.shift(sim, eu, 0.0)
	if a.escudo <= 0.0:
		falha.call("a Marcha não deu escudo ao aliado")
	antes = a.hp
	SM.q_jazigo(sim, eu)
	_anda(sim, SM, eu, 1.5)
	if a.hp <= antes:
		falha.call("o Jazigo não curou o aliado")
	eu.ult = 100.0
	SM.r_vigilia(sim, eu)
	_anda(sim, SM, eu, 1.0)
	a.escudo = 0.0
	_bate(sim, a, 5000.0, t[2][0])
	var piso: float = a.maxhp * float(sim.sk(eu, "r").get("piso_vida", 0.1))
	if absf(a.hp - piso) > 0.1:
		falha.call("a Vigília não segurou o aliado no piso: %s" % a.hp)
	a.hp = piso + 50.0
	_anda(sim, SM, eu, 5.0)
	if a.hp < piso + 100.0:
		falha.call("o fim da Vigília não curou o aliado")
	if SM.aliados(sim, eu).any(func(o): return o.team != eu.team):
		falha.call("dummy inimigo virou aliado do Mori")


static func _aurelia(sim, falha: Callable) -> void:
	var t := _abrir(sim, "aurelia")
	var eu = t[0]
	var a = t[1][1]
	var antes: float = a.hp
	SA._luz(sim, eu)
	if t[1].all(func(o): return o.hp <= antes):
		falha.call("a Luz da Aurora não curou o aliado")
	antes = a.hp
	SA.q_golpe_solar(sim, eu)
	_anda(sim, SA, eu, 0.8)
	if a.hp <= antes:
		falha.call("o Golpe Solar não curou o aliado")
	SA.e_egide(sim, eu)
	if a.escudo <= 0.0 or int(SA.tempo(eu, "au_eg_n")) != a.slot + 1:
		falha.call("a Égide não protegeu o aliado")
	var vida: float = a.hp
	if _bate(sim, a, 20.0, t[2][0]) != 0.0:
		falha.call("o escudo da Égide não segurou o tiro")
	_anda(sim, SA, eu, float(sim.sk(eu, "e").get("duracao", 3.0)) + 0.2)
	if a.hp <= vida:
		falha.call("a sobra da Égide não virou cura")
	# a ult cura o aliado enquanto drena um inimigo por perto
	t[2][0].x = eu.x + 60.0
	t[2][0].y = eu.y
	antes = a.hp
	eu.ult = 100.0
	SA.r_ascensao(sim, eu)
	_anda(sim, SA, eu, 2.0)
	if a.hp <= antes:
		falha.call("a Ascensão Seráfica não curou o aliado")


static func _aion(sim, falha: Callable) -> void:
	var t := _abrir(sim, "aion")
	var a = t[1][1]
	a.cd["q"] = 5.0
	sim.areas = [{"o": t[0], "aion_bolha": true, "k": "c", "x": a.x, "y": a.y, "r": 80.0, "t": 1.0, "delay": 0.0}]
	SAION.passo(sim, t[0], sim.DT)
	if a.cd["q"] >= 5.0:
		falha.call("a Bolha do Aion não acelerou a recarga do aliado")
	sim.areas = []
