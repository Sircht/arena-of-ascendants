extends RefCounted
## Console admin modular (chat /admin e console da crase).
## Unica conta suprema: Saint. Saint concede/remove admin e moderador
## (validado no Supabase); admin nao gerencia cargos; moderador so consulta
## (ajuda/status/loja/amigos), sem Gold, sem item e sem cargos.
## A loja continua fechada para jogador e dar item aqui nunca cobra nada.
const LOJA := preload("res://nucleo/loja_gold.gd")
const COLECAO := preload("res://nucleo/colecao.gd")
const SUPREMO := "Saint"
const EMAIL_SUPREMO := "christopher.jsc@icloud.com"
const CARGOS := ["admin", "moderador"]
const TODOS := ["ajuda", "status", "gold", "loja", "amigos", "item", "presente", "cargos", "hub", "obs", "balance", "limpar", "fechar"]

## Tecla crase (bind principal) em qualquer layout. No ABNT2 ela NAO e a tecla
## fisica QUOTELEFT (essa e o apostrofo no canto): e a dead key a direita do P,
## posicao fisica BRACKETLEFT. Sem Shift sai o acento agudo (180) e com Shift
## sai a crase (96); como dead key, Windows/Godot pode entregar unicode 0 e
## keycode 0/180 em vez de 96 -- por isso o teste antigo (so QUOTELEFT/96)
## nao abria nada no ABNT2. A posicao fisica so vale se nao for um colchete
## de verdade (unicode 91/123), para nao roubar o colchete de layout US. Sem F1.
static func eh_tecla_crase(k: InputEventKey) -> bool:
	if k == null or not k.pressed or k.echo:
		return false
	var kc := int(k.keycode) & 0x3FFFFF
	var fis := int(k.physical_keycode) & 0x3FFFFF
	var rot := int(k.key_label) & 0x3FFFFF
	if kc == KEY_QUOTELEFT or fis == KEY_QUOTELEFT or rot == KEY_QUOTELEFT:
		return true
	if k.unicode == 96 or k.unicode == 180 or kc == 180 or rot == 180:
		return true
	if fis == KEY_BRACKETLEFT and k.unicode != 91 and k.unicode != 123:
		return k.unicode == 0 or kc == KEY_NONE or kc == 180 or rot == 96 or rot == 180
	return false

## Area clicavel do hint desenhado pelo main em (846, 590): fallback discreto,
## sem elemento novo na tela, para quem nao achar a tecla.
static func hint_rect() -> Rect2:
	return Rect2(840.0, 576.0, 124.0, 22.0)

static func eh_saint(nome: String, email: String = "") -> bool:
	return nome.strip_edges().to_lower() == SUPREMO.to_lower() or email.strip_edges().to_lower() == EMAIL_SUPREMO

static func cargo_efetivo(nome: String, cargo_servidor: String, email: String = "") -> String:
	if eh_saint(nome, email):
		return "saint"
	var c := cargo_servidor.strip_edges().to_lower()
	return c if c in CARGOS else ""

static func pode(cargo: String, comando: String) -> bool:
	match cargo:
		"saint":
			return comando in TODOS
		"admin":
			return comando in ["ajuda", "status", "gold", "loja", "amigos", "item", "presente", "hub", "obs", "balance", "limpar", "fechar"]
		"moderador":
			return comando in ["ajuda", "status", "loja", "amigos", "limpar", "fechar"]
	return false

static func ajuda(cargo: String) -> Array:
	var l := ["Console admin (crase abre/fecha; no chat: /admin <comando>):"]
	l.append("ajuda | status | loja | amigos | limpar | fechar")
	if pode(cargo, "gold"):
		l.append("gold <n> - define seu Gold (sem cobranca)")
		l.append("item listar | item dar <id> - lista/da item da loja (sem cobranca)")
		l.append("presente - codigo de presente com skins: como gerar o lote e quais skins existem")
		l.append("hub <acao> [heroi] - acoes do antigo painel do lobby (hub listar)")
		l.append("obs bots - partida local so de bots em fantasma (obs listar)")
		l.append("balance listar | balance <campo> <valor> | balance salvar")
	if cargo == "saint":
		l.append("cargos listar | cargos adicionar <nome> <admin|moderador> | cargos remover <nome>")
	return l

static func analisar(texto: String) -> Dictionary:
	var t := texto.strip_edges()
	if t.to_lower().begins_with("/admin"):
		if t.length() > 6 and not t.substr(6, 1) in [" ", "	"]:
			return {"ok": false, "erro": "Comando desconhecido. Use /admin ajuda."}
		t = t.substr(6).strip_edges()
	if t == "":
		t = "ajuda"
	var partes := t.split(" ", false)
	var cmd := String(partes[0]).to_lower()
	var args: Array = []
	for i in range(1, partes.size()):
		args.append(String(partes[i]))
	match cmd:
		"help", "?": cmd = "ajuda"
		"itens": cmd = "item"
		"cargo": cmd = "cargos"
		"sair", "exit": cmd = "fechar"
	if not cmd in TODOS:
		return {"ok": false, "erro": "Comando admin desconhecido: %s. Use ajuda." % cmd}
	return {"ok": true, "comando": cmd, "args": args}

static func itens_loja() -> Array:
	var out: Array = []
	var vistos := {}
	var cat: Dictionary = LOJA.cfg()
	for c in cat.get("conjuntos", []):
		var cid := String(c.get("id", ""))
		if cid != "" and not vistos.has(cid):
			vistos[cid] = true
			out.append({"id": cid, "nome": String(c.get("nome", cid)), "tipo": "conjunto"})
		var rec: Dictionary = c.get("recompensa", {})
		for item_id in rec.get("colecao", []):
			var iid := String(item_id)
			if iid != "" and not vistos.has(iid):
				vistos[iid] = true
				out.append({"id": iid, "nome": iid, "tipo": "colecao"})
	for s in COLECAO.itens_skins_avulsas():
		out.append({"id": String(s["id"]), "nome": String(s["nome"]), "tipo": "colecao"})
	for p in cat.get("pacotes", []):
		var pid := String(p.get("id", ""))
		if pid != "" and not vistos.has(pid):
			vistos[pid] = true
			out.append({"id": pid, "nome": String(p.get("nome", pid)), "tipo": "pacote_gold", "gold": int(p.get("gold", 0))})
	return out

static func _conjunto(id: String) -> Dictionary:
	for c in LOJA.cfg().get("conjuntos", []):
		if String(c.get("id", "")) == id:
			return c
	return {}

static func dar_item(prof: Dictionary, id: String) -> Dictionary:
	var alvo := id.strip_edges()
	var achado := {}
	for it in itens_loja():
		if String(it["id"]) == alvo:
			achado = it
			break
	if achado.is_empty():
		return {"ok": false, "alterou": false, "msg": "Item nao encontrado: %s. Use item listar." % alvo}
	if not prof.has("colecao") or not (prof["colecao"] is Array):
		prof["colecao"] = []
	var alterou := false
	match String(achado["tipo"]):
		"colecao":
			if not alvo in prof["colecao"]:
				prof["colecao"].append(alvo)
				alterou = true
		"conjunto":
			var rec: Dictionary = _conjunto(alvo).get("recompensa", {})
			for item_id in rec.get("colecao", []):
				if not String(item_id) in prof["colecao"]:
					prof["colecao"].append(String(item_id))
					alterou = true
			var mercado: Dictionary = rec.get("mercado", {})
			if not mercado.is_empty():
				if not prof.has("mercado") or not (prof["mercado"] is Dictionary):
					prof["mercado"] = {}
				for k in mercado:
					prof["mercado"][k] = int(prof["mercado"].get(k, 0)) + int(mercado[k])
					alterou = true
		"pacote_gold":
			prof["gold"] = int(prof.get("gold", 0)) + int(achado.get("gold", 0))
			alterou = true
	if not alterou:
		return {"ok": true, "alterou": false, "msg": "Voce ja tem %s (%s); nada cobrado." % [achado["nome"], alvo]}
	return {"ok": true, "alterou": true, "msg": "Item entregue sem cobranca: %s (%s)." % [achado["nome"], alvo]}

## Comandos locais. ctx: cargo, online, amigos, loja_aberta.
## hub/obs/balance/cargos voltam como acao para o main (estado/servidor).
static func executar(texto: String, nome: String, prof: Dictionary, ctx: Dictionary) -> Dictionary:
	var cargo := cargo_efetivo(nome, String(ctx.get("cargo", "")))
	if cargo == "":
		return {"ok": false, "linhas": ["Comando indisponivel."], "alterou": false}
	var offline_local := bool(ctx.get("offline_local", false))
	if not bool(ctx.get("online", false)) and not offline_local:
		return {"ok": false, "linhas": ["Console admin exige login online ou Saint local offline."], "alterou": false}
	var a := analisar(texto)
	if not bool(a.get("ok", false)):
		return {"ok": false, "linhas": [String(a.get("erro", "Comando desconhecido."))], "alterou": false}
	var cmd := String(a["comando"])
	var args: Array = a["args"]
	if not pode(cargo, cmd):
		return {"ok": false, "linhas": ["Sem permissao para %s como %s." % [cmd, cargo]], "alterou": false}
	match cmd:
		"ajuda":
			return {"ok": true, "linhas": ajuda(cargo), "alterou": false}
		"status":
			var loja_txt := "aberta" if bool(ctx.get("loja_aberta", false)) else "fechada"
			return {"ok": true, "alterou": false, "linhas": ["%s | cargo: %s | online: %s | Gold: %d | loja jogador: %s | amigos online: %d" % [nome, cargo, "sim" if bool(ctx.get("online", false)) else "nao, painel local", int(prof.get("gold", 0)), loja_txt, int(ctx.get("amigos", 0))]]}
		"loja", "item":
			if cmd == "item" and not args.is_empty() and not String(args[0]).to_lower() in ["listar", "lista"]:
				var id := String(args[1]) if String(args[0]).to_lower() == "dar" and args.size() > 1 else String(args[0])
				var r := dar_item(prof, id)
				return {"ok": bool(r["ok"]), "linhas": [String(r["msg"])], "alterou": bool(r["alterou"])}
			var linhas := ["Loja do jogador: %s. Itens (item dar <id>, sem cobranca):" % ("aberta" if bool(ctx.get("loja_aberta", false)) else "fechada")]
			for it in itens_loja():
				linhas.append("%s - %s [%s]" % [it["id"], it["nome"], it["tipo"]])
			return {"ok": true, "linhas": linhas, "alterou": false}
		"presente":
			# Gerar codigo pede a chave secreta do Supabase, que nunca entra no jogo: o lote sai
			# da ferramenta admin e o jogador resgata na aba Resgatar codigo, uma vez so.
			var linhas := ["Presente do adm: abra ferramentas/codigos_promocionais.bat, conecte com a chave secreta,",
				"marque as skins no grupo Skins, escreva a mensagem, gere 1 codigo por pessoa e salve o arquivo.",
				"O jogador resgata em Perfil > Resgatar codigo. Cada codigo vale uma vez e nao duplica skin.",
				"Skins que ja existem para presentear:"]
			for sk in COLECAO.itens_skins_avulsas():
				linhas.append("%s - %s" % [sk["id"], sk["nome"]])
			return {"ok": true, "linhas": linhas, "alterou": false}
		"amigos":
			return {"ok": true, "linhas": ["Amigos online: %d" % int(ctx.get("amigos", 0))], "alterou": false}
		"gold":
			if args.size() != 1 or not String(args[0]).is_valid_int():
				return {"ok": false, "linhas": ["Uso: gold <n>"], "alterou": false}
			prof["gold"] = clampi(int(args[0]), 0, 999999)
			return {"ok": true, "linhas": ["Gold definido para %d (sem cobranca)." % int(prof["gold"])], "alterou": true}
		"limpar", "fechar":
			return {"ok": true, "linhas": [], "alterou": false, "acao": cmd}
	return {"ok": true, "linhas": [], "alterou": false, "acao": cmd, "args": args}
