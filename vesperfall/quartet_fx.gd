extends RefCounted
const Form=preload("res://form.gd")
const PHANTOM=preload("res://mirage.gdshader")
const PAINT=["ff1981","2afff2","ffd024","913cff"]
const VERTICAL=Basis(Vector3.RIGHT,PI*.5)

static func add(g,geom,pos,kind,life,data=null):
	var n=geom.finish(g.effects,g.stage.mat,false)
	n.position=pos
	g.fx.append({"node":n,"type":"quartet","kind":kind,"age":0.,"life":life,"data":data})
	return n

static func cast(g,a,b,extra):
	if DisplayServer.get_name()=="headless":return
	var ult=a.move=="super"
	match a.model.id:
		15:
			if extra:missiles(g,a,b,"knife",5)
			else:mirror(g,a,b,ult)
		16:vent(g,a,b,extra,ult)
		17:
			if extra:
				wings(g,a,true)
				stars(g,a.model.position+Vector3.UP)
			elif ult:missiles(g,a,b,"meteor",11)
			else:
				bow(g,a,b)
				missiles(g,a,b,"arrow",3 if a.aerial_cast else 1)
		18:missiles(g,a,b,"ink",12 if ult else (7 if extra else 3))

static func ward(g,kit):
	if DisplayServer.get_name()=="headless":return
	var a=kit.p
	match kit.id:
		15:clone(g,a.model.position,a.facing,.83,"guard")
		16:molten_fists(g,kit)
		17:wings(g,a,false)
		18:
			var m=Form.new()
			for j in 28:
				var angle=j*.2244
				var p=Vector3(cos(angle)*.54,.12+.074*sin(angle*3.),sin(angle)*.54)
				var color=Form.tint(PAINT[(j/7)%4],1.)
				m.ell(p,Vector3(.041,.03,.041),color,Basis.IDENTITY,6)
				if j%2:m.shaft(p,p+Vector3.UP*(.09+.14*sin(j)**2),.024,.004,color,5)
			add(g,m,a.model.position,"aura",kit.effect,a)

# The doubles share Briar's rig, including whichever outfit the build uses.
static func clone(g,pos,face,life,move):
	var copy=g.make_actor(15)
	copy.position=pos
	var mat=ShaderMaterial.new()
	mat.shader=PHANTOM
	mat.set_shader_parameter("grain",Form.grain)
	for piece in copy.get_children():
		if piece is MeshInstance3D:
			piece.material_override=mat
			piece.cast_shadow=0
	copy.shadow.hide()
	copy.freeze_state(true)
	copy.pose(.016,move,0.,0.,face)
	g.fx.append({"node":copy,"type":"quartet","kind":"clone","age":0.,"life":life,"data":[face,move,mat,pos]})

static func mirror(g,a,b,ult):
	if DisplayServer.get_name()=="headless":return
	var x=b.x
	clone(g,Vector3(x+.99*a.facing,0,-.17),-a.facing,.92 if ult else .63,"wheel")
	if ult:
		clone(g,Vector3(x-.93*a.facing,0,-.54),a.facing,.93,"uppercut")
		clone(g,Vector3(x+1.58*a.facing,0,-.84),-a.facing,1.16,"skill")
	g.sound("swish",1.)

static func seal(g,b):
	if DisplayServer.get_name()=="headless":return
	var m=Form.new()
	var mint=Form.tint("30ffa0",1.)
	var gold=Form.tint("ffdf70",1.)
	for j in 2:
		var prev=Vector3.ZERO
		for i in 5:
			var r=PI*.5*i+j*.7854
			var p=Vector3(sin(r),cos(r),0)*(.164 if j else .215)
			if i:m.shaft(prev,p,.011,.011,mint if j else gold,5)
			prev=p
	for j in [-1,1]:
		var prev=Vector3(-.136,0,0)
		for i in range(1,13):
			var p=Vector3(-.136+i*.272/12.,j*.061*sin(PI*i/12.),0)
			m.shaft(prev,p,.009,.009,mint)
			prev=p
	m.ell(Vector3.ZERO,Vector3(.022,.048,.01),gold)
	add(g,m,b.model.position+Vector3.UP*2.23,"seal",b.silence+.5,b)

static func hot_mesh(g,m,pos,kind,life,data):
	var node=add(g,m,pos,kind,life,data)
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://lava.gdshader")
	mat.set_shader_parameter("pat",Form.grain)
	mat.set_shader_parameter("pool",1. if kind=="lava" else 0.)
	node.material_override=mat
	return node

static func vent(g,a,b,extra,ult):
	# The tell follows the opponent until impact. Damage and the pool require a clean hit.
	var m=Form.new()
	var radius=1.14 if ult else (.94 if extra else .54)
	for j in 13:
		var angle=j*TAU/13.
		var center=Vector3.ZERO
		for k in range(1,6):
			var t=angle+.087*sin(2.*k+7.*j)
			var p=Vector3(sin(t),0,cos(t))*radius*.2*k
			m.shaft(center,p,.022,.007,Form.tint("ff490c" if k>=3 else "ffae17",1.),5)
			center=p
	m.ring(Vector3.ZERO,radius,.02,Form.tint("ff5207",1.),Basis.IDENTITY,42)
	add(g,m,Vector3(b.x,.035,0),"vent",a.start+.11,[b,a.start])
	g.sound("rise",-4.)

static func slag(g,pos,size):
	if DisplayServer.get_name()=="headless":return
	# Each clump of hot fragments follows a ballistic arc and cools at the floor.
	for i in 11:
		var rock=Form.new()
		var angle=i*2.39996
		var vel=Vector3(cos(angle)*(1.6+2.*sin(i*7.)**2),3.7+3.9*cos(i*2.)**2,sin(angle)*1.98)*size
		for j in 4:
			var origin=Vector3(sin(j+i*4.),sin(i+j*5.),cos(j+3.*i))*.114
			var r=(.022+.041*cos(i+2.*j)**2)*size
			rock.ell(origin,Vector3(r,r*1.56,r),Form.tint("ff6d0b" if j==0 else ("ffb719" if j%2 else "482020"),1. if j!=2 else .71),Basis.IDENTITY,5)
		add(g,rock,pos,"slag",1.47,[pos,vel])

static func erupt(g,x,size):
	if DisplayServer.get_name()=="headless":return
	var m=Form.new()
	var pos=Vector3(x,.034,0)
	for j in 14:
		var t=j*2.39996
		var dir=Vector3(sin(t),0,cos(t))
		var height=.68+1.36*pow(cos(t*7.),2.)
		var p=dir*.21
		for i in range(1,7):
			var f=i/6.
			var q=dir*(.21+.48*f*f+.078*sin(f*12.+t))+Vector3.UP*height*f
			m.shaft(p,q,.19-.025*i,.164-.026*i,Color.WHITE,9)
			p=q
		m.ell(p,Vector3(.031,.082,.032),Color.WHITE,Basis.IDENTITY,7)
	var n=hot_mesh(g,m,pos,"eruption",.69,[size])
	g.power_fx.lamp(n,"ff680e",2.9,2.25).position.y=.42
	slag(g,pos+Vector3.UP*.16,size)
	g.sound("burst",.5)
	if size>1.2:
		g.sound("gong",.7)
		for side in [-1,1]:erupt(g,x+side*1.16,.85)

static func pool(g,a,radius):
	if DisplayServer.get_name()=="headless":return
	var m=Form.new()
	m.ell(Vector3.ZERO,Vector3(radius,.044,.69),Color.WHITE,Basis.IDENTITY,48)
	for j in 21:
		var angle=TAU*j/21.
		var r=.1+.053*sin(j*38.)
		m.ell(Vector3(cos(angle)*(radius-.094),.007,sin(angle)*.63),Vector3(r,.047,r),Color.WHITE,Basis.IDENTITY,7)
	var n=hot_mesh(g,m,Vector3(a.pool_x,.027,0),"lava",a.pool_left+.28,a)
	g.power_fx.lamp(n,"ff5605",2.1,1.94).position.y=.25

static func molten_fists(g,kit):
	for limb in kit.p.model.arms:
		var m=Form.new()
		m.ell(Vector3.ZERO,Vector3(.084,.103,.085),Color.WHITE,Basis.IDENTITY,20)
		for j in 8:
			var angle=TAU*j/8.
			var p=Vector3(.063*sin(angle),.018,.064*cos(angle))
			m.shaft(p,p+Vector3(p.x*.8,.174+.081*cos(angle*3.),p.z*.8),.034,.004,Color.WHITE,6)
		var n=hot_mesh(g,m,Vector3.ZERO,"molten",kit.effect+.5,[limb[1],kit])
		g.power_fx.lamp(n,"ff6417",1.36,1.12)

static func star(mesh,p,size,color):
	for i in 8:
		var d=Vector3(sin(i*PI/4.),cos(i*PI/4.),0)
		mesh.shaft(p,p+d*size*(.51 if i%2 else 1.),size*.196,.001,color,5)

static func stars(g,point):
	if DisplayServer.get_name()=="headless":return
	var m=Form.new()
	for i in 18:
		var p=Vector3(sin(i*2.4),cos(i*2.4),sin(i*5.))*(.25+i*.03)
		star(m,p,.052+.041*sin(i)**2,Form.tint("fff49e" if i%2 else "5dcaff",1.))
	add(g,m,point,"stars",.61)

static func wings(g,a,dive):
	for side in [-1,1]:
		var m=Form.new()
		for j in 14:
			var t=j/13.
			var base=Vector3(.12+t*.42,.08+t*.35,0.)
			var end=Vector3(.43+t*.88,-.42+1.32*t,.13*sin(PI*t))
			var bend=base.lerp(end,.56)+Vector3(.075,-.093,.0)
			m.shaft(base,bend,.049,.065,Form.tint("2057ab",.72),6)
			m.shaft(bend,end,.064,.001,Form.tint("94dfff" if j%2 else "fff6e0",.91),6)
			m.shaft(bend+Vector3.BACK*.061,end,.012,.001,Form.tint("a7f4ff",1.),4)
		m.shaft(Vector3.ZERO,Vector3(.59,.447,0),.078,.024,Form.tint("ffdc87",1.))
		var n=add(g,m,a.model.position+Vector3.UP*1.36,"wing",.59 if dive else 3.18,[a,side,dive])
		n.scale=Vector3.ONE*.05
	g.sound("rise",-2.)

static func bow(g,a,b):
	var m=Form.new()
	var prev=Vector3.ZERO
	for j in 25:
		var r=(j-12)/12.
		var p=Vector3(-r*r*.26+.059*sin(r*PI)**2,r*.64,.0)
		if j:m.shaft(prev,p,.026,.023,Form.tint("ffde7b" if j%3 else "ffe7ac",1.),6)
		if j in [0,24]:
			m.shaft(p,Vector3(-.496,0,0),.007,.008,Form.tint("5fffff",1.),4)
			star(m,p,.095,Form.tint("f5faff",1.))
		prev=p
	var n=add(g,m,a.model.position+Vector3.UP*1.58,"bow",a.start+.23,[a,b])
	n.rotation.y=PI if a.facing<0 else 0.

# Spell projectiles converge on the attack's contact frame. Duel resolves the actual hit.
static func missiles(g,a,b,kind,count):
	var start=a.model.position+Vector3(.44*a.facing,1.43,.11)
	for j in count:
		var m=Form.new()
		var u=j-(count-1)*.5
		var p=start
		var dest=Vector3(a.facing*u*.066,u*.089,.16)
		match kind:
			"knife","arrow":
				var blade=kind=="knife"
				var col=Form.tint("39fa80" if blade else "47caff",1.)
				var tip=Form.tint("e9ffbf" if blade else "ffde68",1.)
				var length=.42 if blade else .94
				m.shaft(Vector3.LEFT*length,Vector3.ZERO,.011,.022,col,6)
				m.shaft(Vector3.LEFT*(.33 if blade else .18),Vector3.ZERO,.069,.001,tip,4)
				m.shaft(Vector3(-.31 if blade else -.84,.103,0),Vector3(-.31 if blade else -.84,-.103,0),.016,.016,tip,6)
				p.y+=u*(.32 if blade else .26)
				p.x-=a.facing*absf(u)*.14
			"meteor":
				p=Vector3(b.x+u*.51-a.facing*.93,3.55+absf(u)*.12,-.4)
				dest=Vector3(u*.18,-.49+.19*sin(j),.1*sin(j*5.))
				star(m,Vector3.ZERO,.168,Form.tint("ffdf67" if j%2 else "80e2ff",1.))
				m.shaft(Vector3.ZERO,Vector3.LEFT*1.22,.049,.001,Form.tint("7ad0ff",1.),6)
			"ink":
				var col=Form.tint(PAINT[j%4],1.)
				m.ell(Vector3.ZERO,Vector3(.148,.12,.122),col)
				m.shaft(Vector3.ZERO,Vector3.LEFT*.486,.085,.001,col)
				for i in 4:m.ell(Vector3(-.14*i,.08*sin(i+j),0),Vector3.ONE*.037,col,Basis.IDENTITY,6)
				p.y+=u*.124
		var n=add(g,m,p,"projectile",a.start+.07,[p,b,dest,kind,a.start,u])
		n.scale=Vector3.ONE*.02

static func tags(g,b):
	if DisplayServer.get_name()=="headless":return
	for i in 3:
		var m=Form.new()
		m.ell(Vector3.ZERO,Vector3.ONE*.085,Form.tint(PAINT[i],1.))
		m.ell(Vector3(-.031,.039,.065),Vector3.ONE*.021,Form.tint("ffffff",1.),Basis.IDENTITY,6)
		add(g,m,b.model.position+Vector3.UP*2.24,"tag",8.,[b,i])

static func splash(g,b,burst,layers):
	if DisplayServer.get_name()=="headless":return
	var m=Form.new()
	for i in (46 if burst else 23):
		var r=i*2.4
		var d=Vector3(cos(r),sin(r),.4*sin(3.*r))
		var size=.046+.051*sin(i*5.)**2
		var p=d*(.24+.55*sin(i*46.)**2)
		var col=Form.tint(PAINT[i%4],1. if i%3 else .52)
		m.shaft(p*.48,p,.009,size*.9,col,6)
		m.ell(p,Vector3.ONE*size,col,Basis.IDENTITY,7)
		m.ell(p*1.3,Vector3.ONE*size*.37,col,Basis.IDENTITY,6)
	add(g,m,b.model.position+Vector3.UP*1.21,"splash",.69 if burst else .49,1.11+.23*layers if burst else .91)
	var pool=Form.new()
	for j in 27:
		var radius=.05+.19*cos(13.*j)**2
		var p=Vector3(sin(j*7.)*.61,.003*j,cos(j*5.)*.36)
		pool.ell(p,Vector3(radius,.006,radius),Form.tint(PAINT[j%4],.86),Basis.IDENTITY,8)
	add(g,pool,Vector3(b.x,.012,0),"pool",1.66)
	g.sound("burst",1. if burst else -5.)

static func tick(g,v,t,dt):
	var n=v.node
	var d=v.data
	var appear=clampf(v.age*9.,.02,1.)
	var fade=smoothstep(.63,1.,t)
	# Status timers stop during impact pauses and restart when a second hit refreshes them.
	if v.kind in ["tag","seal"]:
		var remaining=0.
		match v.kind:
			"tag":remaining=d[0].dry
			"seal":remaining=d.silence
		v.life=v.age+maxf(.25,remaining+.16)
		fade=1.-smoothstep(0.,.18,remaining)
		if remaining<=0.:
			n.hide()
			v.age=v.life
			return
	match v.kind:
		"clone":
			n.position=d[3]+Vector3.RIGHT*d[0]*(.32*sin(PI*t) if d[1]!="guard" else 0.)
			d[2].set_shader_parameter("phase",t)
			n.pose(dt,d[1],t,0.,d[0])
			return
		"seal":
			n.position=d.model.position+Vector3(0,2.195+.041*sin(v.age*7.),.16)
			n.scale=Vector3.ONE*appear
		"vent":
			n.position.x=d[0].x
			n.scale=Vector3.ONE*clampf(v.age/d[1],.16,1.)
		"slag":
			var age=v.age
			n.position=d[0]+d[1]*age-Vector3.UP*8.5*age*age
			n.rotation+=Vector3(1.6,3.5,4.6)*dt
			if n.position.y<0.:v.age=v.life
		"eruption":
			n.material_override.set_shader_parameter("phase",v.age)
			var h=.012+smoothstep(.0,.24,t)*(1.-smoothstep(.32,1.,t))
			n.scale=Vector3(.53+t*.85,h,.53+t*.65)*d[0]
			n.get_child(0).light_energy=3.*h
		"molten","lava":
			var remaining=d[1].effect if v.kind=="molten" else d.pool_left
			v.life=v.age+maxf(.24,remaining+.17)
			fade=1.-smoothstep(0.,.17,remaining)
			n.material_override.set_shader_parameter("phase",v.age)
			if v.kind=="molten":
				n.global_transform=d[0].global_transform.translated_local(Vector3(0,-.38,0))
			else:n.scale=Vector3.ONE*clampf(v.age*12.,.38,1.)
			if remaining<=0. or g.duel.end:v.age=v.life
		"aura":
			n.position=d.model.position
			n.rotation.y=v.age*4.4
		"wing":
			n.position=d[0].model.position+Vector3(0,1.39,-.19)
			n.rotation.y=(.41+.32*sin(v.age*13.))*d[1]+(PI if d[1]<0 else 0.)
			n.rotation.z=.17*d[1]*sin(v.age*8.)
			n.scale=Vector3.ONE*appear
			if not d[2] and d[0].flight<=0.:v.age=v.life
		"bow":
			var a=d[0]
			n.position=a.model.position+Vector3(a.facing*.62,1.55,.156)
			n.rotation.z=atan2(d[1].model.position.y-a.model.position.y-.32,absf(d[1].x-a.x))*a.facing
			n.scale=Vector3.ONE*appear
		"projectile":
			var goal=d[1].model.position+Vector3.UP*1.29+d[2]
			var f=clampf((v.age/d[4]-.18)/.82,0.,1.)
			n.position=d[0].lerp(goal,f)
			if d[3]=="ink":n.position.y+=sin(f*PI)*(.42+d[5]*.17)
			var dir=goal-d[0]
			n.rotation.z=atan2(dir.y,dir.x)
			n.scale=Vector3.ONE*appear
		"tag":
			n.position=d[0].model.position+Vector3(.223*(d[1]-1),2.25+.048*sin(v.age*6.+d[1]),.12)
			n.visible=d[0].paint>d[1]
		"stars","splash":
			n.scale=Vector3.ONE*(.09+sqrt(t)*(d if v.kind=="splash" else 1.21))
			n.rotation.z+=dt*.76
			n.position.y-=dt*t*1.53
		"pool":
			n.scale=Vector3.ONE*(.01+.99*appear)
	if v.age>=v.life:n.hide()
	n.transparency=fade
