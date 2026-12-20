extends Node
# Música do jogo (assets/musica/):
#   tema_login.ogg     -> login/menu E hub/lobby/treino/editor: tema épico do
#                         Suno aprovado pelo Christopher (2min30, loop). As faixas
#                         tema_principal e tema_calmo apontam para ele em
#                         data/musica_login.json, só muda o volume por contexto,
#                         e a troca login -> hub não reinicia a música.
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
const MIX := preload("res://nucleo/mixagem.gd")  # ganhos por faixa e ducking: data/audio.json
var enabled := true
var players: Array = []
var cur := -1                # qual player está tocando
var track := ""
var streams := {}
var duck_t := 0.0            # segundos restantes de ducking (ult/golpe final)
var duck_db := 0.0           # queda atual do ducking, suavizada (ataque/volta no JSON)
var jingle: AudioStreamPlayer = null
var volume_por_faixa := {}
var arquivo_por_faixa := {}   # faixa -> arquivo em assets/musica (sem extensão)


func _ready() -> void:
	# Arquivo e volume fino por faixa em data/musica_login.json (trocar a música
	# do login/hub é trocar o .ogg e os números, sem código); o slider Música
	# das configurações continua mandando no bus. Sem esse arquivo, cai para
	# data/musica_epica.json, do tema sintetizado anterior.
	for cfg_path in ["res://data/musica_login.json", "res://data/musica_epica.json"]:
		var f := FileAccess.open(cfg_path, FileAccess.READ)
		if f == null:
			continue
		var cfg = JSON.parse_string(f.get_as_text())
		if cfg is Dictionary:
			if cfg.get("volume_db_por_faixa") is Dictionary:
				volume_por_faixa = cfg["volume_db_por_faixa"]
			if cfg.get("arquivo_por_faixa") is Dictionary:
				arquivo_por_faixa = cfg["arquivo_por_faixa"]
		break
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


func arquivo_da_faixa(name: String) -> String:
	return str(arquivo_por_faixa.get(name, name))


func load_track(name: String) -> AudioStream:
	if streams.has(name):
		return streams[name]
	var arquivo := arquivo_da_faixa(name)
	var s: AudioStream = null
	for ext in ["wav", "ogg", "mp3"]:
		var path := "%s/%s.%s" % [DIR, arquivo, ext]
		var abs_path := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(abs_path):
			s = AudioStreamWAV.load_from_file(abs_path) if ext == "wav" else (AudioStreamOggVorbis.load_from_file(abs_path) if ext == "ogg" else AudioStreamMP3.load_from_file(abs_path))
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
	# Mesmo arquivo em outro contexto (login -> hub): não reinicia, só o
	# volume alvo muda e o _process desliza até ele.
	if cur >= 0 and track != "" and arquivo_da_faixa(name) == arquivo_da_faixa(track) \
			and players[cur].playing:
		track = name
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
	jingle.volume_db = MIX.ganho_faixa(name)
	jingle.play()
	duck(2.0)


func stop() -> void:
	track = ""
	cur = -1


# abaixa a música por alguns segundos (ult, golpe final, jingle)
func duck(segundos: float = 1.2) -> void:
	duck_t = maxf(duck_t, segundos)


func target_db() -> float:
	# Login/hub (Suno): volume fino de data/musica_login.json manda (-7/-10 dB).
	# Demais faixas: ganho da mixagem em data/audio.json. Ducking suave por cima.
	var base_db := float(volume_por_faixa[track]) if volume_por_faixa.has(track) else MIX.ganho_faixa(track)
	return base_db + duck_db


func _process(delta: float) -> void:
	if not enabled:
		return
	duck_t = maxf(0.0, duck_t - delta)
	# ducking suave: desce rápido no ult/golpe final, volta devagar, sem tranco
	var queda: float = MIX.num(["ducking", "queda_db"], -5.0) if duck_t > 0.0 else 0.0
	var tempo: float = MIX.num(["ducking", "ataque_s"], 0.08) if duck_t > 0.0 else MIX.num(["ducking", "volta_s"], 0.6)
	duck_db = move_toward(duck_db, queda, absf(MIX.num(["ducking", "queda_db"], -5.0)) * delta / maxf(tempo, 0.01))
	var step := 60.0 * delta / FADE
	for i in range(players.size()):
		var p: AudioStreamPlayer = players[i]
		if not p.playing:
			continue
		if i == cur:
			p.volume_db = move_toward(p.volume_db, target_db(), step)
		else:
			p.volume_db = move_toward(p.volume_db, -60.0, step)
			if p.volume_db <= -59.0:
				p.stop()
