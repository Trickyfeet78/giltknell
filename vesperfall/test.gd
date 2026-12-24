extends Node
var g
var fails=0
var t=0.
var count=0
var mistakes=0
var chapter_time=0.
var combos=0
func _ready():
	call_deferred("go")

func check(ok,label):
	if not ok:
		fails+=1
		print("FAIL ",label)
func go():
	if "--techniques" in OS.get_cmdline_user_args():
		await techniques()
	elif "--couch" in OS.get_cmdline_user_args():
		await couch()
	elif "--playthrough" in OS.get_cmdline_user_args():
		await playthrough()
	elif "--trailer" in OS.get_cmdline_user_args():
		await trailer()
	elif "--promo" in OS.get_cmdline_user_args():
		await promo()
	elif "--arts" in OS.get_cmdline_user_args():
		g.auto=true
		await moves()
		print("MOVES RESULT ",fails)
	elif g.demo:
		await gallery()
	elif "--smoke" in OS.get_cmdline_user_args():
		await smoke()
	else:
		await verify()
	g.shutdown(fails)

func actions(x=0.,z=0.,def=false):
	return {"x":x,"z":z,"guard":def,"down":false}

func play():
	var d=g.duel
	var c=actions()
	var dt=1./30.
	var next=0.
	var last_spell=""
	for i in 5800:
		if g.scene!="fight" or g.duel!=d:break
		var p=d.p
		var e=d.e
		var dist=e.x-p.x
		c.x=1. if dist>1.14 else 0.
		c.guard=false
		var left=e.start-e.t
		if d.warning!="" and left<.23 and left>0:
			c.guard=d.warning!="DODGE"
			if not c.guard:d.queue("dodge")
		elif d.warning!="" and e.move!="smash":
			next=0.
		elif e.move in d.MOVES and left>0 and left<.16 and p.ready():
			c.guard=true
		elif i*dt>=next and dist<1.49:
			if p.mp>=100:d.queue("super")
			elif p.mp>42 and p.cooldown<0 and i%3==0:d.queue("skill")
			elif e.guard or (i%4==0 and not d.bound>0):d.queue("kick")
			else:d.queue("jab")
			next=i*dt+.335
		elif dist>1.8 and p.mp>34 and p.ready() and d.warning=="":
			d.queue("skill")
		d.run(dt,c)
		t+=dt
		chapter_time+=dt
		if d.hold>0.:chapter_time+=.017
	if d==g.duel:
		print("STALLED ",g.mid," ",g.round_id," hp ",d.p.hp," ",d.e.hp)
		fails+=1
		return false
	if g.scene=="defeat":mistakes+=1
	else:count+=1
	return true

func verify():
	g.auto=true
	check(g.story.size()==45 and g.chapters.size()==15,"coverage")
	check(g.options()[0]=="Begin story","title")
	await moves()
	g.title()
	g.pressed(KEY_ENTER)
	g.pressed(KEY_SPACE)
	check(g.scene=="fight","entry")
	g.resume()
	check(g.duel.p.hp>0,"restore")
	g.data.difficulty=2
	for id in 45:
		if id%3==0:chapter_time=0.
		var before=t
		if id>0:
			if g.menu=="picker":g.choose()
			check(g.mid==id,"flow to %s"%id)
		var tries=0
		var guard=0
		while g.scene!="result" and guard<165:
			guard+=1
			match g.scene:
				"film":
					for pair in g.lines:
						var stream=load("res://voices/%02d_%02d.ogg"%pair)
						chapter_time+=stream.get_length()
					g.film_tick(.01)
					g.pressed(KEY_SPACE)
				"bracket","council","choice":
					g.sel=1 if g.scene!="choice" else 2
					g.choose()
				"fight":
					if not play():return
				"defeat":
					tries+=1
					if tries>9:
						fails+=1
						print("RETRY LOOP ",id," ",g.round_id)
						return
					g.choose()
				"transition","round":g.setup_fight()
				"field":
					var a=g.field
					var path=a.order.duplicate()
					if 3 in a.points:path.push_front(3)
					for j in path:
						var obj=a.objects[a.points.find(j)]
						for k in 300:
							var diff=obj.position-g.hero.position
							if diff.length()<.86:break
							a.run(.033,actions(diff.x,diff.z))
							chapter_time+=.033
						a.run(.016,actions())
						g.pressed(KEY_E)
					check(a.done,"task "+str(id)+" "+str(g.round_id))
					a.run(1.51,actions())
				"credits":g.pressed(KEY_ENTER)
				_:
					check(false,"unknown "+g.scene)
					return
			await get_tree().process_frame
		check(g.scene=="result" and g.data.far==id+1,"progress %s"%id)
		print("Mission ",id+1," | ",count," wins | ",int(t-before),"s combat | ",tries," retries | chapter ",int(chapter_time),"s")
		if id<44:g.choose()
	check(g.data.relics.size()==45,"relics")
	check(g.data.endings.has("2"),"secret")
	for n in [0,1]:
		g.choose_end()
		g.sel=n
		g.choose()
		g.pressed(KEY_SPACE)
		g.post()
		g.pressed(KEY_SPACE)
		check(g.data.endings.has(str(n)),"end %d"%n)
	g.title()
	g.open_menu("forge")
	g.sel=1
	g.choose()
	g.launch(5,"replay")
	g.pressed(KEY_SPACE)
	g.data.far=0
	g.load_game()
	check(g.data.far==45 and g.data.gear[0]>0,"disk state")
	g.resume("replay")
	check(g.mid==5 and g.round_id==0,"replay checkpoint")
	print("RESULT ",fails," failed | ",count," fights | ",mistakes," losses | ",int(t)," seconds")

func smoke():
	print("Physical controllers detected ",Input.get_connected_joypads())
	for i in 20:await get_tree().process_frame
	g.pressed(KEY_ENTER)
	g.pressed(KEY_SPACE)
	g.pressed(KEY_L)
	for i in 60:await get_tree().process_frame
	check(g.duel.e.hp<g.duel.e.cap,"packaged attack")
	g.pressed(KEY_ESCAPE)
	check(g.menu=="pause","pause")
	g.resume()
	g.round_id=3
	g.begin_field()
	for i in 20:await get_tree().process_frame
	check(g.field.points.size()>=3,"explore")
	g.title()
	g.sel=g.options().find("Training")
	g.pressed(KEY_ENTER)
	g.pressed(KEY_ENTER)
	for n in [4,3,2,15,16,17,18]:
		if n==3:g.pressed(KEY_TAB)
		if n==2 or n>=15:g.launch(32,"arcade",n)
		check(g.duel.style==n,"packaged fighter "+str(n))
		g.pressed(KEY_L)
		for i in 24:await get_tree().process_frame
		check(g.duel.e.hp<g.duel.e.cap,"packaged power "+str(n))
		if n==4:
			check(g.duel.e.yspeed>0. and g.duel.e.model.position.y>0.,"packaged gravity lift")
			for frame in 30:
				if g.duel.p.ready():break
				await get_tree().process_frame
			var lifted_hp=g.duel.e.hp
			g.pressed(KEY_J)
			for i in 40:await get_tree().process_frame
			check(g.duel.e.hp<lifted_hp,"packaged juggle")
	g.title()
	g.devices.refresh([3,8])
	g.sel=g.options().find("2 Players")
	pad_tap(8,JOY_BUTTON_A)
	for i in 9:await get_tree().process_frame
	pad_tap(8,JOY_BUTTON_A)
	g.duel.countdown=0.
	pad_tap(8,JOY_BUTTON_B)
	for i in 26:await get_tree().process_frame
	check(g.versus and g.duel.p.hp<300. and g.duel.e.hp==300.,"rendered P2 attack")
	g.title()
	g.devices.refresh([])
	g.sel=g.options().find("Training")
	tap_key(KEY_ENTER)
	tap_key(KEY_ENTER)
	tap_key(KEY_J)
	await wait_frames(16)
	tap_key(KEY_K)
	await wait_frames(16)
	tap_key(KEY_J,true)
	await wait_frames(14)
	check(g.duel.arts.alternate_hits==1,"packaged extra combo")
	tap_key(KEY_ESCAPE)
	tap_key(KEY_DOWN)
	tap_key(KEY_ENTER)
	await wait_frames(8)
	check(g.menu=="moves","packaged move guide")
	g.resume()
	for id in range(15,19):
		g.launch(32,"arcade",id)
		tap_key(KEY_ESCAPE)
		tap_key(KEY_DOWN)
		tap_key(KEY_ENTER)
		await wait_frames(3)
		check(g.menu=="moves" and g.hero.id==id,"new move guide "+str(id))
		g.resume()
	print("SMOKE ",fails)

func snap(label,n=18):
	for i in n:await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img=get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(("res://../" if label.begins_with("Giltknell-Store/") else "res://../build/")+label+".png"))

func gallery():
	await snap("title-v",36)
	g.sel=g.options().find("2 Players")
	g.pressed(KEY_ENTER)
	await snap("local-v",23)
	g.pressed(KEY_ENTER)
	await snap("ready-v",85)
	await snap("versus-v",65)
	g.pressed(KEY_ESCAPE)
	g.sel=2
	g.pressed(KEY_ENTER)
	await snap("p2moves-v",12)
	g.title()
	g.sel=g.options().find("Training")
	g.pressed(KEY_ENTER)
	g.pressed(KEY_ENTER)
	await snap("training-v",32)
	g.title()
	g.opponent_id=3
	g.launch(7,"arcade",4)
	g.duel.e.delay=8.
	g.pressed(KEY_L)
	await snap("gravity-v",38)
	g.pressed(KEY_ESCAPE)
	g.pressed(KEY_DOWN)
	g.pressed(KEY_ENTER)
	await snap("moves-v",15)
	g.title()
	g.launch(2,"arcade",2)
	g.duel.e.delay=8.
	await snap("storm-v",40)
	g.duel.p.x=-.71
	g.duel.e.x=.71
	g.pressed(KEY_J)
	await snap("jab-v",9)
	g.title()
	g.pressed(KEY_ENTER)
	await snap("intro-v",98)
	g.pressed(KEY_SPACE)
	await snap("fight-v",28)
	g.duel.p.x=-.67
	g.duel.e.x=.67
	g.duel.e.delay=4
	g.pressed(KEY_K)
	await snap("kick-v",18)
	g.round_id=3
	g.begin_field()
	await snap("field-v",41)
	g.title()
	g.open_menu("missions")
	await snap("map-v")
	g.title()
	g.open_menu("forge")
	await snap("forge-v")
	g.title()
	g.open_menu("controls")
	await snap("guide-v")
	g.launch(44)
	g.round_id=11
	g.setup_fight()
	g.duel.next_spell=.43
	await snap("boss-v",57)
	g.choose_end()
	g.data.relics.clear()
	await snap("end-v",28)
	g.reward()
	await snap("rank-v",35)
	print("GALLERY DONE")
func rival_checks():
	g.devices.refresh([])
	g.versus=true
	for seat in 2:
		g.local_ids=[3,4] if seat==0 else [4,3]
		g.local_start()
		var d=g.duel
		d.countdown=0.
		var caster=d.p if seat==0 else d.e
		var target=d.e if seat==0 else d.p
		var kit=d.arts if seat==0 else d.other_arts
		d.queue("skill",seat==1)
		versus_step(26)
		check(target.stasis>0. and target.hp<300.,"time stop connects")
		var still=target.x
		d.queue("jab",seat==0)
		versus_step(22)
		check(target.x==still and target.stasis>0. and target.move=="hurt","stasis prevents attacks")
		versus_step(65)
		check(target.stasis<=0. and target.ready(),"time restarts")
		d.queue("art",seat==1)
		versus_step(49)
		check(absf(caster.x-target.x)<1.44 and target.scorch<=0,"sand pull on either side")
		var before=caster.x
		caster.hp-=60.
		caster.x-=caster.facing*1.5
		caster.hurt(.4)
		d.queue("ward",seat==1)
		versus_step(1)
		check(caster.hp==285. and absf(caster.x-before)<.075 and kit.cast_b>10.,"rewind health and position")
		caster.hp=210.
		d.queue("ward",seat==1)
		versus_step(25)
		check(caster.hp==210.,"no second rewind during cooldown")
		caster.mp=100.
		var hp=target.hp
		d.queue("super",seat==1)
		versus_step(35)
		check(caster.mp==0. and target.hp<hp,"sand double spends focus and lands")
	g.local_ids=[3,4]
	g.title()
	print("Tavren time stop, snare, rewind, cooldown and finisher passed through both input slots")

func nyrix_checks():
	g.devices.refresh([])
	g.versus=true
	for second in [false,true]:
		g.local_ids=[3,4] if second else [4,3]
		g.local_start()
		var d=g.duel
		d.countdown=0.
		var kit=d.other_arts if second else d.arts
		var a=kit.p
		var b=kit.e
		d.queue("ward",second)
		versus_step(1)
		d.queue("jab",second)
		versus_step(21)
		check(kit.blades==3 and b.hp==300.,"miss saves all blades")
		d.queue("skill",second)
		versus_step(39)
		check(kit.blades==3 and b.hp==266. and b.model.position.y>.65,"ranged lift preserves blades")
		versus_step(35)
		var gap=absf(a.x-b.x)
		d.queue("art",second)
		versus_step(1)
		check(gap>2. and absf(a.x-b.x)<1.2 and a.yspeed>0.,"rift arrives at target")
		versus_step(52)
		check(kit.blades==3 and b.hp==223.,"rift kick hits without spending a blade")
		d.p.x=-.54
		d.e.x=.54
		a.mp=0.
		b.mp=30.
		for key in ["kick","kick","jab"]:
			d.queue(key,second)
			versus_step(18)
		check(kit.route_hits==1 and kit.blades==0 and b.hp==126.,"three blades and Soul drain damage")
		check(a.mp==58. and b.mp==42.,"Soul drain transfers 15 focus")
		versus_step(72)
		a.mp=100.
		d.queue("super",second)
		versus_step(35)
		check(a.mp==0. and b.slam and b.yspeed>0.,"Voidfall starts the launch")
		var dropped=false
		for i in 58:
			versus_step(1)
			if b.yspeed< -9.:dropped=true
		check(dropped and not b.slam and b.hp==50.,"Voidfall drives target into floor")
		g.local_start()
		d=g.duel
		d.countdown=0.
		kit=d.other_arts if second else d.arts
		d.p.x=-.52
		d.e.x=.52
		d.queue("ward",second)
		versus_step(1)
		var guard=actions(0.,0.,true)
		kit.e.guard_time=.4
		d.queue("jab",second)
		for i in 20:d.run(1./60.,guard if second else actions(),actions() if second else guard)
		check(kit.blades==3 and kit.e.hp>298.,"guard saves blades")
		versus_step(430)
		d.queue("ward",second)
		versus_step(1)
		check(kit.blades==0 and kit.cast_b>0.,"blades expire before cooldown")
	g.local_ids=[3,4]
	g.title()
	print("Checked Nyrix portals, gravity, blades, drain, slam and cooldowns on both sides")

func quartet_checks():
	g.devices.refresh([])
	g.versus=true
	for seat in [false,true]:
		for id in range(15,19):
			g.local_ids=[1,id] if seat else [id,1]
			g.local_start()
			var d=g.duel
			d.countdown=0.
			var kit=d.other_arts if seat else d.arts
			var a=kit.p
			var b=kit.e
			var from=a.x
			d.queue("skill",seat)
			versus_step(47)
			check((b.hp==266. if id!=16 else b.hp>262. and b.hp<266.) and a.mp==5.,"signature damage and focus "+str(id))
			match id:
				15:
					check(b.silence>0.,"sealed")
					d.queue("skill",not seat)
					versus_step(3)
					check(b.mp==44. and b.ready(),"seal blocks skill without paying")
					d.queue("jab",not seat)
					versus_step(2)
					check(b.move=="jab","normal attack still possible")
				16:check(b.scorch>2. and b.model.position.y>.42 and a.pool_left==0.,"geyser launches and ignites")
				17:check((a.x-from)*a.facing<-.38,"bow recoil")
				18:check(b.paint==2 and b.dry>6.,"tagged twice")
			versus_step(15)
			if id==17:
				d.queue("ward",seat)
				versus_step(20)
				check(a.flight>2. and a.model.position.y>.87,"flight")
			d.queue("art",seat)
			versus_step(32)
			match id:
				15:check(b.silence<=0. and a.mp==23. and b.hp==215.,"knives cash out the seal")
				16:
					check(a.pool_left>3. and b.hp<=215. and absf(a.pool_x-b.x)<.39,"lava opens at the impact point")
					var start_hp=b.hp
					var owner_hp=a.hp
					versus_step(22)
					check(b.hp<start_hp-3. and a.hp==owner_hp,"pool burns only the opponent")
					b.scorch=0.
					b.model.position.y=1.1
					b.yspeed=1.
					start_hp=b.hp
					versus_step(8)
					check(b.hp==start_hp,"jump above lava")
					b.x=a.x+a.facing*1.
					b.yspeed=0.
					b.model.position.y=0.
					versus_step(9)
					check(absf(b.x-a.pool_x)>d.LAVA_RADIUS and b.hp==start_hp,"walk off lava")
					b.x=a.pool_x
					b.inv=.4
					versus_step(8)
					check(b.hp==start_hp,"dodge lava")
					versus_step(232)
					check(a.pool_left==0. and b.scorch<=0.,"lava cools")
					start_hp=b.hp
					versus_step(10)
					check(b.hp==start_hp,"cooled pool cannot burn")
				17:check(a.flight<=0. and b.hp==203. and absf(a.x-b.x)<1.79,"aerial dive")
				18:check(b.paint==0 and b.hp==195.,"paint detonation")
			g.local_start()
			d=g.duel
			d.countdown=0.
			kit=d.other_arts if seat else d.arts
			a=kit.p
			b=kit.e
			d.p.x=-.56
			d.e.x=.56
			d.queue("ward",seat)
			versus_step(15)
			match id:
				15:check(a.inv>0. and absf(a.x-b.x)>2.,"decoy retreats safely")
				16:
					d.queue("jab",seat)
					versus_step(10)
					check(b.hp<=284. and b.hp>283. and b.scorch>1.8,"molten punch burns for bonus damage")
				17:
					d.queue("sweep",not seat)
					versus_step(25)
					check(a.hp==300.,"flight clears sweep")
					d.queue("skill",seat)
					versus_step(26)
					check(a.flight<=0. and b.hp==254.,"aerial bow bonus")
				18:
					for key in ["jab","jab","jab"]:
						d.queue(key,seat)
						versus_step(19)
					check(b.paint==3,"wet paint marks each hit")
			versus_step(490)
			check(a.flight<=0. and a.inv<=0. and b.paint==0 and kit.effect<=0.,"ward expiry "+str(id))
			g.local_start()
			d=g.duel
			d.countdown=0.
			kit=d.other_arts if seat else d.arts
			kit.p.mp=100.
			b=kit.e
			if id==18:
				b.paint=3
				b.dry=5.
			if id==16:b.scorch=2.
			if id==17:
				d.queue("ward",seat)
				versus_step(16)
			d.queue("super",seat)
			versus_step(41)
			check(kit.p.mp==0. and b.hp<=224.,"finisher "+str(id))
			match id:
				15:check(b.silence>3.,"hall of mirrors")
				16:check(b.scorch>2.6 and b.hp<212. and b.hp>207. and b.yspeed>3.,"caldera detonates a burning target")
				17:check(b.hp==212.,"meteor shower")
				18:check(b.paint==0 and b.hp==194.,"masterpiece")
			g.local_start()
			d=g.duel
			d.countdown=0.
			kit=d.other_arts if seat else d.arts
			b=kit.e
			kit.p.mp=100.
			b.inv=1.
			d.queue("skill",seat)
			versus_step(31)
			check(b.hp==300. and b.scorch<=0. and kit.p.pool_left<=0. and b.silence<=0. and b.paint==0,"evaded power "+str(id))
			versus_step(40)
			d.queue("skill",seat)
			versus_step(11)
			var guarding=actions(0.,0.,true)
			for frame in 15:d.run(1./60.,guarding if seat else actions(),actions() if seat else guarding)
			check(b.hp==300. and b.scorch<=0. and kit.p.pool_left<=0. and b.silence<=0. and b.paint==0,"parried power "+str(id))
	g.local_ids=[3,4]
	g.title()
	print("Illusions, lava, flight and explosive paint tested through both input slots")

func moves():
	quartet_checks()
	rival_checks()
	nyrix_checks()
	impact_checks()
	strike_checks()
	combat_regressions()
	for n in g.Actor.NAMES.size():
		g.launch(0,"arcade",n)
		var d=g.duel
		var c=actions()
		d.e.cap=900
		d.e.hp=900
		d.e.delay=99.
		d.p.x=-.57
		d.e.x=.57
		for k in d.arts.BOOK[n][0]:
			g.pressed(KEY_J if k=="J" else KEY_K)
			for i in 44:d.run(1./60.,c)
		check(d.arts.route_hits==1,"route "+str(n))
		for step in 81:d.run(1./60.,c)
		d.p.x=-.58
		d.e.x=.58
		var hp=d.e.hp
		g.pressed(KEY_I)
		for j in 53:d.run(1./60.,c)
		check(d.arts.cast_a>0. and d.e.hp<hp,"active "+str(n))
		g.pressed(KEY_O)
		for j in 36:d.run(1./60.,c)
		check(d.arts.cast_b>0.,"ward "+str(n))
		await get_tree().process_frame
	print("Tested all 19 attack strings and 38 ability inputs")
	g.title()
	var before=g.data.checkpoint.duplicate(true)
	g.sel=g.options().find("Training")
	g.pressed(KEY_ENTER)
	check(g.practice and g.roster().size()==19,"training roster")
	g.pressed(KEY_ENTER)
	check(g.duel.p.mp==100. and g.duel.style==4,"training entry")
	g.pressed(KEY_L)
	for j in 45:g.duel.run(1./60.,actions())
	check(g.duel.e.move=="hurt" and g.duel.e.model.position.y>.36,"juggle window")
	g.pressed(KEY_J)
	for j in 21:g.duel.run(1./60.,actions())
	check(g.duel.e.hp<g.duel.e.cap-40,"juggle follow-up")
	g.pressed(KEY_R)
	check(g.duel.e.hp==g.duel.e.cap and g.duel.p.mp==100.,"training reset")
	g.pressed(KEY_B)
	g.duel.run(1./60.,actions())
	check(g.duel.e.guard,"guard behavior")
	g.pressed(KEY_B)
	check(g.spar_mode==2,"spar behavior")
	g.pressed(KEY_TAB)
	check(g.duel.style==3 and g.opponent_id==4,"training swap")
	g.title()
	check(not g.practice and g.data.checkpoint==before,"preserved save")
	print("Training controls and gravity checks complete")
	await local_checks()
	await regression_checks()

func regression_checks():
	var original_data=g.data
	var original_path=g.save_path
	var dev=g.devices
	g.best_of=3
	g.versus=true
	g.local_ids=[16,4]
	for how in ["pause","moves","controls"]:
		for lost in [3,8]:
			dev.pinned=false
			dev.refresh([3,8])
			g.disconnected_pair=[]
			g.local_start()
			g.duel.countdown=0.
			var kept=8 if lost==3 else 3
			pad_tap(kept,JOY_BUTTON_START)
			if how!="pause":
				g.sel=1 if how=="moves" else 3
				pad_tap(kept,JOY_BUTTON_A)
			check(g.menu==how,"opened "+how)
			g.update_devices(lost,false,[kept])
			g.update_devices(5,true,[kept,5])
			if how!="pause":pad_tap(kept,JOY_BUTTON_B)
			pad_tap(kept,JOY_BUTTON_START)
			pad_tap(kept,JOY_BUTTON_X)
			versus_step(2)
			var ok=dev.pair==([5,8] if lost==3 else [3,5])
			ok=ok and (g.duel.p if lost==8 else g.duel.e).move=="jab"
			check(ok and g.disconnected_pair.is_empty(),how+" lost "+str(lost)+" restored "+str(dev.pair))
	print("Checked both controller seats on the pause screen, move list and controls")
	dev.pinned=false
	dev.refresh([])
	for second in [false,true]:
		for seq in ["I","KJJI","KJJL","KJJK","JJL","JJK","KJJOJ"]:
			g.local_ids=[4,16] if second else [16,4]
			g.local_start()
			var d=g.duel
			var a=d.e if second else d.p
			var b=d.p if second else d.e
			var kit=d.other_arts if second else d.arts
			d.countdown=0.
			d.p.x=-.52
			d.e.x=.52
			for k in seq:
				var keys={ "J":KEY_1 if second else KEY_J, "K":KEY_2 if second else KEY_K, "I":KEY_5 if second else KEY_I,"L":KEY_3 if second else KEY_L,"O":KEY_6 if second else KEY_O }
				key_input(keys[k])
				key_input(keys[k],false)
				versus_step(24 if k in ["I","L"] else (2 if k=="O" else 18))
			var tag="P"+str(2 if second else 1)+" "+seq
			if seq.ends_with("I"):check(a.pool_left>3.4 and kit.cast_a>5.,tag+" lava pool on hit")
			else:check(b.scorch>1.7,tag+" burning on hit")
			if seq.length()>=4:check(b.inv>.36 and a.combo==0,tag+" retains 4th-hit escape")
			if seq=="KJJI":check(is_equal_approx(b.hp,203.),tag+" pool does not damage during escape")
			await get_tree().process_frame
		g.local_start()
		g.duel.countdown=0.
		g.duel.queue("ward",second)
		versus_step(3)
		g.duel.queue("art",second)
		versus_step(30)
		var caster=g.duel.e if second else g.duel.p
		var foe=g.duel.p if second else g.duel.e
		check(caster.pool_left>3. and foe.scorch>0.,"round reset test setup")
		g.finish_bout(not second)
		check(g.scene=="round","first round of best of three")
		g.setup_fight()
		for f in [g.duel.p,g.duel.e]:
			check(f.scorch==0. and f.pool_left==0. and f.hp==300. and f.mp==35.,"clean rematch")
		check(g.duel.arts.effect==0. and g.duel.other_arts.effect==0.,"buff cleared")
	print("Checked fourth-hit lava, escape immunity and round resets on both sides")
	g.versus=false
	# Exercise the real pickup and autosave without changing the campaign under test.
	g.save_path="user://qa-pickup.save"
	g.data=original_data.duplicate(true)
	g.data.relics={}
	g.launch(0,"story",0)
	g.round_id=3
	g.begin_field()
	g.hero.position=g.field.relic_pos
	g.field.run(.016,actions())
	var coins=g.data.coins
	for k in [KEY_E,KEY_ENTER]:
		key_input(k)
		key_input(k,false)
	check(g.data.coins==coins+2 and g.data.relics.size()==1,"single reward after E+Enter, got "+str(g.data.coins-coins))
	g.data=original_data
	g.save_path=original_path
	dev.pinned=false
	dev.refresh(Input.get_connected_joypads())
	g.title()
	print("Checked simultaneous Lost Name interactions")

func promo():
	var root=ProjectSettings.globalize_path("res://../Giltknell-Store/")
	var win=get_window()
	await snap("Giltknell-Store/Screens/00",38)
	g.opponent_id=8
	for j in range(6):
		var id=[2,7,16,23,32,44][j]
		g.opponent_id=[10,3,4,5,13,11][j]
		g.launch(id,"arcade",[2,4,7,3,10,0][j])
		if j==2:
			g.round_id=3
			g.begin_field()
		else:
			g.duel.e.delay=14
			g.duel.p.x=-.86
			g.duel.e.x=.86
			if j==4:
				g.duel.p.x=-.62
				g.duel.e.x=.62
		for i in 37:await get_tree().process_frame
		if j==2:await snap("Giltknell-Store/Screens/03",18)
		else:
			g.pressed([KEY_L,KEY_L,KEY_J,KEY_L,KEY_K,KEY_I][j])
			await snap("Giltknell-Store/Screens/0%d"%(j+1),[18,39,20,18,18,16][j])
	g.title()
	g.auto=true
	g.ui.promo="cover"
	for item in [["Header",920,430],["Small",462,174],["Main",1232,706],["Vertical",748,896],["Library",600,900],["Itch",630,500],["Hero",3840,1240],["Icon",256,256],["App",184,184],["Square150x150Logo",150,150],["Square44x44Logo",44,44],["StoreLogo",100,100],["Square480x480Logo",480,480],["SplashScreen",1920,1080]]:
		var w=item[1]
		var h=item[2]
		win.content_scale_size=Vector2i(w,h)
		win.size=Vector2i(w,h)
		g.ui.promo="clean" if item[0]=="Hero" else ("icon" if w==h else "cover")
		if float(w)/h<1.55:
			g.hero.position.x=-.31
			g.foe.position.x=.33
			g.camera(Vector3(0,1.46,3.16),Vector3(0,1.29,0),33.,true)
		else:
			var ratio=float(w)/h
			g.hero.position.x=.14*ratio
			g.foe.position.x=.52*ratio
			g.camera(Vector3(0,1.47,2.56),Vector3(0,1.49,0),35.,true)
		g.ui.queue_redraw()
		for i in 6:await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img=get_viewport().get_texture().get_image()
		print(item[0]," ",img.get_size())
		if item[0]=="App":img.save_jpg(root+"Assets/App.jpg",.97)
		else:img.save_png(root+"Assets/"+item[0]+".png")
	var view=SubViewport.new()
	view.disable_3d=true
	view.transparent_bg=true
	view.size=Vector2i(1280,720)
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(view)
	var logo=g.Hud.new()
	logo.g=g
	logo.promo="logo"
	view.add_child(logo)
	logo.size=Vector2(1280,720)
	for i in 5:await get_tree().process_frame
	await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png(root+"Assets/Logo.png")
	logo.promo="icon"
	for dimensions in [44,100]:
		view.size=Vector2i(dimensions,dimensions)
		logo.size=Vector2(dimensions,dimensions)
		logo.queue_redraw()
		for i in 5:await get_tree().process_frame
		await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png(root+"Assets/"+("StoreLogo" if dimensions==100 else "Square44x44Logo")+".png")
	print("Promo captures complete")

func combat_regressions():
	g.devices.refresh([])
	g.versus=true
	g.local_ids=[0,1]
	g.local_start()
	var d=g.duel
	d.countdown=0.
	d.p.x=-.55
	d.e.x=.55
	d.queue("ward",true)
	d.queue("skill")
	versus_step(53)
	check(d.e.hp==d.e.cap and d.e.scorch<=0,"shield stops burn as well as damage")
	g.local_start()
	d=g.duel
	d.countdown=0.
	d.p.x=-.55
	d.e.x=.55
	d.queue("jab")
	versus_step(12)
	d.queue("jab",true)
	versus_step(22)
	check(d.arts.trail=="" and d.p.chain<=0,"being hit interrupts a combo")
	g.local_start()
	d=g.duel
	d.countdown=0.
	key_input(KEY_S)
	key_input(KEY_K)
	key_input(KEY_K,false)
	key_input(KEY_S,false)
	versus_step(1)
	check(d.p.move=="sweep","tap remembers down before the next frame")
	g.local_start()
	d=g.duel
	d.countdown=0.
	d.queue("jump")
	d.queue("kick")
	versus_step(4)
	check(d.p.model.position.y>.1 and d.p.move=="wheel","jump and attack on the same frame")
	g.title()
	g.launch(0,"arcade",1)
	d=g.duel
	d.p.x=-2.4
	d.e.x=2.4
	d.e.delay=99.
	d.e.hurt(1.)
	d.queue("art")
	for j in 45:d.run(1./60.,actions())
	check(d.e.hp==d.e.cap,"close stun cannot hit across the arena")
	print("Regression checks for burn, interruption, sweep, jump and reach complete")
	new_move_checks()
	g.title()

func new_move_checks():
	var dev=g.devices
	g.versus=true
	dev.clear()
	dev.refresh([3,8])
	for seat in 2:
		var device=[3,8][seat]
		for who in g.Actor.NAMES.size():
			g.local_ids=[who,(who+1)%g.Actor.NAMES.size()] if seat==0 else [(who+1)%g.Actor.NAMES.size(),who]
			g.local_start()
			var d=g.duel
			d.countdown=0.
			var book=d.arts if seat==0 else d.other_arts
			d.p.x=-.55
			d.e.x=.55
			for key in book.SECOND[who][0]:
				if key in ["U","P"]:pad_press(device,JOY_BUTTON_RIGHT_SHOULDER)
				pad_tap(device,JOY_BUTTON_X if key in ["J","U"] else JOY_BUTTON_A)
				pad_press(device,JOY_BUTTON_RIGHT_SHOULDER,false)
				versus_step(16)
			check(book.alternate_hits==1 and book.p.mp==85.,"extra combo %s seat %s"%[who,seat+1])
			check(book.e.hp<=250,"extra combo damage")
			if book.SECOND[who][0].ends_with("U"):check(book.e.move=="tumble","uppercut launch")
			else:check(absf(book.e.impulse)>3.,"push kick force")
		for key in ["knee","hammer","jump_escape"]:
			g.local_start()
			var d=g.duel
			var attacker=d.p if seat==0 else d.e
			var target=d.e if seat==0 else d.p
			d.countdown=0.
			d.p.x=-.51
			d.e.x=.51
			var rival=[8,3][seat]
			if key=="hammer":
				pad_tap(device,JOY_BUTTON_DPAD_UP)
				versus_step(16)
				pad_tap(device,JOY_BUTTON_X)
			else:
				if key=="jump_escape":pad_tap(rival,JOY_BUTTON_DPAD_UP)
				else:pad_press(rival,JOY_BUTTON_RIGHT_SHOULDER)
				pad_press(device,JOY_BUTTON_RIGHT_SHOULDER)
				pad_tap(device,JOY_BUTTON_B)
				pad_press(device,JOY_BUTTON_RIGHT_SHOULDER,false)
			versus_step(14)
			if key=="jump_escape":check(target.hp==target.cap,"jump avoids knee")
			else:
				check(attacker.move==key and target.hp<target.cap,"contact "+key)
				check(attacker.mp>=35.,"no focus cost "+key)
			pad_press(rival,JOY_BUTTON_RIGHT_SHOULDER,false)
	dev.refresh([])
	g.local_start()
	g.duel.countdown=0.
	key_input(KEY_ENTER)
	key_input(KEY_3)
	key_input(KEY_3,false)
	key_input(KEY_ENTER,false)
	versus_step(1)
	check(g.duel.e.move=="knee","P2 keyboard clinch")
	dev.clear()
	g.local_ids=[4,3]
	g.title()
	g.launch(7,"arcade",4)
	key_input(KEY_SPACE)
	key_input(KEY_J)
	key_input(KEY_J,false)
	key_input(KEY_SPACE,false)
	g.duel.run(1./60.,g.controls())
	check(g.duel.p.move=="uppercut","solo keyboard uppercut")
	dev.refresh(Input.get_connected_joypads())
	print("Checked all 19 additional combos on both sides, four techniques, keyboard and controller chords")

func strike_checks():
	# Count simulation frames from the start of the move to the first damage tick.
	for rate in [30,60,120]:
		for k in ["jab","cross","kick","smash","sweep","wheel"]:
			g.launch(0,"arcade",0)
			var d=g.duel
			d.e.delay=20.
			d.p.x=-.6
			d.e.x=.6
			d.start(d.p,k)
			var frames=0
			while d.e.hp==d.e.cap and frames<rate:
				d.run(1./rate,actions())
				frames+=1
			var original=d.MOVES[k]
			var before=ceili(original[0]*rate)
			check(frames<before and d.e.hp==d.e.cap-original[4],"quicker contact "+k+" at "+str(rate))
			check(d.p.dur<.76*(original[0]+original[1]+original[2]),"recovery "+k)
			if rate==60:print("Strike ",k," contact frames ",before," -> ",frames," at 60 Hz")
		g.launch(0,"arcade",0)
		var duel=g.duel
		duel.e.delay=20.
		duel.p.x=-.6
		duel.e.x=.6
		duel.queue("jab")
		var hits=0
		for frame in rate:
			duel.run(1./rate,actions())
			if duel.hits>hits:
				hits=duel.hits
				if hits==3:
					check(frame+1<=rate*.69,"fast chain at "+str(rate))
					print("Buffered JJK at ",rate," Hz in ",frame+1," frames")
					break
				duel.queue("jab" if hits==1 else "kick")
		check(hits==3 and duel.arts.route_hits==1,"buffered chain at "+str(rate))

func impact_checks():
	for k in ["jab","guard","kick","smash","enemy","ko","miss"]:
		g.launch(0,"arcade",0)
		var d=g.duel
		var a=d.e if k=="enemy" else d.p
		var b=d.p if k=="enemy" else d.e
		d.p.x=-.6
		d.e.x=.6 if k!="miss" else 3.
		d.e.delay=20.
		d.e.guard=k=="guard"
		if k=="ko":b.hp=1
		if k=="miss":b.hurt(1.)
		var origin=b.x
		var hp=b.hp
		d.start(a,k if k in ["kick","smash"] else "jab")
		var c=actions()
		var height=0.
		while a.t+.01667<a.start:d.run(1./60.,c)
		check(b.hp==hp,"startup "+k)
		for j in 6:
			d.run(1./60.,c)
			if d.hold>0:break
		check((d.hold>0)==(k!="miss"),"stop "+k)
		for j in 25:
			d.run(1./60.,c)
			height=maxf(height,b.model.position.y)
		var dx=(b.x-origin)*a.facing
		print("Impact ",k," displacement ",snappedf(dx,.001)," elevation ",snappedf(height,.001))
		match k:
			"miss":check(b.hp==hp and dx==0,"miss")
			"guard":check(dx>0 and dx<.16,"chip")
			"jab","enemy":check(dx>.24 and dx<.45,"jab travel")
			"kick":check(dx>.5 and height>.025,"kick travel")
			"ko","smash":
				check(height>.28 and dx>.75 and b.move in ["down","tumble"],"launch")
				for j in 53:d.run(1./60.,c)
				check(b.model.position.y==0 and (b.move=="down" if k=="ko" else b.ready()),"landing "+k)


# Run actual inputs at 30 fps, keeping the regular game HUD and collision rules.
func trailer():
	for cut in [
		[0,0,10,131,{10:KEY_J,22:KEY_J,34:KEY_K,81:KEY_I,115:KEY_L}],
		[7,4,3,139,{9:KEY_L,41:KEY_K,58:KEY_K,76:KEY_J,106:KEY_I}],
		[32,2,8,143,{10:KEY_I,64:KEY_J,76:KEY_K,92:KEY_J,128:KEY_L}],
		[23,3,12,127,{7:KEY_L,35:KEY_J,46:KEY_K,63:KEY_K,99:KEY_I}],
		[16,7,5,92,{}],
		[14,11,9,118,{7:KEY_O,10:KEY_K,28:KEY_J,39:KEY_J,77:KEY_I,102:KEY_L}],
		[44,7,14,146,{4:KEY_O,9:KEY_J,21:KEY_K,38:KEY_J,77:KEY_U}]]:
		g.opponent_id=cut[2]
		g.launch(cut[0],"arcade",cut[1])
		if cut[0]==16:
			g.round_id=3
			g.begin_field()
		for f in cut[3]:
			if cut[4].has(f):g.pressed(cut[4][f])
			if cut[0]==16:
				var v=g.field.objects[0].position-g.hero.position
				if v.length()<=.87 and f%15==0:g.pressed(KEY_E)
			await get_tree().process_frame
		if g.duel:print("Cut ",cut[0]," hits ",g.stats.hits," combos ",g.duel.arts.route_hits)
	g.title()
	g.ui.promo="cover"
	for frame in 79:await get_tree().process_frame
	print("Capture complete")


# A local input driver for recording full arcade duels. Uses the normal input buffer.
var recording=false
var buttons=[]
var action_name=""
var chain=""
var last_press=-1.
var index=0
var moveset=[]
var ward_used=false
var guarded=0.
var advancing=false

func button(key,label):
	last_press=g.clock
	action_name=label
	buttons.append([OS.get_keycode_string(key).to_upper(),g.clock])
	if buttons.size()>7:buttons.pop_front()
	g.pressed(key)

func drive():
	var d=g.duel
	var p=d.p
	var e=d.e
	var c=actions()
	if d.end or d.hold>0.:return c
	var gap=e.x-p.x
	if d.elapsed<.36:return c
	var soon=e.start-e.t
	var hit_window=p.hit and p.move in ["jab","cross","kick"] and p.t>=p.start+.08
	var kit=d.arts.BOOK[d.style]
	if p.move in ["tumble","hurt"]:
		chain=""
		return c
	if not p.ready() and not hit_window:return c
	if g.clock-last_press<.182:return c
	if index>=3 and not ward_used and p.ready() and gap<1.85:
		button(KEY_O,kit[4])
		ward_used=true
		return c
	if p.ready() and d.arts.effect>0 and d.elapsed<6. and p.counter<=0.:
		if gap>1.31:c.x=1.
		return c
	if p.ready() and e.move in d.MOVES and soon>0 and soon<.145 and gap<1.58 and d.elapsed-guarded>4. and p.counter<=0.:
		c.guard=true
		guarded=d.elapsed
		button(KEY_SPACE,"Guard")
		return c
	if d.elapsed-guarded<.19:
		c.guard=true
		return c
	if chain=="":
		if p.mp>=100. and p.cooldown<=0 and e.move!="tumble" and e.inv<=0.:
			button(KEY_U,"Finisher")
			return c
		chain=moveset[index%moveset.size()]
		index+=1
	if e.move=="tumble" and e.t<.89:
		if gap>2.:c.x=1.
		return c
	if e.inv>.04:
		if gap>1.5:c.x=1.
		return c
	if chain[0]=="L":
		if p.mp>=30 and p.cooldown<=0:
			button(KEY_L,g.Actor.SKILLS[d.style])
			chain=chain.substr(1)
			return c
		chain=kit[0]
	if chain[0]=="I":
		if d.arts.cast_a<=0:
			button(KEY_I,kit[2])
			chain=chain.substr(1)
			return c
		chain="JJJ"
	if gap>(2.43 if p.chain>.05 else 1.26):
		c.x=1.
		if not advancing and p.ready():
			advancing=true
			buttons.append(["D",g.clock])
			if buttons.size()>7:buttons.pop_front()
			action_name="Advance"
		return c
	advancing=false
	if e.guard and e.guard_time<.21:return c
	var k=chain[0]
	chain=chain.substr(1)
	if k=="J":button(KEY_J,"Smash" if p.chain>0 and p.last=="cross" else ("Cross" if p.chain>0 and p.last=="jab" else "Jab"))
	else:button(KEY_K,"Wheel kick" if p.combo>=2 else "Kick")
	return c

func playthrough():
	recording=true
	for j in 68:await get_tree().process_frame
	for match_data in [[7,4,3],[23,3,2],[32,2,4]]:
		g.opponent_id=match_data[2]
		g.launch(match_data[0],"arcade",match_data[1])
		var d=g.duel
		var combo=d.arts.BOOK[d.style][0]
		moveset=[combo,"L","JJJ","I",combo,"JJK",combo,"L","JJJ"]
		buttons.clear()
		action_name="Ready"
		ward_used=false
		chain=""
		guarded=-9.
		advancing=false
		last_press=-1.
		index=0
		var frames=0
		while g.scene=="fight" and frames<3600:
			await get_tree().process_frame
			frames+=1
		print("Match ",d.style," vs ",g.opponent_id," ",g.scene," frames ",frames," HP ",d.p.hp," vs ",d.e.hp," named combos ",d.arts.route_hits," stats ",g.stats)
		check(g.scene in ["arcade_win","defeat"],"arcade result")
		for j in 77:await get_tree().process_frame
	print("Recording complete ",fails)

func pad_press(device,btn,held=true):
	var event=InputEventJoypadButton.new()
	event.device=device
	event.button_index=btn
	event.pressed=held
	g._input(event)

func pad_tap(device,btn):
	pad_press(device,btn)
	pad_press(device,btn,false)

func stick(device,axis,value):
	var event=InputEventJoypadMotion.new()
	event.device=device
	event.axis=axis
	event.axis_value=value
	g._input(event)

func key_input(code,held=true):
	var event=InputEventKey.new()
	event.keycode=code
	event.pressed=held
	g._input(event)

func versus_step(frames):
	for i in frames:
		if g.scene!="fight":return
		g.duel.run(1./60.,g.controls(),g.devices.read(g.devices.pair[1]))

func local_checks():
	print("Connected gamepads ",Input.get_connected_joypads())
	var save=g.data.checkpoint.duplicate(true)
	var dev=g.devices
	dev.refresh([3,8])
	stick(8,JOY_AXIS_LEFT_Y,.84)
	stick(8,JOY_AXIS_LEFT_Y,.92)
	check(g.sel==1,"stick threshold")
	stick(8,JOY_AXIS_LEFT_Y,0.)
	pad_tap(8,JOY_BUTTON_DPAD_DOWN)
	pad_tap(8,JOY_BUTTON_DPAD_DOWN)
	check(g.options()[g.sel]=="2 Players","pad navigation")
	pad_tap(8,JOY_BUTTON_A)
	check(g.menu=="local" and dev.pair==[3,8],"2 pads selected")
	pad_tap(8,JOY_BUTTON_A)
	check(g.versus and g.duel.p.cap==g.duel.e.cap,"balanced start")
	stick(3,JOY_AXIS_LEFT_X,1.)
	stick(8,JOY_AXIS_LEFT_X,-1.)
	pad_tap(8,JOY_BUTTON_B)
	versus_step(112)
	check(g.duel.e.mp==35. and is_equal_approx(g.duel.e.x,1.44),"ready gate")
	versus_step(42)
	check(g.duel.e.x-g.duel.p.x<1.45 and g.duel.p.x<0 and g.duel.e.x>0,"independent movement")
	stick(3,JOY_AXIS_LEFT_X,0.)
	stick(8,JOY_AXIS_LEFT_X,0.)
	pad_tap(3,JOY_BUTTON_X)
	pad_tap(8,JOY_BUTTON_X)
	versus_step(18)
	check(g.duel.cue=="CLASH" and g.duel.e.hp==300 and g.duel.p.hp==300,"clash")
	pad_tap(8,JOY_BUTTON_START)
	check(g.menu=="pause","p2 pause")
	pad_tap(3,JOY_BUTTON_START)
	check(g.menu=="","p1 resume")
	g.duel.p.hp=2.
	versus_step(24)
	pad_tap(8,JOY_BUTTON_B)
	versus_step(175)
	check(g.scene=="round" and g.lost_sets==1,"second player score")
	g.setup_fight()
	g.duel.countdown=0
	g.duel.p.hp=2.
	pad_tap(8,JOY_BUTTON_B)
	versus_step(175)
	check(g.scene=="local_win" and g.winner==1,"player two wins")
	pad_tap(3,JOY_BUTTON_A)
	check(g.scene=="fight" and g.lost_sets==0,"rematch")
	g.duel.countdown=0.
	pad_press(3,JOY_BUTTON_RIGHT_SHOULDER)
	versus_step(21)
	check(g.duel.p.guard and not g.duel.e.guard,"independent guard")
	pad_press(3,JOY_BUTTON_RIGHT_SHOULDER,false)
	stick(8,JOY_AXIS_TRIGGER_LEFT,.96)
	versus_step(4)
	check(g.duel.other_arts.cast_a>0 and g.duel.arts.cast_a<=0,"independent triggers")
	stick(8,JOY_AXIS_TRIGGER_LEFT,0.)
	for who in g.Actor.NAMES.size():
		g.local_ids=[(who+1)%g.Actor.NAMES.size(),who]
		g.local_start()
		var d=g.duel
		d.countdown=0.
		d.p.x=-.57
		d.e.x=.57
		for k in d.other_arts.BOOK[who][0]:
			pad_tap(8,JOY_BUTTON_X if k=="J" else JOY_BUTTON_A)
			versus_step(44)
		check(d.other_arts.route_hits==1,"P2 route "+str(who))
		versus_step(81)
		d.p.x=-.58
		d.e.x=.58
		var hp=d.p.hp
		pad_tap(8,JOY_BUTTON_LEFT_STICK)
		versus_step(53)
		check(d.other_arts.cast_a>0 and d.p.hp<hp,"P2 active "+str(who))
		pad_tap(8,JOY_BUTTON_RIGHT_STICK)
		versus_step(36)
		check(d.other_arts.cast_b>0,"P2 ward "+str(who))
		await get_tree().process_frame
	g.local_ids=[4,3]
	g.local_start()
	g.update_devices(3,false,[8])
	check(g.menu=="pause","unplug pauses")
	g.update_devices(5,true,[8,5])
	check(dev.pair==[5,8],"reconnect keeps sides")
	g.close_menu()
	dev.pinned=false
	dev.refresh([9])
	check(dev.pair==[9,-1],"shared pad and keyboard")
	g.duel.countdown=0.
	key_input(KEY_L)
	key_input(KEY_L,false)
	versus_step(2)
	check(g.duel.e.move=="skill" and g.duel.p.ready(),"mixed keyboard P2")
	dev.refresh([])
	dev.clear()
	g.local_start()
	g.duel.countdown=0.
	key_input(KEY_D)
	key_input(KEY_LEFT)
	versus_step(18)
	key_input(KEY_LEFT,false)
	key_input(KEY_D,false)
	check(g.duel.p.x>-.6 and g.duel.e.x<.6,"shared keyboard movement")
	key_input(KEY_1)
	key_input(KEY_1,false)
	versus_step(20)
	check(g.duel.p.hp==290. and g.duel.e.hp==300.,"shared keyboard punch")
	g.best_of=1
	g.local_start()
	g.duel.countdown=0.
	g.duel.e.hp=2.
	key_input(KEY_L)
	key_input(KEY_L,false)
	versus_step(175)
	check(g.scene=="local_win" and g.winner==0,"single round P1 win")
	g.best_of=3
	g.title()
	dev.refresh(Input.get_connected_joypads())
	check(g.data.checkpoint==save and not g.versus,"local save isolation")
	print("Local matches, two simulated pads, mixed input, split keyboard, all P2 moves checked")


func couch():
	# Two separate virtual gamepad streams pass through the regular input router.
	g.devices.refresh([3,8])
	g.joy=true
	for i in 34:await get_tree().process_frame
	for i in 3:
		pad_tap(3,JOY_BUTTON_DPAD_DOWN)
		for j in 9:await get_tree().process_frame
	pad_tap(3,JOY_BUTTON_A)
	for i in 5:pad_tap(3,JOY_BUTTON_DPAD_DOWN)
	pad_tap(3,JOY_BUTTON_DPAD_RIGHT)
	for i in 74:await get_tree().process_frame
	pad_tap(8,JOY_BUTTON_DPAD_DOWN)
	pad_tap(8,JOY_BUTTON_DPAD_DOWN)
	pad_tap(8,JOY_BUTTON_A)
	var d=g.duel
	var last=[-.5,-.5]
	var start=[0,0]
	var scripts=["BKKXIXKXOKKXXXK","OBXKKIXXXBXKK"]
	var frames=0
	while g.scene=="fight" and frames<3850:
		frames+=1
		for i in 2:
			var f=d.p if i==0 else d.e
			var id=3 if i==0 else 8
			var gap=d.e.x-d.p.x
			var c=scripts[i][start[i]%scripts[i].length()]
			var walk=gap>1.12 and (c!="B" or f.mp<30)
			stick(id,JOY_AXIS_LEFT_X,(1. if i==0 else -1.) if walk else 0.)
			if d.countdown>0 or d.hold>0 or d.end or d.elapsed-last[i]<.24:continue
			if not f.ready() and not (f.move in ["jab","cross","kick"] and f.hit and f.t>f.start+.09):continue
			if d.elapsed<(.75 if i else .17):continue
			if i==0 and d.elapsed>3. and d.elapsed<4.75:continue
			if f.mp>=100:c="Y"
			elif c=="B" and f.mp<30:c="X"
			if gap>1.36 and c in ["X","K"] and f.chain<.03:continue
			var btn={"B":JOY_BUTTON_B,"X":JOY_BUTTON_X,"K":JOY_BUTTON_A,"Y":JOY_BUTTON_Y,"O":JOY_BUTTON_RIGHT_STICK,"I":JOY_BUTTON_LEFT_STICK}[c]
			pad_tap(id,btn)
			last[i]=d.elapsed
			start[i]+=1
		await get_tree().process_frame
	print("Two devices ",g.devices.pair," inputs ",start," health ",d.p.hp," / ",d.e.hp," outcome ",g.scene," at ",frames," frames")
	check(g.scene=="local_win" and d.e.hp<300 and d.p.hp<300,"two gamepad match")
	for i in 100:await get_tree().process_frame
	print("Two player recording complete ",fails)

func wait_frames(n):
	for i in n:await get_tree().process_frame

func tap_key(code,guard=false):
	if guard:key_input(KEY_SPACE)
	key_input(code)
	key_input(code,false)
	if guard:key_input(KEY_SPACE,false)

func techniques():
	g.devices.refresh([])
	g.sel=g.options().find("Training")
	tap_key(KEY_ENTER)
	tap_key(KEY_ENTER)
	await wait_frames(32)
	tap_key(KEY_J)
	await wait_frames(16)
	tap_key(KEY_K)
	await wait_frames(16)
	tap_key(KEY_J,true)
	await wait_frames(47)
	check(g.duel.arts.alternate_hits==1,"uppercut combo")
	await wait_frames(47)
	tap_key(KEY_TAB)
	await wait_frames(34)
	tap_key(KEY_K)
	await wait_frames(16)
	tap_key(KEY_J)
	await wait_frames(16)
	tap_key(KEY_K,true)
	await wait_frames(64)
	check(g.duel.arts.alternate_hits==1,"push combo")
	tap_key(KEY_R)
	tap_key(KEY_B)
	await wait_frames(29)
	key_input(KEY_D)
	await wait_frames(6)
	key_input(KEY_D,false)
	tap_key(KEY_L,true)
	await wait_frames(44)
	check(g.duel.e.hp==g.duel.e.cap-19,"knee versus guard")
	tap_key(KEY_TAB)
	tap_key(KEY_B)
	tap_key(KEY_B)
	await wait_frames(34)
	tap_key(KEY_W)
	await wait_frames(14)
	tap_key(KEY_J)
	await wait_frames(48)
	check(g.duel.e.hp==g.duel.e.cap-21,"air punch")
	tap_key(KEY_ESCAPE)
	tap_key(KEY_DOWN)
	tap_key(KEY_ENTER)
	await wait_frames(140)
	print("New move capture complete ",fails)
