extends RefCounted
# Testes do espectador pós-morte (main.gd assistindo/spect_target/trocar_espectador/visao_time).
# A fog é exatamente a de quem você assiste: moita, parede, alcance e projeção
# pelo time dele, sem visão limpa e sem vazar o que ele não vê. Em partida de
# time só assiste aliado, para não virar ghosting. Devolve problemas, vazio é ok.

const GUARDAR := ["P", "mode", "state", "obs_draw", "last_killer", "spect_idx", "los_mapa", "ffa_duplas"]


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Espectador: " + s)
	var salvo := {}
	for k in GUARDAR:
		var v = sim.get(k)
		salvo[k] = v.duplicate() if (v is Array or v is Dictionary) else v

	var c: Vector2 = sim.CENTER
	var tam := Vector2(3.0, 2.4) * 24.0
	sim.obs_draw = [{"r": Rect2(c - tam * 0.5, tam), "h": 30.0, "tipo": "moita", "solido": false}]
	sim.los_mapa = Callable()
	sim.ffa_duplas = false
	sim.state = "play"

	# eu e dois aliados time 0, inimigo A time 1, inimigo B time 2 na moita
	var eu = sim.make_fighter("war", c.x - 500.0, false)
	var ali = sim.make_fighter("arc", c.x - 300.0, true)
	var ali2 = sim.make_fighter("mag", c.x - 260.0, true)
	var ini_a = sim.make_fighter("war", c.x + 6.0 * 24.0, true)
	var ini_b = sim.make_fighter("ves", c.x, true)
	eu.team = 0
	ali.team = 0
	ali2.team = 0
	ini_a.team = 1
	ini_b.team = 2
	for m in [eu, ali, ali2, ini_a, ini_b]:
		m.y = c.y
		m.inv = 0.0
		m.reveal_t = 0.0
		m.invis_t = 0.0
	ini_b.x = c.x
	ini_b.y = c.y
	sim.P = [eu, ali, ali2, ini_a, ini_b]
	eu.hp = 0.0
	sim.last_killer = ini_a

	# 1) 3x3: começa no aliado e trocar só anda entre aliados vivos
	sim.mode = "3x3"
	sim.spect_idx = -1
	if not sim.assistindo():
		falha.call("morto no 3x3 não entrou em espectador")
	if sim.spect_target() != ali:
		falha.call("3x3 não começou assistindo o aliado vivo")
	if sim.visao_time() != 0:
		falha.call("assistindo aliado, visao_time não é o meu time")
	if sim.trocar_espectador(1) != ali2:
		falha.call("3x3 próximo não foi para o segundo aliado")
	if sim.trocar_espectador(1) != ali:
		falha.call("3x3 trocar vazou para inimigo ou não deu a volta")
	if sim.trocar_espectador(-1) != ali2:
		falha.call("3x3 anterior não voltou para o segundo aliado")
	sim.spect_idx = 3
	if sim.spect_target() != ali:
		falha.call("3x3 aceitou inimigo forçado como espectado")
	ali.hp = 0.0
	ali2.hp = 0.0
	sim.spect_idx = -1
	if sim.spect_target() != eu or not sim.spect_vivos().is_empty():
		falha.call("3x3 sem aliado vivo caiu para inimigo")
	if sim.trocar_espectador(1) != eu:
		falha.call("3x3 sem aliado vivo trocou para inimigo")
	ali.hp = ali.maxhp
	ali2.hp = ali2.maxhp

	# 2) duplas também só aliado, mesmo com quem derrubou vivo
	sim.mode = "ffa"
	sim.ffa_duplas = true
	sim.spect_idx = -1
	if sim.spect_target() != ali or sim.trocar_espectador(1) != ali2 or sim.trocar_espectador(1) != ali:
		falha.call("duplas deixou espectar inimigo")
	# 2b) duplas com aliado caido: continua sem cair para inimigo
	ali.hp = 0.0
	ali2.hp = 0.0
	sim.spect_idx = -1
	if sim.spect_target() != eu or not sim.spect_vivos().is_empty():
		falha.call("duplas sem aliado vivo caiu para inimigo")
	ali.hp = ali.maxhp
	ali2.hp = ali2.maxhp
	# 2c) sala personalizada solo/cores unicas: ffa_duplas ligado para placar
	# por equipe, mas sem aliado de verdade assiste os vivos como no solo
	ali.team = 1
	ali2.team = 2
	ini_a.team = 3
	ini_b.team = 4
	sim.spect_idx = -1
	if not sim.assistindo() or sim.spect_target() != ini_a:
		falha.call("sala solo sem aliado nao assistiu quem derrubou")
	if sim.visao_time() != 3:
		falha.call("sala solo assistindo nao pegou a fog do espectado")
	if sim.trocar_espectador(1) != ini_b or sim.visao_time() != 4:
		falha.call("sala solo trocar nao andou pelos vivos com a fog deles")
	ali.team = 0
	ali2.team = 0
	ini_a.team = 1
	ini_b.team = 2
	sim.ffa_duplas = false
	# 3) Caos solo: começa em quem derrubou e trocar anda pelos vivos,
	# com visao_time virando o time de cada espectado
	sim.spect_idx = -1
	if sim.spect_target() != ini_a:
		falha.call("Caos não começou assistindo quem derrubou")
	if sim.visao_time() != 1:
		falha.call("assistindo o inimigo A, visao_time não virou o time dele")
	if sim.trocar_espectador(1) != ini_b or sim.visao_time() != 2:
		falha.call("Caos próximo não foi para o inimigo B com a fog dele")
	if sim.trocar_espectador(1) != ali or sim.trocar_espectador(1) != ali2 or sim.trocar_espectador(1) != ini_a:
		falha.call("Caos trocar não deu a volta pelos vivos")
	if sim.trocar_espectador(-1) != ali2:
		falha.call("Caos anterior não voltou")
	ini_a.hp = 0.0
	sim.spect_idx = 2
	if sim.trocar_espectador(1) != ini_b:
		falha.call("trocar não pulou lutador caído")
	ini_a.hp = ini_a.maxhp

	# 4) fog do assistido: assistindo A, B na moita some. Assistindo B,
	# ele se vê e A aparece no alcance dele. Ponto longe não vaza projeção.
	sim.spect_idx = 3
	if sim.seen_by(sim.visao_time(), ini_b):
		falha.call("assistindo A, B na moita apareceu, fog vazou")
	sim.spect_idx = 4
	if not sim.seen_by(sim.visao_time(), ini_b):
		falha.call("assistindo B, ele não se vê na moita")
	if not sim.seen_by(sim.visao_time(), ini_a):
		falha.call("assistindo B, A a 6 m fora da moita não apareceu")
	sim.los_mapa = func(_time: int, _o) -> bool: return true
	ali.x = c.x - 900.0
	if sim.seen_by(sim.visao_time(), ali):
		falha.call("assistindo B, aliado fora do alcance de visão apareceu")
	if sim.ponto_visto_por(sim.visao_time(), ali.x, ali.y):
		falha.call("projeção inimiga fora da fog do espectado vazou")
	if not sim.ponto_visto_por(sim.visao_time(), ini_a.x, ini_a.y):
		falha.call("ponto visível do espectado sumiu")
	ali.x = c.x - 300.0
	sim.los_mapa = Callable()

	# 5) parede corta pelo time do assistido
	ali.x = c.x - 100.0
	sim.los_mapa = func(time: int, _o) -> bool: return time == 0
	sim.spect_idx = 3
	if sim.seen_by(sim.visao_time(), ali):
		falha.call("assistindo A, parede não escondeu quem o time dele não enxerga")
	sim.spect_idx = 1
	if not sim.seen_by(sim.visao_time(), ini_a):
		falha.call("assistindo aliado, inimigo visível sumiu atrás da parede errada")
	sim.los_mapa = Callable()

	# 6) 3D não limpa fog de espectador e usa visao_time nos olhos e corpos.
	# Explorado é guardado por time, sem herdar o do espectado anterior.
	var jogo_base := FileAccess.get_file_as_string("res://arena3d/jogo_base.gd")
	if jogo_base.contains("espectador pos-morte com visao clara") or jogo_base.contains("sem fog no Dojo e espectador claro"):
		falha.call("jogo_base ainda limpa a fog do espectador")
	if not jogo_base.contains("var time: int = sim.visao_time()"):
		falha.call("fog 3D não usa o time do espectado como olhos")
	if not jogo_base.contains("sim.seen_by(sim.visao_time(), sim.P[i])"):
		falha.call("corpos 3D não filtram pela visão do espectado")
	if not jogo_base.contains("_fog_por_time") or not jogo_base.contains("_fog_carregar(time)"):
		falha.call("explorado da fog não é guardado por time")
	if not jogo_base.contains('sim.get("adm_fantasma")'):
		falha.call("observador ADM separado perdeu a exceção sem fog")

	# 7) renasceu: câmera e fog voltam para você
	eu.hp = eu.maxhp
	if sim.assistindo() or sim.visao_quem() != eu or sim.visao_time() != 0:
		falha.call("vivo de novo, ponto de vista não voltou para você")
	if sim.spect_idx != -1:
		falha.call("vivo de novo, spect_idx não zerou")

	for k in GUARDAR:
		sim.set(k, salvo[k])
	print("   espectador: fog exata do assistido, só aliado em time e volta ao renascer, %d problema(s)" % problemas.size())
	return problemas
