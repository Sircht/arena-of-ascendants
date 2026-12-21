extends SceneTree
func _capturar(nome: String) -> void:
    await process_frame
    await process_frame
    var img := root.get_texture().get_image()
    if img:
        img.save_png('/tmp/' + nome)
func _sim_atual(cena: Node):
    var atual = current_scene
    if atual != null and atual.get('sim') != null:
        return atual.sim
    return cena
func _tecla(codigo: Key, apertada: bool) -> void:
    var ev := InputEventKey.new()
    ev.keycode = codigo
    ev.physical_keycode = codigo
    ev.pressed = apertada
    Input.parse_input_event(ev)
func _init() -> void:
    DisplayServer.window_set_size(Vector2i(960, 540))
    var cena = load('res://main.tscn').instantiate()
    root.add_child.call_deferred(cena)
    await create_timer(4.0).timeout
    cena.my_cls = 'war'
    load('res://interface/ui_hub.gd').go_select(cena, 'treino')
    await create_timer(2.0).timeout
    cena.my_cls = 'war'
    cena.begin()
    cena.hide()
    var sim = _sim_atual(cena)
    for i in range(60):
        await create_timer(1.0).timeout
        sim = _sim_atual(cena)
        if sim != cena and sim.state == 'play' and sim.P.size() >= 1:
            break
    sim.card_open = false
    await create_timer(1.0).timeout
    var m = sim.P[0]
    print('DASH_DIAG cls=', m.cls, ' bot=', m.bot, ' preciso=', sim._dash_preciso(m), ' CENTER=', sim.CENTER, ' HALF3D=', sim.HALF3D)
    m.x = sim.CENTER.x; m.y = sim.CENTER.y; m.sx = 0.0; m.sy = 0.0; m.lock = 0.0
    await _capturar('dash-00-inicio.png')
    m.ax = sim.CENTER.x + 80.0; m.ay = sim.CENTER.y; sim.do_shift(m)
    print('DASH_CURTO destino=', m.dash_destino_x, ',', m.dash_destino_y, ' dash=', m.dash)
    for i in range(10):
        await create_timer(0.08).timeout
        print('DASH_CURTO t=', i, ' pos=', m.x, ',', m.y, ' dash=', m.dash, ' sx=', m.sx)
        await _capturar('dash-1%d-curto.png' % i)
    var px0: float = m.x; var py0: float = m.y
    await create_timer(1.0).timeout
    print('DASH_CURTO deriva_sem_input_px=', Vector2(m.x - px0, m.y - py0).length())
    _tecla(KEY_A, true)
    for i in range(6):
        await create_timer(0.1).timeout
        await _capturar('dash-2%d-wasd.png' % i)
    _tecla(KEY_A, false)
    print('DASH_WASD pos=', m.x, ',', m.y, ' andou_esquerda_px=', px0 - m.x)
    await create_timer(0.5).timeout
    m.x = sim.CENTER.x + sim.HALF3D.x - 260.0; m.y = sim.CENTER.y - sim.HALF3D.y + 180.0
    m.sx = 0.0; m.sy = 0.0; m.lock = 0.0; m.dash = 0.0
    if m.cd is Dictionary:
        m.cd['s'] = 0.0
    await _capturar('dash-30-parede-inicio.png')
    m.ax = 950.0; m.ay = 30.0; sim.do_shift(m)
    print('DASH_PAREDE destino=', m.dash_destino_x, ',', m.dash_destino_y, ' dash=', m.dash)
    for i in range(14):
        await create_timer(0.08).timeout
        print('DASH_PAREDE t=', i, ' pos=', m.x, ',', m.y, ' dash=', m.dash, ' sx=', m.sx, ' sy=', m.sy)
        await _capturar('dash-4%d-parede.png' % i)
    px0 = m.x; py0 = m.y
    await create_timer(1.0).timeout
    print('DASH_PAREDE deriva_sem_input_px=', Vector2(m.x - px0, m.y - py0).length())
    _tecla(KEY_S, true)
    for i in range(6):
        await create_timer(0.1).timeout
        await _capturar('dash-5%d-wasd.png' % i)
    _tecla(KEY_S, false)
    print('DASH_PAREDE_WASD pos=', m.x, ',', m.y, ' andou_baixo_px=', m.y - py0)
    quit(0)
