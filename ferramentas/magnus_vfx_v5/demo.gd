extends Node3D
const MODEL=preload("res://assets/brom/3d/brom.glb")
const IMPACT=preload("res://assets/brom/efeitos/v5/impacto_terreno.tscn")
const SEC=preload("res://assets/brom/efeitos/v5/kit_secundarios.tscn")
const TRAIL=preload("res://assets/brom/efeitos/v5/rastro_martelo.tscn")
const FRACTURE=preload("res://assets/brom/efeitos/v5/terreno_fraturavel.tscn")
const FLOOR=preload("res://shaders/magnus_v5/solo.gdshader")
var hero: Node3D
var anim: AnimationPlayer
var fx: Node3D
var terrain: Node3D
var trail: Node3D
var ground: MeshInstance3D
var camera: Camera3D
var title_label: Label
var status_label: Label
var capture:=false
var test_only:=false
var dark:=false
var close_view:=false
var only_q:=false
var output:=""
var secondary:Node3D
var body_fx:Node3D
var extras:Array[Node3D]=[]
var rage_waves:Array[Node3D]=[]
var rage_trails:Array[Node3D]=[]
var rage_terrains:Array[Node3D]=[]
var rage_fx:Array[Node3D]=[]
var emission_mats:Array[Dictionary]=[]
var rage_bar:ProgressBar
var rage_label:Label
var filter_key:=""
var specs=[
	{"key":"B1","title":"MARTELADA • VARRIDA","clip":"attack","impact":0.10,"contact_ratio":0.36,"radius":3.0,"power":0.50,"offset":0.0,"frames":38},
	{"key":"B2","title":"MARTELADA • GOLPE PESADO","clip":"attack2","impact":0.14,"contact_ratio":0.40,"radius":2.25,"power":0.74,"offset":1.38,"frames":48},
	{"key":"Q","title":"TERREMOTO","clip":"q_terremoto","impact":0.35,"contact_ratio":0.38,"radius":5.625,"power":1.0,"offset":1.0,"frames":70},
	{"key":"E","title":"RUGIDO • IMPARÁVEL","clip":"rugido","impact":0.0,"contact_ratio":0.0,"radius":6.6667,"power":0.65,"offset":0.0,"frames":91},
	{"key":"SHIFT","title":"AVALANCHE","clip":"dash","impact":0.14,"contact_ratio":0.0,"radius":4.6667,"power":0.6,"offset":0.0,"frames":38},
	{"key":"PASSIVA","title":"FÚRIA • BATER E APANHAR","clip":"hurt","impact":0.0,"contact_ratio":0.0,"radius":0.0,"power":0.0,"offset":0.0,"frames":60},
	{"key":"R","title":"COLOSSO DE FÚRIA","clip":"ult_colosso","impact":0.45,"contact_ratio":0.30,"radius":6.25,"power":1.16,"offset":0.0,"frames":234}
]
func _ready():
	for a in OS.get_cmdline_user_args():
		if a=="--capture":capture=true
		if a=="--test":test_only=true
		if a=="--dark":dark=true
		if a=="--close":close_view=true
		if a=="--q-only":only_q=true
		if a.begins_with("--key="):filter_key=a.trim_prefix("--key=")
		if a.begins_with("--out="):output=a.trim_prefix("--out=")
	if output.is_empty():output=ProjectSettings.globalize_path("user://captures")
	DirAccess.make_dir_recursive_absolute(output)
	setup_scene()
	if capture or test_only:call_deferred("render_all")
	else:
		call_deferred("preview")
func setup_scene():
	var world=WorldEnvironment.new();world.environment=Environment.new()
	world.environment.background_mode=Environment.BG_COLOR
	world.environment.background_color=Color("#494038")
	world.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color=Color("#dfc7a5")
	world.environment.ambient_light_energy=0.34
	add_child(world)
	var sun=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-57,-31,0);sun.light_energy=0.76;sun.shadow_enabled=true;sun.directional_shadow_max_distance=25;add_child(sun)
	var fill=DirectionalLight3D.new();fill.rotation_degrees=Vector3(-38,125,0);fill.light_energy=0.24;fill.light_color=Color("#d4e3ff");add_child(fill)
	ground=MeshInstance3D.new();var plane=PlaneMesh.new();plane.size=Vector2(40,40);ground.mesh=plane
	var mat=ShaderMaterial.new();mat.shader=FLOOR;mat.set_shader_parameter("dark",1.0 if dark else 0.0);ground.material_override=mat;add_child(ground)
	hero=MODEL.instantiate();add_child(hero);anim=find_anim(hero);collect_emission(hero)
	camera=Camera3D.new();camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.size=13.0
	add_child(camera);camera.position=Vector3(4,15,7.8);camera.look_at(Vector3(0,0,0.6));camera.current=true
	var ui=CanvasLayer.new();add_child(ui)
	var panel=PanelContainer.new();panel.position=Vector2(18,15);var style=StyleBoxFlat.new();style.bg_color=Color(0.065,0.045,0.03,0.88);style.content_margin_left=16;style.content_margin_right=16;style.content_margin_top=9;style.content_margin_bottom=9;style.corner_radius_top_left=8;style.corner_radius_top_right=8;style.corner_radius_bottom_left=8;style.corner_radius_bottom_right=8
	panel.add_theme_stylebox_override("panel",style);ui.add_child(panel)
	title_label=Label.new();title_label.add_theme_font_size_override("font_size",22);title_label.modulate=Color("#ffe7c3");panel.add_child(title_label)
	status_label=Label.new();status_label.position=Vector2(18,505);status_label.text="ARENA OF ASCENDANTS  /  ESTUDO VFX NO GODOT 4";status_label.add_theme_color_override("font_color",Color("#e1d0b5") if dark else Color("#251d18"));status_label.add_theme_font_size_override("font_size",15);ui.add_child(status_label)
	rage_label=Label.new();rage_label.position=Vector2(18,56);rage_label.text="FÚRIA";rage_label.add_theme_font_size_override("font_size",13);rage_label.add_theme_color_override("font_color",Color("#fff0ca"));ui.add_child(rage_label)
	rage_bar=ProgressBar.new();rage_bar.position=Vector2(18,76);rage_bar.size=Vector2(174,12);rage_bar.max_value=100;rage_bar.show_percentage=false
	var bg=StyleBoxFlat.new();bg.bg_color=Color(0.09,0.06,0.05,0.90);bg.corner_radius_top_left=3;bg.corner_radius_top_right=3;bg.corner_radius_bottom_left=3;bg.corner_radius_bottom_right=3
	var fillbar=StyleBoxFlat.new();fillbar.bg_color=Color("#ed812a");fillbar.corner_radius_top_left=3;fillbar.corner_radius_bottom_left=3;fillbar.corner_radius_top_right=3;fillbar.corner_radius_bottom_right=3
	rage_bar.add_theme_stylebox_override("background",bg);rage_bar.add_theme_stylebox_override("fill",fillbar);ui.add_child(rage_bar)
func collect_emission(n:Node):
	if n is MeshInstance3D and n.mesh:
		for i in n.mesh.get_surface_count():
			var m=n.get_active_material(i)
			if m is StandardMaterial3D and m.emission_enabled and m.emission_texture:
				var dup=m.duplicate() as StandardMaterial3D
				n.set_surface_override_material(i,dup)
				emission_mats.append({"mat":dup,"base":dup.emission_energy_multiplier})
	for c in n.get_children():collect_emission(c)
func body_heat(mult:float):
	for p in emission_mats:p.mat.emission_energy_multiplier=p.base*mult
func find_anim(n:Node)->AnimationPlayer:
	if n is AnimationPlayer:return n
	for c in n.get_children():
		var a=find_anim(c)
		if a:return a
	return null
func find_skel(n:Node)->Skeleton3D:
	if n is Skeleton3D:return n
	for c in n.get_children():
		var a=find_skel(c)
		if a:return a
	return null
func new_secondary(k:String,r:float,seed_value:int,arc:float=TAU)->Node3D:
	var n=SEC.instantiate();add_child(n);n.configure(k,r,seed_value,arc,dark);extras.append(n);return n
func new_trail(clip:String,start:float,contact:float,hit:float,end:float=-1.0)->Node3D:
	var n=TRAIL.instantiate();add_child(n);n.configure(find_skel(hero),anim,clip,start,contact,hit,end);extras.append(n);return n
func new_crater(r:float,power:float,offset:float,seed_value:int)->Array:
	var f=IMPACT.instantiate();add_child(f);f.position=Vector3(0,0,offset);f.setup(r,power,seed_value,"debris_only",dark);extras.append(f)
	var g=FRACTURE.instantiate();add_child(g);g.configure(ground,r,seed_value,f.position);extras.append(g)
	return [f,g]
func start_spec(d:Dictionary):
	for n in extras:
		if is_instance_valid(n):
			if n.has_method("reset"):n.reset()
			n.queue_free();remove_child(n)
	extras.clear();rage_waves.clear();rage_trails.clear();rage_terrains.clear();rage_fx.clear()
	fx=null;terrain=null;trail=null;secondary=null;body_fx=null
	hero.position=Vector3.ZERO;hero.rotation=Vector3.ZERO;body_heat(1.0)
	var key:String=d.key
	if key in ["B2","Q","R"]:
		var pair=new_crater(d.radius,d.power,d.offset,(163 if key=="R" else 97+d.frames));fx=pair[0];terrain=pair[1]
		trail=new_trail(d.clip,0.22 if key=="R" else 0.27,d.contact_ratio,d.impact)
	elif key=="B1":
		trail=new_trail("attack",0.28,0.36,0.10,0.45)
		secondary=new_secondary("slash",3.0,35,PI*0.85)
	elif key=="E":
		secondary=new_secondary("roar",d.radius,33);body_fx=new_secondary("body",1.0,34)
	elif key=="SHIFT":
		secondary=new_secondary("dash",d.radius,86)
	elif key=="PASSIVA":
		trail=new_trail("attack",0.28,0.36,0.10,0.45)
		secondary=new_secondary("slash",3.0,45,PI*0.85)
	if key=="R":
		rage_trails.append(new_trail("colosso_attack",0.28,0.36,0.10,0.45))
		rage_waves.append(new_secondary("shock",4.05,77,deg_to_rad(120)))
		rage_trails.append(new_trail("colosso_attack2",0.27,0.40,0.14))
		rage_waves.append(new_secondary("shock",4.725,78,deg_to_rad(150)))
		var p=new_crater(2.95,1.18,1.80,192);rage_fx.append(p[0]);rage_terrains.append(p[1])
		rage_trails.append(new_trail("colosso_q_terremoto",0.27,0.38,0.35))
		var q=new_crater(5.625,1.22,1.0,193);rage_fx.append(q[0]);rage_terrains.append(q[1])
		rage_waves.append(new_secondary("roar",6.6667,79))
		rage_waves.append(new_secondary("dash",4.6667,80));rage_waves[3].position.x=2.3333
		body_fx=new_secondary("body",1.0,81);body_fx.scale=Vector3(1.35,1.35,1.35)
	title_label.text=d.key+"   "+d.title
	camera.size=14.0 if key in ["R","E"] else 13.0
	if close_view:
		camera.position=Vector3(7,4.2,3.0);camera.look_at(Vector3(0,0.7,0.75));camera.size=7.4
	hero.position=Vector3.ZERO;hero.rotation=Vector3.ZERO
	rage_bar.visible=key in ["PASSIVA","E","R"];rage_label.visible=rage_bar.visible
func seek(clip:String,time:float):
	if anim.current_animation!=clip:anim.play(clip);anim.advance(0)
	anim.pause();anim.seek(clampf(time,0,anim.get_animation(clip).length-0.002),true)
func attack_pose(clip:String,t:float,hit:float,ratio:float):
	var d=anim.get_animation(clip).length
	var contact=d*ratio
	var at=contact*t/hit if t<hit else contact+(d-contact)*clampf((t-hit)/0.59,0,1)
	seek(clip,maxf(0.0,at))
func frame(d:Dictionary,t:float):
	var key:String=d.key
	hero.position=Vector3.ZERO;hero.rotation=Vector3.ZERO
	body_heat(1.0)
	if key=="R":
		frame_r(t);return
	if key=="E":
		seek("rugido",minf(t*2.0,anim.get_animation("rugido").length-0.002)) if t<0.65 else seek("idle",fmod(t-0.65,anim.get_animation("idle").length))
		secondary.pose(t);body_fx.pose(t);body_heat(1.0+1.05*(1.0-smoothstep(2.85,3.2,t))+1.8*exp(-t*5.5))
		rage_bar.value=30.0+15.0*smoothstep(0.0,0.14,t);rage_label.text="FÚRIA +15 • IMPARÁVEL 3,2 s"
		return
	if key=="SHIFT":
		var dt=t-0.14
		hero.rotation.y=PI*0.5;hero.position.x=lerpf(-2.3333,2.3333,clampf(dt/0.2,0,1))
		if dt<0.0:seek("idle",0.2)
		elif dt<0.2:seek("dash",dt/0.2*0.31)
		elif dt<0.55:seek("dash",lerpf(0.31,anim.get_animation("dash").length-0.002,(dt-0.2)/0.35))
		else:seek("idle",0.2)
		secondary.pose(dt);return
	if key=="PASSIVA":
		if t<0.75:seek("hurt",minf(t,anim.get_animation("hurt").length-0.002))
		elif t<1.20:seek("idle",0.2)
		elif t<1.95:attack_pose("attack",t-1.20,0.10,0.36)
		else:seek("idle",0.2)
		var p1=smoothstep(0.08,0.23,t);var p2=smoothstep(1.30,1.43,t)
		rage_bar.value=25.0+30.0*p1+45.0*p2;rage_label.text="FÚRIA • MEDIDOR ILUSTRATIVO"
		body_heat(1.0+0.7*p1+0.7*p2+1.4*exp(-pow((t-0.16)*10.0,2))+1.4*exp(-pow((t-1.38)*10.0,2)))
		trail.pose(t-1.20);secondary.pose(t-1.30);return
	if key=="Q" and t>1.24:
		hero.rotation.y=PI*0.5;hero.position.x=minf(4.3,(t-1.24)*3.9);seek("run",fmod((t-1.24)*1.15,anim.get_animation("run").length))
	else:attack_pose(d.clip,t,d.impact,d.contact_ratio)
	if is_instance_valid(fx):fx.andar(t-d.impact,1.72,true)
	if is_instance_valid(terrain):terrain.pose(t-d.impact,1.72)
	if is_instance_valid(trail):trail.pose(t)
	if is_instance_valid(secondary):secondary.pose(t-d.impact)
func frame_r(t:float):
	# Real 8 s transformation. Separate illustrative action inputs during the buff.
	var hit=0.45
	rage_bar.value=maxf(0,100.0*(1.0-t/8.0));rage_label.text="COLOSSO • TEMPO RESTANTE"
	body_heat(1.0+(1.45+0.22*sin(t*5.0))*(1.0-smoothstep(8.0,8.9,t)))
	if t<1.12:
		attack_pose("ult_colosso",t,0.45,0.30)
		title_label.text="R   COLOSSO DE FÚRIA • TRANSFORMAÇÃO"
	elif t>=2.10 and t<2.76:
		attack_pose("colosso_attack",t-2.10,0.10,0.36)
		title_label.text="R   COLOSSO • MARTELADA I"
	elif t>=2.85 and t<3.64:
		attack_pose("colosso_attack2",t-2.85,0.14,0.40)
		title_label.text="R   COLOSSO • MARTELADA II"
	elif t>=4.80 and t<5.74:
		attack_pose("colosso_q_terremoto",t-4.80,0.35,0.38)
		title_label.text="R   COLOSSO • TERREMOTO"
	elif t>=6.20 and t<6.85:
		seek("colosso_rugido",minf((t-6.2)*2.0,anim.get_animation("colosso_rugido").length-0.002))
		title_label.text="R   COLOSSO • RUGIDO"
	elif t>=7.03 and t<7.55:
		hero.rotation.y=PI*0.5;hero.position.x=4.6667*clampf((t-7.03)/0.2,0,1)
		seek("colosso_dash",minf((t-7.03)*1.75,anim.get_animation("colosso_dash").length-0.002))
		title_label.text="R   COLOSSO • AVALANCHE"
	elif t>=8.0:
		hero.position.x=4.6667;hero.rotation.y=PI*0.5
		seek("colosso_volta",minf((t-8.0)*1.45,anim.get_animation("colosso_volta").length-0.002))
		title_label.text="R   FIM DA TRANSFORMAÇÃO"
	else:
		if t>=7.55:hero.position.x=4.6667;hero.rotation.y=PI*0.5
		seek("colosso_idle",fmod(t,anim.get_animation("colosso_idle").length))
		title_label.text="R   COLOSSO DE FÚRIA"
	fx.andar(t-hit,1.72,true);terrain.pose(t-hit,1.72);trail.pose(t)
	rage_trails[0].pose(t-2.10);rage_waves[0].pose(t-2.20)
	rage_trails[1].pose(t-2.85);rage_waves[1].pose(t-2.99)
	rage_fx[0].andar(t-2.99,1.72,true);rage_terrains[0].pose(t-2.99,1.72)
	rage_trails[2].pose(t-4.80)
	rage_fx[1].andar(t-5.15,1.72,true);rage_terrains[1].pose(t-5.15,1.72)
	rage_waves[2].pose(t-6.20);rage_waves[3].pose(t-7.03)
	body_fx.position=hero.position;body_fx.pose(t-6.20)
func render_all():
	print("RENDER ",DisplayServer.get_name()," / ",RenderingServer.get_video_adapter_name())
	for d in specs:
		if only_q and d.key!="Q":continue
		if not filter_key.is_empty() and d.key!=filter_key:continue
		start_spec(d)
		var start=0;var stop:int=d.frames
		if test_only:
			start=int((d.impact+0.14)*25);stop=start+1
			if d.key=="PASSIVA":start=34;stop=35
			if d.key=="E":start=8;stop=9
			if d.key=="R":start=76;stop=77
		for i in range(start,stop):
			frame(d,float(i)/25.0)
			await RenderingServer.frame_post_draw
			var img=get_viewport().get_texture().get_image()
			var path=output+"/"+d.key+"_%03d.png"%i
			var err=img.save_png(path)
			if err!=OK:push_error("Falha PNG "+str(err));get_tree().quit(1);return
		print("CAPTURADO ",d.key," ",stop-start)
	get_tree().quit()
func preview():
	while true:
		for d in specs:
			start_spec(d)
			for i in d.frames:
				frame(d,float(i)/25.0)
				await get_tree().create_timer(0.04).timeout
