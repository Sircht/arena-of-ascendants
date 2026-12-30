extends RefCounted
# CÓDIGOS PROMOCIONAIS: manda o código digitado para o servidor e põe na conta o que ele devolver.
# Quem decide se o código vale é o banco (supabase/codigos_promocionais.sql, função resgatar_codigo).
# Aqui não existe lista de códigos, hash nem regra de prêmio. Guia: docs/CODIGOS_PROMOCIONAIS.md.
#
# O servidor grava o prêmio na conta online e devolve um recibo ("entrega"). O jogo põe o mesmo
# prêmio no perfil aberto e anota o recibo em prof["entregas_codigo"]: recibo anotado nunca paga de novo.

const COL := preload("res://nucleo/colecao.gd")
const MERC := preload("res://nucleo/mercado.gd")

static var ocupado := false          # esperando o servidor
static var _pedido := ""             # número do pedido em aberto (repetido se a rede cair)
static var _pedido_codigo := ""      # código do pedido em aberto, só na memória


static func limpar() -> void:
	ocupado = false
	_pedido = ""
	_pedido_codigo = ""


## Resgata. Devolve {"ok", "motivo", "recompensa", "ate"}. motivo: invalido, ja_seu, bloqueado,
## sem_sessao_salva, sessao_vencida, conta_diferente, sessao, indisponivel, rede ou erro.
## ate: quando o bloqueio acaba (Time.get_ticks_msec).
static func resgatar(g, texto: String) -> Dictionary:
	var codigo := texto.strip_edges()
	if ocupado or codigo == "":
		return _nao("")
	if g.supabase == null:
		return _nao("indisponivel")
	if not g.supabase.logado_online():
		# entrou pelo "Lembrar de mim" ou a sessão ainda não retomou: tenta ligar a conta
		# online agora (Supabase Auth, sem servidor dedicado) antes de recusar o resgate
		ocupado = true
		var tentativa: Dictionary = await g.supabase.tentar_sessao_online(g.acc_name)
		ocupado = false
		if not tentativa.get("ok", false):
			return _nao(str(tentativa.get("motivo", "sem_sessao_salva")))
	if codigo != _pedido_codigo:
		_pedido = uuid()
		_pedido_codigo = codigo
	ocupado = true
	var conta: String = g.acc_name
	var r: Dictionary = await g.supabase.codigo_resgatar(codigo, _pedido)
	ocupado = false
	if conta != g.acc_name:
		limpar()
		return _nao("")      # trocou de conta na espera: o recibo é reposto quando ela entrar de novo
	var http := int(r.get("codigo", 0))
	var d: Variant = r.get("dados")
	# sem resposta certa o pedido continua em aberto: tentar de novo não gasta nem paga em dobro
	if http == 0:
		return _nao("rede")
	if http == 404:
		return _nao("indisponivel")
	if http in [401, 403]:
		return _nao("sessao")
	if http < 200 or http >= 300 or not d is Dictionary or not d.has("ok"):
		return _nao("erro")
	if not d["ok"]:
		limpar()
		if str(d.get("motivo", "")) == "ja_seu":
			await repor(g)   # já é desta conta: confere se o prêmio está mesmo aqui
		var n := _nao(str(d.get("motivo", "erro")))
		n["ate"] = Time.get_ticks_msec() + int(d.get("espera_s", 0)) * 1000
		return n
	if str(d.get("entrega", "")) == "" or not d.get("recompensa") is Dictionary:
		return _nao("erro")
	limpar()
	if aplicar(g.prof, str(d["entrega"]), d["recompensa"]):
		gravar(g, int(d.get("versao", 0)))
	return {"ok": true, "motivo": "", "recompensa": d["recompensa"], "ate": 0}


## Confere os recibos da conta no servidor e põe o que faltar neste PC (o jogo fechou no meio do
## resgate, ou o progresso daqui era mais velho). Devolve quantos entraram.
static func repor(g) -> int:
	if g.supabase == null:
		return 0
	if not g.supabase.logado_online():
		var tentativa: Dictionary = await g.supabase.tentar_sessao_online(g.acc_name)
		if not tentativa.get("ok", false):
			return 0
	var conta: String = g.acc_name
	var r: Dictionary = await g.supabase.codigo_entregas()
	if conta != g.acc_name or int(r.get("codigo", 0)) != 200 or not r.get("dados") is Array:
		return 0
	var n := 0
	for e in r["dados"]:
		if e is Dictionary and e.get("recompensa") is Dictionary and aplicar(g.prof, str(e.get("entrega", "")), e["recompensa"]):
			n += 1
	if n > 0:
		gravar(g, 0)
	return n


## Põe o prêmio no perfil. false se o recibo já tinha entrado.
static func aplicar(prof: Dictionary, entrega: String, rec: Dictionary) -> bool:
	if not prof.get("entregas_codigo") is Array:
		prof["entregas_codigo"] = []
	if entrega == "" or entrega in prof["entregas_codigo"]:
		return false
	prof["entregas_codigo"].append(entrega)
	prof["gold"] = int(prof.get("gold", 0)) + maxi(0, int(rec.get("ouro", 0)))
	for id in rec.get("colecao", []):
		if not str(id) in COL.compras(prof):
			COL.compras(prof).append(str(id))
	for id in rec.get("mercado", []):
		MERC.add_item(prof, str(id), 1)
	return true


# também usado por nucleo/loja_gold.gd: salva no PC, sobe para a conta e avisa a sala. versao: a que o servidor deixou depois de entregar
static func gravar(g, versao: int) -> void:
	COL.garantir_numero_pioneiro(g.prof, g.acc_name)
	var titulo := ""
	if g.accounts != null and g.acc_name != "":
		g.accounts.save_profile(g.acc_name, g.prof)
		titulo = g.accounts.get_title(g.acc_name)
	if versao > 0 and versao == int(g.supabase.perfil.get("versao", 0)) + 1:
		g.supabase.perfil["versao"] = versao
	g.supabase.salvar_progresso(g.prof.duplicate(true), titulo)
	if g.net != null and g.net.role != "":
		g.net.avisar_visual()
	g.queue_redraw()


static func _nao(motivo: String) -> Dictionary:
	return {"ok": false, "motivo": motivo, "recompensa": {}, "ate": 0}


static func uuid() -> String:
	var b := Crypto.new().generate_random_bytes(16)
	b[6] = (b[6] & 0x0f) | 0x40
	b[8] = (b[8] & 0x3f) | 0x80
	var h := b.hex_encode()
	return "-".join([h.substr(0, 8), h.substr(8, 4), h.substr(12, 4), h.substr(16, 4), h.substr(20)])
