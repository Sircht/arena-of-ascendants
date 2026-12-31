extends Node3D
## Real mesh replacement for the flat test arena. No collision, navigation or gameplay changes.
const LAVA=preload("res://shaders/magnus_v5/terreno_fraturado_lava.gdshader")
var ground:MeshInstance3D
var intact:Mesh
var outside:Mesh
var mats:Array[ShaderMaterial]=[]
var radius:=5.625
var center:=Vector2.ZERO
var half:=6.75
var active:=false
var rng:=RandomNumberGenerator.new()
var sites:Array[Vector2]=[]
var surface:MeshInstance3D
var restored:MeshInstance3D
var walls:MeshInstance3D
var lava:MeshInstance3D
var cells:int=0
func _make_st()->SurfaceTool:
	var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);return st
func _v(p:Vector2,y:float)->Vector3:
	return Vector3(p.x,y,p.y)
func _tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,n:Vector3):
	for v in [a,b,c]:
		st.set_normal(n);st.add_vertex(v)
func _quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,n:Vector3):
	_tri(st,a,b,c,n);_tri(st,a,c,d,n)
func _rect(st:SurfaceTool,x1:float,z1:float,x2:float,z2:float,y:float):
	_quad(st,Vector3(x1,y,z1),Vector3(x2,y,z1),Vector3(x2,y,z2),Vector3(x1,y,z2),Vector3.UP)
func _mesh_node(st:SurfaceTool,mat:ShaderMaterial)->MeshInstance3D:
	var node=MeshInstance3D.new();node.mesh=st.commit();node.material_override=mat
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node);return node
func _set_common(m:ShaderMaterial,mode:int):
	m.set_shader_parameter("radius",radius);m.set_shader_parameter("impact_center",center);m.set_shader_parameter("erosion",-0.06)
	if mode>=0:m.set_shader_parameter("erosion_mode",mode)
	mats.append(m)
func _clip(poly:Array[Vector2],normal:Vector2,limit:float)->Array[Vector2]:
	var out:Array[Vector2]=[]
	if poly.is_empty():return out
	var prev=poly[-1];var da=prev.dot(normal)-limit
	for curr in poly:
		var db=curr.dot(normal)-limit
		if (da<=0.0)!=(db<=0.0):
			out.append(prev.lerp(curr,da/(da-db)))
		if db<=0.0:out.append(curr)
		prev=curr;da=db
	return out
func _cell(i:int)->Array[Vector2]:
	var poly:Array[Vector2]=[Vector2(-half,-half),Vector2(half,-half),Vector2(half,half),Vector2(-half,half)]
	for j in sites.size():
		if i==j:continue
		var normal=sites[j]-sites[i]
		var limit=(sites[j].length_squared()-sites[i].length_squared())*0.5
		poly=_clip(poly,normal,limit)
		if poly.is_empty():break
	return poly
func _jagged(poly:Array[Vector2])->Array[Vector2]:
	# Canonical edge key: both neighboring cells get exactly the same irregular points.
	var result:Array[Vector2]=[]
	for i in poly.size():
		var a=poly[i];var b=poly[(i+1)%poly.size()]
		result.append(a)
		var edge=b-a
		if edge.length()<radius*0.12:continue
		if absf(absf(a.x)-half)<0.0005 and absf(absf(b.x)-half)<0.0005:continue
		if absf(absf(a.y)-half)<0.0005 and absf(absf(b.y)-half)<0.0005:continue
		var flip=a.x>b.x or (is_equal_approx(a.x,b.x) and a.y>b.y)
		var first=b if flip else a;var last=a if flip else b
		var d=last-first
		var k=sin(roundf(first.x*1000.0)*12.9898+roundf(first.y*1000.0)*78.233+roundf(last.x*1000.0)*4.721+roundf(last.y*1000.0)*3.711)*43758.5453
		var h=k-floorf(k)
		var mid=first.lerp(last,0.35+0.30*h)+Vector2(-d.y,d.x)*(h-0.5)*0.23
		result.append(mid)
	return result
func _damage(p:Vector2)->float:
	# Asymmetric footprint: a compact central crushed cluster with two unequal fault lobes.
	var q=p/radius-Vector2(0.03,-0.10)
	var a=q.rotated(0.58)
	var dist=Vector2(a.x*0.83,a.y*1.22).length()
	var lobe=0.12*sin(q.x*6.6+q.y*4.1)+0.085*cos(q.y*8.4-q.x*2.1)
	return 1.0-smoothstep(0.27,0.96,dist+lobe)
func _add_site(p:Vector2,min_dist:float)->bool:
	for s in sites:
		if s.distance_to(p)<min_dist:return false
	sites.append(p);return true
func _make_sites():
	# Dense, irregular crushed cells near contact; wider slabs toward the perimeter.
	for i in 120:
		if sites.size()>=32:break
		var p=Vector2(rng.randf_range(-0.53,0.53),rng.randf_range(-0.45,0.45))*radius
		_add_site(p,radius*0.095)
	for i in 300:
		if sites.size()>=79:break
		var p=Vector2(rng.randf_range(-1.24,1.24),rng.randf_range(-1.24,1.24))*radius
		_add_site(p,radius*0.165)
func configure(g:MeshInstance3D,r:float,random_seed:int,origin:Vector3):
	ground=g;intact=g.mesh;radius=r;center=Vector2(origin.x,origin.z);half=r*1.24;position=origin;rng.seed=random_seed
	var out=_make_st()
	_rect(out,-20,-20,20,center.y-half,0)
	_rect(out,-20,center.y+half,20,20,0)
	_rect(out,-20,center.y-half,center.x-half,center.y+half,0)
	_rect(out,center.x+half,center.y-half,20,center.y+half,0)
	outside=out.commit()
	var floor_mat=ground.material_override as ShaderMaterial
	var top_mat=floor_mat.duplicate() as ShaderMaterial;_set_common(top_mat,1)
	var restore_mat=floor_mat.duplicate() as ShaderMaterial;_set_common(restore_mat,2)
	var wall_mat=ShaderMaterial.new();wall_mat.shader=LAVA;wall_mat.set_shader_parameter("wall",true);_set_common(wall_mat,-1)
	var lava_mat=ShaderMaterial.new();lava_mat.shader=LAVA;_set_common(lava_mat,-1)
	var top=_make_st();var side=_make_st();var bottom=_make_st();var heal=_make_st()
	_make_sites()
	for i in sites.size():
		var poly=_jagged(_cell(i))
		if poly.size()<3:continue
		var mid=Vector2.ZERO
		for p in poly:mid+=p
		mid/=poly.size()
		var d=_damage(mid)
		# Actual cells are recessed, not lifted; stable geometry for the entire lifetime.
		var damage=0.0 if d<0.06 else d*rng.randf_range(0.76,1.13)
		var depth=-minf(0.29,radius*0.067)*damage*damage*rng.randf_range(0.48,1.0)
		var tilt=Vector2(rng.randf_range(-0.1,0.1),rng.randf_range(-0.1,0.1))*damage
		var corners:Array[Vector3]=[]
		for p in poly:
			var inward=mid-p
			var local=smoothstep(0.04,0.45,_damage(p))
			var gap=minf(inward.length()*0.28,radius*0.032*damage+0.022*damage)*local
			var q=p+inward.normalized()*gap
			var y=minf(0.0,depth+tilt.dot(q-mid))*local
			corners.append(_v(q,y))
		var m3=_v(mid,depth)
		for k in corners.size():
			var j=(k+1)%corners.size()
			var va=corners[k];var vb=corners[j]
			_tri(top,m3,va,vb,Vector3.UP)
			if damage>0.0:
				var na=(va-m3).normalized();var nb=(vb-m3).normalized()
				var lower_a=va+Vector3(na.x,-0.07,na.z)*0.035+Vector3.DOWN*0.05
				var lower_b=vb+Vector3(nb.x,-0.07,nb.z)*0.035+Vector3.DOWN*0.05
				_quad(side,va,vb,lower_b,lower_a,Vector3.UP)
				_quad(side,lower_a,lower_b,Vector3(lower_b.x,-0.36,lower_b.z),Vector3(lower_a.x,-0.36,lower_a.z),Vector3.UP)
		if damage>0.0:cells+=1
	_rect(bottom,-half,-half,half,half,-0.365)
	_rect(heal,-half,-half,half,half,0.004)
	surface=_mesh_node(top,top_mat);walls=_mesh_node(side,wall_mat);lava=_mesh_node(bottom,lava_mat);restored=_mesh_node(heal,restore_mat)
	visible=false
	print("GROUND CUT: ",cells," fractured cells, ",sites.size()," Voronoi sites")
func pose(t:float,life:float):
	var on=t>=0.0 and t<life
	if on!=active:
		active=on;ground.mesh=outside if on else intact;visible=on
	if not on:return
	var er=lerpf(-0.06,1.06,smoothstep(life-0.78,life-0.035,t))
	var hot=(0.76+0.24*exp(-t*4.0))*(1.0-0.55*smoothstep(life-0.7,life,t))
	for m in mats:
		m.set_shader_parameter("erosion",er)
		if m.shader==LAVA:
			m.set_shader_parameter("elapsed",t);m.set_shader_parameter("heat",hot)
func reset():
	if is_instance_valid(ground):ground.mesh=intact
	active=false;visible=false
