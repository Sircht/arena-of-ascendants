extends SceneTree
const Passos = preload("res://mundo/passos.gd")
func _init() -> void:
    var falhas := 0
    var centro := Vector2(1000, 1000)
    var casos := [[Vector2(400,400),"grama"],[Vector2(1600,400),"gelo"],[Vector2(400,1600),"areia"],[Vector2(1600,1600),"lava"],[Vector2(1000,1000),"pedra"]]
    for c in casos:
        if Passos.superficie_em("ilha", c[0], centro, 24.0) != c[1]:
            falhas += 1; printerr("superficie errada: ", c)
    if Passos.superficie_em("dojo", Vector2.ZERO, centro, 24.0) != "madeira": falhas += 1
    if absf(Passos.intervalo_s(6.5) - 0.5) > 0.01: falhas += 1; printerr("cadencia")
    var perto := Passos.audibilidade(3.0, false)
    var longe := Passos.audibilidade(12.0, false)
    if not (float(longe["corte_hz"]) < float(perto["corte_hz"]) and float(longe["vol_db"]) < float(perto["vol_db"])): falhas += 1
    if float(Passos.audibilidade(0.0, true)["vol_db"]) > -12.0: falhas += 1
    if Passos.pan_de(Vector2(-8,0)) >= 0.0 or Passos.pan_de(Vector2(8,0)) <= 0.0: falhas += 1
    for sup in Passos.SUPERFICIES:
        var a := Passos.gerar(sup, 0, 12000.0, 0.0)
        var b := Passos.gerar(sup, 1, 12000.0, 0.0)
        var m := Passos.medir(a)
        print(sup, " dur=", m["dur_s"], " pico=", m["pico"], " rms=", m["rms"])
        if float(m["dur_s"]) > 0.22 or float(m["pico"]) > 0.6 or a.data == b.data: falhas += 1
    var ui := FileAccess.get_file_as_string("res://data/configuracoes.json")
    if not ui.contains("\"passos\""): falhas += 1; printerr("slider passos")
    print("TESTE_PASSOS falhas=", falhas)
    quit(1 if falhas > 0 else 0)
