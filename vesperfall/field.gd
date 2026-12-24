extends RefCounted
const Form=preload("res://form.gd")
var g
var root
var points=[]
var labels=[]
var near=-1
var order=[]
var cleared=[]
var target
var msg=""
var ttl=0.
var kind
var step
var pulse=0.
var clock=0.
var objects=[]
var sign_flip
var puzzle
var channel=0.
var exit_time=0.
var done=false
var flavor=""
var side_offer=false
var relic_pos
var hazard=[]
var warning=0.
var mode
const COLORS=["ffcf62","88f5ed","fe9972","83cfff"]
const SYMBOLS=["I","II","III"]
const VERBS=["Engage","Release","Strike","Freeze"]
const CLUES=["Start at the center and follow the sparks.","The longest shadow points toward the switch.","Red crystal holds the most heat.","Read the numbers from left to right."]
func _init(game):
	g=game
	root=Node3D.new()
	g.add_child(root)
	step=g.round_id/3-1
	target=g.row[6].split(";")[step]
	puzzle=g.mid in [7,33,34,23,6,2,43] or (step==1 and g.mid%4==1)
	kind=3 if g.mid in [6,7,8] else (1 if g.mid in [0,4,9,11,30,39,40] else (2 if g.mid in [10,16,20,25,27,31,32,44] else 0))
	sign_flip=-1 if (g.mid+step)%2 else 1
	order=[[0,1,2],[1,2,0],[2,0,1],[2,1,0],[1,0,2],[0,2,1]][(g.mid+step*5)%6]
	g.hero.position=Vector3(0,0,2.35)
	g.hero.aim=0
	g.hero.pose(0.,"walk")
	for j in 3:
		var point=Vector3(sign_flip*[-8.7,1.68,9.85][j],0,[-3.,-2.,1.5][(j+g.mid+step)%3])
		if step==1:point.z=-point.z-.45
		add_point(point,j)
	relic_pos=Vector3(sign_flip*(-13.5 if step!=1 else 13.5),0,3.75 if g.mid%2 else -4.46)
	if not str(g.mid) in g.data.relics:add_point(relic_pos,3)
	if step==1 and not g.stats.side:
		add_point(Vector3(-sign_flip*4.8,0,3.68),4)
	for j in 3:
		var p=Vector3((j-1)*6-1.9,.06,-.5)
		var a=Form.new()
		a.ring(Vector3.ZERO,.92,.031,Form.tint("fe4f20",1))
		a.ring(Vector3.ZERO,.76,.042,Form.tint("ff8e34"))
		var obj=a.finish(root,g.stage.mat,false)
		obj.position=p
		hazard.append(obj)
	flavor=target
	if puzzle:flavor+="   /   "+sequence_text()

func add_point(pos,i):
	var a=Form.new()
	var gold=Form.tint("daac60")
	var dark=Form.tint("222436",.55)
	var c=Form.tint(COLORS[kind] if i<3 else ("bb84ff" if i==3 else "72fff1"),1.)
	var b=Basis(Vector3.RIGHT,PI*.5)
	if i<3:
		a.lathe(Vector3.ZERO,[[0,.54],[.13,.55],[.22,.37],[.34,.34],[.74,.29],[.81,.4],[.88,.41],[.91,.08]],dark)
		a.ring(Vector3.UP*.83,.426,.05,gold)
		a.ring(Vector3.UP*.225,.414,.03,c)
		if kind==1:
			for j in 6:
				var dir=Basis(Vector3.UP,j*PI/3).z
				a.shaft(dir*.4+Vector3.UP*.87,dir*.4+Vector3.UP*1.92,.03,.027,gold)
			a.ring(Vector3.UP*1.91,.45,.046,dark)
			a.ell(Vector3.UP*1.54,Vector3(.112,.13,.122),c)
			a.lathe(Vector3.UP,[[0,.12],[.32,.19],[.41,.04]],gold)
		elif kind==2:
			for j in 3:
				a.lathe(Vector3(0,1.24+j*.22,0),[[-.09,.09],[0,.31],[.09,.06]],c,8)
		elif kind==3:
			a.lathe(Vector3.UP,[[0,.05],[.25,.25],[.86,.001]],c,5)
		else:
			a.ring(Vector3.UP*1.36,.4,.065,gold,b)
			a.box(Vector3.UP*1.36,Vector3(.29,.29,.15),c,Basis(Vector3.BACK,PI/4))
	else:
		a.ring(Vector3.UP*.93,.39,.045,c,b)
		a.ring(Vector3.UP*.93,.32,.036,gold,b.rotated(Vector3.UP,.77))
		a.box(Vector3.UP*.93,Vector3(.29,.29,.29),c,Basis(Vector3.BACK,PI/4))
	var obj=a.finish(root,g.stage.mat)
	obj.position=pos
	objects.append(obj)
	points.append(i)
	labels.append(SYMBOLS[i] if i<3 else ("LOST NAME" if i==3 else "SIDE DUEL"))

func sequence_text():
	var list=PackedStringArray()
	for i in order:list.append(SYMBOLS[i])
	return "  ›  ".join(list)

func use():
	if near<0 or done:return
	var id=points[near]
	if id==3:
		if g.data.relics.has(str(g.mid)):return
		g.data.relics[str(g.mid)]=true
		g.data.coins+=2
		g.save_game()
		msg="LOST NAME FOUND   /   +2 BRASS"
		g.sound("bell")
		ttl=2.
		objects[near].visible=false
		near=-1
		return
	if id==4:
		g.sidefight=true
		g.setup_fight()
		return
	if puzzle and id!=order[cleared.size()]:
		for j in 3:objects[j].visible=true
		cleared.clear()
		ttl=1.66
		msg="LOCK RESET   /   "+sequence_text()
		g.sound("break")
		return
	g.impact(objects[near].position+Vector3.UP,g.hero.lum,1.)
	g.sound(["bell","rise","burst","ice"][kind])
	cleared.append(id)
	objects[near].visible=false
	near=-1
	pulse=.5
	if cleared.size()==3:
		done=true
		g.stats.tasks+=3
		g.health=minf(1.,g.health+.35)
		g.stamina=minf(100.,g.stamina+20)
		msg="SECURED   /   +35% VITALITY"
		ttl=1.35
		g.sound("gong")

func run(dt,c):
	clock+=dt
	ttl-=dt
	warning-=dt
	pulse-=dt
	if done:
		g.hero.pose(dt,"win",0.)
		if ttl<=0:g.after_field()
		return
	var axis=Vector3(c.x,0,c.z).limit_length()
	var a=g.hero
	a.position+=axis*dt*(7. if c.guard else 4.4)
	a.position.x=clampf(a.position.x,-14.5,14.5)
	a.position.z=clampf(a.position.z,-4.83,4.36)
	if axis.length()>.1:a.aim=lerp_angle(a.aim,atan2(axis.x,axis.z)-1.3,minf(1.,dt*17))
	a.pose(dt,"skill" if pulse>0 else "walk",1.-pulse*2.,axis.length()*2.2)
	near=-1
	for i in objects.size():
		var obj=objects[i]
		if not obj.visible:continue
		if points[i]>=3:
			obj.rotation.y+=dt
			obj.position.y=.15*sin(clock*2.)
		if obj.position.distance_to(a.position)<1.6:near=i
	for i in hazard.size():
		var obj=hazard[i]
		obj.position.z=sin(clock*.93+i*1.6)*3.6
		var active=fmod(clock+i*.81,3.)<1.78
		obj.visible=active
		if active and warning<=0 and a.position.distance_to(obj.position)<.92:
			g.health=maxf(.2,g.health-.07)
			warning=1.
			a.blink=.85
			g.sound("crash")
			g.impact(a.position+Vector3.UP*.1,Color("ff5126"),.52)
			msg="RIFT BURN   /   AVOID THE RED RINGS"
			ttl=1.15
