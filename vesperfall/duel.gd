extends RefCounted
# Attack profiles give startup, live window, recovery, reach, damage and impulse.
const MOVES={
	"jab":[.115,.076,.16,1.36,10.,.093],
	"cross":[.16,.092,.2,1.42,14.,.14],
	"kick":[.24,.105,.32,1.53,22.,.34],
	"smash":[.32,.12,.4,1.46,29.,.58],
	"sweep":[.245,.13,.32,1.54,17.,.27],
	"wheel":[.255,.14,.38,1.71,26.,.32],
	"uppercut":[.128,.085,.265,1.27,23.,.39],
	"push":[.169,.095,.219,1.64,18.,.71],
	"knee":[.135,.077,.282,1.16,19.,.19],
	"hammer":[.106,.105,.195,1.43,21.,.29],
	"skill":[.26,.11,.35,4.8,34.,.38],
	"super":[.46,.17,.49,5.8,76.,.81],
	"doom":[1.22,.18,.82,10.,37.,.48],
	"tide":[1.05,.16,.75,10.,28.,.28],
	"reap":[1.26,.12,.78,10.,34.,.15]
}
# Startup, active time and recovery for direct player strikes, in seconds.
# Enemy tells and special moves using the same animations keep their original cadence.
const PLAYER_STRIKES={
	"jab":[.066,.063,.105],
	"cross":[.098,.075,.132],
	"kick":[.148,.09,.19],
	"smash":[.215,.10,.26],
	"sweep":[.158,.105,.195],
	"wheel":[.174,.11,.23]
}
const RULES=["Rampart","Blood tithe","Reprisal","Furnace","Second wind","Cold iron","Duelist","Tremor","Mirrors"]
const HINTS=["Heavy kicks crack the armor","Dodge to deny life steal","Guard the counter after three hits","Escape the marked ground","Strike while the foe heals","Your skills thaw the ice","Punish a missed lunge","Jump or dodge the shockwave","Change attacks to beat the ward"]
const LAVA_RADIUS=1.33
const MOLTEN_PUNCHES=["jab","cross","smash","uppercut","hammer"]
class Fighter:
	var model
	var hp=100.
	var cap=100.
	var mp=0.
	var move=""
	var t=0.
	var dur=0.
	var hit=false
	var delay=0.
	var guard=false
	var guard_time=0.
	var counter=0.
	var recovery=0.
	var cooldown=0.
	var speed=0.
	var velocity=0.
	var yspeed=0.
	var impulse=0.
	var force=0.
	var since_hit=10.
	var side=1.
	var bounce=false
	var inv=0.
	var combo=0
	var chain=0.
	var facing=1
	var last=""
	var count=0
	var start=0.
	var live=0.
	var quick=false
	var energy=0.
	var armor=0.
	var scorch=0.
	var silence=0.
	var pool_left=0.
	var pool_x=0.
	var flight=0.
	var aerial_cast=false
	var paint=0
	var dry=0.
	var stasis=0.
	var slam=false
	var variation=0
	var input=""
	var buffer=0.
	var jump_with_strike=false
	var x:
		get:return model.position.x
		set(value):model.position.x=value
	func _init(node,h):
		model=node
		cap=h
		hp=h
	func ready():
		return move==""
	func act(a,d):
		stasis=0.
		if a in ["hurt","tumble","down","win","dodge"]:flight=0.
		slam=false
		move=a
		t=0.
		dur=d
		hit=false
		guard=false
	func hurt(d):
		act("hurt",d)
		jump_with_strike=false
	func update(dt):
		if stasis>0.:
			stasis=maxf(0.,stasis-dt)
			if stasis>0.:
				input=""
				return
		t+=dt
		since_hit+=dt
		if t>=dur and move!="down":
			move=""
		silence=maxf(0.,silence-dt)
		flight=maxf(0.,flight-dt)
		dry=maxf(0.,dry-dt)
		if dry==0.:paint=0
		if guard:guard_time+=dt
		else:guard_time=0
		chain-=dt
		if chain<=0:combo=0
		delay-=dt
		cooldown-=dt
		inv-=dt
		counter-=dt
		armor-=dt
		recovery-=dt
		buffer-=dt
		if buffer<=0:
			input=""
			jump_with_strike=false
		if scorch>0.:
			hp=maxf(minf(1.,hp),hp-minf(dt,scorch)*5.)
			scorch=maxf(0.,scorch-dt)
		speed=0.
	func animate(dt):
		if stasis>0.:
			model.freeze_state(true)
			return
		var a=move
		var progress=t/maxf(.001,dur)
		if a in ["doom","tide","reap"]:a="super"
		if move in MOVES:
			progress=.45*t/start if t<start else .45+.55*(t-start)/(dur-start)
		if a=="" and guard:a="guard"
		if a=="dodge":model.position.z=-.54*sin(progress*PI)
		else:model.position.z=move_toward(model.position.z,0,dt*4.)
		var recoil=force*(1.-exp(-76.*(since_hit+.014)))*exp(-8.1*since_hit)
		model.freeze_state(false)
		model.pose(dt,a,progress,speed,facing,recoil*side)

var other_arts
var countdown=0.
var arts=preload("res://arts.gd").new()
var g
var p
var e
var elapsed=0.
var limit=6.
var rank
var personality
var rule
var boss
var level
var style
var title
var warning=""
var hold=0.
var end=false
var last_beat=0.
var hazard=-1.
var ground_x=0.
var next_hazard=8.
var next_spell=6.
var next_effect=10.
var stance=0.
var armor=0.
var tag=0.
var total=0.
var chant=0
var damage=0
var marked=false
var broken=false
var next_ai=""
var ai_hold=0.
var prev_attack=""
var repeat=0
var chain_break=0.
var score=0
var bound=0.
var hits=0
var round_id
var spells=0
var speed_mod=1.
var freeze=0.
var timer=0.
var cue=""
var cue_time=0.
var cue_tint=Color.WHITE

func _init(game,label,chief,archetype,stage_rule):
	g=game
	title=label
	boss=chief
	personality=archetype
	rule=stage_rule
	level=g.mid/3
	rank=g.data.difficulty
	round_id=g.round_id
	style=g.hero.id
	var mult=[.72,1.08,1.6,1.82][rank] if g.long_match() else [.72,.92,1.,1.19][rank]
	var max_hp=240.+g.data.gear[0]*16.+g.mastery(style)*4
	if g.data.vote==1:max_hp+=24.
	var enemy_hp=(353.+level*9.+(round_id%3)*27.+(47 if personality==2 else 0.)) if not chief else (486.+level*11.)
	if g.mid==0 and round_id==0:enemy_hp*=.65
	if g.mid==44 and chief:enemy_hp*=1.15
	if g.versus:
		max_hp=300.
		enemy_hp=300.
		mult=1.
	p=Fighter.new(g.hero,max_hp)
	e=Fighter.new(g.foe,round(enemy_hp*mult))
	e.facing=-1
	e.delay=.59
	if not boss and g.sets>0:next_hazard=6.
	p.mp=g.stamina
	p.hp=max_hp*clampf(g.health,.12,1.)
	p.x=-1.44
	e.x=1.44
	if rule==0 and boss:armor=3
	if g.mid==28:timer=88.
	if g.mid in [1,30,38] and not boss:timer=95.
	if g.mid in [42,43,44] and boss:limit=4.
	if boss and rule==5:freeze=4.
	if boss:next_spell=4.
	arts.bind(self)
	if g.versus:
		timer=0.
		p.mp=35.
		e.mp=35.
		other_arts=preload("res://arts.gd").new()
		other_arts.bind(self,true)
		countdown=2.3
	p.animate(0.)
	e.animate(0.)

func note(text,color=Color("ffd987"),seconds=.85):
	cue=text
	cue_time=seconds
	cue_tint=color

func start(a,k,ability=false):
	var m=MOVES[k]
	var human=a==p or g.versus
	var target=e if a==p else p
	if human and not ability:
		var book=arts if a==p else other_arts
		book.attack=""
		book.next_combo=false
	var scale_time=1.
	if not human and k not in ["doom","tide","reap"]:
		scale_time=[1.68,1.39,1.21,1.04][rank]-(.05 if boss else 0.)
	if a==p and freeze>0:scale_time=1.18
	a.aerial_cast=a.model.id==17 and a.model.position.y>.32 and k in ["skill","super"]
	if k not in ["skill","super"]:a.flight=0.
	a.quick=human and not ability and k in PLAYER_STRIKES
	var timing=PLAYER_STRIKES[k] if a.quick else m
	a.start=timing[0]*scale_time
	a.live=timing[1]
	a.act(k,a.start+a.live+timing[2]*scale_time)
	if k in ["skill","super"] and a.model.id==3 and DisplayServer.get_name()!="headless":
		if k=="super":
			g.power_fx.double_strike(g,a,target)
			note("SAND DOUBLE",a.model.lum,1.3)
		elif ability:g.power_fx.sand(g,target.model,1.06)
		else:g.power_fx.dial(g,a.model,.57,true)
	if k in ["skill","super"] and a.model.id==4:
		g.Nyrix.cast(g,target,k=="super",a.start)
		note("VOIDFALL" if k=="super" else "GRAVITY LIFT",a.model.lum,1.25)
	if a.model.id>=15 and k in ["skill","super"]:
		if not ability:note((arts.FINISHERS[a.model.id-15] if k=="super" else g.Actor.SKILLS[a.model.id]).to_upper(),a.model.lum,1.14)
		if ability and a.model.id==17:
			a.flight=0.
			a.velocity=a.facing*clampf((absf(target.x-a.x)-1.04)*5.8/(1.-exp(-5.8*a.start)),0.,24.)
			a.yspeed=-3.5 if a.aerial_cast else 2.1
		g.Quartet.cast(g,a,target,ability)
	if k in ["skill","super"] and human and not ability:
		a.mp=max(0.,a.mp-(100. if k=="super" else 30.))
		a.cooldown=.7
		if a.model.id in [5,6,10] or k=="super":
			a.inv=a.start+.09
			if a.model.id<15:a.velocity=(target.x-a.x-a.facing*.98)/a.start*1.35
		g.sound("rise")
	if human:a.input=""
	if a==p:
		if k==prev_attack:repeat+=1
		else:repeat=0
		prev_attack=k
	if k in ["doom","tide","reap"]:
		g.sound("gong")
		spells+=1
	elif k!="skill":g.sound("swish",-.5 if human else -4)
	if k in ["kick","smash","wheel"]:a.velocity=a.facing*1.38
	if k in ["jab","cross","sweep"]:a.velocity=a.facing*1.12
	if a.quick:
		# Cover the same opening step before contact despite the shorter windup.
		a.velocity*=(1.-exp(-5.8*m[0]*scale_time))/(1.-exp(-5.8*a.start))
	if k=="wheel" and not human:a.velocity=a.facing*6.
	if k=="uppercut":a.velocity=a.facing*1.59
	if k=="push":a.velocity=a.facing*1.24
	if k=="knee":a.velocity=a.facing*.92
	if k=="hammer":
		a.velocity=a.facing*3.65
		a.yspeed=clampf(a.yspeed,-5.4,2.9) if a.model.position.y<.33 else -4.7
	# Step into a combination without snapping either fighter to a new position.
	if a.chain>0 and k in ["jab","cross","smash","wheel","kick","sweep","uppercut","push"]:
		var gap=e.x-p.x
		if gap<2.61:
			var step=(gap-1.03)*5.8/(1.-exp(-5.8*a.start))
			# Follow a moving target after a kick. Only the follow-up step changes, never the hitbox.
			if k=="uppercut":step+=maxf(0.,target.impulse*a.facing)
			a.velocity=a.facing*clampf(step,1.55,9.5)

func queue(k,second=false,buttons=null):
	if end or countdown>0:return
	var f=e if second else p
	# Capture the modifier at key-down. A short tap may be over by the next simulation tick.
	if buttons!=null:
		if buttons.guard and k in ["jab","kick","skill"]:
			k={"jab":"uppercut","kick":"push","skill":"knee"}[k]
		elif buttons.down and k in ["jab","kick"]:
			k="smash" if k=="jab" else "sweep"
	f.jump_with_strike=f.input=="jump" and k in ["jab","kick"]
	f.input=k
	f.buffer=.5 if k=="ward" else .235

func player(c,fighter,kit):
	if fighter.stasis>0.:return
	if fighter.input=="ward" and kit.id==3 and kit.cast_b<=0. and fighter.move in ["","hurt","tumble"]:
		kit.use(false)
		return
	var x=c.x
	var ready=fighter.ready()
	var link_delay=.032 if fighter.quick else .065
	# After Rift kick the second K becomes a wheel. Keep the KKJ finisher link open.
	var drain_link=kit.id==4 and kit.trail=="KK" and fighter.move=="wheel" and fighter.input=="jab"
	var cancel=fighter.hit and (drain_link or fighter.move in ["jab","cross","kick","sweep"]) and fighter.t>=fighter.start+link_delay
	if ready:fighter.guard=c.guard and fighter.model.position.y<.02
	if fighter.input=="ward" and kit.id!=3 and not fighter.move in ["hurt","tumble"]:
		if kit.id==15 and not (ready or cancel):return
		kit.use(false)
	if fighter.input!="" and (ready or cancel):
		var k=fighter.input
		if fighter.jump_with_strike and ready and fighter.model.position.y<=.01:
			fighter.yspeed=6.1
		fighter.jump_with_strike=false
		if k in ["art","ward"]:
			kit.use(k=="art")
			return
		if k=="dodge":
			if fighter.recovery<=0:
				fighter.act(k,.44)
				fighter.inv=.335
				fighter.velocity=(x if x!=0 else -fighter.facing)*5.25
				fighter.recovery=.73
				fighter.input=""
				g.sound("swish")
				return
		elif k=="jump":
			if fighter.model.position.y<=0.01 and ready:
				fighter.yspeed=6.1
				fighter.input=""
		elif k=="assist":
			if tag<=0 and g.team.size()>1:
				tag=12.
				g.assist()
				fighter.input=""
				e.hp=maxf(1.,e.hp-34.)
				e.hurt(.46)
				note("RELAY   +34")
			else:fighter.input=""
		elif k in ["skill","super"]:
			var need=30 if k=="skill" else 100
			if fighter.silence>0.:
				note("MIRROR SEAL   •   USE A NORMAL ATTACK")
				fighter.input=""
			elif fighter.mp>=need and fighter.cooldown<=0:
				start(fighter,k)
			elif fighter.mp<need:
				note("NEED %d FOCUS"%need)
				fighter.input=""
		else:
			if k=="jab":
				if fighter.model.position.y>.08 or fighter.yspeed>0.:k="hammer"
				elif c.down:k="smash"
				elif fighter.chain>0. and fighter.last=="jab":k="cross"
				elif fighter.chain>0. and fighter.last=="cross":k="smash"
			elif k=="kick":
				if c.down:k="sweep"
				elif fighter.model.position.y>.08 or fighter.yspeed>0. or fighter.combo>=2:k="wheel"
			if k in ["uppercut","push","knee","hammer"]:
				note({"uppercut":"UPPERCUT","push":"PUSH KICK","knee":"CLINCH KNEE","hammer":"HAMMERFIST"}[k],fighter.model.lum,.6)
			start(fighter,k)
	if fighter.ready():
		fighter.speed=x*(1.07 if fighter.guard else 3.27)

func ai(dt):
	if not e.ready():return
	if g.practice and g.spar_mode!=2:
		e.guard=g.spar_mode==1
		return
	var dist=absf(e.x-p.x)
	if e.delay>0:
		if e.guard and e.delay<.065:e.guard=false
		if dist>1.46 and not e.guard:e.speed=e.facing*(1.33 if personality==3 else 2.25)
		return
	e.guard=false
	if boss and elapsed>next_spell:
		next_spell=elapsed+7.2+randf()*2.
		start(e,["tide","doom","reap"][(spells+rule+round_id)%3])
		return
	var roll=randf()
	var aggressive=personality in [0,4] or (boss and rule==6)
	if dist>1.44:
		if dist>2.35 and e.silence<=0. and e.cooldown<=0 and (personality==3 or boss or roll<.025):
			start(e,"skill" if personality!=4 else "wheel")
			e.cooldown=4.
			e.delay=.31
		else:e.speed=e.facing*(2.74 if aggressive else 2.03)
		return
	var guard_chance=.12+rank*.042+minf(repeat*.06,.19)+(.12 if personality==1 else 0.)
	if roll<guard_chance and e.recovery<=0:
		e.guard=true
		e.delay=.36+randf()*.42
		e.recovery=1.5
		return
	if roll>.91 and personality in [1,4] and e.recovery<=0:
		e.act("dodge",.41)
		e.velocity=-e.facing*4.
		e.inv=.27
		e.recovery=2.
		return
	var pool=[["jab","cross","kick","jab"],["cross","kick","sweep","jab"],["smash","kick","smash","sweep"],["kick","cross","sweep","smash"],["wheel","sweep","jab","kick"]][personality]
	var k=pool.pick_random()
	if p.guard and p.guard_time>.65:k="smash"
	if boss and rule==6 and randf()<.34:k="wheel"
	start(e,k)
	e.delay=e.dur+randf_range(.11,.42)+(.34 if rank==0 else 0.)
	if aggressive and k=="jab":e.delay=e.dur

func in_range(a,b):
	var k=a.move
	var kit=arts if a==p else other_arts
	var reach=MOVES[k][3]
	if kit and kit.attack!="" and k=="skill":reach=5.6
	if a.model.id==17 and a.aerial_cast and k=="skill":reach=7.4
	if a.model.id>=15 and k=="super":reach=10.
	if absf(b.x-a.x)>reach:return false
	if k in ["skill","super","doom","tide","reap"]:return true
	var ceiling=.78
	if k=="sweep":ceiling=.14
	if k=="knee":ceiling=.18
	if k=="uppercut":ceiling=1.32
	return b.model.position.y<=ceiling

func collide(a,b):
	var k=a.move
	var human=a==p or g.versus
	var kit=arts if a==p or not g.versus else other_arts
	var defense=other_arts if a==p else arts
	var actor_id=a.model.id
	if b.move=="tumble" or k not in MOVES or a.hit or a.t<a.start or a.t>a.start+a.live:return
	var m=MOVES[k]
	var special=k in ["super","skill"]
	var seal=k in ["doom","tide","reap"]
	var gap=absf(b.x-a.x)
	if not in_range(a,b):return
	a.hit=true
	var defend=b.guard
	if seal:
		g.beam(a,b,-1,true)
		if (k=="tide" and defend) or (k=="doom" and b.inv>0 and b.move=="dodge") or (k=="reap" and defend and b.guard_time<=.38):
			note("REVERSAL   •   STRIKE NOW",Color("8dfce8"),1.35)
			b.counter=1.55
			b.mp=minf(100,b.mp+30)
			a.hurt(1.42)
			g.stats.parries+=1
			g.sound("block")
			bound=3.2
			return
		defend=false
	elif b.inv>0:
		if b==p or g.versus:
			note("EVADE")
			b.mp=minf(100,b.mp+9)
			g.stats.dodges+=1
		return
	if k=="knee" and defend:
		defend=false
		note("GUARD BREAK")
	if (b==p or g.versus) and defend and b.guard_time<.18:
		b.counter=1.1
		b.mp=minf(100,b.mp+17.)
		a.hurt(.91)
		g.stats.parries+=1
		note("PERFECT GUARD")
		g.sound("block")
		g.impact(b.model.position+Vector3.UP*1.5,Color("86eaff"),.52)
		hold=.058
		return
	var heavy=k in ["smash","kick","wheel","skill","super","uppercut","push","hammer"]
	if (human and kit.attack!="" and actor_id in [2,7,10]) or k in ["smash","super"] or ((b==e or g.versus) and heavy and b.guard_time>.27):
		if defend:note("GUARD BREAK")
		defend=false
	if special:g.beam(a,b,a.model.id,k=="super")
	var dmg=m[4]
	var extra=human and kit.attack!=""
	if actor_id>=15 and not defend:
		if actor_id==16:
			if b.scorch>0. and k=="super":dmg+=12.
			if human and kit.effect>0. and k in MOLTEN_PUNCHES:dmg+=6.
		if actor_id==17 and a.aerial_cast:dmg+=12.
		if actor_id==18 and (extra or k=="super"):dmg+=10.*b.paint
	if human:
		if not g.versus:dmg*=1.+.035*g.data.gear[1]+g.mastery(actor_id)*.023+(.055 if g.data.vote==2 else 0.)
		if k=="skill" and kit.attack=="":
			g.stats.skills+=1
			freeze=0.
			if not g.versus:dmg*=1.+g.data.gear[2]*.06
			match actor_id:
				1,8,10:dmg+=12. if gap<2. else -7.
				2,7,13:dmg+=11. if gap>2. else 3.
		if k=="super":
			if not g.versus and g.data.far>=36:dmg*=1.5
			g.slow=.42
			hold=.12
		if boss and rule==8 and repeat>=1:devour()
		if armor>0:
			if heavy:armor-=1
			dmg*=.52
			if armor==0:note("ARMOR SHATTERED")
		if boss and rule==8 and repeat>=1:dmg*=.23
		if g.mid==44 and boss and bound<=0:
			dmg*=.18
			e.hp=maxf(1.,e.hp)
			if e.hp<=dmg:dmg=max(0.,e.hp-1.)
		if a.counter>0.:
			dmg*=1.84
			a.counter=0
			g.stats.counters+=1
			note("COUNTER",Color("a9ffdf"))
		if not special:a.mp=minf(100.,a.mp+(5. if defend else 10.))
	else:
		dmg*=[.58,.81,1.,1.24][rank]*(1.+.011*level)
		if boss and rule==1 and not defend:e.hp=minf(e.cap,e.hp+dmg*.62)
		p.mp=minf(100.,p.mp+(6. if defend else 9.))
	if defense and not seal and not defend:
		dmg=defense.absorb(dmg)
		if dmg<=0:return
	if g.versus:b.mp=minf(100.,b.mp+(6. if defend else 9.))
	if defend:dmg*=.105
	else:
		if human and k=="skill" and kit.attack=="":
			match actor_id:
				0:b.scorch=2.6
				14:b.delay=1.5
				5,6,11:a.inv=.67
				9,12:a.hp=minf(a.cap,a.hp+12.)
		a.combo+=1
		a.chain=.86
		a.last=k
		b.combo=0
		b.chain=0.
		if defense:defense.trail=""
		if a==p:
			hits+=1
			g.stats.best=maxi(g.stats.best,a.combo)
			g.stats.hits+=1
			if k=="sweep":g.stats.sweeps+=1
			if heavy:g.stats.heavy+=1
			if boss and rule==2 and hits%3==0:e.delay=.01
		else:
			p.combo=0
			g.stats.hurt+=roundi(dmg)
	var unstoppable=b.move in ["tide","doom","reap","super"] or (not g.versus and b==e and (armor>0 or (b.move=="smash" and personality==2)))
	if not defend and not unstoppable:
		b.hurt(.238 if not heavy else .39)
		if human and k=="skill" and actor_id==14:b.hurt(1.38)
		if human and a.combo>=4 and not b.hp<=dmg:
			b.inv=.66
			b.delay=.0
			b.velocity=-b.facing*4.
			b.hurt(.22)
			a.combo=0
			a.chain=0
			if boss and rule==2:next_spell=elapsed+.22
	if human and not defend:
		kit.contact(k)
		if g.mid!=44 or not boss or bound>0:dmg=kit.damage(dmg)
	b.hp=maxf(1. if g.practice else 0.,b.hp-dmg)
	var special_route=human and (kit.attack!="" or kit.next_combo)
	var snared=human and actor_id==3 and kit.attack!=""
	var caught=snared or (special_route and actor_id in [8,12])
	if actor_id==3 and k=="skill" and not (snared or defend or unstoppable) and b.hp>0. and b.move=="hurt" and b.inv<=0.:
		b.stasis=1.22
		b.t=b.dur-.01
		b.velocity=0.
		b.yspeed=0.
		b.input=""
		g.power_fx.dial(g,b.model,1.22,false,b)
		note("STILL HOUR",a.model.lum,1.12)
	var gravity=actor_id==4 and special and not (defend or unstoppable) and b.inv<=0.
	var stopped=b.stasis>0.
	var launch=(k in ["super","smash","uppercut"] or (special_route and (kit.next_combo or actor_id in [2,5,8,13])))
	var ko=b.hp<=0
	var fall=ko or (launch and not (defend or unstoppable or (special_route and actor_id in [1,12,14])))
	var force=clampf(1.57+m[5]*6.,2.,5.6)
	if defend or unstoppable:force*=.29
	if fall:force=5.8 if ko else 4.55
	if b==e and boss:force*=.84
	if not ko and not defend and not unstoppable and (gravity or caught or stopped):
		force=0.
		if snared:
			b.velocity=-a.facing*maxf(0.,gap-1.05)*5.8
			b.hurt(.56)
		else:b.velocity=0.
	elif not unstoppable or ko:b.velocity=0.
	b.impulse=a.facing*force
	b.force=clampf(force*.34,.12,1.34)
	b.since_hit=0.
	b.side=-1. if k in ["cross","wheel","sweep"] else 1.
	if fall:
		b.yspeed=4.04 if ko else maxf(b.yspeed,4.95 if k=="uppercut" else 3.75)
		b.bounce=true
		if not ko:b.act("tumble",1.02)
	elif not (defend or unstoppable or caught) and k in ["kick","wheel","push"]:
		b.yspeed=maxf(1.44,b.yspeed)
	if gravity:
		g.Nyrix.lift(g,b,k=="super")
		if k=="skill" and not ko:
			b.hurt(.84)
			b.yspeed=5.45
			b.bounce=false
	if actor_id>=15 and not (defend or unstoppable):
		quartet_hit(a,b,kit if human else null,extra,ko)
	if not defend and actor_id==3 and (k=="super" or (special_route and not snared)):
		g.power_fx.sand(g,b.model,.78)
	if not defend:b.model.blink=.56 if heavy else .28
	b.animate(0.)
	if not defend and not special and not seal:a.velocity=a.facing*(1.22 if gap>1.1 else .49)
	var pause=.035 if defend else (.11 if fall else (.085 if heavy else .059))
	if a.quick and not fall:pause=.024 if defend else (.049 if heavy else .032)
	hold=maxf(hold,pause)
	g.sound("block" if defend else ("crash" if heavy else "jab"),0. if defend else 2.)
	if g.data.motion and not g.test:
		g.rumble(b==e,defend,heavy or ko)
	var height={"sweep":.58,"knee":1.05,"push":1.13,"uppercut":1.64,"hammer":1.68}.get(k,1.48)
	g.impact(b.model.position+Vector3(-a.facing*.22,height,.12),Color("8bdfff") if defend else a.model.lum,.48 if defend else (1.25 if heavy else .79))
	if b.hp<=0:
		end=true
		b.act("down",.95)
		a.act("win",2.1)
		g.sound("break")
		g.slow=.28
		hold=.11
		g.stats.time+=elapsed
	if gravity and k=="super":
		b.slam=true
		b.yspeed=7.1
		b.impulse=a.facing*1.08
		b.bounce=true

# Resolve each power only after dodge, guard, armor and damage checks.
func quartet_hit(a,b,kit,extra,ko):
	var signature=a.move=="skill" and not extra
	var ultimate=a.move=="super"
	var primary=kit and kit.next_combo
	var alternate=kit and kit.alternate
	var melee=a.move not in ["skill","super"]
	var empowered=melee and kit and kit.effect>0.
	var open=not ko and b.inv<=0.
	match a.model.id:
		15:
			if open and (signature or primary or ultimate):
				var sealed=b.silence>0.
				b.silence=maxf(b.silence,4. if ultimate else 2.4)
				if not sealed:g.Quartet.seal(g,b)
			if extra and b.silence>0.:
				b.silence=0.
				var gain=minf(18.,100.-a.mp)
				a.mp+=gain
				note("SEAL BROKEN   +%d FOCUS"%roundi(gain),a.model.lum)
			if primary or alternate:g.Quartet.mirror(g,a,b,false)
		16:
			# A clean fourth hit grants escape immunity for subsequent attacks.
			# Keep the escape movement and let this hit place its pool or burn.
			if extra:
				if not ko:
					a.pool_x=b.x
					a.pool_left=3.6
					if open:b.impulse=a.facing*.83
					g.Quartet.pool(g,a,LAVA_RADIUS)
				g.Quartet.erupt(g,b.x,.56)
			elif ultimate or signature or primary or alternate:
				if ultimate and b.scorch>0.:note("CALDERA   +12",a.model.lum)
				g.Quartet.erupt(g,b.x,1.51 if ultimate else (1. if signature else .78))
				if open:
					b.yspeed=6.65 if ultimate else 5.1
					b.impulse=a.facing*(2.86 if ultimate else .94)
					if signature:b.hurt(.71)
				if not ko:b.scorch=maxf(b.scorch,3.)
			elif empowered and a.move in MOLTEN_PUNCHES:
				if not ko:b.scorch=maxf(b.scorch,2.)
				g.Quartet.slag(g,b.model.position+Vector3(-a.facing*.23,1.22,.19),.55)
		17:
			if primary or alternate:g.Quartet.stars(g,b.model.position+Vector3.UP)
			if primary and not ko:a.yspeed=5.65
			if signature:a.impulse=-a.facing*3.65
			if extra and open:
				b.yspeed=3.45
				b.hurt(.53)
				b.impulse=a.facing*1.25
			if a.aerial_cast and not melee:
				note("AERIAL HIT   +12",a.model.lum)
				a.flight=0.
		18:
			var burst=extra or ultimate
			var layers=b.paint
			if burst:
				if layers>0:note("PAINT BURST   +%d"%(layers*10),Color("ffd14c"))
				b.paint=0
				b.dry=0.
			elif open and (signature or primary or empowered):
				b.paint=mini(3,b.paint+(2 if signature or primary else 1))
				b.dry=7.
				if layers==0:g.Quartet.tags(g,b)
			if burst or signature or primary or alternate or empowered:
				g.Quartet.splash(g,b,burst,layers)

func devour():
	note("MIRROR   •   VARY YOUR ATTACK")

func run(dt,c,second=null):
	if countdown>0:
		countdown=maxf(0.,countdown-dt)
		p.animate(dt)
		e.animate(dt)
		if countdown==0.:g.sound("gong",-3)
		return
	if hold>0:
		hold-=dt
		return
	elapsed+=dt
	cue_time-=dt
	tag-=dt
	bound-=dt
	freeze-=dt
	if end:
		last_beat+=dt
		for a in [p,e]:
			a.t+=dt
			a.since_hit+=dt
			a.speed=0.
			motion(a,dt)
			a.animate(dt)
		if last_beat>1.47:g.finish_bout(e.hp<=0)
		return
	if timer>0 and elapsed>timer:
		p.hp=0
		p.act("down",1.)
		e.act("win",1.)
		end=true
		return
	if not g.versus and (g.mid==42 or (g.mid==44 and boss)):
		limit=maxf(2.28,limit-dt*.052)
	if not g.versus and elapsed>=next_hazard and (boss and rule in [3,7] or g.mid in [18,31,42,44] or round_id==5 or g.sets>0):
		next_hazard=elapsed+6.1
		hazard=1.55
		ground_x=p.x
		g.sound("rise")
	if hazard>0.:
		hazard-=dt
		if hazard<=0:
			for f in [p,e]:
				if abs(f.x-ground_x)<.84 and f.inv<=0 and f.model.position.y<.17:
					f.hp=maxf(1,f.hp-17.)
					f.model.blink=.6
			g.impact(Vector3(ground_x,.31,0),Color("ff5328"),1.34)
			g.sound("burst")
	if boss and elapsed>next_effect:
		if rule==0:armor=2
		if rule==4:
			e.hp=minf(e.cap,e.hp+27)
			note("REGENERATION")
			e.hurt(.68)
		if rule==5:freeze=4.
		next_effect=elapsed+11.
	for f in [p,e]:f.update(dt)
	if g.practice:
		for f in [p,e]:
			if f.since_hit>2. and f.scorch<=0:f.hp=f.cap
		if p.ready() and p.cooldown<=0:p.mp=100.
	arts.tick(dt)
	if g.versus:other_arts.tick(dt)
	player(c,p,arts)
	if g.versus:player(second,e,other_arts)
	else:ai(dt)
	for f in [p,e]:
		motion(f,dt)
	if e.x-p.x<.91:
		var mid=(p.x+e.x)*.5
		p.x=mid-.455
		e.x=mid+.455
	p.x=clampf(p.x,-limit,limit-.91)
	e.x=clampf(e.x,-limit+.91,limit)
	lava_tick(p,e,dt)
	lava_tick(e,p,dt)
	p.animate(dt)
	e.animate(dt)
	if g.versus and incoming(p,e) and incoming(e,p):
		for f in [p,e]:
			f.hurt(.21)
			f.impulse=-f.facing*2.2
			f.mp=minf(100.,f.mp+6)
		hold=.078
		g.sound("block")
		note("CLASH")
		g.impact((p.model.position+e.model.position)*.5+Vector3.UP*1.33,Color("fcd893"),.8)
	else:
		collide(p,e)
		if not end:collide(e,p)
	warning=""
	if e.move in ["doom","reap","tide"] and e.t<e.start:
		warning={"doom":"DODGE","tide":"HOLD GUARD","reap":"PARRY"}[e.move]
	elif not g.versus and e.move=="smash" and e.t<e.start:warning="DODGE"


# The pool belongs to its caster and stays at the impact point, even in mirror matches.
func lava_tick(owner,target,dt):
	if owner.pool_left<=0.:return
	var burn=minf(dt,owner.pool_left)
	owner.pool_left=maxf(0.,owner.pool_left-dt)
	if target.inv>0. or target.flight>0. or target.model.position.y>.115 or absf(target.x-owner.pool_x)>LAVA_RADIUS:return
	target.hp=maxf(minf(1.,target.hp),target.hp-burn*9.)
	target.scorch=maxf(target.scorch,.58)
	target.since_hit=0.

func motion(f,dt):
	if f.stasis>0.:return
	if f.flight>0.:
		f.model.position.y=move_toward(f.model.position.y,.98+.045*sin(elapsed*6.),dt*5.6)
		f.yspeed=0.
	var drag=2.26 if f.model.position.y>.02 or f.yspeed>1.7 else 6.05
	var decay=exp(-drag*dt)
	f.x+=dt*(f.speed+f.velocity)+f.impulse*(1.-decay)/drag
	f.impulse*=decay
	f.velocity*=exp(-5.8*dt)
	if absf(f.x)>limit:
		f.x=clampf(f.x,-limit,limit)
		if f.impulse*signf(f.x)>1.13:
			g.impact(f.model.position+Vector3.UP*.91,Color("fbb968"),.66)
			f.impulse*=-.31
	if f.slam and f.yspeed<2. and f.yspeed>0.:f.yspeed=-9.5
	f.model.position.y=maxf(0.,f.model.position.y+f.yspeed*dt-8.5*dt*dt)
	f.yspeed-=17.*dt
	if f.model.position.y<=0:
		if f.bounce and f.yspeed< -2.:
			if f.slam:
				g.Nyrix.portal(g,f.model.position+Vector3.UP*.045,1.42,.53,false,false)
				g.impact(f.model.position+Vector3.UP*.1,Color("c562ff"),1.54)
				f.slam=false
				g.sound("gong",-2.)
			else:g.impact(f.model.position+Vector3.UP*.08,Color("cba88d"),1.13)
			g.sound("crash",-5.)
			f.yspeed=-f.yspeed*.19
			f.impulse*=.48
			f.bounce=false
		else:f.yspeed=0.

func incoming(a,b):
	return a.move in MOVES and not a.hit and a.t>=a.start and a.t<=a.start+a.live and b.inv<=0 and in_range(a,b)
