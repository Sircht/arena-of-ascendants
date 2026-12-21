extends SceneTree

func _initialize():
	provar.call_deferred()

func provar():
	var pasta = OS.get_cmdline_user_args()[0] + "/"
	var viewport = SubViewport.new()
	viewport.size = Vector2i(720,720)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var modelo = load("res://assets/war/3d/imperial.glb").instantiate()
	viewport.add_child(modelo)
	var ap = modelo.find_children("*", "AnimationPlayer")[0]
	var rig = modelo.find_children("*","Skeleton3D")[0]
	print("Ossos ",rig.get_bone_count()," clipes ",ap.get_animation_list())
	var cam = Camera3D.new()
	viewport.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 3.42
	cam.environment = Environment.new()
	cam.environment.background_mode = Environment.BG_COLOR
	cam.environment.background_color = Color("696575")
	cam.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color = Color.WHITE
	cam.environment.ambient_light_energy = 0.74
	for ang in [-34,145]:
		var luz = DirectionalLight3D.new()
		viewport.add_child(luz)
		luz.rotation_degrees=Vector3(-38,ang,0)
		luz.light_energy=1.55
	ap.play("idle")
	ap.advance(0)
	ap.pause()
	for i in range(52):
		var a = deg_to_rad([0,90,180,60][i] if i<4 else (i-4)*7.5)
		var alvo = Vector3(.46,1,0) if i==0 else Vector3(.46,1,.49)
		cam.position = alvo + Vector3(sin(a)*6,1,cos(a)*6)
		cam.look_at(alvo)
		if i>=4:
			ap.play("run")
			ap.seek(fmod((i-4)*.04,.64),true)
			ap.pause()
		await RenderingServer.frame_post_draw
		viewport.get_texture().get_image().save_png(pasta+str(i).pad_zeros(2)+".png")
	ap.play("idle")
	ap.seek(0,true)
	ap.pause()
	cam.position = Vector3(.46,6.1961524,-2.65)
	cam.look_at(Vector3(.46,1,.35))
	await RenderingServer.frame_post_draw
	viewport.get_texture().get_image().save_png(pasta+"elevacao60.png")
	load("res://arena3d/kaykit_retarget.gd").adicionar(ap,rig,{"die":"Death_A","hurt":"Hit_A"},"imperial")
	cam.size=4.8
	cam.position=Vector3(5,2.6,4)
	cam.look_at(Vector3(.32,1,.47))
	for n in ap.get_animation_list():
		ap.play(n)
		for i in range(9):
			ap.seek(ap.get_animation(n).length*i/8,true)
			ap.pause()
			await RenderingServer.frame_post_draw
			viewport.get_texture().get_image().save_png(pasta+n.replace("/","_")+str(i)+".png")
	# A cena de origem da biblioteca fica fora da árvore do teste.
	var biblioteca = load("res://arena3d/kaykit_retarget.gd")
	if biblioteca._origem.has("sk"):
		biblioteca._origem.sk.free()
		biblioteca._origem.clear()
	biblioteca._feitas.clear()
	quit()
