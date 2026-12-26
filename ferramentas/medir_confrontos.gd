extends SceneTree
# Mede herói contra herói (bot difícil dos dois lados) e imprime a vantagem de cada um, de -1 a 1.
# É daqui que sai o bloco "confrontos" de data/ia_bots.json: rode de novo quando o balance.json mudar bastante.
# Uso: godot --headless --path . -s res://ferramentas/medir_confrontos.gd -- lutas=12 parte=0 partes=4 [heroi=mori]
# "parte" e "partes" dividem os pares entre processos rodando ao mesmo tempo.

const PASSO := 1.0 / 30.0
const LIMITE_S := 60.0
var sim
var feito := false
var arg := {"lutas": "12", "parte": "0", "partes": "1"}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2:
			arg[kv[0]] = kv[1]
	sim = load("res://main.gd").new()
	sim.headless = true
	sim.auto_play = true
	sim.acc_name = "Medicao"
	root.add_child(sim)


func _process(_dt: float) -> bool:
	if feito:
		return true
	feito = true
	sim.set_process(false)
	seed(100 + int(arg["parte"]))
	var n := 0
	for i in range(sim.ORDER.size()):
		for j in range(i + 1, sim.ORDER.size()):
			if arg.has("heroi") and not arg["heroi"] in [sim.ORDER[i], sim.ORDER[j]]:
				continue   # heroi=mori mede só os pares dele
			n += 1
			if n % int(arg["partes"]) == int(arg["parte"]):
				_par(sim.ORDER[i], sim.ORDER[j])
	quit(0)
	return true


func _par(a: String, b: String) -> void:
	var soma := 0.0
	var lutas := int(arg["lutas"])
	for k in range(lutas):
		# metade das lutas com os lados trocados
		var troca := k % 2 == 1
		sim.mode = "1x1"
		sim.my_cls = b if troca else a
		sim.enemy_cls = a if troca else b
		sim.foe_cls = [sim.enemy_cls]
		sim.ally_cls = []
		sim.score = [0, 0]
		sim.team_kills = [0, 0]
		sim.match_t = 0.0
		sim.start_round()
		sim.state = "play"
		var r := 0.0
		for i in range(int(LIMITE_S / PASSO)):
			sim.P[0].ai_nivel = 2
			sim.P[1].ai_nivel = 2
			sim.tick(PASSO)
			if sim.P[0].hp <= 0.0 or sim.P[1].hp <= 0.0 or sim.state != "play":
				break
		# quem ficou de pé vale 1; sem queda, conta a diferença de vida
		var v0: float = sim.P[0].hp / sim.P[0].maxhp
		var v1: float = sim.P[1].hp / sim.P[1].maxhp
		r = 1.0 if v1 <= 0.0 and v0 > 0.0 else (-1.0 if v0 <= 0.0 and v1 > 0.0 else v0 - v1)
		soma += -r if troca else r
	print("PAR %s %s %.3f" % [a, b, soma / lutas])
