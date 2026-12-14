extends Node3D

const LandmarkScript = preload("res://landmarks.gd")
var landmarks: RefCounted
var road_x: Array[float] = [-280.0,-140.0,0.0,140.0,280.0]
var road_z: Array[float] = [-475.0,-345.0,-220.0,-100.0,54.0,180.0]
var mats: Dictionary = {}
var stops: Array[Dictionary] = []
var static_count: int = 0
var material_cache: Dictionary = {}
var model_cache: Dictionary = {}
var tree_spots: Array = [[],[]]
var sky3d: Node
var hour := 15.0

func solid(color: Color, rough: float = 0.8, metal: float = 0.0) -> StandardMaterial3D:
	var key := "solid:"+color.to_html()+":"+str(rough)+":"+str(metal)
	if material_cache.has(key):
		return material_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	material_cache[key]=m
	return m

func surface(id: String, tint: Color, scale_uv: float = 0.33) -> StandardMaterial3D:
	var key := id+":"+tint.to_html()+":"+str(scale_uv)
	if material_cache.has(key):
		return material_cache[key]
	var m: StandardMaterial3D = solid(tint).duplicate()
	var base := "res://assets/" + id
	if ResourceLoader.exists(base + "_color.jpg"):
		m.albedo_texture = load(base + "_color.jpg")
		m.normal_enabled = true
		m.normal_texture = load(base + "_normal.jpg")
		m.normal_scale = 0.7
		m.roughness_texture = load(base + "_rough.jpg")
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE * scale_uv
	material_cache[key]=m
	return m

func box(parent: Node3D, pos: Vector3, size: Vector3, material: Material, collision: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = material
	parent.add_child(mi)
	mi.position = pos
	if collision:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var primitive := BoxShape3D.new()
		primitive.size = size
		shape.shape = primitive
		body.add_child(shape)
		mi.add_child(body)
		static_count += 1
	return mi

func cylinder(parent: Node3D, pos: Vector3, radius: float, height: float, material: Material, top: float = -1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius if top < 0.0 else top
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 16
	mi.mesh = mesh
	mi.material_override = material
	parent.add_child(mi)
	mi.position = pos
	return mi

func text3d(parent: Node3D, text: String, pos: Vector3, size: int = 70, color: Color = Color.WHITE) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = size
	label.pixel_size = 0.008
	label.modulate = color
	label.outline_size = 3
	parent.add_child(label)
	label.position = pos
	return label

func _ready() -> void:
	mats.asphalt = surface("asphalt_02", Color(0.57,0.59,0.61),0.4)
	mats.paving = surface("concrete_layers_02", Color(0.9,0.86,0.76),0.7)
	mats.brick = surface("brick_wall_001",Color(0.88,0.84,0.77),0.4)
	mats.cream = surface("concrete_layers_02",Color(0.88,0.84,0.73),0.25)
	mats.roof = solid(Color("6d3a29"))
	mats.metal = solid(Color("253235"),0.32,0.65)
	mats.white = solid(Color("dfdbca"))
	mats.glass = solid(Color("1e3542"),0.17,0.65)
	mats.wood = solid(Color("594333"))
	mats.leaf = solid(Color("4c5d2f"))
	build_roads()
	build_district()
	build_expansion()
	build_river()
	landmarks = LandmarkScript.new(self)
	landmarks.build()
	build_stops()
	build_street_atmosphere()
	merge_static_geometry()
	# These bring their own meshes, so they are added after the merge.
	plant_trees()
	build_environment()
	build_hills()

func gather_geometry(node: Node, found: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D and node.mesh != null and node.is_visible_in_tree():
		found.append(node)
	for child in node.get_children():
		gather_geometry(child,found)

func merge_static_geometry() -> void:
	var found: Array[MeshInstance3D]=[]
	gather_geometry(self,found)
	# Merge static surfaces by material and spatial block. Retain every original collider.
	var groups: Dictionary={}
	for instance in found:
		# Keep authored ArrayMesh surfaces intact; merge only primitive surfaces.
		if instance.mesh is ArrayMesh:
			continue
		var material: Material=instance.material_override
		var cell := Vector2i(floori(instance.global_position.x/35),floori(instance.global_position.z/35))
		var key := str(material.get_instance_id())+":"+str(cell)
		if not groups.has(key):
			var tool := SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			tool.set_material(material)
			groups[key]=tool
		var tool: SurfaceTool=groups[key]
		tool.append_from(instance.mesh,0,global_transform.affine_inverse()*instance.global_transform)
		instance.mesh=null
	for key in groups:
		var combined := MeshInstance3D.new()
		combined.mesh=groups[key].commit()
		add_child(combined)
	print("District batches: ",found.size()," -> ",groups.size())

func model_mesh(id: String) -> Mesh:
	# Blender models are exported by tools/make_models.py.
	if not model_cache.has(id):
		var scene: Node=load("res://assets/models/"+id+".glb").instantiate()
		var found: Array[Node]=scene.find_children("*","MeshInstance3D",true,false)
		model_cache[id]=found[0].mesh
		scene.free()
	return model_cache[id]

func model(parent: Node3D,id: String,pos: Vector3,size: Vector3=Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh=model_mesh(id)
	parent.add_child(mi)
	mi.position=pos
	mi.scale=size
	return mi

func set_hour(value: float) -> void:
	hour=value
	if sky3d!=null: sky3d.current_time=value

func has_dynamic_sky() -> bool:
	return RenderingServer.get_current_rendering_method()=="forward_plus" and ResourceLoader.exists("res://addons/sky_3d/src/Sky3D.gd")

func build_environment() -> void:
	if has_dynamic_sky():
		build_dynamic_sky()
	else:
		build_static_sky()

func build_dynamic_sky() -> void:
	sky3d=load("res://addons/sky_3d/src/Sky3D.gd").new()
	add_child(sky3d)
	sky3d.game_time_enabled=false
	sky3d.tod.utc=3.0
	sky3d.tod.latitude=deg_to_rad(41.68)
	sky3d.tod.longitude=deg_to_rad(26.56)
	sky3d.tod.month=5
	sky3d.tod.day=20
	set_hour(hour)
	sky3d.sun_energy=1.35
	sky3d.ambient_energy=0.75
	sky3d.camera_exposure=1.15
	sky3d.sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sky3d.sun.directional_shadow_max_distance=170
	var env: Environment=sky3d.environment
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled=true
	env.ssao_radius=1.5
	env.ssao_intensity=1.7
	env.ssr_enabled=true
	env.glow_enabled=true
	get_viewport().screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA

func build_hills() -> void:
	# Low Thracian ridges beyond the playable area; Edirne itself is a river plain.
	if not ClassDB.class_exists("Terrain3D"): return
	var terrain: Node=ClassDB.instantiate("Terrain3D")
	add_child(terrain)
	terrain.collision.mode=0
	var noise := FastNoiseLite.new()
	noise.seed=22
	noise.frequency=0.0028
	var n := 512
	var step := 4.0
	var heights := Image.create_empty(n,n,false,Image.FORMAT_RF)
	var tint := Image.create_empty(n,n,false,Image.FORMAT_RGBA8)
	for x in n:
		for y in n:
			var p := Vector2(x-n/2.0,y-n/2.0)*step
			var d: float=maxf(absf(p.x)-322,absf(p.y+5)-562)
			var river: bool=absf(p.y-220)<32 or absf(p.y-340)<52
			var bank: float=smoothstep(0,120,minf(absf(p.y-220)-30,absf(p.y-340)-50))
			var h := -14.0
			if d>0: h=-0.7+smoothstep(20,330,d)*(15+17*noise.get_noise_2d(p.x,p.y))*bank
			if d>0 and river: h=-1.6
			heights.set_pixel(x,y,Color(h,0,0,1))
			var field: float=noise.get_noise_2d(p.x*5,p.y*5)
			var color := Color(0.19,0.26,0.10).lerp(Color(0.36,0.33,0.16),clampf(field+0.45,0,1))
			tint.set_pixel(x,y,Color(0.12,0.21,0.24) if river else color)
	terrain.vertex_spacing=step
	terrain.data.import_images([heights,null,tint],Vector3(-n,0,-n)*step/2,0.0,1.0)
	terrain.material.show_colormap=true
	terrain.material.world_background=0
	# Plain fields carry the horizon beyond the detailed terrain.
	var fields: StandardMaterial3D=solid(Color(0.27,0.31,0.14),1.0).duplicate()
	fields.metallic_specular=0.0 # No sky glare at grazing angles.
	for side in [-1,1]:
		box(self,Vector3(side*2500,-1.5,0),Vector3(3000,1,8000),fields)
		box(self,Vector3(0,-1.5,side*2500),Vector3(2100,1,3000),fields)

func plant_trees() -> void:
	for i in range(2):
		var many := MultiMesh.new()
		many.transform_format=MultiMesh.TRANSFORM_3D
		many.mesh=model_mesh(["tree_a","tree_b"][i])
		many.instance_count=tree_spots[i].size()
		for k in range(tree_spots[i].size()): many.set_instance_transform(k,tree_spots[i][k])
		var node := MultiMeshInstance3D.new()
		node.multimesh=many
		add_child(node)

func build_static_sky() -> void:
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	if ResourceLoader.exists("res://assets/sky.hdr"):
		var sky_material := PanoramaSkyMaterial.new()
		sky_material.panorama = load("res://assets/sky.hdr")
		sky.sky_material = sky_material
	else:
		var sky_material := ProceduralSkyMaterial.new()
		sky_material.sky_top_color = Color("527eab")
		sky_material.sky_horizon_color = Color("beced1")
		sky.sky_material = sky_material
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.36
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.fog_enabled = true
	env.fog_light_color = Color("a4b4b5")
	env.fog_density = 0.00045
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		env.ssao_enabled = true
		env.ssao_radius = 1.5
		env.ssao_intensity = 1.7
		env.ssr_enabled = true
		env.glow_enabled = true
		get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	environment.environment = env
	add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-26,-48,0)
	sun.light_color = Color(1.0,0.90,0.76)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 170
	add_child(sun)

func build_roads() -> void:
	var ground := surface("concrete_layers_02",Color("8a8871"),0.3)
	var lawn := ShaderMaterial.new()
	lawn.shader=load("res://grass.gdshader")
	# Split terrain leaves real openings below both bridge decks.
	box(self,Vector3(0,-0.4,-187.5),Vector3(640,0.8,755),lawn,true)
	box(self,Vector3(0,-0.4,270),Vector3(640,0.8,40),lawn,true)
	box(self,Vector3(0,-0.4,470),Vector3(640,0.8,160),lawn,true)
	box(self,Vector3(0,0.004,0),Vector3(188,0.008,192),ground)
	box(self,Vector3(0,-6,0),Vector3(640,1,1120),ground,true)
	box(self,Vector3(0,0.02,0),Vector3(13,0.05,208),mats.asphalt)
	for z in [-62,54]:
		box(self,Vector3(0,0.035,z),Vector3(182,0.05,12),mats.asphalt)
	for x in [-68,68]:
		box(self,Vector3(x,0.025,-4),Vector3(12,0.05,128),mats.asphalt)
	for x in [-1,1]:
		for z in [-15,86]:
			var length := 98.0 if z == -15 else 51.0
			box(self,Vector3(x*9.0,0.13,z),Vector3(4.8,0.26,length),mats.paving,true)
		for z in [-62,54]:
			for dx in [-39,39]:
				box(self,Vector3(dx,0.13,z+x*8.0),Vector3(53,0.26,4),mats.paving,true)
	for z in range(-94,99,7):
		if abs(z+62) > 8 and abs(z-54) > 8:
			box(self,Vector3(0,0.06,z),Vector3(0.12,0.012,3.2),mats.white)
	for z in [-52,44]:
		for x in range(-5,6,2):
			box(self,Vector3(x,0.07,z),Vector3(0.85,0.014,3.0),mats.white)
	for x in [-6.25,6.25]:
		box(self,Vector3(x,0.07,-4),Vector3(0.1,0.015,194),mats.white)
	for z in range(-95,101,21):
		for side in [-1,1]:
			if abs(z-54) > 10 and abs(z+62) > 10:
				streetlight(Vector3(side*7.6,0.26,z),side)
	for x in [-319,319]:
		box(self,Vector3(x,0.7,-5),Vector3(1,1.4,1110),mats.brick,true)
	for z in [-559,549]:
		box(self,Vector3(0,0.7,z),Vector3(638,1.4,1),mats.brick,true)
	for spec in [[Vector3(-321,10,0),Vector3(1,20,1120)],[Vector3(321,10,0),Vector3(1,20,1120)],[Vector3(0,10,-561),Vector3(642,20,1)],[Vector3(0,10,551),Vector3(642,20,1)]]:
		var wall := box(self,spec[0],spec[1],mats.white,true)
		wall.visible=false

func streetlight(pos: Vector3, side: int) -> void:
	cylinder(self,pos+Vector3(0,3.0,0),0.065,6,mats.metal,0.035)
	box(self,pos+Vector3(-side*0.65,6,0),Vector3(1.4,0.07,0.07),mats.metal)
	box(self,pos+Vector3(-side*1.28,5.96,0),Vector3(0.7,0.14,0.32),mats.metal)
	cylinder(self,pos+Vector3(0,0.1,0),0.16,0.2,mats.metal)

func building(pos: Vector3, width: float, depth: float, floors: int, variant: int, angle: float, shop_name: String = "") -> void:
	var root := Node3D.new()
	add_child(root)
	root.position = pos
	root.rotation.y = angle
	var height := floors*3.15
	var colors := [Color("bfb6a1"),Color("a58f76"),Color("bfc0b3"),Color("a89c8e"),Color("c4af8a")]
	var plaster := surface("concrete_layers_02",colors[variant%colors.size()],0.35)
	box(root,Vector3(0,height/2,0),Vector3(width,height,depth),plaster,true)
	box(root,Vector3(0,0.45,depth/2+0.03),Vector3(width,0.9,0.14),mats.brick)
	for f in range(floors+1):
		box(root,Vector3(0,f*3.15+0.10,depth/2+0.08),Vector3(width+0.1,0.15,0.25),mats.white)
	var columns := int(width/2.5)
	for f in range(floors):
		for c in range(columns):
			var x := (c-(columns-1)/2.0)*2.5
			var y := f*3.15+1.75
			box(root,Vector3(x,y,depth/2+0.10),Vector3(1.36,1.65,0.16),mats.wood)
			box(root,Vector3(x,y,depth/2+0.20),Vector3(1.17,1.43,0.05),mats.glass)
			box(root,Vector3(x,y,depth/2+0.24),Vector3(0.05,1.45,0.04),mats.white)
			box(root,Vector3(x,y,depth/2+0.24),Vector3(1.2,0.05,0.04),mats.white)
			box(root,Vector3(x,y-0.85,depth/2+0.26),Vector3(1.5,0.13,0.45),mats.white)
			if f>0 and (variant+c)%3==0:
				box(root,Vector3(x,y-0.82,depth/2+0.65),Vector3(1.9,0.16,1.1),mats.paving)
				for rail in range(9):
					box(root,Vector3(x-0.85+rail*0.21,y-0.28,depth/2+1.1),Vector3(0.025,0.95,0.025),mats.metal)
				box(root,Vector3(x,y+0.21,depth/2+1.1),Vector3(1.9,0.045,0.045),mats.metal)
				box(root,Vector3(x+0.5,y-0.6,depth/2+0.75),Vector3(0.6,0.35,0.35),solid(Color("835141")))
				box(root,Vector3(x+0.5,y-0.3,depth/2+0.75),Vector3(0.65,0.2,0.4),mats.leaf)
	# Roof pitch, eaves, seams and chimneys give each facade an actual silhouette.
	for side in [-1,1]:
		var roof := box(root,Vector3(0,height+0.9,side*depth/4),Vector3(width+0.9,0.18,depth/2+0.6),mats.roof)
		roof.rotation.x = side*deg_to_rad(18)
		for seam in range(int(width/0.4)):
			var rib := box(root,Vector3(-width/2+seam*0.4,height+1.01,side*depth/4),Vector3(0.04,0.05,depth/2+0.6),solid(Color("824d36")))
			rib.rotation.x = side*deg_to_rad(18)
	box(root,Vector3(width*0.25,height+1.6,-depth*0.2),Vector3(0.65,1.8,0.65),mats.brick)
	box(root,Vector3(width*0.25,height+2.55,-depth*0.2),Vector3(0.85,0.12,0.85),mats.white)
	for x in [-width/2+0.15,width/2-0.15]:
		cylinder(root,Vector3(x,height/2,depth/2+0.2),0.055,height,mats.metal)
	if not shop_name.is_empty():
		var awning_color: Color=[Color("435d55"),Color("8d4939"),Color("53657a"),Color("ab8950"),Color("675260")][variant%5]
		box(root,Vector3(0,1.4,depth/2+0.3),Vector3(width-0.6,2.5,0.15),mats.wood)
		for c in [-1,1]:
			box(root,Vector3(c*width*0.24,1.4,depth/2+0.4),Vector3(width*0.38,2.2,0.04),mats.glass)
		box(root,Vector3(0,1.3,depth/2+0.41),Vector3(1.2,2.3,0.05),mats.metal)
		box(root,Vector3(0,3.0,depth/2+0.8),Vector3(width,0.18,1.8),solid(awning_color))
		for stripe in range(int(width/0.6)):
			var x: float=-width/2+0.3+stripe*0.6
			box(root,Vector3(x,3.1,depth/2+0.8),Vector3(0.22,0.015,1.8),mats.white)
			box(root,Vector3(x,2.86,depth/2+1.68),Vector3(0.22,0.35,0.04),mats.white)
		box(root,Vector3(0,2.86,depth/2+1.66),Vector3(width,0.35,0.04),solid(awning_color))
		# Recess-like display panels with shelves and varied goods break up blank glass.
		for side in [-1,1]:
			for shelf in range(3):
				box(root,Vector3(side*width*0.24,0.65+shelf*0.55,depth/2+0.46),Vector3(width*0.32,0.06,0.08),mats.wood)
				for item in range(5):
					box(root,Vector3(side*width*0.24+(item-2)*0.65,0.84+shelf*0.55,depth/2+0.47),Vector3(0.28,0.3,0.1),solid([Color("ba9c69"),Color("9b6250"),Color("6d876f")][(item+variant+shelf)%3]))
		box(root,Vector3(0,3.43,depth/2+0.33),Vector3(width,0.68,0.22),solid(Color("243e38")))
		text3d(root,shop_name,Vector3(0,3.43,depth/2+0.48),66,Color("e7d9b5"))

func build_district() -> void:
	var names := ["ROTA KAHVESİ","TRAKYA FIRINI","LEZZET DURAĞI","SAHAF","GEZGİN ATÖLYESİ"]
	for side in [-1,1]:
		for i in range(5):
			var z := -39.0+i*17.0
			building(Vector3(side*20.0,0.26,z),14.0,15.0,2+i%2,i+(1 if side==1 else 0),-side*PI/2,names[i])
		for i in range(5):
			building(Vector3(side*48.0,0.0,-40+i*17),13.0,17.0,2+(i+1)%3,i+2,-side*PI/2)
	for z in [-83,78]:
		for i in [-2,-1,1,2]:
			if z==78 and i==2:
				continue
			building(Vector3(i*23,0,z),18,14,2+abs(i)%2,abs(i),0 if z<0 else PI,"MAHALLE BAKKALI" if i==-1 else "")
	for i in range(9):
		for side in [-1,1]:
			tree(Vector3(side*34,0,-45+i*15),i+side)
	for z in [-27,7,30]:
		bench(Vector3(-9.3,0.27,z),PI/2)
		cylinder(self,Vector3(9.5,0.65,z),0.28,0.8,mats.metal)
	# Small pavement objects, parked bicycles and cafe tables keep the street inhabited.
	for z in [-38,-35,-32]:
		cylinder(self,Vector3(-9.1,1.02,z),0.56,0.08,mats.wood)
		cylinder(self,Vector3(-9.1,0.64,z),0.055,0.72,mats.metal)
		for dz in [-0.8,0.8]:
			box(self,Vector3(-9.1,0.68,z+dz),Vector3(0.55,0.12,0.55),mats.wood)
			for dx in [-0.21,0.21]:
				cylinder(self,Vector3(-9.1+dx,0.45,z+dz),0.025,0.4,mats.metal)

func tree(pos: Vector3, variant: int) -> void:
	# Vary turn and size from the position so every run looks the same.
	var turn: float=fposmod(pos.x*1.7+pos.z*2.3,TAU)
	var size: float=0.88+0.26*fposmod(pos.x*0.37+pos.z*0.61,1.0)
	tree_spots[absi(variant)%2].append(Transform3D(Basis(Vector3.UP,turn).scaled(Vector3.ONE*size),pos))

func bench(pos: Vector3, angle: float) -> void:
	var root := Node3D.new()
	add_child(root)
	root.position = pos
	root.rotation.y = angle
	for i in range(4):
		box(root,Vector3(0,0.46,i*0.13),Vector3(1.8,0.045,0.1),mats.wood)
		box(root,Vector3(0,0.75+i*0.10,0.5),Vector3(1.8,0.07,0.06),mats.wood)
	for x in [-0.65,0.65]:
		box(root,Vector3(x,0.23,0.25),Vector3(0.08,0.46,0.6),mats.metal)

func road(a: Vector2,b: Vector2,width: float=12.0) -> void:
	var midpoint := (a+b)*0.5
	var vertical := absf(a.x-b.x)<0.1
	var length := a.distance_to(b)
	box(self,Vector3(midpoint.x,0.035,midpoint.y),Vector3(width,0.05,length) if vertical else Vector3(length,0.05,width),mats.asphalt)
	for distance in range(8,int(length)-6,9):
		var p := a.lerp(b,float(distance)/length)
		var junction := false
		for x in road_x:
			for z in road_z:
				if p.distance_to(Vector2(x,z))<9: junction=true
		if not junction: box(self,Vector3(p.x,0.07,p.y),Vector3(0.13,0.012,3.6) if vertical else Vector3(3.6,0.012,0.13),mats.white)

func build_expansion() -> void:
	for x in road_x: road(Vector2(x,-490),Vector2(x,180))
	for z in road_z: road(Vector2(-290,z),Vector2(290,z))
	road(Vector2(-68,54),Vector2(-68,180))
	road(Vector2(68,54),Vector2(68,180))
	road(Vector2(0,180),Vector2(0,190),8)
	road(Vector2(0,250),Vector2(0,290),8)
	road(Vector2(0,390),Vector2(0,490),8)
	road(Vector2(-285,420),Vector2(285,420))
	# Promenades and forecourts stay flush at road entrances.
	for spec in [[Vector3(70,0.06,-362),Vector3(105,0.12,28)],[Vector3(70,0.06,-115),Vector3(105,0.12,22)],[Vector3(-210,0.06,-235),Vector3(105,0.12,22)],[Vector3(-210,0.06,-362),Vector3(110,0.12,26)],[Vector3(-70,0.06,-373),Vector3(48,0.12,48)],[Vector3(-130,0.06,435),Vector3(115,0.12,25)],[Vector3(210,0.06,41),Vector3(95,0.12,18)],[Vector3(-210,0.06,37),Vector3(70,0.12,26)]]:
		box(self,spec[0],spec[1],mats.paving)
	for x in [-280,280]:
		for z in range(-454,171,38):
			streetlight(Vector3(x+9,0,z),1)
			tree(Vector3(x+15,0,z+10),abs(z))
	for x in [-132,-8,8,132]:
		for z in [-457,-437,-317,-237,-200,-120]:
			tree(Vector3(x,0,z),abs(z))
	for x in [-260,-190,-120,-50,30,100,170,240]:
		for z in [263,400]: tree(Vector3(x,0,z),abs(x))
	# A few perimeter houses frame the landmarks without obscuring their approaches.
	for x in [-300,300]:
		for z in [-420,-380,-300,-260,-170,-130]:
			building(Vector3(x,0,z),18,15,2,abs(z),PI/2 if x<0 else -PI/2)
	# Residential streets connect the old neighbourhood to the heritage blocks.
	for side in [-1,1]:
		for z in [-80,-48,-16,16,90,127,158]:
			building(Vector3(side*112,0,z),18,17,2+(abs(z)%3),abs(z),side*PI/2,"EDİRNE EVLERİ" if z==90 else "")
		for x in [36,68,100,170,220,268]:
			building(Vector3(side*x,0,145),19,17,2,abs(x),PI)
	for x in [-250,-180,-110,-40,40,110,180,250]:
		tree(Vector3(x,0,173),abs(x))
		bench(Vector3(x+4,0,174),PI)
	# Each heritage approach has a legible street sign.
	for p in [Vector3(9,0,-340),Vector3(-131,0,-215),Vector3(149,0,49),Vector3(9,0,170)]:
		cylinder(self,p+Vector3(0,1.9,0),0.07,3.8,mats.metal)
		box(self,p+Vector3(0,3.4,0),Vector3(4.8,0.8,0.12),solid(Color("405444")))
		text3d(self,"EDİRNE  ·  M: HARİTA",p+Vector3(0,3.4,0.08),45,Color("f1e2bc"))
	# Food/craft shop displays beside the original walking street.
	for spec in [[Vector3(-10,0.3,-5),"TAVA CİĞERİ"],[Vector3(-10,0.3,28),"BADEM EZMESİ"],[Vector3(10,0.3,28),"MİS MEYVE SABUNU"]]:
		box(self,spec[0]+Vector3(0,0.45,0),Vector3(1.5,0.9,1.7),mats.wood,true)
		for i in range(5):
			var fruit := SphereMesh.new()
			fruit.radius=0.12
			fruit.height=0.23
			var mesh := MeshInstance3D.new()
			mesh.mesh=fruit
			mesh.material_override=solid([Color("973c32"),Color("d9b557"),Color("689344")][i%3])
			add_child(mesh)
			mesh.position=spec[0]+Vector3((i%2)*0.35-0.15,1.02,(i/2)*0.3-0.3)
		text3d(self,spec[1],spec[0]+Vector3(0,2.3,0),45,Color("f1e2bc"))

func build_street_atmosphere() -> void:
	# Keep the driving lanes and the 1.5 m pedestrian strip next to the kerb clear.
	for side in [-1,1]:
		for z in [-18,16,72]:
			var p := Vector3(side*10.5,0.27,z)
			box(self,p+Vector3(0,0.3,0),Vector3(0.7,0.6,1.7),solid(Color("885d46")),true)
			box(self,p+Vector3(0,0.58,0),Vector3(0.6,0.06,1.6),solid(Color("3e3529")))
			for i in range(7):
				cylinder(self,p+Vector3(sin(i*2.1)*0.18,0.88,(i-3)*0.21),0.12,0.58,mats.leaf,0.04)
		for z in [-45,38]:
			box(self,Vector3(side*10.7,1.03,z),Vector3(0.08,1.3,0.85),mats.wood)
			var board := text3d(self,"KAHVE\nÇAY · SİMİT",Vector3(side*10.64,1.13,z),22,Color("eee1c5"))
			board.rotation.y=-side*PI/2
	# A small shaded sitting area next to the Selimiye approach.
	for x in [40,99]:
		bench(Vector3(x,0.12,-360),0)
		cylinder(self,Vector3(x+2,0.57,-360),0.32,0.9,mats.metal)
		var parasol := Node3D.new()
		add_child(parasol)
		parasol.position=Vector3(x,0.12,-365)
		cylinder(parasol,Vector3(0,1.55,0),0.045,3.1,mats.wood)
		cylinder(parasol,Vector3(0,2.85,0),2.1,0.6,solid(Color("c6ad7e")),0.15)
		cylinder(parasol,Vector3(0,0.85,0),0.85,0.1,mats.wood)
	# Drain grates and utility covers sit flush with the road.
	for z in [-31,12,80]:
		for side in [-1,1]:
			box(self,Vector3(side*6,0.08,z),Vector3(0.42,0.012,0.8),mats.metal)
			for i in range(6): box(self,Vector3(side*6,0.088,z-0.32+i*0.13),Vector3(0.35,0.008,0.025),solid(Color("101a1e")))
		cylinder(self,Vector3(2,0.075,z+4),0.38,0.015,mats.metal)

func build_river() -> void:
	var water := solid(Color("527b78"),0.17,0.5)
	for spec in [[220.0,60.0],[340.0,100.0]]:
		box(self,Vector3(0,-3.15,spec[0]),Vector3(638,0.1,spec[1]),water)
		for side in [-1,1]:
			var z: float=spec[0]+side*(spec[1]/2)
			for x in [-164,164]:
				box(self,Vector3(x,-1.8,z),Vector3(310,3.6,1.4),mats.brick,true)
				box(self,Vector3(x,0.1,z+side*3),Vector3(310,0.2,5.5),mats.paving)
				box(self,Vector3(x,0.8,z+side*0.5),Vector3(310,1.6,0.18),mats.metal,true).visible=false
				box(self,Vector3(x,1.35,z+side*0.5),Vector3(310,0.06,0.06),mats.metal)
			for x in range(-310,311,6):
				if abs(x)>9: cylinder(self,Vector3(x,0.7,z+side*0.5),0.04,1.3,mats.metal)

func build_stops() -> void:
	var data: Array=JSON.parse_string(FileAccess.get_file_as_string("res://stops.json"))
	for i in range(data.size()):
		var stop: Dictionary=data[i].duplicate(true)
		stop.position=Vector3(stop.position[0],0.3,stop.position[1])
		stop.topic=i
		stops.append(stop)
	stops.append({"id":"checkpoint","name":"Polis kontrolü","position":Vector3(20,0.3,420),"topic":-1,"category":"checkpoint"})
	for i in range(stops.size()):
		var stop: Dictionary=stops[i]
		var p: Vector3=stop.position
		cylinder(self,p+Vector3(0,0.6,0),0.06,1.2,mats.metal)
		box(self,p+Vector3(0,1.5,0),Vector3(2.5,1,0.12),solid(Color("24443d")))
		text3d(self,stop.name,p+Vector3(0,1.62,0.08),32,Color("efdfb7"))
		text3d(self,"%02d  ·  E: KEŞFET"%(i+1),p+Vector3(0,1.30,0.08),22,Color("caab6e"))
		# Back-side text lets visitors approach from either direction.
		var back := text3d(self,stop.name,p+Vector3(0,1.6,-0.08),32,Color("efdfb7"))
		back.rotation.y=PI
	box(self,Vector3(26,1.5,429),Vector3(5,3,5),solid(Color("d0d5ce")),true)
	text3d(self,"POLİS",Vector3(26,2.6,426.4),75,Color("254766")).rotation.y=PI
