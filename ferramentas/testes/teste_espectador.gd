extends RefCounted
# Testes do espectador pós-morte (main.gd assistindo/spect_target/trocar_espectador/visao_time).
# Morto no 3x3 ou no Caos, dá para trocar quem assiste e a fog é a do assistido:
# moita, alcance de visão e parede pelo time dele, sem vazar o que ele não vê.
# Devolve a lista de problemas (vazia = tudo certo).

const GUARDAR := ["P", "mode", "state", "obs_draw", "last_killer", "spect_idx", "los_mapa", "ffa_duplas"]


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Espectador: " + s)
	var salvo := {}
	for k in GUARDAR:
		var v = sim.get(k)
		salvo[k] = v.duplicate() if (v is Array or v is Dictionary) else v

	var c: Vector2 = sim.CENTER
	# uma moita no centro, igual ao teste de moita
	var tam := Vector2(3.0, 2.4) * 24.0
	sim.obs_draw = [{"r": Rect2(c - tam * 0.5, tam), "h": 30.0, "tipo": "moita", "solido": false}]
	sim.los_mapa = Callable()
	sim.ffa_duplas = false
	sim.state = "play"

	# eu (time 0, caído), aliado (time 0), inimigo A (time 1), inimigo B (time 2, na moita)
	var eu = sim.make_fighter("war", c.x - 500.0, false)
	var ali = sim.make_fighter("arc", c.x - 300.0, true)
	var ini_a = sim.make_fighter("war", c.x + 6.0 * 24.0, true)
	var ini_b = sim.make_fighter("ves", c.x, true)
	eu.team = 0
	ali.team = 0
	ini_a.team = 1
	ini_b.team = 2
	for m in [eu, ali, ini_a, ini_b]:
		m.y = c.y
		m.inv = 0.0
		m.reveal_t = 0.0
		m.invis_t = 0.0
	ini_b.x = c.x
	ini_b.y = c.y
	sim.P = [eu, ali, ini_a, ini_b]
	eu.hp = 0.0
	sim.last_killer = ini_a

	# 1) 3x3: começa assistindo o aliado vivo, fog do meu time
	sim.mode = "3x3"
	sim.spect_idx = -1
	if not sim.assistindo():
		falha.call("morto no 3x3 não entrou em espectador")
	if sim.spect_target() != ali:
		falha.call("3x3 não começou assistindo o aliado vivo")
	if sim.visao_time() != 0:
		falha.call("assistindo aliado, visao_time não é o meu time")

	# 2) trocar anda pela lista de vivos e dá a volta, pulando quem caiu
	if sim.trocar_espectador(1) != ini_a:
		falha.call("próximo não foi para o inimigo A")
	if sim.visao_time() != 1:
		falha.call("assistindo o inimigo A, visao_time não virou o time dele")
	if sim.trocar_espectador(1) != ini_b:
		falha.call("próximo não foi para o inimigo B")
	if sim.trocar_espectador(1) != ali:
		falha.call("trocar não deu a volta para o aliado")
	if sim.trocar_espectador(-1) != ini_b:
		falha.call("anterior não voltou para o inimigo B")
	ini_a.hp = 0.0
	sim.spect_idx = 1
	if sim.trocar_espectador(1) != ini_b:
		falha.call("trocar não pulou lutador caído")
	ini_a.hp = ini_a.maxhp

	# 3) fog do assistido: assistindo A (time 1), B escondido na moita some;
	# assistindo B (time 2), ele se vê e A aparece no alcance de visão dele
	sim.spect_idx = 2
	if sim.seen_by(sim.visao_time(), ini_b):
		falha.call("assistindo A, B na moita apareceu (fog vazou)")
	sim.spect_idx = 3
	if not sim.seen_by(sim.visao_time(), ini_b):
		falha.call("assistindo B, ele não se vê na moita")
	if not sim.seen_by(sim.visao_time(), ini_a):
		falha.call("assistindo B, A a 6 m fora da moita não apareceu")
	# alcance de visão: aliado longe demais some para o time do assistido
	# (los_mapa ligado igual à partida 3D, é ele que acende a fog de linha de visão)
	sim.los_mapa = func(_time: int, _o) -> bool: return true
	ali.x = c.x - 900.0
	if sim.seen_by(sim.visao_time(), ali):
		falha.call("assistindo B, aliado fora do alcance de visão apareceu")
	ali.x = c.x - 300.0
	sim.los_mapa = Callable()

	# 4) parede: linha de visão do mapa corta pelo time do assistido
	ali.x = c.x - 100.0   # dentro do alcance de visão de A: só a parede pode esconder
	sim.los_mapa = func(time: int, _o) -> bool: return time == 0
	sim.spect_idx = 2
	if sim.seen_by(sim.visao_time(), ali):
		falha.call("assistindo A, parede não escondeu quem o time dele não enxerga")
	sim.spect_idx = 1
	if not sim.seen_by(sim.visao_time(), ini_a):
		falha.call("assistindo aliado, inimigo visível sumiu atrás da parede errada")
	sim.los_mapa = Callable()

	# 5) Caos sem dupla: começa em quem te derrubou
	sim.mode = "ffa"
	sim.spect_idx = -1
	if sim.spect_target() != ini_a:
		falha.call("Caos não começou assistindo quem derrubou")

	# 6) renasceu ou round novo: câmera e fog voltam para você
	eu.hp = eu.maxhp
	if sim.assistindo() or sim.visao_quem() != eu or sim.visao_time() != 0:
		falha.call("vivo de novo, ponto de vista não voltou para você")
	if sim.spect_idx != -1:
		falha.call("vivo de novo, spect_idx não zerou")

	for k in GUARDAR:
		sim.set(k, salvo[k])
	print("   espectador: troca de alvo, fog do assistido e volta ao renascer, %d problema(s)" % problemas.size())
	return problemas
