extends Control
const GOLD=Color("efc880")
const PALE=Color("faf2df")
const MUTE=Color("c9c5c1")
const DIM=Color("95754c")
const DARK=Color("0b0e15")
const RED=Color("fc7353")
const CYAN=Color("80f1e3")
const INK=Color(.014,.019,.031,.86)
const FONT=Color("ffedd1")
const CLEAR=Color(.024,.031,.052,0.)
var g
var serif
var sans
var bold
var target=[]
var arrow=[]
var grad
var vertical
var suppressed=false
var promo=""

func _ready():
	serif=SystemFont.new()
	serif.font_names=["Georgia","Constantia","Times New Roman"]
	sans=SystemFont.new()
	sans.font_names=["Bahnschrift","Segoe UI","Arial"]
	bold=SystemFont.new()
	bold.font_names=sans.font_names
	bold.font_weight=700
	var mark=Gradient.new()
	mark.offsets=PackedFloat32Array([0.,.37,.72,1.])
	mark.colors=PackedColorArray([Color(.012,.015,.027,.995),Color(.011,.014,.022,.963),Color(.016,.021,.03,.65),CLEAR])
	grad=GradientTexture1D.new()
	grad.gradient=mark
	vertical=GradientTexture2D.new()
	vertical.gradient=mark
	vertical.fill_to=Vector2.DOWN

func rect(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),c)

func ln(x,y,x2,y2,c=GOLD,w=1.):
	draw_line(Vector2(x,y),Vector2(x2,y2),c,w,true)

func diamond(x,y,r,color=GOLD,solid=false):
	var v=PackedVector2Array([Vector2(x-r,y),Vector2(x,y-r),Vector2(x+r,y),Vector2(x,y+r),Vector2(x-r,y)])
	if solid:draw_colored_polygon(v,color)
	else:draw_polyline(v,color,1.5,true)

func txt(s,x,y,sz=22,c=PALE,font=null,h=0,cap=1500,shadow=true):
	if not font:font=sans
	s=str(s)
	var w=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	if w>cap:
		sz=maxi(12,int(sz*cap/w))
		w=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	var v=Vector2(round(x-w*h*.5),round(y))
	if shadow:draw_string(font,v+Vector2(1,2),s,0,-1,sz,Color(.01,.01,.02,.88))
	draw_string(font,v,s,0,-1,sz,c)

func toptxt(s,y,sz=22,c=GOLD,font=null,cap=1400):
	txt(s,800,y,sz,c,font,1,cap)

func mist(w=1040):
	draw_texture_rect(grad,Rect2(0,0,w,900),false)

func banner(y,h=48,w=680):
	rect(800-w*.5,y,w,h,INK)
	ln(800-w*.44,y,800+w*.44,y,DIM)
	diamond(800-w*.44,y,3,GOLD,true)
	diamond(800+w*.44,y,3,GOLD,true)

func dial(x,y,r):
	for k in [1.,.84]:
		draw_arc(Vector2(x,y),r*k,0,TAU,66,GOLD,1.4,true)
	for j in 12:
		var d=Vector2.from_angle(j*PI/6.)
		draw_line(Vector2(x,y)+d*r*.77,Vector2(x,y)+d*r*.96,GOLD,1.4,true)
	diamond(x,y,r*.62,GOLD)
	diamond(x,y,r*.27,GOLD,true)
	ln(x,y-r*1.27,x,y+r*1.27,GOLD,1.5)

func item_list(x,y,width,space=57,sz=29):
	var opts=g.options()
	for j in opts.size():
		var v=y+j*space
		var active=g.sel==j
		var name=opts[j]
		var locked=false
		if g.menu=="missions" and j<3:
			var n=g.page*3+j
			locked=n>g.data.far
			name="0%d     "%(j+1)+name
			if locked:name+="    /    LOCKED"
			elif g.data.best.has(str(n)):name+="    /    "+g.GRADES[g.data.best[str(n)]]
		var area=Rect2(x-29,v-36,width+34,space-3)
		target.append(area)
		if active:
			var p=PackedVector2Array([area.position,area.position+Vector2(area.size.x,0),area.end-Vector2(24,0),area.position+Vector2(0,area.size.y)])
			draw_colored_polygon(p,Color(.85,.55,.19,.17))
			ln(x-27,v-36,x+width+3,v-36,Color(.89,.66,.36,.38))
			ln(x-27,area.end.y,x+width-20,area.end.y,Color(.89,.66,.36,.25))
			diamond(x-26,area.get_center().y,8,GOLD,true)
			diamond(x-26,area.get_center().y,13,GOLD)
		txt(name,x,v,sz,GOLD if active else (MUTE.darkened(.21) if locked else PALE),bold if active else sans,0,width-26)
		if active and ((g.menu=="settings" and j<6) or (g.menu=="local" and j in [1,2,3,4,5])):txt("‹   ›",x+width-43,v,30,GOLD)

func click(pos,do_click):
	for i in arrow.size():
		if arrow[i].has_point(pos):
			if do_click:g.adjust(-1 if i==0 else 1)
			return
	for j in target.size():
		if target[j].has_point(pos):
			g.sel=j
			if do_click:g.choose()
			return

func page_control(x,y,count,index):
	var text="%02d   /   %02d"%[index+1,count]
	txt(text,x+94,y,19,GOLD,bold,1)
	for edge in [0,1]:
		var q=x+188*edge
		arrow.append(Rect2(q-21,y-29,42,42))
		diamond(q,y-8,19,DIM)
		txt("‹" if edge==0 else "›",q,y,27,PALE,bold,1)

func footer(t=""):
	var guide=("D-PAD    Navigate      A    Select      B    Back" if g.joy else "↑ ↓   Navigate        Enter   Select        Esc   Back")
	txt(guide if t=="" else t,94,849,19,MUTE)
	if g.error_save:txt("SAVE FAILED  /  CHECK DISK",1500,849,18,RED,bold,2)

func title():
	mist(952)
	draw_texture_rect(vertical,Rect2(0,0,1600,134),false,Color(1,1,1,.55))
	ln(94,130,295,130,DIM)
	ln(377,130,578,130,DIM)
	dial(336,130,28)
	txt("GILTKNELL",80,248,96,PALE,serif,0,634)
	txt("T H E    L A S T    M I N U T E",97,299,23,GOLD,bold)
	item_list(121,365,386,46,27)
	footer("D-PAD    Navigate       A    Select" if g.joy else "↑ ↓   Navigate        Enter   Select        F11   Full screen")
	txt("C H R O N I C L E     /     %02d   OF   45"%g.data.far,1505,846,17,PALE,bold,2)

func controls():
	rect(0,0,1600,900,Color(.01,.016,.03,.95))
	txt("How to fight",92,124,59,PALE,serif)
	txt("K E Y B O A R D     /     C O N T R O L L E R",1500,113,18,GOLD,bold,2)
	ln(95,163,1500,163,DIM)
	var guides=[
		["A  D    /    Stick","Close the gap or retreat"],
		["J    /    X","Punch • chain J, J, J for a smash"],
		["K    /    A","Kick • J, J, K for a wheel kick"],
		["S + J   /   Down + X","Break a guard with a heavy hit"],
		["S + K   /   Down + A","Sweep • jump to clear a sweep"],
		["W    /    Stick up","Jump • kick in the air"],
		["L    /    B","Signature attack • 30 focus"],
		["U    /    Y","Finisher • 100 focus"],
		["Space    /    RB","Guard • tap on impact to parry"],
		["Shift    /    LB","Dodge with a direction"],
		["Q    /    View","Ally strike in team missions"],
		["WASD    /    Stick","Explore • hold guard to sprint"],
		["E    /    A","Use a nearby marked object"],
		["Esc    /    Menu","Pause or go back"]]
	for j in guides.size():
		var x=96+(j/7)*738
		var y=228+j%7*56
		txt(guides[j][0],x,y,23,GOLD,bold,0,205)
		txt(guides[j][1],x+226,y,22,PALE,sans,0,433)
	txt("Guard + punch, kick or skill for an uppercut, push kick or clinch knee. Jump and punch for a hammerfist.",95,627,22,CYAN)
	txt("Extra powers     I and O   /   LT and RT or click the sticks. Pause for both combos and the full move list.",95,668,22,CYAN)
	txt("Shared keyboard P2     Arrows move and jump     1–6 attack     Enter guards     Backspace dodges" if g.versus else "In the districts, follow the numbers for locks. Purple rings hold lost names. Cyan rings open optional duels.",95,706,22,MUTE)
	item_list(121,804,292)

func menu():
	if g.menu=="local":
		local_select()
		return
	if g.menu=="moves":move_list();return
	if g.menu=="controls":controls();return
	if g.menu in ["pause","settings"]:rect(0,0,1600,900,Color(.015,.018,.032,.58))
	mist(1205)
	var i=g.roster()[g.idx%g.roster().size()]
	var name=g.Actor.NAMES[i]
	var head={"pause":"Paused","settings":"Settings","missions":"Mission select","picker":"Select a fighter","arcade":"Training" if g.practice else "Quick fight","forge":"Armory"}[g.menu]
	txt("G I L T K N E L L     /     T H E   L A S T   M I N U T E",94,97,18,GOLD,bold)
	txt(head,90,188,68,PALE,serif)
	ln(93,228,692,228,DIM)
	match g.menu:
		"missions":
			page_control(121,301,15,g.page)
			txt("C H A P T E R    %02d"%(g.page+1),396,301,19,GOLD,bold)
			txt(g.chapters[g.page],94,386,43,PALE,serif,0,765)
			item_list(122,493,680,68,26)
			txt("←  →    Change chapter          ◆    %d / 45 lost names"%g.data.relics.size(),94,777,22,GOLD)
		"forge","picker","arcade":
			page_control(121,294,g.roster().size(),g.idx)
			txt("←  →    Change opponent" if g.menu=="arcade" and g.sel==1 else "←  →    Change fighter",405,294,20,MUTE)
			txt(name,92,385,58,PALE,serif)
			txt("LV  %02d      /      %s"%[1+g.mastery(i),g.Actor.SKILLS[i].to_upper()],95,433,22,GOLD,bold)
			if g.menu=="forge":
				txt("%d  BRASS"%g.data.coins,664,432,22,GOLD,bold,2)
				item_list(123,517,493,52,25)
				var info="Armor variants at levels 2 and 4"
				if g.sel in [1,2,3]:
					info=["+16 vitality","+3.5% damage","+6% special damage"][g.sel-1]+"     /     "+str(3+g.data.gear[g.sel-1]*2)+" brass"
				txt(info,94,785,22,CYAN)
			else:
				txt("I   "+preload("res://arts.gd").BOOK[i][2]+"       O   "+preload("res://arts.gd").BOOK[i][4]+"       "+preload("res://arts.gd").BOOK[i][0]+"   "+preload("res://arts.gd").BOOK[i][1],95,503,21,MUTE)
				item_list(121,626,423)
		"pause":
			if g.versus:
				txt(g.Actor.NAMES[g.local_ids[0]]+"     /     "+g.Actor.NAMES[g.local_ids[1]],94,298,35,PALE,serif)
				txt("P1    "+g.devices.label(g.devices.pair[0])+"         P2    "+g.devices.label(g.devices.pair[1]),95,351,22,CYAN)
			elif g.practice:txt("TRAINING     /     "+g.Actor.NAMES[g.hero.id],94,316,28,CYAN,bold)
			else:
				txt(g.row[1],94,304,35,PALE,serif)
				txt(g.CHALLENGES[1 if g.mid==37 else g.mid%6]+"   /   "+("DONE" if g.challenge() else "OPTIONAL"),95,364,22,CYAN)
			item_list(121,435,475,53,27)
		"settings":
			item_list(121,312,550,57,25)
			txt("Changes save automatically. Match length applies to the campaign.",93,757,21,GOLD)
	footer()

func gauge(d,left):
	var f=d.p if left else d.e
	var x=90 if left else 882
	var end=x+628
	var color=Color("e9ba65") if left else Color("e45b46")
	var name=g.Actor.NAMES[g.hero.id] if left else d.title
	if g.versus:name=("P1   "+name if left else name+"   P2")
	txt(name.to_upper(),x if left else end,70,31,PALE,serif,0 if left else 2,470)
	txt("%d / %d"%[ceili(f.hp),int(f.cap)],end if left else x,69,19,MUTE,bold,2 if left else 0)
	rect(x,85,628,22,INK)
	var w=624*clampf(f.hp/f.cap,0,1)
	if w>0:
		var start=x+2 if left else end-2-w
		rect(start,87,w,18,color)
		rect(start,87,w,5,color.lightened(.32))
	ln(x,82,end,82,GOLD)
	ln(x,110,end,110,DIM)
	diamond(x if left else end,96,14,GOLD)
	diamond(x if left else end,96,8,color,true)
	for j in 2 if g.long_match() else 1:
		diamond((end-j*26-8) if left else (x+j*26+8),128,6,GOLD,j<(g.sets if left else g.lost_sets))
	var kit=d.arts if left else d.other_arts
	if not d.end and (left or g.versus or not d.boss):
		var statuses=[]
		if f.silence>0.:statuses.append("SEALED  %ds"%ceili(f.silence))
		if f.scorch>0.:statuses.append("BURNING  %ds"%ceili(f.scorch))
		if f.pool_left>0.:statuses.append("LAVA  %ds"%ceili(f.pool_left))
		if f.paint>0:statuses.append("PAINT  %d/3  %ds"%[f.paint,ceili(f.dry)])
		if f.flight>0.:statuses.append("FLIGHT  %ds"%ceili(f.flight))
		if kit and kit.id in [16,18] and kit.effect>0.:statuses.append("%s  %ds"%[kit.BOOK[kit.id][4].to_upper(),ceili(kit.effect)])
		if statuses:txt("    •    ".join(statuses),end if left else x,192,18,GOLD,bold,2 if left else 0,561)
	if kit and kit.blades>0 and not d.end:
		var center=x+504 if left else x+124
		txt("BLADES  %d   /   %ds"%[kit.blades,ceili(kit.effect)],center,165,17,Color("ebbcff"),bold,1)
	if left:
		for j in 10:rect(x+j*24,124,21,7,CYAN if d.p.mp>=(j+1)*10 else Color(.31,.37,.45,.9))
		txt(g.Actor.SKILLS[g.hero.id].to_upper()+"   /   "+str(int(d.p.mp)),x+258,135,17,CYAN,bold)
		if g.team.size()>1:txt("Q    RELAY    "+("READY" if d.tag<=0 else str(ceili(d.tag))),x,165,18,PALE,bold)
	elif g.versus:
		for j in 10:rect(end-j*24-21,124,21,7,CYAN if d.e.mp>=(j+1)*10 else Color(.31,.37,.45,.9))
		txt(str(int(d.e.mp))+"   /   "+g.Actor.SKILLS[g.foe.id].to_upper(),end-258,135,17,CYAN,bold,2)
	elif d.boss:
		var rule=d.RULES[d.rule].to_upper()
		if d.armor>0:rule+="   ×  "+str(int(d.armor))
		txt(rule,end,140,20,GOLD,bold,2)
		txt("Answer the warning, then counter" if g.mid==44 else d.HINTS[d.rule],end,166,18,PALE,sans,2)

func fight():
	var d=g.duel
	draw_texture_rect(vertical,Rect2(0,0,1600,208),false)
	gauge(d,true)
	gauge(d,false)
	draw_circle(Vector2(800,89),50,INK)
	draw_arc(Vector2(800,89),49.,0.,TAU,60,GOLD,2,true)
	diamond(800,89,64,GOLD)
	toptxt(str(ceili(d.timer-d.elapsed)) if d.timer>0 else ("VS" if g.mode=="arcade" else "%02d"%(g.round_id+1)),102,37,PALE,serif)
	if g.versus:
		toptxt("ROUND  "+str(g.sets+g.lost_sets+1),182,18,GOLD,bold)
		if d.countdown>0. or d.elapsed<.42:
			var row=362 if d.countdown>0 else 570
			banner(row,106,420)
			toptxt("READY" if d.countdown>0. else "FIGHT",row+73,59,PALE,serif)
		if not d.end:local_moves(d)
		if d.e.combo>=2:
			txt(str(d.e.combo),1506,345,80,PALE,serif,2)
			txt("H I T S",1502,379,20,RED,bold,2)
	elif g.mode=="arcade":toptxt("TRAINING" if g.practice else "DUEL",182,18,GOLD,bold)
	else:
		var t="WAVE  %d   /   3"%(g.round_id/3+1) if g.round_id<9 else "PHASE  %d   /   3"%(g.round_id-8)
		if g.sidefight:t="SIDE DUEL"
		banner(161,35,225)
		toptxt(t,185,18,PALE,bold)
	if g.clock<1.7 and not d.end and g.mode!="arcade":
		banner(772,46,626)
		toptxt(g.row[2].to_upper()+"     /     ROUND "+str(g.sets+g.lost_sets+1),803,21,PALE,bold,578)
	var style=d.arts
	var kit=style.BOOK[d.style]
	if not d.end and not g.speech.playing and not g.versus:
		var x=67
		var y=793
		var keys=["LS","RS"] if g.joy else ["I","O"]
		if g.clock>1.7 or g.mode=="arcade":
			for j in 2:
				var cd=style.cast_a if j==0 else style.cast_b
				rect(x,y-25,236,35,INK)
				txt(keys[j]+"   "+kit[2+j*2]+("  %ds"%ceili(cd) if cd>0 else ""),x+12,y,19,CYAN if cd<=0 else MUTE,bold,0,214)
				x+=243
			var seq=kit[0].replace("J","X").replace("K","A") if g.joy else kit[0]
			rect(1111,y-25,425,35,INK)
			txt(kit[1].to_upper()+"    /    "+"  ".join(seq.split("")),1319,y,19,GOLD,bold,1,399)
			if g.practice:
				rect(564,y-25,530,35,INK)
				txt(style.SECOND[d.style][1].to_upper()+"    /    "+style.notation(d.style,0 if g.joy else -1),829,y,19,CYAN,bold,1,507)
	if d.p.combo>=2:
		txt(str(d.p.combo),94,345,80,PALE,serif)
		txt("H I T S",98,379,20,GOLD,bold)
	if d.cue_time>0 and d.warning=="":
		txt(d.cue,93,222,21,GOLD if d.cue_tint==Color.WHITE else d.cue_tint,bold,0,535)
	if d.hazard>0:
		var a=g.cam.unproject_position(Vector3(d.ground_x,0,0))
		var b=g.cam.unproject_position(Vector3(d.ground_x+.84,0,0))
		draw_set_transform(a,0,Vector2(1,.235))
		draw_circle(Vector2.ZERO,absf(b.x-a.x),Color(1,.2,.08,.32))
		draw_arc(Vector2.ZERO,absf(b.x-a.x),0.,TAU,64,RED,5,true)
		draw_set_transform(Vector2.ZERO)
		txt("MOVE",a.x,a.y+52,24,RED,bold,1)
	if d.warning!="":
		var f=d.e.t/d.e.start
		banner(625,68,354)
		toptxt(d.warning,669,31,RED if f<.71 else CYAN,bold)
		rect(628,687,344*f,5,GOLD if f<.71 else CYAN)
	elif d.bound>0 and g.mid==44:
		banner(625,52,394)
		toptxt("EXPOSED    /    STRIKE",659,23,CYAN,bold)
	if d.end:
		rect(0,340,1600,136,Color(.006,.008,.016,.64))
		var result="K N O C K O U T" if d.e.hp<=0 else "D E F E A T"
		if g.versus:result="PLAYER %d WINS"%(1 if d.e.hp<=0 else 2)
		toptxt(result,427,58,PALE,serif)
	if g.data.hints or g.practice:
		rect(0,837,1600,63,INK)
		var guide="A D   MOVE       J   PUNCH       K   KICK       L   SKILL       U   FINISHER       SPACE   GUARD       SHIFT   DODGE       ESC   PAUSE"
		if g.joy:guide="STICK   MOVE       X   PUNCH       A   KICK       B   SKILL       Y   FINISHER       RB   GUARD       LB   DODGE       MENU   PAUSE"
		if g.versus:
			for i in 2:txt(brief(i),76+i*1448,875,19,GOLD if i==0 else CYAN,bold,i*2,672)
		elif g.practice:
			txt(("TRAINING    /    " if g.joy else "B    /    ")+["Still","Guard","Spar"][g.spar_mode].to_upper(),80,876,21,CYAN,bold)
			toptxt("Menu    Reset, swap or change opponent behavior" if g.joy else "R    Reset         Tab    Swap         B    Behavior         Esc    Pause",875,20,PALE,bold)
			var keys_hit=style.trail.replace("J","X").replace("K","A") if g.joy else style.trail
			txt("INPUT    "+("  ".join(keys_hit.split("")) if keys_hit!="" else "–"),1519,876,20,GOLD,bold,2)
		elif g.test and g.harness and g.harness.recording:
			txt("P1    /    CODEX",86,877,21,CYAN,bold)
			ln(305,849,305,884,DIM)
			var i=0
			for key in g.harness.buttons:
				var hot=g.clock-key[1]<.25
				rect(346+i*92,847,78,41,GOLD if hot else Color("242531"))
				txt(key[0],385+i*92,875,21,DARK if hot else PALE,bold,1,72,false)
				i+=1
			txt(g.harness.action_name,1516,877,24,GOLD,bold,2,433)
		else:toptxt(guide,875,19,PALE,bold)
	if g.speech.playing:subtitle(756)

func subtitle(y):
	rect(124,y-33,1352,58,INK)
	toptxt(g.speaker.to_upper()+"    /    "+g.line,y+5,23,PALE,sans,1285)

func field():
	var a=g.field
	draw_texture_rect(vertical,Rect2(0,0,1600,205),false)
	txt("DISTRICT   %02d    /    %s"%[a.step+1,g.row[2].to_upper()],70,60,19,GOLD,bold)
	txt(a.flavor,68,113,37,PALE,serif,0,1020)
	txt("%d / 3"%a.cleared.size(),71,157,22,CYAN,bold)
	txt("VITALITY    %d %%"%int(g.health*100),1520,66,19,PALE,bold,2)
	txt(g.CHALLENGES[1 if g.mid==37 else g.mid%6]+"    /    "+("DONE" if g.challenge() else "BONUS"),1520,109,21,GOLD,sans,2)
	for j in a.objects.size():
		if not a.objects[j].visible:continue
		var pos=a.objects[j].position
		var v=g.cam.unproject_position(pos+Vector3.UP*2.13)
		var offscreen=v.x<99 or v.x>1501
		var color=GOLD if a.points[j]<3 else (CYAN if a.points[j]==4 else Color("e7a0ff"))
		var x=clampf(v.x,99,1501)
		var y=clampf(v.y,201,687)
		var w=52 if a.points[j]<3 else 174
		var text=a.labels[j]
		if offscreen and a.points[j]==3:continue
		if offscreen:
			text="‹  "+text if v.x<99 else text+"  ›"
			w+=18
		rect(x-w*.5,y-23,w,37,INK)
		txt(text,x,y+3,20,color,bold,1)
		if not offscreen:diamond(x,y+22,6,color,true)
	if a.ttl>0:
		banner(653,56,664)
		toptxt(a.msg,689,24,PALE,bold)
	elif a.near>=0:
		banner(654,58,462)
		toptxt(("A" if g.joy else "E")+"    /    "+(a.VERBS[a.kind].to_upper() if a.points[a.near]<3 else a.labels[a.near]),691,24,GOLD,bold)
	if g.speech.playing:subtitle(769)
	rect(0,839,1600,61,INK)
	toptxt("WASD    MOVE          SPACE    SPRINT          E    INTERACT          AVOID RED RINGS          ESC    PAUSE" if not g.joy else "STICK    MOVE          RB    SPRINT          A    INTERACT          AVOID RED RINGS          MENU    PAUSE",877,19,PALE,bold)

func film():
	rect(0,0,1600,102,Color.BLACK)
	rect(0,753,1600,147,Color.BLACK)
	var tag="CHAPTER  %02d     /     %s"%[g.chapter+1,g.chapters[g.chapter].to_upper()]
	if g.purpose in ["ending","post"]:tag=["THE GOOD ENDING","THE EVIL ENDING","THE SECRET ENDING"][g.ending]
	txt(tag,72,63,20,GOLD,bold)
	txt("A   Next     RB   Skip" if g.joy else "Enter   Next     Space   Skip",1521,63,18,MUTE,sans,2)
	if g.purpose=="intro" and g.shot==0:
		rect(0,570,1600,183,Color(.009,.014,.023,.62))
		txt("M I S S I O N    %02d     /     %s"%[g.mid%3+1,g.row[2].to_upper()],81,635,21,GOLD,bold)
		txt(g.row[1],76,706,60,PALE,serif)
	toptxt(g.speaker.to_upper(),803,20,GOLD,bold)
	toptxt(g.line,854,28,PALE,sans,1430)

func panels():
	if g.scene=="local_win":
		mist(1100)
		txt("L O C A L     /     V E R S U S",95,121,19,GOLD,bold)
		txt("Player %d wins"%(1+g.winner),89,224,70,PALE,serif)
		ln(94,259,655,259,DIM)
		txt(g.Actor.NAMES[g.local_ids[g.winner]],94,342,46,PALE,serif)
		txt("P1    %d      —      %d    P2"%[g.sets,g.lost_sets],96,410,30,GOLD,bold)
		item_list(122,548,480)
		footer()
		return
	if g.scene in ["round","transition"]:
		rect(0,319,1600,195,INK)
		toptxt("NEXT PHASE" if g.scene=="transition" else "ROUND  %02d"%(1+g.sets+g.lost_sets),399,52,PALE,serif)
		toptxt(g.row[5].to_upper() if g.scene=="transition" else "%d     /     %d"%[g.sets,g.lost_sets],466,29,GOLD,bold)
		return
	if g.scene=="credits":
		rect(0,0,1600,900,Color(.014,.017,.029,.93))
		dial(800,171,49)
		toptxt("GILTKNELL",330,89,PALE,serif)
		toptxt("T H E    L A S T    M I N U T E",386,23,GOLD,bold)
		var pairs=[["THE THIRTEEN","Iona   •   Ferran   •   "+g.Actor.NAMES[2]+"   •   "+g.Actor.NAMES[3]+"   •   "+g.Actor.NAMES[4]+"   •   Nix"],["THE ALLIANCE","Pip   •   Leda   •   Ox   •   Vale   •   Rusk   •   Lune   •   Wick"],["ENGINE   /   SYNTHETIC VOICES","Godot Engine    •    Kokoro"],["FOR THE LOST","Thank you for playing"]]
		var pair=pairs[mini(3,int(g.credits_time/4))]
		toptxt(pair[0],539,20,GOLD,bold)
		toptxt(pair[1],616,34,PALE,serif)
		toptxt("ENTER    /    AFTER THE CREDITS",829,17,MUTE,bold)
		return
	mist(1190)
	txt("C H A P T E R   %02d     /     %s"%[g.chapter+1,g.chapters[g.chapter].to_upper()],92,94,19,GOLD,bold)
	var label={"result":"Chapter complete" if g.mid%3==2 else "Mission complete","defeat":"Defeated","arcade_win":"Victorious","choice":"One minute left","bracket":"The summer games","council":"The deciding vote"}.get(g.scene,"")
	txt(label,87,203,67,PALE,serif,0,864)
	ln(94,242,753,242,DIM)
	match g.scene:
		"result":
			var rank=g.grade
			if g.mid%3==2:
				rank=roundi((g.data.best.get(str(g.mid-1),0)+g.data.best.get(str(g.mid-2),0)+g.grade)/3.)
			diamond(180,388,87,DIM)
			diamond(180,388,80,GOLD)
			txt(g.GRADES[rank],180,417,78,GOLD,serif,1)
			txt(g.row[1],302,352,32,PALE,serif,0,596)
			txt("%d wins     /     %d best chain     /     +%d brass"%[g.stats.wins,g.stats.best,g.prize],304,404,22,MUTE)
			txt(g.earned,304,451,23,CYAN,bold)
			txt("Bonus   "+("complete" if g.challenge() else "missed")+"         Side duel   "+("won" if g.stats.side else "skipped"),94,532,21,GOLD)
			item_list(122,623,453)
		"defeat","arcade_win":
			txt(g.row[2],94,319,34,PALE,serif)
			txt("Dodge heavy hits. Guard just before impact to open a counter.",94,391,22,CYAN)
			item_list(123,527,523)
		"bracket":
			txt("Choose your route for three consecutive duels.",93,306,24,PALE)
			var opts=g.options()
			for i in 2:
				var y=420+i*190
				var selected=i==g.sel
				var tint=GOLD if selected else MUTE
				target.append(Rect2(81,y-64,1344,125))
				rect(81,y-64,1344,125,INK)
				txt(opts[i],121,y+6,26,tint,bold)
				if selected:diamond(94,y-2,9,GOLD,true)
				for j in 3:
					var x=382+j*340
					ln(x-36,y,x-12,y,tint)
					diamond(x-14,y,4,tint,true)
					txt("BOUT  %02d"%(g.round_id+j+1),x,y-16,16,tint,bold)
					txt(g.NAMES[(g.mid+i*7+(g.round_id+j)*4)%g.Actor.NAMES.size()]+"   /   "+g.ROLES[(g.round_id+j+i)%5],x,y+23,23,tint,bold,0,292)
		"choice","council":
			txt("The last current in Merrow can power one district." if g.scene=="council" else "Whose hands will hold the water now?",94,330,27,PALE)
			if g.scene=="choice":txt("Lost names     %02d / 15    •    Unlock a third ending"%g.data.relics.size(),94,393,21,CYAN)
			item_list(123,514,656,72)
	footer()

func _draw():
	target.clear()
	arrow.clear()
	if not g or suppressed:return
	if promo!="":
		artwork()
		return
	if g.menu!="":menu()
	elif g.scene=="title":title()
	elif g.scene=="fight":fight()
	elif g.scene=="field":field()
	elif g.scene=="film":film()
	else:panels()
	if g.toast_t>0.:
		banner(715,60,670)
		toptxt(g.toast,755,23,CYAN,bold)
	if g.veil>.0:rect(0,0,1600,900,Color(.004,.006,.014,minf(.98,g.veil*3.)))

func move_list():
	rect(0,0,1600,900,Color(.01,.016,.03,.93))
	var id=g.foe.id if g.versus and g.move_owner else g.hero.id
	var art=preload("res://arts.gd")
	var book=art.BOOK[id]
	var split=g.versus and g.devices.pair[g.move_owner]==g.devices.ARROWS
	var kb=book[0].replace("J","1").replace("K","2") if split else book[0]
	var pad=book[0].replace("J","X").replace("K","A")
	txt(g.Actor.NAMES[id],91,108,61,PALE,serif)
	txt("M O V E   L I S T",1496,92,21,GOLD,bold,2)
	var rows=[
		[book[1],"  ".join(kb.split("")),"  ".join(pad.split("")),"Land three hits in sequence for a bonus effect"],
		[art.SECOND[id][1],art.notation(id,-2 if split else -1),art.notation(id,0),"Last hit adds 8 damage and up to 20 focus"],
		["Uppercut","Enter + 1" if split else "Space + J","RB + X","Launch a nearby rival or catch a jump"],
		["Push kick","Enter + 2" if split else "Space + K","RB + A","Force the opponent back to make space"],
		["Clinch knee","Enter + 3" if split else "Space + L","RB + B","Beat a guard at close range without spending focus"],
		["Hammerfist","Jump, then 1" if split else "Jump, then J","Jump, then X","Strike from the air and drop toward the opponent"],
		[g.Actor.SKILLS[id],"3" if split else "L","B","Signature attack    •    30 focus"],
		[book[2],"5" if split else "I","LT  /  LS click",book[3]+"    •    6s cooldown"],
		[book[4],"6" if split else "O","RT  /  RS click",book[5]+"    •    11s cooldown"],
		["Finisher","4" if split else "U","Y","Build 100 focus with strikes and guards"]]
	if id==3:
		rows[6][3]="Stop a rival in time    •    30 focus"
		rows[9][0]="Sand double"
		rows[9][3]="Call a sand double to strike    •    100 focus"
	elif id==4:
		rows[0][3]="Steal up to 15 focus on the final hit"
		rows[6][3]="Lift a rival for a follow-up hit    •    30 focus"
		rows[8][3]="3 melee hits gain +7 each in 7s    •    11s cooldown"
		rows[9][0]="Voidfall"
		rows[9][3]="Launch a rival and slam them down    •    100 focus"
	elif id>=15:
		var index=id-15
		rows[0][3]=["Seal their focus attacks for 2.4s","Launch and burn your rival","Leap up to set up an aerial cast","Apply two paint marks for 7s"][index]
		rows[6][3]=["Block skill and finisher for 2.4s","Erupt and burn for 3s","Fire from the air for +12 damage","Apply 2 of 3 possible paint marks"][index]+"    •    30 focus"
		rows[9][0]=art.FINISHERS[index]
		rows[9][3]=["Seal skill and finisher for 4s","Erupt for +12 on burning targets","Rain stars for +12 from the air","Burst all paint for +10 per mark"][index]+"    •    100 focus"
	var columns=[96,447,706,949]
	var headers=["MOVE","P2 KEYS" if split else "KEYBOARD","CONTROLLER","EFFECT"]
	for i in 4:txt(headers[i],columns[i],163,17,MUTE,bold)
	ln(95,181,1500,181,DIM)
	for j in rows.size():
		var y=225+52*j
		if j%2==0:rect(83,y-33,1434,49,Color(.32,.38,.47,.09))
		for i in 4:
			txt(rows[j][i],columns[i],y,[27,22,22,20][i],[PALE,GOLD,CYAN,MUTE][i],[serif,bold,bold,sans][i],0,[333,246,225,550][i])
	txt("Press each button as the previous hit lands. For the second combo, hold guard as you press the last attack.",96,757,21,CYAN)
	item_list(122,835,381)

func artwork():
	var w=size.x
	var h=size.y
	if promo=="clean":return
	if promo=="logo":
		txt("GILTKNELL",w*.5,h*.606,int(w*.164),PALE,serif,1,w*.95,true)
		ln(w*.25,h*.72,w*.75,h*.72,GOLD,3)
		dial(w*.5,h*.275,w*.054)
		return
	if promo=="icon":
		rect(0,0,w,h,DARK)
		dial(w*.5,h*.5,w*.371)
		return
	if w/h<1.55:
		draw_set_transform(Vector2(0,h),PI)
		draw_texture_rect(vertical,Rect2(-w,0,w,h*.48),false)
		draw_set_transform(Vector2.ZERO)
		txt("GILTKNELL",w*.5,h*.892,int(w*.157),PALE,serif,1,w*.944)
		ln(w*.22,h*.932,w*.78,h*.932,GOLD,2)
	else:
		draw_texture_rect(grad,Rect2(0,0,w*.68,h),false)
		dial(w*.29,h*.288,h*.093)
		txt("GILTKNELL",w*.29,h*.631,int(w*.093),PALE,serif,1,w*.535)
		ln(w*.108,h*.728,w*.472,h*.728,GOLD,2)


func brief(i):
	var id=g.devices.pair[i]
	var tag="P%d    /    "%(i+1)
	if id>=0:return tag+g.devices.label(id)+"     X Punch    A Kick    B Skill    Y Finish    RB Guard    LB Dodge"
	if id==g.devices.ARROWS:return tag+"Arrows    1 Punch   2 Kick   3 Skill   4 Finish   Enter Guard   Backspace Dodge"
	return tag+"WASD    J Punch    K Kick    L Skill    U Finish    Space Guard    Shift Dodge"

func local_select():
	mist(1080)
	txt("G I L T K N E L L      /      L O C A L",94,78,18,GOLD,bold)
	txt("2 Players",89,164,66,PALE,serif)
	ln(94,199,670,199,DIM)
	txt("←  →     Change the highlighted option",96,250,22,CYAN,bold)
	item_list(122,320,568,58,26)
	rect(0,722,1600,178,INK)
	for i in 2:
		var x=94+i*727
		var id=g.local_ids[i]
		var origin=g.devices.pair[i]
		var line=preload("res://arts.gd").BOOK[id]
		var seq=line[0]
		if origin>=0:seq=seq.replace("J","X").replace("K","A")
		elif origin==g.devices.ARROWS:seq=seq.replace("J","1").replace("K","2")
		txt("P%d    /    "%(i+1)+g.Actor.NAMES[id].to_upper()+"       "+line[1]+"     "+"  ".join(seq.split("")),x,767,23,GOLD if i==0 else CYAN,bold,0,670)
		txt(brief(i),x,807,18,PALE,sans,0,685)
	ln(95,830,1501,830,DIM)
	txt("D-pad or stick to navigate      A to select      B to go back" if g.joy else "↑ ↓   Navigate       Enter   Select       Esc   Back",95,870,19,MUTE)
	txt("%d controllers connected"%g.devices.pads.size(),1504,870,19,MUTE,bold,2)

func local_moves(d):
	for i in 2:
		var art=d.arts if i==0 else d.other_arts
		var kit=art.BOOK[art.id]
		var device=g.devices.pair[i]
		var keys=["I","O"]
		var seq=kit[0]
		if device>=0:
			keys=["LT","RT"]
			seq=seq.replace("J","X").replace("K","A")
		elif device==g.devices.ARROWS:
			keys=["5","6"]
			seq=seq.replace("J","1").replace("K","2")
		var x=69+i*782
		rect(x,765,680,45,INK)
		for j in 2:
			var cd=art.cast_a if j==0 else art.cast_b
			txt(keys[j]+"   "+kit[2+j*2]+("  %ds"%ceili(cd) if cd>0 else ""),x+14+j*222,795,19,CYAN if cd<=0 else MUTE,bold,0,206)
		txt(kit[1]+"    "+" ".join(seq.split("")),x+663,795,19,GOLD,bold,2,208)
