extends Node
const PASSOS = preload("res://mundo/passos.gd")
# Sons do jogo.
# 1) Se existir um arquivo em assets/sfx/<nome>.ogg (ou .wav / .mp3), ele é usado no lugar do som sintetizado.
#    Variações: hit_1.ogg, hit_2.ogg, hit_3.ogg... o jogo sorteia uma a cada golpe.
#    A lista de nomes está em ferramentas/LEIA-ME.md (seção Sons).
# 2) Sem arquivo, o som é sintetizado aqui: síntese modal (metal, gelo, sinos), corda dedilhada
#    (Karplus-Strong, para arco e correntes), ruído filtrado (vento, golpes, terra), sub-grave e reverb.

const MIX := preload("res://nucleo/mixagem.gd")  # ganhos por categoria/som: data/audio.json
const RATE := 32000
const SFX_DIR := "res://assets/sfx"
# sons que tocam em loop (play_loop/stop_loop); o arquivo .ogg ganha loop=true ao carregar
const LOOP_KINDS := ["amb_ceu", "amb_floresta", "amb_deserto", "amb_gelo", "amb_vulcao", "amb_cidade",
	"heart", "charge", "rain", "portal_fila", "bau_loop", "xp_sobe", "zona_fecha", "zona_borda",
	"zona_fora", "zona_final", "buff_loop", "lua_sangue_loop", "mag_nevasca_loop", "dk_marca_loop",
	"ves_invisivel", "cachoeira_agua", "cachoeira_areia", "cachoeira_lava", "braseiro_deserto",
	"braseiro_gelo", "tocha_loop", "estandarte_loop", "fonte_loop"]
# buses de volume (criados se o projeto não tiver): Música/Efeitos/Interface/Ambiente/Vozes
const BUSES := ["Musica", "Efeitos", "Passos", "Interface", "Ambiente", "Vozes"]
const UI_PREFIX := ["card_", "carta_", "ping", "emote_", "login_", "fila_", "sala_", "bau_", "boneco_", "evento_"]
const UI_KINDS := ["hover", "click", "select", "lockin", "chat", "aba", "slider", "voltar", "erro", "modo",
	"time", "notificacao", "splash", "digitar", "partida_achada", "conquista", "missao_ok", "material",
	"material_raro", "venda", "compra", "ouro", "forja_item", "titulo_equipa", "maestria_sobe",
	"nivel_sobe", "subir_de_elo", "interagir", "adm", "placar", "pausa", "jogar_denovo", "rede_caiu",
	"fim_partida", "mvp", "contagem", "match_point", "tempo_30", "tempo_tique", "skill_pronta",
	"skill_nao", "pocao_pronta", "furia_cheia", "renascer_tique", "assist", "janela_abre", "janela_fecha"]
const AMB_PREFIX := ["amb_", "cachoeira_", "braseiro_", "zona_borda", "zona_fora", "zona_fecha", "zona_final"]
const AMB_KINDS := ["tocha_loop", "estandarte_loop", "fonte_loop", "lua_sangue_loop", "buff_loop", "portal_fila"]
static var adiar_scan := false
static var _cache_compartilhado := {}
static var _files_compartilhado := {}
static var _exact_compartilhado := {}
var cache := {}
var files := {}          # base -> [streams] (variações _1.._N agrupadas)
var exact := {}          # nome exato do arquivo -> stream (round_1 NÃO é variação de "round")
var pool: Array = []
var _passo_cache: Dictionary = {}
var loops := {}          # kind -> AudioStreamPlayer em loop
var idx := 0
var enabled := true
var bias := 0.0          # dB extra (main.gd abaixa sons de lutadores longe do jogador no 3x3)
var last_t := {}
var duck_until := 0      # msec: até quando a música abaixa (ult/golpe final); main.gd lê
var warm: Array = ["hit", "swing", "confirm", "hurt", "dash", "shot", "frost", "orb", "heavy", "swing_big", "block", "parry",
	"slam", "riser", "ultcast", "ultready", "fight", "click", "hover", "card_flip", "card_legend", "card_curse", "bau_cai", "bau_abre", "meteoro", "select", "lockin", "chat", "kill", "killconfirm", "respawn",
	"ricochet", "chainhop", "dodge", "stun", "guard", "shot_big", "charge", "pierce", "trap", "rain", "ice", "icecast", "wall",
	"shatter", "freeze", "zero", "blink", "chain", "portal", "tp", "blackhole", "bhend", "shadow", "heart", "round_win", "round_lose", "ping", "ping_perigo", "golpe_final", "pocao_cura", "pocao_escudo"]
const VOL := {"hit": -2.0, "confirm": -5.0, "swing": -3.0, "click": -6.0, "hover": -12.0, "card_flip": -8.0, "card_legend": -4.0, "card_curse": -3.0, "bau_cai": -3.0, "bau_abre": -3.0, "meteoro": -9.0, "heart": 2.0, "riser": -3.0, "rain": -2.0,
	"blackhole": -1.0, "frost": -2.0, "orb": -2.0, "ricochet": -2.0, "chat": -4.0, "ping": -4.0, "ping_perigo": -3.0, "pocao_cura": -4.0, "pocao_escudo": -4.0}


static func ensure_buses() -> void:
	for b in BUSES:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, b)
			AudioServer.set_bus_send(i, "Master")


func bus_for(kind: String) -> String:
	if kind.begins_with("passo"):
		return "Passos"
	if kind.begins_with("voz_") or kind.begins_with("apresenta_") or kind.begins_with("round_") \
			or kind.begins_with("sequencia_") or kind == "primeiro_sangue":
		return "Vozes"
	for p in AMB_PREFIX:
		if kind.begins_with(p):
			return "Ambiente"
	if kind in AMB_KINDS:
		return "Ambiente"
	if kind in UI_KINDS:
		return "Interface"
	for p in UI_PREFIX:
		if kind.begins_with(p):
			return "Interface"
	return "Efeitos"


func _ready() -> void:
	ensure_buses()
	for i in range(28):
		var p := AudioStreamPlayer.new()
		p.bus = "Efeitos"
		add_child(p)
		pool.append(p)
	if not adiar_scan:
		scan_files()
	# limitador no Master: muitos sons juntos não estouram
	if AudioServer.get_bus_effect_count(0) == 0:
		var lim := AudioEffectLimiter.new()
		lim.ceiling_db = MIX.num(["limitador", "teto_db"], -1.0)
		lim.threshold_db = MIX.num(["limitador", "limiar_db"], -6.0)
		AudioServer.add_bus_effect(0, lim)


func scan_files_async() -> void:
	if not _files_compartilhado.is_empty():
		files = _files_compartilhado
		exact = _exact_compartilhado
		cache = _cache_compartilhado
		return
	var d := DirAccess.open(SFX_DIR)
	if d == null:
		return
	var lista := d.get_files()
	for i in range(lista.size()):
		if i % 400 == 399:
			await get_tree().process_frame
		var f: String = lista[i]
		var nm := f.trim_suffix(".import").trim_suffix(".remap")
		var ext := nm.get_extension().to_lower()
		if not ext in ["ogg", "wav", "mp3"]:
			continue
		var full := nm.get_basename()
		var base := full
		var us := base.rfind("_")
		if us > 0 and base.substr(us + 1).is_valid_int():
			base = base.substr(0, us)
		# Só indexa o caminho. Carregar 1003 sons na entrada travava o Ascension;
		# cada arquivo carrega no primeiro uso e fica no cache compartilhado.
		var caminho := SFX_DIR + "/" + nm
		exact[full] = caminho
		if not files.has(base):
			files[base] = []
		if not files[base].has(caminho):
			files[base].append(caminho)
	_files_compartilhado = files
	_exact_compartilhado = exact
	_cache_compartilhado = cache


func scan_files() -> void:
	if not _files_compartilhado.is_empty():
		files = _files_compartilhado
		exact = _exact_compartilhado
		cache = _cache_compartilhado
		return
	var d := DirAccess.open(SFX_DIR)
	if d == null:
		return
	for f in d.get_files():
		var nm := f.trim_suffix(".import").trim_suffix(".remap")
		var ext := nm.get_extension().to_lower()
		if not ext in ["ogg", "wav", "mp3"]:
			continue
		var full := nm.get_basename()
		var base := full
		var us := base.rfind("_")
		if us > 0 and base.substr(us + 1).is_valid_int():
			base = base.substr(0, us)
		var caminho := SFX_DIR + "/" + nm
		# nome exato sempre ganha: play("round_1") toca round_1, não um round_N sorteado;
		# play("hit") sorteia entre hit_1..hit_5 (grupo da base sem o sufixo)
		exact[full] = caminho
		if not files.has(base):
			files[base] = []
		if not files[base].has(caminho):
			files[base].append(caminho)


	_files_compartilhado = files
	_exact_compartilhado = exact
	_cache_compartilhado = cache


# Loading do Ascension: constrói já os sons essenciais da luta.
## Corta o que estiver tocando (fim do ensaio mudo do loading).
func calar() -> void:
	for p in pool:
		p.stop()


func preaquecer_essenciais(limite: int = 18) -> int:
	var feitos := 0
	var restantes: Array = []
	for k in warm:
		if feitos < limite:
			stream_for(k)
			feitos += 1
		else:
			restantes.append(k)
	warm = restantes
	return feitos


# pré-constrói um som por frame para não travar o jogo na primeira vez
func _process(_dt: float) -> void:
	if not enabled:
		return
	while not warm.is_empty():
		var k: String = warm.pop_front()
		if not cache.has(k) and not files.has(k) and not exact.has(k):
			cache[k] = make(build(k))
			return


var registro = null   # ferramentas/prova_efeitos.gd: anota o que tocou de verdade, para montar o vídeo com áudio
var autor = null       # de quem é o som (main.gd vez_de); null = interface, narração e aviso do mapa
var fora: Callable     # main.gd fora_da_tela
var rec = null   # partida em rede: o anfitrião grava os sons para mandar aos outros PCs

func passo(superficie: String, vol_db: float, pan: float, corte_hz: float, variante: int) -> bool:
	var chave := "%s|%d|%d|%d" % [superficie, variante % 4, int(corte_hz / 500.0), int(pan * 4.0)]
	if not _passo_cache.has(chave):
		var amostra := stream_for("passo_chao_%s_%d" % [superficie, variante % 4 + 1])
		_passo_cache[chave] = amostra if amostra != null else PASSOS.gerar(superficie, variante % 4, corte_hz, pan)
	for p in pool:
		if not p.playing:
			p.stream = _passo_cache[chave]
			p.bus = "Passos"
			p.volume_db = vol_db
			p.pitch_scale = 0.98 + 0.01 * float(variante % 4)
			p.play()
			return true
	return false
func play(kind: String, vol: float = 0.0, pitch: float = 1.0) -> void:
	if not FocoJanela.ativo():
			return
	if rec != null:
		rec.append([kind, vol, pitch, autor])
	if not enabled or pool.is_empty() or kind == "":
		return
	if autor != null and fora.is_valid() and fora.call(autor):
		return   # é de fora do Duelo Real
	if vol + bias <= -60.0:
		return   # longe demais (main.gd dist_db): não gasta voz do pool
	var now := Time.get_ticks_msec()
	# o mesmo som disparado no mesmo instante várias vezes vira chiado: segura por 30 ms
	if now - int(last_t.get(kind, -1000)) < 30:
		return
	last_t[kind] = now
	var tocando := 0
	for q in pool:
		if q.playing:
			tocando += 1
	var bus_kind := bus_for(kind)
	if tocando >= int(MIX.num(["vozes", "max_simultaneas"], 20.0)) and bus_kind in ["Interface", "Ambiente"]:
		return   # luta cheia: clique e fundo esperam, impacto e voz têm prioridade
	var st := stream_for(kind)
	var p: AudioStreamPlayer = pool[idx]
	idx = (idx + 1) % pool.size()
	p.stream = st
	p.bus = bus_for(kind)
	# mixagem: chamada + distância + VOL embutido + categoria + ajuste fino (JSON), teto -1 dB por voz
	p.volume_db = minf(vol + bias + float(VOL.get(kind, 0.0)) - 3.0 + MIX.ganho_categoria(p.bus) + MIX.ganho_som(kind), -1.0)
	var _pmin := MIX.num(["variacao_sons", kind, "pitch_min"], 0.96)
	var _pmax := MIX.num(["variacao_sons", kind, "pitch_max"], 1.04)
	var _vvar := MIX.num(["variacao_sons", kind, "volume_var_db"], 0.0)
	p.pitch_scale = pitch * randf_range(_pmin, _pmax)
	if _vvar > 0.0:
		p.volume_db = minf(-1.0, p.volume_db + randf_range(-_vvar, _vvar))
	p.play()
	if registro != null:
		registro.append({"som": kind, "arquivo": st.resource_path if st != null else "", "db": p.volume_db, "tom": p.pitch_scale, "bus": str(p.bus), "stream": st})
	if kind in ["ultcast", "golpe_final"]:
		duck_until = now + int(MIX.num(["ducking", "segura_s"], 1.2) * 1000.0)   # música abaixa (main.gd aplica)


func _resolver_stream(kind: String, valor) -> AudioStream:
	if valor is AudioStream:
		return valor
	var caminho := str(valor)
	if cache.has(caminho):
		return cache[caminho]
	var st = load(caminho)
	if st is AudioStream:
		var base := kind
		var us := base.rfind("_")
		if us > 0 and base.substr(us + 1).is_valid_int():
			base = base.substr(0, us)
		if kind in LOOP_KINDS or base in LOOP_KINDS:
			if "loop" in st:
				st.loop = true
		cache[caminho] = st
		return st
	return null


# arquivo exato > variação sorteada da base > síntese (fallback de sempre)
func stream_for(kind: String) -> AudioStream:
	if exact.has(kind):
		var exato := _resolver_stream(kind, exact[kind])
		if exato != null:
			return exato
	if files.has(kind):
		var variacao := _resolver_stream(kind, files[kind][randi() % files[kind].size()])
		if variacao != null:
			return variacao
	if not cache.has(kind):
		cache[kind] = make(build(kind))
	return cache[kind]


func has_file(kind: String) -> bool:
	return exact.has(kind) or files.has(kind)


# voz sem palavras do herói: play_voice("war", "ult") -> voz_war_ult (variações sorteadas)
func play_voice(cls: String, evento: String, vol: float = -2.0) -> void:
	var kind := "voz_%s_%s" % [cls, evento]
	if has_file(kind):
		play(kind, vol)


# loop seguro: chamar todo frame com o mesmo kind não reinicia; stop_loop é idempotente
func play_loop(kind: String, vol: float = -10.0) -> void:
	if not enabled or kind == "" or not has_file(kind):
		return
	if loops.has(kind) and loops[kind].playing:
		loops[kind].volume_db = vol + float(VOL.get(kind, 0.0)) + MIX.ganho_categoria(bus_for(kind)) + MIX.ganho_som(kind)
		return
	var p: AudioStreamPlayer = loops.get(kind, null)
	if p == null:
		p = AudioStreamPlayer.new()
		add_child(p)
		loops[kind] = p
	p.stream = stream_for(kind)
	p.bus = bus_for(kind)
	p.volume_db = vol + float(VOL.get(kind, 0.0)) + MIX.ganho_categoria(p.bus) + MIX.ganho_som(kind)
	p.pitch_scale = 1.0
	p.play()


func stop_loop(kind: String) -> void:
	if loops.has(kind):
		loops[kind].stop()


func set_loop(kind: String, on: bool, vol: float = -10.0) -> void:
	if on:
		play_loop(kind, vol)
	else:
		stop_loop(kind)


# para todos os loops menos os listados (troca de mapa/estado)
func stop_loops_except(keep: Array = []) -> void:
	for k in loops:
		if not k in keep:
			loops[k].stop()


# ================================================================ blocos de síntese
func buf(dur: float) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	a.resize(maxi(1, int(dur * RATE)))
	return a


# oscilador com glissando f0 -> f1. wave: 0 seno, 1 quadrada suave, 2 serra, 3 triângulo
func osc(dur: float, f0: float, f1: float, wave: int = 0, vib: float = 0.0, vib_hz: float = 6.0) -> PackedFloat32Array:
	var a := buf(dur)
	var n := a.size()
	var ph := 0.0
	for i in range(n):
		var p := float(i) / n
		var f := f0 * pow(f1 / f0, p)
		if vib > 0.0:
			f *= 1.0 + vib * sin(TAU * vib_hz * i / RATE)
		ph += TAU * f / RATE
		var s := sin(ph)
		match wave:
			1:
				s = tanh(s * 3.0)
			2:
				s = fposmod(ph / TAU, 1.0) * 2.0 - 1.0
			3:
				s = asin(s) * 0.637
		a[i] = s
	return a


func noise(dur: float) -> PackedFloat32Array:
	var a := buf(dur)
	for i in range(a.size()):
		a[i] = randf() * 2.0 - 1.0
	return a


# filtro de estado variável. mode: 0 passa-baixa, 1 passa-banda, 2 passa-alta. corte varia de f0 a f1
func svf(a: PackedFloat32Array, f0: float, f1: float, q: float = 1.0, mode: int = 0) -> PackedFloat32Array:
	var low := 0.0
	var band := 0.0
	var n := a.size()
	var damp := 1.0 / maxf(0.5, q)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var p := float(i) / n
		var fc := minf(f0 * pow(f1 / f0, p), RATE * 0.16)
		var f := 2.0 * sin(PI * fc / RATE)
		low += f * band
		var high := a[i] - low - damp * band
		band += f * high
		out[i] = low if mode == 0 else (band if mode == 1 else high)
	return out


# envelope: ataque linear e queda exponencial (tau = segundos para cair a ~37%)
func env(a: PackedFloat32Array, att: float, tau: float, g: float = 1.0) -> PackedFloat32Array:
	var na := maxf(1.0, att * RATE)
	for i in range(a.size()):
		var t := float(i) / RATE
		var e := minf(1.0, i / na) * exp(-maxf(0.0, t - att) / tau)
		a[i] *= e * g
	return a


# envelope em "lombada": sobe e desce (bom para sopros e whooshes)
func hump(a: PackedFloat32Array, peak: float = 0.4, g: float = 1.0) -> PackedFloat32Array:
	var n := a.size()
	for i in range(n):
		var p := float(i) / n
		var e := (p / peak) if p < peak else pow(1.0 - (p - peak) / (1.0 - peak), 1.6)
		a[i] *= e * g
	return a


# síntese modal: vários parciais senoidais com quedas próprias (metal, sino, gelo, vidro)
func modal(dur: float, f: float, ratios: Array, taus: Array, gains: Array = []) -> PackedFloat32Array:
	var a := buf(dur)
	for k in range(ratios.size()):
		var fr: float = f * ratios[k]
		if fr > RATE * 0.45:
			continue
		var tau: float = taus[mini(k, taus.size() - 1)]
		var gk: float = gains[k] if k < gains.size() else 1.0 / (1.0 + k)
		var w := TAU * fr / RATE
		var ph := randf() * TAU
		var dk := exp(-1.0 / RATE / tau)
		var e := gk
		for i in range(a.size()):
			a[i] += sin(ph + w * i) * e
			e *= dk
	return a


# corda dedilhada (Karplus-Strong): arco, corrente, mola
func pluck(dur: float, f: float, bright: float = 0.5, decay: float = 0.996) -> PackedFloat32Array:
	var a := buf(dur)
	var nb := maxi(2, int(RATE / f))
	var line := PackedFloat32Array()
	line.resize(nb)
	for i in range(nb):
		line[i] = randf() * 2.0 - 1.0
	var j := 0
	var prev := 0.0
	for i in range(a.size()):
		var v := line[j]
		var nv := (v * (0.5 + bright * 0.5) + prev * (0.5 - bright * 0.5)) * decay
		prev = v
		line[j] = nv
		a[i] = v
		j = (j + 1) % nb
	return a


# grãos aleatórios (detritos, estalos de gelo)
func grains(dur: float, count: int, f_lo: float, f_hi: float, glen: float, accel: float = 1.0) -> PackedFloat32Array:
	var a := buf(dur)
	for k in range(count):
		var p := pow(randf(), accel)
		var st := int(p * maxf(0.0, a.size() - glen * RATE))
		var fr := randf_range(f_lo, f_hi)
		var gr := env(svf(noise(glen), fr, fr, 3.0, 1), 0.001, glen * 0.3, randf_range(0.4, 1.0))
		for i in range(gr.size()):
			if st + i < a.size():
				a[st + i] += gr[i]
	return a


func sat(a: PackedFloat32Array, drive: float) -> PackedFloat32Array:
	for i in range(a.size()):
		a[i] = tanh(a[i] * (1.0 + drive * 4.0)) / (1.0 + drive)
	return a


func gain(a: PackedFloat32Array, g: float) -> PackedFloat32Array:
	for i in range(a.size()):
		a[i] *= g
	return a


func mix(a: PackedFloat32Array, b: PackedFloat32Array, delay: float = 0.0, gb: float = 1.0) -> PackedFloat32Array:
	var off := int(delay * RATE)
	var n := maxi(a.size(), b.size() + off)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(a.size()):
		out[i] = a[i]
	for i in range(b.size()):
		out[i + off] += b[i] * gb
	return out


# reverb de Schroeder (4 combs + 2 allpass): sensação de arena grande
func reverb(a: PackedFloat32Array, wet: float = 0.3, size: float = 1.0, tail: float = 0.6) -> PackedFloat32Array:
	var n := a.size() + int(tail * size * RATE)
	var dry := PackedFloat32Array()
	dry.resize(n)
	for i in range(a.size()):
		dry[i] = a[i]
	var acc := PackedFloat32Array()
	acc.resize(n)
	for ms in [29.7, 37.1, 41.1, 43.7]:
		var d := int(ms * 0.001 * size * RATE)
		var c := PackedFloat32Array()
		c.resize(n)
		var lp := 0.0
		for i in range(n):
			var fb := c[i - d] if i >= d else 0.0
			lp = lp * 0.35 + fb * 0.65
			c[i] = dry[i] + lp * 0.8
			acc[i] += c[i] * 0.25
	for ms in [5.0, 1.7]:
		var d := int(ms * 0.001 * RATE)
		var o := PackedFloat32Array()
		o.resize(n)
		for i in range(n):
			var xd := acc[i - d] if i >= d else 0.0
			var yd := o[i - d] if i >= d else 0.0
			o[i] = -0.7 * acc[i] + xd + 0.7 * yd
		acc = o
	for i in range(n):
		dry[i] = dry[i] + acc[i] * wet
	return dry


func norm(a: PackedFloat32Array, peak: float = 0.9) -> PackedFloat32Array:
	var m := 0.0001
	for v in a:
		m = maxf(m, absf(v))
	return gain(a, peak / m)


func make(samples: PackedFloat32Array) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	var b := PackedByteArray()
	b.resize(samples.size() * 2)
	for i in range(samples.size()):
		b.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 30000.0))
	w.data = b
	return w


# ================================================================ peças prontas
# impacto no corpo: sub que cai + "tapa" filtrado + estalo curto
func punch(big: float) -> PackedFloat32Array:
	var o := env(osc(0.12 + 0.25 * big, 150.0 - 40.0 * big, 42.0), 0.002, 0.05 + 0.08 * big, 1.0)
	o = mix(o, env(svf(noise(0.08 + 0.05 * big), 2600.0, 700.0, 0.8, 0), 0.001, 0.025 + 0.02 * big, 0.9))
	o = mix(o, env(svf(noise(0.02), 3000.0, 3000.0, 1.5, 2), 0.0005, 0.006, 0.45))
	return sat(o, 0.35 + 0.3 * big)


# sopro de ar / lâmina cortando o ar
func whoosh(dur: float, f0: float, f1: float, q: float = 1.6, peak: float = 0.35) -> PackedFloat32Array:
	return hump(svf(noise(dur), f0, f1, q, 1), peak, 1.0)


# metal batido (barra livre: parciais 1, 2.76, 5.40, 8.93)
func clang(f: float, dur: float, tau: float) -> PackedFloat32Array:
	return modal(dur, f, [1.0, 2.756, 5.404, 8.933, 1.003], [tau, tau * 0.6, tau * 0.35, tau * 0.2, tau], [1.0, 0.6, 0.35, 0.2, 0.5])


# cristal / gelo / vidro (parciais inarmônicos agudos)
func crystal(f: float, dur: float, tau: float) -> PackedFloat32Array:
	return modal(dur, f, [1.0, 1.73, 2.61, 3.92, 5.1], [tau, tau * 0.7, tau * 0.5, tau * 0.35, tau * 0.25], [1.0, 0.7, 0.5, 0.35, 0.2])


# sino / recompensa (parciais quase harmônicos, soa "doce")
func chime(f: float, dur: float, tau: float) -> PackedFloat32Array:
	return modal(dur, f, [1.0, 2.0, 3.01, 4.2], [tau, tau * 0.6, tau * 0.4, tau * 0.25], [1.0, 0.45, 0.25, 0.12])


# metal de sopro (fanfarra): serra com filtro
func brass(f: float, dur: float) -> PackedFloat32Array:
	var o := mix(osc(dur, f, f, 2, 0.004, 5.0), osc(dur, f * 1.004, f * 1.004, 2), 0.0, 0.7)
	o = svf(o, f * 2.0, f * 5.0, 1.2, 0)
	return env(o, 0.03, dur * 0.7, 0.8)


# tambor grande
func drum(f: float, big: float) -> PackedFloat32Array:
	var o := env(osc(0.5 + big * 0.4, f, f * 0.5), 0.002, 0.18 + big * 0.2, 1.0)
	return mix(o, env(svf(noise(0.2), 900.0, 300.0, 1.0, 0), 0.001, 0.05, 0.6))


func build(kind: String) -> PackedFloat32Array:
	var o: PackedFloat32Array
	match kind:
		# ---------- golpes corpo a corpo
		"swing":  # lâmina cortando o ar + leve "shing" metálico
			o = mix(whoosh(0.2, 600.0, 2800.0, 2.0, 0.3), env(clang(3300.0, 0.2, 0.05), 0.002, 0.05, 0.06), 0.02)
		"swing_big":  # golpe pesado: whoosh grave e longo
			o = mix(whoosh(0.32, 260.0, 1800.0, 1.4, 0.45), hump(svf(noise(0.3), 180.0, 400.0, 1.0, 0), 0.5, 0.8))
			o = mix(o, env(clang(2400.0, 0.25, 0.08), 0.002, 0.08, 0.06), 0.05)
		"hit":
			o = punch(0.3)
		"heavy":  # golpe pesado: mais grave, estalo de osso e eco
			o = reverb(mix(punch(0.8), env(svf(noise(0.03), 1800.0, 1800.0, 4.0, 1), 0.0005, 0.01, 0.8)), 0.18, 0.8, 0.4)
		"slam":  # terremoto: sub caindo, ronco de terra e detritos
			o = env(osc(0.7, 75.0, 26.0), 0.003, 0.25, 1.0)
			o = mix(o, env(svf(noise(0.9), 500.0, 120.0, 0.8, 0), 0.005, 0.3, 0.9))
			o = mix(o, grains(0.7, 22, 900.0, 3000.0, 0.025, 1.6), 0.05, 0.35)
			o = reverb(sat(o, 0.5), 0.3, 1.3, 0.8)
		# ---------- arco
		"shot":  # corda do arco + flecha cortando o ar
			o = env(pluck(0.25, 210.0, 0.6, 0.993), 0.001, 0.08, 0.7)
			o = mix(o, env(svf(noise(0.01), 3000.0, 3000.0, 1.0, 2), 0.0005, 0.004, 0.6))
			o = mix(o, whoosh(0.16, 3800.0, 1400.0, 1.2, 0.15), 0.01, 0.6)
		"shot_big":
			o = env(pluck(0.32, 150.0, 0.7, 0.995), 0.001, 0.12, 0.8)
			o = mix(o, punch(0.2), 0.0, 0.4)
			o = mix(o, whoosh(0.24, 4200.0, 900.0, 1.4, 0.12), 0.01, 0.9)
		"charge":  # corda sendo puxada (rangido)
			o = svf(osc(0.4, 110.0, 190.0, 2, 0.02, 18.0), 400.0, 1400.0, 2.0, 1)
			o = hump(mix(o, svf(noise(0.4), 1500.0, 3000.0, 3.0, 1), 0.0, 0.3), 0.8, 0.8)
		"pierce":  # flecha forte: assobio, rasgo e impacto
			o = mix(whoosh(0.3, 5000.0, 1600.0, 3.0, 0.1), env(osc(0.3, 2600.0, 900.0, 0), 0.002, 0.08, 0.25))
			o = reverb(mix(o, punch(0.35), 0.05, 0.6), 0.15, 0.7, 0.3)
		"trap":  # mecanismo de mola e lâminas
			o = mix(env(clang(1300.0, 0.25, 0.06), 0.001, 0.07, 0.6), env(pluck(0.25, 95.0, 0.3, 0.99), 0.001, 0.06, 0.6))
			o = mix(o, env(svf(noise(0.02), 2500.0, 2500.0, 2.0, 2), 0.0005, 0.005, 0.6))
		"rain":  # dezenas de flechas caindo
			o = buf(1.0)
			for k in range(14):
				o = mix(o, whoosh(0.12, 4500.0, 1800.0, 2.0, 0.6), randf() * 0.8, randf_range(0.2, 0.5))
				o = mix(o, punch(0.1), randf() * 0.85 + 0.1, randf_range(0.1, 0.25))
		# ---------- gelo
		"frost":  # estilhaço: cristal curto + chiado
			o = mix(env(crystal(2400.0, 0.25, 0.06), 0.001, 0.08, 0.7), env(svf(noise(0.1), 5000.0, 4000.0, 1.0, 2), 0.002, 0.03, 0.4))
			o = mix(o, whoosh(0.12, 2600.0, 1200.0, 1.5, 0.2), 0.0, 0.5)
		"ice":
			o = reverb(env(crystal(1800.0, 0.5, 0.15), 0.001, 0.15, 0.8), 0.25, 0.8, 0.4)
		"icecast":  # lança de gelo: brilho subindo + vento frio
			o = env(mix(osc(0.5, 700.0, 1600.0, 3, 0.01, 7.0), osc(0.5, 1050.0, 2400.0, 3), 0.0, 0.5), 0.05, 0.25, 0.5)
			o = mix(o, whoosh(0.5, 800.0, 3500.0, 1.2, 0.6), 0.0, 0.6)
			o = reverb(mix(o, env(crystal(2100.0, 0.4, 0.12), 0.001, 0.12, 0.6), 0.15), 0.3, 0.9, 0.5)
		"wall":  # gelo brotando do chão: estalos acelerando + baque
			o = grains(0.35, 26, 1500.0, 4500.0, 0.02, 0.6)
			o = mix(o, punch(0.6), 0.25, 0.8)
			o = reverb(mix(o, env(crystal(1500.0, 0.5, 0.15), 0.001, 0.15, 0.6), 0.27), 0.25, 1.0, 0.5)
		"shatter":  # vidro/gelo quebrando
			o = env(svf(noise(0.3), 6000.0, 2500.0, 0.8, 2), 0.001, 0.08, 0.6)
			for k in range(7):
				o = mix(o, env(crystal(randf_range(1800.0, 4200.0), 0.3, 0.05), 0.001, 0.05, 0.4), randf() * 0.12)
		"freeze":  # congelou: cristal + estalos
			o = mix(env(crystal(2600.0, 0.6, 0.2), 0.001, 0.2, 0.8), grains(0.4, 16, 2000.0, 5000.0, 0.015, 1.2), 0.02, 0.5)
			o = reverb(mix(o, punch(0.4), 0.0, 0.6), 0.3, 1.0, 0.5)
		"zero":  # ultimate de gelo: nevasca crescente + choque
			o = hump(svf(noise(1.3), 200.0, 1200.0, 0.9, 1), 0.6, 1.0)
			o = mix(o, env(osc(1.2, 600.0, 1800.0, 3, 0.008, 5.0), 0.3, 0.4, 0.25))
			o = mix(o, punch(1.0), 0.55, 0.9)
			o = reverb(mix(o, env(crystal(1600.0, 0.8, 0.3), 0.001, 0.3, 0.6), 0.55), 0.35, 1.4, 0.9)
		# ---------- mobilidade / defesa
		"dash":  # rajada de vento + tecido
			o = mix(whoosh(0.22, 300.0, 1600.0, 1.4, 0.3), env(osc(0.12, 140.0, 70.0), 0.002, 0.04, 0.5))
		"blink":  # teleporte curto: "fuup" + faísca
			o = mix(env(osc(0.14, 300.0, 2600.0, 3), 0.002, 0.06, 0.6), env(crystal(3000.0, 0.25, 0.06), 0.001, 0.06, 0.4), 0.06)
			o = reverb(o, 0.3, 0.7, 0.3)
		"parry":  # CLANG de aço: o som mais marcante do jogo
			o = mix(env(clang(1250.0, 1.0, 0.45), 0.0005, 0.45, 1.0), punch(0.3), 0.0, 0.5)
			o = mix(o, env(clang(1870.0, 0.8, 0.3), 0.0005, 0.3, 0.5), 0.004)
			o = reverb(o, 0.35, 1.1, 0.7)
		"block":  # escudo segurando: baque surdo de metal grosso
			o = mix(env(modal(0.3, 260.0, [1.0, 1.58, 2.3, 3.1], [0.08, 0.06, 0.04, 0.03]), 0.001, 0.08, 0.9), punch(0.4), 0.0, 0.7)
		"guard":  # levantar a guarda: raspão de metal
			o = mix(env(svf(noise(0.14), 2200.0, 3200.0, 4.0, 1), 0.01, 0.05, 0.7), env(clang(1500.0, 0.2, 0.05), 0.001, 0.05, 0.3))
		"dodge":  # esquiva perfeita: vento + sino de recompensa duplo
			o = mix(whoosh(0.2, 800.0, 3000.0, 1.6, 0.3), env(chime(1320.0, 0.5, 0.18), 0.001, 0.18, 0.5), 0.03)
			o = reverb(mix(o, env(chime(1760.0, 0.5, 0.2), 0.001, 0.2, 0.5), 0.1), 0.3, 1.0, 0.4)
		"stun":  # pancada na cabeça + estrelinhas
			o = punch(0.45)
			for k in range(3):
				o = mix(o, env(osc(0.08, 1900.0 + k * 250.0, 2500.0 + k * 250.0, 0), 0.002, 0.03, 0.25), 0.08 + k * 0.07)
		# ---------- ultimate / partida
		"ultready":  # ultimate pronta: arpejo de sinos
			o = buf(0.1)
			for k in range(4):
				o = mix(o, env(chime([784.0, 988.0, 1175.0, 1568.0][k], 0.7, 0.3), 0.001, 0.3, 0.6), k * 0.06)
			o = reverb(o, 0.35, 1.0, 0.6)
		"ultcast":  # lançar ultimate: subida épica, coro grave e explosão
			o = hump(svf(noise(0.8), 200.0, 3500.0, 1.5, 1), 0.8, 0.8)
			var choir := mix(svf(osc(0.8, 110.0, 120.0, 2, 0.006, 5.0), 600.0, 1400.0, 1.0, 0), svf(osc(0.8, 165.0, 180.0, 2, 0.006, 4.0), 700.0, 1600.0, 1.0, 0), 0.0, 0.8)
			o = mix(o, hump(choir, 0.7, 0.5))
			o = reverb(mix(o, punch(1.0), 0.6, 1.0), 0.35, 1.4, 0.8)
		"riser":  # aviso de área: tensão subindo
			o = hump(mix(svf(osc(0.55, 110.0, 440.0, 2), 300.0, 2000.0, 2.0, 0), svf(noise(0.55), 400.0, 3000.0, 3.0, 1), 0.0, 0.4), 0.9, 0.6)
		"dash_pouso": # pouso do dash
			o = mix(punch(0.7), env(osc(0.22, 110.0, 55.0, 0), 0.002, 0.2, 0.8), 0.8)
		"round_win":  # fanfarra
			o = buf(0.1)
			var notes := [392.0, 523.0, 659.0, 784.0]
			for k in range(4):
				o = mix(o, brass(notes[k], 0.25 if k < 3 else 0.8), k * 0.12)
			o = reverb(mix(o, drum(90.0, 0.5), 0.36, 0.6), 0.3, 1.2, 0.8)
		"round_lose":  # fanfarra menor descendo
			o = buf(0.1)
			var ln := [392.0, 349.0, 311.0, 262.0]
			for k in range(4):
				o = mix(o, brass(ln[k], 0.3 if k < 3 else 0.9), k * 0.18, 0.8)
			o = reverb(o, 0.3, 1.2, 0.8)
		"fight":  # início: tambor de guerra + acorde de metais
			o = mix(drum(80.0, 1.0), drum(80.0, 0.6), 0.22, 0.7)
			o = mix(o, mix(brass(262.0, 0.6), mix(brass(330.0, 0.6), brass(392.0, 0.6)), 0.0, 0.8), 0.22, 0.7)
			o = reverb(o, 0.3, 1.3, 0.8)
		"kill":  # abate: impacto fundo + sino grave
			o = reverb(mix(punch(0.9), env(chime(330.0, 1.0, 0.4), 0.001, 0.4, 0.5), 0.02), 0.3, 1.2, 0.7)
		"killconfirm":  # você fez o abate: "ding-ding" de recompensa
			o = buf(0.05)
			for k in range(3):
				o = mix(o, env(chime([1319.0, 1661.0, 1976.0][k], 0.6, 0.25), 0.001, 0.25, 0.6), k * 0.07)
			o = reverb(mix(o, whoosh(0.3, 1500.0, 6000.0, 1.0, 0.7), 0.0, 0.25), 0.3, 1.0, 0.5)
		"golpe_final":  # último golpe do round: ar sugado subindo, pancada grave e sino que ecoa
			o = hump(svf(noise(0.45), 300.0, 4000.0, 1.5, 1), 0.95, 0.6)
			var hit := mix(punch(1.0), drum(55.0, 1.0), 0.0, 0.9)
			hit = mix(hit, env(chime(220.0, 2.2, 0.9), 0.001, 0.9, 0.7))
			hit = mix(hit, env(chime(331.0, 2.2, 0.7), 0.001, 0.7, 0.45))
			o = reverb(mix(o, hit, 0.42), 0.4, 1.6, 0.9)
		"respawn":  # voltando: brilho subindo
			o = env(mix(osc(0.6, 400.0, 1200.0, 3), osc(0.6, 600.0, 1800.0, 3), 0.0, 0.6), 0.2, 0.3, 0.5)
			o = reverb(mix(o, env(chime(1568.0, 0.6, 0.3), 0.001, 0.3, 0.5), 0.4), 0.3, 1.0, 0.5)
		# ---------- interface
		"card_flip":  # carta virando na escolha de cartas: "fsss" curto de papel
			o = env(whoosh(0.16, 1400.0, 4200.0, 1.2, 0.3), 0.001, 0.06, 0.55)
			o = mix(o, env(modal(0.05, 3200.0, [1.0, 1.7], [0.008, 0.005]), 0.0005, 0.008, 0.25), 0.11)
		"card_legend":  # apareceu carta lendária: brilho dourado subindo
			o = env(chime(1319.0, 0.9, 0.35), 0.002, 0.35, 0.45)
			o = mix(o, env(chime(1760.0, 0.9, 0.35), 0.002, 0.35, 0.4), 0.07)
			o = reverb(mix(o, env(chime(2637.0, 0.9, 0.3), 0.002, 0.3, 0.35), 0.14), 0.35, 1.2, 0.6)
		"card_curse":  # apareceu carta maldita: zumbido grave descendo
			o = env(osc(0.7, 196.0, 98.0, 2, 0.02, 7.0), 0.01, 0.35, 0.5)
			o = reverb(mix(o, env(osc(0.7, 233.0, 116.0, 1), 0.02, 0.3, 0.3), 0.0), 0.4, 1.3, 0.6)
		"bau_cai":  # baú de cartas bate no chão: baque de madeira + moedas tilintando
			o = mix(svf(punch(0.7), 700.0, 300.0, 0.8, 0), env(osc(0.25, 120.0, 60.0, 1), 0.002, 0.1, 0.5))
			for k in range(4):
				o = mix(o, env(chime(2200.0 + k * 330.0, 0.5, 0.12), 0.001, 0.08, 0.25), 0.05 + k * 0.045)
		"meteoro":  # meteoro caindo: assobio descendo + chiado de fogo crescendo (dura o aviso)
			o = env(osc(1.3, 1900.0, 420.0, 3, 0.012, 9.0), 0.5, 1.2, 0.5)
			o = mix(o, env(svf(noise(1.3), 900.0, 3500.0, 0.8, 0), 0.9, 0.6, 0.35))
		"bau_abre":  # baú abriu: tampa + arpejo dourado subindo
			o = mix(env(osc(0.12, 300.0, 520.0, 1), 0.002, 0.05, 0.4), env(chime(988.0, 0.7, 0.3), 0.001, 0.25, 0.45), 0.06)
			o = mix(o, env(chime(1319.0, 0.7, 0.3), 0.001, 0.25, 0.45), 0.13)
			o = reverb(mix(o, env(chime(1976.0, 0.8, 0.4), 0.001, 0.35, 0.5), 0.2), 0.3, 1.1, 0.55)
		"hover":  # mouse entrou num botão ou carta: "tic" brilhante bem curto e baixo
			o = env(modal(0.07, 2600.0, [1.0, 1.51, 2.02], [0.018, 0.012, 0.008], [1.0, 0.5, 0.25]), 0.0008, 0.016, 0.45)
		"click":
			o = env(modal(0.06, 1800.0, [1.0, 2.3], [0.012, 0.008]), 0.0005, 0.012, 0.7)
		"select":  # trocar de herói
			o = mix(whoosh(0.18, 500.0, 2500.0, 1.4, 0.35), env(pluck(0.3, 330.0, 0.8, 0.996), 0.001, 0.12, 0.6), 0.04)
		"lockin":  # PRONTO
			o = mix(punch(0.5), env(chime(988.0, 0.6, 0.25), 0.001, 0.25, 0.5), 0.0)
			o = reverb(mix(o, env(chime(1319.0, 0.6, 0.25), 0.001, 0.25, 0.5), 0.08), 0.3, 1.0, 0.5)
		"ping":  # ping no mapa: "plim-plim" curto e claro
			o = mix(env(chime(1568.0, 0.6, 0.18), 0.001, 0.12, 0.6), env(chime(2093.0, 0.6, 0.2), 0.001, 0.14, 0.55), 0.07)
		"ping_perigo":  # ping de perigo: duas notas descendo, mais grave
			o = mix(env(chime(988.0, 0.7, 0.2), 0.001, 0.12, 0.7), env(chime(740.0, 0.7, 0.22), 0.001, 0.15, 0.7), 0.1)
		"chat":  # balão de chat: "plop"
			o = env(osc(0.08, 500.0, 1100.0, 0), 0.002, 0.03, 0.7)
		# ---------- retorno ao jogador
		"confirm":  # você acertou: tique seco e brilhante
			o = mix(env(modal(0.06, 2300.0, [1.0, 1.5], [0.02, 0.012]), 0.0005, 0.02, 0.6), env(svf(noise(0.01), 4000.0, 4000.0, 1.0, 2), 0.0005, 0.003, 0.4))
		"pocao_cura":  # beber poção de cura: glug-glug + arpejo quente subindo
			o = mix(env(osc(0.09, 420.0, 240.0, 0, 0.25, 8.0), 0.005, 0.05, 0.7), env(osc(0.09, 340.0, 190.0, 0, 0.25, 8.0), 0.005, 0.05, 0.7), 0.09)
			for k in range(3):
				o = mix(o, env(chime([523.0, 659.0, 784.0][k], 0.4, 0.2), 0.001, 0.2, 0.5), 0.12 + k * 0.06)
			o = reverb(o, 0.25, 1.0, 0.4)
		"pocao_escudo":  # beber poção de escudo: brilho de metal + baque grave de guarda
			o = mix(env(clang(1800.0, 0.4, 0.2), 0.001, 0.2, 0.6), env(osc(0.22, 220.0, 160.0, 1), 0.002, 0.12, 0.8), 0.02)
		"hurt":  # você levou dano: baque abafado
			o = mix(svf(punch(0.6), 900.0, 500.0, 0.7, 0), env(osc(0.18, 160.0, 90.0, 1), 0.002, 0.06, 0.35))
		"heart":  # vida baixa
			o = mix(env(osc(0.15, 70.0, 45.0), 0.004, 0.05, 1.0), env(osc(0.13, 62.0, 40.0), 0.004, 0.04, 0.8), 0.17)
		"ricochet":  # tiro rebatendo: "ptiuuu"
			o = mix(env(osc(0.18, 2800.0, 900.0, 0, 0.03, 30.0), 0.001, 0.07, 0.5), env(clang(2000.0, 0.15, 0.03), 0.0005, 0.03, 0.5))
		"chainhop":  # tiro saltando para outro inimigo: zap elétrico
			o = mix(env(svf(osc(0.1, 1400.0, 500.0, 2), 3000.0, 1200.0, 1.0, 0), 0.001, 0.04, 0.6), env(crystal(2600.0, 0.15, 0.04), 0.0005, 0.04, 0.3))
		# ---------- sombras
		"orb":  # orbe sombrio: zumbido grave ondulando
			o = env(svf(osc(0.3, 220.0, 160.0, 2, 0.05, 9.0), 1200.0, 500.0, 2.0, 0), 0.01, 0.12, 0.7)
			o = reverb(mix(o, whoosh(0.2, 600.0, 1400.0, 1.4, 0.3), 0.0, 0.5), 0.2, 0.8, 0.3)
		"chain":  # corrente: elos tilintando + puxão
			o = whoosh(0.25, 900.0, 2500.0, 1.6, 0.3)
			for k in range(5):
				o = mix(o, env(clang(randf_range(1500.0, 2600.0), 0.12, 0.03), 0.0005, 0.03, 0.4), 0.03 + k * 0.035)
			o = mix(o, punch(0.4), 0.2, 0.6)
		"portal":  # marca no chão: varredura mística
			o = hump(svf(noise(0.45), 300.0, 2400.0, 5.0, 1), 0.5, 0.8)
			o = reverb(mix(o, env(osc(0.45, 220.0, 330.0, 3, 0.03, 7.0), 0.05, 0.2, 0.4)), 0.35, 1.1, 0.5)
		"tp":  # teleporte: implosão + estouro
			o = hump(svf(noise(0.18), 3000.0, 300.0, 2.0, 1), 0.95, 0.8)
			o = reverb(mix(o, punch(0.7), 0.17, 0.9), 0.3, 1.0, 0.5)
		"blackhole":  # buraco negro: ronco grave crescendo
			var dr := mix(osc(1.4, 55.0, 70.0, 2), osc(1.4, 55.6, 71.0, 2), 0.0, 0.9)
			dr = mix(dr, osc(1.4, 82.0, 104.0, 2), 0.0, 0.5)
			o = hump(svf(dr, 150.0, 700.0, 2.5, 0), 0.75, 1.0)
			o = reverb(mix(o, hump(svf(noise(1.4), 200.0, 900.0, 4.0, 1), 0.8, 0.5)), 0.3, 1.4, 0.8)
		"bhend":  # explosão final do buraco negro
			o = env(osc(1.0, 65.0, 24.0), 0.003, 0.35, 1.0)
			o = mix(o, env(svf(noise(1.0), 1600.0, 150.0, 0.8, 0), 0.002, 0.25, 1.0))
			o = mix(o, grains(0.8, 20, 800.0, 3500.0, 0.03, 1.8), 0.03, 0.4)
			o = reverb(sat(o, 0.6), 0.35, 1.5, 1.0)
		"shadow":  # névoa sombria: vento escuro + sussurro
			o = mix(hump(svf(noise(0.35), 200.0, 700.0, 1.2, 0), 0.3, 1.0), hump(svf(noise(0.3), 2800.0, 3400.0, 6.0, 1), 0.5, 0.3))
		_:
			o = env(osc(0.05, 440.0, 440.0), 0.001, 0.02, 0.5)
	return norm(o, 0.85)
