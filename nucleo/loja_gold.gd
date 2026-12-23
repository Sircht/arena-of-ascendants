extends RefCounted
# LOJA DE GOLD: mostra o saldo e pede a compra ao servidor (supabase/loja_gold.sql).
# O saldo aqui é só uma cópia para desenhar: mudar este valor não compra nada, porque quem cobra e
# entrega é o banco. Gold nunca entra em prof (o progresso é gravado pelo jogo). Guia: docs/LOJA_GOLD.md.
#
# A entrega usa o mesmo recibo dos códigos promocionais (nucleo/codigos.gd): cada recibo entra uma vez.

const COD := preload("res://nucleo/codigos.gd")
const ARQ := "res://data/loja_gold.json"

static var _cfg := {}
static var estado := "parado"        # parado, carregando, ok, sem_conta, indisponivel, rede ou erro
static var saldo := 0
static var ocupado := false          # compra esperando o servidor
static var _servidor := {}           # última resposta de loja_gold_ver
static var _conta := ""
static var _pedido := ""             # número do pedido em aberto (repetido se a rede cair)
static var _pedido_conjunto := ""


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(ARQ))
		_cfg = d if d is Dictionary else {}
	return _cfg


static func limpar() -> void:
	estado = "parado"
	saldo = 0
	ocupado = false
	_servidor = {}
	_pedido = ""
	_pedido_conjunto = ""


# ---------------------------------------------------------------- vitrine
## Conjuntos à venda. Com o servidor, valem o preço e os itens dele; sem ele, os do arquivo.
static func conjuntos() -> Array:
	if estado != "ok":
		return cfg().get("conjuntos", [])
	var out: Array = []
	for s in _servidor.get("conjuntos", []):
		for c in cfg().get("conjuntos", []):
			if c["id"] == s["id"]:      # conjunto que esta versão do jogo não conhece não aparece
				out.append(c.merged(s, true))
	return out


static func pacotes() -> Array:
	return _servidor.get("pacotes", []) if estado == "ok" else cfg().get("pacotes", [])


static func tem_item(prof: Dictionary, id: String) -> bool:
	return id in prof.get("colecao", []) or id in prof.get("owned", []) or int(prof.get("inv", {}).get(id, 0)) > 0


static func itens(c: Dictionary) -> Array:
	return c["recompensa"].get("colecao", []) + c["recompensa"].get("mercado", [])


static func quantos_tem(prof: Dictionary, c: Dictionary) -> int:
	return itens(c).filter(func(id): return tem_item(prof, str(id))).size()


static func possui(prof: Dictionary, c: Dictionary) -> bool:
	return quantos_tem(prof, c) == itens(c).size() or (estado == "ok"
		and _servidor.get("entregas", []).any(func(e): return e["conjunto"] == c["id"]))


# ---------------------------------------------------------------- servidor
## Relê saldo, preços e recibos. Conjunto comprado que não chegou neste PC entra aqui.
static func carregar(g) -> void:
	if _conta != g.acc_name:
		limpar()
		_conta = g.acc_name
	if g.supabase == null or not g.supabase.logado_online():
		limpar()
		estado = "sem_conta"
		return
	if estado == "carregando" or ocupado:
		return
	if estado != "ok":
		estado = "carregando"
	var conta: String = g.acc_name
	var r: Dictionary = await g.supabase.loja_gold_ver()
	if conta != g.acc_name:
		return
	var d: Variant = r.get("dados")
	if int(r.get("codigo", 0)) != 200 or not d is Dictionary or not d.has("saldo"):
		var http := int(r.get("codigo", 0))
		estado = "rede" if http == 0 else ("indisponivel" if http == 404 else "erro")
		g.queue_redraw()
		return
	_servidor = d
	saldo = int(d["saldo"])
	estado = "ok"
	var novos := 0
	for e in d.get("entregas", []):
		novos += int(COD.aplicar(g.prof, str(e["entrega"]), e["recompensa"]))
	if novos > 0:
		COD.gravar(g, 0)
	g.queue_redraw()


## Compra um conjunto pelo preço mostrado. Devolve {"ok", "motivo"}; motivo vazio = nada a dizer.
static func comprar(g, c: Dictionary) -> Dictionary:
	if ocupado:
		return _nao("")
	if g.supabase == null or not g.supabase.logado_online():
		return _nao("sem_conta")
	if str(c["id"]) != _pedido_conjunto:
		_pedido = COD.uuid()
		_pedido_conjunto = str(c["id"])
	ocupado = true
	var conta: String = g.acc_name
	var r: Dictionary = await g.supabase.loja_gold_comprar(_pedido_conjunto, int(c["preco"]), _pedido)
	if conta != g.acc_name:
		return _nao("")      # trocou de conta na espera: o recibo é reposto quando ela entrar de novo
	ocupado = false
	var http := int(r.get("codigo", 0))
	var d: Variant = r.get("dados")
	# sem resposta certa o pedido continua em aberto: tentar de novo repete o mesmo e não cobra em dobro
	if http == 0:
		return _nao("rede")
	if http == 404:
		return _nao("indisponivel")
	if http in [401, 403]:
		return _nao("sessao")
	if http < 200 or http >= 300 or not d is Dictionary or not d.has("ok"):
		return _nao("erro")
	if d["ok"] and (str(d.get("entrega", "")) == "" or not d.get("recompensa") is Dictionary):
		return _nao("erro")
	_pedido = ""
	_pedido_conjunto = ""
	if not d["ok"]:
		await carregar(g)    # preço, saldo ou recibos mudaram: mostra os de agora
		return _nao(str(d.get("motivo", "erro")))
	saldo = int(d.get("saldo", saldo))
	_servidor.get_or_add("entregas", []).append({"entrega": d["entrega"], "conjunto": c["id"], "recompensa": d["recompensa"]})
	if COD.aplicar(g.prof, str(d["entrega"]), d["recompensa"]):
		COD.gravar(g, int(d.get("versao", 0)))
	return {"ok": true, "motivo": ""}


## A venda em dinheiro está ligada para esta conta? Quem diz é o servidor.
static func vende() -> bool:
	return estado == "ok" and _servidor.get("vende_gold", false) == true


## Pede um Pix do pacote. {"ok", "motivo"} e, se deu certo, "codigo", "qr", "gold" e "centavos".
static func pedir_pix(g, pacote: String, maior: bool) -> Dictionary:
	if g.supabase == null or not g.supabase.logado_online():
		return _nao("sessao")
	var r: Dictionary = await g.supabase.gold_pix(pacote, maior)
	var http := int(r.get("codigo", 0))
	var d: Variant = r.get("dados")
	if http == 0:
		return _nao("rede")
	if http == 401:
		return _nao("sessao")
	if http != 200 or not d is Dictionary or not d.has("ok") or (d["ok"] and str(d.get("codigo", "")) == ""):
		return _nao("erro")
	if not d["ok"]:
		var motivo := str(d.get("motivo", ""))
		return _nao(motivo if motivo in ["fechada", "muitos", "provedor"] else "erro")
	return d.merged({"motivo": "", "qr": ""})


static func _nao(motivo: String) -> Dictionary:
	return {"ok": false, "motivo": motivo}
