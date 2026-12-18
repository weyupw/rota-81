extends RefCounted
## Individually authored architectural studies. Reference audit: ARCHITECTURE.md.
var w: Node3D
var stone: Material
var pale: Material
var lead: Material
var dark: Material
var brick: Material
var dome_count: Dictionary={}
var minaret_count: Dictionary={}
var bridge_arches: Dictionary={}
var interiors: Array[Dictionary]=[]
var roots: Dictionary={}
var train: Node3D
const TRACK_END := 62.0
const TRAIN_REST := 10.0 # The coaches stand along the middle of the platform.
const InteriorScript = preload("res://heritage_interiors.gd")

func _init(world: Node3D) -> void:
	w=world
	var stone_material := ShaderMaterial.new()
	stone_material.shader=load("res://stone.gdshader")
	stone_material.set_shader_parameter("stone_albedo",load("res://assets/sandstone_blocks_08_color.jpg"))
	stone_material.set_shader_parameter("stone_normal",load("res://assets/sandstone_blocks_08_normal.jpg"))
	stone_material.set_shader_parameter("stone_rough",load("res://assets/sandstone_blocks_08_rough.jpg"))
	stone=stone_material
	pale=w.solid(Color("d6cbb8"))
	lead=w.solid(Color("646e73"),0.86,0.04)
	dark=w.solid(Color("253238"),0.3)
	brick=w.surface("brick_wall_001",Color("bd9277"),0.65)

func root(id: String,pos: Vector3,scale_factor: float=1.0) -> Node3D:
	var n := Node3D.new()
	n.name=id
	w.add_child(n)
	n.position=pos
	n.scale=Vector3.ONE*scale_factor
	if w.layout.landmarks.has(id):
		# Real location from edirne_layout.json; the entrance faces its street.
		var spot: Dictionary=w.layout.landmarks[id]
		n.position=Vector3(spot.pos[0],spot.height,spot.pos[1])
		n.rotation.y=spot.angle
	roots[id]=n
	return n

func quad(t: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	for v in [a,b,c,a,c,d]: t.add_vertex(v)

func finish(t: SurfaceTool,parent: Node3D,mat: Material) -> MeshInstance3D:
	t.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh=t.commit()
	m.material_override=mat
	parent.add_child(m)
	return m

func dome(n: Node3D,p: Vector3,r: float,h: float=-1.0) -> void:
	if h<0: h=r*0.85
	drum(n,p+Vector3(0,-0.25,0),r*1.015,0.5,stone)
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	t.set_smooth_group(0)
	for j in range(12):
		var a: float=j*PI/24
		var b: float=(j+1)*PI/24
		for i in range(40):
			var u: float=i*TAU/40
			var v: float=(i+1)*TAU/40
			quad(t,p+Vector3(r*cos(a)*cos(u),h*sin(a),r*cos(a)*sin(u)),p+Vector3(r*cos(a)*cos(v),h*sin(a),r*cos(a)*sin(v)),p+Vector3(r*cos(b)*cos(v),h*sin(b),r*cos(b)*sin(v)),p+Vector3(r*cos(b)*cos(u),h*sin(b),r*cos(b)*sin(u)))
	finish(t,n,lead)
	# Lead sheet ribs and a finial are visible in the real silhouette.
	for i in range(16):
		for j in range(7):
			var a: float=j*PI/14
			var b: float=(j+1)*PI/14
			var angle: float=i*TAU/16
			beam(n,p+Vector3((r+0.02)*cos(a)*cos(angle),(h+0.025)*sin(a),(r+0.02)*cos(a)*sin(angle)),p+Vector3((r+0.02)*cos(b)*cos(angle),(h+0.025)*sin(b),(r+0.02)*cos(b)*sin(angle)),0.025,lead)
	w.cylinder(n,p+Vector3(0,h+0.42,0),0.055,0.85,w.solid(Color("bfa26b"),0.3,0.65),0.025)

func beam(n: Node3D,a: Vector3,b: Vector3,r: float,mat: Material) -> void:
	var m: MeshInstance3D=w.cylinder(n,(a+b)*0.5,r,a.distance_to(b),mat)
	m.quaternion=Quaternion(Vector3.UP,(b-a).normalized())

func drum(n: Node3D,p: Vector3,r: float,height: float,mat: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius=r; mesh.bottom_radius=r; mesh.height=height; mesh.radial_segments=64
	mesh.cap_top=false; mesh.cap_bottom=false
	var instance := MeshInstance3D.new(); instance.mesh=mesh; instance.material_override=mat
	n.add_child(instance); instance.position=p

func arch(n: Node3D,p: Vector3,r: float,rise: float,thickness: float,depth: float,mat: Material) -> void:
	# Real open elliptical arch: no opaque rectangle filling the opening.
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(20):
		var a: float=i*PI/20
		var b: float=(i+1)*PI/20
		var ia := Vector3(cos(a)*r,sin(a)*rise,0)
		var ib := Vector3(cos(b)*r,sin(b)*rise,0)
		var oa := Vector3(cos(a)*(r+thickness),sin(a)*(rise+thickness),0)
		var ob := Vector3(cos(b)*(r+thickness),sin(b)*(rise+thickness),0)
		var z := Vector3(0,0,depth/2)
		quad(t,p+ia+z,p+ib+z,p+ob+z,p+oa+z)
		quad(t,p+oa-z,p+ob-z,p+ib-z,p+ia-z)
		quad(t,p+ia-z,p+ib-z,p+ib+z,p+ia+z)
		quad(t,p+oa+z,p+ob+z,p+ob-z,p+oa-z)
	finish(t,n,mat)

func window(n: Node3D,p: Vector3,width: float=1.5,height: float=2.5) -> void:
	w.box(n,p,Vector3(width,height,0.12),dark)
	var fill := SurfaceTool.new()
	fill.begin(Mesh.PRIMITIVE_TRIANGLES)
	var center := p+Vector3(0,height/2-0.15,0.07)
	for i in range(16):
		var a: float=i*PI/16
		var b: float=(i+1)*PI/16
		for vertex in [center,center+Vector3(cos(b)*width/2,sin(b)*width/2,0),center+Vector3(cos(a)*width/2,sin(a)*width/2,0)]: fill.add_vertex(vertex)
	finish(fill,n,dark)
	arch(n,p+Vector3(0,height/2-0.15,0.04),width/2,width*0.5,0.18,0.16,pale)
	for side in [-1,1]: w.box(n,p+Vector3(side*(width/2+0.09),0,0.06),Vector3(0.18,height,0.16),pale)
	w.box(n,p+Vector3(0,-height/2,0.08),Vector3(width+0.45,0.15,0.2),pale)
	for x in [-0.25,0.25]: w.box(n,p+Vector3(x*width,0,0.10),Vector3(0.035,height,0.035),w.mats.metal)
	w.box(n,p+Vector3(0,0,0.11),Vector3(width,0.04,0.035),w.mats.metal)

func facade(n: Node3D,width: float,depth: float,height: float,mat: Material) -> void:
	var enterable := str(n.name) in ["selimiye","eskicami","ucserefeli","bayezid","bedesten","sinagog"]
	if enterable:
		InteriorScript.new().build(self,n,width,depth,height,mat)
	else:
		w.box(n,Vector3(0,height/2,0),Vector3(width,height,depth),mat,true)
	for y in [height-0.5,height]:
		if enterable:
			# Cornices follow the walls; a full slab hides the interior vaults.
			for side in [-1,1]:
				w.box(n,Vector3(side*width/2,y,0),Vector3(0.7,0.28,depth+0.35),pale)
				w.box(n,Vector3(0,y,side*depth/2),Vector3(width+0.35,0.28,0.7),pale)
		else:
			w.box(n,Vector3(0,y,0),Vector3(width+0.35,0.28,depth+0.35),pale)
	for side in [-1,1]:
		var face := Node3D.new()
		n.add_child(face)
		face.position=Vector3(0,0,side*(depth/2+0.1))
		face.rotation.y=PI if side==-1 else 0.0
		for i in range(int(width/4)):
			var x: float=(i-(int(width/4)-1)/2.0)*4
			if enterable and side==1 and absf(x)<3.5: continue
			window(face,Vector3(x,3.2,0))
			if height>10: window(face,Vector3(x,height-3.3,0),1.1,1.7)
	for side in [-1,1]:
		var face := Node3D.new()
		n.add_child(face)
		face.position=Vector3(side*(width/2+0.1),0,0)
		face.rotation.y=side*PI/2
		for i in range(int(depth/4)):
			window(face,Vector3((i-(int(depth/4)-1)/2.0)*4,3.2,0))
			if height>10: window(face,Vector3((i-(int(depth/4)-1)/2.0)*4,height-3.3,0),1.1,1.7)

func minaret(n: Node3D,p: Vector3,height: float,balconies: int,pattern: int=0) -> void:
	var shaft: float=height*0.76
	w.box(n,p+Vector3(0,2.5,0),Vector3(3.3,5,3.3),stone,true)
	w.cylinder(n,p+Vector3(0,5.7,0),1.65,2.5,stone,1.05)
	w.cylinder(n,p+Vector3(0,7+shaft/2,0),1.05,shaft,stone,0.72)
	for k in range(balconies):
		var y: float=7+shaft*(0.45+float(k)*0.42/maxi(1,balconies-1))
		w.cylinder(n,p+Vector3(0,y-0.35,0),1.0,0.7,pale,1.6)
		w.cylinder(n,p+Vector3(0,y+0.1,0),1.6,0.18,pale)
		w.cylinder(n,p+Vector3(0,y+1.05,0),1.5,0.13,pale)
		for i in range(20):
			var a: float=i*TAU/20
			w.box(n,p+Vector3(cos(a)*1.43,y+0.6,sin(a)*1.43),Vector3(0.08,0.85,0.08),pale)
	if pattern>0:
		for j in range(20):
			for k in range(8):
				var a: float=k*TAU/8+(j*0.25 if pattern==1 else (j%2)*0.4)
				var block: MeshInstance3D=w.box(n,p+Vector3(cos(a)*1.02,8+j*shaft/23,sin(a)*1.02),Vector3(0.34,0.48,0.14),brick)
				block.rotation.y=-a+PI/2
	w.cylinder(n,p+Vector3(0,7+shaft+height*0.09,0),0.88,height*0.18,lead,0.015)
	w.cylinder(n,p+Vector3(0,7+shaft+height*0.18+0.4,0),0.035,0.8,w.solid(Color("bba26b")))

func arcade(n: Node3D,p: Vector3,bays: int,step: float,rotation_y: float=0.0,level: float=0.0,roof_domes: bool=true,slab: bool=true,height: float=-1.0) -> void:
	var row := Node3D.new()
	n.add_child(row)
	row.position=p+Vector3(0,level,0)
	row.rotation.y=rotation_y
	if not roof_domes: row.scale.y=0.62
	if height>0.0: row.scale.y=height
	for i in range(bays+1): w.cylinder(row,Vector3((i-bays/2.0)*step,2.6,0),0.29,5.2,pale)
	for i in range(bays):
		var x: float=(i-(bays-1)/2.0)*step
		arch(row,Vector3(x,5.0,0),step/2-0.25,2,0.3,0.5,stone)
		if not slab: continue
		w.box(row,Vector3(x,7.35,-step/2),Vector3(step,0.4,step),stone)
		if roof_domes: dome(row,Vector3(x,7.6,-step/2),step*0.48,step*0.37)

func courtyard(n: Node3D,width: float,depth: float,z: float) -> void:
	w.box(n,Vector3(0,0.08,z),Vector3(width,0.16,depth),w.mats.paving)
	arcade(n,Vector3(0,0,z+depth/2-6),7,width/7)
	arcade(n,Vector3(-width/2+6,0,z),5,depth/5,PI/2)
	arcade(n,Vector3(width/2-6,0,z),5,depth/5,-PI/2)
	# Perimeter wall divided at its portal so the courtyard stays enterable.
	for side in [-1,1]:
		w.box(n,Vector3(side*(width/4+1.5),3.6,z+depth/2),Vector3(width/2-3,7.2,0.75),stone,true)
		w.box(n,Vector3(side*width/2,3.6,z),Vector3(0.75,7.2,depth),stone,true)
	arch(n,Vector3(0,3.8,z+depth/2),2.9,2.8,0.65,1.2,pale)
	w.model(n,"fountain",Vector3(0,0.16,z))

func selimiye() -> void:
	var n := root("selimiye",Vector3(70,0,-415),0.72)
	facade(n,60,56,17,stone)
	drum(n,Vector3(0,23.5,0),16.7,13,stone)
	for i in range(32):
		var a: float=i*TAU/32
		var face := Node3D.new()
		n.add_child(face)
		face.position=Vector3(sin(a)*16.75,0,cos(a)*16.75)
		face.rotation.y=a
		window(face,Vector3(0,27.7,0),1.25,3.5)
	dome(n,Vector3(0,30.5,0),15.64,12.8)
	for side in [-1,1]:
		for z in [-20,20]:
			dome(n,Vector3(side*22,17.4,z),7.3,5.5)
		for z in [-26,26]: minaret(n,Vector3(side*30,0,z),64,3)
	for i in range(8):
		# Turrets share the bearing of the eight inner piers and stand on the upper drum.
		var a: float=(i+0.5)*TAU/8
		w.cylinder(n,Vector3(sin(a)*18.5,28,cos(a)*18.5),1.8,4,stone)
		dome(n,Vector3(sin(a)*18.5,30,cos(a)*18.5),1.85,2.2)
	arcade(n,Vector3(0,0,36),5,11.8)
	courtyard(n,60,54,58)
	dome_count.selimiye=1
	minaret_count.selimiye=4

func old_mosque() -> void:
	var n := root("eskicami",Vector3(70,0,-157),0.85)
	facade(n,49.5,49.5,13,stone)
	for x in [-16.5,0,16.5]:
		for z in [-16.5,0,16.5]:
			drum(n,Vector3(x,14,z),7.7,2,stone)
			dome(n,Vector3(x,15,z),7.7,6.6)
	# Lantern above the front middle dome, visible in the reference elevation.
	w.cylinder(n,Vector3(0,23,16.5),1.3,3.4,dark)
	for i in range(8):
		var angle: float=i*TAU/8
		w.cylinder(n,Vector3(cos(angle)*1.3,23,sin(angle)*1.3+16.5),0.09,3.4,pale)
	dome(n,Vector3(0,24.8,16.5),1.65,1.8)
	minaret(n,Vector3(-27,0,22),33,2)
	minaret(n,Vector3(27,0,22),29,1)
	arcade(n,Vector3(0,0,31),5,9)
	dome_count.eskicami=9
	minaret_count.eskicami=2

func three_balconies() -> void:
	var n := root("ucserefeli",Vector3(-210,0,-291),0.72)
	facade(n,66,32,13,stone)
	drum(n,Vector3(0,17,0),12.5,8,stone)
	dome(n,Vector3(0,21,0),12,10)
	for side in [-1,1]:
		for z in [-8,8]: dome(n,Vector3(side*24,13.4,z),7.8,6.1)
	arcade(n,Vector3(0,0,23),7,9.4)
	courtyard(n,66,46,46)
	minaret(n,Vector3(-33,0,19),57,3,2)
	minaret(n,Vector3(33,0,19),43,2,1)
	minaret(n,Vector3(-33,0,69),34,1,1)
	minaret(n,Vector3(33,0,69),34,1,2)
	dome_count.ucserefeli=5
	minaret_count.ucserefeli=4

func bayezid() -> void:
	var n := root("bayezid",Vector3(-210,0,-423),0.64)
	facade(n,32,32,15,stone)
	dome(n,Vector3(0,19,0),10.3,9.1)
	for side in [-1,1]:
		minaret(n,Vector3(side*20,0,-8),36,1)
		var wing := Node3D.new()
		n.add_child(wing)
		wing.position=Vector3(side*43,0,12)
		facade(wing,26,52,6.5,stone)
		for x in [-6,6]:
			for z in [-18,-6,6,18]: dome(wing,Vector3(x,6.8,z),5.6,4.3)
	# Darussifa's central dome and subsidiary domes, separate from the mosque.
	var hospital := Node3D.new()
	n.add_child(hospital)
	hospital.position=Vector3(-43,0,-31)
	w.cylinder(hospital,Vector3(0,5,0),15,10,stone)
	dome(hospital,Vector3(0,10,0),8.4,7)
	for i in range(6):
		var a: float=i*TAU/6
		dome(hospital,Vector3(sin(a)*10,8,cos(a)*10),4.4,3.6)
	arcade(n,Vector3(0,0,24),5,6.3)
	courtyard(n,36,38,47)

func justice() -> void:
	var n := root("adalet",Vector3(-70,0,-406))
	w.box(n,Vector3(0,8,0),Vector3(9,16,9),stone,true)
	for side in range(4):
		var face := Node3D.new()
		n.add_child(face)
		face.rotation.y=side*PI/2
		for y in [3.0,8.0,13.0]: window(face,Vector3(0,y,4.58),0.8,1.3)
	var upper := Node3D.new()
	n.add_child(upper)
	upper.position.y=16
	w.box(upper,Vector3(0,2.5,0),Vector3(10.7,5,10.7),stone,true)
	for side in range(4):
		var face := Node3D.new()
		upper.add_child(face)
		face.rotation.y=side*PI/2
		for x in [-2.7,2.7]:
			window(face,Vector3(x,2,5.43),0.8,1.4)
			window(face,Vector3(x,4,5.43),0.65,0.75)
		for x in range(-4,5):
			w.box(face,Vector3(x,-0.45,5),Vector3(0.4,0.9,0.65),pale)
	# Square pyramidal roof, not a round minaret cap.
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(4):
		var a: float=PI/4+i*PI/2
		var b: float=a+PI/2
		for v in [Vector3(cos(a)*8,21,sin(a)*8),Vector3(cos(b)*8,21,sin(b)*8),Vector3(0,31,0)]: t.add_vertex(v)
	finish(t,n,lead)
	for side in [-1,1]: w.box(n,Vector3(side*3,0.75,10),Vector3(1,1.5,1),stone,true)

func bedesten() -> void:
	var n := root("bedesten",Vector3(210,0,-272))
	facade(n,24,78,8,stone)
	for y in [1.0,2.5,4.0,5.5,7.0]:
		for side in [-1,1]:
			w.box(n,Vector3(side*12.04,y,0),Vector3(0.1,0.4,78),brick)
			if side==-1 or y>4.5: w.box(n,Vector3(0,y,side*39.04),Vector3(24,0.4,0.1),brick)
	for side in [-1,1]:
		var awning: MeshInstance3D=w.box(n,Vector3(side*14,4.3,0),Vector3(5.6,0.15,79),lead)
		awning.rotation.z=-side*0.25
		for i in range(15):
			w.box(n,Vector3(side*12.3,1.5,-35+i*5),Vector3(0.2,2.5,4.3),w.mats.wood)
	for x in [-6,6]:
		for i in range(7): dome(n,Vector3(x,8.3,(i-3)*10.7),5.3,4.1)
	arch(n,Vector3(0,4,39.3),2.7,3.4,0.65,1,pale)
	dome_count.bedesten=14

func bazaar() -> void:
	var n := root("alipasa",Vector3(210,0,-165))
	# Mimar Sinan's covered market: a long barrel-vaulted street with shops on both sides,
	# red-and-white striped arches and a lead roof. Length is compressed for the game.
	var red: Material=w.solid(Color("9a4a33"),0.85)
	var plaster: Material=w.solid(Color("e6dccb"),0.9)
	w.box(n,Vector3(0,0.04,0),Vector3(7.2,0.08,92),w.mats.paving)
	var goods: Array=[Color("b23a2e"),Color("2f5d8a"),Color("d9a441"),Color("6e8f4e"),Color("8a3f6e"),Color("e0d3b5"),Color("c96f3b")]
	for side in [-1,1]:
		w.box(n,Vector3(side*9,3.7,0),Vector3(3,7.4,92),stone,true)
		w.box(n,Vector3(side*5.5,6.35,0),Vector3(4,2.1,92),stone,true)
		w.box(n,Vector3(side*5.5,5.2,0),Vector3(4,0.2,92),plaster)
		for i in range(16):
			var z: float=-45+i*6
			w.box(n,Vector3(side*5.5,2.6,z),Vector3(4,5.2,0.4),stone,true)
			if i==15: continue
			var c: float=z+3
			var shop: Color=goods[(i*3+(side+1))%goods.size()]
			w.box(n,Vector3(side*5.6,0.1,c),Vector3(3.8,0.12,5.6),w.mats.wood)
			w.box(n,Vector3(side*4.1,0.5,c+1.5),Vector3(0.6,1.0,2.2),w.mats.wood,true)
			for k in range(3):
				w.box(n,Vector3(side*7.25,0.8+k*0.65,c),Vector3(0.4,0.06,5.2),w.mats.wood)
				for g in range(6):
					w.box(n,Vector3(side*7.2,0.98+k*0.65,c-2.2+g*0.88),Vector3(0.32,0.3,0.6),w.solid(goods[(i+g+k)%goods.size()],0.9))
			# Hanging cloth and towels, a painted name board and a lantern for each shop.
			for d in [-1.6,-0.9]:
				w.box(n,Vector3(side*3.75,3.0,c+d),Vector3(0.04,1.6,0.55),w.solid(goods[(i+int(d*10))%goods.size()].lightened(0.1),0.95))
			w.box(n,Vector3(side*3.58,4.55,c),Vector3(0.08,0.55,3.4),w.solid(shop.darkened(0.35),0.7))
			w.box(n,Vector3(side*3.4,3.95,c),Vector3(0.22,0.3,0.22),w.lamp_glow())
	# Barrel vault over the street, cut by striped transverse arches.
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(16):
		var a: float=k*PI/16
		var b: float=(k+1)*PI/16
		var pa := Vector3(cos(a)*3.55,5.3+sin(a)*2.6,0)
		var pb := Vector3(cos(b)*3.55,5.3+sin(b)*2.6,0)
		quad(t,pa+Vector3(0,0,-46),pb+Vector3(0,0,-46),pb+Vector3(0,0,46),pa+Vector3(0,0,46))
	finish(t,n,plaster)
	w.box(n,Vector3(0,7.95,0),Vector3(7.2,0.1,92),plaster)
	for i in range(16): arch(n,Vector3(0,5.3,-45+i*6),3.35,2.4,0.45,0.8,red if i%2==0 else pale)
	for i in range(4):
		var light := OmniLight3D.new()
		n.add_child(light)
		light.position=Vector3(0,4.6,-33+i*22)
		light.light_color=Color("ffd9a0")
		light.light_energy=1.6
		light.omni_range=16
	# Outside: a row of arched shop fronts with striped voussoirs under a lead roof.
	for side in [-1,1]:
		var face := Node3D.new()
		n.add_child(face)
		face.position=Vector3(side*10.55,0,0)
		face.rotation.y=side*PI/2
		for i in range(15):
			var z: float=-42+i*6
			arch(face,Vector3(z*side,2.6,0.05),2.2,1.3,0.35,0.3,red if i%2==0 else pale)
			w.box(face,Vector3(z*side,1.3,0.06),Vector3(4.2,2.5,0.12),w.mats.wood)
			w.box(face,Vector3(z*side,3.2,0.07),Vector3(4.2,1.1,0.1),w.mats.glass)
		w.box(face,Vector3(0,4.55,0.2),Vector3(92,0.3,0.5),pale)
		w.box(face,Vector3(0,7.4,0.2),Vector3(92,0.3,0.5),pale)
	for end in [-1,1]:
		for x in [-4.4,4.4]: w.box(n,Vector3(x,4.6,end*46.2),Vector3(1.6,9.2,1.2),pale,true)
		w.box(n,Vector3(0,9.6,end*46.2),Vector3(10.4,1.0,1.2),pale)
		arch(n,Vector3(0,5.3,end*46.4),3.6,2.8,0.6,1.0,red)
	w.box(n,Vector3(0,8.8,0),Vector3(22,0.45,92),lead)
	for i in range(8): dome(n,Vector3(0,8.9,-42+i*12),2.6,1.6)
	w.text3d(n,"ALİ PAŞA ÇARŞISI",Vector3(0,10.5,47),80,Color("d7c4a0"))

func caravan() -> void:
	var n := root("rustem",Vector3(210,0,-5))
	w.box(n,Vector3(0,0.08,0),Vector3(70,0.16,76),w.mats.paving)
	for side in [-1,1]:
		# Outer shell and solid corners; the rooms between them are real shops.
		w.box(n,Vector3(side*34.6,5,0),Vector3(0.8,10,76),brick,true)
		w.box(n,Vector3(side*31,5,34),Vector3(8,10,8),brick,true)
		w.box(n,Vector3(side*31,5,-34),Vector3(8,10,8),brick,true)
		# Entrance wing: shell, the gate passage walls, shops behind.
		w.box(n,Vector3(side*15.5,5,37.6),Vector3(23,10,0.8),brick,true)
		w.box(n,Vector3(side*4.15,5,34),Vector3(0.3,10,8),brick,true)
	w.box(n,Vector3(0,5,-37.6),Vector3(54,10,0.8),brick,true)
	w.box(n,Vector3(0,9.3,34),Vector3(8.0,1.4,8.0),brick,true) # Roof over the gate passage.
	w.box(n,Vector3(0,8.45,34),Vector3(8.0,0.3,8.0),pale)
	# Two storeys of arcades: the lower one stops under the upper floor, the upper one
	# under a closed gallery roof. Domes crown the shop rooms, one per room.
	for level in [0.0,4.6]:
		var tall: float=0.57 if level<1.0 else 0.6
		arcade(n,Vector3(-25,0,0),9,7.5,PI/2,level,false,false,tall)
		arcade(n,Vector3(25,0,0),9,7.5,-PI/2,level,false,false,tall)
		arcade(n,Vector3(0,0,-27),7,7,PI,level,false,false,tall)
		arcade(n,Vector3(0,0,27),7,7,0.0,level,false,false,tall)
	for side in [-1,1]:
		w.box(n,Vector3(side*25.85,9.65,0),Vector3(2.7,0.3,60.4),stone)
		w.box(n,Vector3(side*25.0,9.25,0),Vector3(0.5,0.5,60.4),pale)
		w.box(n,Vector3(side*24.55,9.85,0),Vector3(0.2,0.3,60.4),pale)
		for i in range(8):
			dome(n,Vector3(side*30.6,9.8,(i-3.5)*7.5),3.1,2.4)
	w.box(n,Vector3(0,9.65,-28.4),Vector3(51.4,0.3,3.2),stone)
	w.box(n,Vector3(0,9.25,-27.0),Vector3(51.4,0.5,0.5),pale)
	w.box(n,Vector3(0,9.85,-26.85),Vector3(51.4,0.3,0.2),pale)
	for i in range(7):
		dome(n,Vector3((i-3)*54.0/7,9.8,-33.6),3.1,2.4)
	w.box(n,Vector3(0,9.65,28.4),Vector3(51.4,0.3,3.2),stone)
	w.box(n,Vector3(0,9.25,27.0),Vector3(51.4,0.5,0.5),pale)
	w.box(n,Vector3(0,9.85,26.85),Vector3(51.4,0.3,0.2),pale)
	for side in [-1,1]:
		for x in [8.0,15.5,23.0]:
			dome(n,Vector3(side*x,9.8,33.6),3.1,2.4)
	han_exterior(n)
	han_fountain(n,Vector3(-4.0,0.16,34.0),PI/2)
	# Walk-in shops behind both galleries and the back gallery; stalls in the courtyard.
	var shop_i := 0
	for level in [0.16,4.6]:
		for side in [-1,1]:
			shop_i=han_room_row(n,Vector3(side*27.0,level,0),PI/2 if side<0 else -PI/2,8,7.5,level,shop_i)
		shop_i=han_room_row(n,Vector3(0,level,-30.0),0.0,7,54.0/7,level,shop_i)
		for side in [-1,1]:
			shop_i=han_room_row(n,Vector3(side*15.5,level,30.0),PI,3,7.5,level,shop_i)
	for i in range(5):
		var z: float=(i-2)*9.0-2.0
		han_stall(n,Vector3(-17.5,0.16,z),PI/2,HAN_SHOPS[(i*3)%HAN_SHOPS.size()],i)
		han_stall(n,Vector3(17.5,0.16,z),-PI/2,HAN_SHOPS[(i*3+7)%HAN_SHOPS.size()],i+2)
	han_upper_floor(n)
	w.model(n,"fountain",Vector3(0,0.16,0))
	for p in [Vector3(-12,0,-14),Vector3(12,0,-14),Vector3(-12,0,16),Vector3(12,0,16)]:
		w.tree(n.transform*p,int(p.x+p.z))
	for p in [Vector3(-8,0,4),Vector3(8,0,4),Vector3(-8,0,-6),Vector3(8,0,-6),Vector3(0,0,12),Vector3(0,0,-14)]:
		w.cylinder(n,p+Vector3(0,0.38,0),0.45,0.06,w.mats.wood)
		w.cylinder(n,p+Vector3(0,0.19,0),0.06,0.38,w.mats.metal)
		for k in range(4):
			var a: float=k*PI/2+0.4
			w.cylinder(n,p+Vector3(cos(a)*0.85,0.22,sin(a)*0.85),0.18,0.44,w.mats.wood)

const HAN_SHOPS := [
	["BAKIRCI","copper"],["HALICI","carpet"],["BAHARATÇI","spice"],["MEYVE SABUNU","soap"],
	["BADEM EZMESİ","sweet"],["SÜPÜRGECİ","broom"],["AYNACI","mirror"],["LOKUMCU","sweet"],
	["AKTAR","spice"],["KUMAŞÇI","cloth"],["TESPİHÇİ","beads"],["KİTAPÇI","book"],
	["HEDİYELİK","copper"],["KAHVECİ","coffee"],["SEMERCİ","cloth"],["TÜRK KAHVESİ","coffee"],
	["ÇİNİCİ","tile"],["DERİCİ","leather"],["SAATÇİ","mirror"],["ŞEKERCİ","sweet"],
	["OYUNCAKÇI","toy"],["KUYUMCU","gold"],["TATLICI","sweet"],["ATTAR","spice"],
]

func han_goods(kind: String) -> Array:
	match kind:
		"copper": return [Color("b8733e"),Color("c98b4f"),Color("8f5530")]
		"carpet": return [Color("8e2f2b"),Color("2f4a74"),Color("b88a3e")]
		"spice": return [Color("c0392b"),Color("e0a526"),Color("6b8e23")]
		"soap": return [Color("f2c94c"),Color("eb8fb0"),Color("8fd19e")]
		"sweet": return [Color("f3e5c8"),Color("e9a6b8"),Color("c9e3b0")]
		"broom": return [Color("d9b85c"),Color("b38b3a"),Color("e6cf8b")]
		"mirror": return [Color("c8d6dc"),Color("b08d57"),Color("9fb5be")]
		"cloth": return [Color("6c3483"),Color("1f618d"),Color("d35400")]
		"beads": return [Color("5d4037"),Color("1e8449"),Color("b03a2e")]
		"book": return [Color("7b241c"),Color("1a5276"),Color("7d6608")]
		"tile": return [Color("1f5f99"),Color("f2f3f4"),Color("2e8b84")]
		"leather": return [Color("6e3b1f"),Color("3e2414"),Color("a0522d")]
		"toy": return [Color("e74c3c"),Color("3498db"),Color("f1c40f")]
		"gold": return [Color("d4af37"),Color("f5d76e"),Color("b8860b")]
		_: return [Color("4e342e"),Color("8d6e63"),Color("d7ccc8")]

func han_stall(n: Node3D,pos: Vector3,turn: float,shop: Array,index: int) -> void:
	# Open market stall in the courtyard: table, four poles and a cloth roof.
	var s := Node3D.new()
	n.add_child(s)
	s.position=pos
	s.rotation.y=turn
	var goods: Array=han_goods(shop[1])
	w.box(s,Vector3(0,0.45,0),Vector3(3.0,0.9,1.3),w.mats.wood,true)
	for x in [-1.45,1.45]:
		for z in [-0.7,0.7]: w.cylinder(s,Vector3(x,1.3,z),0.05,2.6,w.mats.wood)
	var cloth: Color=[Color("b03a2e"),Color("d4ac0d"),Color("1f618d"),Color("239b56")][index%4]
	w.box(s,Vector3(0,2.62,0),Vector3(3.3,0.06,1.8),w.solid(cloth))
	for k in range(12):
		var g: Color=goods[k%3]
		var p := Vector3(-1.2+(k%6)*0.48,1.0,-0.3+(k/6)*0.6)
		if shop[1] in ["copper","coffee","spice"]:
			w.cylinder(s,p+Vector3(0,0.12,0),0.17,0.24,w.solid(g,0.4,0.5 if shop[1]=="copper" else 0.0))
		else:
			w.box(s,p+Vector3(0,0.09,0),Vector3(0.36,0.18,0.4),w.solid(g))
	for face in [1,-1]:
		var label: Label3D=w.text3d(s,shop[0],Vector3(0,2.3,0.92*face),48,Color("fff3d6"))
		label.double_sided=false
		if face<0: label.rotation.y=PI

var han_rooms: Array=[]

func han_room_row(n: Node3D,face: Vector3,turn: float,count: int,width: float,level: float,shop_i: int) -> int:
	# A row of shop rooms behind a gallery. Local frame: gallery face at z=0, rooms
	# reach back to z=-7.2 along x, a doorway in each front wall, partitions between.
	var row := Node3D.new()
	n.add_child(row)
	row.position=face
	row.rotation.y=turn
	var h: float=4.14 if level<1.0 else 4.9
	var span: float=count*width
	w.box(row,Vector3(0,h+0.15,-3.6),Vector3(span,0.3,7.2),stone,true)
	for i in range(count+1):
		w.box(row,Vector3(-span/2+i*width,h/2,-3.6),Vector3(0.3,h,7.2),brick,true)
	for i in range(count):
		var cx: float=-span/2+(i+0.5)*width
		han_room(row,cx,width,h,HAN_SHOPS[shop_i%HAN_SHOPS.size()],shop_i)
		han_rooms.append({"frame":row,"x":cx,"level":level})
		shop_i+=1
	return shop_i

func han_room(row: Node3D,cx: float,width: float,h: float,shop: Array,index: int) -> void:
	var door: float=2.2
	var door_h: float=2.9
	var side_w: float=(width-door)/2
	# Front wall with an arched doorway, a display window and wooden shutters.
	for sgn in [-1,1]:
		w.box(row,Vector3(cx+sgn*(door/2+side_w/2),h/2,-0.2),Vector3(side_w,h,0.4),brick,true)
	w.box(row,Vector3(cx,(door_h+h)/2,-0.2),Vector3(door,h-door_h,0.4),brick,true)
	arch(row,Vector3(cx,door_h-0.35,0.02),door/2,0.6,0.22,0.46,pale)
	for sgn in [-1,1]:
		w.box(row,Vector3(cx+sgn*(door/2+0.1),door_h/2,0.02),Vector3(0.2,door_h,0.46),pale)
	w.box(row,Vector3(cx+door/2+side_w/2,1.55,0.01),Vector3(side_w*0.7,1.3,0.06),w.mats.glass)
	w.box(row,Vector3(cx+door/2+side_w/2,0.85,0.12),Vector3(side_w*0.8,0.1,0.3),pale)
	w.box(row,Vector3(cx-door/2-side_w/2,1.5,0.06),Vector3(side_w*0.7,1.4,0.1),w.mats.wood)
	w.box(row,Vector3(cx,door_h+0.55,0.05),Vector3(3.0,0.55,0.08),w.solid(Color("243e38")))
	var label: Label3D=w.text3d(row,shop[0],Vector3(cx,door_h+0.55,0.11),54,Color("ecd9a8"))
	label.double_sided=false
	w.box(row,Vector3(cx+1.8,door_h+0.3,0.2),Vector3(0.25,0.35,0.25),w.lamp_glow())
	# Inside: wooden floor, plastered walls, shelves of goods, a counter and warm light.
	var goods: Array=han_goods(shop[1])
	var inside_wall: Material=w.solid(Color("d8c9a8"))
	w.box(row,Vector3(cx,0.03,-3.6),Vector3(width-0.3,0.06,7.0),w.mats.wood)
	w.box(row,Vector3(cx,h/2,-7.05),Vector3(width-0.3,h,0.1),inside_wall)
	for sgn in [-1,1]:
		w.box(row,Vector3(cx+sgn*(width/2-0.2),h/2,-3.6),Vector3(0.1,h,7.0),inside_wall)
		w.box(row,Vector3(cx+sgn*(door/2+side_w/2),h/2,-0.45),Vector3(side_w,h,0.1),inside_wall)
	w.box(row,Vector3(cx,h-0.05,-3.6),Vector3(width-0.3,0.1,7.0),inside_wall)
	for r in range(4):
		var y: float=0.45+r*0.62
		w.box(row,Vector3(cx,y,-6.75),Vector3(width-0.8,0.05,0.5),w.mats.wood)
		for k in range(int((width-1.0)/0.42)):
			han_item(row,Vector3(cx-width/2+0.7+k*0.42,y+0.03,-6.75),shop[1],goods[(k+r+index)%3])
		for sgn in [-1,1]:
			w.box(row,Vector3(cx+sgn*(width/2-0.5),y,-4.2),Vector3(0.5,0.05,4.6),w.mats.wood)
			for k in range(10):
				han_item(row,Vector3(cx+sgn*(width/2-0.5),y+0.03,-6.2+k*0.44),shop[1],goods[(k+r)%3])
	w.box(row,Vector3(cx-0.9,0.5,-3.9),Vector3(2.4,1.0,0.8),w.mats.wood,true)
	w.box(row,Vector3(cx-0.9,1.02,-3.9),Vector3(2.5,0.05,0.9),w.solid(Color("5b3a22")))
	for k in range(4):
		han_item(row,Vector3(cx-1.8+k*0.6,1.05,-3.9),shop[1],goods[k%3])
	if shop[1]=="carpet":
		w.box(row,Vector3(cx+0.9,0.08,-2.6),Vector3(1.8,0.03,2.6),w.solid(goods[index%3]))
		w.box(row,Vector3(cx,2.4,-6.98),Vector3(2.4,1.8,0.04),w.solid(goods[(index+1)%3]))
	w.cylinder(row,Vector3(cx,h-0.45,-3.6),0.03,0.7,w.mats.metal)
	w.box(row,Vector3(cx,h-0.9,-3.6),Vector3(0.35,0.35,0.35),w.lamp_glow())
	var light := OmniLight3D.new()
	light.light_color=Color("ffd39a")
	light.light_energy=1.6
	light.omni_range=6.5
	light.shadow_enabled=false
	row.add_child(light)
	light.position=Vector3(cx,h-1.2,-3.6)

func han_item(row: Node3D,p: Vector3,kind: String,g: Color) -> void:
	match kind:
		"copper","coffee","gold":
			w.cylinder(row,p+Vector3(0,0.13,0),0.13,0.26,w.solid(g,0.35,0.0 if kind=="coffee" else 0.6),0.08)
		"broom":
			w.box(row,p+Vector3(0,0.3,0),Vector3(0.07,0.6,0.07),w.solid(g))
		"mirror":
			w.box(row,p+Vector3(0,0.2,0),Vector3(0.3,0.4,0.04),w.solid(g,0.2,0.4))
		"carpet","cloth","leather":
			w.box(row,p+Vector3(0,0.1,0),Vector3(0.36,0.2,0.32),w.solid(g))
		"tile":
			w.box(row,p+Vector3(0,0.15,0),Vector3(0.3,0.3,0.04),w.solid(g,0.3))
		_:
			w.box(row,p+Vector3(0,0.09,0),Vector3(0.28,0.18,0.24),w.solid(g))

func han_upper_floor(n: Node3D) -> void:
	# The upper gallery is walkable: a floor along both sides and the back, a low
	# balustrade, and a stone stair from the courtyard on the west side.
	for side in [-1,1]:
		w.box(n,Vector3(side*25.65,4.45,0),Vector3(2.7,0.3,60),stone,true)
		for i in range(8):
			var z: float=(i-3.5)*7.5
			if side==-1 and absf(z-11.25)<4.0: continue
			w.box(n,Vector3(side*24.35,5.05,z),Vector3(0.18,0.9,6.4),pale,true)
	w.box(n,Vector3(0,4.45,-28.35),Vector3(54,0.3,3.3),stone,true)
	w.box(n,Vector3(0,4.45,28.35),Vector3(54,0.3,3.3),stone,true)
	for i in range(6):
		w.box(n,Vector3((i-2.5)*7.0,5.05,26.75),Vector3(5.8,0.9,0.18),pale,true)
	for i in range(6):
		w.box(n,Vector3((i-2.5)*7.0,5.05,-26.75),Vector3(5.8,0.9,0.18),pale,true)
	# Stair: an invisible ramp for walking under real stone steps.
	var rise: float=4.44
	var run: float=12.0
	var ramp := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size=Vector3(2.0,0.3,sqrt(rise*rise+run*run))
	shape.shape=box_shape
	ramp.add_child(shape)
	n.add_child(ramp)
	ramp.position=Vector3(-23.3,0.16+rise/2-0.15,14.5+run/2)
	ramp.rotation.x=atan2(rise,run)
	var steps := 18
	for k in range(steps):
		var t: float=(k+0.5)/steps
		var h: float=0.16+rise*(k+1)/steps
		w.box(n,Vector3(-23.3,h/2,14.5+run*(1.0-t)),Vector3(2.0,h,run/steps+0.02),stone)
	w.box(n,Vector3(-23.45,4.45,12.8),Vector3(2.3,0.3,3.4),stone,true)
	# Balustrade around the landing so nobody steps off its open sides.
	w.box(n,Vector3(-23.3,5.05,11.15),Vector3(2.1,0.9,0.18),pale,true)
	w.box(n,Vector3(-22.35,5.05,12.8),Vector3(0.18,0.9,3.4),pale,true)
	for k in range(7):
		var z: float=14.5+run*k/6.0
		var y: float=0.16+rise*(1.0-k/6.0)
		w.cylinder(n,Vector3(-22.35,y+0.5,z),0.05,1.0,w.mats.metal)
	var rail: MeshInstance3D=w.box(n,Vector3(-22.35,0.16+rise/2+1.0,14.5+run/2),Vector3(0.08,0.08,sqrt(rise*rise+run*run)),w.mats.wood)
	rail.rotation.x=atan2(rise,run)
	w.text3d(n,"ÜST KAT ↑",Vector3(-22.2,2.4,27.2),60,Color("ecd9a8")).rotation.y=PI/2

func han_exterior(n: Node3D) -> void:
	# Alternating cut-stone and brick courses, two rows of windows, a cornice,
	# chimneys on the roof and a monumental stone portal at the gate.
	han_facade(n,Vector3(-35,0,0),-PI/2,76.0,[-26.25,-18.75,-11.25,-3.75,3.75,11.25,18.75,26.25],0.0)
	han_facade(n,Vector3(35,0,0),PI/2,76.0,[-26.25,-18.75,-11.25,-3.75,3.75,11.25,18.75,26.25],0.0)
	var back: Array=[]
	for i in range(7): back.append((i-3)*54.0/7)
	han_facade(n,Vector3(0,0,-38),PI,70.0,back,0.0)
	han_facade(n,Vector3(0,0,38),0.0,70.0,[-23.0,-15.5,-8.0,8.0,15.5,23.0],6.6)
	for side in [-1,1]:
		for i in range(8):
			han_chimney(n,Vector3(side*33.2,9.8,(i-3.5)*7.5+2.6))
	for i in range(7):
		han_chimney(n,Vector3((i-3)*54.0/7+2.6,9.8,-36.2))
	# Corner blocks: stone roof and a larger dome each.
	for sx in [-1,1]:
		for sz in [-1,1]:
			w.box(n,Vector3(sx*31,10.1,sz*34),Vector3(8.0,0.2,8.0),stone)
			dome(n,Vector3(sx*31,10.2,sz*34),3.5,2.8)
	# Portal: tall cut-stone frame, pointed arch, stalactite band and inscription.
	var cream: Material=w.solid(Color("e3d7bf"),0.7)
	for sgn in [-1,1]:
		w.box(n,Vector3(sgn*5.6,5.6,38.35),Vector3(1.6,11.2,0.7),stone,true)
	w.box(n,Vector3(0,10.4,38.35),Vector3(12.8,1.6,0.7),stone)
	w.box(n,Vector3(0,7.8,38.1),Vector3(8.0,3.4,0.25),cream)
	arch(n,Vector3(0,4.6,38.45),3.6,3.2,0.6,0.5,pale)
	for k in range(9):
		w.box(n,Vector3(-3.6+k*0.9,9.3,38.45),Vector3(0.7,0.45,0.25),pale)
		w.box(n,Vector3(-3.15+k*0.9,8.95,38.38),Vector3(0.5,0.3,0.2),pale)
	w.box(n,Vector3(0,9.95,38.52),Vector3(6.4,0.7,0.1),w.solid(Color("1f3b33")))
	var title: Label3D=w.text3d(n,"RÜSTEM PAŞA KERVANSARAYI",Vector3(0,9.95,38.6),70,Color("e9d9a6"))
	title.double_sided=false
	w.box(n,Vector3(0,0.12,40.0),Vector3(9.0,0.24,3.2),stone,true)
	for sgn in [-1,1]:
		w.box(n,Vector3(sgn*4.1,0.5,38.9),Vector3(0.8,0.7,1.0),stone,true)

func han_facade(n: Node3D,origin: Vector3,turn: float,length: float,windows: Array,gap: float) -> void:
	var f := Node3D.new()
	n.add_child(f)
	f.position=origin
	f.rotation.y=turn
	var pieces: Array=[[-length/2,length/2]] if gap<=0.0 else [[-length/2,-gap],[gap,length/2]]
	for p in pieces:
		var c: float=(p[0]+p[1])/2
		var l: float=p[1]-p[0]
		w.box(f,Vector3(c,0.6,0.12),Vector3(l,1.2,0.25),stone)
		for y in [2.5,6.7]:
			w.box(f,Vector3(c,y,0.06),Vector3(l,0.42,0.12),stone)
		w.box(f,Vector3(c,4.6,0.14),Vector3(l,0.55,0.28),stone)
		w.box(f,Vector3(c,9.6,0.12),Vector3(l,0.45,0.25),stone)
		w.box(f,Vector3(c,10.05,0.28),Vector3(l+0.4,0.4,0.55),pale)
	var glass: Material=w.mats.glass
	for x in windows:
		# Ground floor: small barred window in a stone frame.
		w.box(f,Vector3(x,2.0,0.05),Vector3(1.5,1.7,0.12),stone)
		w.box(f,Vector3(x,2.0,0.12),Vector3(1.0,1.2,0.04),glass)
		for k in range(4):
			w.box(f,Vector3(x-0.375+k*0.25,2.0,0.17),Vector3(0.04,1.2,0.04),w.mats.metal)
		# Upper floor: tall window under a pointed brick-and-stone relieving arch.
		w.box(f,Vector3(x,7.0,0.12),Vector3(1.1,1.7,0.04),glass)
		w.box(f,Vector3(x,6.1,0.15),Vector3(1.5,0.14,0.3),pale)
		for sgn in [-1,1]:
			w.box(f,Vector3(x+sgn*0.65,7.0,0.08),Vector3(0.2,1.8,0.16),stone)
		arch(f,Vector3(x,7.85,0.1),0.65,0.65,0.25,0.2,pale)

func han_chimney(n: Node3D,p: Vector3) -> void:
	w.cylinder(n,p+Vector3(0,0.9,0),0.32,1.8,stone)
	w.cylinder(n,p+Vector3(0,2.05,0),0.42,0.5,lead,0.05)

func han_fountain(n: Node3D,pos: Vector3,turn: float) -> void:
	# A large marble wall fountain (çeşme) in the gate passage: pointed niche,
	# carved tablet, spout and stone trough under a small eave.
	var f := Node3D.new()
	n.add_child(f)
	f.position=pos
	f.rotation.y=turn
	var marble: Material=w.solid(Color("ebe5d8"),0.35)
	var vein: Material=w.solid(Color("d6cdbb"),0.4)
	w.box(f,Vector3(0,2.6,0.2),Vector3(4.6,5.2,0.4),marble,true)
	w.box(f,Vector3(0,2.0,0.36),Vector3(2.4,2.8,0.1),vein)
	arch(f,Vector3(0,3.4,0.42),1.2,1.1,0.22,0.16,marble)
	for sgn in [-1,1]:
		w.cylinder(f,Vector3(sgn*1.75,2.2,0.5),0.16,4.0,marble)
		w.box(f,Vector3(sgn*1.75,0.25,0.5),Vector3(0.45,0.5,0.45),marble)
		w.box(f,Vector3(sgn*1.75,4.25,0.5),Vector3(0.45,0.3,0.45),marble)
		for k in range(3):
			w.box(f,Vector3(sgn*1.05,1.0+k*0.9,0.42),Vector3(0.36,0.36,0.05),vein)
	w.box(f,Vector3(0,4.75,0.4),Vector3(3.2,0.6,0.12),w.solid(Color("2b4a3f")))
	var verse: Label3D=w.text3d(f,"HAYRAT ÇEŞME · 1561",Vector3(0,4.75,0.48),46,Color("e9d9a6"))
	verse.double_sided=false
	var eave: MeshInstance3D=w.box(f,Vector3(0,5.35,0.7),Vector3(5.2,0.16,1.2),lead)
	eave.rotation.x=0.18
	w.box(f,Vector3(0,5.2,0.35),Vector3(5.0,0.25,0.5),marble)
	w.cylinder(f,Vector3(0,1.55,0.62),0.07,0.4,w.solid(Color("b08d57"),0.3,0.8)).rotation.x=PI/2
	w.box(f,Vector3(0,1.05,0.84),Vector3(0.05,0.95,0.05),w.solid(Color("9fd3e6"),0.05))
	w.box(f,Vector3(0,0.3,0.95),Vector3(2.6,0.6,0.9),marble,true)
	w.box(f,Vector3(0,0.55,0.95),Vector3(2.3,0.06,0.65),w.solid(Color("5fa8c4"),0.05))
	for sgn in [-1,1]:
		w.box(f,Vector3(sgn*2.0,0.25,0.95),Vector3(0.8,0.5,0.6),marble,true)

func synagogue() -> void:
	var n := root("sinagog",Vector3(-210,0,0))
	var ochre: Material=w.solid(Color("e6c477"))
	var terracotta: Material=w.solid(Color("b96f57"))
	facade(n,28,44,13,ochre)
	for side in [-1,1]:
		for y in [1.5,3.3,5.2,7.1,9.0,11.0,13.0]:
			w.box(n,Vector3(side*10,y,22.3),Vector3(7.6,0.3,0.2),terracotta)
		w.box(n,Vector3(side*10,15,19),Vector3(7,7,7),ochre)
		arch(n,Vector3(side*10,16,22.6),1.6,2.4,0.3,0.3,terracotta)
		dome(n,Vector3(side*10,18.6,19),3.8,3.4)
	arch(n,Vector3(0,8.3,22.2),5.3,6.2,0.7,0.4,terracotta)
	window(n,Vector3(0,9,22.3),6.3,5.5)
	for x in [-3,0,3]:
		if x!=0: w.box(n,Vector3(x,2,22.3),Vector3(2,4,0.3),w.mats.wood)
		arch(n,Vector3(x,4,22.5),1.1,1.5,0.25,0.3,terracotta)
	# Six-point star composed of two triangles at the large central window.
	for flip in [0,1]:
		for i in range(3):
			var a: float=i*TAU/3-PI/2+flip*PI
			var b: float=(i+1)*TAU/3-PI/2+flip*PI
			beam(n,Vector3(cos(a)*1.2,11+sin(a)*1.2,22.6),Vector3(cos(b)*1.2,11+sin(b)*1.2,22.6),0.055,pale)
	for side in [-1,1]:
		var roof: MeshInstance3D=w.box(n,Vector3(side*7,15.5,-1),Vector3(15,0.25,43),lead)
		roof.rotation.z=-side*0.26

func bridge(spec: Dictionary) -> void:
	var id: String=spec.id
	var length: float=spec.length
	var arches: int=int(spec.arches)
	var n := root(id,Vector3(spec.pos[0],0,spec.pos[1]))
	n.rotation.y=spec.angle
	w.box(n,Vector3(0,-0.28,0),Vector3(10,0.56,length+4),stone,true)
	w.box(n,Vector3(0,0.025,0),Vector3(8,0.05,length+4),w.mats.paving)
	var span: float=length/arches
	for side in [-1,1]:
		w.box(n,Vector3(side*4.7,0.65,0),Vector3(0.5,1.3,length),pale,true)
		var face := Node3D.new()
		n.add_child(face)
		face.position.x=side*4.75
		face.rotation.y=PI/2
		for i in range(arches):
			var x: float=-length/2+(i+0.5)*span
			arch(face,Vector3(x,-3.6,0),span*0.43,2.8,0.7,0.6,stone)
		for i in range(arches+1):
			var x: float=-length/2+i*span
			w.box(face,Vector3(x,-2.7,0),Vector3(span*0.14,4.5,0.8),stone)
			w.cylinder(n,Vector3(side*5.0,-2.8,-length/2+i*span),0.9,3.5,stone,0.35)
	if id=="meric":
		var kiosk := Node3D.new()
		n.add_child(kiosk)
		kiosk.position=Vector3(6.5,0,0)
		w.box(kiosk,Vector3(0,-0.3,0),Vector3(4.5,0.6,5),stone,true)
		for x in [-1.7,1.7]:
			for dz in [-1.8,1.8]: w.cylinder(kiosk,Vector3(x,1.8,dz),0.18,3.6,pale)
		arch(kiosk,Vector3(0,3.2,1.8),1.5,1.2,0.25,0.3,pale)
		dome(kiosk,Vector3(0,4.1,0),2.5,1.5)
	bridge_arches[id]=arches

func station() -> void:
	var n := root("karaagac",Vector3(-130,0,470))
	var warm: Material=w.solid(Color("d5bf9c"))
	# Two wings flank the central hall, which is open to walk through to the platform.
	for side in [-1,1]:
		var wing := Node3D.new()
		n.add_child(wing)
		wing.position=Vector3(side*25.5,0,0)
		facade(wing,29,19,10.8,warm)
	for side in [-1,1]:
		var tower := Node3D.new()
		n.add_child(tower)
		tower.position=Vector3(side*13,0,-3)
		w.cylinder(tower,Vector3(0,13,0),3,4,warm)
		for i in range(8):
			var angle: float=i*TAU/8
			var face := Node3D.new()
			tower.add_child(face)
			face.position=Vector3(sin(angle)*3.05,0,cos(angle)*3.05)
			face.rotation.y=angle
			window(face,Vector3(0,13,0),1.0,2.0)
		dome(tower,Vector3(0,15.2,0),3.8,4)
		for zside in [-1,1]:
			var roof: MeshInstance3D=w.box(n,Vector3(side*27,11.8,zside*5),Vector3(28,0.3,11),w.mats.roof)
			roof.rotation.x=zside*0.27
	var center := Node3D.new()
	n.add_child(center)
	center.position=Vector3(0,0,1)
	station_hall(center,warm)
	window(center,Vector3(0,7.2,10.72),5,3.5)
	for x in [-9,9]: window(center,Vector3(x,4,10.7),1.5,5)
	for zside in [-1,1]:
		var roof: MeshInstance3D=w.box(center,Vector3(0,13.6,zside*5),Vector3(25,0.3,12),w.mats.roof)
		roof.rotation.x=zside*0.3
	for x in range(-35,36,7): w.box(n,Vector3(x,12,-7),Vector3(0.5,2.5,0.55),pale)
	w.text3d(n,"KARAAĞAÇ",Vector3(0,11.1,11.9),70,Color("493e33"))
	for z in [-19,-23]:
		for rail in [-0.72,0.72]: w.box(n,Vector3(0,0.12,z+rail),Vector3(2*TRACK_END+30,0.18,0.08),w.mats.metal)
		for x in range(-int(TRACK_END)-14,int(TRACK_END)+15,2): w.box(n,Vector3(x,0.02,z),Vector3(0.22,0.12,2.1),w.mats.wood)
	# Platform with a canopy, then a train waiting on the near track.
	w.box(n,Vector3(0,0.35,-14.5),Vector3(90,0.7,5),w.mats.paving,true)
	for x in range(-40,41,10):
		w.cylinder(n,Vector3(x,2.4,-13.5),0.14,3.4,w.mats.metal)
	w.box(n,Vector3(0,4.15,-14.2),Vector3(90,0.18,5.6),w.mats.roof)
	# A gentle ramp from the hall's back door up onto the platform.
	var ramp: MeshInstance3D=w.box(n,Vector3(0,0.3,-10.75),Vector3(8,0.2,2.65),w.mats.paving,true)
	ramp.rotation.x=-atan2(0.7,2.5)
	platform_details(n)
	train=build_train(n)

func station_hall(c: Node3D,warm: Material) -> void:
	# Waiting hall: front door from the square, back door to the platform.
	var h := 12.0
	for side in [-1,1]:
		w.box(c,Vector3(side*10.75,h/2,0),Vector3(0.5,h,21),warm,true)
		for z in [10.25,-10.25]:
			w.box(c,Vector3(side*6.5,h/2,z),Vector3(8.5,h,0.5),warm,true)
	for z in [10.25,-10.25]:
		w.box(c,Vector3(0,(h+4.2)/2,z),Vector3(4.5,h-4.2,0.5),warm,true)
		arch(c,Vector3(0,4.2,z),2.0,1.0,0.3,0.6,pale)
	w.box(c,Vector3(0,h+0.2,0),Vector3(22,0.4,21),warm)
	w.box(c,Vector3(0,0.05,0),Vector3(21,0.1,20),w.mats.paving)
	w.box(c,Vector3(0,h-0.4,0),Vector3(21,0.2,20),w.solid(Color("e9e1cf")))
	# Ticket office, benches, a station clock and hanging lamps.
	w.box(c,Vector3(-8.6,1.1,0),Vector3(3,2.2,9),w.mats.wood,true)
	w.box(c,Vector3(-7.05,2.4,0),Vector3(0.1,1.2,8),w.mats.glass)
	w.text3d(c,"BİLET",Vector3(-7.0,3.5,0),40,Color("3b2c20")).rotation.y=PI/2
	for z in [-5.0,-1.5,2.0,5.5]:
		for x in [3.0,7.5]:
			for i in range(4): w.box(c,Vector3(x,0.48,z+i*0.12-0.2),Vector3(3.2,0.05,0.1),w.mats.wood)
			w.box(c,Vector3(x,0.8,z+0.3),Vector3(3.2,0.6,0.06),w.mats.wood)
	w.cylinder(c,Vector3(0,8.2,-9.85),1.0,0.12,w.solid(Color("f2eee3")),1.0).rotation.x=PI/2
	for a in [0.0,PI/2]:
		var hand: MeshInstance3D=w.box(c,Vector3(0,8.2,-9.75),Vector3(0.08,0.75,0.03),w.mats.metal)
		hand.rotation.z=a+0.5
	for x in [-5.0,0.0,5.0]:
		for z in [-5.0,5.0]:
			w.box(c,Vector3(x,9.0,z),Vector3(0.4,0.5,0.4),w.lamp_glow())
	var light := OmniLight3D.new()
	c.add_child(light)
	light.position=Vector3(0,8,0)
	light.light_color=Color("ffe2b0")
	light.light_energy=1.8
	light.omni_range=18

func platform_details(n: Node3D) -> void:
	# Platform furniture: edge line, benches, lamps, name boards, clock, luggage carts,
	# a departures board, a water crane and a few planters, so the station feels used.
	var yellow: Material=w.solid(Color("d8b02a"),0.7)
	var green: Material=w.solid(Color("2f4a36"),0.6)
	var sign: Material=w.solid(Color("1f3557"),0.5)
	w.box(n,Vector3(0,0.71,-16.75),Vector3(90,0.02,0.3),yellow)
	w.box(n,Vector3(0,0.71,-12.2),Vector3(90,0.02,0.12),w.solid(Color("b8b2a4")))
	for x in range(-40,41,10):
		var lamp := Vector3(x+5,0.7,-12.6)
		if absf(lamp.x)>44: continue
		w.cylinder(n,lamp+Vector3(0,1.6,0),0.06,3.2,green)
		w.box(n,lamp+Vector3(0,3.3,0),Vector3(0.36,0.36,0.36),w.lamp_glow())
	for x in [-32.0,-18.0,-4.0,22.0,36.0]:
		for i in range(4): w.box(n,Vector3(x,1.18,-12.9+i*0.12),Vector3(2.4,0.05,0.1),w.mats.wood)
		w.box(n,Vector3(x,1.5,-12.4),Vector3(2.4,0.5,0.06),w.mats.wood)
		for dx in [-1.0,1.0]: w.box(n,Vector3(x+dx,0.95,-12.7),Vector3(0.08,0.5,0.5),green)
	for x in [-26.0,12.0,30.0]:
		w.box(n,Vector3(x,3.4,-14.2),Vector3(4.2,0.8,0.12),sign)
		w.text3d(n,"KARAAĞAÇ",Vector3(x,3.4,-14.13),40,Color("f2f2ee"))
		var back: Label3D=w.text3d(n,"KARAAĞAÇ",Vector3(x,3.4,-14.27),40,Color("f2f2ee"))
		back.rotation.y=PI
		for dx in [-1.9,1.9]: w.cylinder(n,Vector3(x+dx,3.9,-14.2),0.03,1.0,w.mats.metal)
	w.cylinder(n,Vector3(-10,3.3,-14.2),0.55,0.14,w.solid(Color("f2eee3")),0.55).rotation.x=PI/2
	w.cylinder(n,Vector3(-10,3.3,-14.2),0.6,0.1,w.mats.metal).rotation.x=PI/2
	w.box(n,Vector3(4,2.3,-12.25),Vector3(3.4,1.6,0.15),w.solid(Color("15181c"),0.4))
	w.text3d(n,"KALKIŞ\n09:40  EDİRNE GARI\n11:15  UZUNKÖPRÜ\n14:05  KAPIKULE",Vector3(4,2.3,-12.33),18,Color("ffcf55")).rotation.y=PI
	for x in [-14.0,26.0]:
		w.box(n,Vector3(x,1.25,-12.9),Vector3(1.8,0.12,1.0),w.mats.wood)
		for dz in [-0.45,0.45]:
			for dx in [-0.7,0.7]: w.cylinder(n,Vector3(x+dx,0.95,-12.9+dz),0.18,0.08,w.mats.metal).rotation.x=PI/2
		w.box(n,Vector3(x-0.2,1.6,-12.9),Vector3(0.7,0.5,0.5),w.solid(Color("6b4b2e")))
		w.box(n,Vector3(x+0.4,1.5,-12.9),Vector3(0.5,0.35,0.4),w.solid(Color("3a4a5a")))
	for x in [-42.0,-38.0,40.0]:
		w.cylinder(n,Vector3(x,1.1,-12.6),0.45,0.8,w.solid(Color("8a5a3a")),0.55)
		w.cylinder(n,Vector3(x,1.7,-12.6),0.6,0.7,w.solid(Color("3e6a2c"),0.9),0.2)
	var crane := Vector3(-48,0,-21)
	w.cylinder(n,crane+Vector3(0,2.2,0),0.22,4.4,green)
	w.box(n,crane+Vector3(0,4.3,1.0),Vector3(0.25,0.25,2.2),green)
	w.cylinder(n,Vector3(-58,4,-27),2.2,3.0,w.solid(Color("5b4434")))
	for a in range(4): w.cylinder(n,Vector3(-58+cos(a*PI/2)*1.8,1.25,-27+sin(a*PI/2)*1.8),0.15,2.5,w.mats.metal)

func build_train(n: Node3D) -> Node3D:
	# A generic steam locomotive and two coaches; no operator livery is copied.
	var t := Node3D.new()
	t.name="Train"
	t.set_meta("moving",true)
	n.add_child(t)
	t.position=Vector3(TRAIN_REST,0.3,-19)
	var body: Material=w.solid(Color("7a2a22"),0.6)
	var cream: Material=w.solid(Color("e2d6b8"),0.7)
	var black: Material=w.solid(Color("1d1d1f"),0.5,0.3)
	w.cylinder(t,Vector3(9,2.3,0),1.15,7.0,black).rotation.z=PI/2
	w.box(t,Vector3(4.6,2.6,0),Vector3(3.2,3.4,2.8),black)
	w.box(t,Vector3(4.6,4.4,0),Vector3(3.6,0.25,3.1),black)
	w.cylinder(t,Vector3(11.4,4.0,0),0.35,1.6,black)
	w.box(t,Vector3(8.3,0.9,0),Vector3(9.5,0.6,2.6),black)
	for x in [6.5,8.4,10.3]:
		for z in [-1.3,1.3]: w.cylinder(t,Vector3(x,0.75,z),0.75,0.2,w.solid(Color("8c2018"),0.5,0.4)).rotation.x=PI/2
	for k in range(2):
		var x0: float=-7.0-k*15.5
		w.box(t,Vector3(x0,2.3,0),Vector3(14,2.9,2.9),body,true)
		w.box(t,Vector3(x0,3.95,0),Vector3(14.2,0.4,3.0),cream)
		w.box(t,Vector3(x0,0.75,0),Vector3(13,0.5,2.4),black)
		for i in range(6):
			for z in [-1.47,1.47]:
				w.box(t,Vector3(x0-5+i*2,2.75,z),Vector3(1.3,1.0,0.05),w.mats.glass)
		for x in [x0-5.5,x0+5.5]:
			for z in [-1.2,1.2]: w.cylinder(t,Vector3(x,0.5,z),0.5,0.2,black).rotation.x=PI/2
		for i in range(4): w.box(t,Vector3(x0-4.5+i*3,1.9,0),Vector3(0.9,0.9,2.4),w.solid(Color("5a3a2a"),0.8))
	# Doors on the platform side of both coaches, lit so they read from the platform.
	for x in [-1.2,-16.7]:
		w.box(t,Vector3(x,1.9,1.47),Vector3(1.1,2.3,0.06),w.mats.wood)
		w.box(t,Vector3(x,3.25,1.5),Vector3(0.9,0.18,0.06),w.lamp_glow())
		w.box(t,Vector3(x,0.45,2.0),Vector3(1.2,0.12,0.7),w.mats.metal)
	w.text3d(t,"E · TRENE BİN",Vector3(-1.2,3.7,1.6),34,Color("f4e7c4"))
	return t

func train_door() -> Vector3:
	return train.global_transform*Vector3(-1.2,0.0,2.6)

func arena() -> void:
	var n := root("kirkpinar",Vector3(70,0,-515))
	w.box(n,Vector3(0,0.03,0),Vector3(80,0.06,48),w.solid(Color("526934")))
	for side in [-1,1]:
		for row in range(4):
			w.box(n,Vector3(side*(42+row*1.4),row*0.6,0),Vector3(1.4,0.6,52),stone,true)
			for z in range(-24,25,2): w.box(n,Vector3(side*(42+row*1.4),row*0.6+0.4,z),Vector3(0.8,0.12,0.9),w.solid(Color("8d3438")))
	w.text3d(n,"KIRKPINAR ER MEYDANI",Vector3(0,3.8,27),120,Color("ded1af"))
	for x in [-8,8]:
		w.cylinder(n,Vector3(x,2,27),0.1,4,w.mats.metal)
		w.box(n,Vector3(x+0.9,3.6,27),Vector3(1.8,0.9,0.03),w.solid(Color("ae2434")))

func build() -> void:
	selimiye()
	old_mosque()
	three_balconies()
	bayezid()
	justice()
	bedesten()
	bazaar()
	caravan()
	synagogue()
	for spec in w.layout.bridges: bridge(spec)
	station()
	arena()
