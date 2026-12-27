extends RefCounted
# TELEMETRIA (Glitchless, addons/glitchless): desempenho (travadas, FPS), erros e os momentos do jogo
# (partidas, resultado, mercado, cidade). Modo anônimo: nada que identifique o jogador.
# Configuração em data/glitchless.json (token público do jogo). Sem token, não envia nada.
# Opt-in desligado por padrão. O jogador liga em ESC -> Configurações -> "Enviar dados anônimos".
# Builds de debug (rodando pelo editor) só enviam com --glitchless (project.godot: editor/run/main_run_args).

const MEDIDOR := preload("res://nucleo/medidor_quadro.gd")
const SERVICE := "arena-of-ascendants"


static func gl(g):
	return g.get_node_or_null("/root/Glitchless") if g != null and g.is_inside_tree() else null


static func cfg() -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/glitchless.json")) if FileAccess.file_exists("res://data/glitchless.json") else null
	return d if d is Dictionary else {}


static func start(g) -> void:
	var G = gl(g)
	if G == null:
		return
	var c := cfg()
	var token := str(c.get("client_token", ""))
	if token == "":
		return
	G.init(SERVICE, "", "prod", str(c.get("intake", "https://api.glitchless.gg")), {
		"client_token": token,
		"bug_reports": bool(c.get("bug_reports", false)),
		"properties": {"build": "pc"}})
	# a escolha do jogador nas configurações (o Glitchless também guarda a dele no aparelho)
	G.set_enabled(bool(g.settings.get("compartilhar", false)))


static func set_enabled(g, on: bool) -> void:
	var G = gl(g)
	if G != null:
		G.set_enabled(on)


static func ev(g, name: String, attrs = null) -> void:
	var G = gl(g)
	if G != null:
		G.track(name, attrs)


# faixa do nível da conta (nunca o nível exato nem o nome)
static func profile(g) -> void:
	var G = gl(g)
	if G == null or g.accounts == null or g.acc_name == "":
		return
	var lv: int = int(g.accounts.level_of(int(g.prof.get("xp", 0)))[0])
	var lo := (lv / 10) * 10
	G.set_properties({"level_band": "%d-%d" % [lo, lo + 9]})


## Este quadro entra na medida por parte? Só partida de verdade, em foco e com o envio anônimo ligado.
static func mede_quadro(g) -> bool:
	return g.state == "play" and g.mode != "treino" and not g.headless and bool(g.settings.get("compartilhar", false)) \
		and g.get_window().has_focus()


static func match_start(g) -> void:
	MEDIDOR.zerar()
	var G = gl(g)
	if G == null or g.mode == "treino":
		return
	var a := {"mode": g.mode, "vs": g.match_vs, "hero": g.my_cls}
	if g.match_vs == "bots":
		a["diff"] = ["facil", "normal", "dificil"][clampi(g.diff, 0, 2)]
	G.track("heroi_escolhido", {"hero": g.my_cls, "mode": g.mode, "map": str(g.map_name)})
	G.level_start(str(g.map_name), a)


static func match_end(g, rec: Dictionary) -> void:
	var G = gl(g)
	if G == null or g.mode == "treino":
		return
	var won: bool = rec.get("win", false)
	var left: bool = rec.get("left", false)
	if left:
		G.level_abandon(str(g.map_name))
	elif won:
		G.level_complete(str(g.map_name))
	else:
		G.level_fail(str(g.map_name), "lost")
	G.track("match_end", {"mode": g.mode, "vs": g.match_vs, "hero": rec.get("hero", ""), "map": str(g.map_name),
		"won": won, "left": left, "kills": int(rec.get("k", 0)), "deaths": int(rec.get("d", 0)),
		"assists": int(rec.get("a", 0)), "duration_s": int(rec.get("dur", 0)), "allies": rec.get("allies", []), "foes": rec.get("foes", [])})
	var peso: Dictionary = MEDIDOR.resumo()
	if not peso.is_empty():
		peso.merge({"mode": g.mode, "vs": g.match_vs, "lutadores": g.P.size(), "limite_fps": Engine.max_fps})
		G.track("quadro_partes", peso)
	G.set_group("match", null)


static func lan_group(g, match_id: String) -> void:
	var G = gl(g)
	if G != null:
		G.set_group("match", match_id if match_id != "" else null)

## Balance por herói: um evento agregado por lutador (dano, morte, skill,
## carta, tempo vivo), montado por nucleo/telemetria_balance.gd. Só o
## host/solo chama (gate no main), senão cada cliente contaria a mesma
## partida; treino fica fora, igual aos outros eventos de partida.
static func balance(g, eventos: Array) -> void:
	var G = gl(g)
	if G == null or g.mode == "treino":
		return
	var enviados := 0
	for evento in eventos:
		if enviados >= 16:
			break
		if typeof(evento) == TYPE_DICTIONARY and not (evento as Dictionary).is_empty():
			G.track("balance_heroi", evento)
			enviados += 1
