extends RefCounted
# A small indexed mesh builder. Cross sections describe the silhouette of cast metal.
var v=PackedVector3Array()
var n=PackedVector3Array()
var c=PackedColorArray()
var ix=PackedInt32Array()
static var grain
static func metal():
	if grain==null:
		var noise=FastNoiseLite.new()
		noise.frequency=.08
		noise.fractal_octaves=5
		grain=ImageTexture.create_from_image(noise.get_image(256,256))
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://alloy.gdshader")
	mat.set_shader_parameter("pat",grain)
	return mat

static func tint(rgb,amount=.7):
	var col=Color(rgb) if rgb is String else rgb
	col=col.srgb_to_linear()
	col.a=amount
	return col

func pt(a,b,col):
	v.push_back(a)
	n.push_back(b)
	c.push_back(col)

func face(a,b,d,e,col):
	var j=v.size()
	var normal=(b-a).cross(d-a).normalized()
	for pos in [a,b,d,e]:pt(pos,normal,col)
	ix.append_array(PackedInt32Array([j,j+2,j+1,j,j+3,j+2]))

func box(p,s,col,basis=Basis.IDENTITY):
	var x=basis.x*s.x*.5
	var y=basis.y*s.y*.5
	var z=basis.z*s.z*.5
	face(p-x-y+z,p+x-y+z,p+x+y+z,p-x+y+z,col)
	face(p+x-y-z,p-x-y-z,p-x+y-z,p+x+y-z,col)
	face(p+x-y+z,p+x-y-z,p+x+y-z,p+x+y+z,col)
	face(p-x-y-z,p-x-y+z,p-x+y+z,p-x+y-z,col)
	face(p-x+y+z,p+x+y+z,p+x+y-z,p-x+y-z,col)
	face(p-x-y-z,p+x-y-z,p+x-y+z,p-x-y+z,col)

static func orient(y):
	var a=y.normalized()
	var x=(Vector3.FORWARD if abs(a.z)<.92 else Vector3.UP).cross(a).normalized()
	return Basis(x,a,x.cross(a))

func shaft(a,b,r,t,col,sides=8):
	if a.distance_squared_to(b)<.0000001:return
	var h=a.distance_to(b)
	lathe(a,[[0,.0001],[0,r],[h,t],[h,.0001]],col,sides,orient(b-a))

func ell(p,s,col,b=Basis.IDENTITY,res=12):
	var rows=[]
	for i in range(9):
		var a=(i-4)*PI/8
		rows.append([s.y*sin(a),s.x*cos(a),s.z*cos(a)])
	lathe(p,rows,col,res,b)

func lathe(p,rows,col,count=14,b=Basis.IDENTITY):
	var base=v.size()
	for k in range(rows.size()):
		var a=rows[k]
		var r=a[1]
		var depth=a[2] if a.size()>2 else r
		var off=a[3] if a.size()>3 else 0.0
		var prev=rows[maxi(0,k-1)]
		var nxt=rows[mini(k+1,rows.size()-1)]
		var slope=Vector2(nxt[0]-prev[0],prev[1]-nxt[1]).normalized()
		for i in range(count):
			var angle=i*TAU/count
			var x=sin(angle)
			var z=cos(angle)
			var normal=Vector3(x*slope.x,slope.y,z*slope.x*clampf(r/maxf(depth,.00001),.2,4))
			pt(p+b*Vector3(x*r,a[0],z*depth+off),b*normal.normalized(),col)
			if k>0:
				var j=base+k*count+i
				var l=base+k*count+(i+1)%count
				ix.append_array(PackedInt32Array([j,l,l-count,j,l-count,j-count]))

func ring(p,r,w,col,b=Basis.IDENTITY,N=64):
	lathe(p,[[-w*.4,r-w],[-w*.5,r],[w*.5,r],[w*.5,r-w],[-w*.4,r-w]],col,N,b)

func finish(parent,mat,shadow=true):
	var part=MeshInstance3D.new()
	var mesh=ArrayMesh.new()
	var arr=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=v
	arr[Mesh.ARRAY_NORMAL]=n
	arr[Mesh.ARRAY_COLOR]=c
	arr[Mesh.ARRAY_INDEX]=ix
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	part.mesh=mesh
	part.material_override=mat
	if not shadow:part.cast_shadow=0
	parent.add_child(part)
	return part
