extends RefCounted
# AMIGOS NO HUB + SUSSURRO (/w) fora da partida.
# Lógica pura sobre um Dictionary de estado, testável sem rede:
#   estado = {"eu": nome, "amigos": {nome: {"desde": unix}},
#             "recebidos": [nome], "enviados": [nome], "bloqueados": [nome],
#             "presenca": {nome: {"visto_em": unix, "em_partida": bool}},
#             "sussurros": {nome: [{"de": nome, "texto": s, "em": unix}]},
#             "ultimo_sussurro": nome}
# Online de verdade pede supabase/schema_amigos.sql rodado no projeto e o
# cliente autenticado chamando as tabelas amizades, bloqueios, presenca e
# mensagens_privadas (RLS protege, e-mail nunca aparece). Sem isso o estado
# salva em user://amigos_local.json e a tela nomeia o modo local, sem vender
# online como pronto. Números em data/amigos.json, textos em
# data/textos_amigos.json. Nome de jogador é o nome único, sem diferenciar
# maiúsculas, igual ao cadastro.

const ARQ_NUMEROS := "res://data/amigos.json"
const ARQ_TEXTOS := "res://data/textos_amigos.json"
const ARQ_LOCAL := "user://amigos_local.json"


static func _json(caminho: String) -> Dictionary:
	var j := JSON.new()
	if FileAccess.file_exists(caminho) and j.parse(FileAccess.get_file_as_string(caminho)) == OK and j.data is Dictionary:
		return j.data
	return {}


static func numeros() -> Dictionary:
	var base := {"nome_min": 3, "nome_max": 16, "max_amigos": 200,
		"max_pedidos_pendentes": 50, "presenca_online_s": 90,
		"presenca_pulso_s": 30, "historico_sussurro_max": 100,
		"limite_caracteres_sussurro": 200}
	base.merge(_json(ARQ_NUMEROS), true)
	return base


static func texto(chave: String) -> String:
	var t := _json(ARQ_TEXTOS)
	var partes := chave.split(".")
	var atual: Variant = t
	for p in partes:
		if atual is Dictionary and atual.has(p):
			atual = atual[p]
		else:
			return chave
	return str(atual)


static func estado_vazio(eu: String) -> Dictionary:
	return {"eu": eu, "amigos": {}, "recebidos": [], "enviados": [],
		"bloqueados": [], "presenca": {}, "sussurros": {}, "ultimo_sussurro": ""}


static func _chave(estado: Dictionary, campo: String, nome: String) -> String:
	# devolve a grafia já guardada do nome, ou "" se não existe
	var alvo := nome.strip_edges().to_lower()
	var fonte: Variant = estado.get(campo, {})
	if fonte is Dictionary:
		for k in fonte:
			if str(k).to_lower() == alvo:
				return str(k)
	elif fonte is Array:
		for k in fonte:
			if str(k).to_lower() == alvo:
				return str(k)
	return ""


static func nome_valido(nome: String) -> bool:
	var n := nome.strip_edges()
	var num := numeros()
	if n.length() < int(num.nome_min) or n.length() > int(num.nome_max):
		return false
	for c in n:
		var ok: bool = (c >= "a" and c <= "z") or (c >= "A" and c <= "Z") \
			or (c >= "0" and c <= "9") or c == "_" or c == "-"
		if not ok:
			return false
	return true


static func _erro(codigo: String) -> Dictionary:
	return {"ok": false, "erro": codigo, "mensagem": texto("erros." + codigo)}


static func _ok(codigo_aviso: String, nome: String) -> Dictionary:
	return {"ok": true, "erro": "", "mensagem": texto("avisos." + codigo_aviso) % nome}


# Adicionar pelo nome único. Se ele já tinha pedido para você, vira amizade.
static func enviar_pedido(estado: Dictionary, nome: String) -> Dictionary:
	var n := nome.strip_edges()
	if n == "":
		return _erro("nome_vazio")
	if not nome_valido(n):
		return _erro("nome_formato")
	if n.to_lower() == str(estado.get("eu", "")).to_lower():
		return _erro("voce_mesmo")
	if _chave(estado, "bloqueados", n) != "":
		return _erro("bloqueado")
	if _chave(estado, "amigos", n) != "":
		return _erro("ja_amigo")
	var recebido := _chave(estado, "recebidos", n)
	if recebido != "":
		aceitar(estado, recebido)
		return _ok("pedido_aceito", recebido)
	if _chave(estado, "enviados", n) != "":
		return _erro("pedido_ja_enviado")
	estado.enviados.append(n)
	return _ok("pedido_enviado", n)


# Pedido que chegou (do servidor online ou do fallback local de outro perfil).
static func registrar_recebido(estado: Dictionary, nome: String) -> void:
	var n := nome.strip_edges()
	if n == "" or _chave(estado, "bloqueados", n) != "":
		return
	if _chave(estado, "amigos", n) != "" or _chave(estado, "recebidos", n) != "":
		return
	estado.recebidos.append(n)


static func aceitar(estado: Dictionary, nome: String) -> Dictionary:
	var recebido := _chave(estado, "recebidos", nome)
	if recebido == "":
		return _erro("sem_pedido")
	estado.recebidos.erase(recebido)
	var enviado := _chave(estado, "enviados", nome)
	if enviado != "":
		estado.enviados.erase(enviado)
	estado.amigos[recebido] = {"desde": int(Time.get_unix_time_from_system())}
	return _ok("pedido_aceito", recebido)


static func recusar(estado: Dictionary, nome: String) -> Dictionary:
	var recebido := _chave(estado, "recebidos", nome)
	if recebido == "":
		return _erro("sem_pedido")
	estado.recebidos.erase(recebido)
	return _ok("pedido_recusado", recebido)


static func cancelar_enviado(estado: Dictionary, nome: String) -> void:
	var enviado := _chave(estado, "enviados", nome)
	if enviado != "":
		estado.enviados.erase(enviado)


static func remover(estado: Dictionary, nome: String) -> Dictionary:
	var amigo := _chave(estado, "amigos", nome)
	if amigo == "":
		return _erro("sem_pedido")
	estado.amigos.erase(amigo)
	return _ok("removido", amigo)


static func bloquear(estado: Dictionary, nome: String) -> Dictionary:
	var n := nome.strip_edges()
	if n == "" or n.to_lower() == str(estado.get("eu", "")).to_lower():
		return _erro("voce_mesmo")
	var amigo := _chave(estado, "amigos", n)
	if amigo != "":
		estado.amigos.erase(amigo)
		n = amigo
	for campo in ["recebidos", "enviados"]:
		var achado := _chave(estado, campo, n)
		if achado != "":
			estado[campo].erase(achado)
	if _chave(estado, "bloqueados", n) == "":
		estado.bloqueados.append(n)
	return _ok("bloqueado", n)


static func desbloquear(estado: Dictionary, nome: String) -> Dictionary:
	var achado := _chave(estado, "bloqueados", nome)
	if achado == "":
		return _erro("sem_pedido")
	estado.bloqueados.erase(achado)
	return _ok("desbloqueado", achado)


# Presença: "online", "em_partida" ou "offline", pelo último sinal.
static func presenca_de(estado: Dictionary, nome: String, agora: int = -1) -> String:
	var chave := _chave(estado, "presenca", nome)
	if chave == "":
		return "offline"
	var p: Dictionary = estado.presenca[chave]
	var t := agora if agora >= 0 else int(Time.get_unix_time_from_system())
	if t - int(p.get("visto_em", 0)) > int(numeros().presenca_online_s):
		return "offline"
	return "em_partida" if bool(p.get("em_partida", false)) else "online"


static func registrar_presenca(estado: Dictionary, nome: String, em_partida: bool, agora: int = -1) -> void:
	var t := agora if agora >= 0 else int(Time.get_unix_time_from_system())
	estado.presenca[nome.strip_edges()] = {"visto_em": t, "em_partida": em_partida}


# Lista pronta para a tela: pedidos primeiro, depois online, em partida, offline.
static func lista(estado: Dictionary, agora: int = -1) -> Array:
	var ordem := {"online": 0, "em_partida": 1, "offline": 2}
	var out: Array = []
	for nome in estado.get("amigos", {}):
		out.append({"nome": str(nome), "presenca": presenca_de(estado, str(nome), agora)})
	out.sort_custom(func(a, b):
		if ordem[a.presenca] != ordem[b.presenca]:
			return ordem[a.presenca] < ordem[b.presenca]
		return str(a.nome).to_lower() < str(b.nome).to_lower())
	return out


# Convite para a sala só quando há sala aberta e o amigo não está em partida.
static func pode_convidar(estado: Dictionary, nome: String, sala_aberta: bool) -> Dictionary:
	if not sala_aberta:
		return _erro("sala_indisponivel")
	if presenca_de(estado, nome) == "em_partida":
		return _erro("amigo_em_partida")
	return _ok("convite_enviado", nome.strip_edges())


# Sussurro do hub e da partida, mesmo histórico. Bloqueado não entra nem sai.
static func registrar_sussurro(estado: Dictionary, de: String, para: String, texto_msg: String) -> Dictionary:
	var limite := int(numeros().limite_caracteres_sussurro)
	var msg := texto_msg.strip_edges().substr(0, limite)
	if msg == "":
		return _erro("nome_vazio")
	var eu := str(estado.get("eu", ""))
	var outro := para if de.to_lower() == eu.to_lower() else de
	if _chave(estado, "bloqueados", outro) != "":
		return _erro("bloqueado")
	if not estado.sussurros.has(outro):
		estado.sussurros[outro] = []
	var conversa: Array = estado.sussurros[outro]
	conversa.append({"de": de, "para": para, "texto": msg,
		"em": int(Time.get_unix_time_from_system())})
	var maximo := int(numeros().historico_sussurro_max)
	while conversa.size() > maximo:
		conversa.pop_front()
	estado.ultimo_sussurro = outro
	return {"ok": true, "erro": "", "mensagem": msg, "alvo": outro}


# ---------------------------------------------------------------- fallback local
static func salvar_local(estado: Dictionary) -> void:
	var f := FileAccess.open(ARQ_LOCAL, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(estado))


static func carregar_local(eu: String) -> Dictionary:
	var salvo := _json(ARQ_LOCAL)
	if salvo.is_empty() or str(salvo.get("eu", "")).to_lower() != eu.to_lower():
		return estado_vazio(eu)
	var base := estado_vazio(eu)
	base.merge(salvo, true)
	return base
