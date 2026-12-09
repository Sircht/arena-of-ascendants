extends Node
# Música do jogo (assets/musica/):
#   tema_principal.ogg -> tela de entrar e partidas
#   tema_calmo.ogg     -> lobby, sala de treino e editor de mapa
# As duas tocam em loop e trocam com uma transição suave. O volume é o "Música" das configurações (ESC).
# Para trocar uma música é só substituir o arquivo .ogg (ou colocar um .mp3 com o mesmo nome).

const DIR := "res://assets/musica"
const FADE := 1.6            # segundos da transição
var enabled := true
var volume := 0.6            # 0..1 (configurações)
var players: Array = []
var cur := -1                # qual player está tocando
var track := ""
var streams := {}


func _ready() -> void:
	for i in range(2):
		var p := AudioStreamPlayer.new()
		p.volume_db = -80.0
		add_child(p)
		players.append(p)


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
			s.loop = true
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


func target_db() -> float:
	return linear_to_db(maxf(volume, 0.0001)) - 6.0


func _process(delta: float) -> void:
	if not enabled:
		return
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
