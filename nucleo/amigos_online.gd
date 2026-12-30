extends RefCounted
## Amigos ONLINE via Supabase (REST autenticado, RLS). Sem schema aplicado,
## as chamadas falham com erro legivel e o hub mantem o modo local.
## Linhas p/ UI: [tipo, nome, id, extra] tipo=pedido|enviado|amigo|convite|bloqueado.

static func disponivel(g) -> bool:
	return g != null and g.supabase != null and g.supabase.logado_online()

static func _eu(g) -> String:
	return str(g.supabase.sessao.get("user_id", ""))

static func _ok(r: Dictionary) -> bool:
	return int(r.get("codigo", 0)) >= 200 and int(r.get("codigo", 0)) < 300

static func _erro(r: Dictionary, padrao: String) -> String:
	var d = r.get("dados", {})
	if d is Dictionary and str(d.get("message", "")) != "":
		return str(d["message"])
	return padrao

static func estado_presenca(visto_em: String, em_partida: bool, agora: int) -> String:
	if visto_em == "":
		return "offline"
	var visto := Time.get_unix_time_from_datetime_string(visto_em.replace("Z", ""))
	if visto <= 0 or agora - visto > 90:
		return "offline"
	return "em partida" if em_partida else "online"

static func montar_linhas(eu: String, amizades: Array, nomes: Dictionary, presencas: Dictionary, bloqueios: Array, convites: Array, agora: int) -> Array:
	var linhas: Array = []
	var bloqueados := {}
	for b in bloqueios:
		bloqueados[str(b.get("para", ""))] = true
	for c in convites:
		var de := str(c.get("de", ""))
		if not bloqueados.has(de):
			linhas.append(["convite", str(nomes.get(de, de)), str(c.get("id", "")), str(c.get("codigo_sala", ""))])
	for a in amizades:
		var de := str(a.get("de", ""))
		var para := str(a.get("para", ""))
		var outro := para if de == eu else de
		if bloqueados.has(outro):
			continue
		var nome := str(nomes.get(outro, outro))
		if str(a.get("estado", "")) == "aceita":
			var p: Dictionary = presencas.get(outro, {})
			linhas.append(["amigo", nome, outro, estado_presenca(str(p.get("visto_em", "")), bool(p.get("em_partida", false)), agora)])
		elif para == eu:
			linhas.append(["pedido", nome, outro, ""] )
		else:
			linhas.append(["enviado", nome, outro, ""] )
	for id in bloqueados:
		linhas.append(["bloqueado", str(nomes.get(id, id)), id, ""] )
	return linhas

static func buscar_por_nome(g, nome: String) -> Dictionary:
	var r: Dictionary = await g.supabase._requisicao("POST", "/rest/v1/rpc/buscar_jogador", {"p_nome": nome.strip_edges()}, true)
	if not _ok(r):
		return {"ok": false, "erro": _erro(r, "busca indisponivel (schema de amigos aplicado?)")}
	var d = r.get("dados", [])
	if d is Array and not d.is_empty():
		return {"ok": true, "id": str(d[0].get("id", "")), "nome": str(d[0].get("nome", nome))}
	return {"ok": false, "erro": "nenhum jogador com esse nome"}

static func enviar_pedido(g, nome: String) -> Dictionary:
	var achado := await buscar_por_nome(g, nome)
	if not bool(achado.get("ok", false)):
		return achado
	if str(achado["id"]) == _eu(g):
		return {"ok": false, "erro": "esse e voce"}
	var r: Dictionary = await g.supabase._requisicao("POST", "/rest/v1/amizades", {"de": _eu(g), "para": str(achado["id"]), "estado": "pendente"}, true)
	if int(r.get("codigo", 0)) == 409:
		return {"ok": false, "erro": "pedido ou amizade ja existe"}
	return {"ok": _ok(r), "erro": _erro(r, "nao foi possivel enviar o pedido"), "nome": str(achado["nome"])}

static func listar(g) -> Dictionary:
	var eu := _eu(g)
	var ra: Dictionary = await g.supabase._requisicao("GET", "/rest/v1/amizades?select=*&or=(de.eq.%s,para.eq.%s)" % [eu, eu], {}, true, "")
	if not _ok(ra):
		return {"ok": false, "erro": _erro(ra, "amigos online indisponivel (schema aplicado?)"), "linhas": []}
	var rb: Dictionary = await g.supabase._requisicao("GET", "/rest/v1/bloqueios?select=*&de=eq." + eu, {}, true, "")
	var rc: Dictionary = await g.supabase._requisicao("GET", "/rest/v1/convites_sala?select=*&para=eq.%s&expira_em=gt.now()" % eu, {}, true, "")
	var amizades: Array = ra.get("dados", []) if ra.get("dados", []) is Array else []
	var bloqueios: Array = rb.get("dados", []) if rb.get("dados", []) is Array else []
	var convites: Array = rc.get("dados", []) if rc.get("dados", []) is Array else []
	var ids: Array = []
	for a in amizades:
		ids.append(str(a.get("para", "")) if str(a.get("de", "")) == eu else str(a.get("de", "")))
	for b in bloqueios:
		ids.append(str(b.get("para", "")))
	for c in convites:
		ids.append(str(c.get("de", "")))
	var nomes := {}
	var presencas := {}
	if not ids.is_empty():
		var rn: Dictionary = await g.supabase._requisicao("POST", "/rest/v1/rpc/perfis_por_ids", {"p_ids": ids}, true)
		if rn.get("dados", []) is Array:
			for p in rn["dados"]:
				nomes[str(p.get("id", ""))] = str(p.get("nome", ""))
		var rp: Dictionary = await g.supabase._requisicao("GET", "/rest/v1/presenca?select=*&jogador=in.(%s)" % ",".join(ids), {}, true, "")
		if rp.get("dados", []) is Array:
			for p in rp["dados"]:
				presencas[str(p.get("jogador", ""))] = p
	return {"ok": true, "erro": "", "linhas": montar_linhas(eu, amizades, nomes, presencas, bloqueios, convites, int(Time.get_unix_time_from_system()))}

static func _simples(r: Dictionary, erro: String) -> Dictionary:
	return {"ok": _ok(r), "erro": "" if _ok(r) else _erro(r, erro)}

static func aceitar_pedido(g, de_id: String) -> Dictionary:
	var r: Dictionary = await g.supabase._requisicao("PATCH", "/rest/v1/amizades?de=eq.%s&para=eq.%s" % [de_id, _eu(g)], {"estado": "aceita"}, true)
	return _simples(r, "nao foi possivel aceitar")

static func recusar_ou_remover(g, outro_id: String) -> Dictionary:
	var eu := _eu(g)
	var r: Dictionary = await g.supabase._requisicao("DELETE", "/rest/v1/amizades?or=(and(de.eq.%s,para.eq.%s),and(de.eq.%s,para.eq.%s))" % [eu, outro_id, outro_id, eu], {}, true, "")
	return _simples(r, "nao foi possivel remover")

static func bloquear(g, outro_id: String) -> Dictionary:
	var r: Dictionary = await g.supabase._requisicao("POST", "/rest/v1/bloqueios", {"de": _eu(g), "para": outro_id}, true)
	if _ok(r) or int(r.get("codigo", 0)) == 409:
		await recusar_ou_remover(g, outro_id)
		return {"ok": true, "erro": ""}
	return _simples(r, "nao foi possivel bloquear")

static func desbloquear(g, outro_id: String) -> Dictionary:
	var r: Dictionary = await g.supabase._requisicao("DELETE", "/rest/v1/bloqueios?de=eq.%s&para=eq.%s" % [_eu(g), outro_id], {}, true, "")
	return _simples(r, "nao foi possivel desbloquear")

static func marcar_presenca(g, em_partida: bool) -> Dictionary:
	var corpo := {"jogador": _eu(g), "visto_em": Time.get_datetime_string_from_system(true), "em_partida": em_partida}
	var r: Dictionary = await g.supabase._requisicao("PATCH", "/rest/v1/presenca?jogador=eq." + _eu(g), corpo, true)
	if _ok(r) and r.get("dados", []) is Array and not r["dados"].is_empty():
		return {"ok": true, "erro": ""}
	var r2: Dictionary = await g.supabase._requisicao("POST", "/rest/v1/presenca", corpo, true)
	return _simples(r2, "presenca indisponivel")

static func convidar_sala(g, para_id: String, codigo_sala: String) -> Dictionary:
	if codigo_sala.strip_edges() == "":
		return {"ok": false, "erro": "crie ou entre numa sala antes de convidar"}
	var r: Dictionary = await g.supabase._requisicao("POST", "/rest/v1/convites_sala", {"de": _eu(g), "para": para_id, "codigo_sala": codigo_sala.strip_edges()}, true)
	return _simples(r, "nao foi possivel convidar")

static func responder_convite(g, convite_id: String) -> Dictionary:
	var r: Dictionary = await g.supabase._requisicao("DELETE", "/rest/v1/convites_sala?id=eq." + convite_id, {}, true, "")
	return _simples(r, "convite ja expirou ou foi respondido")
