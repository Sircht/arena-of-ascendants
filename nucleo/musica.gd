extends Node
# Música do jogo (assets/musica/):
#   tema_principal.ogg -> tela de entrar/menu (música atual do Christopher, NÃO trocar)
#   tema_calmo.ogg     -> lobby, sala de treino e editor de mapa (idem, NÃO trocar)
#   selecao.ogg        -> tela VS / escolha de herói
#   combate.ogg        -> partida; combate_final.ogg -> match point
#   cidade.ogg         -> aba Cidade do hub; mercado.ogg -> mercado (quando houver tela própria)
#   vitoria.ogg / derrota.ogg -> jingles de fim de partida (sem loop, via play_jingle)
# Quem decide a faixa por contexto é o main.gd (tick). Transição suave de 1,6 s;
# o volume é o "Música" das configurações (ESC), no bus "Musica".

const DIR := "res://assets/musica"
const FADE := 1.6            # segundos da transição
const NO_LOOP := ["vitoria", "derrota"]   # jingles: tocam uma vez
const SFX := preload("res://mundo/sfx.gd")
var enabled := true
var volume := 0.6            # 0..1 (configurações)
var players: Array = []
var cur := -1                # qual player está tocando
var track := ""
var streams := {}
var duck_t := 0.0            # segundos restantes de ducking (ult/golpe final)
var jingle: AudioStreamPlayer = null


func _ready() -> void:
	SFX.ensure_buses()
	for i in range(2):
		var p := AudioStreamPlayer.new()
		p.bus = "Musica"
		p.volume_db = -80.0
		add_child(p)
		players.append(p)
	jingle = AudioStreamPlayer.new()
	jingle.bus = "Musica"
	add_child(jingle)


func load_track(name: String) -> AudioStream:
	if streams.has(name):
		return streams[name]
	var s: AudioStream = null
	for ext in ["ogg", "mp3"]:
		var path := "%s/%s.%s" % [DIR, name, ext]
		var abs_path := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(abs_path):
			s = AudioStreamOggVorbis.load_from_file(abs_path) if ext == "ogg" else AudioStreamMP3.load_from_file(abs_path)
		elif ResourceLoader.exists(path):
			s = load(path)
		if s != null:
			break
	if s != null:
		if "loop" in s:
			s.loop = not name in NO_LOOP
	streams[name] = s
	return s


func play(name: String) -> void:
	if not enabled or name == track:
		return
	track = name
	var s := load_track(name)
	var nxt := 0 if cur != 0 else 1
	var p: AudioStreamPlayer = players[nxt]
	p.stream = s
	if s != null:
		p.volume_db = -60.0
		p.play()
	cur = nxt


# jingle de fim de partida: toca por cima, sem virar a faixa atual
func play_jingle(name: String) -> void:
	if not enabled:
		return
	var s := load_track(name)
	if s == null:
		return
	jingle.stream = s
	jingle.volume_db = target_db() + 2.0
	jingle.play()
	duck(2.0)


func stop() -> void:
	track = ""
	cur = -1


# abaixa a música por alguns segundos (ult, golpe final, jingle)
func duck(segundos: float = 1.2) -> void:
	duck_t = maxf(duck_t, segundos)


func target_db() -> float:
	return linear_to_db(maxf(volume, 0.0001)) - 6.0 - (4.0 if duck_t > 0.0 else 0.0)


func _process(delta: float) -> void:
	if not enabled:
		return
	duck_t = maxf(0.0, duck_t - delta)
	var step := 60.0 * delta / FADE
	for i in range(players.size()):
		var p: AudioStreamPlayer = players[i]
		if not p.playing:
			continue
		if i == cur and volume > 0.001:
			p.volume_db = move_toward(p.volume_db, target_db(), step)
		else:
			p.volume_db = move_toward(p.volume_db, -60.0, step)
			if p.volume_db <= -59.0:
				p.stop()
