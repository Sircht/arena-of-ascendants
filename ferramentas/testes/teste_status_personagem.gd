extends RefCounted
# Status no personagem: prioridade, maximo de chips com selo, cores de
# familia, fracao de duracao e CC principal do HUD, tudo de
# data/status_personagem.json.


static func rodar(sim) -> Array:
	var problemas: Array = []
	var status = load("res://interface/status_personagem.gd")
	var cfg: Dictionary = status.cfg()
	if cfg.is_empty():
		return ["Status: falta data/status_personagem.json"]
	if int(cfg.get("max_visiveis", 0)) != 2:
		problemas.append("Status: max_visiveis deveria ser 2")
	var fam: Dictionary = cfg.get("familias", {})
	if str(fam.get("duro", "")) != "ffb020" or str(fam.get("lentidao", "")) != "35d5f2" \
			or str(fam.get("buff", "")) != "3ee66b":
		problemas.append("Status: familias duro ambar, lentidao ciano e buff verde")
	var m = sim.Fighter.new()
	m.hp = 500.0
	m.root = 1.2
	m.slow = 2.0
	m.buff_vel_t = 5.0
	m.blk_t = 0.2
	status.registrar(m, "root", 2.4)
	status.registrar(m, "slow", 2.0)
	status.registrar(m, "aceleracao", 10.0)
	status.registrar(m, "contra", 0.25)
	var v: Dictionary = status.visiveis(m)
	if v["chips"].size() != 2 or int(v["extras"]) != 2:
		problemas.append("Status: 4 ativos deveriam virar 2 chips mais selo +2")
	if str(v["chips"][0]["rotulo"]) != "ENRAIZADO" or str(v["chips"][1]["rotulo"]) != "LENTIDÃO":
		problemas.append("Status: prioridade deveria mostrar enraizado e lentidao")
	if absf(float(v["chips"][0]["fracao"]) - 0.5) > 0.01:
		problemas.append("Status: fracao do enraizado deveria ser metade")
	if float(v["chips"][0]["flash"]) <= 0.0:
		problemas.append("Status: aplicar deveria disparar flash do chip")
	var cc: Dictionary = status.cc_principal(m)
	if str(cc.get("id", "")) != "root" or int(ceilf(float(cc.get("restante", 0.0)))) != 2:
		problemas.append("Status: CC principal do HUD deveria ser enraizado com numero")
	m.root = 0.0
	m.slow = 0.0
	var v2: Dictionary = status.visiveis(m)
	if str(v2["chips"][0]["rotulo"]) != "CONTRA-ATAQUE" \
			or str(v2["chips"][1]["rotulo"]) != "ACELERAÇÃO":
		problemas.append("Status: buffs contra-ataque e aceleracao deveriam aparecer")
	if str(sim.net.VERSION) != "aoa-lan-15":
		problemas.append("Status: VERSION da rede deveria ser aoa-lan-15 (status no snapshot)")
	return problemas
