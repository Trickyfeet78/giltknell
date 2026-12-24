extends RefCounted
const Form=preload("res://form.gd")
var rng=RandomNumberGenerator.new()
var ice
var flame
var quad
var chip
var ember

func materials():
	if ice:return
	ice=ShaderMaterial.new()
	ice.shader=preload("res://crystal.gdshader")
	ice.set_shader_parameter("cloud",Form.grain)
	flame=ShaderMaterial.new()
	flame.shader=preload("res://combustion.gdshader")
	flame.set_shader_parameter("cloud",Form.grain)
	quad=QuadMesh.new()
	quad.size=Vector2.ONE
	quad.material=flame
	var a=Form.new()
	a.shaft(Vector3(0,-.046,0),Vector3(.016,.084,0),.029,.001,Form.tint("ffffff"),5)
	var holder=Node3D.new()
	chip=a.finish(holder,ice,false).mesh
	chip.surface_set_material(0,ice)
	holder.free()
	ember=SphereMesh.new()
	ember.radius=.008
	ember.height=.062
	ember.radial_segments=6
	ember.rings=3
	var hot=StandardMaterial3D.new()
	hot.shading_mode=0
	hot.emission_enabled=true
	hot.emission=Color("ff7814")
	hot.emission_energy_multiplier=4.
	hot.albedo_color=Color("ff4b09")
	ember.material=hot

func lamp(parent,color,energy,radius):
	var light=OmniLight3D.new()
	light.light_color=Color(color)
	light.omni_range=radius
	light.light_energy=energy
	parent.add_child(light)
	return light

func debris(g,p,hot=false,direction=0.):
	materials()
	for j in (28 if hot else 39):
		var n=MeshInstance3D.new()
		n.mesh=ember if hot else chip
		n.cast_shadow=0
		g.effects.add_child(n)
		var angle=rng.randf()*TAU
		var axis=Vector3(cos(angle),0,sin(angle))
		n.position=p+axis*rng.randf_range(.02,.31)+Vector3.UP*rng.randf_range(-.55,.5)
		n.position.y=maxf(.065,n.position.y)
		var v=axis*rng.randf_range(.52,2.95)+Vector3(direction*rng.randf_range(.2,1.68),rng.randf_range(.13,3.47),0)
		n.rotation.z=-atan2(v.x,v.y)
		g.fx.append({"node":n,"type":"spark" if hot else "chip","v":v,"age":0.,"life":rng.randf_range(.43,.97),"scale":rng.randf_range(.4,1.52)})

func trail(g,p,w):
	materials()
	var n=MeshInstance3D.new()
	n.mesh=quad
	n.cast_shadow=0
	g.effects.add_child(n)
	n.position=p
	g.fx.append({"type":"flame","node":n,"scale":w,"age":0.,"life":rng.randf_range(.21,.41)})

func ignite(g,who,time):
	var hub=Node3D.new()
	g.effects.add_child(hub)
	hub.position=who.position+Vector3.UP*1.03
	lamp(hub,"ff6e20",1.43,1.84)
	g.fx.append({"node":hub,"type":"burn","age":0.,"life":time,"follow":who,"next":0.})
	debris(g,hub.position,true,-who.fight_dir)
	g.sound("combust",-3)

func arc(geom,a,b,radius,depth):
	var prev=a
	var steps=clampi(ceili(a.distance_to(b)*14.),7,47)
	var core=Form.tint("bcffff",1.)
	var blue=Form.tint("308dff",1.)
	for i in range(1,steps+1):
		var f=float(i)/steps
		var w=(.098 if depth else .053)*sin(PI*f)
		var pt=a.lerp(b,f)+Vector3(rng.randf_range(-w,w),rng.randf_range(-w,w),rng.randf_range(-w,w))
		geom.shaft(prev,pt,radius,radius*(1.-f*.35),core if depth else blue,4)
		if depth and i%5==3:
			var end=pt+(b-a).normalized()*.25+Vector3(rng.randf_range(-.42,.42),rng.randf_range(-.52,.52),.18)
			arc(geom,pt,end,radius*.35,false)
		prev=pt

func lightning(g,who,target,ultimate):
	var hub=Node3D.new()
	g.effects.add_child(hub)
	var light=lamp(hub,"73d6ff",3.2,3.1)
	light.position=target.position+Vector3(0,1.32,.43)
	var phases=[]
	for j in 4:
		var geom=Form.new()
		var q=target.position+Vector3(0,1.3,.15)
		for hand in who.arms:
			arc(geom,hand[1].to_global(Vector3.DOWN*.404),q,.016,true)
		if ultimate or j==1 or j==2:
			arc(geom,q+Vector3(.5-j*.28,3.,-.34),q,.027,true)
			arc(geom,q,Vector3(q.x+.24,.011,.24),.011,true)
		var bolt=geom.finish(hub,g.stage.mat,false)
		bolt.visible=j==0
		phases.append(bolt)
	g.fx.append({"node":hub,"type":"arc","age":0.,"life":.39 if ultimate else .26,"phases":phases,"light":light})
	g.sound("thunder",-2)

# A clock face drawn in the plane of the fight, with a separate pair of hands.
func dial(g,who,life,reverse=false,victim=null):
	if DisplayServer.get_name()=="headless":return
	var root=Node3D.new()
	g.effects.add_child(root)
	root.position=who.position+Vector3(0,1.08,-.41)
	var geom=Form.new()
	var rim=Form.tint("ffac28",1.)
	var gold=Form.tint("ffde87",1.)
	var axis=Basis(Vector3.RIGHT,PI*.5)
	for r in [.73,.83,.88]:geom.ring(Vector3.ZERO,r,.014,rim,axis,72)
	for j in 60:
		var dir=Vector3(sin(TAU*j/60.),cos(TAU*j/60.),0.)
		var major=j%5==0
		geom.shaft(dir*.823,dir*(.63 if major else .76),.016 if major else .006,.006,gold,5)
	geom.finish(root,g.stage.mat,false)
	var arms=Form.new()
	arms.shaft(Vector3.DOWN*.16,Vector3.UP*.73,.027,.007,gold)
	arms.shaft(Vector3.ZERO,Vector3(.39,.22,0),.041,.008,rim)
	var hands=arms.finish(root,g.stage.mat,false)
	lamp(root,"ffbc4c",1.1,1.7)
	g.fx.append({"type":"dial","node":root,"follow":who,"hands":hands,"age":0.,"life":life,"reverse":reverse,"victim":victim})

func sand(g,who,life):
	if DisplayServer.get_name()=="headless":return
	var geom=Form.new()
	# Wind the grains into three tapering arms, with a finer layer between them.
	for j in 580:
		var h=rng.randf()
		var angle=h*8.+(j%3)*TAU/3.+rng.randf_range(-.34,.34)
		var radius=.23+.41*h*h+rng.randf_range(-.12,.17)
		var dir=Vector3(sin(angle),0,cos(angle))
		var p=dir*radius+Vector3.UP*(h*1.82)
		var trail=dir.cross(Vector3.UP)*rng.randf_range(.024,.21)
		var c=Form.tint(["ed962c","c47620","ffcd54","ffecab"][j%4],1. if j%7==0 else .46)
		geom.shaft(p,p+trail+Vector3.DOWN*.045,rng.randf_range(.004,.021),.001,c,3)
	var n=geom.finish(g.effects,g.stage.mat,false)
	n.position=who.position
	lamp(n,"ffaf3b",1.32,1.74).position.y=.48
	g.fx.append({"type":"sand","node":n,"follow":who,"age":0.,"life":life})

func rewind(g,origin,who):
	if DisplayServer.get_name()=="headless":return
	dial(g,who,.72,true)
	var geom=Form.new()
	for i in 96:
		var x=origin.lerp(who.position,rng.randf())
		var p=x+Vector3(rng.randf_range(-.26,.26),rng.randf_range(.08,1.79),rng.randf_range(-.23,.23))
		geom.shaft(p,p+(who.position-origin)*.34+Vector3.UP*.065,.013,.0001,Form.tint("ffc64b",1.),4)
	var obj=geom.finish(g.effects,g.stage.mat,false)
	g.fx.append({"node":obj,"age":0.,"life":.33,"type":"rewind"})

func double_strike(g,caster,target):
	if DisplayServer.get_name()=="headless":return
	var double=g.make_actor(3)
	double.position=target.model.position+Vector3(caster.facing*.94,0,-.23)
	double.position.y=0.
	var matter=ShaderMaterial.new()
	matter.shader=preload("res://sand.gdshader")
	matter.set_shader_parameter("cloud",Form.grain)
	for part in double.get_children():
		if part is MeshInstance3D and part!=double.shadow:
			part.material_override=matter
			part.cast_shadow=0
	double.freeze_state(true)
	double.shadow.hide()
	sand(g,double,caster.start+.35)
	g.fx.append({"type":"double","node":double,"caster":caster,"mat":matter,"target":target,"age":0.,"life":caster.start+.46})

func tick(g,v,t,dt):
	var n=v.node
	match v.type:
		"spark","chip":
			var hot=v.type=="spark"
			v.v.y-=(3.4 if hot else 13.7)*dt
			n.position+=dt*v.v
			if n.position.y<.029:
				n.position.y=.029
				v.v*=Vector3(.72,-.31,.72)
			if hot:n.rotation.z=-atan2(v.v.x,v.v.y)
			else:n.rotation+=dt*Vector3(5.,7.,11.)
			n.scale=Vector3.ONE*v.scale*(1.-smoothstep(.57,1.,t))
		"flame":
			n.position.y+=dt*.76
			n.scale=Vector3(v.scale,v.scale*1.59,1.)*(1.-smoothstep(.13,1.,t))
		"burn":
			n.position=v.follow.position+Vector3.UP*1.06
			n.get_child(0).light_energy=(1.9+.41*sin(v.age*29.))*(1.-t)
			if v.age>=v.next:
				v.next+=.039
				trail(g,n.position+Vector3(rng.randf_range(-.29,.29),rng.randf_range(-.38,.36),rng.randf_range(-.2,.24)),.49*(1.-t)+.12)
		"arc":
			var phase=mini(3,int(t*4))
			for k in 4:v.phases[k].visible=k==phase
			v.light.light_energy=(3.4+.94*sin(t*9.))*(1.-t*t)
		"dial":
			n.position=v.follow.position+Vector3(0,1.08,-.41)
			if v.victim!=null and v.victim.stasis<=0.:
				v.age=v.life
				n.visible=false
				return
			v.hands.rotation.z=t*TAU*2. if v.reverse else minf(t*9.,1.)*1.27
			n.scale=Vector3.ONE*maxf(.01,smoothstep(0.,.11,t)*(1.-smoothstep(.88,1.,t)))
		"sand":
			if is_instance_valid(v.follow):n.position=v.follow.position
			n.rotation.y=v.age*10.
			n.scale.y=maxf(.01,sin(t*PI))
			n.transparency=smoothstep(.7,1.,t)
		"rewind":
			n.transparency=t
		"double":
			if v.caster.move!="super" and v.age<v.caster.start:v.age=v.life
			n.position.x=v.target.x+.94*v.caster.facing
			n.pose(dt,"smash",t,0.,-v.caster.facing)
			v.mat.set_shader_parameter("cut",maxf(1.-t*4.,smoothstep(.63,.98,t)))
