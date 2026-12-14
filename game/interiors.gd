extends RefCounted
## Walkable, simplified studies; dimensions and decoration are not survey data.
var l: RefCounted
var w: Node3D
var plaster: Material
var gold: Material
var tiles: Material
var wood: Material

func finish_material(color: Color,kind: int=0) -> ShaderMaterial:
	var key := "interior:"+color.to_html()+":"+str(kind)
	if w.material_cache.has(key): return w.material_cache[key]
	var material := ShaderMaterial.new()
	material.shader=preload("res://interior_surface.gdshader")
	material.set_shader_parameter("tint",color)
	material.set_shader_parameter("kind",kind)
	w.material_cache[key]=material
	return material

func build(landmarks: RefCounted,n: Node3D,width: float,depth: float,height: float,mat: Material) -> void:
	l=landmarks
	w=l.w
	plaster=finish_material(Color("b9ad96"))
	gold=w.solid(Color("bfa366"),0.5,0.25)
	tiles=finish_material(Color("254f60"),2)
	wood=finish_material(Color("664632"),3)
	var id := str(n.name)
	var mosque := id!="bedesten"
	# Separate walls leave a real 4 m doorway; the entire room is empty collision space.
	for side in [-1,1]:
		w.box(n,Vector3(side*(width/2-0.4),height/2,0),Vector3(0.8,height,depth),mat,true)
		w.box(n,Vector3(side*(width/4+1),height/2,depth/2-0.4),Vector3(width/2-2,height,0.8),mat,true)
	w.box(n,Vector3(0,height/2,-depth/2+0.4),Vector3(width,height,0.8),mat,true)
	w.box(n,Vector3(0,(height+4.7)/2,depth/2-0.4),Vector3(4,height-4.7,0.8),mat,true)
	w.box(n,Vector3(0,-0.1,0),Vector3(width,0.2,depth),w.mats.paving,true)
	l.arch(n,Vector3(0,3.1,depth/2+0.15),2,1.6,0.3,0.7,l.pale)
	for side in [-1,1]:
		var door: MeshInstance3D=w.box(n,Vector3(side*2.15,1.5,depth/2+1),Vector3(0.15,3,1.8),w.mats.wood)
		w.box(n,Vector3(side*2.05,1.5,depth/2+1.4),Vector3(0.08,0.3,0.1),gold)
	w.text3d(n,"İÇERİYİ GEZ",Vector3(0,4.35,depth/2+0.6),36,Color("eadbb7"))
	l.interiors.append({"id":id,"root":n,"depth":depth,"width":width})
	if mosque:
		prayer_hall(n,width,depth,height,id)
	else:
		market_hall(n,width,depth,height)
	wall_details(n,width,depth,height,mosque)
	# Restrained warm pools replace the room-wide bright fill.
	for z in [-depth*0.27,depth*0.27]:
		var light := OmniLight3D.new()
		n.add_child(light)
		light.position=Vector3(0,minf(height-2,7),z)
		light.omni_range=minf(maxf(width,depth)*0.40,22.0)
		light.light_color=Color("ffe4bb")
		light.light_energy=0.48
		light.shadow_enabled=false
	# A downward shadowed source gives columns and furnishings depth.
	var key := SpotLight3D.new()
	n.add_child(key)
	key.position=Vector3(0,height-4.5,0)
	key.rotation_degrees.x=-90
	key.spot_range=height+8
	key.spot_angle=68
	key.light_color=Color("f5e4ca")
	key.light_energy=1.5
	key.shadow_enabled=true

func ceiling_cell(n: Node3D,p: Vector3,sx: float,sz: float,rise: float) -> void:
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	t.set_smooth_group(0)
	var radius := minf(sx,sz)*0.47
	var angles: Array[float]=[]
	for i in range(48): angles.append(i*TAU/48)
	# Include exact rectangular corners so neighbouring ceiling cells have no gaps.
	for x in [-1,1]:
		for z in [-1,1]:
			var corner: float=fposmod(atan2(z*sz,x*sx),TAU)
			if not angles.has(corner): angles.append(corner)
	angles.sort()
	for i in range(angles.size()):
		var a: float=angles[i]
		var b: float=angles[(i+1)%angles.size()]
		var va := Vector3(cos(a),0,sin(a))
		var vb := Vector3(cos(b),0,sin(b))
		var edge_a: float=minf(sx*0.5/maxf(absf(va.x),0.001),sz*0.5/maxf(absf(va.z),0.001))
		var edge_b: float=minf(sx*0.5/maxf(absf(vb.x),0.001),sz*0.5/maxf(absf(vb.z),0.001))
		l.quad(t,p+va*radius,p+vb*radius,p+vb*edge_b,p+va*edge_a)
		for j in range(10):
			var u: float=j*PI/20
			var v: float=(j+1)*PI/20
			l.quad(t,p+va*radius*cos(u)+Vector3.UP*rise*sin(u),p+vb*radius*cos(u)+Vector3.UP*rise*sin(u),p+vb*radius*cos(v)+Vector3.UP*rise*sin(v),p+va*radius*cos(v)+Vector3.UP*rise*sin(v))
	l.finish(t,n,plaster)
	rosette(n,p+Vector3(0,rise-0.28,0),minf(radius*0.20,1.5),true)
	# Radial painted ribs make the dome readable from the floor.
	for i in range(16):
		var a: float=i*TAU/16
		for j in range(8):
			var u: float=j*PI/16
			var v: float=(j+1)*PI/16
			l.beam(n,p+Vector3(cos(a)*radius*cos(u),rise*sin(u)-0.035,sin(a)*radius*cos(u)),p+Vector3(cos(a)*radius*cos(v),rise*sin(v)-0.035,sin(a)*radius*cos(v)),0.035,gold)

func prayer_hall(n: Node3D,width: float,depth: float,height: float,id: String) -> void:
	var carpet: Material=finish_material(Color("733934") if id!="bayezid" else Color("345b53"),1)
	w.box(n,Vector3(0,0.018,0),Vector3(width-1.8,0.025,depth-1.8),carpet)
	for side in [-1,1]:
		w.box(n,Vector3(side*(width/2-1.2),0.034,0),Vector3(0.07,0.009,depth-2.4),gold)
		w.box(n,Vector3(0,0.034,side*(depth/2-1.2)),Vector3(width-2.4,0.009,0.07),gold)
	var nx := 3 if id=="eskicami" else 1
	var nz := nx
	for x in range(nx):
		for z in range(nz):
			ceiling_cell(n,Vector3((x-(nx-1)*0.5)*width/nx,height-4,(z-(nz-1)*0.5)*depth/nz),width/nx,depth/nz,3.7)
	if id=="eskicami":
		for x in [-8.25,8.25]:
			for z in [-8.25,8.25]:
				w.box(n,Vector3(x,(height-4)/2,z),Vector3(2.8,height-4,2.8),plaster,true)
				column_trim(n,Vector3(x,0,z),2.8,height-4)
	elif id=="selimiye":
		for i in range(8):
			var a: float=(i+0.5)*TAU/8
			var p := Vector3(sin(a)*18,0,cos(a)*18)
			w.box(n,p+Vector3(0,(height-4)/2,0),Vector3(2.1,height-4,2.1),plaster,true)
			column_trim(n,p,2.1,height-4)
	# Stylized mihrab and minbar, without fabricated inscriptions.
	w.box(n,Vector3(0,2.6,-depth/2+0.9),Vector3(4.2,5.2,0.4),l.pale)
	w.box(n,Vector3(0,1.7,-depth/2+1.14),Vector3(2.4,3.4,0.1),w.solid(Color("526c70")))
	l.arch(n,Vector3(0,3.4,-depth/2+1.22),1.2,1.5,0.22,0.2,gold)
	for side in [-1,1]:
		w.cylinder(n,Vector3(side*1.7,2.0,-depth/2+1.25),0.14,4.0,plaster)
		w.box(n,Vector3(side*2.7,2.3,-depth/2+0.85),Vector3(0.7,4.4,0.12),tiles)
	rosette(n,Vector3(0,6.0,-depth/2+0.95),0.7,false)
	for i in range(8):
		w.box(n,Vector3(-5,(i+1)*0.18,-depth/2+6-i*0.45),Vector3(1.4,(i+1)*0.36,0.47),l.pale,true)
		for side in [-1,1]:
			w.cylinder(n,Vector3(-5+side*0.65,(i+1)*0.36+0.45,-depth/2+6-i*0.45),0.04,0.9,wood)
	for side in [-1,1]:
		l.beam(n,Vector3(-5+side*0.65,1.3,-depth/2+6),Vector3(-5+side*0.65,3.8,-depth/2+2.85),0.065,wood)
	# Low ring chandelier; decorative, no collision in the walking area.
	for i in range(24):
		var a: float=i*TAU/24
		var b: float=(i+1)*TAU/24
		l.beam(n,Vector3(cos(a)*4,4.8,sin(a)*4),Vector3(cos(b)*4,4.8,sin(b)*4),0.045,gold)
		var lamp: StandardMaterial3D=w.solid(Color("f3d39a")).duplicate()
		lamp.emission_enabled=true
		lamp.emission=Color("efba67")
		lamp.emission_energy_multiplier=0.7
		w.cylinder(n,Vector3(cos(a)*4,4.95,sin(a)*4),0.10,0.24,lamp)
	for x in [-3,3]: l.beam(n,Vector3(x,4.8,0),Vector3(x,height-1,0),0.025,gold)
	# Interior window surrounds and blue tile bands provide scale and colour.
	for side in [-1,1]:
		for z in range(int(-depth/2+4),int(depth/2-3),6):
			var face := Node3D.new()
			n.add_child(face)
			face.position=Vector3(side*(width/2-0.85),0,z)
			face.rotation.y=-side*PI/2
			l.window(face,Vector3(0,3.4,0),1.6,2.8)
			w.box(face,Vector3(0,0.8,0.05),Vector3(3.3,1.3,0.08),tiles)
			# Pale glass behind a fine lattice suggests daylight without open wall holes.
			w.box(face,Vector3(0,3.4,0.085),Vector3(1.42,2.6,0.02),w.solid(Color("819da4"),0.26))
			for dx in [-0.48,0.0,0.48]:
				w.box(face,Vector3(dx,3.4,0.13),Vector3(0.035,2.6,0.04),gold)
			for dy in [2.55,3.15,3.75,4.35]:
				w.box(face,Vector3(0,dy,0.13),Vector3(1.42,0.035,0.04),gold)

func column_trim(n: Node3D,p: Vector3,size: float,height: float) -> void:
	for y in [0.18,0.42,height-0.65,height-0.25]:
		w.box(n,p+Vector3(0,y,0),Vector3(size+0.24,0.16,size+0.24),l.pale)
	for side in [-1,1]:
		w.box(n,p+Vector3(0,1.3,side*(size/2+0.025)),Vector3(size-0.3,1.4,0.04),tiles)
		w.box(n,p+Vector3(side*(size/2+0.025),1.3,0),Vector3(0.04,1.4,size-0.3),tiles)

func rosette(n: Node3D,p: Vector3,radius: float,horizontal: bool) -> void:
	for ring in [0.55,1.0]:
		for i in range(24):
			var a: float=i*TAU/24
			var b: float=(i+1)*TAU/24
			var va: Vector3=Vector3(cos(a),sin(a),0)*radius*ring
			var vb: Vector3=Vector3(cos(b),sin(b),0)*radius*ring
			if horizontal:
				va=Vector3(va.x,0,va.y)
				vb=Vector3(vb.x,0,vb.y)
			l.beam(n,p+va,p+vb,0.022,gold)
	for i in range(8):
		var a: float=i*TAU/8
		var b: float=(i+3)*TAU/8
		var va := Vector3(cos(a),sin(a),0)*radius*0.82
		var vb := Vector3(cos(b),sin(b),0)*radius*0.82
		if horizontal:
			va=Vector3(va.x,0,va.y)
			vb=Vector3(vb.x,0,vb.y)
		l.beam(n,p+va,p+vb,0.018,gold)

func wall_details(n: Node3D,width: float,depth: float,height: float,mosque: bool) -> void:
	for side in [-1,1]:
		for y in [0.18,1.65,height-4.25]:
			w.box(n,Vector3(side*(width/2-0.9),y,0),Vector3(0.22,0.16,depth-1.8),l.pale)
		for z in range(int(-depth/2+4),int(depth/2-3),6):
			var panel := Node3D.new()
			n.add_child(panel)
			panel.position=Vector3(side*(width/2-0.92),0,z)
			panel.rotation.y=-side*PI/2
			if mosque:
				l.arch(panel,Vector3(0,5.4,0),1.55,1.8,0.13,0.1,plaster)
				rosette(panel,Vector3(0,6.25,0.12),0.40,false)
			else:
				w.box(panel,Vector3(0,2.4,0),Vector3(3.4,0.14,0.7),wood)
	# Back-wall cornices never cross the entrance.
	for y in [0.18,1.65,height-4.25]:
		w.box(n,Vector3(0,y,-depth/2+0.9),Vector3(width-1.8,0.16,0.22),l.pale)

func market_hall(n: Node3D,width: float,depth: float,height: float) -> void:
	w.box(n,Vector3(0,0.02,0),Vector3(width-1.6,0.02,depth-1.6),w.mats.paving)
	for x in [-1,1]:
		for z in range(7):
			ceiling_cell(n,Vector3(x*width/4,height-3,(z-3)*depth/7),width/2,depth/7,2.7)
			var p := Vector3(x*(width/2-3),0,(z-3)*10)
			w.box(n,p+Vector3(0,0.5,0),Vector3(3,1,4),wood,true)
			for dz in [-1.8,1.8]:
				w.box(n,p+Vector3(x*1.25,1.5,dz),Vector3(0.12,3,0.12),wood)
			for y in [1.5,2.2,2.9]:
				w.box(n,p+Vector3(x*1.25,y,0),Vector3(0.65,0.10,3.7),wood)
			for j in range(5):
				var clay: Material=w.solid([Color("9a6749"),Color("496c71"),Color("b49a70")][j%3])
				w.cylinder(n,p+Vector3(x*1.2,1.76,-1.4+j*0.65),0.18,0.42,clay,0.12)
				w.cylinder(n,p+Vector3(x*1.2,2.43,-1.4+j*0.65),0.12,0.36,clay,0.16)
			for dz in [-1.6,0.0,1.6]:
				w.box(n,p+Vector3(-x*1.515,0.5,dz),Vector3(0.04,0.65,1.2),plaster)
			for i in range(5):
				w.box(n,p+Vector3(0,1.05+i*0.065,0),Vector3(2.4,0.06,2.8),w.solid([Color("984b42"),Color("3e6c6a"),Color("c7a763")][i%3]))
	for z in [-depth*0.34,0.0,depth*0.34]:
		l.beam(n,Vector3(0,height-1,z),Vector3(0,4.8,z),0.035,wood)
		w.cylinder(n,Vector3(0,4.45,z),0.32,0.65,w.solid(Color("d9bb7c")))
		for y in [4.08,4.8]: w.cylinder(n,Vector3(0,y,z),0.4,0.10,gold)
