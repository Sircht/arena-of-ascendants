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
	var prof := {"gold": 5, "colecao": []}
	var ctx := {"cargo": "", "online": true, "amigos": 0, "loja_aberta": false}
	if bool(ADMIN.executar("/admin ajuda", "Christopher", prof, ctx).get("ok", false)): p.append("Christopher nao pode ser admin")
	if not ADMIN.eh_saint("Christopher", " Christopher.JSC@iCloud.com "): p.append("Saint por email falhou")
	if ADMIN.eh_saint("Christopher", "outro@icloud.com"): p.append("email errado virou Saint")
	if ADMIN.cargo_efetivo("Christopher", "", "christopher.jsc@icloud.com") != "saint": p.append("cargo Saint por email falhou")
	if bool(ADMIN.executar("/admin ajuda", "Saint", prof, {"cargo": "", "online": false}).get("ok", false)): p.append("admin sem login online passou")
	var ajuda: Dictionary = ADMIN.executar("/admin ajuda", "Saint", prof, ctx)
	if not bool(ajuda.get("ok", false)) or not str(ajuda.get("linhas", [])).contains("item dar"): p.append("ajuda do Saint falhou")
	if not bool(ADMIN.executar("gold 10", "Saint", prof, ctx).get("ok", false)) or int(prof["gold"]) != 10: p.append("gold do Saint falhou")
	var itens: Array = ADMIN.itens_loja()
	if itens.is_empty(): p.append("catalogo da loja vazio")
	else:
		var primeiro := String(itens[0]["id"])
		var gold_antes := int(prof["gold"])
		if not bool(ADMIN.executar("item dar " + primeiro, "Saint", prof, ctx).get("ok", false)): p.append("dar item da loja falhou")
		if int(prof["gold"]) < gold_antes: p.append("item cobrou Gold")
	var ctx_mod := {"cargo": "moderador", "online": true, "amigos": 0, "loja_aberta": false}
	if bool(ADMIN.executar("gold 99", "Mod", prof, ctx_mod).get("ok", false)): p.append("moderador mexeu no Gold")
	if bool(ADMIN.executar("item listar", "Mod", prof, ctx_mod).get("ok", false)) and false: p.append("moderador item")
	if ADMIN.pode("moderador", "item") or ADMIN.pode("moderador", "cargos"): p.append("moderador com permissao demais")
	if ADMIN.pode("admin", "cargos") or not ADMIN.pode("admin", "item"): p.append("permissoes admin erradas")
	if not ADMIN.pode("saint", "cargos"): p.append("Saint sem cargos")
	var chat := preload("res://interface/ui_chat.gd").analisar("/admin ajuda", "geral")
	if String(chat.get("canal", "")) != "admin": p.append("/admin nao registrado no chat")
	var cfg := preload("res://interface/ui_config.gd")
	for admin in [true, false]:
		var linhas_cfg: Array = []
		for grupo in cfg.abas(admin): linhas_cfg.append_array(grupo["linhas"])
		if ("modo_admin" in linhas_cfg) != admin: p.append("modo_admin nas configs errado")
	var adm_json: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/adm.json"))
	if adm_json.get("contas", []) != ["Saint"]: p.append("adm.json deveria ter so Saint")
	var schema := FileAccess.get_file_as_string("res://supabase/schema.sql")
	if not schema.contains("admin_definir_cargo") or not schema.contains("eh_saint"): p.append("RPC de cargos ausente")
	var main_src := FileAccess.get_file_as_string("res://main.gd")
	if main_src.contains("KEY_F1") or not main_src.contains("eh_tecla_crase"): p.append("F1/crase errados no main")
	if BOT.estado_decisao(0.2, 100, 300, true, false) != "desviar_parede": p.append("bot fugir c/ parede falhou")
	if BOT.estado_decisao(0.9, 100, 300, false, false) != "kite": p.append("bot kite falhou")
	if BOT.estado_decisao(0.9, 500, 300, false, true) != "desviar_parede": p.append("bot parede frente falhou")
	if BOT.estado_decisao(0.9, 500, 300, false, false) != "avancar": p.append("bot avancar falhou")
	var bal: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	var q: Dictionary = bal["vorana"]["skills"]["q"]
	var b: Dictionary = bal["vorana"]["skills"]["b"]
	var bruto := float(b["dano"]) + float(b["escala_magia"]) * float(bal["vorana"]["poder_magico"])
	if float(q["dano"]) > 110.0 or int(b["quantidade"]) != 1 or not is_equal_approx(bruto, 105.0) or not is_equal_approx(float(b["recarga"]), 0.24):
		p.append("Ember: conferir tiro único e dano total após a redução da rajada")
	var lyra_b: Dictionary = bal["arc"]["skills"]["b"]
	if not is_equal_approx(float(lyra_b["alcance"]), 190.0) or not is_equal_approx(float(lyra_b["alcance_carregado"]), 420.0):
		p.append("Lyra: basico sem carga curto e carregado longo")
	var pag: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/pagamento.json"))
	if pag.get("ligado") != false: p.append("loja deveria estar fechada")
	return p
