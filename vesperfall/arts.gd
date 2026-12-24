extends RefCounted
# Each route ends in a launcher, a status effect or a resource payoff.
const FINISHERS=["Hall of mirrors","Caldera","Meteor shower","Masterpiece"]
const BOOK=[
 ["JJK","Daybreak","Solar rush","Drive forward and ignite","Second sunrise","Restore health over time"],
 ["KJJ","Bell tower","Iron knell","Stun the foe at close range","Monastery vow","Ignore one hit and gain focus"],
 ["JKJ","Storm breaker","Storm dive","Fly through guard and launch","Thunder field","Shock anyone who strikes you"],
 ["JKK","Sands of dusk","Dune snare","Drag a rival close with sand","Backtrack","Rewind 3s and heal up to 45"],
 ["KKJ","Soul drain","Rift kick","Teleport into a flying kick","Orbit blades","3 melee hits gain 7 damage each"],
 ["KJK","Vapor trail","Fade","Disappear into a rising kick","Afterimage","Dodge and charge your finisher"],
 ["JJJ","Final take","Double bill","Two strikes in one cut","Adrenaline","Faster recovery and focus"],
 ["JKJ","Dead center","Sentry bolt","Pierce armor from a distance","Battery swap","Restore 50 focus"],
 ["KKK","Dry dock","Crane lift","Pull and throw the enemy","Hard hat","Reduce incoming damage"],
 ["JKK","Glass crown","Shard fan","Drain life with glass shards","Refraction","Reflect the next attack"],
 ["KJK","Red standard","Ram","Charge and break armor","War cry","Empower heavy strikes"],
 ["KJJ","Twilight","Crescent","Cut low and steal health","Moon veil","Become briefly invincible"],
 ["JJK","Undertow","Grave pull","Drag the enemy into reach","Black tide","Turn damage into health"],
 ["KKJ","High water","Gale shot","Launch at any distance","Safe harbor","Heal and gain a shield"],
 ["JKJ","Lost hour","Stillness","Stop the opponent in time","Rewind","Recover health lost recently"],
 ["KJK","Double bluff","Phantom knives","Break a seal for 18 focus","Decoy","Slip back behind an illusion"],
 ["JJK","Fault line","Lava pool","Burn the ground for 3.6s","Molten fists","Punches burn and hit for +6 for 4s"],
 ["JKJ","Sky dance","Comet dive","Dive in for +12 from the air","Dawn wings","Fly above low strikes for 2.6s"],
 ["KJJ","Graffiti","Color bomb","Detonate paint for +10 each","Wet paint","Melee adds paint for 5s"]]
const BURST=["wheel","smash","wheel","skill","wheel","wheel","jab","skill","smash","skill","smash","sweep","skill","skill","skill","skill","skill","skill","skill"]

# U and P are internal tokens for uppercut and push kick, displayed as chords.
const SECOND=[
	["JKU","Sunrise"],["JJP","Bell ringer"],["KKU","Thunderhead"],
	["KJP","Dust wake"],["JKU","Starfall"],["JJP","Slipstream"],
	["KJU","Curtain call"],["KKP","Recoil"],["JJU","Anchor lift"],
	["KJP","Prism break"],["JKP","Siege line"],["KKU","Rising moon"],
	["JKP","Breakwater"],["JJU","Updraft"],["KJU","Second hand"],
	["KKP","Vanishing act"],["KJU","Magma lift"],["JJP","Moon arc"],["JKU","Wildstyle"]]

static func notation(who,device):
	var keys=["J","K","Space"] if device==-1 else (["1","2","Enter"] if device==-2 else ["X","A","RB"])
	var seq=SECOND[who][0]
	return "%s  %s  %s+%s"%[keys[int(seq[0]=="K")],keys[int(seq[1]=="K")],keys[2],keys[int(seq[2]=="P")]]

var d
var alternate=false
var alternate_hits=0
var id
var trail=""
var last=0.
var attack=""
var cast_a=0.
var cast_b=0.
var effect=0.
var blades=0
var next_combo=false
var display=0.
var regen=0.
var memory=0.
var snapshot=0.
var count=0
var route_hits=0
var p
var e
var past:Array[Vector3]=[]
var sample=0.

func bind(duel,second=false):
	d=weakref(duel)
	p=duel.e if second else duel.p
	e=duel.p if second else duel.e
	id=p.model.id
	snapshot=p.hp
	if id==3:past.append(Vector3(0,p.x,p.hp))

func tick(dt):
	cast_a-=dt
	cast_b-=dt
	effect-=dt
	if effect<=0.:blades=0
	last-=dt
	display-=dt
	if id==3:
		sample-=dt
		if sample<=0.:
			sample+=.05
			var now=d.get_ref().elapsed
			past.append(Vector3(now,p.x,p.hp))
			while past.size()>1 and past[1].x<=now-3.:past.pop_front()
	memory+=dt
	if memory>5.:
		snapshot=p.hp
		memory=0.
	if last<=0:trail=""
	if p.ready() or p.move=="hurt":
		attack=""
		next_combo=false
	if effect>0:
		if id==0:p.hp=minf(p.cap,p.hp+dt*11)
		if id==6:
			p.mp=minf(100,p.mp+dt*7)
			if p.hit:p.t+=dt*.44
		if id==11:p.inv=.11

func use(first):
	var duel=d.get_ref()
	if not duel:return
	p.input=""
	if (cast_a if first else cast_b)>0:
		duel.note("RECHARGING",Color("a8e8ff"),.42)
		return
	var g=duel.g
	var which=BOOK[id][2 if first else 4]
	duel.note(which.to_upper(),p.model.lum,1.22)
	g.sound("rise")
	trail=""
	if first:
		cast_a=5.8
		attack=which
		next_combo=false
		duel.start(p,BURST[id],true)
		if id in [0,2,5,8,10,11]:
			p.velocity=p.facing*clampf((absf(e.x-p.x)-1.)*8.,0.,29.)
			p.inv=p.start+.07
		if id==5:
			p.x=e.x-p.facing*1.13
			p.velocity=0
		if id==2:p.yspeed=3.4
		if id==4:
			var origin=p.model.position
			p.x=clampf(e.x-p.facing*1.08,-duel.limit,duel.limit)
			p.impulse=0.
			p.velocity=0.
			p.model.position.y=0.
			p.yspeed=3.5
			p.inv=p.start+.03
			g.Nyrix.blink(g,origin,p.model.position,p.facing)
		if id==2:g.beam(p,e,id,false)
		g.impact(p.model.position+Vector3.UP*(.12 if id==4 else 1.1),p.model.lum,.64)
		g.stats.skills+=1
	else:
		cast_b=11.
		effect=3.35
		g.impact(p.model.position+Vector3.UP,p.model.lum,.89)
		match id:
			3:
				effect=0.
				var prior=past.front()
				var old=p.hp
				var origin=p.model.position
				p.hp=clampf(prior.z,p.hp,minf(p.cap,p.hp+45.))
				p.x=clampf(minf(prior.y,e.x-.93) if p.facing>0 else maxf(prior.y,e.x+.93),-duel.limit,duel.limit)
				p.model.position.y=0.
				p.velocity=0.
				p.impulse=0.
				p.yspeed=0.
				p.bounce=false
				p.scorch=0.
				p.inv=.24
				p.act("dodge",.24)
				g.power_fx.rewind(g,origin,p.model)
				duel.note("BACKTRACK   +%d HP"%roundi(p.hp-old),p.model.lum,1.)
			4:
				effect=7.
				blades=3
				g.Nyrix.orbit(g,self)
			5:
				p.inv=1.1
				p.mp=minf(100,p.mp+34)
			7:p.mp=minf(100,p.mp+50)
			11:effect=1.65
			13:p.hp=minf(p.cap,p.hp+21)
			14:p.hp=minf(p.cap,maxf(snapshot,p.hp)+13)
			15:
				effect=.66
				p.velocity=-p.facing*8.2
				p.impulse=0.
				p.inv=maxf(p.inv,.46)
				p.act("dodge",.26)
			16:effect=4.
			17:
				effect=2.6
				p.flight=effect
				p.bounce=false
				p.guard=false
			18:effect=5.
		if id>=15:g.Quartet.ward(g,self)

func contact(key):
	next_combo=false
	alternate=false
	if attack!="" or key not in ["jab","cross","smash","kick","wheel","uppercut","push"]:
		trail=""
		return
	var combo_key={"uppercut":"U","push":"P"}.get(key,"J" if key in ["jab","cross","smash"] else "K")
	trail=(trail+combo_key).right(3)
	last=1.06
	alternate=trail==SECOND[id][0]
	next_combo=trail==BOOK[id][0]
	if combo_key in ["U","P"]:trail=""
	if alternate or next_combo:
		if alternate:alternate_hits+=1
		else:route_hits+=1
		display=1.51
		trail=""
		var duel=d.get_ref()
		duel.g.sound("burst",-1)
		duel.g.impact(e.model.position+Vector3.UP*1.36,p.model.lum,1.2)
		var bonus=mini(20,maxi(0,100-int(p.mp)))
		var label=SECOND[id][1].to_upper() if alternate else BOOK[id][1].to_upper()
		if alternate and bonus>0:label+="   +%d FOCUS"%bonus
		duel.note(label,Color("ffda7e"),1.44)

func damage(raw):
	# Called only for a clean hit, after guard, dodge and reversal checks.
	if id==4 and blades>0 and attack=="" and p.move not in ["skill","super"]:
		raw+=7.
		blades-=1
	if effect>0 and id==10:raw*=1.55
	if alternate:
		p.mp=minf(100.,p.mp+20.)
		return raw+8.
	if not next_combo and attack=="":return raw
	var duel=d.get_ref()
	var g=duel.g
	if next_combo:
		p.mp=minf(100,p.mp+13.)
		raw+=18.+id%4*2.
		g.slow=.13
	else:raw+=17.
	match id:
		0:e.scorch=4.
		3:
			if next_combo:raw+=8.
		1,14:
			if not e.move in ["doom","tide","reap"]:e.hurt(1.13)
		2,5,13:e.yspeed=4.2
		4:
			if next_combo:
				var drain=minf(15.,minf(e.mp,100.-p.mp))
				e.mp-=drain
				p.mp+=drain
				if drain>0:duel.note("SOUL DRAIN   +%d FOCUS"%int(drain),p.model.lum,1.28)
			elif attack!="":e.yspeed=3.8
		6:
			raw*=1.49
			g.impact(e.model.position+Vector3.UP*.78,p.model.lum,.78)
		7,10:
			duel.armor=0
			raw+=8.
		8,12:
			e.x=p.x+p.facing*1.14
			e.velocity=0
			e.yspeed=3.7 if id==8 else 0.
		9,11:p.hp=minf(p.cap,p.hp+raw*.38)
	return raw

func absorb(raw):
	if effect<=0:return raw
	var duel=d.get_ref()
	var g=duel.g
	if id in [1,2,9,13]:
		effect=0.
		g.sound("block")
		duel.note("REVERSAL   /   "+BOOK[id][4].to_upper(),Color("acecff"),1.26)
		p.counter=1.26
		g.impact(p.model.position+Vector3.UP,p.model.lum,1.)
		if id==1:p.mp=minf(100,p.mp+27)
		if id==2:
			g.beam(p,e,id,true)
			e.hurt(.91)
			e.hp=maxf(1,e.hp-24)
		if id==9:e.hp=maxf(1,e.hp-raw*1.28)
		return 0.
	if id==8:return raw*.31
	if id==12:
		p.hp=minf(p.cap,p.hp+raw*.7)
		return 0.
	return raw
