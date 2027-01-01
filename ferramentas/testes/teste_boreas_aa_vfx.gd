extends RefCounted
## Regressão visual do AA exclusivamente espectral, sem depender da simulação de dano.
const QUEDA := preload("res://assets/mag/efeitos/boreas_aa_queda.tscn")
const IMPACTO := preload("res://assets/mag/efeitos/boreas_aa_impacto.tscn")

static func rodar(pai: Node, atraso: float, fator_ritmo: float) -> Array:
	var erros: Array = []
	var falha := func(msg: String): erros.append("Boreas AA espectral: " + msg)
	for dur: float in [atraso, atraso * fator_ritmo]:
		for inimigo: bool in [false, true]:
			var queda = QUEDA.instantiate()
			var impacto = IMPACTO.instantiate()
			# A camada de VFX configura primeiro a equipe, depois coloca o nó na árvore.
			queda.inimigo(inimigo)
			impacto.inimigo(inimigo)
			pai.add_child(queda)
			pai.add_child(impacto)
			if queda._mat_chao.get_shader_parameter("inimigo") != inimigo or impacto._mat_chao.get_shader_parameter("inimigo") != inimigo:
				falha.call("cor de equipe incorreta")
			if queda._corpo.get_child(0).mesh != impacto._corpo.get_child(0).mesh:
				falha.call("malha da alma não foi compartilhada")
			if queda._particulas.instance_count != 9 or impacto._particulas.instance_count != 17 or impacto._spires.instance_count != 9:
				falha.call("quantidades de partículas mudaram")
			var n := queda.get_child_count()
			var n_impacto := impacto.get_child_count()
			for i in range(61):
				queda.andar(dur * float(i) / 60.0, dur, 0.0)
				impacto.andar(.48 * float(i) / 60.0, .48, 0.0)
				if not queda._corpo.transform.is_finite() or not impacto._corpo.transform.is_finite():
					falha.call("transformação da alma inválida")
					break
				for j in range(impacto._spires.instance_count):
					if not impacto._spires.get_instance_transform(j).is_finite():
						falha.call("transformação da lasca inválida")
						break
			if not is_equal_approx(queda._corpo.position.y, .18):
				falha.call("a alma não chegou no impacto ao fim da conjuração de %.3f s" % dur)
			if impacto._corpo.visible:
				falha.call("alma de impacto não se dissipou")
			if impacto._particulas_no.visible or impacto._spires_no.visible:
				falha.call("partículas não desapareceram no final")
			if n != queda.get_child_count() or n_impacto != impacto.get_child_count():
				falha.call("criou nós durante a animação")
			queda.free()
			impacto.free()
	return erros
