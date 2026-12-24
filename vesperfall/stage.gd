extends Node3D
const Form=preload("res://form.gd")
const FLAME=["ff662a","ffd473","84daff","ff4217","4cffdf","bfefff","ff535b","ffd084","ff8a29","b375ff"]
const SKY=["342436","51364b","162951","44141b","10283c","425774","1a2440","664258","4b2736","281838"]
var hot
var ink
var style
var no
var rnd=RandomNumberGenerator.new()
var mat
var fire
var world
var sun
var back
var towers=[]
var wheel
var sparks
var scenery
var time=0.
var change=0.
var rng_seed
var difficulty=0

func put_light(p,col,power,r):
	var a=OmniLight3D.new()
	a.position=p
	a.light_color=col
	a.light_energy=power
	a.omni_range=r
	add_child(a)
	return a

func directional(rot,col,power,shadow=false):
	var a=DirectionalLight3D.new()
	a.rotation_degrees=rot
	a.light_color=col
	a.light_energy=power
	a.shadow_enabled=shadow
	a.directional_shadow_max_distance=25
	a.shadow_blur=2.
	add_child(a)
	return a

func build(id,kind):
	style=kind
	no=id
	rng_seed=(id+1)*703
	rnd.seed=rng_seed
	hot=Color(FLAME[style])
	ink=Color(SKY[style])
	fire=Form.tint(hot,1.)
	mat=Form.metal()
	var env=Environment.new()
	world=WorldEnvironment.new()
	world.environment=env
	add_child(world)
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	var sm=ShaderMaterial.new()
	sm.shader=preload("res://dusk.gdshader")
	sm.set_shader_parameter("flame",hot)
	sm.set_shader_parameter("zenith",ink)
	sm.set_shader_parameter("seed",float(no)*.74)
	sm.set_shader_parameter("mist",Form.grain)
	env.sky.sky_material=sm
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("b8c9ec")
	env.ambient_light_energy=.39
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=.71
	env.ssao_enabled=true
	env.ssao_radius=.52
	env.ssao_intensity=2.65
	env.ssao_power=1.56
	env.ssao_detail=1.
	env.adjustment_enabled=true
	env.adjustment_contrast=1.09
	env.adjustment_saturation=.89
	env.glow_enabled=true
	env.glow_intensity=.78
	env.glow_bloom=.016
	env.fog_enabled=true
	env.fog_density=.012
	env.fog_light_color=ink.lerp(hot,.24)
	env.fog_light_energy=.51
	env.fog_sky_affect=.04
	env.fog_aerial_perspective=.45
	env.fog_sun_scatter=.0
	back=directional(Vector3(-32,122,0),hot.lerp(Color.WHITE,.28),2.8,true)
	sun=directional(Vector3(-39,-32,0),Color("ffe1c4"),1.4,true)
	directional(Vector3(-18,53,0),Color("80caff"),.88)
	ground()
	city()
	decor()
	air()

func ground():
	var s=MeshInstance3D.new()
	var m=PlaneMesh.new()
	m.size=Vector2(38,19)
	s.mesh=m
	s.position.z=-1
	var g=ShaderMaterial.new()
	g.shader=preload("res://slate.gdshader")
	g.set_shader_parameter("tone",ink.lerp(Color("536075"),.55))
	g.set_shader_parameter("heat",hot)
	g.set_shader_parameter("pat",Form.grain)
	g.set_shader_parameter("seed",float(no))
	s.material_override=g
	add_child(s)
	var a=Form.new()
	var metal=Form.tint("ad7b46",.84)
	var dark=Form.tint("242633",.55)
	var silver=Form.tint("737277",.83)
	var p=Vector3(0,.008,0)
	for r in [1.78,1.86,3.44,3.56,6.21,6.33,10.1,14.7]:
		a.ring(p,r,.028 if r<4 else .047,metal,Basis.IDENTITY,112)
	for i in 96:
		var b=Basis(Vector3.UP,i*TAU/96)
		a.box(p+b.z*3.27,Vector3(.038,.012,.26 if i%4==0 else .08),silver,b)
		if i%8==0:
			a.face(p+b.z*1.92,p+b.z*2.63-b.x*.22,p+b.z*3.07,p+b.z*2.63+b.x*.22,metal)
			a.box(p+b.z*5,Vector3(.044,.015,2.63),metal,b)
		if i%4==0:a.box(p+b.z*6.,Vector3(.13,.02,.13),metal,b.rotated(Vector3.UP,.785))
	for side in [-1,1]:
		for i in 32:
			a.box(Vector3(i-15.5,.045,side*5.55),Vector3(.986,.12,.35),dark)
	for i in 460:
		var x=rnd.randf_range(-16,16)
		var z=rnd.randf_range(-6,4.7)
		if abs(z)<1.5:continue
		var sc=rnd.randf_range(.012,.15)*(.38 if z>-3 else 1.)
		a.box(Vector3(x,.02,z),Vector3(sc*1.8,sc,sc*1.5),dark if i%4 else silver,Basis.from_euler(Vector3(z,x,x*z)))
	a.finish(self,mat)

func city():
	var stone=Form.tint("202230",.22)
	var dark=Form.tint("131725",.3)
	var brass=Form.tint("73503a")
	var city_light=Form.tint(hot.lerp(Color.WHITE,.24),1.)
	var a=Form.new()
	for row in 3:
		for i in range(-17,18):
			var x=i*(4.+row*1.6)+rnd.randf_range(-1.,1.)
			var z=-17-row*18-rnd.randf()*8
			var h=rnd.randf_range(1,14+row*5)*(.33 if abs(x/z)<.21 else 1.)
			var r=rnd.randf_range(1.,2.8)
			var p=Vector3(x,h,z)
			if abs(x/z)<.147:continue
			var col=stone if i%3 else dark
			if style in [2,4,5,9]:
				var b=Basis(Vector3.BACK,rnd.randf_range(-.4,.4))
				a.lathe(p,[[-21,r*2],[-4,r*1.6],[0,r],[r*2,.02]],col,5,b)
				if i%3==0:a.shaft(p,p+b.y*5,.08,0.,fire)
			else:
				a.box(p-Vector3.UP*14,Vector3(r*2,28,r*2),col)
				for j in 3:a.box(p-Vector3.UP*j*1.7,Vector3(r*2.14,.2,r*2.14),dark)
				if style in [1,7,8,0]:
					a.lathe(p,[[0,r*1.32],[r*.4,r*.77],[r,.6*r],[r*3,.12],[r*4,0.]],dark,8)
					for side in [-1,1]:
						a.shaft(p+Vector3(side*r,0,r),p+Vector3(side*r,2.7,r),.28,.01,brass)
				else:
					a.shaft(p,p+Vector3.UP*r*2,r*.53,r*.4,dark)
					a.shaft(p+Vector3.UP*r*2,p+Vector3.UP*r*2.1,r*.46,r*.46,fire)
				for j in range(6):
					for l in range(4):
						if rnd.randf()<.53:a.box(p+Vector3((l-1.5)*r*.42,-.86-j*1.7,r),Vector3(.13,.58,.11),city_light if j%3==0 else brass)
	for side in [-1,1]:
		for j in range(6):
			var p=Vector3(side*(3+j*4),-1.45,-13)
			a.box(p,Vector3(1.34,6,2),dark)
			a.box(p+Vector3.UP*1.7,Vector3(2.06,.32,2.31),brass)
			var q=p+Vector3(side*2.,.44,0.)
			for k in 12:
				var b=Basis(Vector3.BACK,(k+.5)*PI/12)
				a.box(q+b.x*2.,Vector3(.68,.57,1.2),stone,b)
	a.finish(self,mat,false)

func decor():
	var dark=Form.tint("1a1b25",.5)
	var rock=Form.tint("414150",.39)
	var gold=Form.tint("bc8445",.83)
	var cloth=Form.tint(["802322","2d4264","213750","5c1e20","17374b","35466c","762029","165045","993626","492456"][style],.18)
	var a=Form.new()
	var upright=Basis(Vector3.RIGHT,PI/2)
	var spread=4.65+(no%4)*.48
	for signum in [-1,1]:
		for j in 4:
			var p=Vector3(signum*(spread+j*4.4),0,-7.3-rnd.randf()*1.6)
			var h=rnd.randf_range(5.8,10.8)
			if style in [2,5,9,4]:
				for i in 6:
					var b=Basis(Vector3.BACK,rnd.randf_range(-.56,.56))
					var q=p+Vector3(i*.35,0.,rnd.randf())
					var height=rnd.randf_range(2.5,h)
					a.lathe(q,[[0,.52],[height*.73,.44],[height,0.]],rock if i%2 else dark,5,b)
					a.shaft(q,q+b.y*height,.055,.006,fire)
			else:
				a.lathe(p,[[0,1.1],[.34,1.1],[.52,.83],[1.12,.81],[1.21,.99],[1.39,.86],[1.56,.62],[h,.48],[h+.41,.85],[h+.56,.88],[h+.68,.47],[h+2.3,.005]],rock,10)
				for y in [.36,1.16,1.36,h-.43,h,h+.51]:
					a.ring(p+Vector3.UP*y,1.02 if y<1.5 else .73,.073,gold)
				for l in 10:
					var d=Basis(Vector3.UP,l*TAU/10).z
					a.shaft(p+d*.6+Vector3.UP*1.56,p+d*.47+Vector3.UP*h,.065,.048,dark)
				a.shaft(p+Vector3.UP*5,p+Vector3(-signum*2.1,5,0),.043,.043,gold)
				for l in range(13):
					var q=p+Vector3(-signum*(.83+l*.084),5,.11*sin(l*.84))
					var end=2.52+abs(l-6)*.097
					a.box(q-Vector3.UP*(end/2),Vector3(.092,end,.082),gold if l in [0,6,12] else cloth)
			var start=p+Vector3(-signum*2,0,1.85)
			a.lathe(start,[[0,.63],[.3,.47],[.41,.39],[.94,.29],[1.29,.57],[1.34,.54]],dark,8)
			a.ring(start+Vector3.UP*1.31,.62,.07,gold)
			for l in 11:
				var q=start+Vector3(rnd.randf_range(-.36,.36),1.34,rnd.randf_range(-.27,.27))
				a.shaft(q,q+Vector3(.14,rnd.randf_range(.1,.69),0),.13,.004,fire,5)
			if j<2:put_light(start+Vector3.UP*1.77,hot,6,4.)
			if j>0:
				for l in 28:
					var x=(l-14)*.19
					var q=p+Vector3(x,4.9+.18*x*x,-1.)
					a.ring(q,.16,.039,dark,upright if l%2 else Basis(Vector3.BACK,PI/2),10)
		for j in 23:
			var q=Vector3(signum*(j+.5),0,-6.75)
			a.box(q,Vector3(.984,.47,.68),rock)
			a.box(q+Vector3.UP*.26,Vector3(.993,.086,.73),gold)
			if j%3==2 or style==8:
				a.shaft(q,q+Vector3.UP*1.64,.051,.031,dark)
				a.shaft(q+Vector3.UP*1.32,q+Vector3.UP*1.8,.116,0.,gold)
	# Each mission's orrery has a distinct arrangement of gears and teeth.
	var gear=Form.new()
	var r=2.35+(no%5)*.17
	for i in [r,r-.17,r*.69]:
		gear.ring(Vector3.ZERO,i,.066,gold,upright,96)
	var teeth=13+no%8
	for j in teeth:
		var b=Basis(Vector3.BACK,TAU*j/teeth)
		gear.box(b.y*r,Vector3(.23,.36,.21),dark,b)
		gear.box(b.y*(r-.38),Vector3(.039,.45,.054),fire,b)
		if j%2==0:gear.box(b.y*(r*.65),Vector3(.13,.13,.11),gold,b.rotated(Vector3.BACK,.785))
	wheel=gear.finish(self,mat,false)
	wheel.position=Vector3(0,1.55,-10.8)
	scenery=a.finish(self,mat)

func air():
	var ps=GPUParticles3D.new()
	var pm=ParticleProcessMaterial.new()
	ps.amount=920
	ps.lifetime=5
	ps.preprocess=4.
	ps.visibility_aabb=AABB(Vector3(-24,-8,-18),Vector3(48,32,32))
	pm.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents=Vector3(18,2,7)
	pm.gravity=Vector3(.05,.16,0)
	pm.direction=Vector3(.56,1,0)
	pm.spread=35
	pm.initial_velocity_min=.4
	pm.initial_velocity_max=2.
	pm.scale_min=.23
	pm.scale_max=1.
	ps.process_material=pm
	var quad=QuadMesh.new()
	quad.size=Vector2(.021,.041)
	var m=StandardMaterial3D.new()
	m.shading_mode=0
	m.billboard_mode=1
	m.albedo_color=hot.lerp(Color.WHITE,.32)*2.4
	quad.material=m
	ps.draw_pass_1=quad
	ps.position=Vector3(0,0,-3)
	add_child(ps)
	sparks=ps

func tick(dt):
	time+=dt
	wheel.rotation.z=time*.043+change*.4
	wheel.scale=Vector3.ONE*(1.+change*.43)
	wheel.position.y=1.55+.23*sin(time*.45)+change*.72
	scenery.position.y=-change*.44
	scenery.rotation.z=sin(time*2.)*change*.017
	world.environment.fog_density=.012+change*.004
	back.light_energy=2.13+.32*sin(time*3.8)+change*1.2
	sparks.speed_scale=1.+change*1.6
