extends Node3D
const Form=preload("res://form.gd")
const NAMES=["Iona","Ferran","Orin","Tavren","Nyrix","Nix","Pip","Leda","Ox","Vale","Rusk","Lune","Wick","Wren","Aevum","Briar","Calder","Rielle","Cadence"]
const SKILLS=["Sun lance","Bell quake","Sky fracture","Still hour","Gravity lift","Mist step","Encore","Rail shot","Pile driver","Glass tide","War rush","Moon cut","Leech","Broadside","Time stop","Mirror seal","Lava geyser","Sky bow","Tag shot"]
const COLORS=["ff792b","ffca5c","80edff","ffbf49","be5aff","b7ffa2","fbb33a","70f1da","ff8c44","53fcca","ff5441","ff80c5","b279ff","42d0ff","ffdc7b","91ff51","ff541c","66ecff","ff388a"]
const CLOTH=["ba2019","125572","513a95","942031","852bbc","376654","b73c36","296773","772723","177d79","802822","882960","432765","284e77","b57233","33794b","912e1c","2087c2","eb2078"]
const CALDER_FINISH=[["362a2c",0.57],["100b13",0.17],["211b20",0.34],["5b261d",0.41],["241c24",0.74],["996039",0.81],["514142",0.72],["956e5a",0.83],["7c2214",0.59],["bb3010",0.965],["ff4a06",0.98],["ff990b",0.997],["ffe456",1.0],["401921",0.76],["4c3331",0.68],["ce884b",0.79]]
const NYRIX_FINISH=[["c59785",0.152],["0d0914",0.12],["1c1623",0.25],["291d32",0.37],["63317e",0.61],["a595bc",0.79],["51415f",0.77],["ebe0fa",0.83],["160f21",0.1],["885757",0.154],["e9d5ff",0.98],["7524f5",1.0],["dc60ff",1.0],["241932",0.29],["35154f",0.57],["675073",0.23],["201121",0.18],["7925b5",0.53],["c325ff",0.985],["302639",0.74],["816692",0.44],["d29aff",1.0],["522565",0.26]]
const TAVREN_FINISH=[["bb805f",0.152],["0f0a09",0.1],["261f24",0.245],["462b22",0.399],["7d2222",0.393],["d6a14f",0.79],["523933",0.72],["bf8038",0.76],["392016",0.1],["773729",0.154],["ae9382",0.19],["57341c",0.185],["ffc84c",0.975],["ccb38c",0.24],["391316",0.4],["f8ddad",0.25],["281510",0.1],["673a24",0.1],["955732",0.1],["211617",0.46],["765136",0.36],["4b201a",0.4],["6a141d",0.265]]
var id
var lum
var mat
var big
var shape
var body
var head
var arms=[]
var legs=[]
var panels=[]
var frozen=false
var shadow
var age=0.
var stride=0.
var blink=0.
var fight_dir=1
var variant
var hand_pos
var foot_pos
var boss
var bulky
var size_factor
var aim=0.
var mood=0.
const FACES=["veil","bound","cowl","wrap","bound","wrap","bound","braid","bound","veil","cowl","braid","wrap","veil","cowl","briar","calder","rielle","cadence"]
const SKIN=["b07751","9e6344","ba825c","c98053","c39b94","7a4833","bb8665","8b5743","683a29","c08a66","975332","986550","774934","bf8155","ab8060","905039","392931","ebc2ad","80452f"]
static var meshes={}
static var binary={}

func build(who,costume=0,enemy=false,chief=false,look=0):
	id=who
	boss=chief
	variant=costume
	shape=who if who>=0 else look%15
	big=shape in [1,3,8,10,16] or chief
	var slim=shape in [0,7,9,11,13,15,17,18]
	bulky=1.115 if big else (.9 if slim else 1.)
	size_factor=1.11 if chief else (1.035 if big else (.963 if slim else 1.))
	scale=Vector3.ONE*size_factor
	mat=Form.metal()
	lum=Color(COLORS[shape]) if who>=0 else Color(["ff3b25","f59645","d049ff","f83042","7bebee"][look%5])
	var tone=Color(CLOTH[shape])
	if costume==1:tone=Color("efe1b7")
	if costume==2:tone=Color("44414c")
	if who<0:tone=lum.darkened(.55)
	var hair=FACES[shape]
	var coat="silk" if slim else ("guard" if big or shape in [2,4,12,14] else "wrap")
	var upper="guard" if shape in [1,8,10,12,14] else "bare"
	var rival=who in [3,4]
	if rival:
		hair="tavren" if who==3 else "nyrix"
		coat=hair
		upper=hair
		bulky=1.12 if who==3 else 1.
	if who>=15:
		coat=hair
		upper=hair
		bulky=[.922,1.155,.93,.96][who-15]
	var steel="adcfd8" if who==4 else "ad8146"
	var skin=Color(SKIN[shape])
	var palette=[Form.tint(skin,.152),Form.tint("0e0b0b",.11),Form.tint("201e22",.21),Form.tint("30292a",.36),Form.tint(tone,.17),Form.tint(steel,.77),Form.tint("596270",.81),Form.tint("bed2db",.68),Form.tint("181418",.13),Form.tint(skin.lerp(Color("692d24"),.47),.16),Form.tint("ded4c3",.24),Form.tint("482f1d",.12),Form.tint("cdf7ff",1.),Form.tint("252126",.22),Form.tint(tone.darkened(.37),.45),Form.tint("b7c4d0",.095)]
	if rival:
		mat.shader=preload("res://regalia.gdshader")
		mat.set_shader_parameter("pat",Form.grain)
		palette.clear()
		var fabrics=NYRIX_FINISH if who==4 else TAVREN_FINISH
		for spec in fabrics:palette.append(Form.tint(spec[0],spec[1]))
		if costume>0:
			palette[4]=Form.tint(tone,.58 if who==4 else .39)
			palette[22]=Form.tint(tone.darkened(.24),.26)
	if who==16:
		mat.shader=preload("res://basalt.gdshader")
		mat.set_shader_parameter("pat",Form.grain)
		palette.clear()
		for spec in CALDER_FINISH:palette.append(Form.tint(spec[0],spec[1]))
		if costume>0:
			palette[0]=Form.tint(tone.darkened(.26),.57)
			palette[4]=Form.tint(tone.darkened(.41),.74)
	elif who>=15:
		var i=who-15
		# Cloth, leather, trim, metal, facets, hair, lining, mantle and ornaments.
		var dyes=[
			["173336","513227","eeb963","316253","8fe654","291721","498c3e","d6e883","ed4c68"],
			["231922","362834","e37639","45383d","f88725","181018","512327","a94c24","ff7120"],
			["153256","e1eeff","dbf5ff","4977ad","96e5ff","d1e4f6","84b7df","e6f3fd","e5fcff"],
			["211c30","412439","f6ce32","692557","ff92bb","2d152c","382949","e7dad3","ffba19"]][i]
		for j in 8:palette[[2,3,5,6,7,8,13,15][j]]=Form.tint(dyes[j],[.21,.36,.7,.74,.61,.17,.26,.14][j])
		palette[11]=Form.tint(lum,.89)
		palette[12]=Form.tint(lum,1.)
		palette.append(Form.tint("674950" if who==17 else "2b171d",.2))
		palette.append(Form.tint(dyes[8],.33))
	if shape==14:palette[8]=Form.tint("908379",.18)
	var key=str([who,shape,costume])
	body=piece("coat_"+coat,key,palette)
	head=piece("face_"+hair,key,palette)
	head.scale=Vector3.ONE*(.939 if who==4 else (1.002 if who==3 else 1.046))
	var suffix="_"+hair if rival or who>=15 else ""
	for side in [-1,1]:
		panels.append(piece("tabard"+suffix,key,palette,side))
		var cuff=piece("bracer"+suffix,key,palette,side)
		arms.append([piece("arm_"+upper,key,palette,side),cuff])
		legs.append([piece("pants"+suffix,key,palette,side),piece("greave"+suffix,key,palette,side),piece("boot"+suffix,key,palette,side)])
		if who in [3,4,15,16,17,18] and DisplayServer.get_name()!="headless":aura(cuff)
	shadow=MeshInstance3D.new()
	shadow.mesh=PlaneMesh.new()
	shadow.mesh.size=Vector2(1.16,1.86)
	shadow.cast_shadow=0
	shadow.material_override=ShaderMaterial.new()
	shadow.material_override.shader=preload("res://contact.gdshader")
	add_child(shadow)
	pose(0.)

func piece(label,key,palette,side=1):
	var n=MeshInstance3D.new()
	add_child(n)
	n.material_override=mat
	var token=label+key+str(side)
	if not meshes.has(token):
		if not binary.has(label):binary[label]=FileAccess.get_file_as_bytes("res://costume/"+label+".bin")
		var buf=binary[label]
		var nv=buf.decode_u16(0)
		var count=buf.decode_u16(2)
		var pos=PackedVector3Array()
		var idx=PackedInt32Array()
		var normal=PackedVector3Array()
		var col=PackedColorArray()
		pos.resize(nv)
		normal.resize(nv)
		col.resize(nv)
		idx.resize(count*3)
		var offset=4
		for i in nv:
			pos[i]=Vector3(side*buf.decode_s16(offset),buf.decode_s16(offset+2),buf.decode_s16(offset+4))*.0000625
			var color=palette[buf[offset+6]]
			var shade=pow(buf[offset+7]/165.,1.65)
			col[i]=Color(color.r*shade,color.g*shade,color.b*shade,color.a)
			offset+=8
		for j in count:
			var i=j*3
			var a=buf.decode_u16(offset)
			var b=buf.decode_u16(offset+2)
			var c=buf.decode_u16(offset+4)
			offset+=6
			idx[i]=a
			idx[i+1]=c if side==1 else b
			idx[i+2]=b if side==1 else c
			var normal_face=(pos[b]-pos[a]).cross(pos[c]-pos[a]).normalized()*side
			normal[a]+=normal_face
			normal[b]+=normal_face
			normal[c]+=normal_face
		for i in nv:normal[i]=normal[i].normalized()
		var arr=[]
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX]=pos
		arr[Mesh.ARRAY_NORMAL]=normal
		arr[Mesh.ARRAY_COLOR]=col
		arr[Mesh.ARRAY_INDEX]=idx
		var mesh=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
		meshes[token]=mesh
	n.mesh=meshes[token]
	return n

func ik(pair,start,end,pole,length_a,length_b):
	var r=end-start
	var dist=maxf(.01,r.length())
	var h=clampf((length_a*length_a-length_b*length_b+dist*dist)/(2.*dist),0,length_a)
	var midpt=start+r.normalized()*h+pole.slide(r.normalized()).normalized()*sqrt(maxf(0.,length_a*length_a-h*h))
	for i in 2:
		var part=pair[i]
		part.position=start if i==0 else midpt
		var delta=(midpt-start) if i==0 else (end-midpt)
		var y=-delta.normalized()
		var ref=Vector3.RIGHT if absf(y.x)<.97 else Vector3.UP
		var z=ref.cross(y).normalized()
		var x=y.cross(z).normalized()
		var width=bulky if pair.size()==2 else lerpf(1.,bulky,.68)
		part.basis=Basis(x*width,-delta/(length_a if i==0 else length_b),z*width)

func freeze_state(active):
	if frozen==active:return
	frozen=active
	for arm in arms:
		for effect in arm[1].get_children():effect.visible=not active

func pose(dt,action="idle",t=0.,move=0.,face=1.,phase=0.):
	if not frozen:age+=dt
	stride+=dt*move*6.
	fight_dir=face
	rotation.y=face*1.30+aim
	var swing=clamp(abs(move)*.58,0.,1.)
	var breath=sin(age*3.7+shape)*.014 if not frozen else 0.
	var hit=sin(clampf(t,0,1)*PI)
	var strike=smoothstep(.05,.445,t)*(1.-smoothstep(.52,.94,t))
	var wind=sin(min(1.,t/.34)*PI)
	var chamber=smoothstep(.01,.23,t)*(1.-smoothstep(.24,.46,t))
	var rise=action=="uppercut"
	var drive=action=="push"
	var clinch=action=="knee"
	var dive=action=="hammer"
	var kick=action in ["kick","wheel","sweep"]
	var punching=action in ["jab","cross","skill","smash","super"]
	var hurt=hit if action=="hurt" else 0.
	var recoil=absf(phase)
	var fallen=smoothstep(.015,.45,t) if action in ["tumble","down"] else 0.
	if action=="tumble":fallen*=1.-smoothstep(.61,1.,t)
	var stagger=maxf(hurt,recoil*.81)*(1.-fallen)
	var duck=hit if action=="dodge" else (.42 if action=="guard" else 0.)
	var block=action=="guard"
	var lunge=strike if punching else 0.
	var hero=action=="show"
	var winning=action=="win"
	var sway=sin(stride)*swing
	var walk=action=="walk"
	var roll=lerpf(.076+.225*lunge-.37*hurt-.52*recoil-.48*(strike if kick else 0.)+.48*duck,-1.55,fallen)
	var twist=(-.57-.19*sway+.39*phase+.043*sin(age*2.51+shape))*(1.-fallen)
	if punching:twist+=(1.11 if action!="jab" else -.38)*strike
	if kick:twist+=strike*.97
	if rise:
		roll+=.51*chamber-.17*strike
		twist+=1.28*strike-.31*chamber
	if drive:
		roll-=.44*strike
		twist+=.78*strike
	if clinch:
		roll+=.28*chamber-.13*strike
		twist+=.88*strike
	if dive:
		roll+=.49*strike-.22*chamber
		twist+=1.22*strike-.31*chamber
	if hero:twist=.19
	var stance=1.-maxf(hit,fallen) if action in ["","idle","guard","versus","show"] else 0.
	match id:
		15:twist-=.31*stance
		16:roll+=.175*stance
		17:roll-=.098*stance
		18:twist+=stance*(.22+.16*sin(age*5.7))
	if id==3:roll+=.125*stance
	if id==4:twist-=.23*stance
	if id in [3,4,16] and hero:twist=0.
	var base=Vector3(0,.945+breath+.043*abs(sway)-.24*duck-.095*stagger-.783*fallen,.036+.105*lunge-.131*stagger+.18*duck)
	if id==16:base.y-=.064*stance
	if id==18:base.y+=.044*sin(age*6.1)*stance
	if id==3:base.y-=stance*.036
	if id==4:base.y+=stance*(.042+.012*sin(age*2.6))
	if hero or winning or walk:base.y+=.045
	if kick:base.y+=.052*strike
	if rise:base+=Vector3(0,-.192*chamber+.07*strike,.143*strike)
	if drive or clinch:base+=Vector3(0,.045*strike,.121*strike)
	if dive:base.y-=.1*strike
	if id in [3,4,16] and hero:
		roll=0.
		base=Vector3(0,.994+breath*.48,0)
	var torso_b=Basis(Vector3.RIGHT,roll)*Basis(Vector3.UP,twist)
	body.position=base
	body.basis=torso_b.scaled_local(Vector3(bulky,1.,1.))
	head.position=base+torso_b*Vector3(0,.796,.047)
	head.rotation=Vector3(roll*.79+.038+.09*wind-.61*recoil-.24*fallen+(-.22 if winning else 0.),-.024+sin(age*1.3)*.056-.21*hurt-.47*phase,.18*phase)
	if id in [3,4,16] and hero:head.rotation=Vector3(-.068,.046,0.) if id==4 else Vector3(.008,-.145,.0)
	for i in 2:
		var side=i*2-1
		var hip=base+Vector3(side*.102,0,-side*.036)
		if action=="versus":hip.z=base.z-side*.025
		var ankle=Vector3(side*.186,.099+max(0.,side*cos(stride))*.119*swing,(-side*.336 if not walk else -.022*side)+side*sway*.33)
		if action=="versus":ankle.z*=.43
		if id in [3,4,16] and hero:
			hip.z=0.
			ankle=Vector3(side*.26,.099,-side*.033)
		if kick and i==1:
			ankle=ankle.lerp(Vector3(.023,1.46 if action!="sweep" else .39,1.009),strike)
			ankle.y+=(.29 if action=="kick" else .37)*wind
		if drive and i==1:
			ankle=ankle.lerp(Vector3(.145,.71,.32),chamber)
			ankle=ankle.lerp(Vector3(.081,1.116,1.035),strike)
		if clinch and i==1:
			ankle=ankle.lerp(Vector3(.09,.761,.45),strike)
		if dive:ankle+=Vector3(0,.24*hit,-.19*hit)
		if stagger>0:
			ankle.z+=stagger*(.174 if i==0 else -.135)
			if i==1:ankle.y+=.105*stagger
		if fallen>0:ankle=ankle.lerp(Vector3(side*.195,.116+.23*sin(fallen*PI),.92+i*.04),fallen)
		ik(legs[i],hip,ankle,Vector3(.29*side,.04,1),.461,.452)
		var thigh=-legs[i][0].basis.y
		var flutter=.042*sin(age*4.+side)+.095*absf(sway)
		var pitch=clampf(atan2(thigh.z,-thigh.y)-.14+flutter,.035,2.21)
		panels[i].position=base+Vector3(.002*side,.032,.174)
		panels[i].rotation=Vector3(-pitch,0,side*(.065+.1*absf(sway)))
		if id==4:
			panels[i].position.z+=.018
			if hero:panels[i].rotation=Vector3(-.018,0,side*.028)
		legs[i][2].position=ankle
		legs[i][2].rotation=Vector3(-strike*.18 if kick else -1.31*fallen,side*(.27+.26*fallen),0)
		if drive and i==1:legs[i][2].rotation.x=-1.19*strike
		if clinch and i==1:legs[i][2].rotation.x=.79*strike
		var shoulder=base+torso_b*Vector3(side*.224*bulky,.531,.001)
		var hand=base+Vector3(.152*side,.565+side*.043+sin(age*3.6+i)*.017,.393+.087*side)
		if action=="versus":hand=base+Vector3(.13*side,.413+side*.079,.362-.065*side)
		if not block:
			match id:
				15:hand+=Vector3(.102*side,.14*side,.096*side)*stance
				16:hand+=Vector3(.107*side,-.156,-.065)*stance
				17:hand+=Vector3(.147*side,.05-.135*side,-.13*side)*stance
				18:hand+=Vector3(.048*side,.063+.067*sin(age*6.+side),-.055)*stance
		if id==3 and not block:hand+=Vector3(.041*side,.072-.056*side,-.033)*stance
		if id==4 and not block:hand+=Vector3(.094*side,-.043+.158*side+.041*sin(age*3.+i),.09*side)*stance
		if block:hand=base+Vector3(side*.112,.79,.46)
		if winning or walk or hero:hand=base+Vector3(side*.36,.018+.12*side*sway,.15+.31*side*sway)
		if id in [3,4,16] and hero:hand=base+Vector3((.349 if id==4 else (.435 if id==16 else .369))*side,-.044,.093)
		if winning and i==0:hand=base+Vector3(-.35,1.27,.12)
		if punching and ((action=="jab")== (i==1) or action in ["skill","super"]):
			hand.z-=wind*(.075 if action=="jab" else (.17 if action=="cross" else .31))
			hand=hand.lerp(shoulder+Vector3(-side*.118,.113 if action!="smash" else -.089,.663),strike)
		if id>=15 and action in ["skill","super"]:
			var gesture=Vector3.ZERO
			match id:
				15:gesture=Vector3(side*(.44-.42*strike),.33*side,.35+.16*strike)
				16:gesture=Vector3(.1*side,.59-.71*strike,.21+.32*strike)
				17:gesture=Vector3(-.11*side,.12,.63 if i==1 else .1+.41*smoothstep(.43,.61,t))
				18:gesture=Vector3(.12*side,.49*side*(1.-1.55*strike),.61*strike)
			hand=hand.lerp(shoulder+gesture,hit)
		if id==4 and action in ["skill","super"]:
			var release=1.-smoothstep(.58,.95,t)
			var height=lerpf(-.44,.54,smoothstep(.15,.56,t))
			if action=="super":height=.54-.94*smoothstep(.54,.76,t)
			hand=hand.lerp(shoulder+Vector3(.12*side,height,.37),hit*release)
		if kick:hand=hand.lerp(base+Vector3(.49*side,.504,-.11),strike)
		if rise and i==0:
			hand=hand.lerp(shoulder+Vector3(-.07,-.32,.19),chamber)
			hand=hand.lerp(shoulder+Vector3(.094,.35,.51),strike)
		if drive:hand=hand.lerp(base+Vector3(.37*side,.6,.24-.25*side),strike)
		if clinch:
			hand=hand.lerp(shoulder+Vector3(-side*.094,.12,.51),chamber)
			hand=hand.lerp(base+Vector3(.156*side,.48,.61),strike)
		if dive:
			if i==0:
				hand=hand.lerp(shoulder+Vector3(-.1,.54,.21),chamber)
				hand=hand.lerp(shoulder+Vector3(.09,-.11,.621),strike)
			else:hand=hand.lerp(base+Vector3(.44,.52,-.15),strike)
		hand=hand.lerp(base+Vector3(.46*side,.31+.09*phase*side,.237-.29*recoil),minf(1.,stagger))
		if fallen:hand=hand.lerp(base+Vector3(.51*side,-.055,-.095+side*.24),fallen)
		ik(arms[i],shoulder,hand,Vector3(side*.52,-1.,-.34),.322,.321)
		if i==1:
			hand_pos=hand
			foot_pos=ankle
	blink=maxf(0.,blink-dt*5.)
	mat.set_shader_parameter("flash",blink*.23)
	shadow.position.y=.018-position.y/size_factor
	shadow.scale.z=(1.+fallen*1.3)/(1.+maxf(0.,position.y)*.4)

# Custom pieces
func aura(parent):
	var lamp=OmniLight3D.new()
	lamp.position=Vector3.DOWN*.389
	lamp.light_color=lum
	lamp.omni_range=.81
	lamp.light_energy=.29 if id in [3,4,15,16,17,18] else .66
	parent.add_child(lamp)
	if id in [3,4,16]:
		lamp.light_energy=.145 if id==16 else .11
		return
	var particles=GPUParticles3D.new()
	particles.amount=14 if id==3 else 27
	particles.lifetime=.275
	particles.position=Vector3.DOWN*.4
	var pm=ParticleProcessMaterial.new()
	pm.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius=.092
	pm.gravity=Vector3(.31,1.36,0)
	pm.direction=Vector3.UP
	pm.initial_velocity_min=.27
	pm.initial_velocity_max=.94
	pm.spread=35
	pm.scale_min=.32
	pm.scale_max=.89
	var fade=Gradient.new()
	fade.colors=PackedColorArray([lum.lightened(.45),Color(lum,0.)])
	var gt=GradientTexture1D.new()
	gt.gradient=fade
	pm.color_ramp=gt
	particles.process_material=pm
	var mesh=SphereMesh.new()
	mesh.radius=.008 if id==3 else .012
	mesh.height=.015 if id==3 else .026
	mesh.radial_segments=6
	mesh.rings=3
	var m=StandardMaterial3D.new()
	m.shading_mode=0
	m.vertex_color_use_as_albedo=true
	m.billboard_mode=1
	m.transparency=1
	m.blend_mode=1
	mesh.material=m
	particles.draw_pass_1=mesh
	parent.add_child(particles)
