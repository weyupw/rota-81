extends Node3D
## Original T10X exterior study from the official Togg catalogue.
## Metres; nose is -Z, matching Godot's forward axis and the driving camera.
const LENGTH := 4.599
const WIDTH := 1.886
const HEIGHT := 1.676
const WHEELBASE := 2.890
var wheels: Array[Node3D] = []
var front_pivots: Array[Node3D] = []
var brake_material: StandardMaterial3D
var paint_material: StandardMaterial3D
var w: Node3D

func material(color: String, rough: float = 0.35, metal: float = 0.0) -> StandardMaterial3D:
	return w.solid(Color(color),rough,metal)

func glowing(color: String) -> StandardMaterial3D:
	var m: StandardMaterial3D=material(color).duplicate()
	m.emission_enabled=true
	m.emission=Color(color)
	m.emission_energy_multiplier=1.8
	return m

func mesh_surface(points: Array[Vector3], faces: Array, mat: Material, smooth: bool=false) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in faces:
		for i in [0,1,2,0,2,3]:
			tool.set_smooth_group(0 if smooth else -1)
			tool.add_vertex(points[f[i]])
	tool.generate_normals()
	var instance := MeshInstance3D.new()
	instance.mesh=tool.commit()
	instance.material_override=mat
	add_child(instance)
	return instance

func loft(sections: Array, mat: Material) -> void:
	var vertices: Array[Vector3]=[]
	# z, half width, bottom, shoulder, crown; chamfered eight-sided cross-section.
	for s in sections:
		for p in [Vector2(-s[1]*0.83,s[2]),Vector2(-s[1],s[2]+0.10),Vector2(-s[1],s[3]),Vector2(-s[1]*0.85,s[4]),Vector2(s[1]*0.85,s[4]),Vector2(s[1],s[3]),Vector2(s[1],s[2]+0.1),Vector2(s[1]*0.83,s[2])]:
			vertices.append(Vector3(p.x,p.y,s[0]))
	var faces: Array=[]
	for j in range(sections.size()-1):
		for k in range(8):
			faces.append([j*8+k,j*8+(k+1)%8,(j+1)*8+(k+1)%8,(j+1)*8+k])
	for k in range(1,7):
		faces.append([0,k+1,k,0])
		var last: int=(sections.size()-1)*8
		faces.append([last,last+k,last+k+1,last])
	mesh_surface(vertices,faces,mat,true)

func bar(a: Vector3,b: Vector3,radius: float,mat: Material,parent: Node3D=self) -> void:
	var rod: MeshInstance3D=w.cylinder(parent,(a+b)*0.5,radius,a.distance_to(b),mat)
	var direction := (b-a).normalized()
	rod.quaternion=Quaternion(Vector3.UP,direction)

func build(world: Node3D) -> void:
	w=world
	name="ToggT10X"
	var paint: StandardMaterial3D=material("376979",0.24,0.65).duplicate()
	paint_material=paint
	var black := material("10181c",0.36)
	var glass := material("182b36",0.12,0.65)
	var chrome := material("c0c9cc",0.2,0.9)
	var white := glowing("e5f8ff")
	brake_material=glowing("e82130").duplicate()
	loft([[-2.2995,0.77,0.41,0.86,0.92],[-2.15,0.90,0.32,0.95,1.04],[-1.65,0.943,0.30,1.02,1.10],[-0.95,0.943,0.30,1.02,1.13],[0.4,0.943,0.30,1.03,1.13],[1.5,0.943,0.31,1.04,1.16],[2.15,0.9,0.38,1.04,1.11],[2.2995,0.80,0.45,0.98,1.02]],paint)
	loft([[-1.07,0.81,1.04,1.09,1.12],[-0.48,0.74,1.05,1.54,1.63],[0.1,0.75,1.05,1.60,1.676],[1.35,0.74,1.05,1.57,1.65],[2.17,0.79,1.02,1.10,1.15]],glass)
	loft([[-0.47,0.745,1.60,1.62,1.65],[0.1,0.755,1.64,1.65,1.676],[1.13,0.747,1.61,1.63,1.66]],paint)
	# Roof rails, A/B/C pillars, belt line and four separate door outlines.
	for side in [-1,1]:
		var x: float=side*0.94
		bar(Vector3(side*0.77,1.10,-1.04),Vector3(side*0.65,1.61,-0.46),0.038,paint)
		bar(Vector3(side*0.75,1.11,0.17),Vector3(side*0.65,1.63,0.17),0.048,black)
		bar(Vector3(side*0.78,1.10,2.12),Vector3(side*0.65,1.60,1.35),0.085,paint)
		bar(Vector3(side*0.68,1.69,-0.3),Vector3(side*0.68,1.69,1.1),0.017,chrome)
		bar(Vector3(x,1.06,-1.1),Vector3(x,1.08,1.75),0.012,chrome)
		bar(Vector3(x,0.4,-0.98),Vector3(x,0.4,1.06),0.047,black)
		for z in [-0.95,0.16,1.11]:
			bar(Vector3(x+side*0.002,0.49,z),Vector3(x+side*0.002,1.01,z),0.006,black)
		for z in [-0.02,0.95]:
			w.box(self,Vector3(x+side*0.008,0.98,z),Vector3(0.045,0.034,0.16),chrome)
		bar(Vector3(side*0.83,1.16,-0.8),Vector3(side*1.02,1.19,-0.76),0.025,black)
		w.box(self,Vector3(side*1.035,1.22,-0.77),Vector3(0.22,0.12,0.28),paint)
		w.box(self,Vector3(side*1.04,1.22,-0.62),Vector3(0.17,0.085,0.018),chrome)
	# T10X face: vertical chrome grille, narrow headlamps, descending DRLs.
	w.box(self,Vector3(0,0.72,-2.269),Vector3(1.26,0.32,0.07),black)
	for x in range(-6,7):
		bar(Vector3(x*0.09,0.60,-2.312),Vector3(x*0.09,0.86,-2.312),0.009,chrome)
	w.box(self,Vector3(0,0.40,-2.22),Vector3(1.25,0.1,0.09),black)
	for side in [-1,1]:
		w.box(self,Vector3(side*0.68,0.91,-2.32),Vector3(0.33,0.075,0.045),black)
		bar(Vector3(side*0.51,0.94,-2.35),Vector3(side*0.83,0.94,-2.28),0.018,white)
		bar(Vector3(side*0.84,0.89,-2.29),Vector3(side*0.84,0.59,-2.29),0.017,white)
		bar(Vector3(side*0.84,0.59,-2.29),Vector3(side*0.68,0.59,-2.34),0.016,white)
		bar(Vector3(side*0.83,0.60,-2.13),Vector3(side*0.66,0.61,-2.24),0.025,black)
		bar(Vector3(side*0.12,0.91,-2.312),Vector3(0,0.83,-2.32),0.011,chrome)
		bar(Vector3(0,0.83,-2.32),Vector3(side*0.12,0.78,-2.312),0.011,chrome)
	# Continuous rear light strip and clearly different rear fascia.
	bar(Vector3(-0.79,1.00,2.33),Vector3(0.79,1.00,2.33),0.025,brake_material)
	for side in [-1,1]:
		bar(Vector3(side*0.79,1.0,2.33),Vector3(side*0.88,0.94,2.22),0.034,brake_material)
		bar(Vector3(side*0.78,0.94,2.34),Vector3(side*0.56,0.94,2.34),0.028,brake_material)
	w.box(self,Vector3(0,0.44,2.21),Vector3(1.45,0.15,0.1),black)
	w.box(self,Vector3(0,1.60,1.49),Vector3(1.48,0.065,0.30),paint)
	var badge: Label3D=w.text3d(self,"T O G G",Vector3(0,0.88,2.34),28,Color("dbe4e5"))
	badge.pixel_size=0.002
	var type_badge: Label3D=w.text3d(self,"T10X",Vector3(-0.58,0.86,2.34),22,Color.WHITE)
	type_badge.pixel_size=0.002
	for end in [-1,1]:
		w.box(self,Vector3(0,0.55,end*2.31),Vector3(0.52,0.115,0.016),material("f3f2e7"))
		var plate: Label3D=w.text3d(self,"22 ROTA 81",Vector3(0,0.55,end*2.325),28,Color("18212c"))
		plate.pixel_size=0.0019
		plate.rotation.y=PI if end==-1 else 0.0
	for side in [-1,1]:
		for z in [-WHEELBASE/2,WHEELBASE/2]:
			create_wheel(side,z,black,chrome)
	var front := Marker3D.new()
	front.name="Front"
	front.position=Vector3(0,0.75,-LENGTH/2)
	add_child(front)
	var rear := Marker3D.new()
	rear.name="Rear"
	rear.position=Vector3(0,0.75,LENGTH/2)
	add_child(rear)

func create_wheel(side: int,z: float,rubber: Material,chrome: Material) -> void:
	var pivot := Node3D.new()
	add_child(pivot)
	pivot.position=Vector3(side*0.91,0.37,z)
	if z<0: front_pivots.append(pivot)
	var wheel := Node3D.new()
	pivot.add_child(wheel)
	wheels.append(wheel)
	var tyre: MeshInstance3D=w.cylinder(wheel,Vector3.ZERO,0.37,0.24,rubber)
	tyre.rotation.z=PI/2
	var rim: MeshInstance3D=w.cylinder(wheel,Vector3(side*0.125,0,0),0.265,0.015,material("30383d",0.3,0.7))
	rim.rotation.z=PI/2
	for i in range(10):
		var a: float=i*TAU/10
		bar(Vector3(side*0.138,cos(a)*0.065,sin(a)*0.065),Vector3(side*0.138,cos(a+0.15)*0.245,sin(a+0.15)*0.245),0.016,chrome,wheel)
	var hub: MeshInstance3D=w.cylinder(wheel,Vector3(side*0.145,0,0),0.06,0.026,chrome)
	hub.rotation.z=PI/2
	# Dark cladding follows the wheel opening rather than a rectangular wheel block.
	for i in range(20):
		var a: float=i*PI/20
		var b: float=(i+1)*PI/20
		bar(Vector3(side*0.963,0.37+sin(a)*0.43,z+cos(a)*0.43),Vector3(side*0.963,0.37+sin(b)*0.43,z+cos(b)*0.43),0.028,rubber)

func animate(speed: float,steer: float,delta: float,braking: bool) -> void:
	for pivot in front_pivots: pivot.rotation.y=steer
	for wheel in wheels: wheel.rotation.x-=speed*delta/0.37
	brake_material.emission_energy_multiplier=3.5 if braking else 0.9

func set_paint(color: String) -> void:
	paint_material.albedo_color=Color(color)
