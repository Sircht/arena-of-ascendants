extends Node3D
const BODY=preload("res://shaders/magnus_v5/brasa_corpo.gdshader")
const WAVE=preload("res://shaders/magnus_v5/onda_pressao.gdshader")
const DASH=preload("res://shaders/magnus_v5/avalanche_faixa.gdshader")
const DUST=preload("res://shaders/magnus_v5/poeira_impacto.gdshader")
var kind:="roar"
var radius:=6.667
var rng:=RandomNumberGenerator.new()
var wave_nodes:Array[MeshInstance3D]=[]
var wave_mats:Array[ShaderMaterial]=[]
var dust:Array[Dictionary]=[]
var dash_mats:Array[ShaderMaterial]=[]
var sparks:MultiMeshInstance3D
var spark_data:Array[Dictionary]=[]
var duration:=0.75
var body_mats:Array[ShaderMaterial]=[]
func _mesh(v:PackedVector3Array,uv:PackedVector2Array,idx:PackedInt32Array)->ArrayMesh:
	var a=[];a.resize(Mesh.ARRAY_MAX);a[Mesh.ARRAY_VERTEX]=v;a[Mesh.ARRAY_TEX_UV]=uv;a[Mesh.ARRAY_INDEX]=idx
	var m=ArrayMesh.new();m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a);return m
func _node(mesh:Mesh,mat:Material)->MeshInstance3D:
	var n=MeshInstance3D.new();n.mesh=mesh;n.material_override=mat;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(n);return n
func configure(k:String,r:float,seed_value:int,arc:float=TAU,dark_floor:bool=false):
	kind=k;radius=r;rng.seed=seed_value
	if kind=="roar":
		_ring(TAU,0.30,false,0.04)
		_ring(TAU,0.43,false,0.075)
		_dust(22,dark_floor)
		duration=0.92
	elif kind=="shock":
		_ring(arc,0.30,true,0.045)
		_ring(arc,0.18,true,0.11)
		_dust(14,dark_floor,arc)
		_sparks(24,arc)
		duration=0.74
	elif kind=="dash":
		_dash(0.085,0.0,0.53,true);_dash(0.67,0.43,0.30);_dash(0.62,-0.43,0.27)
		_dust(16,dark_floor);_sparks(20,TAU)
		duration=0.85
	elif kind=="body":
		_body();duration=3.2
	elif kind=="slash":
		_sparks(16,PI*0.85)
		duration=0.48
	visible=false
func _ring(arc:float,width:float,molten:bool,height:float):
	var v=PackedVector3Array();var uvs=PackedVector2Array();var idx=PackedInt32Array()
	for i in 97:
		var u=float(i)/96.0;var a=lerpf(-arc*0.5,arc*0.5,u)
		var taper=1.0 if arc>6.2 else smoothstep(0.0,0.11,u)*smoothstep(0.0,0.11,1.0-u)
		var wr=0.025*sin(a*19.0)+0.02*sin(a*9.0+0.6)
		for j in 2:
			var rr=(1.0-width*taper if j==0 else 1.0)+wr*taper
			v.append(Vector3(sin(a)*rr,height,cos(a)*rr));uvs.append(Vector2(u,float(j)))
		if i>0:
			var b=(i-1)*2;idx.append_array(PackedInt32Array([b,b+1,b+3,b,b+3,b+2]))
	var m=ShaderMaterial.new();m.shader=WAVE;m.set_shader_parameter("molten",molten)
	wave_nodes.append(_node(_mesh(v,uvs,idx),m));wave_mats.append(m)
func _dash(y:float,z:float,width:float,floor_strip:bool=false):
	var v=PackedVector3Array();var uv=PackedVector2Array();var idx=PackedInt32Array()
	for i in 41:
		var u=float(i)/40.0;var x=lerpf(-radius*0.5,radius*0.5,u)
		var taper=0.10+0.90*sin(PI*u)
		var wob=sin(u*11.0+z*2.0)*0.05
		for j in 2:
			var s=1.0 if j==0 else -1.0
			v.append(Vector3(x,y,z+s*width*taper) if floor_strip else Vector3(x,y+wob+s*width*taper,z+0.16*sin(u*6.0)*s));uv.append(Vector2(u,float(j)))
		if i>0:
			var b=(i-1)*2;idx.append_array(PackedInt32Array([b,b+1,b+3,b,b+3,b+2]))
	var m=ShaderMaterial.new();m.shader=DASH;_node(_mesh(v,uv,idx),m);dash_mats.append(m)
func _body():
	for i in 6:
		var side=-1.0 if i<3 else 1.0
		var tier=i%3
		var a=side*0.35+float(tier)*0.6
		var p=Vector3(side*(0.91+0.11*tier),0.88+0.13*tier,-0.42+0.29*tier)
		var mesh=QuadMesh.new();mesh.size=Vector2(rng.randf_range(0.30,0.47),rng.randf_range(0.95,1.40))
		var m=ShaderMaterial.new();m.shader=BODY;m.set_shader_parameter("phase",rng.randf_range(0,20))
		var n=_node(mesh,m);n.position=p;n.rotation.y=a+PI*0.35
		body_mats.append(m)
func _dust(n:int,dark_floor:bool,arc:float=TAU):
	var plane=PlaneMesh.new();plane.size=Vector2.ONE*2
	for i in n:
		var m=ShaderMaterial.new();m.shader=DUST;m.set_shader_parameter("phase",rng.randf_range(0,20));m.set_shader_parameter("tint",Color(0.35,0.28,0.23) if dark_floor else Color(0.62,0.51,0.39))
		var n3=_node(plane,m)
		var a=rng.randf_range(-arc/2,arc/2)
		dust.append({"node":n3,"mat":m,"dir":Vector2(sin(a),cos(a)),"delay":rng.randf_range(0.0,0.14),"size":rng.randf_range(0.34,0.75),"lane":rng.randf_range(-0.55,0.55),"at":rng.randf()})
func _sparks(count:int,arc:float):
	var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p=[Vector3(0,0,-1.0),Vector3(0.21,0.12,0.35),Vector3(-0.18,0.15,0.29),Vector3(0,-0.09,0.10),Vector3(0,0,1.0)]
	for f in [[0,1,2],[0,2,3],[0,3,1],[4,2,1],[4,3,2],[4,1,3]]:
		for i in f:st.add_vertex(p[i])
	var mm=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=st.commit();mm.instance_count=count
	var m=StandardMaterial3D.new();m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;m.albedo_color=Color(1.0,0.48,0.07);m.emission_enabled=true;m.emission=Color(1.0,0.22,0.03);m.emission_energy_multiplier=0.6
	sparks=MultiMeshInstance3D.new();sparks.multimesh=mm;sparks.material_override=m;sparks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(sparks)
	for i in count:
		var a=rng.randf_range(-arc/2,arc/2)
		spark_data.append({"a":a,"v":rng.randf_range(2.4,5.5),"life":rng.randf_range(0.22,0.48),"s":rng.randf_range(0.035,0.085),"at":rng.randf(),"vy":rng.randf_range(0.4,2.7)})
func pose(t:float):
	visible=t>=0 and t<duration
	if not visible:return
	for m in body_mats:
		m.set_shader_parameter("time",t);m.set_shader_parameter("strength",(0.67+0.30*exp(-t*3.5))*(1.0-smoothstep(2.85,3.2,t)))
	for i in wave_nodes.size():
		var q=clampf((t-i*0.065)/0.46,0,1)
		var expand=lerpf(0.18,1.0,1-pow(1-q,2.0))*radius
		wave_nodes[i].scale=Vector3(expand,1,expand)
		wave_mats[i].set_shader_parameter("phase",clampf((t-i*0.07)/0.70,0,1))
		wave_mats[i].set_shader_parameter("strength",smoothstep(0.0,0.045,t)*(1.0-smoothstep(0.48,0.74,t))*(0.83 if i==0 else 0.32))
		wave_mats[i].set_shader_parameter("heat",0.85 if kind=="shock" else 0.32)
	for m in dash_mats:
		m.set_shader_parameter("progress",clampf(t/0.2,0,1));m.set_shader_parameter("retreat",lerpf(-0.1,1.1,smoothstep(0.17,0.68,t)));m.set_shader_parameter("elapsed",t)
	for p in dust:
		var local=t-p.delay;var q=clampf(local/0.65,0,1)
		var pos:Vector3
		if kind=="dash":
			local=t-p.at*0.20;q=clampf(local/0.62,0,1)
			pos=Vector3(lerpf(-radius*0.50,radius*0.50,p.at)-q*0.7,0.12+q*0.12,p.lane*(1+q*1.1))
		else:
			var d:Vector2=p.dir*(radius*(0.20+0.80*q))
			pos=Vector3(d.x,0.10+q*0.13,d.y)
		p.node.position=pos;p.node.scale=Vector3.ONE*p.size*(0.42+q*1.1)
		p.mat.set_shader_parameter("opacity",0.0 if local<0 else sin(PI*q)*0.73)
	if is_instance_valid(sparks):
		for i in spark_data.size():
			var p=spark_data[i];var local=t-(p.at*0.2 if kind=="dash" else 0.0);var q=clampf(local/p.life,0,1)
			var d=Vector2(sin(p.a),cos(p.a))
			var pos=Vector3(d.x*p.v*maxf(local,0.0),0.1+maxf(0,p.vy*local-4*local*local),d.y*p.v*maxf(local,0.0))
			if kind=="slash":pos+=Vector3(0,0.82,1.45)
			elif kind=="dash":pos+=Vector3(lerpf(-radius*0.5,radius*0.5,p.at),0.1,0)
			var s:float=p.s*(1-q) if local>=0 else 0.001
			var b=Basis(Vector3.UP,p.a).scaled(Vector3(maxf(s,0.001),maxf(s,0.001),maxf(s*4,0.001)))
			sparks.multimesh.set_instance_transform(i,Transform3D(b,pos))
