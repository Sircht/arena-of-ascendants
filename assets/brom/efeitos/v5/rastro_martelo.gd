extends Node3D
## Ribbon built from the actual hammer bone samples of the imported animation.
const SHADER=preload("res://shaders/magnus_v5/rastro_martelo.gdshader")
var mat:ShaderMaterial
var swing_start:float
var hit_time:float
var finish_time:float
func configure(skel:Skeleton3D,anim:AnimationPlayer,clip:String,start_ratio:float,contact_ratio:float,impact:float,end_ratio:float=-1.0):
	swing_start=impact*start_ratio/contact_ratio
	hit_time=impact
	if end_ratio<0.0:end_ratio=contact_ratio
	finish_time=impact+0.59*maxf(0.0,end_ratio-contact_ratio)/maxf(0.01,1.0-contact_ratio)
	var bone=skel.find_bone("martelo")
	if bone<0:return
	var rest=skel.get_bone_global_rest(bone).affine_inverse()
	var duration=anim.get_animation(clip).length
	anim.play(clip);anim.advance(0);anim.pause()
	var v=PackedVector3Array();var uv=PackedVector2Array();var idx=PackedInt32Array()
	for i in 41:
		var u=float(i)/40.0
		anim.seek(duration*lerpf(start_ratio,end_ratio,u),true)
		skel.force_update_all_bone_transforms()
		var t=skel.global_transform*skel.get_bone_global_pose(bone)*rest
		var outer=t*Vector3(0.73,0.85,1.63)
		var inner=t*Vector3(0.73,0.85,0.20)
		outer.y=maxf(0.035,outer.y);inner.y=maxf(0.035,inner.y)
		var taper=smoothstep(0.0,0.12,u)*smoothstep(0.0,0.10,1.0-u)
		inner=outer.lerp(inner,0.30+0.70*taper)
		v.append(inner);v.append(outer);uv.append(Vector2(u,0));uv.append(Vector2(u,1))
		if i>0:
			var b=(i-1)*2;idx.append_array(PackedInt32Array([b,b+1,b+3,b,b+3,b+2]))
	var a=[];a.resize(Mesh.ARRAY_MAX);a[Mesh.ARRAY_VERTEX]=v;a[Mesh.ARRAY_TEX_UV]=uv;a[Mesh.ARRAY_INDEX]=idx
	var mesh=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	mat=ShaderMaterial.new();mat.shader=SHADER;mat.render_priority=3
	var n=MeshInstance3D.new();n.mesh=mesh;n.material_override=mat;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(n)
	visible=false
func pose(t:float):
	if not is_instance_valid(mat):return
	visible=t>=swing_start and t<finish_time+0.24
	if not visible:return
	mat.set_shader_parameter("progress",clampf((t-swing_start)/maxf(finish_time-swing_start,0.001),0.0,1.0))
	mat.set_shader_parameter("tail",lerpf(-0.12,1.12,smoothstep(finish_time+0.025,finish_time+0.24,t)))
	mat.set_shader_parameter("time",t)
