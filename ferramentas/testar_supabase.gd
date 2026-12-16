extends SceneTree
# Fluxo completo do cliente Supabase com transporte falso, sem rede e sem
# tocar nas contas reais: cadastro reserva nome, nome repetido é recusado,
# login baixa perfil, progresso sobe e, sem rede, cai para a conta local.
# Rode: godot --headless --path . -s res://ferramentas/testar_supabase.gd

const SUPA := preload("res://nucleo/supabase_cliente.gd")
const ACC := preload("res://nucleo/accounts.gd")

var banco := {}        # nome em minúsculas -> linha do perfil (imita o índice único)
var espelho := {}      # tabela -> id -> linha (progresso, inventario, ranking)
var usuarios := {}     # email -> {senha, id, nome}
var sem_rede := false
var problemas: Array = []


func _checar(cond: bool, msg: String) -> void:
	if not cond:
		problemas.append(msg)


func _transporte(metodo: String, caminho: String, corpo: Dictionary, _autenticado: bool) -> Dictionary:
	if sem_rede:
		return {"codigo": 0, "dados": {}}
	if caminho.ends_with("/rpc/nome_disponivel"):
		return {"codigo": 200, "dados": not banco.has(str(corpo.get("p_nome", "")).to_lower())}
	if caminho.ends_with("/auth/v1/signup"):
		var email := str(corpo.get("email", ""))
		if usuarios.has(email):
			return {"codigo": 422, "dados": {"msg": "User already registered"}}
		var id := "user-" + str(usuarios.size() + 1)
		usuarios[email] = {"senha": str(corpo.get("password", "")), "id": id,
			"nome": str(corpo.get("data", {}).get("nome", ""))}
		return {"codigo": 200, "dados": {"access_token": "tok-" + id, "refresh_token": "ref",
			"user": {"id": id, "email": email, "user_metadata": {"nome": usuarios[email]["nome"]}}}}
	if "grant_type=password" in caminho:
		var email := str(corpo.get("email", ""))
		var u: Dictionary = usuarios.get(email, {})
		if u.is_empty() or str(u.get("senha", "")) != str(corpo.get("password", "")):
			return {"codigo": 400, "dados": {"msg": "Invalid login credentials"}}
		return {"codigo": 200, "dados": {"access_token": "tok-" + str(u["id"]), "refresh_token": "ref",
			"user": {"id": u["id"], "email": email, "user_metadata": {"nome": u["nome"]}}}}
	if caminho.ends_with("/auth/v1/logout") or caminho.ends_with("/auth/v1/recover"):
		return {"codigo": 200, "dados": {}}
	if metodo == "GET" and "/rest/v1/perfis" in caminho:
		for chave in banco:
			if "id=eq." + str(banco[chave]["id"]) in caminho:
				return {"codigo": 200, "dados": [banco[chave]]}
		return {"codigo": 200, "dados": []}
	if metodo == "POST" and caminho.ends_with("/rest/v1/perfis"):
		var chave := str(corpo.get("nome", "")).to_lower()
		if banco.has(chave):
			return {"codigo": 409, "dados": {"code": "23505",
				"message": "duplicate key value violates unique constraint perfis_nome_unico"}}
		var linha := corpo.duplicate(true)
		linha["versao"] = 1
		banco[chave] = linha
		return {"codigo": 201, "dados": [linha]}
	if metodo == "GET" and "/rest/v1/ranking_publico" in caminho:
		var linhas: Array = []
		for uid in espelho.get("ranking", {}):
			var l: Dictionary = espelho["ranking"][uid]
			linhas.append({"nome": l.get("nome", ""), "xp": l.get("xp", 0),
				"vitorias": l.get("vitorias", 0), "partidas": l.get("partidas", 0), "abates": l.get("abates", 0)})
		linhas.sort_custom(func(a, b): return int(a["xp"]) > int(b["xp"]))
		return {"codigo": 200, "dados": linhas}
	if metodo == "POST" and ("/rest/v1/progresso" in caminho or "/rest/v1/inventario" in caminho or "/rest/v1/ranking" in caminho):
		var tabela := caminho.split("/rest/v1/")[1].split("?")[0]
		if not espelho.has(tabela):
			espelho[tabela] = {}
		espelho[tabela][str(corpo.get("id", ""))] = corpo.duplicate(true)
		return {"codigo": 201, "dados": {}}
	if metodo == "PATCH" and "/rest/v1/perfis" in caminho:
		for chave in banco:
			if "id=eq." + str(banco[chave]["id"]) in caminho and "versao=eq." + str(banco[chave]["versao"]) in caminho:
				banco[chave]["progresso"] = corpo.get("progresso", {})
				banco[chave]["versao"] = int(corpo.get("versao", 1))
				if corpo.has("titulo"):
					banco[chave]["titulo"] = corpo["titulo"]
				return {"codigo": 200, "dados": [banco[chave]]}
		return {"codigo": 200, "dados": []}
	return {"codigo": 404, "dados": {"message": "rota falsa desconhecida: " + caminho}}


func _initialize() -> void:
	_rodar()


func _rodar() -> void:
	var caminho_contas := "user://teste_supabase_contas.cfg"
	var contas = ACC.new(caminho_contas)
	var cliente = SUPA.new(contas, {"ligado": true, "url": "https://teste.supabase.co",
		"chave_publica": "sb_publishable_teste", "fallback_offline": true})
	cliente.fila_path = "user://teste_supabase_fila.cfg"
	cliente.transporte = _transporte
	root.add_child(cliente)

	var r: Dictionary = await cliente.cadastrar("saint@teste.com", "Saint", "senha123", "senha123")
	_checar(bool(r["ok"]) and r["modo"] == "online" and banco.has("saint"), "cadastro online tinha que reservar o nome")

	var outro = SUPA.new(ACC.new("user://teste_supabase_contas2.cfg"),
		{"ligado": true, "url": "https://teste.supabase.co", "chave_publica": "sb_publishable_teste"})
	outro.fila_path = "user://teste_supabase_fila2.cfg"
	outro.transporte = _transporte
	root.add_child(outro)
	r = await outro.cadastrar("outro@teste.com", "SAINT", "senha123", "senha123")
	_checar(not bool(r["ok"]) and r["erro"] == "nome_em_uso", "nome repetido em maiúsculas tinha que ser recusado")

	r = await cliente.salvar_progresso({"xp": 500, "gold": 200, "wins": 3, "games": 5, "kills": 21,
		"owned": ["capa_teste"], "equip": {"capa": "capa_teste"}}, "Pioneiro da Ascensão")
	_checar(bool(r["ok"]) and int(banco["saint"]["progresso"].get("xp", 0)) == 500, "progresso tinha que subir")
	var uid := str(banco["saint"]["id"])
	_checar(int(espelho.get("progresso", {}).get(uid, {}).get("dados", {}).get("xp", 0)) == 500,
		"espelho de progresso tinha que subir")
	_checar(int(espelho.get("inventario", {}).get(uid, {}).get("ouro", 0)) == 200
		and espelho.get("inventario", {}).get(uid, {}).get("itens", []) == ["capa_teste"],
		"inventário tinha que subir com itens e ouro")
	_checar(int(espelho.get("ranking", {}).get(uid, {}).get("vitorias", 0)) == 3,
		"ranking tinha que subir com as vitórias")
	r = await cliente.ler_ranking_publico(10)
	_checar(bool(r["ok"]) and r["ranking"].size() == 1 and str(r["ranking"][0].get("nome", "")) == "Saint"
		and not r["ranking"][0].has("id"), "ranking público tinha que listar nome e números, sem id")

	await cliente.sair()
	r = await cliente.entrar("saint@teste.com", "errada1")
	_checar(not bool(r["ok"]) and r["erro"] == "senha_incorreta", "senha errada tinha que ser recusada")
	r = await cliente.entrar("saint@teste.com", "senha123")
	_checar(bool(r["ok"]) and r["nome"] == "Saint" and int(r["perfil"]["progresso"].get("xp", 0)) == 500,
		"login tinha que baixar perfil e progresso")

	# conta criada antes do Supabase, só local: com rede ligada o online recusa,
	# mas a senha certa local entra pelo fallback, e a errada continua recusada
	contas.register_email("local@teste.com", "LocalHeroi", "senha123", "senha123")
	r = await cliente.entrar("local@teste.com", "errada1")
	_checar(not bool(r["ok"]) and r["erro"] == "senha_incorreta", "conta só local com senha errada tinha que ser recusada")
	r = await cliente.entrar("local@teste.com", "senha123")
	_checar(bool(r["ok"]) and r["modo"] == "offline" and r["nome"] == "LocalHeroi" and not bool(r.get("sem_email", true)),
		"conta só local tinha que entrar pelo fallback com rede ligada")
	# conta antiga pelo nome, sem e-mail: entra local e marca para vincular e-mail
	contas.register("AntigoTeste", "senha123", "senha123")
	r = await cliente.entrar("AntigoTeste", "senha123")
	_checar(bool(r["ok"]) and r["nome"] == "AntigoTeste" and bool(r.get("sem_email", false)),
		"conta antiga tinha que entrar e pedir para vincular e-mail")
	# cadastro não cria segunda identidade para e-mail ou nome que já existem neste PC
	r = await cliente.cadastrar("local@teste.com", "OutroNome", "senha123", "senha123")
	_checar(not bool(r["ok"]) and r["erro"] == "email_em_uso", "cadastro com e-mail local tinha que ser recusado")
	r = await cliente.cadastrar("novo@teste.com", "LocalHeroi", "senha123", "senha123")
	_checar(not bool(r["ok"]) and r["erro"] == "nome_em_uso", "cadastro com nome local tinha que ser recusado")

	sem_rede = true
	r = await cliente.salvar_progresso({"xp": 900, "gold": 260}, "Pioneiro da Ascensão")
	_checar(bool(r["ok"]) and r["modo"] == "offline", "sem rede, progresso tinha que ficar na fila")
	r = await cliente.entrar("saint@teste.com", "senha123")
	_checar(bool(r["ok"]) and r["modo"] == "offline" and r["nome"] == "Saint",
		"sem rede, login tinha que cair na conta local espelhada")
	sem_rede = false
	r = await cliente.entrar("saint@teste.com", "senha123")
	_checar(bool(r["ok"]) and int(banco["saint"]["progresso"].get("xp", 0)) == 900,
		"ao voltar a rede, a fila tinha que sincronizar o progresso")

	if problemas.is_empty():
		print("SUPABASE OK")
		quit(0)
	else:
		for p in problemas:
			print("PROBLEMA: " + p)
		quit(1)
