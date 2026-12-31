extends SceneTree
# Lutadores trocados ou removidos no meio do Dojo: continuam inteiros enquanto a sessão
# dura (armadilhas e efeitos ainda leem o dono antigo) e são liberados junto com o elenco.
const DOJO := preload("res://nucleo/dojo.gd")
const GOLPE := {"src": "b", "tipo_dano": "verdadeiro", "sem_escala": true, "snd": ""}

var falhas: Array = []


func _initialize() -> void:
	call_deferred("rodar")


func confere(ok: bool, texto: String) -> void:
	if not ok:
		falhas.append(texto)


func novo_dojo(cls := "war"):
	var jogo = load("res://main.gd").new()
	jogo.headless = true
	root.add_child(jogo)
	jogo.set_process(false)
	jogo.mode = "treino"
	jogo.match_vs = "treino"
	jogo.my_cls = cls
	jogo.dojo_inimigo_modo = "parado"
	jogo.start_training()
	return jogo


func vivos(refs: Array) -> int:
	return refs.filter(func(r): return r.get_ref() != null).size()


func ligar(a, b, agora: float) -> void:
	a.dmg_by[b] = agora
	b.dmg_by[a] = agora
	a.ai_tg = b
	b.ai_tg = a
	a.set_meta("aion_alvo", b)
	b.set_meta("an_preso", {"t": a})


# Cada troca fica numa função própria para nenhuma variável local segurar os lutadores.
func trocar(jogo, i: int) -> Array:
	var a = jogo.P[0]
	var b = DOJO.boneco_simulado(jogo)
	ligar(a, b, jogo.gtime)
	var refs := [weakref(a), weakref(b)]
	jogo.swap_hero("aion" if i % 2 == 0 else "war")
	DOJO.trazer(jogo, "ves" if i % 2 == 0 else "brom", "", false)
	return refs


func remover(jogo) -> Array:
	var refs := []
	for m in jogo.P:
		if m.dummy:
			ligar(jogo.P[0], m, jogo.gtime)
			refs.append(weakref(m))
	jogo.remove_dummies()
	return refs


func trocas(jogo) -> Array:
	var refs := []
	for i in range(20):
		refs.append_array(trocar(jogo, i))
	return refs


# Enquanto a sessão dura, nada muda para quem saiu nem para quem ficou.
func efeitos_ativos() -> void:
	var jogo = novo_dojo("arc")
	var refs := _efeitos(jogo)
	jogo.free()
	confere(vivos(refs) == 0, "efeitos ativos seguraram lutadores depois da sessão")


func _efeitos(jogo) -> Array:
	var dono = jogo.P[0]
	var alvo = DOJO.boneco_simulado(jogo)
	var palha = jogo.P.filter(func(o): return o.dummy and o.team != dono.team and not o.dojo_sim)[0]
	jogo.dmg(palha, 50.0, dono, GOLPE)
	var total: float = palha.dtotal
	alvo.set_meta("marca_teste", dono)
	dono.set_meta("estado_teste", 7)
	dono.gravion_marca_de = alvo
	jogo.traps.append({"o": dono, "x": alvo.x, "y": alvo.y, "t": 0.0, "dead": false, "arm": 0.0,
		"rad": 42.0, "dmg": 60.0, "root": 1.0})

	jogo.swap_hero("war")
	confere(jogo.P[0] != dono and jogo.P[0].cls == "war", "troca de herói não aconteceu")
	confere(dono.get_meta("estado_teste", 0) == 7 and dono.gravion_marca_de == alvo, "herói trocado perdeu estado durante a sessão")
	confere(alvo.get_meta("marca_teste", null) == dono, "quem ficou perdeu a referência ao herói trocado")
	confere(palha.dmg_by.has(dono) and palha.dtotal == total, "boneco perdeu o histórico de dano")
	jogo.step_traps()
	confere(jogo.traps.is_empty() and alvo.dtotal > 0.0 and alvo.dmg_by.has(dono), "armadilha do herói trocado não disparou")

	# Duelo com alguém que saiu: o próprio duelo encerra no passo seguinte.
	jogo.swap_hero("anthares")
	var rei = jogo.P[0]
	jogo.SK["anthares"].comecar_duelo(jogo, rei, alvo)
	DOJO.trazer(jogo, "brom", "", false)
	confere(rei.duelo_com == alvo and alvo.duelo_com == rei, "troca do simulador mexeu no duelo antes da hora")
	jogo.SK["anthares"].passo_duelo(jogo, rei)
	confere(rei.duelo_com == null, "duelo não acabou depois da troca")
	ligar(rei, alvo, jogo.gtime)
	return [weakref(dono), weakref(alvo), weakref(rei)]


# Luta de verdade com o elenco inteiro, para pegar referências que as skills criam sozinhas.
func lutar(jogo, cls: String, rival: String) -> Array:
	jogo.swap_hero(cls)
	DOJO.trazer(jogo, rival, "", false)
	var eu = jogo.P[0]
	var ele = DOJO.boneco_simulado(jogo)
	eu.x = ele.x - 70.0
	eu.y = ele.y
	eu.bot = true
	eu.ult = 100.0
	ele.ult = 100.0
	for i in range(150):
		jogo.tick(1.0 / 30.0)
	return [weakref(eu), weakref(ele)]


func rodar() -> void:
	seed(731)
	# Sair do Dojo libera a cena.
	var jogo = novo_dojo()
	var refs := trocas(jogo)
	jogo.free()
	var a := vivos(refs)
	print("Trocas no Dojo, ao sair: ", a, "/", refs.size())
	confere(refs.size() == 40 and a == 0, "trocas retidas ao sair")

	# Recomeçar o treino descarta o elenco com a simulação viva.
	jogo = novo_dojo()
	refs = trocas(jogo)
	refs.append_array(remover(jogo))
	jogo.start_training()
	a = vivos(refs)
	print("Trocas e remoção de bonecos, ao recomeçar: ", a, "/", refs.size())
	confere(refs.size() > 40 and a == 0, "lutadores retidos ao recomeçar")
	refs = remover(jogo)
	jogo.free()
	confere(not refs.is_empty() and vivos(refs) == 0, "bonecos removidos retidos ao sair")

	efeitos_ativos()

	jogo = novo_dojo()
	jogo.dojo_inimigo_modo = "lutando"
	jogo.tr_nocd = true
	refs = []
	var ordem: Array = jogo.ORDER
	for i in range(ordem.size()):
		refs.append_array(lutar(jogo, ordem[i], ordem[(i + 1) % ordem.size()]))
	jogo.free()
	a = vivos(refs)
	print("Luta real no Dojo, ao sair: ", a, "/", refs.size())
	confere(a == 0, "luta real reteve lutadores")

	for f in falhas:
		print("FALHA: ", f)
	quit(0 if falhas.is_empty() else 1)
