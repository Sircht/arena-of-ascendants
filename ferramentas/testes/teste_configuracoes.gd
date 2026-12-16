extends RefCounted
# Configurações em abas: cada controle uma vez só, Mouse no WASD padrão 0
# e qualidade de vídeo entre baixa, média e alta.
static func rodar(sim) -> Array:
	var problemas: Array = []
	var up = load("res://interface/ui_pause.gd")
	var ids: Array = []
	for a in up.ABAS:
		ids.append(a[0])
	if ids != ["controles", "som", "video", "jogo", "acessibilidade", "conta"]:
		problemas.append("Configurações: abas fora da ordem combinada")
	var vistas := {}
	for aba in up.LINHAS:
		for l in up.LINHAS[aba]:
			if vistas.has(l[0]):
				problemas.append("Configurações: controle duplicado " + str(l[0]))
			vistas[l[0]] = aba
	if float(up.DEFAULTS["mouse_no_wasd"]) != 0.0:
		problemas.append("Configurações: Mouse no WASD padrão não é 0")
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/configuracoes.json"))
	if not d is Dictionary or float(d["padroes"]["mouse_no_wasd"]) != 0.0:
		problemas.append("Configurações: data/configuracoes.json sem padrão 0")
	var antes: String = up.aba
	up.press(sim, "aba_som")
	if up.aba != "som":
		problemas.append("Configurações: aba Som não abriu")
	up.aba = antes
	return problemas
