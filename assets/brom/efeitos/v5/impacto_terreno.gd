extends Node3D
## Isolated art prototype. This node is placed in world coordinates and never parented to the hero.
## All geometry/materials are generated once. andar() poses preallocated nodes using absolute time.
const DECAL = preload("res://shaders/magnus_v5/impacto_decal.gdshader")
const MAGMA = preload("res://shaders/magnus_v5/fissura_magma.gdshader")
const DUST = preload("res://shaders/magnus_v5/poeira_impacto.gdshader")
var radius := 4.6
var power := 1.0
var seed := 31
var duration := 1.6
var mode := "crater"
var rng := RandomNumberGenerator.new()
var crack_v := PackedVector3Array()
var crack_uv := PackedVector2Array()
var crack_uv2 := PackedVector2Array()
var crack_i := PackedInt32Array()
var magma_mat: ShaderMaterial
var surface_dark := false
var impact_light: OmniLight3D
var fragments: Array[Dictionary] = []
var clouds: Array[Dictionary] = []
var decal_mat: ShaderMaterial
var debris: MultiMeshInstance3D
var embers: MultiMeshInstance3D
var ember_data: Array[Dictionary]=[]
var deco: MeshInstance3D
var initialized := false
func setup(rad: float, strength: float, random_seed: int, style: String = "crater", dark_floor: bool = false) -> void:
	radius=rad; power=strength; seed=random_seed; mode=style
	rng.seed=seed; surface_dark=dark_floor
	_make()
func _material(alpha: bool) -> StandardMaterial3D:
	var m=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	if alpha:
		m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		m.depth_draw_mode=BaseMaterial3D.DEPTH_DRAW_ALWAYS
	return m
func _mesh(v: PackedVector3Array, c: PackedColorArray, indices: PackedInt32Array) -> ArrayMesh:
	var a=[]; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=v;a[Mesh.ARRAY_COLOR]=c;a[Mesh.ARRAY_INDEX]=indices
	var m=ArrayMesh.new();m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return m
func _instance(m: Mesh, mat: Material) -> MeshInstance3D:
	var n=MeshInstance3D.new();n.mesh=m;n.material_override=mat;add_child(n)
	return n
func _make() -> void:
	if initialized:return
	initialized=true
	magma_mat=ShaderMaterial.new();magma_mat.shader=MAGMA
	decal_mat=ShaderMaterial.new();decal_mat.shader=DECAL;decal_mat.set_shader_parameter("radius",radius);magma_mat.set_shader_parameter("radius",radius)
	var plane=PlaneMesh.new();plane.size=Vector2.ONE*radius*2.25
	deco=_instance(plane,decal_mat);deco.position.y=0.025;deco.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if mode=="crater":
		_create_fractures()
	impact_light=OmniLight3D.new();impact_light.position=Vector3(0,0.38,0);impact_light.light_color=Color(1.0,0.34,0.075);impact_light.omni_range=radius*0.72;impact_light.omni_attenuation=1.8;impact_light.shadow_enabled=false;add_child(impact_light)
	_create_debris(90 if power<1.1 else 118)
	_create_embers(24 if power<1.1 else 34)
	_create_dust(27 if mode=="crater" else 13)
	andar(0.0,duration,false)
# A static terrain-conforming mesh. No translation, scale, height or deformation after spawn.
func _fissure(points: Array[Vector2], widths: Array[float], hot: float, phase: float) -> void:
	var detailed:Array[Vector2]=[points[0]]
	var detailed_w:Array[float]=[widths[0]]
	for i in range(1,points.size()):
		var a=points[i-1];var b=points[i]
		var delta=b-a
		if delta.length()>radius*0.06:
			var side=Vector2(-delta.y,delta.x).normalized()
			var t=rng.randf_range(0.32,0.65)
			detailed.append(a.lerp(b,t)+side*delta.length()*rng.randf_range(-0.12,0.12))
			detailed_w.append(lerpf(widths[i-1],widths[i],t)*rng.randf_range(0.78,1.21))
		detailed.append(b);detailed_w.append(widths[i])
	points=detailed;widths=detailed_w
	var base=crack_v.size()
	var length_along:=0.0
	for i in points.size():
		if i>0:length_along+=points[i].distance_to(points[i-1])
		var delta=(points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized()
		var side=Vector2(-delta.y,delta.x)*widths[i]*0.5
		for j in 2:
			var p=points[i]+side*(1 if j==0 else -1)
			crack_v.append(Vector3(p.x,0.038,p.y))
			crack_uv.append(Vector2(float(j),length_along))
			crack_uv2.append(Vector2(hot*(1.0-smoothstep(radius*0.68,radius*1.04,points[i].length())),phase))
		if i>0:
			var k=base+(i-1)*2;crack_i.append_array(PackedInt32Array([k,k+1,k+3,k,k+3,k+2]))
func _create_fractures() -> void:
	# Each main fissure has a distinct length, bend and width; secondary faults bridge
	# only selected sectors, rather than making a regular concentric spiderweb.
	var rays:Array=[]
	var count:=11 if power>0.85 else 8
	var offset=rng.randf_range(0,TAU)
	for i in count:
		var angle=offset+TAU*float(i)/count+rng.randf_range(-0.17,0.17)
		var reach=rng.randf_range(0.72,1.02)
		var row:Array[Vector2]=[Vector2.ZERO]
		for fraction in [0.13,0.29,0.46,0.66,0.84,1.0]:
			var f:float=fraction
			row.append(Vector2.from_angle(angle+rng.randf_range(-0.17,0.17))*radius*f*reach)
		rays.append(row)
		var w=clampf(radius*0.067,0.17,0.38)*rng.randf_range(0.76,1.25)
		var widths:Array[float]=[w*1.4,w,w*0.85,w*0.58,w*0.38,w*0.19,0.004]
		_fissure(row,widths,1.0,rng.randf())
		for k in [2,4,5]:
			if rng.randf()<0.21:continue
			var start:Vector2=row[k]
			var heading=angle+(1.0 if rng.randf()>0.5 else -1.0)*rng.randf_range(0.55,1.25)
			var len=radius*rng.randf_range(0.12,0.22)*(1.0-float(k)*0.055)
			var mid=start+Vector2.from_angle(heading)*len*0.48
			var tip=mid+Vector2.from_angle(heading+rng.randf_range(-0.48,0.48))*len*0.55
			_fissure([start,mid,tip],[w*0.43,w*0.20,0.003],0.65,rng.randf())
	# Interrupted transverse faults, staggered and angular. Keep the original ground
	# entirely visible between fractures, rather than covering it in fake stone.
	for i in count:
		var a:Array=rays[i];var b:Array=rays[(i+1)%count]
		for k in [1,2,3,4,5]:
			if rng.randf()<(0.22 if k<3 else 0.58):continue
			var p:Vector2=a[k]
			var q:Vector2=b[k if rng.randf()>0.36 else maxi(1,k-1)]
			var mid=p.lerp(q,rng.randf_range(0.32,0.68))+p.lerp(q,0.5).normalized()*rng.randf_range(-0.075,0.075)*radius
			var w=clampf(radius*0.036,0.09,0.21)*rng.randf_range(0.65,1.25)
			_fissure([p,mid,q],[w*0.60,w,w*0.65],0.64 if k<4 else 0.28,rng.randf())
	var arrays=[];arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=crack_v;arrays[Mesh.ARRAY_TEX_UV]=crack_uv;arrays[Mesh.ARRAY_TEX_UV2]=crack_uv2;arrays[Mesh.ARRAY_INDEX]=crack_i
	var mesh=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var node=_instance(mesh,magma_mat);node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.material_override.render_priority=2
func _rock_mesh() -> ArrayMesh:
	var v=PackedVector3Array();var c=PackedColorArray();var inds=PackedInt32Array()
	var p=[Vector3(-0.8,-0.5,-0.6),Vector3(0.55,-0.45,-0.85),Vector3(0.91,-0.2,0.3),Vector3(0.12,-0.55,0.86),Vector3(-0.9,-0.25,0.42),Vector3(-0.28,0.82,0.05),Vector3(0.45,0.42,-0.18)]
	for face in [[0,1,6],[1,2,6],[2,3,6],[3,4,5],[4,0,5],[0,6,5],[3,5,6],[0,4,3],[0,3,2],[0,2,1]]:
		var a:Vector3=p[face[0]];var b:Vector3=p[face[1]];var d:Vector3=p[face[2]]
		var normal=(b-a).cross(d-a).normalized()
		var col=Color.WHITE.darkened(0.57-0.47*maxf(0,normal.dot(Vector3(-0.3,0.8,-0.5).normalized())))
		var k=v.size();v.append_array(PackedVector3Array([a,b,d]));c.append_array(PackedColorArray([col,col,col]));inds.append_array(PackedInt32Array([k,k+1,k+2]))
	return _mesh(v,c,inds)
func _create_debris(n: int) -> void:
	debris=MultiMeshInstance3D.new();var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D;mm.use_colors=true;mm.mesh=_rock_mesh();mm.instance_count=n
	debris.multimesh=mm;debris.material_override=_material(false);add_child(debris)
	for i in n:
		var a=rng.randf_range(0,TAU)
		var rr=radius*rng.randf_range(0.08,0.64)
		var sz=rng.randf_range(0.075,0.18) if i%5!=0 else rng.randf_range(0.20,0.34)
		var col=(Color(0.34,0.29,0.24) if surface_dark else Color(0.66,0.57,0.47)).lightened(rng.randf_range(-0.10,0.18))
		mm.set_instance_color(i,col)
		fragments.append({"dir":Vector2.from_angle(a),"r":rr,"t":rng.randf_range(0,0.09)+rr/radius*0.055,"speed":rng.randf_range(0.8,3.0)*power,"vy":rng.randf_range(2.6,5.6)*power,"size":sz*power,"spin":rng.randf_range(-8,8),"axis":Vector3(rng.randf(),rng.randf(),rng.randf()).normalized()})
func _create_embers(n:int) -> void:
	embers=MultiMeshInstance3D.new()
	var mm=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=_rock_mesh();mm.instance_count=n
	var mat=StandardMaterial3D.new();mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;mat.albedo_color=Color(1.0,0.40,0.08);mat.emission_enabled=true;mat.emission=Color(1.0,0.25,0.025);mat.emission_energy_multiplier=1.4
	embers.material_override=mat;embers.multimesh=mm;embers.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(embers)
	for i in n:
		ember_data.append({"dir":Vector2.from_angle(rng.randf_range(0,TAU)),"vel":rng.randf_range(3.0,8.0)*power,"life":rng.randf_range(0.20,0.55),"size":rng.randf_range(0.024,0.048)})
func _create_dust(n: int) -> void:
	var plane=PlaneMesh.new();plane.size=Vector2.ONE*2.0
	for i in n:
		var m=ShaderMaterial.new();m.shader=DUST;m.set_shader_parameter("phase",rng.randf_range(0,20));m.set_shader_parameter("tint",Color(0.34,0.27,0.21) if surface_dark else Color(0.55,0.45,0.35))
		var ob=_instance(plane,m);ob.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a=rng.randf_range(0,TAU)
		clouds.append({"node":ob,"mat":m,"dir":Vector2.from_angle(a),"delay":rng.randf_range(0,0.12),"size":rng.randf_range(0.38,0.85),"dist":rng.randf_range(0.72,1.15)})
func andar(t: float, vida: float, ativa: bool) -> void:
	if not initialized:return
	visible=ativa and t>=0 and t<vida
	if not visible:return
	var fade=1.0-smoothstep(vida-0.48,vida,t)
	var rise=smoothstep(0.0,0.065,t)
	var erosion=lerpf(-0.06,1.06,smoothstep(vida-0.78,vida-0.035,t))
	decal_mat.set_shader_parameter("opacity",rise if mode=="crater" else 0.0)
	decal_mat.set_shader_parameter("erosion",erosion)
	decal_mat.set_shader_parameter("elapsed",t)
	decal_mat.set_shader_parameter("heat",exp(-t*2.4))
	# Entire crack network appears on contact; only the inner molten material cools/flows.
	magma_mat.set_shader_parameter("opacity",rise)
	magma_mat.set_shader_parameter("erosion",erosion)
	magma_mat.set_shader_parameter("elapsed",t)
	magma_mat.set_shader_parameter("heat",(0.66+0.34*exp(-t*3.4))*(1.0-0.68*smoothstep(vida-0.70,vida-0.04,t)))
	impact_light.light_energy=power*(0.85*exp(-t*6.0)+0.17*fade)*rise
	for i in fragments.size():
		var p=fragments[i];var u=t-p.t
		var sz:float=p.size*fade
		if u<0:sz=0.001
		var elapsed=clampf(u,0,p.vy/6.0)
		var y=maxf(0,p.vy*elapsed-6.0*elapsed*elapsed)
		var d:Vector2=p.dir*(p.r+p.speed*elapsed)
		var pos=Vector3(d.x,y+sz*0.42,d.y)
		var basis=Basis(p.axis,p.spin*elapsed).scaled(Vector3.ONE*maxf(0.001,sz))
		debris.multimesh.set_instance_transform(i,Transform3D(basis,pos))
	for i in ember_data.size():
		var p=ember_data[i];var q=clampf(t/p.life,0,1)
		var d:Vector2=p.dir*(0.13+p.vel*t)
		var sz:float=p.size*(1-q)
		var b=Basis(Vector3.UP,-p.dir.angle()).scaled(Vector3(maxf(0.001,sz*4.2),maxf(0.001,sz),maxf(0.001,sz)))
		embers.multimesh.set_instance_transform(i,Transform3D(b,Vector3(d.x,0.17+sin(PI*q)*0.75,d.y)))
	for p in clouds:
		var u=t-p.delay;var q=clampf(u/0.77,0,1);var dist=radius*(0.14+q*p.dist)
		var d:Vector2=p.dir*dist
		p.node.position=Vector3(d.x,0.20+0.19*q,d.y)
		p.node.scale=Vector3.ONE*p.size*(0.45+q*1.5)*power
		p.mat.set_shader_parameter("opacity",0.0 if u<0 else sin(PI*q)*0.91*fade)
