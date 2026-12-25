extends SceneTree
## Dojo bonito (mapa principal) + dummy travado: costas testáveis.
func _init() -> void:
    var falhas := 0
    var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/dojo.json"))
    if not bool(cfg.get("dummies", {}).get("travar_orientacao", false)):
        falhas += 1; push_error("travar_orientacao deveria ser true")
    var img := Image.load_from_file("res://assets/arena3d/dojo_piso.png")
    if img == null:
        falhas += 1; push_error("piso do Dojo não carregou")
    else:
        var sat := 0; var total := 0
        for y in range(0, img.get_height(), 8):
            for x in range(0, img.get_width(), 8):
                var c := img.get_pixel(x, y); total += 1
                var mx: float = max(c.r, max(c.g, c.b)); var mn: float = min(c.r, min(c.g, c.b))
                if mx - mn > 0.45 and mx > 0.55: sat += 1
        var frac := float(sat) / float(max(total, 1))
        print("piso: fração saturada = ", frac)
        if frac > 0.03:
            falhas += 1; push_error("piso ainda saturado")
    print("TESTE_DOJO_BELEZA ", "OK" if falhas == 0 else "FALHOU")
    quit(0 if falhas == 0 else 1)
