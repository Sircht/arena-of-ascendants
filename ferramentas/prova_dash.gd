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
func _init() -> void:
    print('ETAPA boot')
    DisplayServer.window_set_size(Vector2i(960, 540))
    var cena = load('res://main.tscn').instantiate()
    root.add_child.call_deferred(cena)
    await create_timer(4.0).timeout
    print('ETAPA selecao treino')
    cena.my_cls = 'aion'
    load('res://interface/ui_hub.gd').go_select(cena, 'treino')
    await create_timer(2.0).timeout
    cena.my_cls = 'aion'
    print('ETAPA begin')
    cena.begin()
    cena.hide()
    var sim = _sim_atual(cena)
    for i in range(60):
        await create_timer(1.0).timeout
        sim = _sim_atual(cena)
        print('ETAPA sim ', sim, ' state=', sim.get('state'), ' P=', sim.get('P'))
        if sim != cena and sim.state == 'play' and sim.P.size() >= 1:
            break
    if sim == cena or sim.P.size() < 1:
        print('ETAPA sem lutador')
        quit(2)
        return
    sim.card_open = false
    await create_timer(1.0).timeout
    var m = sim.P[0]
    print('DASH_DIAG cls=', m.cls, ' bot=', m.bot, ' P=', sim.P.size(), ' gv=', sim.gv('dash_preciso', 1.0), ' corrida=', m.atlas_corrida_t, ' preciso=', sim._dash_preciso(m)); m.bot = false; m.atlas_corrida_t = -1.0; print('DASH_CENTER=', sim.CENTER, ' HALF3D=', sim.HALF3D, ' obstaculos=', sim.obstacles.size())
    m.x = sim.CENTER.x
    m.y = sim.CENTER.y
    m.sx = 0.0
    m.sy = 0.0
    m.lock = 0.0
    root.warp_mouse(Vector2(580, 270))
    await create_timer(0.3).timeout
    m.ax = sim.CENTER.x + 80.0; m.ay = sim.CENTER.y; sim.do_shift(m)
    print('DASH_CURTO destino=', m.dash_destino_x, ',', m.dash_destino_y, ' dash=', m.dash)
    for i in range(12):
        await create_timer(0.1).timeout
        print('DASH_CURTO t=', i, ' pos=', m.x, ',', m.y, ' dash=', m.dash, ' sx=', m.sx, ' sy=', m.sy)
        await _capturar('dash-curto-%02d.png' % i)
    var px0: float = m.x
    var py0: float = m.y
    await create_timer(1.0).timeout
    print('DASH_CURTO deriva_sem_input_px=', Vector2(m.x - px0, m.y - py0).length())
    m.x = sim.CENTER.x + sim.HALF3D.x - 260.0
    m.y = sim.CENTER.y - sim.HALF3D.y + 180.0
    m.sx = 0.0
    m.sy = 0.0
    m.lock = 0.0
    m.dash = 0.0
    if m.cd is Dictionary:
        m.cd['s'] = 0.0
    root.warp_mouse(Vector2(950, 30))
    await create_timer(0.3).timeout
    m.ax = 950.0; m.ay = 30.0; sim.do_shift(m)
    print('DASH_PAREDE destino=', m.dash_destino_x, ',', m.dash_destino_y, ' dash=', m.dash)
    for i in range(16):
        await create_timer(0.1).timeout
        print('DASH_PAREDE t=', i, ' pos=', m.x, ',', m.y, ' dash=', m.dash, ' sx=', m.sx, ' sy=', m.sy)
        await _capturar('dash-parede-%02d.png' % i)
    px0 = m.x
    py0 = m.y
    await create_timer(1.0).timeout
    print('DASH_PAREDE deriva_sem_input_px=', Vector2(m.x - px0, m.y - py0).length())
    quit(0)
