extends RefCounted
## Amigos online (montagem/presenca), console admin, bots e balance.
const AO := preload("res://nucleo/amigos_online.gd")
const ADMIN := preload("res://nucleo/admin_console.gd")
const BOT := preload("res://nucleo/bot.gd")

static func rodar(_g) -> Array:
	var p: Array = []
	var agora := 1000000
	var visto := Time.get_datetime_string_from_unix_time(agora - 10)
	if AO.estado_presenca(visto, false, agora) != "online": p.append("presenca online falhou")
	if AO.estado_presenca(visto, true, agora) != "em partida": p.append("presenca em partida falhou")
	if AO.estado_presenca(Time.get_datetime_string_from_unix_time(agora - 500), false, agora) != "offline": p.append("presenca offline falhou")
	var linhas := AO.montar_linhas("eu", [{"de": "a", "para": "eu", "estado": "pendente"}, {"de": "eu", "para": "b", "estado": "aceita"}, {"de": "eu", "para": "c", "estado": "pendente"}], {"a": "Ana", "b": "Beto", "c": "Cris", "d": "Duda"}, {"b": {"visto_em": visto, "em_partida": false}}, [{"bloqueado": "d"}], [{"id": "cv1", "de": "b", "codigo_sala": "ABC123"}], agora)
	var tipos: Array = []
	for l in linhas: tipos.append(l[0])
	for esperado in ["convite", "pedido", "amigo", "enviado", "bloqueado"]:
		if esperado not in tipos: p.append("linha " + esperado + " ausente: " + str(tipos))
	if bool(ADMIN.executar("/admin gold 10", "Outro", true, true).get("acao", "") != ""): p.append("admin vazou p/ nao criador")
	if str(ADMIN.executar("/admin gold 10", "Christopher", false, true).get("acao", "")) != "": p.append("admin sem login online passou")
	if str(ADMIN.executar("/admin gold 10", "Christopher", true, true).get("acao", "")) != "gold": p.append("admin gold do criador falhou")
	if BOT.estado_decisao(0.2, 100, 300, true, false) != "desviar_parede": p.append("bot fugir c/ parede falhou")
	if BOT.estado_decisao(0.9, 100, 300, false, false) != "kite": p.append("bot kite falhou")
	if BOT.estado_decisao(0.9, 500, 300, false, true) != "desviar_parede": p.append("bot parede frente falhou")
	if BOT.estado_decisao(0.9, 500, 300, false, false) != "avancar": p.append("bot avancar falhou")
	var bal: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	var q: Dictionary = bal["vorana"]["skills"]["q"]
	if float(q["dano"]) > 92.0 or float(bal["vorana"]["skills"]["b"]["dano"]) > 26.0 or float(bal["vorana"]["skills"]["r"]["dano_final"]) > 85.0: p.append("nerf forte Vorana nao aplicado")
	var pag: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/pagamento.json"))
	if pag.get("ligado") != false: p.append("loja deveria estar fechada")
	return p
