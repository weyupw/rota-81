extends Node3D

const LandmarkScript = preload("res://landmarks.gd")
var landmarks: RefCounted
var layout: Dictionary
var heights := PackedFloat32Array()
var grid_n := 0
var grid_step := 5.0
var grid_half := 900.0
var mats: Dictionary = {}
var stops: Array[Dictionary] = []
var static_count: int = 0
var merged_count := 0
var material_cache: Dictionary = {}
var model_cache: Dictionary = {}
var tree_spots: Array = [[],[],[]]
var sky3d: Node
var hour := 15.0
var signal_lamps: Array[StandardMaterial3D] = []
var signal_time := 0.0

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

func plaster_surface(paint: Color) -> Material:
	var key := "plaster:"+paint.to_html()
	if material_cache.has(key): return material_cache[key]
	var m := ShaderMaterial.new()
	m.shader=load("res://plaster.gdshader")
	m.set_shader_parameter("paint",paint)
	m.set_shader_parameter("plaster_albedo",load("res://assets/white_plaster_rough_02_color.jpg"))
	m.set_shader_parameter("plaster_normal",load("res://assets/white_plaster_rough_02_normal.jpg"))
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
	mats.roof = surface("clay_roof_tiles_02",Color(0.92,0.82,0.76),0.42)
	mats.metal = solid(Color("253235"),0.32,0.65)
	mats.white = solid(Color("dfdbca"))
	mats.glass = solid(Color("1e3542"),0.17,0.65)
	mats.wood = solid(Color("594333"))
	mats.leaf = solid(Color("4c5d2f"))
	load_layout()
	build_roads()
	build_district()
	build_stalls()
	build_city()
	merge_static_geometry()
	landmarks = LandmarkScript.new(self)
	landmarks.build()
	build_forecourts()
	build_stops()
	build_street_atmosphere()
	merge_static_geometry()
	# These bring their own meshes, so they are added after the merge.
	build_ground()
	plant_trees()
	build_environment()
	build_hills()

func gather_geometry(node: Node, found: Array[MeshInstance3D]) -> void:
	if node.has_meta("moving"): return # trains and other vehicles keep their own meshes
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
		var cell := Vector2i(floori(instance.global_position.x/90),floori(instance.global_position.z/90))
		var key := str(material.get_instance_id())+":"+str(cell)
		if not groups.has(key):
			var tool := SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			tool.set_material(material)
			groups[key]=tool
		var tool: SurfaceTool=groups[key]
		tool.append_from(instance.mesh,0,global_transform.affine_inverse()*instance.global_transform)
		# Free the emptied node so large cities stay within the renderer's object limit.
		var holder := instance.get_parent()
		if instance.get_child_count()>0:
			var keep := Node3D.new()
			holder.add_child(keep)
			keep.transform=instance.transform
			for child in instance.get_children(): child.reparent(keep)
		holder.remove_child(instance)
		instance.free()
	for key in groups:
		var combined := MeshInstance3D.new()
		combined.mesh=groups[key].commit()
		combined.visibility_range_end=1400
		add_child(combined)
	merged_count+=found.size()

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
	if sky3d.sky!=null:
		sky3d.sky.fog_density=0.0003 # The real-size city needs a longer view.
		sky3d.sky.fog_end=3000
	sky3d.ambient_energy=0.75
	sky3d.camera_exposure=1.15
	sky3d.sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sky3d.sun.directional_shadow_max_distance=170
	# Softer sun edges and a longer shadow reach, as in late-afternoon photographs.
	sky3d.sun.light_angular_distance=0.6
	sky3d.sun.directional_shadow_max_distance=240
	var env: Environment=sky3d.environment
	apply_realistic_light(env)
	get_viewport().screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA

func apply_realistic_light(env: Environment) -> void:
	# Light bouncing off walls and streets (SDFGI), contact shadows in corners (SSAO),
	# coloured bounce from nearby surfaces (SSIL), thin haze with sun shafts and a
	# filmic colour response. Only the Forward+ renderer runs this.
	env.tonemap_mode=Environment.TONE_MAPPER_AGX
	env.tonemap_exposure=1.05
	env.sdfgi_enabled=true
	env.sdfgi_cascades=4
	env.sdfgi_min_cell_size=0.4
	env.sdfgi_use_occlusion=true
	env.sdfgi_energy=0.9
	env.ssao_enabled=true
	env.ssao_radius=1.2
	env.ssao_intensity=2.0
	env.ssao_detail=0.6
	env.ssil_enabled=true
	env.ssil_radius=4.0
	env.ssil_intensity=0.8
	env.ssr_enabled=true
	env.glow_enabled=true
	env.glow_intensity=0.45
	env.glow_bloom=0.04
	env.volumetric_fog_enabled=true
	env.volumetric_fog_density=0.0026
	env.volumetric_fog_albedo=Color("dfe6ea")
	env.volumetric_fog_anisotropy=0.55
	env.volumetric_fog_length=180.0
	env.volumetric_fog_sky_affect=0.15
	env.adjustment_enabled=true
	env.adjustment_contrast=1.06
	env.adjustment_saturation=1.08
	set_rich_light(rich_light)

var rich_light := true

func set_rich_light(on: bool) -> void:
	# The three costly effects can be switched off from the menu on slower computers.
	rich_light=on
	if sky3d==null: return
	var env: Environment=sky3d.environment
	env.sdfgi_enabled=on
	env.ssil_enabled=on
	env.volumetric_fog_enabled=on

func load_layout() -> void:
	# The real Edirne plan, prepared by tools/make_edirne_layout.py from OpenStreetMap.
	layout=JSON.parse_string(FileAccess.get_file_as_string("res://edirne_layout.json"))
	grid_n=int(layout.grid.n)
	grid_step=layout.grid.step
	grid_half=layout.grid.half
	var raw := FileAccess.get_file_as_bytes("res://edirne_height.bin")
	heights.resize(grid_n*grid_n)
	for i in range(grid_n*grid_n): heights[i]=raw.decode_u16(i*2)/1000.0-10.0

func height_at(x: float,z: float) -> float:
	var gx := clampf((x+grid_half)/grid_step,0.0,grid_n-1.001)
	var gz := clampf((z+grid_half)/grid_step,0.0,grid_n-1.001)
	var i := int(gx)
	var j := int(gz)
	var k := j*grid_n+i
	return lerpf(lerpf(heights[k],heights[k+1],gx-i),lerpf(heights[k+grid_n],heights[k+grid_n+1],gx-i),gz-j)

func build_city() -> void:
	# Houses and trees follow the real streets. Each house sits on the highest ground
	# under it, so no wall sinks into a slope; a stone foundation fills the gap below.
	for h in layout.houses:
		var p := Vector2(h[0],h[1])
		var low := INF
		var high := -INF
		for c in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1),Vector2(0,-1),Vector2(0,1),Vector2(-1,0),Vector2(1,0),Vector2.ZERO]:
			var q: Vector2=p+Vector2(c.x*h[3]/2,c.y*h[4]/2).rotated(-h[2])
			var y := height_at(q.x,q.y)
			low=minf(low,y)
			high=maxf(high,y)
		building(Vector3(p.x,high,p.y),h[3],h[4],int(h[5]),int(absf(p.x+p.y))%7,h[2],"",high-low)
		if get_child_count()>400: merge_static_geometry()
	for t in layout.trees: tree(Vector3(t[0],height_at(t[0],t[1]),t[1]),int(absf(t[0]*3+t[1])))
	for park in layout.get("parks",[]): build_park(Vector2(park[0],park[1]),park[2])
	build_traffic_lights()
	# Street lamps every 40 m along the wider streets, alternating sides.
	for road in layout.roads:
		if road.width<8: continue
		var carry := 20.0
		var side := 1
		for k in range(road.points.size()-1):
			var a := Vector2(road.points[k][0],road.points[k][1])
			var b := Vector2(road.points[k+1][0],road.points[k+1][1])
			var run: float=a.distance_to(b)
			var t: float=carry
			while t<run:
				var p: Vector2=a.lerp(b,t/run)+(b-a).normalized().orthogonal()*side*(road.width/2+1.0)
				var h: float=height_at(p.x,p.y)
				if h> -0.3 and absf(p.x)<grid_half-20 and absf(p.y)<grid_half-20:
					var lamp := Node3D.new()
					add_child(lamp)
					lamp.position=Vector3(p.x,h,p.y)
					lamp.rotation.y=atan2(b.x-a.x,b.y-a.y)+PI/2
					streetlight_at(lamp,side)
				side=-side
				t+=40.0
			carry=t-run
		if get_child_count()>400: merge_static_geometry()

func build_forecourts() -> void:
	for id in layout.landmarks:
		var spot: Dictionary=layout.landmarks[id]
		var n: Node3D=landmarks.roots[id]
		var start: float=spot.box[3]
		var end: float=spot.stop[1]+6
		if end-start<2: continue
		var court := Node3D.new()
		add_child(court)
		court.position=n.position
		court.rotation.y=n.rotation.y
		box(court,Vector3(0,0.05,(start+end)/2),Vector3(clampf(spot.box[1]-spot.box[0],14,40),0.1,end-start),mats.paving)

func build_ground() -> void:
	var lawn := ShaderMaterial.new()
	lawn.shader=load("res://grass.gdshader")
	lawn.set_shader_parameter("grass_albedo",load("res://assets/grass_ground_color.jpg"))
	lawn.set_shader_parameter("grass_normal",load("res://assets/grass_ground_normal.jpg"))
	var n := grid_n
	var chunk := 40
	# Under streets the drawn lawn sits a little lower than the driven ground, so grass
	# never pokes through the paving on bumps between samples.
	var sink := PackedFloat32Array()
	sink.resize(n*n)
	for road in layout.roads:
		var reach: float=road.width/2.0+3.0
		for s in range(road.points.size()-1):
			var a := Vector2(road.points[s][0],road.points[s][1])
			var b := Vector2(road.points[s+1][0],road.points[s+1][1])
			var lo := (Vector2(minf(a.x,b.x),minf(a.y,b.y))-Vector2(reach,reach)+Vector2(grid_half,grid_half))/grid_step
			var hi := (Vector2(maxf(a.x,b.x),maxf(a.y,b.y))+Vector2(reach,reach)+Vector2(grid_half,grid_half))/grid_step
			for gj in range(maxi(0,floori(lo.y)),mini(n,ceili(hi.y)+1)):
				for gi in range(maxi(0,floori(lo.x)),mini(n,ceili(hi.x)+1)):
					var q := Vector2(-grid_half+gi*grid_step,-grid_half+gj*grid_step)
					if Geometry2D.get_closest_point_to_segment(q,a,b).distance_to(q)<reach:
						sink[gj*n+gi]=0.22
	for cj in range(0,n-1,chunk):
		for ci in range(0,n-1,chunk):
			var w := mini(chunk,n-1-ci)+1
			var d := mini(chunk,n-1-cj)+1
			var verts := PackedVector3Array()
			var solid_verts := PackedVector3Array()
			var normals := PackedVector3Array()
			var index := PackedInt32Array()
			for j in range(d):
				for i in range(w):
					var gi := ci+i
					var gj := cj+j
					solid_verts.append(Vector3(-grid_half+gi*grid_step,heights[gj*n+gi],-grid_half+gj*grid_step))
					verts.append(solid_verts[-1]-Vector3(0,sink[gj*n+gi],0))
					var left: float=heights[gj*n+maxi(gi-1,0)]
					var right: float=heights[gj*n+mini(gi+1,n-1)]
					var up: float=heights[maxi(gj-1,0)*n+gi]
					var down: float=heights[mini(gj+1,n-1)*n+gi]
					normals.append(Vector3(left-right,2*grid_step,up-down).normalized())
			for j in range(d-1):
				for i in range(w-1):
					var k := j*w+i
					index.append_array([k,k+1,k+w,k+1,k+w+1,k+w])
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX]=verts
			arrays[Mesh.ARRAY_NORMAL]=normals
			arrays[Mesh.ARRAY_INDEX]=index
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			var view := MeshInstance3D.new()
			view.mesh=mesh
			view.material_override=lawn
			view.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # Gentle slopes need no self-shadow.
			add_child(view)
			var body := StaticBody3D.new()
			add_child(body)
			var shape := CollisionShape3D.new()
			var faces := ConcavePolygonShape3D.new()
			var tri := PackedVector3Array()
			for k in index: tri.append(solid_verts[k])
			faces.set_faces(tri)
			faces.backface_collision=true
			shape.shape=faces
			body.add_child(shape)
	# Streets are draped over the ground; bridge decks carry them over the water.
	var tools := {}
	var cobble: StandardMaterial3D=surface("cobblestone_floor_01",Color(0.86,0.85,0.83),0.38)
	for road in layout.roads:
		# Main avenues are asphalt; the old town's streets are grey stone setts.
		var material: Material=mats.asphalt if road.kind in ["primary","secondary","trunk"] else cobble
		if not tools.has(material):
			tools[material]=SurfaceTool.new()
			tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
		ribbon(tools[material],road.points,road.width/2.0,0.07+road.width*0.004,true)
	var water := SurfaceTool.new()
	water.begin(Mesh.PRIMITIVE_TRIANGLES)
	for river in layout.rivers: ribbon(water,river.points,river.width/2.0+3,-3.4,false) # low enough to show the arches
	tools[solid(Color("527b78"),0.17,0.5)]=water
	for material in tools:
		var mi := MeshInstance3D.new()
		mi.mesh=tools[material].commit()
		mi.material_override=material
		mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

func ribbon(tool: SurfaceTool,points: Array,half_width: float,lift: float,drape: bool) -> void:
	var samples: Array[Vector2]=[]
	for s in range(points.size()-1):
		var a := Vector2(points[s][0],points[s][1])
		var b := Vector2(points[s+1][0],points[s+1][1])
		var count := maxi(1,ceili(a.distance_to(b)/(2.5 if drape else 8.0)))
		for i in range(count): samples.append(a.lerp(b,float(i)/count))
	samples.append(Vector2(points[-1][0],points[-1][1]))
	for i in range(samples.size()-1):
		var a: Vector2=samples[i]
		var b: Vector2=samples[i+1]
		if a.distance_to(b)<0.01: continue
		var side: Vector2=(b-a).normalized().orthogonal()*half_width
		var corners: Array[Vector3]=[]
		var wet := false
		for c in [a-side,a+side,b+side,b-side]:
			var h: float=lift
			if drape:
				h=height_at(c.x,c.y)
				wet=wet or h< -0.4
				h+=lift
			corners.append(Vector3(c.x,h,c.y))
		if wet: continue
		for k in [0,1,2,0,2,3]:
			tool.set_normal(Vector3.UP)
			tool.add_vertex(corners[k])
	# Round caps at every bend and junction close the grass gaps between street pieces.
	if not drape: return
	for point in points:
		var c := Vector2(point[0],point[1])
		var h: float=height_at(c.x,c.y)
		if h< -0.4: continue
		var centre := Vector3(c.x,h+lift-0.005,c.y)
		for i in range(10):
			var a: float=i*TAU/10
			var b: float=(i+1)*TAU/10
			var pa := c+Vector2(cos(a),sin(a))*half_width
			var pb := c+Vector2(cos(b),sin(b))*half_width
			for v in [centre,Vector3(pb.x,height_at(pb.x,pb.y)+lift-0.005,pb.y),Vector3(pa.x,height_at(pa.x,pa.y)+lift-0.005,pa.y)]:
				tool.set_normal(Vector3.UP)
				tool.add_vertex(v)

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
	var step := 8.0
	var heights := Image.create_empty(n,n,false,Image.FORMAT_RF)
	var tint := Image.create_empty(n,n,false,Image.FORMAT_RGBA8)
	for x in n:
		for y in n:
			var p := Vector2(x-n/2.0,y-n/2.0)*step
			var d: float=maxf(absf(p.x),absf(p.y))-grid_half+2
			var river := false
			var h := -14.0
			if d>0: h=-0.7+smoothstep(20,500,d)*(15+17*noise.get_noise_2d(p.x,p.y))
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
	# Trees are grouped by area so distant groups are skipped while rendering.
	for i in range(tree_spots.size()):
		var groups := {}
		for spot in tree_spots[i]:
			var key := Vector2i(floori(spot.origin.x/220),floori(spot.origin.z/220))
			if not groups.has(key): groups[key]=[]
			groups[key].append(spot)
		for key in groups:
			var many := MultiMesh.new()
			many.transform_format=MultiMesh.TRANSFORM_3D
			many.mesh=model_mesh(["tree_a","tree_b","cypress"][i])
			many.instance_count=groups[key].size()
			for k in range(groups[key].size()): many.set_instance_transform(k,groups[key][k])
			var node := MultiMeshInstance3D.new()
			node.multimesh=many
			node.visibility_range_end=450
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
	env.fog_density = 0.00022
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
	box(self,Vector3(0,0.004,0),Vector3(188,0.008,192),ground)
	box(self,Vector3(0,-30,0),Vector3(2*grid_half,1,2*grid_half),ground,true)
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
	# Invisible walls keep visitors on the map.
	var edge := grid_half-12
	for spec in [[Vector3(-edge,20,0),Vector3(1,80,2*edge)],[Vector3(edge,20,0),Vector3(1,80,2*edge)],[Vector3(0,20,-edge),Vector3(2*edge,80,1)],[Vector3(0,20,edge),Vector3(2*edge,80,1)]]:
		var wall := box(self,spec[0],spec[1],mats.white,true)
		wall.visible=false

var traffic_light_count: int = 0

func build_traffic_lights() -> void:
	# Signals only at real crossings: three or more avenue arms leaving in clearly
	# different directions, nearby candidates merged, and crossings kept apart.
	var ends := {}
	for road in layout.roads:
		if road.width<10: continue
		var pts: Array=road.points
		for i in [0,pts.size()-1]:
			var p := Vector2(pts[i][0],pts[i][1])
			var q := Vector2(pts[1][0],pts[1][1]) if i==0 else Vector2(pts[-2][0],pts[-2][1])
			var key := Vector2i(roundi(p.x/6),roundi(p.y/6))
			if not ends.has(key): ends[key]=[]
			ends[key].append([p,(q-p).normalized(),float(road.width)])
	for k in range(3):
		var m: StandardMaterial3D=solid([Color("c0221a"),Color("e0a21c"),Color("2aa64a")][k],0.3).duplicate()
		m.emission_enabled=true
		m.emission=m.albedo_color
		signal_lamps.append(m)
	var placed: Array=[]
	for key in ends:
		var arms: Array=[]
		for e in ends[key]:
			var fresh := true
			for a in arms:
				if a[1].dot(e[1])>0.77: fresh=false
			if fresh: arms.append(e)
		if arms.size()<3: continue
		var c: Vector2=arms[0][0]
		var near := false
		for o in placed:
			if o.distance_to(c)<110.0: near=true
		if near or height_at(c.x,c.y)< -0.3 or c.length()>780.0: continue
		placed.append(c)
		for a in arms:
			# One pole per arm, on the kerb to the driver's right, facing oncoming cars.
			var dir: Vector2=a[1]
			var right := Vector2(-dir.y,dir.x)
			var p: Vector2=c+dir*(a[2]*0.5+4.0)+right*(a[2]*0.5+0.9)
			var pole := Node3D.new()
			add_child(pole)
			pole.position=Vector3(p.x,height_at(p.x,p.y),p.y)
			pole.rotation.y=atan2(dir.x,dir.y)
			cylinder(pole,Vector3(0,1.8,0),0.07,3.6,mats.metal)
			box(pole,Vector3(0,3.9,0),Vector3(0.36,1.05,0.3),solid(Color("1d1f21"),0.6))
			for k in range(3):
				cylinder(pole,Vector3(0,4.25-k*0.33,0.16),0.11,0.05,signal_lamps[k]).rotation.x=PI/2
	traffic_light_count=placed.size()

func _process(delta: float) -> void:
	# All signals share one cycle: green 8 s, amber 2 s, red 8 s.
	if signal_lamps.is_empty(): return
	signal_time=fmod(signal_time+delta,18.0)
	var lit: int=2 if signal_time<8.0 else (1 if signal_time<10.0 else 0)
	for k in range(3):
		signal_lamps[k].emission_energy_multiplier=3.0 if k==lit else 0.0
		signal_lamps[k].albedo_color=signal_lamps[k].emission*(1.0 if k==lit else 0.25)

func build_park(c: Vector2,r: float) -> void:
	# Ring path of setts, benches facing a small fountain, plane trees and cypresses.
	var h: float=height_at(c.x,c.y)
	var root := Node3D.new()
	add_child(root)
	root.position=Vector3(c.x,h,c.y)
	var path := solid(Color("b7ad9c"),0.9)
	for i in range(24):
		var a: float=i*TAU/24
		var seg := box(root,Vector3(cos(a)*r*0.6,0.06,sin(a)*r*0.6),Vector3(2.2,0.1,r*0.6*TAU/24+0.3),path)
		seg.rotation.y=-a
	for a in [0.0,PI/2,PI,PI*1.5]:
		var spoke := box(root,Vector3(cos(a)*r*0.8,0.05,sin(a)*r*0.8),Vector3(r*0.4,0.08,1.8),path)
		spoke.rotation.y=-a
	model(root,"fountain",Vector3(0,0.05,0))
	for i in range(6):
		var a: float=i*TAU/6+0.26
		var bench_root := Node3D.new()
		root.add_child(bench_root)
		bench_root.position=Vector3(cos(a)*r*0.6*0.78,0,sin(a)*r*0.6*0.78)
		bench_root.rotation.y=-a-PI/2
		for k in range(4): box(bench_root,Vector3(0,0.46,k*0.13),Vector3(1.8,0.045,0.1),mats.wood)
		box(bench_root,Vector3(0,0.78,0.5),Vector3(1.8,0.25,0.06),mats.wood)
	for i in range(9):
		var a: float=i*TAU/9
		var q: Vector2=c+Vector2(cos(a),sin(a))*r*(0.9 if i%2==0 else 0.35)
		tree(Vector3(q.x,height_at(q.x,q.y),q.y),i*7+int(c.x))
	var lamp := Node3D.new()
	root.add_child(lamp)
	lamp.position=Vector3(r*0.6+1.6,0,0)
	streetlight_at(lamp,1)

func streetlight_at(root: Node3D, side: int) -> void:
	cylinder(root,Vector3(0,3.0,0),0.065,6,mats.metal,0.035)
	box(root,Vector3(-side*0.65,6,0),Vector3(1.4,0.07,0.07),mats.metal)
	box(root,Vector3(-side*1.28,5.96,0),Vector3(0.7,0.14,0.32),mats.metal)
	box(root,Vector3(-side*1.28,5.87,0),Vector3(0.55,0.04,0.24),lamp_glow())
	cylinder(root,Vector3(0,0.1,0),0.16,0.2,mats.metal)

func lamp_glow() -> StandardMaterial3D:
	if material_cache.has("lamp-glow"): return material_cache["lamp-glow"]
	var m := solid(Color("fff1c8"),0.4)
	m.emission_enabled=true
	m.emission=Color("ffd88a")
	m.emission_energy_multiplier=2.5
	material_cache["lamp-glow"]=m
	return m

func streetlight(pos: Vector3, side: int) -> void:
	cylinder(self,pos+Vector3(0,3.0,0),0.065,6,mats.metal,0.035)
	box(self,pos+Vector3(-side*0.65,6,0),Vector3(1.4,0.07,0.07),mats.metal)
	box(self,pos+Vector3(-side*1.28,5.96,0),Vector3(0.7,0.14,0.32),mats.metal)
	cylinder(self,pos+Vector3(0,0.1,0),0.16,0.2,mats.metal)

func building(pos: Vector3, width: float, depth: float, floors: int, variant: int, angle: float, shop_name: String = "", drop: float = 0.0) -> void:
	var root := Node3D.new()
	add_child(root)
	root.position = pos
	root.rotation.y = angle
	var height := floors*3.15
	# Edirne facades: ochre, cream, pale pink, sky blue and whitewash beside plain plaster.
	var colors := [Color("bfb6a1"),Color("d2b47a"),Color("e2d6bd"),Color("d6aea0"),Color("a9bfc8"),Color("e8e4da"),Color("c79a6b"),Color("a89c8e")]
	var plaster := plaster_surface(colors[(variant*3+floors)%colors.size()])
	var apartment: bool=floors>=4 and shop_name.is_empty()
	if floors<=3 and shop_name.is_empty():
		edirne_house(root,width,depth,floors,variant,plaster,drop)
		return
	box(root,Vector3(0,height/2,0),Vector3(width,height,depth),plaster,true)
	box(root,Vector3(0,-(drop+0.6)/2,0),Vector3(width,drop+0.6,depth),mats.brick) # Plinth for sloping streets.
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
	# Windows on the back and the two ends too, so no wall is blind.
	var back_columns := int(width/3.0)
	var side_columns := int(depth/3.2)
	for f in range(floors):
		var y := f*3.15+1.75
		for c in range(back_columns):
			var x := (c-(back_columns-1)/2.0)*3.0
			box(root,Vector3(x,y,-depth/2-0.05),Vector3(1.2,1.5,0.12),mats.glass)
			box(root,Vector3(x,y-0.8,-depth/2-0.12),Vector3(1.4,0.1,0.25),mats.white)
		for c in range(side_columns):
			var z := (c-(side_columns-1)/2.0)*3.2
			for sx in [-1,1]:
				box(root,Vector3(sx*(width/2+0.05),y,z),Vector3(0.12,1.5,1.1),mats.glass)
	if apartment:
		# Flat roof with a parapet and a water tank, like the city's newer blocks.
		box(root,Vector3(0,height+0.1,0),Vector3(width+0.3,0.2,depth+0.3),mats.white)
		for side in [-1,1]:
			box(root,Vector3(0,height+0.55,side*(depth/2+0.05)),Vector3(width+0.3,0.7,0.2),plaster)
			box(root,Vector3(side*(width/2+0.05),height+0.55,0),Vector3(0.2,0.7,depth+0.3),plaster)
		cylinder(root,Vector3(width*0.2,height+1.1,-depth*0.15),0.7,1.6,mats.metal)
		return
	if floors>=2 and variant%3==1:
		# Cumba: the upper floor projects over the street on timber brackets.
		box(root,Vector3(0,3.15+(height-3.15)/2,depth/2+0.55),Vector3(width*0.55,height-3.25,1.1),plaster)
		for x in [-width*0.2,0.0,width*0.2]:
			box(root,Vector3(x,3.1,depth/2+0.55),Vector3(0.18,0.25,1.1),mats.wood)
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

const HOUSE_MODELS := {
	1: [["house_tek",12.0,12.0]],
	2: [["house_cumba",12.0,12.0],["house_cikma",12.0,12.0],["house_konak",16.0,12.0]],
	3: [["house_cumba3",16.0,12.0],["house_konak3",12.0,12.0]],
}

func edirne_house(root: Node3D, width: float, depth: float, floors: int, variant: int, plaster: Material, drop: float = 0.0) -> void:
	# A Blender-made Edirne house (tools/make_models.py): cumba, çıkma or stone-based konak.
	# The model closest in width is stretched to the lot; walls take the house's own colour.
	var options: Array=HOUSE_MODELS[floors]
	var pick: Array=options[variant%options.size()]
	for o in options:
		if absf(o[1]-width)<absf(pick[1]-width)-3.0: pick=o
	var mi := model(root,pick[0],Vector3.ZERO,Vector3(width/pick[1],1.0,depth/pick[2]))
	var mesh: Mesh=mi.mesh
	for i in mesh.get_surface_count():
		var mat_name: String=mesh.surface_get_material(i).resource_name
		var swap: Material=null
		match mat_name:
			"Plaster": swap=plaster
			"Roof": swap=mats.roof
			"Stone": swap=stone_trim()
			"Wood": swap=mats.wood
			"Brick": swap=mats.brick
		if swap!=null: mi.set_surface_override_material(i,swap)
	if drop>0.6:
		# Cut-stone foundation down to the low side of a sloping lot.
		box(root,Vector3(0,-(drop+0.4)/2,0),Vector3(width+0.14,drop+0.4,depth+0.14),stone_trim())
	# One box for collision, the house's walls.
	var height: float=0.55+floors*3.1
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var primitive := BoxShape3D.new()
	primitive.size=Vector3(width,height,depth)
	shape.shape=primitive
	body.add_child(shape)
	root.add_child(body)
	body.position=Vector3(0,height/2,0)

func stone_trim() -> Material:
	if material_cache.has("house-stone"): return material_cache["house-stone"]
	var m := surface("sandstone_blocks_08",Color(0.82,0.76,0.66),0.5)
	material_cache["house-stone"]=m
	return m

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

func build_stalls() -> void:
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
	# The liver house sets tables on the pavement: checked cloths, chairs, plates and onions.
	var cloth := solid(Color("b8312c"),0.9)
	for z in [-15.0,-11.5,1.5,5.0]:
		var p := Vector3(-9.6,0.26,z)
		cylinder(self,p+Vector3(0,0.74,0),0.55,0.05,cloth)
		cylinder(self,p+Vector3(0,0.37,0),0.06,0.74,mats.metal)
		for k in range(2):
			cylinder(self,p+Vector3(0.15-k*0.3,0.78,0.12-k*0.24),0.16,0.02,mats.white)
			cylinder(self,p+Vector3(0.15-k*0.3,0.8,0.12-k*0.24),0.09,0.03,solid(Color("6b2a1c"),0.7))
		for a in [0.0,PI]:
			var chair := Node3D.new()
			add_child(chair)
			chair.position=p+Vector3(0,0,cos(a)*0.85)
			chair.rotation.y=a
			box(chair,Vector3(0,0.45,0),Vector3(0.45,0.05,0.45),mats.wood)
			box(chair,Vector3(0,0.75,-0.21),Vector3(0.45,0.55,0.05),mats.wood)
			for x in [-0.19,0.19]: box(chair,Vector3(x,0.22,0),Vector3(0.04,0.45,0.4),mats.metal)
	# A grill with a glowing bed of coals beside the counter.
	box(self,Vector3(-11.2,0.8,-8.2),Vector3(0.9,1.0,1.8),mats.metal,true)
	box(self,Vector3(-11.2,1.32,-8.2),Vector3(0.75,0.04,1.6),lamp_glow())

func tree(pos: Vector3, variant: int) -> void:
	# Vary turn and size from the position so every run looks the same.
	var turn: float=fposmod(pos.x*1.7+pos.z*2.3,TAU)
	var size: float=0.88+0.26*fposmod(pos.x*0.37+pos.z*0.61,1.0)
	var kind: int=2 if absi(variant)%5==0 else absi(variant)%2
	if kind<2: size*=0.75+0.6*fposmod(pos.x*0.13-pos.z*0.29,1.0) # young and old trees
	tree_spots[kind].append(Transform3D(Basis(Vector3.UP,turn).scaled(Vector3.ONE*size),pos))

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

func welcome_sign(at: Vector3) -> void:
	# Town gateway over the starting street: two stone pillars and a board between them.
	var root := Node3D.new()
	add_child(root)
	root.position=at+Vector3(0,height_at(at.x,at.z),0)
	var stone_mat: Material=solid(Color("cbb995"),0.85)
	var board: Material=solid(Color("1f4f8a"),0.5)
	for side in [-1,1]:
		box(root,Vector3(side*11.9,3.4,0),Vector3(1.1,6.8,1.1),stone_mat,true)
		box(root,Vector3(side*11.9,0.25,0),Vector3(1.5,0.5,1.5),stone_mat)
		box(root,Vector3(side*11.9,6.95,0),Vector3(1.4,0.3,1.4),stone_mat)
		cylinder(root,Vector3(side*11.9,7.4,0),0.45,0.6,solid(Color("6d7f86"),0.5,0.3),0.0)
	box(root,Vector3(0,5.6,0),Vector3(22.8,2.2,0.35),board)
	box(root,Vector3(0,5.6,0),Vector3(23.2,2.5,0.25),solid(Color("e8e2d2")))
	for face in [1,-1]:
		var title := text3d(root,"EDİRNE'YE HOŞ GELDİNİZ",Vector3(0,6.0,face*0.19),150,Color("ffffff"))
		title.rotation.y=0.0 if face==1 else PI
		var line := text3d(root,"Selimiye'nin, Kırkpınar'ın ve ciğerin şehri",Vector3(0,5.05,face*0.19),62,Color("f2d27a"))
		line.rotation.y=0.0 if face==1 else PI

func build_street_atmosphere() -> void:
	welcome_sign(Vector3(0,0,30))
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
	# Drain grates and utility covers sit flush with the road.
	for z in [-31,12,80]:
		for side in [-1,1]:
			box(self,Vector3(side*6,0.08,z),Vector3(0.42,0.012,0.8),mats.metal)
			for i in range(6): box(self,Vector3(side*6,0.088,z-0.32+i*0.13),Vector3(0.35,0.008,0.025),solid(Color("101a1e")))
		cylinder(self,Vector3(2,0.075,z+4),0.38,0.015,mats.metal)

func build_stops() -> void:
	var data: Array=JSON.parse_string(FileAccess.get_file_as_string("res://stops.json"))
	for i in range(data.size()):
		var stop: Dictionary=data[i].duplicate(true)
		stop.position=Vector3(stop.position[0],0.3,stop.position[1])
		stop.angle=0.0
		if landmarks.roots.has(stop.id):
			stop.position=near_landmark(stop.id,stop_offset(stop.id))+Vector3(0,0.3,0)
			stop.angle=landmarks.roots[stop.id].rotation.y
		stop.topic=i
		stops.append(stop)
	# The police checkpoint stands on the Karaağaç side of the Meriç bridge.
	stops.append({"id":"checkpoint","name":"Polis kontrolü","position":near_landmark("meric",[20,80])+Vector3(0,0.3,0),"angle":landmarks.roots.meric.rotation.y,"topic":-1,"category":"checkpoint"})
	for i in range(stops.size()):
		var stop: Dictionary=stops[i]
		var sign := Node3D.new()
		add_child(sign)
		sign.position=stop.position
		sign.rotation.y=stop.angle
		cylinder(sign,Vector3(0,0.6,0),0.06,1.2,mats.metal)
		box(sign,Vector3(0,1.5,0),Vector3(2.5,1,0.12),solid(Color("24443d")))
		text3d(sign,stop.name,Vector3(0,1.62,0.08),32,Color("efdfb7"))
		text3d(sign,"%02d  ·  E: KEŞFET"%(i+1),Vector3(0,1.30,0.08),22,Color("caab6e"))
		# Back-side text lets visitors approach from either direction.
		var back := text3d(sign,stop.name,Vector3(0,1.6,-0.08),32,Color("efdfb7"))
		back.rotation.y=PI
	var police := Node3D.new()
	add_child(police)
	police.position=near_landmark("meric",[26,89])
	police.rotation.y=landmarks.roots.meric.rotation.y
	box(police,Vector3(0,1.5,0),Vector3(5,3,5),solid(Color("d0d5ce")),true)
	text3d(police,"POLİS",Vector3(0,2.6,-2.6),75,Color("254766")).rotation.y=PI

func stop_offset(id: String) -> Array:
	if layout.landmarks.has(id): return layout.landmarks[id].stop
	for spec in layout.bridges:
		if spec.id==id: return spec.stop
	return [0,0]

func near_landmark(id: String,offset: Array) -> Vector3:
	# A point in the landmark's own frame, measured in metres.
	var n: Node3D=landmarks.roots[id]
	return n.position+Basis(Vector3.UP,n.rotation.y)*Vector3(offset[0],0,offset[1])

