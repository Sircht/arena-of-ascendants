extends MeshInstance3D
# Coordenadas globais em metros. Uma superfície, sem partículas físicas.
const GOLPES := {"atk1": "b", "atk3": "b2", "q1": "q", "roar1": "e", "ult1": "r"}
const ABISMO=Color(0.015,0.09,0.27)
const MAR=Color(0.01,0.39,0.64)
const AGUA=Color(0.04,0.83,0.87)
const CRISTA=Color(0.59,1,0.97)
const LUZ=Color(1,1,0.95)
const OURO=Color(1,.81,.34)
const PPM=24.0
const UP=Vector3.UP
var v:=PackedVector3Array()
var c:=PackedColorArray()
var eventos:Array=[]
var rastros:Array=[]
var gotas:Array=[]
var agua_nos_ombros:=true
var tempo:=0.0
var proxima:=0.0
var direita:Vector3
var frente:Vector3
var origem:Vector3
var grande:bool
var raio:float
var arco:float

func _ready():
	top_level=true
	global_transform=Transform3D.IDENTITY
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh=ArrayMesh.new()
	var m=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo=true
	m.vertex_color_is_srgb=true
	m.disable_fog=true
	material_override=m

func limpar():
	eventos.clear()
	rastros.clear()
	gotas.clear()
	tempo=0
	proxima=0
	mesh.clear_surfaces()

func disparar(id:String,p:Vector3,f:Vector3,colosso:bool,decorrido:=0.0):
	f.y=0
	f=f.normalized()
	if f.is_zero_approx():return
	var delay:float={"b":.10,"b2":.14,"q":.35,"e":0.,"s":0.,"r":.45}.get(id,0.)
	var r:float={"b":72.,"b2":84.,"q":135.,"e":160.,"s":112.,"r":150.}.get(id,0.)/PPM
	if r==0:return
	if colosso and id in ["b","b2"]:r*=1.35
	if id=="q":p+=f
	eventos.append([id,tempo+delay-decorrido,p,f,colosso or id=="r",r])

func quad(a,b,d,e,x,y,z,w):
	v.append(a);v.append(b);v.append(d);v.append(a);v.append(d);v.append(e)
	c.append(x);c.append(y);c.append(z);c.append(x);c.append(z);c.append(w)

func dir(a:float)->Vector3:
	return frente*cos(a)+direita*sin(a)

func rand1(i:float)->float:
	return fposmod(sin(i*78.233+2.3)*43758.54,1.)

func fita(p,q,a,b,cor,outra):
	quad(p-a,p+a,q+b,q-b,cor,cor,outra,outra)

func gota(p,d,w,col):
	var x=Vector3(w,0,0)
	var z=Vector3(0,0,w)
	quad(p-d*.43,p+x,p+d,p-x,col.darkened(.48),col,col,col)
	quad(p-d*.43,p+z,p+d,p-z,col.darkened(.4),col,col,col)

# Frente assimétrica. Perfil submerso, face da onda, espuma e borda externa.
func onda(t:float,dur:float,h:float,volta:=false,leve:=false):
	if t<0 or t>=dur:return
	var u=t/dur
	var r=raio*(.14+.86*(1-pow(1-u,3.4)))
	if volta:r=raio*(1-.82*u)
	var alpha=1-smoothstep(.52,1.,u)
	var n=112 if arco>4 else 60
	var prev=[]
	var cores=[]
	for i in range(n+1):
		var k=float(i)/n
		var a=(k-.5)*arco
		var f=dir(a)
		var mask=1. if arco>6 else pow(maxf(0,sin(PI*k)),.48)
		var onda1=.5+.28*sin(7*a+u*9)+.16*sin(15*a-u*11)+.06*cos(31*a+u*7)
		var pico=pow(onda1,2)*1.16
		var y=h*mask*(.15+pico)*sin(PI*pow(u,.61))
		var w=minf(r*.65,(.45+h*.65)*(.68+.5*onda1)*mask)
		var p=origem+f*(r-w*(.03+onda1*.13))+UP*.045
		var lado=dir(a+PI/2)
		var crista=p+UP*y+f*(y*.32-w*.18)+lado*y*.42
		var quebra=.43+.57*smoothstep(.14,.61,onda1)
		var op=alpha*mask*quebra
		var espuma=op*smoothstep(.12,.47,onda1)
		var pontos=[p-f*w*1.4,p-f*w*.68,p-f*w*.29+UP*y*.45,crista-f*w*.13-UP*y*.12,crista+UP*.036+f*w*.06,crista+f*w*.19-UP*y*.26]
		var cols=[Color(MAR,0),Color(ABISMO,op*(.14 if leve else .61)),Color(AGUA if leve else MAR,op*.73),Color(AGUA,op*.93),Color(LUZ,espuma),Color(CRISTA,0)]
		if i>0:
			for j in range(5):
				quad(prev[j],pontos[j],pontos[j+1],prev[j+1],cores[j],cols[j],cols[j+1],cores[j+1])
		prev=pontos;cores=cols
		if h>.35 and u<.84:
			var foam=Color(CRISTA,op*(1-u)*.88)
			for j in range(3):
				var b=rand1(i+j*91)
				var q=crista+lado*(b-.5)*.54+f*(b-.37)*.57+UP*(b*.42-.13)*(.2+y)
				if b<.6:gota(q,(lado*.8+UP*.46+f*.51)*(.043+.13*b),.027+.037*b,foam)
			var d=dir(a+.16)
			var lip=origem+f*(r-w*(.55+onda1*.38))+UP*.083
			var lip2=origem+d*(r-w*(.56+onda1*.47))+UP*.082
			fita(lip,lip2,f*.008,d*.046,Color(AGUA,0),Color(CRISTA,op*.64))
		if pico>.24 and i%2==0 and u<.8:
			gota(crista+UP*(.11+y*.22)*rand1(i)+f*.09,UP*.1+f*.07,.044*mask,Color(CRISTA,espuma))

func jatos(t:float,dur:float,h:float,n:int,rocha:=false):
	if t<0 or t>=dur:return
	for i in range(n):
		var seed=rand1(i)
		var u=(t/dur-.09*seed)/(.64+.26*rand1(i+9))
		if u<=0 or u>=1:continue
		var f=dir(arco*((i+.6*seed)/n-.5))
		var lado=f.cross(UP)
		var dist=raio*(.41+.55*rand1(i+30))
		var altura=h*(.22+.78*seed)
		var pedra=rocha and i%3==1
		var pos=origem+f*(.3+dist*u)+UP*(.06+altura*4*u*(1-u))
		var w=(.07+.16*seed)*(1-u*u)
		if pedra:
			var ax=(UP*cos(u*10)+f*sin(u*10))*w
			var tint=Color(.19,.19,.27)
			quad(pos-ax,pos+lado*w,pos+ax,pos-lado*w,tint,tint,Color(.65,.51,.38),tint)
			quad(pos-ax,pos+f*w,pos+ax,pos-f*w,tint,tint,Color(.88,.68,.44),tint)
		else:
			var last=pos
			var size=0.
			var col=Color(LUZ,1-u*u)
			for j in range(1,8):
				var a=j/7.
				var b=maxf(0,u-a*.43)
				var point=origem+f*(.3+dist*b)+UP*(.055+altura*4*b*(1-b)*(1-pow(a,2)))+lado*sin(a*4)*w
				var width=w*sqrt(a)*1.3
				var tint=Color(CRISTA.lerp(MAR,pow(a,.67)),(1-a*a)*(1-u*u))
				fita(last,point,lado*size,lado*width,col,tint)
				last=point;size=width;col=tint
			gota(pos+f*.11+UP*.12,f*.07+UP*(.5-u)*.36,w*.37,Color(LUZ,1-u*u))
			gota(pos+lado*.23+UP*.22,UP*.09,w*.21,Color(CRISTA,1-u*u))

func espiral(u:float,alto:float,r:float,curar:bool):
	if u<0 or u>=1:return
	for i in range(3):
		var prev:Vector3
		var size:Vector3
		var cor:Color
		for j in range(33):
			var k=j/32.
			var a=i*TAU/3+u*6-k*3.5
			var pos=origem+dir(a)*r*(.54+.53*k+.04*sin(18*k+5*u))+UP*(.09+alto*(1-k)*(.35+.65*u))
			var w=UP*pow(sin(k*PI),.65)*(.09 if curar else .17)*sin(PI*u)
			var col=Color((OURO if curar and i==0 else CRISTA).lerp(AGUA,k),sin(PI*u)*(1-k*k)*.88)
			if j:
				fita(prev,pos,size,w,cor,col)
				fita(prev+size,pos+w,size*.14,w*.14,Color(LUZ,cor.a),Color(LUZ,col.a))
				if j%3==0:gota(pos+w+UP*rand1(j)*.25,dir(a+PI/2)*.14,.038,Color(CRISTA,col.a))
			prev=pos;size=w;cor=col
		if curar:
			for j in range(4):
				var a=i*2.1+j*.51
				var p=origem+dir(a)*(1.1+.4*rand1(j))+UP*(u*2.45+.37*rand1(i+j))
				var w=.15*sin(PI*u)
				gota(p,UP*w*1.8,w*.28,Color(OURO,sin(PI*u)))
				gota(p,direita*w,w*.15,Color(LUZ,sin(PI*u)))

func esteira(t:float,p:Vector3):
	var u=clampf(t/.2,0,1)
	var dist=p-origem
	for side in [-1,1]:
		var old:Vector3
		var cor:Color
		var width:Vector3
		for j in range(29):
			var k=j/28.
			var age=t-k*u*.2
			var a=(1-smoothstep(.04,.53,age))*sin(k*PI)*u
			var f=direita*side
			var pos=origem+dist*k+f*(.46+age*2.4)+UP*(.1+a*(.54+.19*sin(18*k+t*12)))
			var w=(f+UP*.55)*a*.55
			var col=Color(MAR.lerp(AGUA,k),a)
			if j:
				fita(old,pos,width,w,cor,col)
				quad(old-width,pos-w,pos-UP*.42-f*.46,old-UP*.42-f*.46,cor,col,Color(MAR,0),Color(MAR,0))
				fita(old+width,pos+w,width*.14,w*.14,Color(LUZ,cor.a),Color(LUZ,a))
			if j%3==0:gota(pos+w+UP*.18,UP*.18-frente*.22,.06,Color(CRISTA,a))
			old=pos;cor=col;width=w

func fundo(t:float,ult:bool):
	if t<0 or t>.9:return
	var u=t/.9
	for i in range(64):
		var f=dir(i*TAU/64)
		var d=dir((i+1)*TAU/64)
		var l=1-smoothstep(.03,.26,t)
		var r=raio*minf(.94,.13+t*3.)
		var p=origem+UP*.048
		var a=Color(AGUA,.34*(1-u))
		var b=Color(MAR,0)
		quad(p,p+f*r,p+d*r,p,Color(LUZ,l),a,a,Color(LUZ,l))
		quad(p+f*r,p+f*r*1.08,p+d*r*1.08,p+d*r,a,b,b,a)
		if i%5==0 and not ult:
			var start=p+f*.28
			for j in range(6):
				var end=p+dir(i*TAU/64+.27*(rand1(i+j)-.5))*(.6+j*.64)*minf(1,t*11)
				var w=dir(i*TAU/64+PI/2)*(.124-j*.018)*(1-u)
				fita(start,end,w,w*.74,Color(ABISMO,1-u),Color(ABISMO,1-u))
				fita(start,end,w*.43,w*.14,Color(CRISTA,(1-u)*.91),Color(AGUA,1-u))
				start=end

func atualizar(dt:float,p:Vector3,arma:Transform3D,maos:Array,peso:float,ombros:Array=[],crista:float=0.):
	tempo+=dt
	v.clear();c.clear()
	var atacar=false
	for e in eventos.duplicate():
		var id=e[0]
		var t:float=tempo-e[1]
		origem=e[2];frente=e[3];direita=UP.cross(frente);grande=e[4];raio=e[5];arco=TAU
		if t>1.45:
			eventos.erase(e)
			continue
		if id in ["b","b2","q","r"] and t>-.15 and t<.09:atacar=true
		match id:
			"b","b2":
				arco=deg_to_rad(120 if id=="b" else 150)
				onda(t,.44 if grande else .34,(1.14 if grande else .64) if id=="b2" else .38)
				jatos(t,.49,.92 if grande else .59,16 if id=="b2" else 9)
			"q":
				fundo(t,false)
				onda(t+.35,.35,.13,true,true)
				onda(t,.74,1.36 if grande else .99)
				jatos(t,.83,1.86 if grande else 1.38,40,true)
			"e":
				onda(t,.64,.29,false,true)
				espiral(t/1.23,2.6,1.65,true)
			"s":
				if t<.74:
					if t<=.2 or e.size()==6:
						if e.size()==6:e.append(p)
						else:e[6]=p
					esteira(t,e[6])
			"r":
				fundo(t,true)
				onda(t+.45,.45,.39,true)
				espiral((t+.45)/.54,5.4,2.33,false)
				onda(t,.99,2.05)
				jatos(t,1.21,3.6,48)
				espiral(t/.94,3.2,3.7,false)
	if atacar:
		var tip=arma.basis.z.normalized()*(1.+.66*peso)
		rastros.append([tempo,arma.origin+tip*.49,arma.origin+tip*1.28])
	while rastros.size() and tempo-rastros[0][0]>.18:rastros.pop_front()
	for i in range(1,rastros.size()):
		var a=rastros[i-1];var b=rastros[i]
		var f=1-(tempo-a[0])/.18
		quad(a[1],b[1],b[2],a[2],Color(MAR,0),Color(MAR,.05),Color(AGUA,f*.74),Color(AGUA,f*.69))
		quad(a[1].lerp(a[2],.9),b[1].lerp(b[2],.9),b[2],a[2],Color(AGUA,f),Color(CRISTA,f),Color(LUZ,f),Color(LUZ,f))
	if peso>.7 and tempo>=proxima:
		proxima=tempo+.087
		for m in maos:gotas.append([tempo,m+Vector3(sin(tempo*47)*.14,-.16,cos(tempo*34)*.16)])
	for g in gotas.duplicate():
		var age=tempo-g[0]
		var pt:Vector3
		pt=g[1]-UP*(age*.66+age*age*5.)
		if pt.y<p.y+.04 or age>.77:gotas.erase(g)
		else:gota(pt,UP*(.092+age*.24),.046,Color(CRISTA,.83-age))
	if agua_nos_ombros and ombros.size()==2:ombreiras(ombros[0],ombros[1],clampf(crista,0,1))
	mesh.clear_surfaces()
	if v.size():
		var arr=[]
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX]=v;arr[Mesh.ARRAY_COLOR]=c
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)

# Uma onda curva em cada ombreira. Cada faixa acompanha a largura da ombreira.
func ombreiras(a:Transform3D,b:Transform3D,forca:float):
	if forca<.02:return

	for side in [-1,1]:
		var junta=a if side==1 else b
		var x=junta.basis.x.normalized()*side
		var y=junta.basis.y.normalized()
		var z=junta.basis.z.normalized()
		var base=junta.origin+x*.21+y*.42-z*.105
		var alto=y*.77-z*.638
		var tras=-(z*.77+y*.638)
		var t=tempo*3.8+side*1.1
		var prev=[]
		var last=[]
		for i in range(23):
			var f=i/11.-1.
			var mask=pow(maxf(.0,1-f*f),.49)
			var roll=t+f*3.2
			var flow=.073*sin(roll)+.038*sin(roll*2.4)+.021*sin(roll*5.)
			var scale=mask*forca*(.82+.085*cos(7*f+t)+.029*sin(14*f-t))
			var eixo=base+x*(f*.56)+tras*(.09*f+.14*f*f)-alto*.27*f*f
			var up=alto*scale*(.52+flow*1.25)
			var out=(tras*.85+x*.45)*scale
			var back=x*scale
			var points=[]
			var cols=[]
			var aa=mask*forca*.88
			for j in range(15):
				var u=j/14.
				var r=1.-u
				var h=3.*r*r*u*.24+3.*r*u*u*1.13+u*u*u*.75
				var d=r*r*r*(-.47)+3*r*r*u*.41+3*r*u*u*.03+u*u*u*(.78+flow)
				var q=eixo+up*h+out*d+back*(u*.11+u*u*.14)
				points.append(q)
				var foam=smoothstep(.64+flow*.6,.97,u)
				var tint=ABISMO.lerp(MAR,smoothstep(.0,.56,u)).lerp(AGUA,smoothstep(.36,.88,u)).lerp(LUZ,foam)
				cols.append(Color(tint,aa*smoothstep(0,.28,u)*.92))
			var lip=points[14]
			for j in range(1,9):
				var u=j/8.
				var arc=u*(PI*1.43+.43*sin(roll))
				var rad=.195+.043*cos(roll*2.)
				var q=lip+out*rad*sin(arc)+up*rad*(cos(arc)-1)+back*.05*u
				points.append(q)
				cols.append(Color(CRISTA.lerp(AGUA,u),aa*(1.-u*u)))
			if i:
				for j in range(22):
					quad(prev[j],points[j],points[j+1],prev[j+1],last[j],cols[j],cols[j+1],last[j+1])
				var w=(up+out*.36)*(.034+flow*.22)
				fita(prev[14],lip,w,w,Color(LUZ,aa*.93),Color(LUZ,aa*.93))
				if i%4==0:
					for j in range(5,13):
						var width=x*(.005+.007*sin(PI*(j-5)/8.))
						fita(points[j],points[j+1],width,width,Color(CRISTA,aa*.33),Color(CRISTA,aa*.33))
			if i%2:
				var u=fposmod(tempo*(1.12+rand1(i)*.57)+rand1(i*13),1.)
				var splash=lip+out*(u*.44)+up*(u*(.93-u*1.33))+back*u*.32
				var puff=.044+.038*rand1(i)
				gota(lip+up*.015,up*puff*1.42,puff*scale,Color(CRISTA,aa*.87))
				gota(lip+out*.12-up*.04,up*puff,puff*.77*scale,Color(LUZ,aa*.91))
				gota(splash,(out*.5+up*(.64-1.65*u))*.095,.073*scale*(1-u),Color(CRISTA,aa*(1-u)))
			prev=points;last=cols

# Adaptador da arena. Relógio, pose e deslocamento vêm do mesmo lutador.
var _rig: Skeleton3D
var _corpo: MeshInstance3D
var _agua: StandardMaterial3D
var _ossos: Dictionary = {}

func montar(rig: Skeleton3D, malhas: Array) -> bool:
	_rig = rig
	if rig == null:
		return false
	for nome in ["hand.R", "hand.L", "martelo", "ombreira.R", "ombreira.L"]:
		_ossos[nome] = rig.find_bone(nome)
		if _ossos[nome] < 0:
			return false
	for parte in malhas:
		var mi := parte as MeshInstance3D
		if mi == null or mi.mesh == null or mi.find_blend_shape_by_name("colosso_bracos") < 0:
			continue
		for i in range(mi.mesh.get_surface_count()):
			var mat := mi.mesh.surface_get_material(i)
			if mat is StandardMaterial3D and mat.resource_name.begins_with("MareViva"):
				_corpo = mi
				_agua = mat.duplicate()
				mi.set_surface_override_material(i, _agua)
				return true
	return false

func _osso(nome: String) -> Transform3D:
	return _rig.global_transform * _rig.get_bone_global_pose(_ossos[nome])

func passo(dt: float, pos: Vector3, vivo: bool) -> void:
	if not vivo:
		if visible:
			limpar()
			hide()
		return
	show()
	if not is_visible_in_tree():
		limpar()
		return
	if dt <= 0.0:
		return
	var peso := _corpo.get_blend_shape_value(_corpo.find_blend_shape_by_name("colosso_bracos"))
	if peso < 0.01 and eventos.is_empty() and gotas.is_empty() and rastros.is_empty() and mesh.get_surface_count() == 0:
		return
	var crista := _corpo.get_blend_shape_value(_corpo.find_blend_shape_by_name("colosso_crista"))
	_agua.uv1_offset = Vector3(tempo * 0.043, -tempo * 0.104, 0)
	atualizar(dt, pos, _osso("martelo"), [_osso("hand.L").origin, _osso("hand.R").origin],
		peso, [_osso("ombreira.R"), _osso("ombreira.L")], crista)
