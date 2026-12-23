extends RefCounted
# PAGAMENTO DO GOLD: única porta entre a loja e quem cobra. A loja só usa ligado() e a janela
# interface/hub/painel_pagamento.gd; trocar ou tirar o meio de pagamento é em data/pagamento.json.
# Aqui não há preço, senha nem crédito: quem cobra e credita é o servidor (supabase/functions/pagamento).
# Guia: docs/PAGAMENTO.md.

const GOLD := preload("res://nucleo/loja_gold.gd")
const ARQ := "res://data/pagamento.json"

static var _cfg := {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(ARQ))
		_cfg = d if d is Dictionary else {"ligado": false}
	return _cfg


## Dá para comprar Gold agora? Precisa do jogo E do servidor ligados.
static func ligado() -> bool:
	return cfg().get("ligado", false) == true and GOLD.vende()


## Pede a cobrança de um pacote. {"ok", "motivo"} e, se deu certo, "link", "gold" e "centavos".
static func pedir(g, pacote: String, maior: bool) -> Dictionary:
	if not ligado():
		return _nao("fechada")
	if g.supabase == null or not g.supabase.logado_online():
		return _nao("sessao")
	var r: Dictionary = await g.supabase.pagamento_pedir(str(cfg()["meio"]), pacote, maior)
	var http := int(r.get("codigo", 0))
	var d: Variant = r.get("dados")
	if http == 0:
		return _nao("rede")
	if http == 401:
		return _nao("sessao")
	if http != 200 or not d is Dictionary or not d.has("ok"):
		return _nao("erro")
	if not d["ok"]:
		var motivo := str(d.get("motivo", ""))
		return _nao(motivo if motivo in ["fechada", "muitos", "provedor"] else "erro")
	if not link_certo(str(d.get("link", ""))):
		return _nao("erro")
	return d.merged({"motivo": ""})


## O jogo só abre no navegador os endereços da lista de data/pagamento.json.
static func link_certo(link: String) -> bool:
	return cfg().get("links", []).any(func(inicio): return link.begins_with(str(inicio)))


static func _nao(motivo: String) -> Dictionary:
	return {"ok": false, "motivo": motivo}
