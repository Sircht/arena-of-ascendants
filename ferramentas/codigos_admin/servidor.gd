extends Node
# Conversa da ferramenta admin com o Supabase. A chave secreta fica só na memória desta janela:
# nunca é gravada em arquivo nem escrita no log. O jogo não usa este arquivo e o instalador o deixa de fora.

const VARIAVEL := "ARENA_SUPABASE_CHAVE_SECRETA"     # opcional: variável de ambiente do Windows com a chave
const SUPA := preload("res://nucleo/supabase_cliente.gd")

var base := ""
var chave := ""


func _init() -> void:
	base = str(SUPA._ler_config().get("url", "")).trim_suffix("/") + "/rest/v1"
	chave = OS.get_environment(VARIAVEL).strip_edges()


## Só a chave secreta serve aqui. A publishable, que vai no jogo, não tem permissão de admin.
static func chave_serve(c: String) -> bool:
	return c.begins_with("sb_secret_") or SUPA._jwt_papel(c) == "service_role"


func gerar(nome: String, premio: Dictionary, quantidade: int, expira_em: Variant) -> Dictionary:
	return await _rpc("codigos_admin_gerar", {"p_nome": nome, "p_recompensa": premio, "p_quantidade": quantidade, "p_expira_em": expira_em})

func lotes() -> Dictionary:
	return await _rpc("codigos_admin_lotes", {})

func listar(lote: String) -> Dictionary:
	return await _rpc("codigos_admin_listar", {"p_lote": lote})

func revogar(lote: String, numero: Variant = null) -> Dictionary:
	return await _rpc("codigos_admin_revogar", {"p_lote": lote, "p_numero": numero})


# {"erro": "" ou texto para a tela, "dados": resposta}
func _rpc(funcao: String, corpo: Dictionary) -> Dictionary:
	if not chave_serve(chave):
		return {"erro": "Cole a chave secreta do Supabase (sb_secret_...) e clique em Conectar.", "dados": null}
	var http := HTTPRequest.new()
	http.timeout = 20.0
	add_child(http)
	var cab := PackedStringArray(["apikey: " + chave, "Content-Type: application/json"])
	if not chave.begins_with("sb_secret_"):
		cab.append("Authorization: Bearer " + chave)      # chave antiga (service_role) é um token
	if http.request(base + "/rpc/" + funcao, cab, HTTPClient.METHOD_POST, JSON.stringify(corpo)) != OK:
		http.queue_free()
		return {"erro": "Não deu para abrir a conexão.", "dados": null}
	var r: Array = await http.request_completed
	http.queue_free()
	var js := JSON.new()
	var dados: Variant = js.data if js.parse((r[3] as PackedByteArray).get_string_from_utf8()) == OK else null
	var codigo := int(r[1])
	if codigo >= 200 and codigo < 300:
		return {"erro": "", "dados": dados}
	var msg := str(dados.get("message", "")) if dados is Dictionary else ""
	match codigo:
		0: msg = "Sem resposta do servidor. Se estava gerando, atualize a lista: um lote sem arquivo salvo deve ser revogado."
		401, 403: msg = "O Supabase recusou esta chave."
		404: msg = "O banco ainda não tem os códigos promocionais. Rode supabase/codigos_promocionais.sql no SQL Editor."
	return {"erro": msg if msg != "" else "O servidor respondeu com erro %d." % codigo, "dados": null}
