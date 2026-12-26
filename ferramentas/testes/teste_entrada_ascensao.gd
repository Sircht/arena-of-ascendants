extends RefCounted
## Trava: Ascensao solo contra bots entra na partida (elenco esperado, nao P vazio no loading), selecao com 10 herois incluindo Aion, rodada padrao de 120s.
static func rodar(sim) -> Array:
	var erros: Array = []
	if load("res://herois/herois.gd").LISTA.size() != 10:
		erros.append("selecao deveria ter 10 herois, tem %d" % load("res://herois/herois.gd").LISTA.size())
	if not load("res://herois/herois.gd").LISTA.has("aion"):
		erros.append("Aion fora da selecao")
	if int(sim.ccfg("segundos_por_rodada", 0)) != 120:
		erros.append("rodada padrao deveria ser 120s")
	var texto := FileAccess.get_file_as_string("res://arena3d/jogo_base.gd")
	if texto.contains("sim.P.is_empty() and _rede.is_empty()"):
		erros.append("validacao de spawn bloqueia solo antes do versus")
	if not texto.contains("bau3d.preparar(Callable(self, \"_mundo\"), sim.ccfg"):
		erros.append("bau3d.preparar sem raio/tempo dos dados")
	return erros
