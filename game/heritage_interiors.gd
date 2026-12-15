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
var marble: Material
var painted: Material
var tile: Material
var cream: Material
var rail: Material
var column: Material
var lamp := 1.0 # Warm lamps compensate for the bluer dynamic sky.
var room_id := ""

func build(landmarks: RefCounted,n: Node3D,width: float,depth: float,height: float,outer: Material) -> void:
	l=landmarks; w=l.w; room_id=str(n.name)
	# Warm cut stone, marble and painted plaster follow the photo archive of each hall.
	var accent: Color={"selimiye":Color("8c3a26"),"eskicami":Color("9c3a22"),"ucserefeli":Color("7d3526"),"bayezid":Color("8a6a35")}.get(room_id,Color("8c3a26"))
	plaster=wall(4,Color("b9a987"))
	stone=wall(0,Color("a8906a") if room_id!="bedesten" else Color("9c8461"))
	marble=wall(1,Color("b5ae9e"))
	painted=wall(2,Color("b8a784"),accent,1.9)
	tile=wall(3,Color.WHITE)
	cream=w.solid(Color("b9a781"),0.9)
	column=marble
	lamp=1.9 if w.has_dynamic_sky() else 1.0
	dark=w.solid(Color("282727"),0.8)
	brass=w.solid(Color("766342"),0.36,0.65)
	wood=w.solid(Color("49352b"),0.78)
	rail=wood
	red=w.solid(Color("78270f"),0.92)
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
		iznik_tiles(n,width,depth)
		mihrab(n,depth)
		minbar(n,Vector3(-5.5,0,-depth/2+1.2))
	lighting(n,width,depth,height)

func wall(kind: int,color: Color,accent: Color=Color("8c3a26"),pattern: float=2.6) -> ShaderMaterial:
	var key := "heritage-wall:%d:%s:%s:%.2f"%[kind,color.to_html(),accent.to_html(),pattern]
	if w.material_cache.has(key): return w.material_cache[key]
	var m := ShaderMaterial.new()
	m.shader=preload("res://heritage_wall.gdshader")
	m.set_shader_parameter("kind",kind)
	m.set_shader_parameter("color",color)
	m.set_shader_parameter("accent",accent)
	m.set_shader_parameter("pattern_size",pattern)
	w.material_cache[key]=m
	return m

func dome_material() -> ShaderMaterial:
	var key := "heritage-dome:"+room_id
	if w.material_cache.has(key): return w.material_cache[key]
	var m := ShaderMaterial.new()
	m.shader=preload("res://heritage_dome.gdshader")
	var primary: Color={"eskicami":Color("2c3550"),"bedesten":Color("b9a37c")}.get(room_id,Color("24407a"))
	var accent: Color={"bedesten":Color("a88b63")}.get(room_id,Color("98391f"))
	m.set_shader_parameter("primary",primary)
	m.set_shader_parameter("accent",accent)
	m.set_shader_parameter("ground",Color("b7a783"))
	w.material_cache[key]=m
	return m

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
	m.set_shader_parameter("color",{"bayezid":Color("6d150f"),"selimiye":Color("84200c"),"ucserefeli":Color("741409")}.get(room_id,Color("7c180c")))
	m.set_shader_parameter("border_color",{"bayezid":Color("24343c"),"ucserefeli":Color("2c2210")}.get(room_id,Color("141b33")))
	# World xz turned into the hall frame, so every prayer row points at the mihrab.
	m.set_shader_parameter("facing",n.global_rotation.y if n.is_inside_tree() else n.rotation.y)
	w.box(n,Vector3(0,0.025,0),Vector3(width-1.7,0.035,depth-1.7),m)

func lining(n: Node3D,width: float,depth: float,height: float) -> void:
	var material: Material=stone if room_id!="sinagog" else plaster
	for side in [-1,1]:
		w.box(n,Vector3(side*(width/2-0.83),height/2,0),Vector3(0.035,height-0.1,depth-1.6),material)
		w.box(n,Vector3(side*(width/4+1),height/2,depth/2-0.83),Vector3(width/2-2,height-0.1,0.035),material)
		for y in [0.25,height-0.5]:
			w.box(n,Vector3(side*(width/2-0.94),y,0),Vector3(0.2,0.16,depth-1.7),marble)
		if room_id!="sinagog":
			# A painted band ties both window tiers together, as in the reference halls.
			w.box(n,Vector3(side*(width/2-0.88),height*0.56,0),Vector3(0.06,0.95,depth-1.7),painted)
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
				light.light_color=Color("e6e4da"); light.light_energy=0.55*lamp
				light.shadow_enabled=false
	w.box(n,Vector3(0,height/2,-depth/2+0.83),Vector3(width-1.6,height-0.1,0.035),material)
	if room_id!="sinagog":
		w.box(n,Vector3(0,height-0.5,-depth/2+0.94),Vector3(width-1.7,0.16,0.2),marble)
		for side in [-1,1]:
			var x: float=9.0
			while x<width/2-3:
				var face := Node3D.new(); n.add_child(face)
				face.position=Vector3(side*x,0,-depth/2+0.91)
				if room_id!="selimiye" or x>13: window(face,Vector3(0,2.8,0),1.45,2.6,false)
				window(face,Vector3(0,height-3.2,0),1.3,2.1,true)
				x+=6.0

func window(n: Node3D,p: Vector3,width: float,height: float,arched: bool=true) -> void:
	var glass: StandardMaterial3D=w.solid(Color("d5dcd8"),0.5).duplicate()
	glass.emission_enabled=true; glass.emission=Color("c3d4e0"); glass.emission_energy_multiplier=0.6
	w.box(n,p,Vector3(width,height,0.025),glass)
	for side in [-1,1]: w.box(n,p+Vector3(side*(width/2+0.075),0,0.015),Vector3(0.15,height+0.1,0.17),marble)
	w.box(n,p+Vector3(0,-height/2,0.07),Vector3(width+0.3,0.16,0.3),marble)
	if arched: striped_arch(n,p+Vector3(0,height/2,0.03),width/2,width*0.53,0.34,0.13,red if room_id!="sinagog" else cream,cream)
	for i in range(1,5):
		w.box(n,p+Vector3(-width/2+i*width/5,0,0.065),Vector3(0.035,height,0.025),marble)
	for i in range(1,7):
		w.box(n,p+Vector3(0,-height/2+i*height/7,0.065),Vector3(width,0.035,0.025),marble)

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
	striped_arch(root,Vector3.ZERO,a.distance_to(b)/2,rise,0.48,0.9,red if striped else cream,cream)

func inner_dome(n: Node3D,p: Vector3,r: float,rise: float,file: String="",center: Vector2=Vector2(0.5,0.5),crop: Vector2=Vector2(0.3,0.45),angular: bool=true) -> void:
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
				# Angular mapping avoids stretching the pattern near the rim.
				var reach: float=1.0-point.x*2.0/PI if angular else cos(point.x)
				t.set_uv(center+Vector2(cos(point.y),sin(point.y))*reach*crop)
				t.add_vertex(p+q)
	var mesh := MeshInstance3D.new(); n.add_child(mesh); mesh.mesh=t.commit()
	mesh.material_override=photo_material(file) if file!="" else dome_material()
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
	var ceiling: MeshInstance3D=l.finish(t,n,painted if room_id!="bedesten" else plaster)
	roof_skin(n,ceiling.mesh)

func roof_skin(n: Node3D,mesh: Mesh) -> void:
	# The same shell is seen from the street; cover its upper face with lead.
	var key := "heritage-roof-lead"
	if not w.material_cache.has(key):
		var lead: StandardMaterial3D=l.lead.duplicate(); lead.cull_mode=BaseMaterial3D.CULL_DISABLED
		w.material_cache[key]=lead
	var skin := MeshInstance3D.new(); n.add_child(skin)
	skin.mesh=mesh; skin.position.y=0.12; skin.material_override=w.material_cache[key]

func ring(n: Node3D,p: Vector3,inner: float,outer: float,mat: Material) -> MeshInstance3D:
	var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(96):
		var a: float=i*TAU/96; var b: float=(i+1)*TAU/96
		var va := Vector3(cos(a),0,sin(a)); var vb := Vector3(cos(b),0,sin(b))
		l.quad(t,p+va*inner,p+va*outer,p+vb*outer,p+vb*inner)
	return l.finish(t,n,mat)

func pier(n: Node3D,p: Vector3,size: float,height: float,angle: float=0.0) -> void:
	var root := Node3D.new(); n.add_child(root); root.position=p; root.rotation.y=angle
	w.box(root,Vector3.UP*height/2,Vector3(size,height,size),stone,true)
	w.box(root,Vector3.UP*0.22,Vector3(size+0.34,0.44,size+0.34),marble)
	w.box(root,Vector3.UP*0.52,Vector3(size+0.18,0.16,size+0.18),marble)
	# Stepped capital instead of a single slab.
	for i in range(3): w.box(root,Vector3.UP*(height-0.75+i*0.27),Vector3(size+0.12+i*0.16,0.22,size+0.12+i*0.16),marble)

func selimiye(n: Node3D,width: float,depth: float) -> void:
	# Flat side ceilings, an upper drum around the eight piers, then the windowed drum.
	transition(n,Vector3(0,16.8,0),width,depth,20.6)
	l.drum(n,Vector3(0,21.65,0),20.6,9.7,stone)
	l.drum(n,Vector3(0,21.65,0),20.8,9.7,l.stone)
	roof_skin(n,ring(n,Vector3(0,26.5,0),16.5,20.6,painted).mesh)
	l.drum(n,Vector3(0,28.45,0),16.5,3.9,plaster)
	ring(n,Vector3(0,30.36,0),15.4,16.6,marble)
	inner_dome(n,Vector3(0,30.35,0),15.5,12.65,"selimiye-dome-1.jpg",Vector2(0.503,0.49),Vector2(0.218,0.326),false)
	var supports: Array[Vector3]=[]
	for i in range(8):
		var a: float=(i+0.5)*TAU/8
		var p := Vector3(sin(a)*18.0,0,cos(a)*18.0)
		pier(n,p,2.5,19.8,a)
		var shaft: MeshInstance3D=w.box(n,p+Vector3.UP*23.15,Vector3(2.5,6.7,2.5),stone)
		shaft.rotation.y=a
		supports.append(p+Vector3.UP*19.8)
	for i in range(8): arch_between(n,supports[i],supports[(i+1)%8],5.8)
	for i in range(32):
		var a: float=i*TAU/32
		var face := Node3D.new(); n.add_child(face)
		face.position=Vector3(sin(a)*16.38,0,cos(a)*16.38); face.rotation.y=a+PI
		window(face,Vector3(0,28.1,0),1.0,2.6,true)
	# Iznik-inspired wall panels flank the qibla side.
	for side in [-1,1]:
		w.box(n,Vector3(side*8.2,2.6,-depth/2+0.88),Vector3(9.0,4.4,0.06),tile)
		for y in [0.32,4.88]: w.box(n,Vector3(side*8.2,y,-depth/2+0.93),Vector3(9.2,0.16,0.16),marble)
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
	inner_dome(n,Vector3(0,20.8,0),11.85,9.85)
	ring(n,Vector3(0,20.78,0),11.7,12.5,marble)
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
	inner_dome(n,Vector3(0,18.85,0),10.1,9.0,"bayezid-inside-4.jpg",Vector2(0.508,0.515),Vector2(0.315,0.475))
	ring(n,Vector3(0,18.82,0),9.95,10.3,marble)
	for side in [-1,1]:
		arch_between(n,Vector3(side*14.5,10.2,-13),Vector3(side*14.5,10.2,13),5.0,false)
		var frame := Node3D.new(); n.add_child(frame); frame.position=Vector3(0,0,side*14.5)
		striped_arch(frame,Vector3(0,10.2,0),13,5,0.5,0.5,cream,red)
	chandelier(n,Vector3(0,5.4,0),7.2,36,18.4)
	mahfil(n,Vector3(8,0,-6),4.0,3.0)

func chandelier(n: Node3D,p: Vector3,r: float,count: int,ceiling: float) -> void:
	var lamp: StandardMaterial3D=w.solid(Color("f2dfba"),0.25).duplicate()
	lamp.emission_enabled=true; lamp.emission=Color("ffd28a"); lamp.emission_energy_multiplier=2.4
	for i in range(count):
		var a: float=i*TAU/count; var b: float=(i+1)*TAU/count
		var va := Vector3(cos(a)*r,0,sin(a)*r); var vb := Vector3(cos(b)*r,0,sin(b)*r)
		l.beam(n,p+va,p+vb,0.035,brass)
		w.cylinder(n,p+va+Vector3.UP*0.22,0.07,0.22,lamp,0.1)
		if i%(count/4)==0: l.beam(n,p+va,Vector3(p.x+va.x*0.6,ceiling,p.z+va.z*0.6),0.018,dark)

func mahfil(n: Node3D,p: Vector3,size: float,height: float) -> void:
	var root := Node3D.new(); n.add_child(root); root.position=p
	for side in [-1,1]:
		for i in range(4):
			var v: float=-size/2+i*size/3
			w.cylinder(root,Vector3(v,height/2,side*size/2),0.14,height,marble)
			w.cylinder(root,Vector3(side*size/2,height/2,v),0.14,height,marble)
		for i in range(3):
			striped_arch(root,Vector3((i-1)*size/3,height-0.65,side*size/2),size/6-0.12,0.55,0.17,0.15,red,cream)
		for i in range(19):
			var v: float=-size/2+i*size/18
			w.box(root,Vector3(v,height+0.55,side*size/2),Vector3(0.055,0.8,0.055),wood)
			w.box(root,Vector3(side*size/2,height+0.55,v),Vector3(0.055,0.8,0.055),wood)
		w.box(root,Vector3(0,height+0.98,side*size/2),Vector3(size+0.1,0.1,0.12),wood)
		w.box(root,Vector3(side*size/2,height+0.98,0),Vector3(0.12,0.1,size+0.1),wood)
	w.box(root,Vector3(0,height,0),Vector3(size+0.2,0.25,size+0.2),wood)
	for side in [-1,1]:
		w.box(root,Vector3(0,height-0.02,side*(size/2+0.11)),Vector3(size+0.3,0.42,0.05),painted)
		w.box(root,Vector3(side*(size/2+0.11),height-0.02,0),Vector3(0.05,0.42,size+0.3),painted)
	# The mahfil is open underneath; only actual posts collide.
	for x in [-size/2,size/2]:
		for z in [-size/2,size/2]: w.box(root,Vector3(x,height/2,z),Vector3(0.30,height,0.30),marble,true)
	if room_id=="selimiye":
		w.cylinder(root,Vector3(0,0.2,0),1.0,0.4,marble)
		w.cylinder(root,Vector3(0,0.43,0),0.82,0.05,w.solid(Color("627f7b"),0.2))

func gallery(n: Node3D,p: Vector3,length: float,height: float,angle: float) -> void:
	var root := Node3D.new(); n.add_child(root); root.position=p; root.rotation.y=angle
	var bays := int(length/5)
	for i in range(bays+1):
		var x: float=-length/2+i*length/bays
		if room_id=="sinagog":
			w.cylinder(root,Vector3(x,height/2,0),0.22,height,column)
			w.box(root,Vector3(x,0.15,0),Vector3(0.62,0.3,0.62),marble)
			w.cylinder(root,Vector3(x,height-1.05,0),0.24,0.42,cream,0.42)
		else:
			w.model(root,"column",Vector3(x,0,0),Vector3(1.05,(height-0.85)/4.0,1.05))
	for i in range(bays): striped_arch(root,Vector3(-length/2+(i+0.5)*length/bays,height-1,0),length/bays/2-0.2,0.85,0.24,0.5,red if room_id!="sinagog" else cream,cream)
	w.box(root,Vector3(0,height+0.1,0.8),Vector3(length,0.25,2.4),cream)
	w.box(root,Vector3(0,height+0.08,-0.43),Vector3(length,0.42,0.06),painted if room_id!="sinagog" else rail)
	for i in range(int(length*3)):
		w.box(root,Vector3(-length/2+i/3.0,height+0.7,-0.36),Vector3(0.055,1.0,0.055),rail)
	w.box(root,Vector3(0,height+1.22,-0.36),Vector3(length,0.12,0.14),rail)

func mihrab(n: Node3D,depth: float) -> void:
	var p := Vector3(0,0,-depth/2+0.9)
	w.box(n,p+Vector3(0,3.6,0),Vector3(5.4,7.2,0.18),marble)
	var surround: Material=tile if room_id=="selimiye" else painted
	for side in [-1,1]:
		w.box(n,p+Vector3(side*2.15,3.5,0.12),Vector3(0.62,6.6,0.05),surround)
		for x in [1.78,2.52]: w.box(n,p+Vector3(side*x,3.6,0.16),Vector3(0.1,7.2,0.16),marble)
	w.box(n,p+Vector3(0,6.55,0.12),Vector3(3.6,0.7,0.05),surround)
	w.box(n,p+Vector3(0,7.25,0.16),Vector3(5.5,0.2,0.3),marble)
	# Half-round recess, set in front of the wall so the outer shell stays closed.
	var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(12):
		var a: float=i*PI/12; var b: float=(i+1)*PI/12
		var pa := Vector3(cos(a)*1.15,0,0.62-sin(a)*0.5); var pb := Vector3(cos(b)*1.15,0,0.62-sin(b)*0.5)
		l.quad(t,p+pa,p+pa+Vector3.UP*4.1,p+pb+Vector3.UP*4.1,p+pb)
	l.finish(t,n,wall(1,Color("b9b09c")))
	for side in [-1,1]:
		w.box(n,p+Vector3(side*1.42,2.05,0.37),Vector3(0.52,4.1,0.55),marble)
		w.cylinder(n,p+Vector3(side*1.2,1.9,0.68),0.09,3.8,wall(1,Color("8e9a90")))
	# Muqarnas hood: rows of small cells stepping towards the crown.
	for row in range(6):
		var count: int=7-row
		for i in range(count):
			w.cylinder(n,p+Vector3((i-(count-1)/2.0)*0.36,4.15+row*0.34,0.56-row*0.055),0.05,0.40,cream if (row+i)%2==0 else marble,0.21)
	striped_arch(n,p+Vector3(0,4.1,0.52),1.2,2.15,0.24,0.3,marble,cream)
	var glow := OmniLight3D.new(); n.add_child(glow)
	glow.position=p+Vector3(0,4.6,3.4); glow.omni_range=9; glow.light_energy=0.55*lamp
	glow.light_color=Color("ffdfae"); glow.shadow_enabled=false

func minbar(n: Node3D,p: Vector3) -> void:
	for i in range(12):
		var z: float=6-i*0.45; var y: float=(i+1)*0.30
		w.box(n,p+Vector3(0,y/2,z),Vector3(1.4,y,0.46),marble,true)
	var lattice: Material=wall(2,Color("d2cab8"),Color("8d8471"),0.9)
	for side in [-1,1]:
		# Triangular carved flank and sloping balustrade.
		var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES)
		var x: float=side*0.74
		l.quad(t,p+Vector3(x,0,6.3),p+Vector3(x,0.45,6.3),p+Vector3(x,4.0,0.95),p+Vector3(x,0,0.95))
		l.finish(t,n,lattice)
		var panel := SurfaceTool.new(); panel.begin(Mesh.PRIMITIVE_TRIANGLES)
		l.quad(panel,p+Vector3(x,0.45,6.3),p+Vector3(x,1.25,6.3),p+Vector3(x,4.75,0.95),p+Vector3(x,4.0,0.95))
		l.finish(panel,n,marble)
		l.beam(n,p+Vector3(x,1.28,6.3),p+Vector3(x,4.78,0.95),0.08,marble)
		l.beam(n,p+Vector3(x,0.45,6.3),p+Vector3(x,4.0,0.95),0.06,marble)
		w.box(n,p+Vector3(side*0.66,1.7,6.42),Vector3(0.24,3.4,0.26),marble)
		for dz in [0.6,1.8]: w.cylinder(n,p+Vector3(side*0.62,4.75,dz),0.09,2.5,marble)
	w.box(n,p+Vector3(0,3.35,6.42),Vector3(1.6,0.34,0.3),marble)
	w.box(n,p+Vector3(0,3.75,6.42),Vector3(1.2,0.5,0.16),lattice)
	w.box(n,p+Vector3(0,6.05,1.2),Vector3(1.6,0.24,1.6),marble)
	w.cylinder(n,p+Vector3(0,6.45,1.2),0.72,0.6,marble)
	w.cylinder(n,p+Vector3(0,7.75,1.2),0.74,2.1,w.solid(Color("2f5a4e"),0.55),0.02)
	w.cylinder(n,p+Vector3(0,8.95,1.2),0.05,0.5,brass,0.02)

func lighting(n: Node3D,width: float,depth: float,height: float) -> void:
	if room_id=="bedesten":
		for side in [-1,1]:
			for z in [-29,-10,10,29]:
				var lantern := OmniLight3D.new(); n.add_child(lantern)
				lantern.position=Vector3(side*6,5.0,z); lantern.omni_range=14
				lantern.light_color=Color("ffd6a0"); lantern.light_energy=0.75*lamp; lantern.shadow_enabled=false
		return
	for z in [-depth*0.25,depth*0.25]:
		var fill := OmniLight3D.new(); n.add_child(fill)
		fill.position=Vector3(0,5,z); fill.omni_range=maxf(width,depth)*0.43
		fill.light_color=Color("ffdcab"); fill.light_energy=0.42*lamp; fill.shadow_enabled=false
	var light := OmniLight3D.new(); n.add_child(light)
	light.position=Vector3(0,height-2,0); light.omni_range=maxf(width,depth)*0.75
	light.light_color=Color("fff0d8"); light.light_energy=0.42*lamp; light.shadow_enabled=true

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
				w.box(shop,Vector3(0,y,0.6),Vector3(4.4,0.07,1.0),w.solid(Color("6b4a33"),0.8))
				for k in range(7):
					var goods := (i*5+k*3+int(y*10))%8
					var color: Color=[Color("7c2d26"),Color("c2a064"),Color("2f4a5e"),Color("5d6b45"),Color("a55a33"),Color("d3c6a8"),Color("5b3350"),Color("3f7370")][goods]
					var px: float=(k-3)*0.57
					if (i+k)%4==0:
						w.cylinder(shop,Vector3(px,y+0.22,0.7),0.11,0.34,w.solid(color,0.35),0.17)
					else:
						var layers: int=2+goods%3
						for layer in range(layers):
							var shade: Color=color.lightened(layer*0.07)
							w.box(shop,Vector3(px,y+0.10+layer*0.10,0.7),Vector3(0.46-layer*0.02,0.085,0.50),w.solid(shade,0.95))
			w.box(shop,Vector3(0,4.0,0.2),Vector3(4.6,0.55,0.2),cream)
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
	plaster=wall(4,Color("bdb293"))
	painted=wall(2,Color("a3aeb4"),Color("3d5f8c"),1.5)
	rail=w.solid(Color("7d3547"),0.85)
	column=w.solid(Color("bda878"),0.85)
	lining(n,width,depth,height)
	var blue: StandardMaterial3D = w.solid(Color("2f5079"))
	var gold: StandardMaterial3D = w.solid(Color("c4a558"),0.5)
	w.box(n,Vector3(0,0.03,0),Vector3(width-1.8,0.04,depth-1.8),wall(1,Color("9a9484")))
	w.box(n,Vector3(0,0.06,1.5),Vector3(2.6,0.03,depth-9),w.solid(Color("5e1c1c"),0.98))
	# Barrel vault and side galleries reference the documented blue/gold interior.
	var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(40):
		var a: float=i*PI/40; var b: float=(i+1)*PI/40
		var pa := Vector3(cos(a)*8,10+sin(a)*5,-depth/2+1)
		var pb := Vector3(cos(b)*8,10+sin(b)*5,-depth/2+1)
		l.quad(t,pa,pa+Vector3(0,0,depth-2),pb+Vector3(0,0,depth-2),pb)
	var mat: StandardMaterial3D=blue.duplicate(); mat.cull_mode=BaseMaterial3D.CULL_DISABLED; l.finish(t,n,mat)
	for z in range(int(-depth/2+2),int(depth/2-1),3):
		striped_arch(n,Vector3(0,10,z),7.72,4.75,0.2,0.22,gold,gold)
	for side in [-1,1]:
		gallery(n,Vector3(side*9,0,0),depth-5,6.0,side*PI/2)
		for z in range(int(-depth/2+7),int(depth/2-6),3):
			for x in [4.0,7.0]:
				w.box(n,Vector3(side*x,0.6,z),Vector3(2.3,0.12,0.8),wood,true)
				w.box(n,Vector3(side*x,1.0,z+0.4),Vector3(2.3,0.9,0.1),wood)
				for dx in [-0.8,0.8]: w.box(n,Vector3(side*x+dx,0.28,z),Vector3(0.1,0.56,0.5),wood)
	w.box(n,Vector3(0,0.25,-depth/2+4),Vector3(8,0.5,5),stone,true)
	for x in [-5.6,-2.9,0.0,2.9,5.6]:
		var y: float=10.0+5.0*sqrt(1.0-x*x/64.0)-0.12
		l.beam(n,Vector3(x,y,-depth/2+1.1),Vector3(x,y,depth/2-1.1),0.06,gold)
	# Lunettes close both ends of the barrel vault.
	for z in [-depth/2+0.98,depth/2-0.98]:
		var end := SurfaceTool.new(); end.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(40):
			var a: float=i*PI/40; var b: float=(i+1)*PI/40
			l.quad(end,Vector3(cos(a)*8.1,9.5,z),Vector3(cos(a)*8.1,10+sin(a)*5.1,z),Vector3(cos(b)*8.1,10+sin(b)*5.1,z),Vector3(cos(b)*8.1,9.5,z))
		l.finish(end,n,plaster)
	for side in [-1,1]:
		# Flat side ceilings close the gap between vault and outer walls.
		w.box(n,Vector3(side*(width/4+3.6),10.0,0),Vector3(width/2-7.2,0.2,depth-1.8),painted)
		w.box(n,Vector3(side*8.0,9.75,0),Vector3(0.45,0.6,depth-1.8),rail)
	ark(n,-depth/2+1.0,gold)
	for z in [-9,6]: chandelier(n,Vector3(0,7.3,z),2.2,24,13.5)

func disc(n: Node3D,p: Vector3,r: float,depth: float,mat: Material) -> void:
	var m: MeshInstance3D=w.cylinder(n,p,r,depth,mat); m.rotation.x=PI/2

func ark(n: Node3D,z: float,gold: Material) -> void:
	# Painted apse, rose window and gabled marble ark of the Grand Synagogue.
	var blue: Material=w.solid(Color("27456b"),0.9)
	w.box(n,Vector3(0,4.6,z),Vector3(7.6,9.2,0.12),painted)
	disc(n,Vector3(0,9.2,z),3.8,0.12,blue)
	for i in range(14):
		var a: float=(i+0.5)*PI/14
		disc(n,Vector3(cos(a)*3.1,9.2+sin(a)*3.1,z+0.08),0.11,0.04,gold)
	striped_arch(n,Vector3(0,9.2,z+0.15),3.8,3.8,0.34,0.3,cream,rail)
	for side in [-1,1]: w.box(n,Vector3(side*3.97,4.6,z+0.15),Vector3(0.34,9.2,0.3),cream)
	var glass: StandardMaterial3D=w.solid(Color("2b63b8"),0.3).duplicate()
	glass.emission_enabled=true; glass.emission=Color("2f74d8"); glass.emission_energy_multiplier=0.9
	disc(n,Vector3(0,9.3,z+0.12),1.75,0.1,cream)
	disc(n,Vector3(0,9.3,z+0.18),0.62,0.06,glass)
	for i in range(10):
		var a: float=i*TAU/10
		disc(n,Vector3(cos(a)*1.2,9.3+sin(a)*1.2,z+0.18),0.32,0.06,glass)
	for flip in [0,1]:
		for i in range(3):
			var a: float=i*TAU/3-PI/2+flip*PI; var b: float=(i+1)*TAU/3-PI/2+flip*PI
			l.beam(n,Vector3(cos(a)*0.55,9.3+sin(a)*0.55,z+0.24),Vector3(cos(b)*0.55,9.3+sin(b)*0.55,z+0.24),0.035,cream)
	w.box(n,Vector3(0,3.2,z+0.45),Vector3(2.0,5.2,0.5),w.solid(Color("4a1518"),0.95))
	for side in [-1,1]:
		for x in [1.25,1.75]:
			w.cylinder(n,Vector3(side*x,3.1,z+0.75),0.16,5.0,marble)
			w.box(n,Vector3(side*x,0.6,z+0.75),Vector3(0.46,0.4,0.46),marble)
			w.box(n,Vector3(side*x,5.65,z+0.75),Vector3(0.46,0.3,0.46),marble)
		var slope: MeshInstance3D=w.box(n,Vector3(side*1.05,6.75,z+0.7),Vector3(2.5,0.22,0.8),marble)
		slope.rotation.z=-side*0.58
	w.box(n,Vector3(0,5.95,z+0.7),Vector3(4.2,0.34,0.8),marble)
	w.box(n,Vector3(0,6.35,z+0.6),Vector3(2.0,0.6,0.4),marble)
	disc(n,Vector3(0,6.5,z+0.86),0.26,0.06,gold)
	var glow := OmniLight3D.new(); n.add_child(glow)
	glow.position=Vector3(0,6.0,z+4.5); glow.omni_range=10; glow.light_energy=0.6*lamp
	glow.light_color=Color("ffe0b4"); glow.shadow_enabled=false

func iznik_tiles(n: Node3D,width: float,depth: float) -> void:
	# Iznik tile revetment: Selimiye's qibla wall is tiled to window height, Üç Şerefeli
	# keeps tiled panels and lunettes, Eski Cami and II. Bayezid only frame the mihrab.
	var reach: float={"selimiye":width/2-2.0,"ucserefeli":width/2-3.0}.get(room_id,4.6)
	var top: float={"selimiye":4.4,"ucserefeli":3.4}.get(room_id,2.6)
	for side in [-1,1]:
		var inner: float=12.8 if room_id=="selimiye" else 3.0 # clear of the mihrab frame and existing panels
		if reach<=inner: continue
		var x: float=side*(inner+reach)/2
		w.box(n,Vector3(x,top/2+0.3,-depth/2+0.86),Vector3(reach-inner,top,0.05),tile)
		w.box(n,Vector3(x,top+0.36,-depth/2+0.9),Vector3(reach-inner+0.2,0.12,0.12),marble)
		if room_id in ["selimiye","ucserefeli"]:
			# Tiled side walls next to the qibla corner.
			w.box(n,Vector3(side*(width/2-0.86),top/2+0.3,-depth/2+6),Vector3(0.05,top,9.0),tile)
