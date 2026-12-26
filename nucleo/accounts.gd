extends RefCounted
# Contas locais: nome único (sem diferenciar maiúsculas) + senha com hash e sal.
# Salvo em user://accounts.cfg. A senha nunca é guardada em texto puro.
# A interface (register / login / get_title / set_title) é a mesma que um servidor online
# teria. Para ter nomes únicos entre todos os jogadores, troque o corpo destas funções
# por chamadas HTTP ao servidor.

const FILE := "user://accounts.cfg"
const ROUNDS := 3000
const RESERVED := ["admin", "administrador", "moderador", "gm", "sistema", "bot", "voce", "you"]
const MAX_TRIES := 5
const LOCK_MS := 30000
# "Lembrar senha": por quantos dias o jogo entra sem pedir a senha de novo (mude aqui)
const REMEMBER_DAYS := 30

var cf := ConfigFile.new()
var path := FILE                  # arquivo das contas (o teste usa outro, para não mexer nas suas)
var last_user := ""
var tries := {}
var locked := {}


func _init(p: String = FILE) -> void:
	path = p
	if path == FILE:
		migrate_old()
	cf.load(path)
	last_user = str(cf.get_value("meta", "last_user", ""))


# O jogo se chamava "Arena Skill-Based": o Godot guardava as contas em outra pasta.
# Junta as contas antigas no arquivo novo (só as que ainda não existem aqui). O original fica onde está.
func migrate_old() -> void:
	var old := OS.get_user_data_dir().get_base_dir().path_join("Arena Skill-Based").path_join("accounts.cfg")
	if not FileAccess.file_exists(old):
		return
	var o := ConfigFile.new()
	if o.load(old) != OK:
		return
	var n := ConfigFile.new()
	n.load(FILE)
	var changed := false
	for sec in o.get_sections():
		if sec == "meta" and n.has_section("meta"):
			continue
		if n.has_section(sec):
			continue
		for k in o.get_section_keys(sec):
			n.set_value(sec, k, o.get_value(sec, k))
		changed = true
	if changed:
		n.save(FILE)


static func key_of(n: String) -> String:
	return n.strip_edges().to_lower()


func sec_of(n: String) -> String:
	return "u_" + key_of(n)


func exists(n: String) -> bool:
	cf.load(path)
	return cf.has_section(sec_of(n))


func hash_pw(pw: String, salt: String) -> String:
	var h := (salt + pw).sha256_text()
	for i in range(ROUNDS):
		h = (h + salt).sha256_text()
	return h


func check_name(n: String) -> String:
	var re := RegEx.new()
	re.compile("^[\\p{L}0-9_\\-]{3,16}$")
	if re.search(n) == null:
		return "Nome inválido: use de 3 a 16 letras, números, _ ou -"
	if key_of(n) in RESERVED:
		return "Esse nome é reservado."
	return ""


func check_pass(p: String) -> String:
	if p.length() < 6:
		return "A senha precisa ter pelo menos 6 caracteres."
	if p.length() > 32:
		return "A senha pode ter no máximo 32 caracteres."
	return ""


# Retorna "" se deu certo, ou a mensagem de erro.
func register(n: String, pw: String, pw2: String) -> String:
	n = n.strip_edges()
	cf.load(path)
	var e := check_name(n)
	if e != "":
		return e
	if cf.has_section(sec_of(n)):
		return "Esse nome já está em uso. Escolha outro."
	e = check_pass(pw)
	if e != "":
		return e
	if pw != pw2:
		return "As senhas não são iguais."
	var salt := Crypto.new().generate_random_bytes(16).hex_encode()
	var s := sec_of(n)
	cf.set_value(s, "name", n)
	cf.set_value(s, "salt", salt)
	cf.set_value(s, "hash", hash_pw(pw, salt))
	cf.set_value(s, "title", "")
	cf.set_value(s, "created", Time.get_datetime_string_from_system())
	cf.set_value("meta", "last_user", n)
	if cf.save(path) != OK:
		return "Não foi possível salvar a conta neste computador."
	last_user = n
	return ""


func login(n: String, pw: String) -> String:
	var k := key_of(n)
	var now := Time.get_ticks_msec()
	if locked.has(k) and now < int(locked[k]):
		return "Muitas tentativas. Aguarde %d s." % int(ceil((int(locked[k]) - now) / 1000.0))
	cf.load(path)
	var s := sec_of(n)
	var ok := false
	if k != "" and cf.has_section(s):
		var salt := str(cf.get_value(s, "salt", ""))
		ok = hash_pw(pw, salt) == str(cf.get_value(s, "hash", ""))
	if k != "" and not cf.has_section(s):
		return "Esse usuário não existe."
	if not ok:
		tries[k] = int(tries.get(k, 0)) + 1
		if int(tries[k]) >= MAX_TRIES:
			tries[k] = 0
			locked[k] = now + LOCK_MS
			return "Muitas tentativas. Aguarde 30 s."
		return "Senha incorreta."
	tries.erase(k)
	cf.set_value(s, "last_seen", int(Time.get_unix_time_from_system()))
	cf.set_value("meta", "last_user", str(cf.get_value(s, "name", n)))
	cf.save(path)
	last_user = str(cf.get_value(s, "name", n))
	return ""


# Contas locais: quem tem acesso ao computador já poderia apagar o arquivo, então
# redefinir aqui só pede o nome. Num jogo online isto seria por e-mail, no servidor.
func reset_password(n: String, pw: String, pw2: String) -> String:
	cf.load(path)
	var s := sec_of(n)
	if key_of(n) == "" or not cf.has_section(s):
		return "Não existe conta com esse nome neste computador."
	var e := check_pass(pw)
	if e != "":
		return e
	if pw != pw2:
		return "As senhas não são iguais."
	var salt := Crypto.new().generate_random_bytes(16).hex_encode()
	cf.set_value(s, "salt", salt)
	cf.set_value(s, "hash", hash_pw(pw, salt))
	# senha nova: quem estava "lembrado" precisa digitar de novo
	cf.set_value(s, "remember_hash", "")
	cf.set_value(s, "remember_until", 0)
	if cf.get_value("meta", "remember_user", "") == key_of(n):
		cf.set_value("meta", "remember_user", "")
		cf.set_value("meta", "remember_token", "")
	if cf.save(path) != OK:
		return "Não foi possível salvar a conta neste computador."
	tries.erase(key_of(n))
	locked.erase(key_of(n))
	return ""


# ---------------------------------------------------------------- login por e-mail (tela nova)
# A conta continua sendo do NOME DO HERÓI (perfil, histórico, amigos e cidade usam o nome).
# O e-mail é só a forma de entrar: fica guardado na conta, em minúsculas, no campo "email".
# Conta antiga (criada por nome, sem e-mail) continua entrando: digita o nome no campo E-mail,
# acerta a senha e a tela pede para vincular um e-mail. Nenhuma conta perde nada.
# Estas funções devolvem um CÓDIGO de erro ("" = deu certo). O texto de cada código, em PT e EN,
# fica em data/textos_login.json -> "erros".

static func email_key(e: String) -> String:
	return e.strip_edges().to_lower()


func valid_email(e: String) -> bool:
	var re := RegEx.new()
	re.compile("^[A-Za-z0-9._%+\\-]+@[A-Za-z0-9\\-]+(\\.[A-Za-z0-9\\-]+)*\\.[A-Za-z]{2,}$")
	return e.length() <= 80 and re.search(e.strip_edges()) != null


# e-mail vinculado à conta (vazio = conta antiga, ainda sem e-mail)
func email_of(n: String) -> String:
	cf.load(path)
	return str(cf.get_value(sec_of(n), "email", ""))


# nome da conta dona do e-mail ("" = nenhuma)
func name_by_email(e: String) -> String:
	var k := email_key(e)
	if k == "":
		return ""
	cf.load(path)
	for sec in cf.get_sections():
		if sec.begins_with("u_") and str(cf.get_value(sec, "email", "")) == k:
			return str(cf.get_value(sec, "name", sec.substr(2)))
	return ""


# o que foi digitado no campo E-mail: e-mail (tem @) ou, para conta antiga, o nome do herói
func name_by_ident(ident: String) -> String:
	ident = ident.strip_edges()
	if ident == "":
		return ""
	if "@" in ident:
		return name_by_email(ident)
	return display_name(ident) if exists(ident) else ""


func _code_name(n: String) -> String:
	var re := RegEx.new()
	re.compile("^[\\p{L}0-9_\\-]{3,16}$")
	if re.search(n) == null:
		return "nome_invalido"
	if key_of(n) in RESERVED:
		return "nome_reservado"
	return ""


func _code_pass(p: String, p2: String) -> String:
	if p.length() < 6:
		return "senha_curta"
	if p.length() > 32:
		return "senha_longa"
	if p != p2:
		return "senhas_diferentes"
	return ""


# Criar conta: e-mail + nome do herói + senha (duas vezes).
func register_email(e: String, n: String, pw: String, pw2: String) -> String:
	e = e.strip_edges()
	n = n.strip_edges()
	if e == "":
		return "preencha_email"
	if not valid_email(e):
		return "email_invalido"
	if name_by_email(e) != "":
		return "email_em_uso"
	var c := _code_name(n)
	if c != "":
		return c
	if exists(n):
		return "nome_em_uso"
	c = _code_pass(pw, pw2)
	if c != "":
		return c
	if register(n, pw, pw2) != "":
		return "erro_salvar"
	cf.set_value(sec_of(n), "email", email_key(e))
	return "" if cf.save(path) == OK else "erro_salvar"


# Entrar com e-mail (ou nome, conta antiga) e senha.
# Devolve {"erro": código, "nome": nome da conta, "sem_email": conta antiga sem e-mail, "espera": segundos}
func login_ident(ident: String, pw: String) -> Dictionary:
	var out := {"erro": "", "nome": "", "sem_email": false, "espera": 0}
	if ident.strip_edges() == "":
		out["erro"] = "preencha_email"
		return out
	var n := name_by_ident(ident)
	if n == "":
		out["erro"] = "email_invalido" if ("@" in ident and not valid_email(ident)) else "conta_nao_existe"
		return out
	var k := key_of(n)
	var now := Time.get_ticks_msec()
	if locked.has(k) and now < int(locked[k]):
		out["erro"] = "muitas_tentativas"
		out["espera"] = int(ceil((int(locked[k]) - now) / 1000.0))
		return out
	if pw == "":
		out["erro"] = "digite_senha"
		return out
	var s := sec_of(n)
	var salt := str(cf.get_value(s, "salt", ""))
	if hash_pw(pw, salt) != str(cf.get_value(s, "hash", "")):
		tries[k] = int(tries.get(k, 0)) + 1
		if int(tries[k]) >= MAX_TRIES:
			tries[k] = 0
			locked[k] = now + LOCK_MS
			out["erro"] = "muitas_tentativas"
			out["espera"] = LOCK_MS / 1000
		else:
			out["erro"] = "senha_incorreta"
		return out
	tries.erase(k)
	cf.set_value(s, "last_seen", int(Time.get_unix_time_from_system()))
	cf.set_value("meta", "last_user", n)
	cf.save(path)
	last_user = n
	out["nome"] = n
	out["sem_email"] = str(cf.get_value(s, "email", "")) == ""
	return out


# Vincula (ou troca) o e-mail de uma conta. A conta antiga passa a entrar por e-mail também.
func link_email(n: String, e: String) -> String:
	e = e.strip_edges()
	if e == "":
		return "preencha_email"
	if not valid_email(e):
		return "email_invalido"
	var dono := name_by_email(e)
	if dono != "" and key_of(dono) != key_of(n):
		return "email_em_uso"
	cf.load(path)
	if not cf.has_section(sec_of(n)):
		return "conta_nao_existe"
	cf.set_value(sec_of(n), "email", email_key(e))
	return "" if cf.save(path) == OK else "erro_salvar"


# Esqueci a senha: pelo e-mail (ou nome, conta antiga). Contas locais: quem tem acesso ao
# computador já poderia apagar o arquivo. Num jogo online o servidor mandaria um código por e-mail.
func reset_by_ident(ident: String, pw: String, pw2: String) -> String:
	if ident.strip_edges() == "":
		return "preencha_email"
	var n := name_by_ident(ident)
	if n == "":
		return "email_invalido" if ("@" in ident and not valid_email(ident)) else "conta_nao_existe"
	var c := _code_pass(pw, pw2)
	if c != "":
		return c
	return "" if reset_password(n, pw, pw2) == "" else "erro_salvar"


# "Entrar automaticamente": só vale junto com o "Lembrar de mim" (o código de 30 dias).
func set_auto_login(on: bool) -> void:
	cf.load(path)
	cf.set_value("meta", "auto_login", on)
	cf.save(path)


func auto_login_on() -> bool:
	cf.load(path)
	return bool(cf.get_value("meta", "auto_login", false))


# conta que entra sozinha ao abrir o jogo ("" = nenhuma)
func auto_login_user() -> String:
	if not auto_login_on():
		return ""
	return remembered_user()


# ---------------------------------------------------------------- lembrar senha (30 dias)
# A senha NÃO é guardada. Ao entrar com "Lembrar senha" marcado, o jogo sorteia um código
# (token) aleatório: o código fica no [meta] e, na conta, só o hash dele e a data em que vence.
# Sair da conta, trocar a senha ou passar dos 30 dias apaga o código.
func remember(n: String) -> void:
	cf.load(path)
	var s := sec_of(n)
	if not cf.has_section(s):
		return
	var token := Crypto.new().generate_random_bytes(32).hex_encode()
	cf.set_value(s, "remember_hash", token.sha256_text())
	cf.set_value(s, "remember_until", int(Time.get_unix_time_from_system()) + REMEMBER_DAYS * 86400)
	cf.set_value("meta", "remember_user", key_of(n))
	cf.set_value("meta", "remember_token", token)
	cf.save(path)


# nome da conta lembrada (vazio se não tem nenhuma ou se já venceu)
func remembered_user() -> String:
	cf.load(path)
	var k := str(cf.get_value("meta", "remember_user", ""))
	var token := str(cf.get_value("meta", "remember_token", ""))
	if k == "" or token == "":
		return ""
	var s := "u_" + k
	var ok := cf.has_section(s) \
		and str(cf.get_value(s, "remember_hash", "")) == token.sha256_text() \
		and int(cf.get_value(s, "remember_until", 0)) > int(Time.get_unix_time_from_system())
	if not ok:
		forget()
		return ""
	return str(cf.get_value(s, "name", k))


# entra sem senha se a conta n é a lembrada e o código ainda vale. "" = entrou.
func login_remembered(n: String) -> String:
	if key_of(n) == "" or key_of(remembered_user()) != key_of(n):
		return "Digite a senha."
	var s := sec_of(n)
	cf.set_value(s, "last_seen", int(Time.get_unix_time_from_system()))
	cf.set_value("meta", "last_user", str(cf.get_value(s, "name", n)))
	cf.save(path)
	last_user = str(cf.get_value(s, "name", n))
	return ""


# apaga o código salvo (botão "Sair da conta")
func forget() -> void:
	cf.load(path)
	var k := str(cf.get_value("meta", "remember_user", ""))
	if k != "" and cf.has_section("u_" + k):
		cf.set_value("u_" + k, "remember_hash", "")
		cf.set_value("u_" + k, "remember_until", 0)
	cf.set_value("meta", "remember_user", "")
	cf.set_value("meta", "remember_token", "")
	cf.set_value("meta", "auto_login", false)   # sem código lembrado não há entrada automática
	cf.save(path)


# data em que o "lembrar" vence, para mostrar na tela (ex.: 09/01)
func remember_until_text(n: String) -> String:
	var u := int(cf.get_value(sec_of(n), "remember_until", 0))
	if u <= 0:
		return ""
	var d := Time.get_datetime_dict_from_unix_time(u)
	return "%02d/%02d" % [d["day"], d["month"]]


func display_name(n: String) -> String:
	return str(cf.get_value(sec_of(n), "name", n.strip_edges()))


func get_title(n: String) -> String:
	return str(cf.get_value(sec_of(n), "title", ""))


func set_title(n: String, t: String) -> void:
	cf.load(path)
	if cf.has_section(sec_of(n)):
		cf.set_value(sec_of(n), "title", t)
		cf.save(path)


# ---------------------------------------------------------------- ADM (painel do lobby)
func list_accounts() -> Array:
	cf.load(path)
	var out: Array = []
	for sec in cf.get_sections():
		if sec.begins_with("u_"):
			out.append(str(cf.get_value(sec, "name", sec.substr(2))))
	out.sort_custom(func(a, b): return a.to_lower() < b.to_lower())
	return out


func save_profile(n: String, p: Dictionary) -> void:
	cf.load(path)
	if not cf.has_section(sec_of(n)):
		return
	var c := p.duplicate(true)
	c.erase("tester")
	c.erase("liberadas")
	cf.set_value(sec_of(n), "profile", c)
	cf.save(path)


func clear_history(n: String) -> void:
	cf.load(path)
	if cf.has_section(sec_of(n)):
		cf.set_value(sec_of(n), "history", [])
		cf.save(path)


# conquistas liberadas pelo ADM (não mexe nas estatísticas)
func get_unlocked(n: String) -> Array:
	var v = cf.get_value(sec_of(n), "liberadas", [])
	return v if v is Array else []


func set_unlocked(n: String, ids: Array) -> void:
	cf.load(path)
	if cf.has_section(sec_of(n)):
		cf.set_value(sec_of(n), "liberadas", ids)
		cf.save(path)


func set_tester(n: String, phases: Array) -> void:
	cf.load(path)
	if cf.has_section(sec_of(n)):
		cf.set_value(sec_of(n), "tester", phases)
		cf.save(path)


static func xp_total_for(lv: int) -> int:
	var t := 0
	for i in range(1, lv):
		t += xp_for_level(i)
	return t


# fases de teste em que a conta jogou (dão os títulos Alpha Tester / Beta Tester para sempre)
func get_tester(n: String) -> Array:
	var v = cf.get_value(sec_of(n), "tester", [])
	return v if v is Array else []


# marca a fase atual na conta; devolve true se foi a primeira vez
func mark_tester(n: String, phase: String) -> bool:
	if phase == "":
		return false
	cf.load(path)
	if not cf.has_section(sec_of(n)):
		return false
	var t: Array = get_tester(n)
	if t.has(phase):
		return false
	t.append(phase)
	cf.set_value(sec_of(n), "tester", t)
	cf.save(path)
	return true


# conquistas favoritas (ids), para o filtro FAVORITAS da aba CONQUISTAS
func get_favs(n: String) -> Array:
	var v = cf.get_value(sec_of(n), "favs", [])
	return v if v is Array else []


func set_favs(n: String, favs: Array) -> void:
	cf.load(path)
	if cf.has_section(sec_of(n)):
		cf.set_value(sec_of(n), "favs", favs)
		cf.save(path)


# ---------------------------------------------------------------- perfil e histórico
# Guardado junto com a conta (user://accounts.cfg). Mesma ideia: num jogo online isto viria do servidor.
const HISTORY_MAX := 40
const PRG := preload("res://nucleo/progress.gd")
const MERC := preload("res://nucleo/mercado.gd")
const COL := preload("res://nucleo/colecao.gd")


static func xp_for_level(lv: int) -> int:
	# XP necessário para passar do nível lv para o lv + 1
	return 200 + 100 * (lv - 1)


static func level_of(xp: int) -> Array:
	var lv := 1
	var left := xp
	while left >= xp_for_level(lv):
		left -= xp_for_level(lv)
		lv += 1
	return [lv, left, xp_for_level(lv)]


const START_GOLD := 150

func empty_profile() -> Dictionary:
	return {"gold": START_GOLD, "owned": [], "equip": {}, "xp": 0, "games": 0, "wins": 0, "kills": 0, "deaths": 0, "assists": 0, "dmg": 0.0, "best_combo": 0,
		"streak": 0, "best_streak": 0, "modes": {}, "heroes": {}, "stats": {}}


# missões de hoje da conta (sorteia de novo quando o dia muda)
func daily_of(p: Dictionary, n: String) -> Dictionary:
	var d = p.get("daily", {})
	var today := PRG.today()
	if not (d is Dictionary) or str(d.get("date", "")) != today:
		var heroes: Array = []
		var bal := JSON.new()
		if bal.parse(FileAccess.get_file_as_string("res://data/balance.json")) == OK and bal.data is Dictionary:
			for k in bal.data:
				if not str(k).begins_with("_") and k != "geral":
					heroes.append(k)
		d = {"date": today, "list": PRG.roll_daily(n, today, heroes), "bonus": false}
	return d


func ensure_daily(n: String) -> void:
	cf.load(path)
	var s := sec_of(n)
	if not cf.has_section(s):
		return
	var p = cf.get_value(s, "profile", {})
	if not (p is Dictionary):
		p = {}
	var d := daily_of(p, n)
	if p.get("daily", {}) != d:
		p["daily"] = d
		cf.set_value(s, "profile", p)
		cf.save(path)


func get_profile(n: String) -> Dictionary:
	cf.load(path)
	var p = cf.get_value(sec_of(n), "profile", {})
	var base := empty_profile()
	if p is Dictionary:
		base.merge(p, true)
	_herdar_conquistas(base)
	base["tester"] = get_tester(n)
	base["liberadas"] = get_unlocked(n)
	return base


# Duas conquistas do 3x3 viraram conquistas da Disputa das Runas. Quem já tinha o título continua com ele:
# na primeira leitura a conta nova recebe o que a antiga valia; depois disso só conta o modo novo.
const CONQUISTAS_HERDADAS := {"runas_triplos": "abates_triplos", "runas_sem_morrer": "3x3_sem_morrer"}


static func _herdar_conquistas(p: Dictionary) -> void:
	p["stats"] = (p.get("stats", {}) as Dictionary).duplicate()
	for nova in CONQUISTAS_HERDADAS:
		if not p["stats"].has(nova):
			p["stats"][nova] = mini(1, int(p["stats"].get(CONQUISTAS_HERDADAS[nova], 0)))


func get_history(n: String) -> Array:
	cf.load(path)
	var h = cf.get_value(sec_of(n), "history", [])
	return h if h is Array else []


static func ouro_partida(venceu: bool, abates: int, assistencias: int) -> int:
	return 15 + (20 if venceu else 0) + 3 * abates + assistencias


# rec: {mode, vs, diff, hero, allies, foes, win, score, k, d, a, dmg, dur, combo, left}
# Devolve o XP ganho.
func record_match(n: String, rec: Dictionary) -> int:
	cf.load(path)
	var s := sec_of(n)
	if not cf.has_section(s):
		return 0
	var p := get_profile(n)
	var before: Array = PRG.unlocked_ids(p)
	var win: bool = rec.get("win", false)
	var xp := 0
	if not rec.get("left", false):
		xp = 50 + (100 if win else 0) + 10 * int(rec.get("k", 0)) + 5 * int(rec.get("a", 0)) + mini(50, int(rec.get("combo", 0)) * 2)
	rec["xp"] = xp
	# ouro (moeda do Mercado da cidade): por partida, vitória, abates e assistências
	var gold := 0
	if not p.has("gold"):
		p["gold"] = START_GOLD
	if str(rec.get("mode", "")) in ["ffa", "runas"]:
		# Caos, Ascensão e Disputa das Runas: tabela própria com tetos, anti-farm e pagamento único (nucleo/colecao.gd)
		var det: Dictionary = COL.pagar_partida(p, rec)
		gold = int(det["total"])
		rec["ouro_det"] = det
	else:
		if not rec.get("left", false):
			gold = ouro_partida(win, int(rec.get("k", 0)), int(rec.get("a", 0)))
		p["gold"] = int(p["gold"]) + gold
	rec["ouro"] = gold
	# materiais que caem na partida (vendidos e usados no Mercado de Pedraluz)
	rec["drops"] = MERC.roll_drops(p, rec)
	rec["date"] = Time.get_datetime_string_from_system(false, true).substr(0, 16)
	p["xp"] = int(p["xp"]) + xp
	p["games"] = int(p["games"]) + 1
	p["wins"] = int(p["wins"]) + (1 if win else 0)
	p["kills"] = int(p["kills"]) + int(rec.get("k", 0))
	p["deaths"] = int(p["deaths"]) + int(rec.get("d", 0))
	p["assists"] = int(p["assists"]) + int(rec.get("a", 0))
	p["dmg"] = float(p["dmg"]) + float(rec.get("dmg", 0.0))
	p["best_combo"] = maxi(int(p["best_combo"]), int(rec.get("combo", 0)))
	p["streak"] = int(p["streak"]) + 1 if win else 0
	p["best_streak"] = maxi(int(p["best_streak"]), int(p["streak"]))
	var mk: String = "%s %s" % [rec.get("mode", "1x1"), rec.get("vs", "bots")]
	var md: Dictionary = p["modes"].get(mk, {"g": 0, "w": 0})
	md["g"] = int(md["g"]) + 1
	md["w"] = int(md["w"]) + (1 if win else 0)
	p["modes"][mk] = md
	var hero: String = rec.get("hero", "")
	var hd: Dictionary = p["heroes"].get(hero, {"g": 0, "w": 0, "k": 0, "d": 0, "a": 0, "mxp": 0})
	hd["g"] = int(hd["g"]) + 1
	hd["w"] = int(hd["w"]) + (1 if win else 0)
	for key in ["k", "d", "a"]:
		hd[key] = int(hd[key]) + int(rec.get(key, 0))
	# maestria do herói
	var ml0: Array = PRG.mastery_level(int(hd.get("mxp", 0)))
	var mx := PRG.mastery_xp(rec)
	hd["mxp"] = int(hd.get("mxp", 0)) + mx
	var ml1: Array = PRG.mastery_level(int(hd["mxp"]))
	rec["mxp"] = mx
	if int(ml1[0]) > int(ml0[0]):
		rec["maestria_up"] = ml1[1]
	p["heroes"][hero] = hd
	# estatísticas das conquistas (parries, esquivas, por um fio...)
	var st: Dictionary = p.get("stats", {})
	for key in rec.get("st", {}):
		st[key] = int(st.get(key, 0)) + int(rec["st"][key])
	# missões do dia
	var dl := daily_of(p, n)
	var ok: Array = []
	var bonus := 0
	for m in dl["list"]:
		if m.get("done", false):
			continue
		var gain := PRG.mission_gain(m, rec)
		if str(m.get("tipo", "")) == "max":
			m["prog"] = maxi(int(m.get("prog", 0)), gain)
		else:
			m["prog"] = int(m.get("prog", 0)) + gain
		if int(m["prog"]) >= int(m.get("meta", 1)):
			m["prog"] = int(m.get("meta", 1))
			m["done"] = true
			ok.append(m)
			bonus += int(m.get("xp", 50))
			st["missoes"] = int(st.get("missoes", 0)) + 1
	if not ok.is_empty() and dl["list"].all(func(m): return m.get("done", false)) and not dl.get("bonus", false):
		dl["bonus"] = true
		bonus += int(PRG.missions_data().get("bonus_todas", 100))
		rec["missoes_todas"] = true
	p["daily"] = dl
	p["xp"] = int(p["xp"]) + bonus
	p["gold"] = int(p["gold"]) + bonus / 5
	rec["xp_missoes"] = bonus
	rec["missoes_ok"] = ok.map(func(m): return {"desc": m.get("desc", ""), "heroi": m.get("heroi", ""), "xp": m.get("xp", 0)})
	p["stats"] = st
	var novos: Array = []
	for id in PRG.unlocked_ids(p):
		if not id in before:
			novos.append(PRG.title_of(id))
	rec["novos"] = novos
	var h := get_history(n)
	h.push_front(rec)
	if h.size() > HISTORY_MAX:
		h.resize(HISTORY_MAX)
	cf.set_value(s, "profile", p)
	cf.set_value(s, "history", h)
	cf.save(path)
	return xp


# ---------------------------------------------------------------- social (amigos)
# {"friends": {nome: {"since": unix, "bot": bool, "cls": herói}}, "in": [pedidos recebidos], "out": [pedidos enviados]}
func get_social(n: String) -> Dictionary:
	cf.load(path)
	var d = cf.get_value(sec_of(n), "social", {})
	var base := {"friends": {}, "in": [], "out": []}
	if d is Dictionary:
		base.merge(d, true)
	return base


func set_social(n: String, d: Dictionary) -> void:
	cf.load(path)
	if not cf.has_section(sec_of(n)):
		return
	cf.set_value(sec_of(n), "social", d)
	cf.save(path)


func last_seen(n: String) -> int:
	cf.load(path)
	return int(cf.get_value(sec_of(n), "last_seen", 0))
