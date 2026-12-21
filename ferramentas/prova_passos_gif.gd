extends SceneTree
var cena
var frames := 0
func _initialize() -> void:
    DirAccess.make_dir_recursive_absolute("/tmp/frames_passos")
    Engine.set_meta("arena3d_partida", {"acc_name": "Teste", "f_name": "Teste", "my_cls": "war", "diff": 1, "ffa_n": 8})
    cena = load("res://arena3d/jogo_base.tscn").instantiate()
    root.add_child(cena)
func _process(_d: float) -> bool:
    frames += 1
    if frames >= 280 and frames <= 430 and frames % 7 == 0:
        root.get_texture().get_image().save_png("/tmp/frames_passos/f%03d.png" % frames)
    if frames > 440:
        quit()
        return true
    return false
