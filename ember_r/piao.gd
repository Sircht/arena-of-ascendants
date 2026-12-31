extends Node3D
@export var final := false
@export var economico := false
var mat := ShaderMaterial.new()
var mm := MultiMesh.new()
var fogo=MeshInstance3D.new()
var m_fogo=ShaderMaterial.new()
var shots=MultiMesh.new()
var sm=ShaderMaterial.new()
var total := 0
func cores(fogo:Color,centro:Color):
 sm.set_shader_parameter("cor",fogo)
 sm.set_shader_parameter("centro",centro)
 m_fogo.set_shader_parameter("cor",fogo)
 m_fogo.set_shader_parameter("centro",centro)
 mat.set_shader_parameter("chama",fogo)
 mat.set_shader_parameter("sol",centro)
func _init():
 m_fogo.shader=preload("labareda.gdshader")
 m_fogo.render_priority=-1
 sm.shader=preload("rajada.gdshader")
 mat.shader=preload("fogo.gdshader")
func _ready():
 var strip=SurfaceTool.new()
 strip.begin(Mesh.PRIMITIVE_TRIANGLES)
 for side in 2:
  for i in 65:
   for j in 9:
    strip.set_uv(Vector2(i/64.,j/8.))
    strip.add_vertex(Vector3(i/64.,j/8.,side))
    if i<64 and j<8:
     var k=side*585+i*9+j
     for h in [0,1,9,1,10,9]:strip.add_index(k+h)
 fogo.mesh=strip.commit()
 fogo.custom_aabb=AABB(Vector3(-5,-1,-5),Vector3(10,5,10))
 fogo.material_override=m_fogo
 fogo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 m_fogo.set_shader_parameter("fim",final)
 add_child(fogo)
 var q=PlaneMesh.new()
 q.size=Vector2.ONE
 q.material=mat
 mm.mesh=q
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.use_custom_data=true
 mm.instance_count=112
 mm.visible_instance_count=0
 var m=MultiMeshInstance3D.new()
 m.multimesh=mm
 m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(m)
 if not final:
  var plane=PlaneMesh.new()
  plane.size=Vector2.ONE
  plane.material=sm
  shots.mesh=plane
  shots.transform_format=MultiMesh.TRANSFORM_3D
  shots.use_custom_data=true
  shots.instance_count=8
  shots.visible_instance_count=0
  var batch=MultiMeshInstance3D.new()
  batch.multimesh=shots
  batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(batch)
func fx(k:int,p:Vector3,a:float,x:float,z:float,power:float,w:=0.0,seed0:=0.0):
 if power<=0.002 or total>=112:return
 var basis=Basis(Vector3.UP,-a).scaled_local(Vector3(x,1,z))
 mm.set_instance_transform(total,Transform3D(basis,p))
 mm.set_instance_custom_data(total,Color(k,w,seed0,power))
 total+=1
func dir(a):return Vector3(cos(a),0,sin(a))
func andar(t:float,_vida:float,_ativa:float):
 total=0
 var count=0
 fogo.visible=t>0 and t<(.45 if final else .37)
 if fogo.visible:
  m_fogo.set_shader_parameter("t",t)
 if t>=0 and final and t<.55:
  var u=t/.55
  var r=4.*(1.-pow(1.-minf(t/.14,1.),3.))
  var f=pow(1.-u,2.)
  fx(3,Vector3.UP*.09,t*.6,2*r/.82,2*r/.82,.73*f,.054*f,t*25)
  fx(3,Vector3.UP*.12,0,2*r,2*r,f*.14,.014)
  fx(1,Vector3.UP*1.1,.2,12,9,1.8*exp(-t*25))
  for j in (22 if economico else 52):
   var a=j*2.4
   var h=sin(j*14.37)*.5+.5
   var v=clampf((t-.036*h)/(.28+h*.26),0,1)
   var p=dir(a)*(.68+(1.52+1.8*h)*(1.-pow(1.-v,3.)))+Vector3.UP*(.35+(1.3+h)*sin(PI*v))
   fx(0,p,a,.17+3.4*h*pow(1.-v,4.),.43*(1.-v),sin(PI*pow(v,.42)))
 elif t>=0 and not final and t<.4:
  var fade=smoothstep(0,.035,t)*(1.-smoothstep(.20,.32,t))
  var a=t*TAU/.30+1.38
  fx(3,Vector3.UP*.06,a,13.211,13.211,.20*fade,.006)
  if not economico:
   for m in 18:
    var v=clampf((t-.007*m)/.27,0.,1.)
    var h=1.38+PI*(m%2)+TAU*t/.3-2.7*v*v
    fx(0,dir(h)*(.75+v*(3.1+.56*cos(m*8.)))+Vector3.UP*(.25+abs(sin(m))*sin(v*PI)),h+1.,.38,.12,sin(v*PI)*.85)
  for side in [0.,PI]:
   for j in 5:
    var b=.03+.04*j
    var v=(t-b)/.124
    if v<0 or v>1:continue
    var h=b*TAU/.30+side+1.38
    var tip=dir(h)*.67+Vector3.UP*1.45
    var l=4.68*(1.-pow(1.-v,3.))
    var length_m=minf(3.65,l+.24)*(1.-.49*smoothstep(.53,1.,v))
    var pos=tip+dir(h)*(l-.4*length_m)
    var basis=Basis(Vector3.UP,-h).scaled_local(Vector3(length_m,1,1.18-.36*v))
    shots.set_instance_transform(count,Transform3D(basis,pos))
    shots.set_instance_custom_data(count,Color(v,side+j*3.7,length_m,1.))
    count+=1
    fx(1,tip,h,2.7,2.2,.76*exp(-v*7))
    fx(1,tip+dir(h)*l,h,1.5,1.2,.36*(1.-v))
    for m in (1 if economico else 4):
     var angle=h+.42*sin(j*6.7+m*8.)
     fx(0,tip+dir(angle)*(v*(1.3+m*.64))+Vector3.UP*.5*sin(PI*v),angle,.66,.18,1.-v)
 if not final:shots.visible_instance_count=count
 mm.visible_instance_count=total
