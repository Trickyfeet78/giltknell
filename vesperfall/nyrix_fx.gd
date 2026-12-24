extends RefCounted
const Form=preload("res://form.gd")
const PORTAL=preload("res://rift.gdshader")

# Gameplay remains in Duel and Arts. These effects share the arena's cleanup and pause timing.
static func portal(g,pos,radius,life,vertical=false,opening=true):
	if DisplayServer.get_name()=="headless":return
	var disk=MeshInstance3D.new()
	disk.mesh=QuadMesh.new()
	disk.mesh.size=Vector2.ONE*2.*radius
	disk.cast_shadow=0
	var mat=ShaderMaterial.new()
	mat.shader=PORTAL
	mat.set_shader_parameter("opening",opening)
	disk.material_override=mat
	g.effects.add_child(disk)
	disk.position=pos
	if not vertical:disk.rotation.x=-PI*.5
	var light=g.power_fx.lamp(disk,"b43cff",1.6,1.9)
	light.position.z=.26
	g.fx.append({"node":disk,"type":"portal","age":0.,"life":life,"light":light,"opening":opening})

static func cast(g,target,ultimate,start):
	var center=Vector3(target.x,.038,0)
	portal(g,center,1.25 if ultimate else .93,start+.46)
	if ultimate:portal(g,center+Vector3(0,1.48,-.65),1.63,start+.87,true)

static func blink(g,origin,dest,face):
	if DisplayServer.get_name()=="headless":return
	var offset=Vector3(-.33*face,1.01,-.33)
	portal(g,origin+offset,1.12,.34,true)
	portal(g,dest+offset,1.27,.5,true)
	var path=Form.new()
	for j in 24:
		var h=Vector3(0,.23+j*.066,.12*sin(j*1.4))
		path.shaft(origin.lerp(dest,(j%4)*.16)+h,dest+h,.002,.011,Form.tint("d977ff" if j%4 else "ffccff",1.),4)
	var trail=path.finish(g.effects,g.stage.mat,false)
	g.fx.append({"node":trail,"type":"rewind","age":0.,"life":.23})
	g.sound("swish",2)

static func lift(g,target,ultimate):
	if DisplayServer.get_name()=="headless":return
	var shape=Form.new()
	var radius=.68 if ultimate else .49
	for j in 6:
		var prev=Vector3.ZERO
		for i in 21:
			var k=i/20.
			var angle=TAU*j/6.+k*3.7
			var dir=Vector3(cos(angle),0,sin(angle))
			var pos=dir*radius*(1.+.32*sin(k*PI))+Vector3.UP*k*2.12
			if i:
				shape.shaft(prev,pos,.021*(1.-k)+.004,.023*(1.-k),Form.tint("edaaff" if j%3==0 else "a130ff",1.),4)
			prev=pos
			if i%3==0:
				shape.shaft(pos+dir*.11,pos+dir*.12+Vector3.UP*.123,.024,.001,Form.tint("ffabff",1.),4)
	var column=shape.finish(g.effects,g.stage.mat,false)
	column.position=Vector3(target.x,.04,0)
	g.fx.append({"node":column,"type":"lift","age":0.,"life":.64 if ultimate else .55})
	g.sound("burst",1)

static func orbit(g,kit):
	if DisplayServer.get_name()=="headless":return
	var metal=Form.tint("9024e7",1.)
	var edge=Form.tint("feeaff",1.)
	var shape=Form.new()
	# A crescent edge with a second, inset arc and a floating hilt.
	for j in 16:
		var a=-1.34+j*.1675
		var b=a+.1675
		var p=Vector3(cos(a),sin(a),0)
		var q=Vector3(cos(b),sin(b),0)
		shape.shaft(p*.224,q*.224,.01,.009,edge,5)
		shape.shaft(p*.192,q*.192,.047*cos(a),.047*cos(b),metal,6)
	shape.shaft(Vector3(-.02,-.13,0),Vector3(.16,0,0),.002,.027,edge,5)
	shape.shaft(Vector3(-.02,.13,0),Vector3(.16,0,0),.002,.027,edge,5)
	for i in 3:
		var n=shape.finish(g.effects,g.stage.mat,false)
		n.position=kit.p.model.position+Vector3.UP
		g.fx.append({"node":n,"type":"blade","age":0.,"life":30.,"kit":kit,"slot":i,"flight":-1.})

static func tick(v,t,dt):
	var n=v.node
	match v.type:
		"portal":
			var fade=1.-smoothstep(.61,1.,t)
			var width=.06+.94*smoothstep(0.,.23,t) if v.opening else .32+1.22*sqrt(t)
			n.scale=Vector3.ONE*width
			n.material_override.set_shader_parameter("phase",v.age)
			n.material_override.set_shader_parameter("power",fade)
			v.light.light_energy=1.6*fade
		"lift":
			n.rotation.y=-t*4.
			n.scale.y=.05+.95*smoothstep(0.,.48,t)
			n.position.y=.04+.47*t
			n.transparency=smoothstep(.38,1.,t)
		"blade":
			var kit=v.kit
			if v.flight<0.:
				if kit.effect<=0. or kit.p.hp<=0.:
					n.hide()
					v.age=v.life
					return
				if kit.blades<=v.slot:
					v.flight=0.
					v.origin=n.position
					v.dest=kit.e.model.position+Vector3(0,1.19,.29)
				else:
					var a=TAU*v.slot/3.+v.age*3.4
					n.position=kit.p.model.position+Vector3(.81*cos(a),1.28+.35*sin(a)+.085*cos(v.age*5.),.62*sin(a))
					n.rotation=Vector3(.2*cos(a),.43*sin(a),a+.27)
					n.scale=Vector3.ONE*clampf(minf(v.age,kit.effect)*7.,.01,1.)
					return
			v.flight+=dt
			var u=minf(1.,v.flight/.145)
			n.position=v.origin.lerp(v.dest,u)+Vector3.UP*.3*sin(PI*u)
			n.rotation.z+=dt*22.
			n.scale=Vector3.ONE*(1.-.95*smoothstep(.78,1.,u))
			if u>=1.:v.age=v.life
