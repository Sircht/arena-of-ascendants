class_name Correio
extends RefCounted
# CORREIO: busca as cartas da conta no servidor (tabela public.correio do Supabase), marca como
# lida e resgata uma vez só. Quem decide se pode resgatar é o servidor (rpc resgatar_correio).
# Aqui só guarda o estado para a tela (interface/hub/painel_correio.gd) e põe o prêmio no
# inventário de verdade: ouro em prof["gold"] e itens em prof["colecao"] (nucleo/colecao.gd).
# Textos fixos de cartas oficiais: data/correio.json -> cartas.

const CFG := "res://data/correio.json"
const COL := preload("res://nucleo/colecao.gd")

# fase: "parado", "carregando", "pronto", "sem_conta" ou "erro"
static var fase := "parado"
static var mensagens: Array = []
static var resgatando := ""          # id da carta sendo resgatada agora
static var _conta := ""
static var _cfg := {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(CFG))
		_cfg = d if d is Dictionary else {}
	return _cfg


# ---------------------------------------------------------------- servidor
## Relê a caixa. As cartas que já estavam na tela continuam nela enquanto a resposta não chega.
static func carregar(g) -> void:
	if _conta != g.acc_name:
		_conta = g.acc_name
		mensagens = []
		fase = "parado"
	if g.supabase == null or not g.supabase.logado_online():
		mensagens = []
		fase = "sem_conta"
		return
	if fase == "carregando":
		return
	fase = "carregando"
	var pedido := _conta
	var r: Dictionary = await g.supabase.correio_listar()
	if pedido != _conta:
		return   # trocou de conta enquanto esperava
	if not _ok(r) or not r.get("dados") is Array:
		fase = "erro"
	else:
		mensagens = (r["dados"] as Array).filter(func(m): return m is Dictionary).slice(0, int(cfg().get("limite_caixa", 50)))
		fase = "pronto"
		if repor_resgatados(g.prof, mensagens):
			_salvar(g)
	g.queue_redraw()


## Abrir a carta marca como lida, aqui e no servidor. Se o servidor recusar, volta a não lida.
static func marcar_lida(g, id_msg: String) -> void:
	var m := por_id(id_msg)
	if m.is_empty() or bool(m.get("lido", false)):
		return
	m["lido"] = true
	var r: Dictionary = await g.supabase.correio_marcar_lido(id_msg)
	if not _ok(r):
		m["lido"] = false
	g.queue_redraw()


## Resgata uma vez. Devolve {"ok", "motivo"}: o prêmio só entra se o servidor confirmar.
static func resgatar(g, id_msg: String) -> Dictionary:
	var m := por_id(id_msg)
	if resgatando != "" or estado(m) != "disponivel":
		return {"ok": false, "motivo": estado(m)}
	resgatando = id_msg
	var r: Dictionary = await g.supabase.correio_resgatar(id_msg)
	resgatando = ""
	if not _ok(r):
		return {"ok": false, "motivo": "erro"}
	if not r.get("dados") is Dictionary:
		await carregar(g)   # servidor respondeu vazio: já resgatada ou vencida
		return {"ok": false, "motivo": estado(por_id(id_msg))}
	m["resgatado_em"] = Time.get_datetime_string_from_system(true)
	m["lido"] = true
	aplicar_recompensas(g.prof, id_msg, r["dados"])
	_salvar(g)
	g.queue_redraw()
	return {"ok": true, "motivo": ""}


static func _ok(r: Dictionary) -> bool:
	return int(r.get("codigo", 0)) >= 200 and int(r.get("codigo", 0)) < 300


static func _salvar(g) -> void:
	if g.accounts != null and g.acc_name != "":
		g.accounts.save_profile(g.acc_name, g.prof)
		# sobe para a conta: sem isto o próximo login trazia da nuvem o progresso sem o prêmio
		g.supabase.salvar_progresso(g.prof.duplicate(true), g.accounts.get_title(g.acc_name))


# ---------------------------------------------------------------- leitura para a tela
static func por_id(id_msg: String) -> Dictionary:
	for m in mensagens:
		if str(m.get("id", "")) == id_msg:
			return m
	return {}


static func _tem_data(m: Dictionary, campo: String) -> bool:
	return m.get(campo) != null and str(m[campo]) != ""


## "disponivel", "resgatada", "vencida" ou "sem_premio".
static func estado(m: Dictionary) -> String:
	if _tem_data(m, "resgatado_em"):
		return "resgatada"
	var rec: Variant = m.get("recompensas", {})
	if not rec is Dictionary or rec.is_empty():
		return "sem_premio"
	if _tem_data(m, "expira_em") and Time.get_unix_time_from_datetime_string(str(m["expira_em"]).left(19)) < Time.get_unix_time_from_system():
		return "vencida"
	return "disponivel"


static func nao_lidas(_g) -> int:
	return mensagens.filter(func(m): return not bool(m.get("lido", false))).size()


static func resgatavel(_g) -> bool:
	return mensagens.any(func(m): return estado(m) == "disponivel")


## Título e corpo da carta: carta oficial de data/correio.json quando o título ou o prêmio bate,
## senão o texto que veio do servidor.
static func carta(m: Dictionary) -> Dictionary:
	for c in cfg().get("cartas", {}).values():
		if str(m.get("titulo", "")) == str(c.get("titulo", "")) or m.get("recompensas", {}) == c.get("recompensas", null):
			return {"titulo": str(c["titulo"]), "corpo": str(c["corpo"])}
	return {"titulo": str(m.get("titulo", "")), "corpo": str(m.get("corpo", ""))}


# ---------------------------------------------------------------- inventário
static func _ids(recompensas: Dictionary) -> Array:
	var out: Array = []
	for campo in ["itens", "skins", "titulos"]:
		var v: Variant = recompensas.get(campo, [])
		if v is Array:
			out.append_array(v.map(func(x): return str(x)))
	return out


## Põe o prêmio na conta. A mesma carta nunca paga duas vezes (prof["correio_resgatados"]).
static func aplicar_recompensas(prof: Dictionary, id_msg: String, recompensas: Dictionary) -> Dictionary:
	var feitos: Array = prof.get("correio_resgatados", [])
	if id_msg in feitos:
		return {"ok": false, "motivo": "ja_resgatado"}
	feitos.append(id_msg)
	prof["correio_resgatados"] = feitos
	var ouro := maxi(0, int(recompensas.get("moedas", 0)))
	prof["gold"] = int(prof.get("gold", 0)) + ouro
	for id in _ids(recompensas):
		if not id in COL.compras(prof):
			COL.compras(prof).append(id)
	return {"ok": true, "ouro": ouro}


## Carta que o servidor diz resgatada mas cujo prêmio não está neste perfil (jogo fechou no meio, ou
## outro computador): repõe. O recibo (correio_resgatados) anda junto com o ouro no perfil, então o
## ouro só entra se o recibo faltar, e nunca duas vezes.
static func repor_resgatados(prof: Dictionary, lista: Array) -> bool:
	var mudou := false
	for m in lista:
		var rec: Variant = m.get("recompensas", {})
		if estado(m) != "resgatada" or not rec is Dictionary:
			continue
		if aplicar_recompensas(prof, str(m.get("id", "")), rec)["ok"]:
			mudou = true
		for id in _ids(rec):
			if not id in COL.compras(prof):
				COL.compras(prof).append(id)
				mudou = true
	return mudou
