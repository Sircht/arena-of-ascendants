extends RefCounted
# Status sutil no personagem: prioridade, um único rótulo sem extras,
# cores de familia, fracao de duracao, CC do HUD e estilo sem fundo,
# tudo de data/status_personagem.json.


static func rodar(sim) -> Array:
	var problemas: Array = []
	var status = load("res://interface/status_personagem.gd")
	var cfg: Dictionary = status.cfg()
	if cfg.is_empty():
		return ["Status: falta data/status_personagem.json"]
	if int(cfg.get("max_visiveis", 0)) != 1:
		problemas.append("Status: max_visiveis deveria ser 1")
	var estilo: Dictionary = cfg.get("estilo_sutil", {})
	if not bool(estilo.get("sem_fundo", false)):
		problemas.append("Status: estilo deveria ser sem fundo e sem caixa")
	if float(estilo.get("barra_altura_px", 99.0)) != 2.0:
		problemas.append("Status: barra de duracao deveria ser de 2 px")
	var alpha := float(estilo.get("barra_alpha", 1.0))
	if alpha <= 0.0 or alpha >= 1.0:
		problemas.append("Status: barra de duracao deveria ser translucida")
	if float(estilo.get("sombra_alpha", 0.0)) <= 0.0:
		problemas.append("Status: palavra deveria ter sombra para ler sem fundo")
	if float(estilo.get("icone_largura_px", 0)) != 15.0 or int(estilo.get("rotulo_fonte", 0)) != 12:
		problemas.append("Status: ícone e texto da V1")
	var fam: Dictionary = cfg.get("familias", {})
	if str(fam.get("duro", "")) != "ffb020" or str(fam.get("lentidao", "")) != "35d5f2" \
			or str(fam.get("buff", "")) != "3ee66b":
		problemas.append("Status: familias duro ambar, lentidao ciano e buff verde")
	var m = sim.Fighter.new()
	m.hp = 500.0
	var ordem := ["stun", "frz", "root", "slow", "ferida", "fraqueza", "armor", "contra", "luz", "aceleracao"]
	for id in ordem:
		m.set(status.definicao(id).campo, 1.2)
	var esperadas := ["c58aff", "85e4ff", "d5dbe6", "d5dbe6", "ff687b", "ff687b", "f5f1dd", "ffc95c", "67e69b", "67e69b"]
	var hud: Array = status.hud_itens(m)
	if hud.size() != ordem.size():
		problemas.append("Status: HUD deve listar todos os ativos")
	else:
		for i in range(ordem.size()):
			var item: Dictionary = hud[i]
			if item.status.id != ordem[i] or item.icone != ordem[i] or item.col != Color.html(esperadas[i]):
				problemas.append("Status: ícone, cor ou ordem do HUD: " + ordem[i])
			if not status.ICONES_V1.has(ordem[i]):
				problemas.append("Status: símbolo faltando: " + ordem[i])
	# O cache por frame não deve interferir neste teste de estado sequencial.
	m.remove_meta("status_quadro")
	status.registrar(m, "root", 2.4)
	for id in ordem:
		var v: Dictionary = status.visiveis(m)
		if v.chips.size() != 1 or v.chips[0].id != id or v.has("extras"):
			problemas.append("Status: prioridade incorreta para " + id)
		elif id == "root":
			var cc: Dictionary = status.cc_principal(m)
			if cc.rotulo != "PRESO" or not is_equal_approx(cc.fracao, 0.5) or cc.flash <= 0:
				problemas.append("Status: nome, tempo ou brilho do PRESO")
		elif id in ["luz", "aceleracao"]:
			if status.texto_placa(v.chips[0], "Atlas") != "Atlas":
				problemas.append("Status: bônus deve manter o nome")
		elif status.texto_placa(v.chips[0], "Atlas") != v.chips[0].rotulo:
			problemas.append("Status: rótulo deve substituir o nome")
		m.set(status.definicao(id).campo, 0.0)
	m.armor = 0.25
	if not status.ativos(m).is_empty():
		problemas.append("Status: armadura breve com nome")
	m.armor = 0.0
	status.registrar(m, "slow", 5.0)
	m.slow = 0.0
	status.registrar(m, "slow", 0.5)
	m.slow = 0.5
	if status.ativos(m)[0].fracao != 1.0:
		problemas.append("Status: lentidão curta não começou cheia")
	m.status_flash.slow = 0.0
	m.slow = 0.1
	status.registrar(m, "slow", 0.3)
	if m.status_total.slow != 0.3 or m.status_flash.slow != 0.0:
		problemas.append("Status: renovação não deve piscar")
	var antes = sim.P
	var eu = sim.Fighter.new()
	eu.hp = 100.0
	eu.team = 0
	m.team = 1
	m.invis_t = 1.0
	sim.P = [eu, m]
	if status.visivel(sim, m):
		problemas.append("Status: invisível exposto ao inimigo")
	m.invis_t = 0.0
	m.duelo_com = sim.Fighter.new()
	if status.visivel(sim, m):
		problemas.append("Status: outro plano do duelo")
	m.duelo_com = null
	m.hp = 0.0
	if status.visivel(sim, m) or not status.ativos(m).is_empty():
		problemas.append("Status: herói caído")
	sim.P = antes
	if str(sim.net.VERSION) != "aoa-lan-34":
		problemas.append("Status: VERSION da rede deveria ser aoa-lan-34 (ALT + skill, Aurelia, passivas, Mori, skin da marca e Sirius no snapshot)")
	return problemas
