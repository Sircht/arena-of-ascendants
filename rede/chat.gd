extends RefCounted
# CHAT COM ABAS — regras do anfitrião (sem rede e sem interface: dá para testar sozinho).
# Canais: geral, equipe, guild, sussurro (jogador escreve) e sistema, combate (só o anfitrião gera).
# Quem decide quem recebe cada mensagem é o ANFITRIÃO: o convidado só manda (canal, texto, alvo).
# Equipe nunca sai para o outro time; guild só para a mesma guild; sussurro só para os dois.
# Antispam (balde de fichas + repetida + silêncio automático) e filtro de palavras ficam aqui.
# Onde mudar: números e lista de palavras em data/chat.json. Rede em rede/net.gd (c_chat / h_chat).

const CONFIG := "res://data/chat.json"
const CANAIS := ["geral", "equipe", "guild", "sussurro", "sistema", "combate"]
const DO_JOGADOR := ["geral", "equipe", "guild", "sussurro"]
const ANFITRIAO := 1

var cfg := {}
var historico: Array = []       # mensagens com o campo "para" (quem pode ver)
var _seq := 0
var _balde := {}                # peer -> {"f": fichas, "t": última recarga}
var _recentes := {}             # peer -> [[texto_normalizado, t], ...]
var _infracoes := {}            # peer -> [t, t, ...]
var _silencio_ate := {}         # peer -> tempo em que volta a falar
var _silencio_s := {}           # peer -> duração do próximo silêncio automático


func _init(config := {}) -> void:
	cfg = config
	if cfg.is_empty() and FileAccess.file_exists(CONFIG):
		var d = JSON.parse_string(FileAccess.get_file_as_string(CONFIG))
		cfg = d if d is Dictionary else {}


func num(k: String, reserva: float) -> float:
	return float(cfg.get(k, reserva))


# ------------------------------------------------------------------ entrada do jogador
## Mensagem que chegou de um jogador (convidado pela rede, ou o próprio anfitrião).
## jogadores: peer -> {"n": nome, "team": time, "guild": nome da guild ou ""}. Devolve:
## {"ok": true, "msg": {...}, "para": [peers]}  ou  {"ok": false, "erro": "texto para o remetente"}
func receber(peer: int, canal, texto, alvo, jogadores: Dictionary, agora: float) -> Dictionary:
	if not jogadores.has(peer):
		return {"ok": false, "erro": ""}   # desconhecido: descarta calado
	if typeof(canal) != TYPE_STRING or not canal in DO_JOGADOR:
		return {"ok": false, "erro": ""}   # convidado tentando falar como sistema/combate
	if agora < float(_silencio_ate.get(peer, -1.0)):
		return {"ok": false, "erro": "Você está silenciado por %d s." % int(ceil(float(_silencio_ate[peer]) - agora))}
	var VAL = load("res://rede/validacao.gd")
	var s: String = VAL.limpar_texto(texto, int(num("limite_caracteres", 100)))
	s = arrumar(s)
	if s == "":
		return {"ok": false, "erro": ""}
	if not _gastar_ficha(peer, agora):
		return _infracao(peer, agora, "Calma: muitas mensagens seguidas.")
	var norma := normalizar(s)
	if _repetida(peer, norma, agora):
		return _infracao(peer, agora, "Mensagem repetida.")
	s = filtrar(s)
	var para: Array = []
	var autor: Dictionary = jogadores[peer]
	match canal:
		"geral":
			para = jogadores.keys()
		"equipe":
			for id in jogadores:
				if int(jogadores[id].get("team", -1)) == int(autor.get("team", -2)):
					para.append(id)
		"guild":
			var minha := str(autor.get("guild", "")).strip_edges()
			if minha == "":
				return {"ok": false, "erro": "Você não está em uma guild."}
			for id in jogadores:
				if str(jogadores[id].get("guild", "")).strip_edges().to_lower() == minha.to_lower():
					para.append(id)
		"sussurro":
			var alvo_id := achar_por_nome(alvo, jogadores)
			if alvo_id < 0:
				return {"ok": false, "erro": "Jogador não encontrado."}
			if alvo_id == peer:
				return {"ok": false, "erro": ""}
			para = [peer, alvo_id]
	var msg := _registrar(canal, str(autor.get("n", "?")), int(autor.get("team", -1)), s, agora, para)
	msg["guild"] = str(autor.get("guild", "")).strip_edges()     # vira a tag antes do nome na linha do chat
	historico[-1]["guild"] = msg["guild"]
	if canal == "sussurro":
		msg["alvo"] = str(jogadores[para[1]].get("n", "?"))
	return {"ok": true, "msg": msg, "para": para}


## Mensagem do próprio jogo (entrou, saiu, abate, zona). para vazio = todo mundo.
func sistema(canal: String, texto: String, jogadores: Dictionary, agora: float, para: Array = []) -> Dictionary:
	if not canal in ["sistema", "combate"]:
		canal = "sistema"
	var lista: Array = para if not para.is_empty() else jogadores.keys()
	# aviso privado (ex.: "você está silenciado") não entra no histórico: não vaza para quem
	# entra depois e não empurra para fora as mensagens de verdade (QC 2026-12-13, CH-2)
	var guardar := para.is_empty()
	var msg := _registrar(canal, "", -1, texto, agora, lista, guardar)
	if guardar:
		historico.back()["todos"] = true
	return {"ok": true, "msg": msg, "para": lista}


## Silêncio dado pelo ADM/anfitrião (segundos; 0 tira o silêncio).
func silenciar(peer: int, segundos: float, agora: float) -> void:
	_silencio_ate[peer] = agora + segundos if segundos > 0.0 else -1.0


## O que um jogador que acabou de entrar pode ver (só mensagens em que ele já estava em "para"
## ou do geral). Nunca manda equipe do outro time nem sussurro dos outros.
func historico_para(peer: int, time: int, guild := "") -> Array:
	var out: Array = []
	for m in historico:
		if m["c"] == "geral" or m.get("todos", false) or m["c"] == "sistema" or peer in m["para"] \
				or (m["c"] == "equipe" and int(m["tm"]) == time and time >= 0) \
				or (m["c"] == "guild" and guild != "" and str(m.get("guild", "")).to_lower() == guild.strip_edges().to_lower()):			out.append(_publica(m))
	return out.slice(-int(num("historico_ao_entrar", 20)))


func esquecer(peer: int) -> void:
	_balde.erase(peer)
	_recentes.erase(peer)
	_infracoes.erase(peer)
	# silêncio continua valendo se ele sair e voltar com o mesmo peer


# ------------------------------------------------------------------ texto
## Corta grito e letra repetida demais (kkkkkkkk vira kkkk).
func arrumar(s: String) -> String:
	var maxr := int(num("repeticao_letras_max", 4))
	var out := ""
	var rep := 0
	for i in s.length():
		var c := s[i]
		rep = rep + 1 if i > 0 and c == s[i - 1] else 1
		if rep <= maxr:
			out += c
	var letras := 0
	var maius := 0
	for c in out:
		if c.to_lower() != c.to_upper():
			letras += 1
			if c == c.to_upper():
				maius += 1
	if letras > 8 and float(maius) / letras > num("maiusculas_frac", 0.7):
		out = out.to_lower()
	return out.strip_edges()


## Texto comparável: minúsculo, sem acento, disfarces (p0rr4, m.e.r.d.a) desfeitos, sem repetição.
static func normalizar(s: String) -> String:
	const TROCA := {"á": "a", "à": "a", "â": "a", "ã": "a", "ä": "a", "é": "e", "ê": "e", "è": "e", "í": "i", "î": "i",
		"ó": "o", "ô": "o", "õ": "o", "ö": "o", "ú": "u", "ü": "u", "ç": "c", "0": "o", "1": "i", "3": "e",
		"4": "a", "5": "s", "7": "t", "@": "a", "$": "s", "!": "i"}
	var out := ""
	for c in s.to_lower():
		c = TROCA.get(c, c)
		if c >= "a" and c <= "z" and (out == "" or out[out.length() - 1] != c):
			out += c
	return out


## Troca por asteriscos a palavra que COMEÇA com uma raiz bloqueada (porra, porrada, merdinha). Também pega "m e r d a"
## (letras soltas separadas por espaço são juntadas antes de conferir).
func filtrar(s: String) -> String:
	var raizes: Array = []
	for r in cfg.get("palavras_bloqueadas", []):
		raizes.append(normalizar(str(r)))
	var pal := s.split(" ", false)
	var i := 0
	while i < pal.size():
		# junta sequência de letras soltas: "m e r d a"
		var j := i
		var junto := ""
		while j < pal.size() and normalizar(pal[j]).length() <= 1 and pal[j].length() <= 2:
			junto += pal[j]
			j += 1
		if j - i >= 3 and _tem_raiz(normalizar(junto), raizes):
			for k in range(i, j):
				pal[k] = "*"
			i = j
			continue
		if _tem_raiz(normalizar(pal[i]), raizes):
			pal[i] = "*".repeat(clampi(pal[i].length(), 3, 8))
		i += 1
	return " ".join(pal)


static func _tem_raiz(n: String, raizes: Array) -> bool:
	for r in raizes:
		# só no começo da palavra: "computador" não vira "puta" (falso positivo do meio)
		if r != "" and n.begins_with(r):
			return true
	return false


static func achar_por_nome(alvo, jogadores: Dictionary) -> int:
	if typeof(alvo) != TYPE_STRING:
		return -1
	var a := String(alvo).strip_edges().to_lower()
	for id in jogadores:
		if str(jogadores[id].get("n", "")).to_lower() == a:
			return int(id)
	return -1


# ------------------------------------------------------------------ antispam
func _gastar_ficha(peer: int, agora: float) -> bool:
	var cap := num("balde_capacidade", 5.0)
	var b: Dictionary = _balde.get(peer, {"f": cap, "t": agora})
	b["f"] = minf(cap, float(b["f"]) + (agora - float(b["t"])) / maxf(0.01, num("balde_recarga_s", 2.0)))
	b["t"] = agora
	_balde[peer] = b
	if float(b["f"]) < 1.0:
		return false
	b["f"] = float(b["f"]) - 1.0
	return true


func _repetida(peer: int, norma: String, agora: float) -> bool:
	var janela := num("repetida_janela_s", 15.0)
	var lista: Array = _recentes.get(peer, []).filter(func(e): return agora - float(e[1]) < janela)
	for e in lista:
		if e[0] == norma:
			_recentes[peer] = lista
			return true
	lista.append([norma, agora])
	_recentes[peer] = lista.slice(-3)
	return false


func _infracao(peer: int, agora: float, erro: String) -> Dictionary:
	var janela := num("infracoes_janela_s", 30.0)
	var lista: Array = _infracoes.get(peer, []).filter(func(t): return agora - float(t) < janela)
	lista.append(agora)
	_infracoes[peer] = lista
	if lista.size() >= int(num("infracoes_para_silenciar", 3)):
		var dur := float(_silencio_s.get(peer, num("silencio_inicial_s", 30.0)))
		_silencio_ate[peer] = agora + dur
		_silencio_s[peer] = minf(dur * 2.0, num("silencio_max_s", 300.0))
		_infracoes[peer] = []
		return {"ok": false, "erro": "Silenciado por %d s (spam)." % int(dur)}
	return {"ok": false, "erro": erro}


# ------------------------------------------------------------------ histórico
func _registrar(canal: String, autor: String, time: int, texto: String, agora: float, para: Array, guardar := true) -> Dictionary:
	_seq += 1
	var m := {"id": _seq, "c": canal, "a": autor, "tm": time, "x": texto, "t": agora, "para": para.duplicate()}
	if not guardar:
		return _publica(m)
	historico.append(m)
	if historico.size() > int(num("historico_max", 100)):
		historico = historico.slice(-int(num("historico_max", 100)))
	return _publica(m)


## Versão que vai pela rede: sem a lista "para" (ninguém precisa saber quem mais recebeu).
static func _publica(m: Dictionary) -> Dictionary:
	var p := m.duplicate()
	p.erase("para")
	p.erase("todos")
	return p
