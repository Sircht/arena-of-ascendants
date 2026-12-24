extends RefCounted
## Console admin (chat): /admin ajuda|status|gold <n>|loja|amigos
## So o criador (data/adm.json via progress.is_adm) e logado online quando
## o Supabase esta configurado; sem isso o comando e recusado sem vazar nada.
const CRIADOR := ["Christopher", "Saint"]

static func eh_criador(nome: String) -> bool:
	return nome.strip_edges() in CRIADOR

static func executar(texto: String, nome: String, logado_online: bool, supabase_configurado: bool) -> Dictionary:
	var t := texto.strip_edges()
	if not t.to_lower().begins_with("/admin"):
		return {"tratado": false}
	if not eh_criador(nome) or (supabase_configurado and not logado_online):
		return {"tratado": true, "resposta": "comando indisponivel", "acao": ""}
	var partes := t.split(" ", false)
	var cmd := str(partes[1]).to_lower() if partes.size() > 1 else "ajuda"
	match cmd:
		"ajuda":
			return {"tratado": true, "acao": "", "resposta": "/admin status | gold <n> | loja | amigos"}
		"status":
			return {"tratado": true, "acao": "status", "resposta": ""}
		"gold":
			var n := int(partes[2]) if partes.size() > 2 and str(partes[2]).is_valid_int() else 0
			if n == 0 or absi(n) > 100000:
				return {"tratado": true, "acao": "", "resposta": "uso: /admin gold <n> (max 100000)"}
			return {"tratado": true, "acao": "gold", "valor": n, "resposta": ""}
		"loja":
			return {"tratado": true, "acao": "loja", "resposta": "loja fechada: cobranca desligada (data/pagamento.json ligado=false)"}
		"amigos":
			return {"tratado": true, "acao": "amigos", "resposta": ""}
	return {"tratado": true, "acao": "", "resposta": "comando admin desconhecido; /admin ajuda"}
