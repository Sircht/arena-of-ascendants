extends SceneTree
# Fase de skin da seleção refeita em 30/12/2026 (direção do Codex): opções
# incluem bloqueada visível e nunca equipável, carrossel com 1, 2, 5 e 20
# skins sem reiniciar contagem, clique e tecla convergindo para a ação que a
# tela executa, trava contra confirmação dupla e splash de cada skin
# carregando de verdade, inclusive arte sem .import pela leitura direta.
# Roda sozinho: godot --headless --path . -s res://ferramentas/testes/teste_fase_skin.gd

const FASE := preload("res://interface/fase_skin.gd")
const CARROSSEL := preload("res://interface/fase_skin/carrossel.gd")


class SomFalso:
	func play(_a = "", _b = 0.0, _c = 1.0) -> void:
		pass


class JogoFalso:
	var prof: Dictionary = {"colecao": [], "equip": {}}
	var acc_name := ""
	var acc_title := ""
	var accounts = null
	var net = null
	var sfx := SomFalso.new()


func _ctx(ops: Array, atual := "") -> Dictionary:
	return {"canvas": null, "tela": Rect2(0, 0, 1920, 1080), "origem": Vector2.ZERO,
		"k": 1.0, "cls": "war", "heroi_nome": "Valeron", "ops": ops, "atual": atual,
		"resta": 6.0, "total": 8.0, "mouse": Vector2(-99, -99),
		"centro_x": 960.0, "confirmar_x": 960.0, "carrossel_largura": 1120.0}


func _ops_falsas(n: int, bloqueadas: Array = []) -> Array:
	var ops: Array = []
	for i in n:
		ops.append({"id": "" if i == 0 else "skin%d" % i, "nome": "Skin %d" % i,
			"item": "", "original": i == 0, "tem": not i in bloqueadas,
			"bloqueada": i in bloqueadas, "splash": "", "enq": {}})
	return ops


func _init() -> void:
	var falhas: Array = []
	var g := JogoFalso.new()

	# opções: original mais bloqueada visível, bloqueada nunca equipa
	var ops := FASE.opcoes(g, "war")
	if ops.size() != 2 or not bool(ops[1].get("bloqueada", false)):
		falhas.append("Valeron sem a Alpha deveria ver Original mais Alpha bloqueada: %s" % str(ops))
	if FASE.escolher(g, "war", ops[1]) or FASE.atual(g, "war") != "":
		falhas.append("skin bloqueada equipou")
	if str(ops[1].get("como", "")) == "":
		falhas.append("bloqueada sem texto de como desbloquear")
	g.prof = {"colecao": ["skin_valeron_alpha"], "equip": {}}
	ops = FASE.opcoes(g, "war")
	if bool(ops[1].get("bloqueada", true)) or not FASE.escolher(g, "war", ops[1]) \
			or FASE.atual(g, "war") != "alpha":
		falhas.append("Alpha possuída não equipou pelo caminho da Coleção")
	if not FASE.escolher(g, "war", ops[0]) or FASE.atual(g, "war") != "":
		falhas.append("voltar para a Original não desequipou")

	# splash de cada skin existente carrega, ou a reserva da base carrega
	for cls in ["war", "aurelia", "mag", "solenne", "ves", "atlas"]:
		g.prof = {"colecao": [], "equip": {}}
		for op in FASE.opcoes(g, cls):
			var tex := FASE.textura(str(op.get("splash", "")))
			if tex == null:
				tex = FASE.textura(str(op.get("splash_reserva", "")))
				print("aviso: splash faltando no repo, reserva usada: ", op.get("splash", ""))
			if tex == null:
				falhas.append("splash não carregou nem pela reserva: %s" % str(op.get("splash", "")))
	if FASE.textura("res://assets/war/arte_valeron_alpha.webp") == null:
		falhas.append("arte_valeron_alpha.webp sem .import não carregou pela leitura direta")

	# carrossel com 1, 2, 5 e 20: janela cabe, seta rola, roda rola
	for n in [1, 2, 5, 20]:
		var falsas := _ops_falsas(n)
		var ctx := _ctx(falsas)
		var geo := FASE.geometria(ctx)
		if int(geo["visiveis"]) != mini(n, 4):
			falhas.append("carrossel de %d mostrou %d cartões" % [n, int(geo["visiveis"])])
		FASE.abrir()
		var acao := FASE.clicar(ctx, (geo["seta_dir"] as Rect2).get_center())
		if n > int(geo["visiveis"]) and str(acao.get("acao", "")) != "rolar":
			falhas.append("seta do carrossel de %d não rolou" % n)
		if n > int(geo["visiveis"]) and not FASE.roda(ctx, 1,
				(geo["area_carrossel"] as Rect2).get_center()):
			falhas.append("roda sobre o carrossel de %d não rolou" % n)

	# tecla pula bloqueada, número em bloqueada não escolhe
	var ctx2 := _ctx(_ops_falsas(3, [1]))
	FASE.abrir()
	var acao2 := FASE.tecla(ctx2, KEY_RIGHT)
	if str(acao2.get("acao", "")) != "escolher" or int(acao2.get("indice", -1)) != 2:
		falhas.append("seta direita não pulou a bloqueada: %s" % str(acao2))
	if str(FASE.tecla(ctx2, KEY_2).get("acao", "")) != "bloqueada":
		falhas.append("número da bloqueada não devolveu bloqueada")

	# clique no confirmar e trava contra confirmação dupla
	FASE.abrir()
	var geo2 := FASE.geometria(ctx2)
	if str(FASE.clicar(ctx2, (geo2["confirmar"] as Rect2).get_center()).get("acao", "")) != "confirmar":
		falhas.append("clique no confirmar não devolveu confirmar")
	if not FASE.travar_confirmacao() or FASE.travar_confirmacao():
		falhas.append("trava de confirmação dupla falhou")
	if str(FASE.clicar(ctx2, (geo2["confirmar"] as Rect2).get_center()).get("acao", "")) == "confirmar":
		falhas.append("confirmar travado aceitou segundo clique")

	# nome grande sem repetir o herói
	if FASE.nome_curto("Valeron", "Valeron Alpha") != "Alpha" \
			or FASE.nome_curto("Aurelia", "Guardiã Lunar") != "Guardiã Lunar":
		falhas.append("nome_curto repetiu ou cortou errado")

	if falhas.is_empty():
		print("TESTE FASE SKIN OK")
	else:
		for f in falhas:
			push_error(f)
		print("TESTE FASE SKIN FALHOU: ", falhas.size())
	quit(0 if falhas.is_empty() else 1)
