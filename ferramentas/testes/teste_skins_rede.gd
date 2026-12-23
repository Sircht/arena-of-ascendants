extends RefCounted
# Skins em rede: cada lutador aparece com a skin de quem joga com ele, nunca com a de quem está olhando.
# A prova com três cópias do jogo conectadas é ferramentas/teste_lan_skins.gd; aqui fica a guarda rápida.
# Devolve a lista de problemas (vazia = tudo certo).

const Skins := preload("res://nucleo/skins_heroi.gd")
const VAL := preload("res://rede/validacao.gd")
const SkillsAtlas := preload("res://herois/skills_atlas.gd")


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Skins em rede: " + s)
	_validacao(sim, falha)
	_na_partida(sim, falha)
	return problemas


static func _validacao(sim, falha: Callable) -> void:
	var limpo: Dictionary = VAL.limpar_skins({"atlas": "beta", "war": "alpha", "mag": "alpha", "x": 1})
	if limpo != {"atlas": "beta", "war": "alpha"}:
		falha.call("a validação devolveu %s" % str(limpo))
	for ruim in [null, 7, "alpha", ["alpha"], {"atlas": "inventada"}, {"war": "beta"}, {"atlas": 3}, {"atlas": {}}]:
		if not VAL.limpar_skins(ruim).is_empty():
			falha.call("aceitou %s" % str(ruim))
	var antes = sim.prof
	sim.prof = {"equip": {"skin": "skin_atlas_beta", "skin_war": "skin_valeron_alpha"}}
	if sim.net.visual_valido(sim.net.my_info())["skins"] != {"atlas": "beta", "war": "alpha"}:
		falha.call("as skins equipadas não vão para a sala")
	sim.prof = antes


static func _na_partida(sim, falha: Callable) -> void:
	var net = sim.net
	var guarda := {"P": sim.P, "prof": sim.prof, "roster": net.roster, "in_match": net.in_match, "rid": net.rid, "idx": net.my_idx, "ordem": net._host_order}
	var linha := func(peer: int, cls: String, time: int, skin: String) -> Dictionary:
		return {"peer": peer, "n": "J%d" % time, "title": "", "cls": cls, "team": time, "slot": 0, "dif": 1, "skin": skin}
	net.in_match = true
	net.roster = [linha.call(1, "atlas", 0, "beta"), linha.call(2, "atlas", 1, "alpha"), linha.call(3, "war", 2, "alpha"),
		linha.call(4, "atlas", 3, ""), linha.call(0, "atlas", 4, "")]
	var esperado := ["beta", "alpha", "alpha", "", ""]
	# quem olha tem o Atlas Beta equipado: isso não pode vestir ninguém
	sim.prof = {"equip": {"skin": "skin_atlas_beta"}}
	sim.P = net.build_fighters()
	_conferir(sim, sim.P, esperado, "anfitrião", falha)
	net.my_idx = 2
	net._make_fighters()
	_conferir(sim, net._host_order, esperado, "convidado", falha)
	if not "skin_eq" in net.fields():
		falha.call("skin_eq fora do estado enviado pela rede")
	var saiu = net._host_order[1]
	saiu.bot = true
	if Skins.na_luta(sim, saiu) != "alpha":
		falha.call("quem caiu e virou bot perdeu a skin no meio da partida")
	net.in_match = guarda["in_match"]
	net.roster = guarda["roster"]
	net.rid = guarda["rid"]
	net.my_idx = guarda["idx"]
	net._host_order = guarda["ordem"]
	sim.P = guarda["P"]
	sim.prof = guarda["prof"]


static func _conferir(sim, lutadores: Array, esperado: Array, onde: String, falha: Callable) -> void:
	for i in range(esperado.size()):
		var m = lutadores[i]
		if Skins.na_luta(sim, m) != esperado[i]:
			falha.call("no %s, o lutador %d (%s) veio com '%s' e devia ser '%s'" % [onde, i, m.cls, Skins.na_luta(sim, m), esperado[i]])
		if m.cls == "atlas" and SkillsAtlas.variante(sim, m) != esperado[i]:
			falha.call("no %s, os golpes do Atlas %d vieram com a cor errada" % [onde, i])
