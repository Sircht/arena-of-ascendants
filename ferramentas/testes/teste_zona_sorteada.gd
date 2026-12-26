extends RefCounted
# ZONA SORTEADA E OBJETIVOS DAS RUNAS: na Ascensão a zona termina num lugar sorteado por rodada, o círculo novo
# sempre cabe no anterior e o convidado vê o mesmo lugar do anfitrião. As missões e conquistas que pediam 3x3
# agora pedem a Disputa das Runas, e quem já tinha o título não perde.

const PPM := 24.0
const PRG := preload("res://nucleo/progress.gd")
const CONTAS := preload("res://nucleo/accounts.gd")


static func rodar(principal) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Zona sorteada: " + s)
	_zona(principal, falha)
	_objetivos(falha)
	print("   zona sorteada: círculo dentro do anterior, sem repetir lugar, igual na rede; objetivos das runas, %d problema(s)" % problemas.size())
	return problemas


static func _zona(principal, falha: Callable) -> void:
	var g = load("res://main.gd").new()
	g.headless = true
	principal.get_tree().root.add_child(g)
	g.set_process(false)
	var m = load("res://arena3d/mapa_modular.gd").new()
	g.render3d = true
	g.HALF3D = Vector2(m.larg, m.prof) * PPM * 0.5
	g.RAD = g.HALF3D
	g.obstacles = m.retangulos_obstaculo(PPM, g.CENTER)
	g.zona_finais = m.zona_finais
	g.mode = "ffa"
	if g.zona_finais.size() < 5:
		falha.call("o mapa deveria ter o centro e um lugar por bioma")
	# lugares dos biomas: chão livre no ponto final (no centro fica o pedestal do cristal, como sempre foi)
	for z: Dictionary in g.zona_finais.slice(1):
		var p: Vector2 = g.CENTER + Vector2(z["pos"][0], z["pos"][1]) * PPM
		for r: Rect2 in g.obstacles:
			if p.distance_to(p.clamp(r.position, r.end)) < 1.0 * PPM:
				falha.call("%s termina colado em obstáculo" % z["aviso"])
				break
	# sorteio: nunca repete a rodada anterior e passa por todos
	var vistos := {}
	var antes := -1
	for i in range(200):
		g.sortear_zona()
		if g.zona_destino == antes:
			falha.call("repetiu o lugar da rodada anterior")
			break
		antes = g.zona_destino
		vistos[antes] = true
	if vistos.size() != g.zona_finais.size():
		falha.call("algum lugar nunca sai no sorteio")
	# em cada lugar: começa no centro, cada círculo cabe no anterior e termina no ponto sorteado
	var zm = g.zone_manager
	for i in range(g.zona_finais.size()):
		g.definir_zona_destino(i)
		g.reiniciar_zona()
		if g.zona_centro_px().distance_to(g.CENTER) > 0.5:
			falha.call("a zona deveria abrir no centro do mapa")
		var c0: Vector2 = g.zona_centro_px()
		var r0: float = g.zona_raio_px()
		for t in range(1, 91):
			zm.avancar(1.0)
			g._sincronizar_zona_legado()
			var c1: Vector2 = g.zona_centro_px()
			var r1: float = g.zona_raio_px()
			if c0.distance_to(c1) + r1 > r0 + 0.5:
				falha.call("lugar %d, %d s: círculo novo sai do anterior" % [i, t])
				break
			if c1.distance_to(zm.centro_em(float(t))) > 0.5:
				falha.call("centro previsto diferente do real em %d s" % t)
				break
			c0 = c1
			r0 = r1
		if c0.distance_to(zm.final_px()) > 0.5:
			falha.call("lugar %d: não terminou no ponto marcado no minimapa" % i)
		# ponto seguro do bot fica dentro do círculo de daqui a pouco
		g.receber_zona(50.0, zm.fracao_em(50.0), i)
		var seguro: Vector2 = g.zona_ponto_seguro(g.CENTER + Vector2(-900, 700))
		if seguro.distance_to(zm.centro_futuro()) > zm.raio_em(50.0 + zm.antecipacao_efetiva()):
			falha.call("lugar %d: bot mira fora da zona" % i)
	# rede: o número do lugar vai no estado e o convidado chega ao mesmo centro
	g.definir_zona_destino(3)
	var pacote: Dictionary = g.net.snapshot()
	if int(pacote["g"][19]) != 3:
		falha.call("o lugar sorteado não foi no estado da rede")
	g.receber_zona(60.0, zm.fracao_em(60.0), 2)
	if g.zona_destino != 2 or g.zona_centro_px().distance_to(zm.centro_em(60.0)) > 0.5:
		falha.call("convidado viu a zona em outro lugar")
	g.receber_zona(60.0, 0.4, 99)
	if g.zona_destino != -1:
		falha.call("lugar inexistente deveria virar o centro")
	# todo aviso tem tradução
	var en: String = FileAccess.get_file_as_string("res://data/idioma_en.json")
	for i in range(g.zona_finais.size()):
		g.definir_zona_destino(i)
		if not en.contains("\"%s\"" % g.zona_aviso_texto()):
			falha.call("aviso sem tradução: " + g.zona_aviso_texto())
	# outros modos continuam fechando no centro
	g.mode = "3x3"
	g.sortear_zona()
	if g.zona_destino != -1:
		falha.call("só a Ascensão sorteia")
	m.free()
	g.free()


static func _objetivos(falha: Callable) -> void:
	for arq in ["res://data/missoes.json", "res://data/conquistas.json"]:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(arq))
		for it: Dictionary in d.get("missoes", d.get("conquistas", [])):
			if str(it.get("desc", "")).contains("3x3") or str(it.get("modo", "")) == "3x3" or str(it.get("stat", "")).begins_with("3x3"):
				falha.call("%s ainda pede 3x3: %s" % [arq, it["id"]])
	var missao: Array = PRG.missions_data()["missoes"].filter(func(x): return x["id"] == "runas_3")
	if missao.is_empty() or PRG.mission_gain(missao[0], {"mode": "runas", "st": {"runas": 2}}) != 2 or PRG.mission_gain(missao[0], {"mode": "ffa", "st": {}}) != 0:
		falha.call("a missão de capturar runas não conta as runas da partida")
	# quem já tinha o título fica com ele; quem não tinha só ganha jogando o modo novo
	var velho := {"stats": {"abates_triplos": 4, "3x3_sem_morrer": 1}}
	CONTAS._herdar_conquistas(velho)
	var novo := {"stats": {}}
	CONTAS._herdar_conquistas(novo)
	novo["stats"]["abates_triplos"] = 9
	CONTAS._herdar_conquistas(novo)
	for id in ["triplo", "3x3_sem_morrer"]:
		if not id in PRG.unlocked_ids(velho):
			falha.call("quem tinha %s perdeu o título" % id)
		if id in PRG.unlocked_ids(novo):
			falha.call("%s liberou sem jogar a Disputa das Runas" % id)
