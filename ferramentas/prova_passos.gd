extends SceneTree
const Passos = preload("res://mundo/passos.gd")
# Prova de audio: 4 passos (0,5 s) por superficie, proprio centralizado;
# depois outro heroi se aproximando (pan -0,6 -> 0,6, timbre abre antes do volume).
func _init() -> void:
    var sr := Passos.TAXA
    var total := int(16.0 * sr)
    var mix := PackedFloat32Array(); mix.resize(total * 2)
    var t := 0.25
    for sup in Passos.SUPERFICIES:
        for k in 4:
            _colar(mix, Passos.gerar(sup, k, 12000.0, 0.0), t, -15.0); t += 0.5
    for k in 8:
        var dist := lerpf(14.0, 3.0, float(k) / 7.0)
        var aud := Passos.audibilidade(dist, false)
        _colar(mix, Passos.gerar("pedra", k % 4, float(aud["corte_hz"]), lerpf(-0.6, 0.6, float(k) / 7.0)), t, float(aud["vol_db"])); t += 0.5
    var dados := PackedByteArray(); dados.resize(total * 4)
    for i in total:
        dados.encode_s16(i * 4, int(clampf(mix[i * 2], -1.0, 1.0) * 32767.0))
        dados.encode_s16(i * 4 + 2, int(clampf(mix[i * 2 + 1], -1.0, 1.0) * 32767.0))
    DirAccess.make_dir_recursive_absolute("res://docs")
    var ok := Passos.montar(dados).save_to_wav("res://docs/prova-passos.wav")
    print("PROVA_PASSOS wav=", ok)
    quit(0 if ok == OK else 1)
func _colar(mix: PackedFloat32Array, s: AudioStreamWAV, t: float, vol_db: float) -> void:
    var ini := int(t * Passos.TAXA)
    var g := pow(10.0, vol_db / 20.0)
    for i in s.data.size() / 4:
        var j := ini + i
        if j * 2 + 1 >= mix.size(): break
        mix[j * 2] += float(s.data.decode_s16(i * 4)) / 32768.0 * g
        mix[j * 2 + 1] += float(s.data.decode_s16(i * 4 + 2)) / 32768.0 * g
