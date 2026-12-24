extends Node3D
const Actor=preload("res://actor.gd")
const Stage=preload("res://stage.gd")
const Form=preload("res://form.gd")
const Duel=preload("res://duel.gd")
const Field=preload("res://field.gd")
const Quartet=preload("res://quartet_fx.gd")
const Nyrix=preload("res://nyrix_fx.gd")
var power_fx=preload("res://power.gd").new()
const Hud=preload("res://hud.gd")
const NAMES=Actor.NAMES
# The narration track reserves indices 15–17. Playable fighter IDs are independent.
const NARRATORS={15:"Chronicle",17:"The Hollow King"}
const ROLES=["Runner","Sentinel","Mauler","Oracle","Knife"]
const GRADES=["D","C","B","A","S"]
const DIFF=["Story","Apprentice","Warrior","Ruthless"]
const GARBS=["Ceremonial","Ivory","Midnight"]
const EQUIP=["Breastplate","Gauntlets","Focus coil"]
const CHALLENGES=["Land a four-hit combo","Deflect three attacks","Land twelve heavy hits","Use five special moves","Dodge four attacks","Land five low sweeps"]
const ACTS=["First watch","Reinforcements","Vanguard","Last guardian"]
var data={"far":0,"coins":0,"xp":{},"best":{},"relics":{},"choices":{},"skins":{},"gear":[0,0,0],"difficulty":2,"epic":true,"volume":75,"motion":true,"vote":0,"checkpoint":{},"replay":{},"endings":{},"extras":[],"hints":true,"news":true}
var save_path="user://chronicle.save"
var story=[]
var chapters=[]
var extras=[]
var mid=0
var row
var round_id=0
var team=[]
var pick=0
var devices=preload("res://local_input.gd").new()
var versus=false
var local_ids=[3,4]
var arena=7
var best_of=3
var winner=0
var disconnected_pair=[]
var move_owner=0
var practice=false
var spar_mode=0
var opponent_id=9
var health=1.
var stamina=30.
var stats
var chapter
var sets=0
var lost_sets=0
var grade=0
var prize=0
var earned=""
var hero
var foe
var stage
var cam
var ui
var music
var speech
var music_id=-1
var scene="title"
var menu=""
var page=0
var sel=0
var idx=0
var mode="story"
var duel
var field
var fx=[]
var shake=0.
var slow=0.
var veil=.0
var age=0.
var clock=0.
var shot=0.
var lines=[]
var line=""
var speaker=""
var speaking=-1
var line_t=0.
var line_len=0.
var purpose=""
var toast=""
var toast_t=0.
var decision=0
var bracket=0
var ending=0
var sidefight=false
var target_rank=0
var queued=""
var joy=false
var demo=false
var test=false
var auto=false
var harness
var credits_time=0.
var effects
var cast=[]
var last_kind=0
var settings_from="title"
var mode_before="title"
var error_save=false

func _ready():
	get_tree().auto_accept_quit=false
	devices.refresh(Input.get_connected_joypads())
	Input.joy_connection_changed.connect(pad_change)
	var args=OS.get_cmdline_user_args()
	demo="--gallery" in args
	test="--techniques" in args or "--couch" in args or "--playthrough" in args or "--trailer" in args or "--promo" in args or "--arts" in args or "--verify" in args or demo or "--smoke" in args
	if test:save_path="user://qa.save"
	randomize()
	if test:seed(777)
	for text in FileAccess.get_file_as_string("res://story.txt").strip_edges().split("\n"):
		var parts=text.strip_edges().split("|")
		if parts[0]!="":chapters.append(parts[0])
		story.append(parts)
	extras=FileAccess.get_file_as_string("res://extras.txt").strip_edges().split("\n")
	if not test:load_game()
	cam=Camera3D.new()
	add_child(cam)
	cam.near=.048
	cam.fov=35
	cam.far=145
	effects=Node3D.new()
	add_child(effects)
	music=AudioStreamPlayer.new()
	speech=AudioStreamPlayer.new()
	add_child(music)
	add_child(speech)
	volume()
	music.volume_db=-19
	var canvas=CanvasLayer.new()
	add_child(canvas)
	ui=Hud.new()
	ui.g=self
	canvas.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title()
	if test:
		harness=load("res://test.gd").new()
		harness.g=self
		add_child(harness)

func load_game():
	for path in [save_path,save_path+".bak"]:
		if not FileAccess.file_exists(path):continue
		var record=FileAccess.open(path,FileAccess.READ)
		if not record:continue
		var saved=record.get_var(false)
		if saved is Dictionary and saved.has("checkpoint"):
			data.merge(saved,true)
			return

func save_game():
	var f=FileAccess.open(save_path+".tmp",FileAccess.WRITE)
	if f==null:
		error_save=true
		return
	f.store_var(data,false)
	f.flush()
	error_save=f.get_error()!=OK
	f.close()
	if error_save:return
	var path=ProjectSettings.globalize_path(save_path)
	if FileAccess.file_exists(path):DirAccess.rename_absolute(path,path+".bak")
	error_save=DirAccess.rename_absolute(path+".tmp",path)!=OK

func checkpoint(next):
	if mode=="arcade" or sidefight:return
	var slot="checkpoint" if mode=="story" else "replay"
	data[slot]={"m":mid,"sets":sets,"lost_sets":lost_sets,"round":round_id,"pick":pick,"hp":health,"mp":stamina,"stats":stats.duplicate(true),"next":next,"draw":bracket}
	save_game()

func resume(slot="checkpoint"):
	var s=data[slot]
	mode="story" if slot=="checkpoint" else "replay"
	if s.is_empty():launch(data.far if data.far<45 else 0);return
	sets=s.get("sets",0)
	lost_sets=s.get("lost_sets",0)
	round_id=s.round
	pick=s.pick
	health=s.hp
	stamina=s.mp
	stats=s.stats.duplicate(true)
	bracket=s.get("draw",0)
	sidefight=false
	prepare(s.m)
	match s.next:
		"field":begin_field()
		"outro":outro()
		"boss":boss_intro()
		"intro":intro()
		"council":council()
		"bracket":draw_bracket()
		"choice":choose_end()
		_:setup_fight()

func mastery(id):
	return mini(10,int(data.xp.get(str(id),0)/4))

func roster():
	if practice:return [4,3,2,0,1]+range(5,NAMES.size())
	var list=[0,3,4,1,2]+range(15,NAMES.size())
	for i in mini(45,data.far+1):
		if story[i][3]=="*":continue
		for s in story[i][3].split(","):
			if not int(s) in list:list.append(int(s))
	for a in data.extras:
		if not a in list:list.append(a)
	return list

func reset_stats():
	stats={"time":0.,"hurt":0,"hits":0,"heavy":0,"skills":0,"parries":0,"counters":0,"dodges":0,"sweeps":0,"best":0,"tasks":0,"side":false,"losses":0,"wins":0}

func challenge():
	match (mid%6 if mid!=37 else 1):
		0:return stats.best>=4
		1:return stats.parries>=3
		2:return stats.heavy>=12
		3:return stats.skills>=5
		4:return stats.dodges>=4
		5:return stats.sweeps>=5
	return false

func set_scene(s):
	scene=s
	menu=""
	speech.stream_paused=false
	sel=0
	clock=0
	veil=.34
	speech.stop()
	for node in cast:
		if is_instance_valid(node):node.queue_free()
	cast=[]
	for item in fx:
		if is_instance_valid(item.node):item.node.queue_free()
	fx.clear()
	if field and is_instance_valid(field.root):field.root.queue_free()
	field=null
	duel=null
	slow=0
	shake=0

func swap_stage(n):
	if stage and stage.no==n:return
	if stage:
		remove_child(stage)
		stage.queue_free()
	stage=Stage.new()
	add_child(stage)
	stage.build(n,int(story[n][7]))
	if music_id!=n:
		music_id=n
		music.stream=load("res://sound/song%02d.ogg"%n)
		music.stream.loop=true
		if DisplayServer.get_name()!="headless":music.play()

func volume():
	AudioServer.set_bus_volume_db(0,linear_to_db(data.volume/100.))
	AudioServer.set_bus_mute(0,data.volume==0)

func sound(key,adjust=0.):
	if DisplayServer.get_name()=="headless":return
	var a=AudioStreamPlayer.new()
	add_child(a)
	a.stream=load("res://sound/"+key+".ogg")
	a.volume_db=-9.+adjust
	a.pitch_scale=randf_range(.91,1.06)
	a.finished.connect(a.queue_free)
	a.play()

func say(m,j):
	var words=(story[m][j+8] if m<45 else extras[j]).strip_edges()
	var id=int(words.get_slice(" ",0))
	speaking=id
	speaker=row[5] if id==16 else (NARRATORS[id] if id in NARRATORS else NAMES[id])
	line=words.substr(words.find(" ")+1)
	speech.stream=load("res://voices/%02d_%02d.ogg"%[m,j])
	speech.volume_db=-2.
	line_t=0.
	line_len=speech.stream.get_length()+.53
	if DisplayServer.get_name()!="headless":speech.play()

func make_actor(who,enemy=false,chief=false,look=0):
	var a=Actor.new()
	add_child(a)
	var outfit=data.skins.get(str(who),0)
	if versus and enemy and local_ids[0]==local_ids[1]:outfit=(outfit+1)%3
	a.build(who,outfit,enemy,chief,look)
	return a

func fighters(a,b=-1,chief=false,look=0):
	if hero:hero.queue_free()
	if foe:foe.queue_free()
	hero=make_actor(a)
	foe=make_actor(b,true,chief,look)
	hero.position.x=-1.14
	foe.position.x=1.14
	foe.pose(0,"idle",0,0,-1.)

func title():
	versus=false
	disconnected_pair=[]
	move_owner=0
	practice=false
	set_scene("title")
	mode="story"
	row=story[0]
	swap_stage(0)
	stage.change=0.
	fighters(0,12)
	foe.visible=true
	hero.position=Vector3(.211,0.,-.015)
	foe.position=Vector3(1.085,0.,-.26)
	hero.aim=-.63
	hero.pose(0.,"show",0.,0.,-1.)
	home_camera()

func home_camera():
	hero.aim=-.67+sin(age*.39)*.084
	hero.pose(.016,"versus",.0,0.,1.)
	foe.aim=.69+sin(age*.37)*.078
	foe.pose(.016,"versus",0.,0.,-1.)
	camera(Vector3(0,1.58,2.66+sin(age*.3)*.035),Vector3(0,1.54,0),32.,true)

func prepare(i):
	menu=""
	mid=i
	row=story[i]
	chapter=mid/3
	swap_stage(i)
	team=[]
	if row[3]=="*" or mode=="arcade":team=[pick]
	else:
		for s in row[3].split(","):team.append(int(s))
	stage.change=0
	stats=stats if stats else {}
	toast_t=0
	sidefight=false

func launch(i,run="story",who=-1):
	mode=run
	sets=0
	lost_sets=0
	round_id=0
	health=1.
	stamina=35.
	bracket=0
	reset_stats()
	if who>=0:pick=who
	if story[i][3]=="*" and who<0 and mode!="arcade":
		page=i
		menu="picker"
		idx=0
		sel=0
		return
	prepare(i)
	if mode=="arcade":
		round_id=9
		setup_fight()
	else:intro()

func hero_id():
	if mode=="arcade":return pick
	if mid==23 and round_id>=9:return 3
	if mid==14 and round_id>=9:return 11
	if mid==44 and round_id>=9:return team[mini(3,round_id-9+sets)]
	return team[(round_id/3)%team.size()]

func boss_id():
	if mid in [13,17,22,25] and round_id>9:return -1
	if mid==35 or mid==37:return 14
	if mid==36:return 13
	if mid==14 and round_id in [6,7,8]:return 9
	if mid==23 and round_id in [6,7,8]:return 4
	return -1

func seq(start,end,m=-1):
	var a=[]
	for i in range(start,end):a.append([m if m!=-1 else mid,i])
	return a

func film(key,script):
	set_scene("film")
	purpose=key
	lines=script
	shot=0
	var first=hero_id()
	if key=="final":first=team[0]
	fighters(first,boss_id(),key in ["boss","outro","final","ending"],mid+round_id)
	if key in ["intro","final","ending","outro"] or mid in [34,41]:
		for j in 6:
			var friend=key=="final" or (key in ["outro","ending"] and j%2==0)
			var npc=make_actor(([3,4,2,1,9,12][j] if friend else -1),not friend,false,mid+j)
			npc.position=Vector3((j%3-1)*2.4+(j/3)*1.2,0.,-3.-j/3*2.)
			cast.append(npc)
	if key=="intro":
		hero.position.x=-1.71
		foe.position.x=1.71
	if key=="outro":foe.position.x=1.61
	cut()

func cut():
	if shot>=lines.size():
		film_end()
		return
	var pair=lines[shot]
	say(pair[0],pair[1])
	veil=.16
	if purpose=="final":
		if shot in [1,2,3]:
			var a=cast[shot-1]
			var pos=a.position
			a.position=hero.position
			hero.position=pos
			cast[shot-1]=hero
			hero=a
		impact(foe.position+Vector3.UP*1.37,hero.lum,1.5)
		sound("burst")

func film_end():
	match purpose:
		"intro":
			if mid==15:council()
			elif chapter==9:draw_bracket()
			else:setup_fight()
		"boss":setup_fight()
		"phase":setup_fight()
		"outro":
			if mid==44:choose_end()
			else:reward()
		"final":outro()
		"ending":
			set_scene("credits")
			foe.visible=false
			credits_time=0.
		"post":reward()

func intro():
	checkpoint("intro")
	film("intro",seq(0,2))

func boss_intro():
	checkpoint("boss")
	film("boss",seq(3,4))

func outro():
	checkpoint("outro")
	film("outro",seq(4,row.size()-8))

func council():
	set_scene("council")
	checkpoint("council")

func draw_bracket():
	set_scene("bracket")
	checkpoint("bracket")

func choose_end():
	set_scene("choice")
	checkpoint("choice")

func finish_story(value):
	ending=value
	data.endings[str(ending)]=true
	save_game()
	var a=seq(2+ending*2,4+ending*2,45)
	film("ending",a)

func post():
	film("post",seq(8+ending*1 if ending!=1 else 10,10 if ending==0 else (11 if ending==1 else 12),45))

func enemy_label():
	if sidefight:return "Keeper of Names"
	if mode=="arcade":return Actor.NAMES[foe.id]
	if boss_id()!=-1:return NAMES[boss_id()]
	if round_id>=9:
		if mid==42:return ["General Gale","General Salt","General Night"][round_id-9]
		return row[5]
	if mid==13 and round_id%3==2:return ["Marshal Keel","Marshal Flint","Marshal Thorn"][round_id/3]
	if chapter==9:return opponent(round_id)
	if mid in [6,37] and round_id<3:return ["Tutor","Second Key","Sparring Lead"][round_id]
	return row[4]+" "+ROLES[archetype()]

func opponent(j):
	return NAMES[(mid+bracket*7+j*4)%NAMES.size()]+"  •  "+ROLES[(j+bracket)%5]

func archetype():return (mid*7+round_id*3+round_id/3+bracket*2+sets*2+lost_sets)%5

func setup_fight():
	set_scene("fight")
	var chief=(round_id>=9 and mode!="arcade") or sidefight or (mid in [13,42] and round_id%3==2)
	var id=boss_id()
	if mode=="arcade":id=opponent_id
	if sidefight:id=13 if mid==36 else 12
	elif mode!="arcade" and chapter==9 and not chief:id=(mid+bracket*7+round_id*4)%NAMES.size()
	elif mid==37 and not chief:id=(round_id*5+1)%14
	fighters(hero_id(),id,chief,mid*3+round_id+bracket*2+6)
	var rule=(mid*4+round_id-9+bracket+sets*3+lost_sets)%9
	if sidefight:rule=8
	stage.change=phase_change()
	duel=Duel.new(self,enemy_label(),chief,archetype(),rule)
	if mid==28 and not chief and not versus:duel.timer=95.
	if practice:
		duel.p.mp=100.
		duel.p.x=-.64
		duel.e.x=.64
		duel.timer=0.
	if round_id==3 and mid==9:say(45,17)
	if round_id in [1,4,7] and mid==37:duel.note("TRAINING   •   PARRY",Color.GOLD,2.)
	if mode!="arcade" and round_id==0 and mid==0:duel.note("CLOSE THE GAP   •   J   J   K",Color("ffda9e"),4.)
	checkpoint("fight")
	fight_camera(true)

func phase_change():
	if round_id<9:return 0.
	return (round_id-9)*(.91 if mid in [29,44,26,43] else .32)

func long_match():
	if versus:return best_of==3
	return data.epic and mode!="arcade" and not sidefight

func finish_bout(won):
	if versus:
		if won:sets+=1
		else:lost_sets+=1
		winner=0 if won else 1
		if maxi(sets,lost_sets)>best_of/2:set_scene("local_win")
		else:set_scene("round")
		sound("gong")
		return
	if long_match():
		if won:sets+=1
		else:lost_sets+=1
		if sets<2 and lost_sets<2:
			health=1.
			stamina=maxf(35.,duel.p.mp)
			checkpoint("fight")
			set_scene("round")
			sound("gong")
			return
		sets=0
		lost_sets=0
	if not won:
		stats.losses+=1
		if mode=="story" and not sidefight:
			data.checkpoint.stats=stats.duplicate(true)
			save_game()
		set_scene("defeat")
		return
	if mode=="arcade":
		set_scene("arcade_win")
		return
	if sidefight:
		stats.side=true
		data.coins+=3
		if mid==36 and not 13 in data.extras:
			data.extras.append(13)
			say(45,18)
		sidefight=false
		health=1.
		stamina=100.
		begin_field()
		return
	stats.wins+=1
	var id=str(hero.id)
	data.xp[id]=data.xp.get(id,0)+1
	health=minf(1.,duel.p.hp/duel.p.cap+(.0 if mid==28 and round_id%3!=2 else (.58 if round_id>=9 else .36)))
	stamina=minf(100.,duel.p.mp+14)
	round_id+=1
	if round_id==12:
		if mid==44:
			checkpoint("outro")
			film("final",seq(12,17,45))
		else:outro()
	elif round_id%3==0:begin_field()
	elif round_id>=10:
		checkpoint("fight")
		if mid in [20,25,26,29,35,41,42,43,44]:
			phase_film()
		else:setup_fight()
	else:setup_fight()

func phase_film():
	set_scene("transition")
	sound("gong")
	beam(duel_placeholder(hero),duel_placeholder(foe),hero.id,true)
	impact(foe.position+Vector3.UP,foe.lum,1.65)

func duel_placeholder(actor):
	return {"model":actor}

func begin_field():
	set_scene("field")
	fighters(hero_id())
	foe.visible=false
	field=Field.new(self)
	checkpoint("field")
	if round_id==3:say(mid,2)
	field_camera(true)

func after_field():
	if round_id==9:boss_intro()
	elif chapter==9:draw_bracket()
	else:setup_fight()

func retry():
	if mid==28 and mode!="arcade" and not sidefight and round_id<9:
		round_id-=round_id%3
		health=1.
		stamina=45.
		stats.wins=round_id
	elif not sidefight:health=maxf(health,.78)
	setup_fight()

func reward():
	set_scene("result")
	var old=roster()
	var completed=challenge()
	grade=clampi(2+int(completed)+int(stats.side)+int(stats.losses==0)-mini(3,int(stats.losses/2)),0,4)
	prize=4+grade+int(completed)*2
	data.coins+=prize
	data.best[str(mid)]=maxi(data.best.get(str(mid),0),grade)
	earned="Ivory armor   /   "+NAMES[hero_id()]
	if mastery(hero_id())>=3:earned="Midnight armor   /   "+NAMES[hero_id()]
	if mid==37 and not 14 in data.extras:data.extras.append(14)
	if mid>=data.far:data.far=mid+1
	for a in roster():
		if not a in old:earned="New fighter   /   "+NAMES[a]
	if mid==37:earned="Aevum   /   Second hand unlocked"
	if mode=="story":data.checkpoint={}
	else:data.replay={}
	save_game()
	sound("bell")

func toast_msg(t):
	toast=t
	toast_t=2.4

func assist():
	var a=make_actor(team[(team.find(hero.id)+1)%team.size()])
	a.position=hero.position+Vector3(-.7,0,-.65)
	fx.append({"node":a,"age":0.,"life":.68,"type":"ally"})
	beam({"model":a},duel.e,a.id,false)
	sound("burst")

func impact(p,col,s):
	shake=maxf(shake,s*.15)
	if DisplayServer.get_name()=="headless":return
	var a=Form.new()
	for j in 32:
		var d=Vector3(randf_range(-1,1),randf_range(-1,1),randf_range(-.6,.6)).normalized()
		var length=randf_range(.014,.119)
		var reach=randf_range(.12,.72)
		a.shaft(d*(reach-length),d*reach,randf_range(.002,.008),.001,Form.tint(col.lerp(Color.WHITE,randf()*.61),1.),4)
	for j in 12:
		var d=Vector3(randf_range(-1,1),randf_range(-.68,.71),.2)
		a.shaft(d*.27,d*.31,.008,.002,Form.tint(col,.67),4)
	var b=a.finish(effects,stage.mat,false)
	b.position=p
	var light=OmniLight3D.new()
	light.light_color=col
	light.light_energy=1.8
	light.omni_range=2.7
	b.add_child(light)
	fx.append({"node":b,"type":"hit","life":.265,"age":0.,"scale":s})

func beam(a,b,id,ultimate):
	if DisplayServer.get_name()=="headless":return
	if id==4 or id>=15:return
	if id==2:
		power_fx.lightning(self,a.model,b.model,ultimate)
		return
	if id==3:
		return
	var geom=Form.new()
	var p=a.model.position+Vector3.UP*1.42
	var q=b.model.position+Vector3.UP*1.29
	var color=Form.tint(a.model.lum,1.)
	var d=(q-p).normalized()
	for j in (7 if ultimate else 3):
		var prev=p
		for k in range(1,13):
			var r=randf_range(.05,.29) if id in [7,14] or ultimate else .132
			var v=p.lerp(q,k/12.)+Vector3(0,sin(k+j*2.)*r,cos(k+j*2.)*r)
			geom.shaft(prev,v,.019,.027,color,5)
			prev=v
	var node=geom.finish(effects,stage.mat,false)
	fx.append({"node":node,"type":"beam","age":0.,"life":.32 if ultimate else .2})

func animate_fx(dt):
	for j in range(fx.size()-1,-1,-1):
		var v=fx[j]
		v.age+=dt
		var t=v.age/v.life
		if t>=1.:
			v.node.queue_free()
			fx.remove_at(j)
		elif v.type=="hit":
			v.node.scale=Vector3.ONE*(.14+sqrt(t)*v.scale)
			v.node.position.y-=dt*t*1.72
			v.node.transparency=smoothstep(.53,1.,t)
			v.node.get_child(0).light_energy=1.74*(1.-t)*(1.-t)
			v.node.rotation.z=t*.23
		elif v.type in ["portal","lift","blade"]:Nyrix.tick(v,t,dt)
		elif v.type=="quartet":Quartet.tick(self,v,t,dt)
		elif v.type=="ally":v.node.pose(dt,"skill",t)
		elif v.type!="beam":power_fx.tick(self,v,t,dt)

func camera(pos,focus,fov,snap=false):
	var power=shake*.21 if data.motion else 0.
	var jitter=Vector3(randf_range(-power,power),randf_range(-power,power),0.) if power>0 else Vector3.ZERO
	cam.position=pos+jitter if snap else cam.position.lerp(pos+jitter,minf(1.,get_process_delta_time()*9.))
	cam.fov=fov
	cam.look_at(focus+jitter*.68)

func fight_camera(snap=false):
	var gap=foe.position.x-hero.position.x
	var x=(hero.position.x+foe.position.x)*.5
	var lift=maxf(hero.position.y,foe.position.y)
	var z=maxf(5.32 if not duel.boss else 6.05,(gap+2.2)*.99)+lift*1.55
	if duel.end:z-=.62
	camera(Vector3(x,1.29+lift*.44,z),Vector3(x,1.085+lift*.42,0),35.,snap)

func field_camera(snap=false):
	var p=hero.position
	camera(Vector3(p.x*.85,6.34,p.z*.59+8.42),Vector3(p.x*.89,.54,p.z*.78-.52),48.,snap)

func film_tick(dt):
	line_t+=dt
	var t=clampf(line_t/line_len,0.,1.)
	var e=purpose=="outro"
	var first=shot==0 and purpose=="intro"
	var last=purpose=="final"
	var speech_foe=speaking in [16,17] and not e
	var focus=foe if speech_foe else hero
	var face=-1 if speech_foe else 1
	if first:
		var v=smoothstep(0.,1.,t)
		camera(Vector3(-3.+v*3.,3.95-v*2.65,7.-v*1.47),Vector3(0,1.38,-1.2),42.,true)
	elif last:
		camera(Vector3(1.23*sin(shot*2+t),1.13+t*.8,3.9+t),Vector3(0,1.27,0),38.,true)
	elif shot%3==2 or purpose=="ending":
		camera(Vector3(2.2-t*2.,1.83,4.8-t),Vector3(0,1.24,0),36.,true)
	else:
		var x=focus.position.x
		camera(Vector3(x+face*(1.32-.36*t),1.46+t*.24,2.5-.36*t),Vector3(x+face*.32,1.55,0),32.,true)
	hero.aim=-.35
	foe.aim=.26
	hero.pose(dt,"super" if last else ("win" if e else "idle"),t)
	foe.pose(dt,"down" if e or (last and shot==4) else ("hurt" if last else "idle"),1. if e else t,0.,-1.)
	if mid in [2,5,26] and e:foe.scale=Vector3.ONE*maxf(.001,1.-clock*.92)
	for j in cast.size():
		var a=cast[j]
		a.position.z=minf(-1.32,a.position.z+dt*.25)
		a.pose(dt,"walk" if first else ("skill" if last else "idle"),t,1. if first else 0.,1 if j%2 else -1.)
	if last:
		stage.change=1.4+.5*t
		if line_t-dt<line_len*.43 and t>=.43:
			beam({"model":hero},{"model":foe},hero.id,true)
			impact(foe.position+Vector3.UP*1.23,hero.lum,1.46)
			sound("crash")
	if line_t>line_len:
		shot+=1
		cut()

func options():
	match menu:
		"local":return ["Start match","P1      "+Actor.NAMES[local_ids[0]],"P2      "+Actor.NAMES[local_ids[1]],"Arena      "+story[arena][2],"Inputs     "+devices.label(devices.pair[0])+"   /   "+devices.label(devices.pair[1]),"Best of three" if best_of==3 else "Single round","Back"]
		"pause":
			if versus:return ["Resume","P1 move list","P2 move list","Controls","Change fighters","Return to title"]
			if practice:return ["Resume","Move list","Reset","Swap fighters","Opponent     "+["Still","Guard","Spar"][spar_mode],"Controls","Return to title"]
			return ["Resume","Move list","Controls","Settings","Return to title"]
		"settings":return ["Difficulty     "+DIFF[data.difficulty],"Volume          "+str(data.volume)+" %","Camera shake     "+("On" if data.motion else "Off"),"Control hints      "+("On" if data.hints else "Off"),"Display       "+("Window" if DisplayServer.window_get_mode()==0 else "Full screen"),"Matches       "+("Best of three" if data.epic else "Single round"),"Back"]
		"controls","moves":return ["Back"]
		"missions":
			var list=[]
			for j in range(3):list.append(story[page*3+j][1])
			list.append("Back")
			return list
		"arcade":return ["Enter the ring", "Opponent     "+Actor.NAMES[opponent_id],"Back"]
		"picker":return ["Enter the ring","Back"]
		"forge":return ["Armor     "+GARBS[data.skins.get(str(roster()[idx]),0)],"Breastplate    +%d"%data.gear[0],"Gauntlets      +%d"%data.gear[1],"Focus coil      +%d"%data.gear[2],"Back"]
	match scene:
		"title":
			var o=["Continue" if data.checkpoint.size()>0 or data.far>0 else "Begin story","Mission select","Quick fight","2 Players","Training","Armory","Settings","Controls","Quit"]
			if data.replay.size()>0:o.insert(1,"Resume replay")
			if data.far>=45:o[0]="Replay finale"
			return o
		"council":return ["Power the hospital     +24 health","Power the guns     +5.5% damage"]
		"bracket":return ["Upper draw","Lower draw"]
		"choice":
			var a=["Give back the minute","Surrender the crown"]
			if data.relics.size()>=15:a.append("Speak the lost names")
			return a
		"result":
			if mode=="story" and mid<44:return ["Next mission" if mid%3!=2 else "Next chapter","Armory","Return to title"]
			return ["Mission select","Return to title"]
		"defeat":
			if sidefight:return ["Retry duel","Return to district","Return to title"]
			var o=["Retry","Settings","Return to title"]
			if mid==44 and round_id>=9 and mode!="arcade":o.insert(1,"Yield to the King")
			return o
		"local_win":return ["Play again","Change fighters","Return to title"]
		"arcade_win":return ["Rematch","Quick fight","Return to title"]
	return []

func open_menu(s):
	settings_from=menu
	menu=s
	sel=0
	if menu=="local":
		disconnected_pair=[]
		local_preview()
	if menu=="missions":page=mini(14,data.far/3)
	if menu in ["arcade","picker","forge"]:
		idx=0
		preview()

func preview():
	if not menu in ["picker","arcade","forge"]:return
	fighters(roster()[idx])
	hero.position.x=1.03
	foe.visible=false
	hero.aim=.61
	hero.pose(0,"show",0.,0.,-1.)
	camera(Vector3(0,1.42,4.11),Vector3(0,1.1,0),35,true)

func close_menu():
	sel=0
	if menu in ["controls","settings","moves"]:menu=settings_from
	elif menu=="pause":
		menu=""
		speech.stream_paused=false
	elif menu in ["forge","arcade","picker","missions","local"]:
		title()
	elif scene in ["fight","film","field","transition","round"]:
		menu="pause"
		speech.stream_paused=true
	elif scene=="credits":post()
	elif scene!="title":title()

func adjust(dir):
	if menu=="local":
		match sel:
			1,2:
				local_ids[sel-1]=posmod(local_ids[sel-1]+dir,Actor.NAMES.size())
				local_preview()
			3:
				arena=posmod(arena+dir,story.size())
				swap_stage(arena)
			4:devices.rotate(dir)
			5:best_of=4-best_of
		sound("select",-8)
		return
	if menu=="missions":page=posmod(page+dir,15)
	if menu=="arcade" and sel==1:
		opponent_id=posmod(opponent_id+dir,NAMES.size())
		return
	if menu in ["arcade","forge","picker"]:
		idx=posmod(idx+dir,roster().size())
		preview()
	if menu=="settings":
		match sel:
			0:data.difficulty=posmod(data.difficulty+dir,DIFF.size())
			1:
				data.volume=posmod(data.volume+dir*5,105)
				volume()
			2:data.motion=not data.motion
			3:data.hints=not data.hints
			4:fullscreen()
			5:
				data.epic=not data.epic
				sets=0
				lost_sets=0
		save_game()
	sound("select",-7)

func fullscreen():
	if DisplayServer.window_get_mode()==0:DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)

func buy():
	var id=roster()[idx]
	var key=str(id)
	if sel==0:
		var count=1+int(mastery(id)>=1)+int(mastery(id)>=3)
		if count<2:toast_msg("Win four bouts with this fighter")
		else:
			data.skins[key]=(data.skins.get(key,0)+1)%count
			preview()
	else:
		var cost=3+data.gear[sel-1]*2
		if data.gear[sel-1]>=7:toast_msg("Fully upgraded")
		elif data.coins<cost:toast_msg("Need %d brass"%cost)
		else:
			data.gear[sel-1]+=1
			data.coins-=cost
			sound("bell")
	save_game()

func choose():
	var opts=options()
	if sel>=opts.size():return
	var key=opts[sel]
	sound("select",-4)
	if key=="Back":close_menu();return
	if menu=="local":
		if sel==0:local_start()
		else:adjust(1)
		return
	if menu=="pause" and practice:
		if sel==4:
			spar_mode=(spar_mode+1)%3
			duel.e.guard=false
			return
		if key in ["Reset","Swap fighters"]:
			close_menu()
			pressed(KEY_R if key=="Reset" else KEY_TAB)
			return
	if menu=="missions":
		var id=page*3+sel
		if id>data.far:toast_msg("Finish the preceding mission to unlock");return
		if id==data.far and not data.checkpoint.is_empty():resume()
		else:launch(id,"replay" if id<data.far else "story")
		return
	if menu=="forge":buy();return
	if menu=="settings":adjust(1);return
	if menu=="arcade":
		if sel==1:opponent_id=(opponent_id+1)%NAMES.size()
		else:launch(7 if practice else randi_range(0,44),"arcade",roster()[idx])
		return
	if menu=="picker":launch(page,mode,roster()[idx]);return
	match key:
		"Quit":shutdown()
		"Resume":close_menu()
		"Begin story":launch(0)
		"Replay finale":launch(44,"replay")
		"Continue":resume()
		"Resume replay":resume("replay")
		"2 Players","Change fighters":
			versus=true
			practice=false
			set_scene("local_select")
			swap_stage(arena)
			open_menu("local")
		"Play again":local_start()
		"Move list","P1 move list","P2 move list":
			move_owner=1 if key=="P2 move list" else 0
			open_menu("moves")
		"Controls":open_menu("controls")
		"Settings":open_menu("settings")
		"Mission select":open_menu("missions")
		"Armory":open_menu("forge")
		"Quick fight":open_menu("arcade")
		"Training":
			practice=true
			spar_mode=0
			opponent_id=3
			open_menu("arcade")
		"Return to title":title()
		"Next mission","Next chapter":launch(mid+1)
		"Rematch","Retry","Retry duel":retry()
		"Return to district":
			sidefight=false
			begin_field()
		"Yield to the King":finish_story(1)
		_:
			if scene=="choice":finish_story(sel)
			elif scene=="bracket":
				bracket=sel
				setup_fight()
			elif scene=="council":
				data.vote=sel+1
				setup_fight()
				say(45,data.vote-1)

func pressed(key):
	if key==KEY_F11:fullscreen();return
	if key==KEY_ESCAPE:close_menu();return
	if practice and scene=="fight" and menu=="":
		if key==KEY_B:
			spar_mode=(spar_mode+1)%3
			duel.e.guard=false
			return
		if key in [KEY_R,KEY_TAB]:
			if key==KEY_TAB:
				var prev=pick
				pick=opponent_id
				opponent_id=prev
			launch(mid,"arcade",pick)
			return
	var items=options()
	if items.size()>0:
		if key in [KEY_W,KEY_UP,KEY_S,KEY_DOWN]:
			sel=posmod(sel+(1 if key in [KEY_S,KEY_DOWN] else -1),items.size())
			sound("select",-9)
		if key in [KEY_LEFT,KEY_A]:adjust(-1)
		if key in [KEY_RIGHT,KEY_D]:adjust(1)
		if key in [KEY_ENTER,KEY_SPACE,KEY_E,KEY_KP_ENTER]:choose()
		return
	if menu!="":return
	if scene=="film":
		if key==KEY_SPACE:film_end()
		elif key in [KEY_ENTER,KEY_E]:
			shot+=1
			cut()
	elif scene=="credits" and key in [KEY_ENTER,KEY_SPACE]:post()
	elif scene=="field" and key in [KEY_E,KEY_ENTER]:field.use()
	elif scene=="fight":
		if key in devices.MOVES:duel.queue(devices.MOVES[key],false,devices.read(devices.active,true))

func _input(event):
	if not ui:return
	devices.process(self,event)
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		ui.click(event.position,true)
	if event is InputEventMouseMotion and event.relative.length()>2.:
		ui.click(event.position,false)

func local_preview():
	fighters(local_ids[0],local_ids[1])
	hero.position=Vector3(.24,0,.02)
	foe.position=Vector3(1.36,0,-.22)
	hero.aim=-.69
	foe.aim=.72
	camera(Vector3(0,1.46,3.78),Vector3(0,1.22,0),34.,true)

func local_start():
	opponent_id=local_ids[1]
	launch(arena,"arcade",local_ids[0])

func pad_change(id,connected):
	update_devices(id,connected,Input.get_connected_joypads())

func update_devices(id,connected,ids):
	var lost=not connected and (id in devices.pair if versus else devices.active==id)
	if versus and menu!="local":
		if lost and disconnected_pair.is_empty():disconnected_pair=devices.pair.duplicate()
		devices.pinned=true
	devices.refresh(ids)
	devices.clear()
	if lost and scene in ["fight","field","round"] and menu=="":
		close_menu()
		toast_msg("Controller disconnected")
	var in_pause=menu=="pause" or (menu in ["moves","controls"] and settings_from=="pause")
	if connected and in_pause and versus and disconnected_pair:
		if id not in disconnected_pair:
			for i in 2:
				if disconnected_pair[i]>=0 and disconnected_pair[i] not in ids:
					disconnected_pair[i]=id
					break
		if disconnected_pair in devices.choices:
			devices.pair=disconnected_pair
			devices.pinned=true
			disconnected_pair=[]
			toast_msg("Controller reconnected")

func rumble(right,guarded,heavy):
	var pad_id=devices.pair[int(right)] if versus else devices.active
	if pad_id>=0 and (joy or versus) and Input.is_joy_known(pad_id):
		Input.start_joy_vibration(pad_id,.21 if guarded else .44,.07 if guarded else (.78 if heavy else .36),.14 if heavy else .068)

func controls():
	if test and harness and harness.recording and scene=="fight":return harness.drive()
	if test and "--trailer" in OS.get_cmdline_user_args() and scene=="field":
		var v=field.objects[0].position-hero.position
		return {"x":v.x,"guard":false,"z":v.z,"down":false}
	if test and "--trailer" in OS.get_cmdline_user_args() and scene=="fight":
		return {"x":1. if duel.e.x-duel.p.x>1.17 else 0.,"guard":false,"z":0.,"down":false}
	return devices.read(devices.pair[0]) if versus else devices.read(devices.active,true)

func _process(delta):
	if auto:return
	var dt=minf(delta,.05)
	age+=dt
	toast_t-=dt
	veil=maxf(0.,veil-dt)
	ui.queue_redraw()
	music.volume_db=lerpf(music.volume_db,-23. if speech.playing else (-16. if scene=="fight" else -19.),minf(1.,5.*dt))
	if menu=="local":
		hero.pose(dt,"versus",0.,0.,1.)
		foe.pose(dt,"versus",0.,0.,-1.)
		stage.tick(dt)
		return
	if menu in ["arcade","forge","picker"]:
		hero.pose(dt,"show",0.,0.,-1.)
		stage.tick(dt)
		return
	if menu!="":return
	clock+=dt
	if slow>0.:
		slow-=dt
		dt*=.39
	shake=maxf(0.,shake-dt*.81)
	stage.tick(dt)
	animate_fx(dt)
	match scene:
		"title":home_camera()
		"fight":
			duel.run(dt,controls(),devices.read(devices.pair[1]) if versus else null)
			if scene=="fight":fight_camera()
		"film":film_tick(dt)
		"field":
			field.run(dt,controls())
			if scene=="field":field_camera()
		"round":
			if clock>1.35:setup_fight()
		"transition":
			stage.change=lerpf(stage.change,phase_change(),.05)
			camera(Vector3(1.6-clock,1.18+clock*.5,4.3+clock),Vector3(0,1.22,0),36.,true)
			foe.pose(dt,"win",clock*.4,0.,-1.)
			if clock>2.45:setup_fight()
		"credits":
			credits_time+=dt
			if credits_time>16:post()
		_:
			if scene=="local_win":
				var actor=hero if winner==0 else foe
				var loser=foe if winner==0 else hero
				loser.visible=false
				actor.position=Vector3(1.13,0,0)
				actor.aim=.84
				actor.pose(dt,"win",0.,0.,-1.)
				camera(Vector3(0,1.42,4.24),Vector3(0,1.14,0),34.,true)
			if scene in ["result","arcade_win"]:
				hero.aim=-.51
				hero.pose(dt,"win")
				camera(Vector3(hero.position.x-1.24,1.32,4.52),Vector3(hero.position.x-1.24,1.17,0),31.,true)
				foe.visible=false

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST:shutdown()
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and not test and devices:
		devices.clear()
		if scene in ["fight","field","round"] and menu=="":close_menu()

func _exit_tree():
	Form.grain=null
	if music:music.stop()
	if speech:speech.stop()

func shutdown(exit_code=0):
	auto=true
	for node in get_children():
		if node is AudioStreamPlayer:
			node.stream_paused=false
			node.stop()
			node.stream=null
	await get_tree().create_timer(.28).timeout
	get_tree().quit(exit_code)
