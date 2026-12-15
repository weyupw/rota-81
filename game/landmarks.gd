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
const InteriorScript = preload("res://heritage_interiors.gd")

func _init(world: Node3D) -> void:
	w=world
	var stone_material := ShaderMaterial.new()
	stone_material.shader=load("res://stone.gdshader")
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

func arcade(n: Node3D,p: Vector3,bays: int,step: float,rotation_y: float=0.0,level: float=0.0,roof_domes: bool=true) -> void:
	var row := Node3D.new()
	n.add_child(row)
	row.position=p+Vector3(0,level,0)
	row.rotation.y=rotation_y
	if not roof_domes: row.scale.y=0.62
	for i in range(bays+1): w.cylinder(row,Vector3((i-bays/2.0)*step,2.6,0),0.29,5.2,pale)
	for i in range(bays):
		var x: float=(i-(bays-1)/2.0)*step
		arch(row,Vector3(x,5.0,0),step/2-0.25,2,0.3,0.5,stone)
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
	# Long vaulted street, intentionally compressed length; walkable central passage.
	for side in [-1,1]:
		w.box(n,Vector3(side*7,3.7,0),Vector3(7,7.4,90),stone,true)
		for i in range(15):
			var z: float=-42+i*6
			w.box(n,Vector3(side*3.45,2,z),Vector3(0.12,3.5,4.7),w.mats.wood)
			w.box(n,Vector3(side*4.2,0.85,z),Vector3(1.4,1.7,4.4),brick,true)
	for i in range(16): arch(n,Vector3(0,5.3,-45+i*6),3.5,2.6,0.6,0.7,pale)
	w.box(n,Vector3(0,8.8,0),Vector3(22,0.45,92),lead)
	w.text3d(n,"ALİ PAŞA ÇARŞISI",Vector3(0,6,46),80,Color("d7c4a0"))

func caravan() -> void:
	var n := root("rustem",Vector3(210,0,-5))
	w.box(n,Vector3(0,0.08,0),Vector3(70,0.16,76),w.mats.paving)
	for side in [-1,1]:
		w.box(n,Vector3(side*31,5,0),Vector3(8,10,76),brick,true)
		w.box(n,Vector3(side*19,5,34),Vector3(30,10,8),brick,true)
	w.box(n,Vector3(0,5,-34),Vector3(70,10,8),brick,true)
	for level in [0,4.5]:
		arcade(n,Vector3(-25,0,0),9,7.5,PI/2,level,level>0)
		arcade(n,Vector3(25,0,0),9,7.5,-PI/2,level,level>0)
		arcade(n,Vector3(0,0,-27),7,7,PI,level,level>0)
	for y in [1,3,5,7,9]:
		for side in [-1,1]:
			w.box(n,Vector3(side*35.05,y,0),Vector3(0.1,0.22,76),pale)
	arch(n,Vector3(0,4.5,38),3.9,3.5,0.7,1.5,pale)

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
	facade(n,80,19,10.8,warm)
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
	facade(center,22,21,12,warm)
	window(center,Vector3(0,4.5,10.72),7,8)
	for x in [-9,9]: window(center,Vector3(x,4,10.7),1.5,5)
	for zside in [-1,1]:
		var roof: MeshInstance3D=w.box(center,Vector3(0,13.6,zside*5),Vector3(25,0.3,12),w.mats.roof)
		roof.rotation.x=zside*0.3
	for x in range(-35,36,7): w.box(n,Vector3(x,12,-7),Vector3(0.5,2.5,0.55),pale)
	w.text3d(n,"KARAAĞAÇ",Vector3(0,11.1,11.9),70,Color("493e33"))
	for z in [-19,-23]:
		for rail in [-0.72,0.72]: w.box(n,Vector3(0,0.12,z+rail),Vector3(115,0.18,0.08),w.mats.metal)
		for x in range(-56,57,2): w.box(n,Vector3(x,0.02,z),Vector3(0.22,0.12,2.1),w.mats.wood)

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
