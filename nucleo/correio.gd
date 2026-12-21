class_name Correio
extends RefCounted

const CFG := "res://data/correio.json"
const SUPA := "res://data/supabase.json"

static func cfg() -> Dictionary:
	var f := FileAccess.open(CFG, FileAccess.READ)
	return JSON.parse_string(f.get_as_text()) if f else {}

static func supa() -> Dictionary:
	var f := FileAccess.open(SUPA, FileAccess.READ)
	return JSON.parse_string(f.get_as_text()) if f else {}

static func url_lista() -> String:
	return str(supa().get("url","")) + "/rest/v1/correio?select=id,titulo,corpo,recompensas,lido,resgatado_em,expira_em,criado_em&order=criado_em.desc"

static func url_resgatar() -> String:
	return str(supa().get("url","")) + "/rest/v1/rpc/resgatar_correio"

static func cabecalhos(token: String) -> PackedStringArray:
	var chave := str(supa().get("chave_publica",""))
	return PackedStringArray(["apikey: " + chave, "Authorization: Bearer " + token, "Content-Type: application/json"])

static func aplicar_recompensas(prof: Dictionary, id_msg: String, recompensas: Dictionary) -> Dictionary:
	var feitos: Array = prof.get("correio_resgatados", [])
	if id_msg in feitos:
		return {"ok": false, "motivo": "ja_resgatado"}
	feitos.append(id_msg)
	prof["correio_resgatados"] = feitos
	prof["moedas"] = int(prof.get("moedas", 0)) + int(recompensas.get("moedas", 0))
	for campo in ["itens", "skins", "titulos"]:
		var atuais: Array = prof.get(campo, [])
		for item in recompensas.get(campo, []):
			if item not in atuais:
				atuais.append(item)
		prof[campo] = atuais
	return {"ok": true, "moedas": int(recompensas.get("moedas", 0))}
