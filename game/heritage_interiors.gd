extends RefCounted
## Architecture-specific rooms. See REALISM.md for sources and remaining differences.
var l: RefCounted
var w: Node3D
var plaster: Material
var stone: Material
var dark: Material
var brass: Material
var wood: Material
var red: Material
var room_id := ""

func build(landmarks: RefCounted,n: Node3D,width: float,depth: float,height: float,outer: Material) -> void:
	l=landmarks; w=l.w; room_id=str(n.name)
	plaster=w.surface("concrete_layers_02",Color("d0c9b8"),0.20)
	stone=w.surface("concrete_layers_02",Color("b5ab97"),0.30)
	dark=w.solid(Color("282727"),0.8)
	brass=w.solid(Color("766342"),0.36,0.65)
	wood=w.solid(Color("49352b"),0.78)
	red=w.surface("concrete_layers_02",Color("773e34"),0.3)
	# Structural shell retains the entrance and collider footprint used by navigation.
	for side in [-1,1]:
		w.box(n,Vector3(side*(width/2-0.4),height/2,0),Vector3(0.8,height,depth),outer,true)
		w.box(n,Vector3(side*(width/4+1),height/2,depth/2-0.4),Vector3(width/2-2,height,0.8),outer,true)
	w.box(n,Vector3(0,height/2,-depth/2+0.4),Vector3(width,height,0.8),outer,true)
	w.box(n,Vector3(0,(height+4.7)/2,depth/2-0.4),Vector3(4,height-4.7,0.8),outer,true)
	w.box(n,Vector3(0,-0.12,0),Vector3(width,0.24,depth),w.mats.paving,true)
	l.arch(n,Vector3(0,3.0,depth/2+0.12),2,1.7,0.28,0.6,l.pale)
	for side in [-1,1]:
		w.box(n,Vector3(side*2.18,1.6,depth/2+1),Vector3(0.15,3.2,1.8),wood)
		for y in [0.6,1.6,2.6]: w.box(n,Vector3(side*2.09,y,depth/2+1),Vector3(0.035,0.7,1.4),stone)
	w.text3d(n,"İÇERİYİ GEZ",Vector3(0,4.35,depth/2+0.6),30,Color("d4c5a7"))
	l.interiors.append({"id":room_id,"root":n,"depth":depth,"width":width})
	if room_id=="bedesten":
		market(n,width,depth)
	elif room_id=="sinagog":
		synagogue_hall(n,width,depth,height)
	else:
		lining(n,width,depth,height)
		carpet(n,width,depth)
		match room_id:
			"selimiye": selimiye(n,width,depth)
			"eskicami": old_mosque(n,width,depth)
			"ucserefeli": three_balconies(n,width,depth)
			"bayezid": bayezid(n,width,depth)
		mihrab(n,depth)
		minbar(n,Vector3(-5.5,0,-depth/2+1.2))
	lighting(n,width,depth,height)

func photo_material(file: String) -> StandardMaterial3D:
	var key := "heritage-texture:"+file
	if w.material_cache.has(key): return w.material_cache[key]
	var m := StandardMaterial3D.new()
	m.roughness=0.96
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if FileAccess.file_exists("res://assets/heritage/"+file):
		var image := Image.load_from_file("res://assets/heritage/"+file)
		if image.get_width()>3072:
			image.resize(3072,int(image.get_height()*3072.0/image.get_width()),Image.INTERPOLATE_LANCZOS)
		image.generate_mipmaps()
		m.albedo_texture=ImageTexture.create_from_image(image)
	w.material_cache[key]=m
	return m

func carpet(n: Node3D,width: float,depth: float) -> void:
	var m := ShaderMaterial.new()
	m.shader=preload("res://heritage_carpet.gdshader")
	m.set_shader_parameter("color",Color("752c26") if room_id!="bayezid" else Color("a58450"))
	w.box(n,Vector3(0,0.025,0),Vector3(width-1.7,0.035,depth-1.7),m)

func lining(n: Node3D,width: float,depth: float,height: float) -> void:
	var material: Material=stone if room_id=="selimiye" else plaster
	for side in [-1,1]:
		w.box(n,Vector3(side*(width/2-0.83),height/2,0),Vector3(0.035,height-0.1,depth-1.6),material)
		w.box(n,Vector3(side*(width/4+1),height/2,depth/2-0.83),Vector3(width/2-2,height-0.1,0.035),material)
		for y in [0.25,height-0.5]:
			w.box(n,Vector3(side*(width/2-0.94),y,0),Vector3(0.2,0.16,depth-1.7),stone)
		for i in range(int(depth/6)-1):
			var z: float=(i-(int(depth/6)-2)/2.0)*6
			var face := Node3D.new(); n.add_child(face)
			face.position=Vector3(side*(width/2-0.91),0,z); face.rotation.y=-side*PI/2
			window(face,Vector3(0,2.8,0),1.45,2.6,false)
			window(face,Vector3(0,height-3.2,0),1.3,2.1,true)
			if i%3==1:
				var light := SpotLight3D.new(); face.add_child(light)
				light.position=Vector3(0,height-3,0.4)
				light.rotation_degrees=Vector3(-23,180,0)
				light.spot_range=width*0.68; light.spot_angle=52
				light.light_color=Color("c6d5e2"); light.light_energy=0.65
				light.shadow_enabled=false
	w.box(n,Vector3(0,height/2,-depth/2+0.83),Vector3(width-1.6,height-0.1,0.035),material)

func window(n: Node3D,p: Vector3,width: float,height: float,arched: bool=true) -> void:
	var glass: StandardMaterial3D=w.solid(Color("d5dcd8"),0.5).duplicate()
	glass.emission_enabled=true; glass.emission=Color("7d8687"); glass.emission_energy_multiplier=0.3
	w.box(n,p,Vector3(width,height,0.025),glass)
	for side in [-1,1]: w.box(n,p+Vector3(side*(width/2+0.075),0,0.015),Vector3(0.15,height+0.1,0.17),stone)
	w.box(n,p+Vector3(0,-height/2,0.07),Vector3(width+0.3,0.16,0.3),stone)
	if arched: striped_arch(n,p+Vector3(0,height/2,0.03),width/2,width*0.53,0.16,0.13,stone,plaster)
	for i in range(1,5):
		w.box(n,p+Vector3(-width/2+i*width/5,0,0.065),Vector3(0.035,height,0.025),stone)
	for i in range(1,7):
		w.box(n,p+Vector3(0,-height/2+i*height/7,0.065),Vector3(width,0.035,0.025),stone)

func striped_arch(n: Node3D,p: Vector3,r: float,rise: float,thickness: float,depth: float,a: Material,b: Material) -> void:
	var tools: Array[SurfaceTool]=[]
	for mat in [a,b]:
		var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES); tools.append(t)
	for i in range(32):
		var u: float=i*PI/32; var v: float=(i+1)*PI/32
		var ia := Vector3(cos(u)*r,sin(u)*rise,0); var ib := Vector3(cos(v)*r,sin(v)*rise,0)
		var oa := Vector3(cos(u)*(r+thickness),sin(u)*(rise+thickness),0)
		var ob := Vector3(cos(v)*(r+thickness),sin(v)*(rise+thickness),0)
		var d := Vector3(0,0,depth/2)
		var t: SurfaceTool=tools[i%2]
		l.quad(t,p+ia+d,p+ib+d,p+ob+d,p+oa+d)
		l.quad(t,p+oa-d,p+ob-d,p+ib-d,p+ia-d)
		l.quad(t,p+ia-d,p+ib-d,p+ib+d,p+ia+d)
		l.quad(t,p+oa+d,p+ob+d,p+ob-d,p+oa-d)
	l.finish(tools[0],n,a); l.finish(tools[1],n,b)

func arch_between(n: Node3D,a: Vector3,b: Vector3,rise: float,striped: bool=true) -> void:
	var root := Node3D.new(); n.add_child(root)
	root.position=(a+b)*0.5
	var d := b-a
	root.rotation.y=-atan2(d.z,d.x)
	striped_arch(root,Vector3.ZERO,a.distance_to(b)/2,rise,0.48,0.9,red if striped else stone,plaster)

func inner_dome(n: Node3D,p: Vector3,r: float,rise: float,file: String="",center: Vector2=Vector2(0.5,0.5),crop: Vector2=Vector2(0.3,0.45)) -> void:
	var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(32):
		for i in range(96):
			var u: float=j*PI/64; var v: float=(j+1)*PI/64
			var a: float=i*TAU/96; var b: float=(i+1)*TAU/96
			var points: Array[Vector2]=[Vector2(u,a),Vector2(v,a),Vector2(v,b),Vector2(u,a),Vector2(v,b),Vector2(u,b)]
			for point in points:
				var q := Vector3(cos(point.y)*r*cos(point.x),rise*sin(point.x),sin(point.y)*r*cos(point.x))
				# Inward normals: geometry is seen from beneath, never through a solid cap.
				t.set_normal(-Vector3(q.x/(r*r),q.y/(rise*rise),q.z/(r*r)).normalized())
				t.set_uv(center+Vector2(cos(point.y),sin(point.y))*cos(point.x)*crop)
				t.add_vertex(p+q)
	var mesh := MeshInstance3D.new(); n.add_child(mesh); mesh.mesh=t.commit()
	mesh.material_override=photo_material(file) if file!="" else plaster
	mesh.set_meta("interior_dome",room_id)

func transition(n: Node3D,p: Vector3,sx: float,sz: float,r: float,rise: float=0.0) -> void:
	var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var angles: Array[float]=[]
	for i in range(96): angles.append(i*TAU/96)
	for x in [-1,1]:
		for z in [-1,1]: angles.append(fposmod(atan2(z*sz,x*sx),TAU))
	angles.sort()
	for i in range(angles.size()):
		var a: float=angles[i]; var b: float=angles[(i+1)%angles.size()]
		var va := Vector3(cos(a),0,sin(a)); var vb := Vector3(cos(b),0,sin(b))
		var ea: float=minf(sx/2/maxf(absf(va.x),0.001),sz/2/maxf(absf(va.z),0.001))
		var eb: float=minf(sx/2/maxf(absf(vb.x),0.001),sz/2/maxf(absf(vb.z),0.001))
		l.quad(t,p+va*r+Vector3.UP*rise,p+va*ea,p+vb*eb,p+vb*r+Vector3.UP*rise)
	var mat: StandardMaterial3D=plaster.duplicate(); mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	l.finish(t,n,mat)

func pier(n: Node3D,p: Vector3,size: float,height: float) -> void:
	w.box(n,p+Vector3.UP*height/2,Vector3(size,height,size),stone,true)
	for y in [0.2,height-0.35]: w.box(n,p+Vector3.UP*y,Vector3(size+0.3,0.3,size+0.3),plaster)

func selimiye(n: Node3D,width: float,depth: float) -> void:
	transition(n,Vector3(0,16.8,0),width,depth,16.55,9.7)
	inner_dome(n,Vector3(0,30.35,0),15.5,12.65,"selimiye-dome-1.jpg",Vector2(0.503,0.49),Vector2(0.218,0.326))
	var supports: Array[Vector3]=[]
	for i in range(8):
		var a: float=(i+0.5)*TAU/8
		var p := Vector3(sin(a)*18.0,0,cos(a)*18.0)
		pier(n,p,2.5,19.8); supports.append(p+Vector3.UP*19.8)
	for i in range(8): arch_between(n,supports[i],supports[(i+1)%8],5.8)
	for i in range(32):
		var a: float=i*TAU/32
		var face := Node3D.new(); n.add_child(face)
		face.position=Vector3(sin(a)*16.4,0,cos(a)*16.4); face.rotation.y=a+PI
		window(face,Vector3(0,28.1,0),1.0,2.6,true)
	mahfil(n,Vector3(0,0,0),6.0,3.5)
	chandelier(n,Vector3(0,6,0),11.5,48,29)
	for side in [-1,1]:
		gallery(n,Vector3(side*24,0,0),depth-4,5.8,side*PI/2)
	# Documented stained glass belongs to Selimiye only.
	var stained := MeshInstance3D.new(); var quad := QuadMesh.new(); quad.size=Vector2(2.5,3.75)
	stained.mesh=quad; stained.material_override=photo_material("selimiye-inside-1.jpg")
	n.add_child(stained); stained.position=Vector3(0,9.8,-depth/2+0.91)

func old_mosque(n: Node3D,width: float,depth: float) -> void:
	for x in [-16.5,0.0,16.5]:
		for z in [-16.5,0.0,16.5]:
			transition(n,Vector3(x,12.9,z),16.5,16.5,7.6,1.95)
			inner_dome(n,Vector3(x,14.85,z),7.6,6.45)
	for x in [-8.25,8.25]:
		for z in [-8.25,8.25]:
			pier(n,Vector3(x,0,z),3.1,7.7)
			for side in [-1,1]:
				var text: Label3D=w.text3d(n,"الله" if x<0 else "محمد",Vector3(x,4.6,z+side*1.57),150,Color("22201c"))
				text.outline_size=0; text.pixel_size=0.018; text.rotation.y=PI if side<0 else 0.0
	for x in [-8.25,8.25]:
		for z in [-16.5,0.0,16.5]: arch_between(n,Vector3(x,7.7,z-8.25),Vector3(x,7.7,z+8.25),5.0)
	for z in [-8.25,8.25]:
		for x in [-16.5,0.0,16.5]: arch_between(n,Vector3(x-8.25,7.7,z),Vector3(x+8.25,7.7,z),5.0)
	for z in [-14,8]: chandelier(n,Vector3(0,4.8,z),3.5,24,14)
	gallery(n,Vector3(0,0,depth/2-4.8),width-5,3.8,0)

func three_balconies(n: Node3D,width: float,depth: float) -> void:
	transition(n,Vector3(0,12.8,0),32,depth,12.35,7.9)
	inner_dome(n,Vector3(0,20.8,0),11.85,9.85,"ucserefeli-inside-5.jpg",Vector2(0.605,0.225),Vector2(0.195,0.245))
	for side in [-1,1]:
		pier(n,Vector3(side*15.5,0,0),2.4,9.5)
		arch_between(n,Vector3(side*15.5,9.5,-15),Vector3(side*15.5,9.5,0),4.2,false)
		arch_between(n,Vector3(side*15.5,9.5,0),Vector3(side*15.5,9.5,15),4.2,false)
		for z in [-8.0,8.0]:
			transition(n,Vector3(side*24.0,12.9,z),18,16,7.6,0.3)
			inner_dome(n,Vector3(side*24.0,13.2,z),7.55,6.0)
	chandelier(n,Vector3(0,5.0,0),9.0,40,20)
	mahfil(n,Vector3(20,0,8),4.0,2.8)

func bayezid(n: Node3D,width: float,depth: float) -> void:
	transition(n,Vector3(0,14.8,0),width,depth,10.15,4.0)
	inner_dome(n,Vector3(0,18.85,0),10.1,9.0,"bayezid-inside-0.jpg",Vector2(0.49,0.51),Vector2(0.189,0.258))
	for side in [-1,1]:
		arch_between(n,Vector3(side*14.5,10.2,-13),Vector3(side*14.5,10.2,13),5.0,false)
		var frame := Node3D.new(); n.add_child(frame); frame.position=Vector3(0,0,side*14.5)
		striped_arch(frame,Vector3(0,10.2,0),13,5,0.5,0.5,stone,plaster)
	chandelier(n,Vector3(0,5.4,0),7.2,36,18.4)
	mahfil(n,Vector3(8,0,-6),4.0,3.0)

func chandelier(n: Node3D,p: Vector3,r: float,count: int,ceiling: float) -> void:
	var lamp: StandardMaterial3D=w.solid(Color("f2dfba"),0.25).duplicate()
	lamp.emission_enabled=true; lamp.emission=Color("ffdc98"); lamp.emission_energy_multiplier=1.2
	for i in range(count):
		var a: float=i*TAU/count; var b: float=(i+1)*TAU/count
		var va := Vector3(cos(a)*r,0,sin(a)*r); var vb := Vector3(cos(b)*r,0,sin(b)*r)
		l.beam(n,p+va,p+vb,0.035,brass)
		w.cylinder(n,p+va+Vector3.UP*0.22,0.07,0.22,lamp,0.1)
		if i%(count/4)==0: l.beam(n,p+va,Vector3(va.x*0.6,ceiling,va.z*0.6),0.018,dark)

func mahfil(n: Node3D,p: Vector3,size: float,height: float) -> void:
	var root := Node3D.new(); n.add_child(root); root.position=p
	for side in [-1,1]:
		for i in range(4):
			var v: float=-size/2+i*size/3
			w.cylinder(root,Vector3(v,height/2,side*size/2),0.12,height,stone)
			w.cylinder(root,Vector3(side*size/2,height/2,v),0.12,height,stone)
		for i in range(3):
			striped_arch(root,Vector3((i-1)*size/3,height-0.65,side*size/2),size/6-0.12,0.55,0.17,0.15,stone,stone)
		for i in range(19):
			var v: float=-size/2+i*size/18
			w.box(root,Vector3(v,height+0.55,side*size/2),Vector3(0.055,0.8,0.055),wood)
			w.box(root,Vector3(side*size/2,height+0.55,v),Vector3(0.055,0.8,0.055),wood)
		w.box(root,Vector3(0,height+0.98,side*size/2),Vector3(size+0.1,0.1,0.12),wood)
		w.box(root,Vector3(side*size/2,height+0.98,0),Vector3(0.12,0.1,size+0.1),wood)
	w.box(root,Vector3(0,height,0),Vector3(size+0.2,0.25,size+0.2),wood)
	# The mahfil is open underneath; only actual posts collide.
	for x in [-size/2,size/2]:
		for z in [-size/2,size/2]: w.box(root,Vector3(x,height/2,z),Vector3(0.26,height,0.26),stone,true)
	if room_id=="selimiye":
		w.cylinder(root,Vector3(0,0.2,0),1.0,0.4,stone)
		w.cylinder(root,Vector3(0,0.43,0),0.82,0.05,w.solid(Color("627f7b"),0.2))

func gallery(n: Node3D,p: Vector3,length: float,height: float,angle: float) -> void:
	var root := Node3D.new(); n.add_child(root); root.position=p; root.rotation.y=angle
	var bays := int(length/5)
	for i in range(bays+1):
		var x: float=-length/2+i*length/bays
		w.cylinder(root,Vector3(x,height/2,0),0.2,height,stone)
	for i in range(bays): striped_arch(root,Vector3(-length/2+(i+0.5)*length/bays,height-1,0),length/bays/2-0.2,0.85,0.2,0.5,stone,plaster)
	w.box(root,Vector3(0,height+0.1,0.8),Vector3(length,0.25,2.4),stone)
	for i in range(int(length*3)):
		w.box(root,Vector3(-length/2+i/3.0,height+0.7,-0.36),Vector3(0.055,1.0,0.055),wood)
	w.box(root,Vector3(0,height+1.22,-0.36),Vector3(length,0.12,0.14),wood)

func mihrab(n: Node3D,depth: float) -> void:
	var p := Vector3(0,0,-depth/2+0.9)
	w.box(n,p+Vector3(0,3.4,0),Vector3(4.8,6.8,0.18),stone)
	w.box(n,p+Vector3(0,2.3,0.13),Vector3(2.1,4.4,0.05),w.solid(Color("7d7769")))
	for side in [-1,1]:
		w.box(n,p+Vector3(side*1.35,2.7,0.27),Vector3(0.35,5.4,0.55),plaster)
		w.box(n,p+Vector3(side*2.1,3.4,0.16),Vector3(0.12,6.8,0.16),plaster)
	for row in range(5):
		var count: int=6-row
		for i in range(count):
			w.cylinder(n,p+Vector3((i-(count-1)/2.0)*0.38,4.0+row*0.38,0.18+row*0.1),0.24,0.45,plaster,0.04)
	striped_arch(n,p+Vector3(0,4.1,0.3),1.15,1.65,0.18,0.25,stone,plaster)

func minbar(n: Node3D,p: Vector3) -> void:
	for i in range(12):
		var z: float=6-i*0.45; var y: float=(i+1)*0.30
		w.box(n,p+Vector3(0,y/2,z),Vector3(1.4,y,0.46),stone,true)
		for side in [-1,1]:
			w.cylinder(n,p+Vector3(side*0.67,y+0.43,z),0.045,0.85,plaster)
	for side in [-1,1]:
		l.beam(n,p+Vector3(side*0.67,1.16,6),p+Vector3(side*0.67,4.46,1.05),0.08,plaster)
		for dz in [0.8,1.8]: w.cylinder(n,p+Vector3(side*0.66,4.4,dz),0.09,2.0,stone)
	w.cylinder(n,p+Vector3(0,6.0,1.3),1.0,1.3,stone,0.01)

func lighting(n: Node3D,width: float,depth: float,height: float) -> void:
	for z in [-depth*0.25,depth*0.25]:
		var fill := OmniLight3D.new(); n.add_child(fill)
		fill.position=Vector3(0,5,z); fill.omni_range=maxf(width,depth)*0.43
		fill.light_color=Color("f9dfb6"); fill.light_energy=0.32; fill.shadow_enabled=false
	var light := OmniLight3D.new(); n.add_child(light)
	light.position=Vector3(0,height-2,0); light.omni_range=maxf(width,depth)*0.75
	light.light_color=Color("d5deea"); light.light_energy=0.48; light.shadow_enabled=true

func market(n: Node3D,width: float,depth: float) -> void:
	var floor_mat := ShaderMaterial.new(); floor_mat.shader=preload("res://heritage_carpet.gdshader")
	floor_mat.set_shader_parameter("terracotta",true)
	w.box(n,Vector3(0,0.035,0),Vector3(width-1.6,0.03,depth-1.6),floor_mat)
	for side in [-1,1]:
		for i in range(7):
			var z: float=(i-3)*10.7
			transition(n,Vector3(side*6,8.1,z),12,10.7,5.1)
			inner_dome(n,Vector3(side*6,8.12,z),5.1,4.0)
		for i in range(14):
			var z: float=(i-6.5)*5.15
			var shop := Node3D.new(); n.add_child(shop)
			shop.position=Vector3(side*(width/2-1.0),0,z); shop.rotation.y=-side*PI/2
			w.box(shop,Vector3(0,2.2,0),Vector3(4.65,4.4,0.15),wood)
			w.box(shop,Vector3(0,0.65,1),Vector3(4.4,1.3,1.7),wood,true)
			for y in [1.5,2.3,3.1]:
				w.box(shop,Vector3(0,y,0.6),Vector3(4.4,0.1,1.0),stone)
				for k in range(7):
					var color := Color.from_hsv(fposmod(i*0.13+k*0.19,1),0.35,0.65)
					w.box(shop,Vector3((k-3)*0.57,y+0.16,0.7),Vector3(0.46,0.23,0.52),w.solid(color))
			w.box(shop,Vector3(0,4.0,0.2),Vector3(4.6,0.55,0.2),stone)
			w.text3d(shop,["DOKUMA","HEDİYELİK","EL SANATLARI"][i%3],Vector3(0,4.05,0.34),24,Color("332b25"))
	for i in range(6):
		var z: float=(i-2.5)*10.7
		pier(n,Vector3(0,0,z),1.8,5.2)
		for side in [-1,1]:
			arch_between(n,Vector3(0,5.2,z),Vector3(side*11,5.2,z),2.8,false)
		w.box(n,Vector3(0,6.2,z),Vector3(width-1.6,0.12,0.12),dark)
	for side in [-1,1]:
		for z in [-29,-10,10,29]: chandelier(n,Vector3(side*6,5.3,z),0.65,8,8)

func synagogue_hall(n: Node3D,width: float,depth: float,height: float) -> void:
	lining(n,width,depth,height)
	var blue: StandardMaterial3D = w.solid(Color("526d85"))
	var gold: StandardMaterial3D = w.solid(Color("b39b62"),0.5)
	w.box(n,Vector3(0,0.03,0),Vector3(width-1.8,0.04,depth-1.8),w.mats.paving)
	# Barrel vault and side galleries reference the documented blue/gold interior.
	var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(40):
		var a: float=i*PI/40; var b: float=(i+1)*PI/40
		var pa := Vector3(cos(a)*8,10+sin(a)*5,-depth/2+1)
		var pb := Vector3(cos(b)*8,10+sin(b)*5,-depth/2+1)
		l.quad(t,pa,pa+Vector3(0,0,depth-2),pb+Vector3(0,0,depth-2),pb)
	var mat: StandardMaterial3D=blue.duplicate(); mat.cull_mode=BaseMaterial3D.CULL_DISABLED; l.finish(t,n,mat)
	for z in range(int(-depth/2+2),int(depth/2-1),3):
		striped_arch(n,Vector3(0,10,z),8,5,0.11,0.1,gold,gold)
	for side in [-1,1]:
		gallery(n,Vector3(side*9,0,0),depth-5,6.0,side*PI/2)
		for z in range(int(-depth/2+7),int(depth/2-6),3):
			for x in [4.0,7.0]:
				w.box(n,Vector3(side*x,0.6,z),Vector3(2.3,0.12,0.8),wood,true)
				w.box(n,Vector3(side*x,1.0,z+0.4),Vector3(2.3,0.9,0.1),wood)
				for dx in [-0.8,0.8]: w.box(n,Vector3(side*x+dx,0.28,z),Vector3(0.1,0.56,0.5),wood)
	w.box(n,Vector3(0,0.25,-depth/2+4),Vector3(8,0.5,5),stone,true)
	w.box(n,Vector3(0,3.2,-depth/2+1.1),Vector3(4,6.4,0.6),plaster)
	striped_arch(n,Vector3(0,4.4,-depth/2+1.6),2.0,2.6,0.3,0.4,plaster,plaster)
	for z in [-9,6]: chandelier(n,Vector3(0,7.3,z),2.2,24,13.5)
