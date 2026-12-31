extends Node3D
## Cada amostra da simulação posiciona a ponta de uma única flecha.
## Lotes persistentes por peça. Nenhum relógio, sorteio ou nó por disparo.
var lotes := {}
var usados := {}
const OURO := Color("ffc453")
const LUZ := Color("fff8d5")
const SOMBRA := Color("132337")
const VERDE := Color("54ffd1")
const VERMELHO := Color("ff4536")

func _lote(nome: String, mesh: Mesh, capacidade: int) -> void:
	var n := MultiMeshInstance3D.new()
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = capacidade
	mm.visible_instance_count = 0
	n.multimesh = mm
	add_child(n)
	lotes[nome] = mm
	usados[nome] = 0

func _por(nome: String, pos: Vector3, b: Basis, cor: Color) -> void:
	var mm: MultiMesh = lotes[nome]
	var i: int = usados[nome]
	if i == mm.instance_count:
		var dados := mm.buffer
		mm.instance_count *= 2
		dados.resize(mm.instance_count * 16) # Transform3D (12) + cor RGBA (4)
		mm.buffer = dados
	mm.set_instance_transform(i, Transform3D(b, pos))
	mm.set_instance_color(i, cor)
	usados[nome] = i + 1

func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, cor: Color) -> void:
	st.set_color(cor)
	for v in [a,b,c]:
		st.add_vertex(v)

func _flecha(aliada: bool, dente: bool) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	st.set_material(mat)
	var pena := VERDE if aliada else VERMELHO
	for i in 4:
		var u := Vector3.UP.rotated(Vector3.RIGHT,i*PI/2)
		var v := u.rotated(Vector3.RIGHT,PI/2)
		var a := Vector3.LEFT * 0.65 + u * 0.18
		var b := Vector3.LEFT * 0.65 + v * 0.18
		var c := Vector3.LEFT * 0.39
		var g := Vector3.LEFT*0.34 + (u+v)*0.055
		_tri(st,Vector3.ZERO,a,g,LUZ if i%2==0 else OURO)
		_tri(st,Vector3.ZERO,g,b,pena if i%2==0 else SOMBRA)
		_tri(st,g,a,c,OURO)
		_tri(st,g,c,b,SOMBRA)


		if dente: continue
		for seg in [[0.43,0.65,0.075,OURO],[0.65,1.69,0.047,Color("ab5626")],[1.69,1.81,0.059,LUZ]]:
			var p := Vector3.LEFT * float(seg[0])
			var q := Vector3.LEFT * float(seg[1])
			var h: float = seg[2]
			var cor: Color = seg[3] if i%2==0 else SOMBRA
			_tri(st,p+u*h,q+u*h,q+v*h,cor)
			_tri(st,p+u*h,q+v*h,p+v*h,cor)
		for j in 2:
			var p := Vector3.LEFT*(1.12+j*0.24)
			_tri(st,p,p+Vector3.LEFT*0.41+u*0.168,p+Vector3.LEFT*0.31,pena if j==0 else OURO)
	return st.commit()

func _ready() -> void:
	for a in [true,false]:
		_lote("flecha" if a else "hostil",_flecha(a,false),64)
		_lote("dente" if a else "espinho",_flecha(a,true),32)
	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never,cull_disabled;
void fragment(){
	float x=UV.x;
	float w=abs(UV.y*2.-1.)/max(.015,pow(x,.68));
	float core=1.-smoothstep(.02,.13,w);
	float feather=pow(max(0.,1.-w),3.);
	float power=smoothstep(0.,.86,x)*(1.-smoothstep(.88,1.,x));
	ALBEDO=mix(COLOR.rgb,vec3(1.),core*.43);
	ALPHA=COLOR.a*power*(.54*feather+.46*core);
}"""
	plano.material = mat
	_lote("fio",plano,256)

func _fio(p: Vector3, b: Basis, comprimento: float, largura: float, cor: Color) -> void:
	_por("fio",p-b.x*comprimento*0.5,b*Basis.from_scale(Vector3(comprimento,1,largura)),cor)

func _raios(p: Vector3, t: float, n: int, raio: float, cor: Color) -> void:
	if t < 0 or t >= 1: return
	for j in n:
		var b := Basis(Vector3.UP,TAU*j/n+0.29)
		_fio(p+b.x*raio*(0.22+0.78*sqrt(t))*(1.0-0.24*(j%2)),b,raio*0.64*(1-t),0.27*(1-t),cor)

func _tiro(p: Dictionary, pos: Vector3, aliado: bool) -> void:
	var b := Basis(Vector3.UP,-atan2(p.vy,p.vx))
	var q: bool = p.src == "q"
	var carta := maxf(p.get("tam_carta",1.0),0.1)
	var carga := clampf((p.r/carta-4.0)*0.5,0,1) if p.src=="b" else 0.0
	var ganho := 1.0+0.26*carga
	if q: ganho = 1.18+0.4*clampf(p.dist/maxf(1,p.rng),0,1)
	var cor := (OURO if carga>0.7 else VERDE) if aliado else VERMELHO
	var fim := clampf(p.get("idade",0.0)/0.18,0,1)
	var k := ganho*sqrt(carta)*(1.0-fim)
	if k<=0: return
	_por("flecha" if aliado else "hostil",pos,b.scaled(Vector3.ONE*k),Color.WHITE)
	var l := minf(1.8+p.dist/24.0,3.6*ganho)
	_fio(pos-b.x*0.35*k,b,l,1.28*k,Color(cor,0.85*(1-fim)))
	if q or carga>0.7:
		for s in [-1,1]:
			var eixo := b*Basis(Vector3.UP,s*0.085)
			_fio(pos-b.x*0.44*k+b.z*s*0.12*k,eixo,l*0.82,0.32*k,Color(OURO if aliado else cor,0.82*(1-fim)))
	if q or p.src=="s":
		for lado in [-1,1]:
			for i in 6:
				var u := float(i)/6
				var ponto: Vector3 = pos-b.x*k*(0.13+u*1.69)+b.z*lado*k*(0.08+0.45*sqrt(u))
				_fio(ponto,b*Basis(Vector3.UP,lado*(0.47-0.46*u)),0.65*k,0.14*k,Color(cor,(1-u)*(1-fim)))
	if fim>0: _raios(pos,fim,9,ganho*1.05,cor)

func _armadilha(t: Dictionary, p: Vector3, aliado: bool) -> void:
	var u := clampf(t.t/maxf(0.01,t.arm),0,1)
	var aberto := smoothstep(0,0.68,u)
	var trava := smoothstep(0.72,1.0,u)
	var cor := VERDE if aliado else VERMELHO
	var r: float = t.rad/24.0
	p.y += 0.235
	for j in 8:
		var b := Basis(Vector3.UP,TAU*j/8+(1-aberto)*0.8)
		var ponta := p+b.x*(0.22+0.62*aberto-0.15*trava)+Vector3.UP*0.46*trava
		_por("dente" if aliado else "espinho",ponta,b*Basis(Vector3.BACK,PI-trava*0.59),Color.WHITE*(0.5+trava*0.5))
		_fio(p+b.x*r,b*Basis(Vector3.UP,PI/2-0.16),0.83,0.26,Color(cor,0.42+0.52*trava))
		_fio(p+b.x*0.45,b,0.46,0.45,Color(cor,0.43+0.32*trava))
	_raios(p,(t.t-t.arm)/0.22,8,r,cor)

func _chuva(a: Dictionary, mundo: Callable, aliado: bool) -> void:
	var tempo: float = a.t-a.delay
	var cor := VERDE if aliado else VERMELHO
	var ciclo := maxf(a.tick,0.01)
	var atual := floori(tempo/ciclo)
	var b := Basis(Vector3.BACK,-1.06)
	for onda in [atual,atual+1]:
		if onda<0 or onda*ciclo>=a.dur: continue
		for i in 16:
			var t: float = tempo-onda*ciclo-(i%6)*0.029
			if t < -0.22 or t>=0.32: continue
			var off: Vector2 = Vector2.from_angle(i*2.39996+onda*1.42)*sqrt((i+0.4)/16.0)*a.r*0.91
			var p: Vector3 = mundo.call(a.x+off.x,a.y+off.y)
			p.y += 0.055
			var ponta := p-b.x*maxf(0,-t)*29.0
			var k := 0.74*(1-smoothstep(0.13,0.32,t))
			_por("flecha" if aliado else "hostil",ponta,b.scaled(Vector3.ONE*k),Color.WHITE)
			if t<0:
				_fio(ponta,b,3.1,0.51,cor)
			else:
				_raios(p,t/0.17,5,0.71,OURO if aliado else cor)

func atualizar(sim, mundo: Callable) -> void:
	for nome in usados: usados[nome]=0
	var time: int = sim.visao_time()
	for p in sim.proj_visual.visuais():
		if p.pele!="arc" or sim.fora_da_tela(p.get("dono")): continue
		var aliado: bool = p.time==time
		if not aliado and not sim.ponto_visto_por(time,p.x,p.y): continue
		var pos: Vector3 = mundo.call(p.x,p.y)
		pos.y += sim.altura_tiro_m
		_tiro(p,pos,aliado)
	for t in sim.na_tela(sim.traps):
		if not t.dead and t.o.cls=="arc":
			_armadilha(t,mundo.call(t.x,t.y),t.o.team==time)
	for a in sim.na_tela(sim.areas):
		if a.get("fx")=="rain" and a.o.cls=="arc":
			_chuva(a,mundo,a.o.team==time)
	for nome in usados: lotes[nome].visible_instance_count=usados[nome]
