extends SceneTree
# Verifica a destruição real, sem depender da contagem global de objetos do editor.
func _initialize() -> void:
	call_deferred("rodar")

func ligar(jogo) -> Array:
	var a = jogo.P[0]
	var b = jogo.P[1]
	a.ai_tg = b
	b.ai_tg = a
	a.dmg_by[b] = 1.0
	b.dmg_by[a] = 1.0
	a.duelo_com = b
	b.duelo_com = a
	a.push_list.append(b)
	b.nemesis = a
	# Metadados de skills também carregam referências, inclusive em contêineres.
	a.set_meta("aion_alvo", b)
	a.set_meta("aion_q_dash_acertou", [a, b])
	b.set_meta("an_preso", {"t": a})
	a.cd["p"] = 3.0
	a.kills = 2
	a.dmg_src["q"] = 47
	return [weakref(a), weakref(b)]

func rodar() -> void:
	var jogo = load("res://main.gd").new()
	jogo.headless = true
	root.add_child(jogo)
	jogo.set_process(false)
	jogo.mode = "1x1"
	jogo.my_cls = "war"
	jogo.enemy_cls = "arc"
	jogo.score = [1, 0]
	jogo.start_round()
	var refs := []
	var ok := true
	for i in range(20):
		refs.append_array(ligar(jogo))
		jogo.start_round()
		if jogo.P[0].cd.p != 3.0 or jogo.P[0].kills != 2 or jogo.P[0].dmg_src.get("q") != 47:
			ok = false
	refs.append_array(ligar(jogo))
	jogo.free()
	var vivos := refs.filter(func(r): return r.get_ref() != null).size()
	print("Lutadores retidos: ", vivos, "/", refs.size(), " | estatísticas e poção: ", ok)
	quit(0 if ok and vivos == 0 else 1)
