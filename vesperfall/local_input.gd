extends RefCounted
# Device IDs come from Godot and need not be contiguous, especially after a reconnect.
const KEYBOARD=-1
const ARROWS=-2
const MOVES={KEY_J:"jab",KEY_K:"kick",KEY_L:"skill",KEY_U:"super",KEY_I:"art",KEY_O:"ward",KEY_W:"jump",KEY_UP:"jump",KEY_SHIFT:"dodge",KEY_Q:"assist"}
const SECOND={KEY_UP:KEY_W,KEY_1:KEY_J,KEY_2:KEY_K,KEY_3:KEY_L,KEY_4:KEY_U,KEY_5:KEY_I,KEY_6:KEY_O,
	KEY_KP_1:KEY_J,KEY_KP_2:KEY_K,KEY_KP_3:KEY_L,KEY_KP_4:KEY_U,KEY_KP_5:KEY_I,KEY_KP_6:KEY_O,KEY_BACKSPACE:KEY_SHIFT,KEY_KP_0:KEY_SHIFT}
const PAD={JOY_BUTTON_A:KEY_K,JOY_BUTTON_B:KEY_L,JOY_BUTTON_X:KEY_J,JOY_BUTTON_Y:KEY_U,
	JOY_BUTTON_BACK:KEY_Q,JOY_BUTTON_START:KEY_ESCAPE,JOY_BUTTON_LEFT_STICK:KEY_I,JOY_BUTTON_RIGHT_STICK:KEY_O,
	JOY_BUTTON_LEFT_SHOULDER:KEY_SHIFT,JOY_BUTTON_RIGHT_SHOULDER:KEY_SPACE,JOY_BUTTON_DPAD_UP:KEY_UP,
	JOY_BUTTON_DPAD_DOWN:KEY_DOWN,JOY_BUTTON_DPAD_LEFT:KEY_LEFT,JOY_BUTTON_DPAD_RIGHT:KEY_RIGHT}
var active=-1
var pads=[]
var choices=[]
var pair=[KEYBOARD,ARROWS]
var held={}
var axes={}
var crossed={}
var pinned=false

func refresh(ids):
	pads=Array(ids)
	if not active in pads:active=pads[0] if pads else -1
	choices=[]
	if pads.size()>1:
		choices.append([pads[0],pads[1]])
		choices.append([pads[1],pads[0]])
	for id in pads:
		choices.append([id,KEYBOARD])
		choices.append([KEYBOARD,id])
	choices.append([KEYBOARD,ARROWS])
	if not pinned or pair not in choices:
		pair=choices[0]
		pinned=false

func rotate(dir):
	pair=choices[posmod(choices.find(pair)+dir,choices.size())]
	pinned=true

func label(id):
	if id==KEYBOARD:return "Keyboard"
	if id==ARROWS:return "Arrow keys"
	return "Pad %d"%(pads.find(id)+1)

func clear():
	held.clear()
	axes.clear()
	crossed.clear()

func down(device,key):
	return held.has(Vector2i(device,key))

func axis(device,index):
	return axes.get(Vector2i(device,index),0.)

func read(id,solo=false):
	var x=0.
	var z=0.
	var guard=false
	if id>=0:
		x=float(down(id,JOY_BUTTON_DPAD_RIGHT))-float(down(id,JOY_BUTTON_DPAD_LEFT))
		z=float(down(id,JOY_BUTTON_DPAD_DOWN))-float(down(id,JOY_BUTTON_DPAD_UP))
		if absf(axis(id,JOY_AXIS_LEFT_X))>.22:x=axis(id,JOY_AXIS_LEFT_X)
		if absf(axis(id,JOY_AXIS_LEFT_Y))>.22:z=axis(id,JOY_AXIS_LEFT_Y)
		guard=down(id,JOY_BUTTON_RIGHT_SHOULDER)
	if id==ARROWS or solo:
		x+=float(down(KEYBOARD,KEY_RIGHT))-float(down(KEYBOARD,KEY_LEFT))
		z+=float(down(KEYBOARD,KEY_DOWN))-float(down(KEYBOARD,KEY_UP))
		if not solo:guard=down(KEYBOARD,KEY_ENTER) or down(KEYBOARD,KEY_KP_ENTER)
	if id==KEYBOARD or solo:
		x+=float(down(KEYBOARD,KEY_D))-float(down(KEYBOARD,KEY_A))
		z+=float(down(KEYBOARD,KEY_S))-float(down(KEYBOARD,KEY_W))
		guard=guard or down(KEYBOARD,KEY_SPACE)
	return {"x":clampf(x,-1,1),"z":clampf(z,-1,1),"guard":guard,"down":z>.45}

func edge(device,index,value):
	var k=Vector2i(device,index)
	axes[k]=value
	var prev=crossed.get(k,0)
	if absf(value)<.34:crossed[k]=0
	if absf(value)<.68 or prev==signf(value):return 0
	crossed[k]=signf(value)
	match index:
		JOY_AXIS_LEFT_X:return KEY_LEFT if value<0 else KEY_RIGHT
		JOY_AXIS_LEFT_Y:return KEY_UP if value<0 else KEY_DOWN
		JOY_AXIS_TRIGGER_LEFT:return KEY_I if value>0 else 0
		JOY_AXIS_TRIGGER_RIGHT:return KEY_O if value>0 else 0
	return 0

func process(g,event):
	var fight=g.menu=="" and g.scene=="fight"
	var id=KEYBOARD
	var key=0
	if event is InputEventJoypadMotion:
		id=event.device
		key=edge(id,event.axis,event.axis_value)
		if key==0:return
		if not fight and g.menu=="" and g.scene=="field":
			active=id
			g.joy=true
			return
	elif event is InputEventJoypadButton or event is InputEventKey:
		var keyboard=event is InputEventKey
		if keyboard and event.echo:return
		if not keyboard:id=event.device
		var code=event.keycode if keyboard else event.button_index
		var token=Vector2i(id,code)
		if not event.pressed:
			held.erase(token)
			return
		held[token]=true
		key=code if keyboard else PAD.get(code,0)
		if not keyboard and not fight:
			if code==JOY_BUTTON_A:key=KEY_ENTER
			if code==JOY_BUTTON_B:key=KEY_ESCAPE
			if code==JOY_BUTTON_X and g.scene=="film":key=KEY_SPACE
	else:return
	if id>=0:active=id
	g.joy=id>=0
	if not g.versus or not fight or key in [KEY_ESCAPE,KEY_F11]:
		if key!=0:g.pressed(key)
		return
	if id==KEYBOARD and ARROWS in pair and SECOND.has(key):
		id=ARROWS
		key=SECOND[key]
	elif id==KEYBOARD and key==KEY_UP:key=KEY_W
	var seat=pair.find(id)
	if seat>=0 and key in MOVES:g.duel.queue(MOVES[key],seat==1,read(id))
