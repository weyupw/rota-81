extends Node3D

const WorldScript = preload("res://world.gd")
const ToggScript = preload("res://togg.gd")
const NavigationScript = preload("res://navigation.gd")
const MapScript = preload("res://district_map.gd")
const TurkeyMap = preload("res://turkey_map.gd")
const HeritageGuide = preload("res://heritage_guide.gd")
const CarsScript = preload("res://cars.gd")
const GarageScript = preload("res://garage.gd")
var guide: Node
var togg: Node3D
var car_id := "togg"
var car_color := ""
var car_top := 33.4
var car_accel := 6.5
var garage: Control
var ui_layer: CanvasLayer
var navigator: RefCounted
var destination: int = 0
var route_points := PackedVector3Array()
var route_timer: float = 0.0
var navigation_label: Label
var mini_map: Control
var activity_index: int = -1
var activity_step: int = 0
var activity_found: Array[String] = []
var activity_busy: bool = false
var activity_generation: int = 0
var legacy_learned: Array = []
const START := Vector3(-8.0,0.4,43.0)
const CAR_START := Vector3(-3.4,0.2,38.0)
const SAVE_FILE := "res://progress.json"
var world: WorldScript
var player: CharacterBody3D
var car: CharacterBody3D
var car_visual: Node3D
var avatar: Node3D
var avatar_limbs: Array[Node3D] = []
var camera: Camera3D
var camera_yaw: float = 0.0
var camera_pitch: float = -0.03
var third_person: bool = false
var driving: bool = false
var car_speed: float = 0.0
var steering: float = 0.0
var car_fall := 0.0
var car_touching := false
var riding_train := false
var train_speed := 0.0
var train_heading := 1.0
var train_leg := 0 # 0 out to the end of the line, 1 back to the platform, 2 arrived
var train_wait := 0.0
var odometer: float = 0.0
var walked: float = 0.0
var paused: bool = true
var free_look_time: float = 0.0
var panel: PanelContainer
var panel_content: VBoxContainer
var hud: Label
var prompt: Label
var stats: Label
var message: Label
var nearest: int = -1
var learned: Array[int] = []
var money: int = 0
var passed: bool = false
var quiz_index: int = 0
var quiz_score: int = 0
var learning: Dictionary = {}
var quiz: Array = []
var save_timer: float = 0.0
var save_failed: bool = false
var note_time: float = 0.0
var headlights: Array[SpotLight3D] = []
var engine_audio: AudioStreamPlayer
var engine_playback: AudioStreamGeneratorPlayback
var engine_phase: float = 0.0
var audio_enabled: bool = true
var self_test: bool = false
var capture_test: bool = false

func _ready() -> void:
	self_test = "--self-test" in OS.get_cmdline_user_args()
	capture_test = "--capture" in OS.get_cmdline_user_args()
	setup_inputs()
	learning = JSON.parse_string(FileAccess.get_file_as_string("res://learning.json"))
	world = WorldScript.new()
	world.name = "District"
	add_child(world)
	create_player()
	create_car()
	create_audio()
	navigator = NavigationScript.new(world)
	create_ui()
	load_progress()
	choose_next_destination()
	camera = Camera3D.new()
	add_child(camera)
	camera.current = true
	camera.fov = 78
	camera.near = 0.07
	camera.far = 3500
	guide=HeritageGuide.new()
	add_child(guide)
	guide.setup(self)
	update_camera(1.0)
	if self_test:
		call_deferred("run_tests")
	elif capture_test:
		paused = false
		panel.hide()
		call_deferred("capture_scene")
	else:
		show_menu()

func setup_inputs() -> void:
	var bindings := {"forward":[KEY_W,KEY_UP],"backward":[KEY_S,KEY_DOWN],"left":[KEY_A,KEY_LEFT],"right":[KEY_D,KEY_RIGHT],"run":[KEY_SHIFT],"jump":[KEY_SPACE],"interact":[KEY_E],"view":[KEY_V],"recover":[KEY_R],"lights":[KEY_L],"map":[KEY_M]}
	for action in bindings:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key in bindings[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action,event)

func create_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.floor_snap_length = 0.4
	player.floor_max_angle = deg_to_rad(48)
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 1.8
	collision.shape = capsule
	collision.position.y = 0.9
	player.add_child(collision)
	add_child(player)
	player.position = START
	avatar = Node3D.new()
	player.add_child(avatar)
	var jacket := world.solid(Color("4d5b56"))
	var pants := world.solid(Color("242c34"))
	world.box(avatar,Vector3(0,1.16,0),Vector3(0.42,0.6,0.23),jacket)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.14
	head_mesh.height = 0.32
	head.mesh = head_mesh
	head.material_override = world.solid(Color("b58b6c"))
	avatar.add_child(head)
	head.position = Vector3(0,1.68,0)
	world.box(avatar,Vector3(0,1.81,0.02),Vector3(0.27,0.06,0.3),pants)
	for side in [-1,1]:
		var leg := Node3D.new()
		avatar.add_child(leg)
		leg.position = Vector3(side*0.11,0.87,0)
		world.cylinder(leg,Vector3(0,-0.34,0),0.085,0.65,pants)
		world.box(leg,Vector3(0,-0.76,-0.045),Vector3(0.17,0.12,0.32),pants)
		avatar_limbs.append(leg)
		var arm := Node3D.new()
		avatar.add_child(arm)
		arm.position = Vector3(side*0.28,1.4,0)
		world.cylinder(arm,Vector3(0,-0.27,0),0.065,0.54,jacket)
		avatar_limbs.append(arm)

func collect_meshes(root: Node, result: Array[MeshInstance3D]) -> void:
	if root is MeshInstance3D:
		result.append(root)
	for child in root.get_children():
		collect_meshes(child,result)

func create_car() -> void:
	car = CharacterBody3D.new()
	car.name = "Vehicle"
	car.floor_snap_length = 1.2
	car.floor_max_angle = deg_to_rad(40)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	# The body box rides above the wheels; a ball under the middle carries the car,
	# so it rests on slopes and kerbs at its centre the way the wheels would.
	shape.size = Vector3(1.886,1.0,4.599)
	collision.shape = shape
	collision.position.y = 1.2
	car.add_child(collision)
	var wheels := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.7
	wheels.shape = ball
	wheels.position.y = 0.7
	car.add_child(wheels)
	add_child(car)
	car.position = CAR_START
	car_visual = Node3D.new()
	car.add_child(car_visual)
	build_car_model()
	for x in [-0.7,0.7]:
		var light := SpotLight3D.new()
		car.add_child(light)
		light.position = Vector3(x,0.75,-2.1)
		light.light_color = Color("e9f1ff")
		light.light_energy = 2.5
		light.spot_range = 35
		light.spot_angle = 30
		light.visible = false
		headlights.append(light)

func create_audio() -> void:
	engine_audio = AudioStreamPlayer.new()
	var stream := AudioStreamGenerator.new()
	stream.mix_rate = 22050
	stream.buffer_length = 0.15
	engine_audio.stream = stream
	engine_audio.volume_db = -25
	add_child(engine_audio)
	if not self_test:
		engine_audio.play()
		engine_playback = engine_audio.get_stream_playback()

func audio_tick() -> void:
	if engine_playback == null:
		return
	var available := engine_playback.get_frames_available()
	var freq := 150.0+absf(car_speed)*8.0
	for i in range(available):
		engine_phase = fmod(engine_phase+freq/22050.0,1.0)
		var wave := (sin(engine_phase*TAU)*0.10+sin(engine_phase*TAU*2.0)*0.035) if driving and not paused and audio_enabled else 0.0
		engine_playback.push_frame(Vector2.ONE*wave)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		if paused:
			resume()
		else:
			show_menu()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("map"):
		if paused: resume()
		else: show_map()
		return
	if paused:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode==KEY_N:
			guide.toggle()
			return
		if event.physical_keycode==KEY_H:
			var id: String=guide.location_id(player.global_position)
			if id!="": guide.open_gallery(id)
			else: notify("Fotoğrafları açmak için tarihî bir yapıya yaklaş.")
			return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera_yaw -= event.relative.x*0.0023
		camera_pitch = clampf(camera_pitch-event.relative.y*0.0023,-1.18,0.8)
		free_look_time = 2.0
	if event.is_action_pressed("view"):
		third_person = not third_person
	if event.is_action_pressed("interact"):
		interact()
	if event.is_action_pressed("recover"):
		if driving:
			car.position = CAR_START
			car.rotation = Vector3.ZERO
			car.velocity = Vector3.ZERO
			car_speed = 0
		else:
			player.position = START
			player.velocity = Vector3.ZERO
		notify("Başlangıç noktasına döndün.")
	if event.is_action_pressed("lights"):
		for light in headlights:
			light.visible = not light.visible

func _physics_process(delta: float) -> void:
	if camera == null:
		return
	if not paused:
		if driving:
			drive_tick(delta)
		elif riding_train:
			train_tick(delta)
		else:
			walk_tick(delta)
		save_timer += delta
		if save_timer>10.0 and not self_test:
			save_timer = 0.0
			save_progress()
		update_nearest()
		route_timer-=delta
		if route_timer<=0:
			route_timer=0.5
			refresh_route()
	update_camera(delta)
	update_hud()
	audio_tick()
	if note_time>0:
		note_time -= delta
		if note_time <= 0:
			message.text = ""

func walk_tick(delta: float) -> void:
	var input := Input.get_vector("left","right","forward","backward")
	var direction := Basis(Vector3.UP,camera_yaw)*Vector3(input.x,0,input.y)
	var speed := 6.5 if Input.is_action_pressed("run") else 3.6
	player.velocity.x = move_toward(player.velocity.x,direction.x*speed,delta*20)
	player.velocity.z = move_toward(player.velocity.z,direction.z*speed,delta*20)
	if not player.is_on_floor():
		player.velocity.y -= 22*delta
	elif Input.is_action_just_pressed("jump"):
		player.velocity.y = 6
	else:
		player.velocity.y = -0.1
	var old := player.position
	player.move_and_slide()
	walked += player.position.distance_to(old)
	if player.position.y < -5:
		player.position = START
	if input.length()>0.1:
		avatar.rotation.y = lerp_angle(avatar.rotation.y,atan2(-direction.x,-direction.z),delta*10)
	for i in range(avatar_limbs.size()):
		avatar_limbs[i].rotation.x = sin(walked*2.8+(i%2)*PI+(PI if i>1 else 0.0))*0.48*input.length()
	avatar.visible = third_person

func drive_tick(delta: float) -> void:
	var throttle := Input.get_action_strength("forward")-Input.get_action_strength("backward")
	var turn := Input.get_action_strength("left")-Input.get_action_strength("right")
	steering = move_toward(steering,turn*0.52,delta*1.8)
	if Input.is_action_pressed("jump"):
		car_speed = move_toward(car_speed,0,delta*18)
	elif throttle != 0:
		var acceleration := 10.0 if car_speed*throttle<0 else car_accel
		car_speed = clampf(car_speed+throttle*acceleration*delta,-8.0,car_top)
	else:
		car_speed = move_toward(car_speed,0,delta*(0.5+absf(car_speed)*0.04))
	# Bicycle steering: the yaw depends on wheelbase and actual signed speed.
	car.rotation.y += car_speed/2.8*tan(steering)*delta/(1+absf(car_speed)*0.06)
	var direction: Vector3 = Vector3(sin(car.rotation.y+PI),0,cos(car.rotation.y+PI))
	# Follow the slope on the ground; fall with real gravity after a crest.
	var ground := Vector3.UP
	if car.is_on_floor():
		ground=car.get_floor_normal()
		direction=(direction-ground*direction.dot(ground)).normalized()
		car_fall=-2.0
	else:
		car_fall=maxf(car_fall-32.0*delta,-50.0) # Firm gravity: a jump ends quickly, not floating.
	car.velocity = direction*car_speed+Vector3(0,car_fall,0)
	# The body leans with the road; the collision box stays upright.
	var lean: Vector3=car.global_basis.inverse()*ground
	car_visual.rotation.x=lerp_angle(car_visual.rotation.x,atan2(lean.z,lean.y),delta*8)
	car_visual.rotation.z=lerp_angle(car_visual.rotation.z,atan2(-lean.x,lean.y),delta*8)
	# Climb kerbs and low steps instead of stopping dead against them.
	if car.is_on_floor() and absf(car_speed)>0.3:
		var ahead: Vector3=Vector3(direction.x,0,direction.z).normalized()*signf(car_speed)*0.3
		var bump := KinematicCollision3D.new()
		var probe: Transform3D=car.global_transform.translated(Vector3(0,0.08,0)) # clear of the road surface
		if car.test_move(probe,ahead,bump) and absf(bump.get_normal().y)<0.8:
			var lift := Vector3(0,0.42,0)
			if not car.test_move(probe.translated(lift),ahead):
				car.position+=lift
				car_visual.position.y-=lift.y
	car_visual.position.y=move_toward(car_visual.position.y,0.0,delta*3.0)
	var old := car.position
	car.move_and_slide()
	odometer += old.distance_to(car.position)
	togg.animate(car_speed,steering,delta,Input.is_action_pressed("jump") or car_speed*throttle<0)
	# A wall costs speed by how squarely it is hit, once per impact; glancing hits slide along.
	var touching := false
	for i in range(car.get_slide_collision_count()):
		var normal: Vector3=car.get_slide_collision(i).get_normal()
		if absf(normal.y)<0.5:
			touching=true
			if not car_touching:
				var square: float=absf(Vector2(direction.x,direction.z).normalized().dot(Vector2(normal.x,normal.z).normalized()))
				car_speed=-car_speed*0.15 if square>0.9 else car_speed*(1.0-square*0.7)
	car_touching=touching
	player.position = car.position
	free_look_time -= delta
	if free_look_time<0 and absf(car_speed)>1.5:
		camera_yaw = lerp_angle(camera_yaw,car.rotation.y,delta*2.0)

func update_camera(delta: float) -> void:
	var target := car.position+Vector3(0,1.1,0) if driving else player.position+Vector3(0,1.68,0)
	var rotation_basis := Basis.from_euler(Vector3(camera_pitch,camera_yaw,0))
	if third_person or driving:
		var distance := 6.5 if driving else 3.2
		var offset := rotation_basis*Vector3(0.45,1.6 if driving else 0.35,distance)
		var desired := target+offset
		var excluded: Array[RID] = [player.get_rid(),car.get_rid()]
		var ray := PhysicsRayQueryParameters3D.create(target,desired,1,excluded)
		var hit := get_world_3d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty():
			desired = hit.position+hit.normal*0.2
		camera.position = camera.position.lerp(desired,1.0-exp(-delta*14.0))
		if camera.position.distance_to(target)>0.01:
			camera.look_at(target,Vector3.UP)
	else:
		camera.position = target
		camera.basis = rotation_basis
	avatar.visible = third_person and not driving

func exit_position() -> Vector3:
	var space := get_world_3d().direct_space_state
	for offset in [Vector3(-1.7,0.4,0),Vector3(1.7,0.4,0),Vector3(0,0.4,3.3)]:
		var p: Vector3 = car.to_global(offset)
		var query := PhysicsShapeQueryParameters3D.new()
		var capsule := CapsuleShape3D.new()
		capsule.radius=0.32
		capsule.height=1.8
		query.shape=capsule
		query.transform=Transform3D(Basis(),p+Vector3(0,0.9,0))
		query.exclude=[car.get_rid(),player.get_rid()]
		if space.intersect_shape(query,1).is_empty():
			return p
	return Vector3.INF

func train_tick(delta: float) -> void:
	# The train runs out to the end of the line, waits, and comes back to the platform.
	var t: Node3D=world.landmarks.train
	var goal: float=world.landmarks.TRACK_END if train_leg==0 else world.landmarks.TRAIN_REST
	var left: float=(goal-t.position.x)*train_heading
	var target: float=clampf(left*0.35+0.6,0.0,12.0) if left>0.4 else 0.0
	train_speed=move_toward(train_speed,target,delta*(1.6 if target>train_speed else 3.0))
	t.position.x+=train_heading*train_speed*delta
	if left<0.4:
		t.position.x=goal
		train_speed=0.0
		if train_leg==0:
			train_wait+=delta
			if train_wait>2.5:
				train_leg=1
				train_heading=-train_heading
				train_wait=0.0
		else: train_leg=2
	player.position=world.landmarks.train_door()+Vector3(0,1.2,0)
	player.velocity=Vector3.ZERO

func train_near() -> bool:
	var t: Node3D=world.landmarks.train
	if t==null or driving or riding_train: return false
	# Anywhere along the coaches on the platform side counts, not just one door.
	var local: Vector3=t.global_transform.affine_inverse()*player.position
	return local.x>-31.0 and local.x<1.5 and local.z>0.5 and local.z<6.0 and absf(local.y)<3.5

func interact() -> void:
	if riding_train:
		if train_speed>0.05 or train_leg<2:
			notify("Tren perona dönünce inebilirsin.")
			return
		riding_train=false
		avatar.show()
		player.set_collision_layer_value(1,true)
		player.set_collision_mask_value(1,true)
		var t: Node3D=world.landmarks.train
		player.position=t.global_transform*Vector3(-1.2,1.2,4.6)
		notify("Trenden indin. Karaağaç peronu.")
		return
	if train_near():
		riding_train=true
		avatar.hide()
		player.set_collision_layer_value(1,false)
		player.set_collision_mask_value(1,false)
		var t: Node3D=world.landmarks.train
		train_heading=1.0
		train_leg=0
		train_wait=0.0
		train_speed=0.0
		notify("Trene bindin. Tren hattın sonuna gidip perona dönecek; durunca E ile in.")
		return
	if driving:
		if absf(car_speed)>0.5:
			notify("İnmek için önce dur. Boşluk: fren.")
			return
		var p := exit_position()
		if not p.is_finite():
			notify("Kapıların yanında boş alan yok. Aracı biraz ilerlet.")
			return
		driving=false
		player.set_collision_layer_value(1,true)
		player.set_collision_mask_value(1,true)
		player.position=p
		player.velocity=Vector3.ZERO
		return
	if player.position.distance_to(car.position)<3.5:
		driving=true
		avatar.hide()
		player.set_collision_layer_value(1,false)
		player.set_collision_mask_value(1,false)
		camera_yaw=car.rotation.y
		camera_pitch=-0.08
		notify("W: ileri · S: geri · A/D: direksiyon · Boşluk: fren · E: in")
		return
	if nearest>=0:
		var stop: Dictionary=world.stops[nearest]
		if stop.topic==-1:
			show_checkpoint()
		else:
			show_topic(stop.topic)

func update_nearest() -> void:
	nearest=-1
	var distance := 3.0
	for i in range(world.stops.size()):
		var d: float=player.position.distance_to(world.stops[i].position)
		if d<distance:
			distance=d
			nearest=i

func build_car_model() -> void:
	# The driven model follows the garage choice; physics keeps one body for all cars.
	if togg!=null:
		car_visual.remove_child(togg)
		togg.queue_free()
	var spec: Dictionary=CarsScript.spec_by_id(car_id)
	if spec.id=="togg": togg=ToggScript.new()
	else:
		togg=CarsScript.new()
		togg.spec=spec
	car_visual.add_child(togg)
	togg.build(world)
	if car_color=="" or not spec.colors.has(car_color): car_color=spec.colors[0]
	togg.set_paint(car_color)
	car_top=spec.top
	car_accel=spec.accel

func car_name() -> String:
	return CarsScript.spec_by_id(car_id).name

func show_garage() -> void:
	clear_panel("")
	panel.hide()
	garage=GarageScript.new()
	ui_layer.add_child(garage)
	garage.setup(world,car_id,car_color)
	garage.chosen.connect(func(id: String,color: String):
		car_id=id
		car_color=color
		build_car_model()
		save_progress()
		close_garage()
		notify(car_name()+" seçildi. Arabanın yanına gidip E ile bin."))
	garage.closed.connect(close_garage)

func close_garage() -> void:
	if garage!=null:
		garage.queue_free()
		garage=null
	show_menu()

func create_ui() -> void:
	var layer := CanvasLayer.new()
	ui_layer=layer
	add_child(layer)
	var full := Control.new()
	full.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	full.mouse_filter=Control.MOUSE_FILTER_IGNORE
	layer.add_child(full)
	hud=Label.new()
	full.add_child(hud)
	hud.position=Vector2(28,22)
	hud.add_theme_font_size_override("font_size",23)
	hud.add_theme_color_override("font_shadow_color",Color.BLACK)
	hud.add_theme_constant_override("shadow_offset_x",2)
	hud.add_theme_constant_override("shadow_offset_y",2)
	stats=Label.new()
	full.add_child(stats)
	stats.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	stats.offset_left=-350
	stats.offset_right=-30
	stats.offset_top=25
	stats.offset_bottom=95
	stats.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	stats.add_theme_font_size_override("font_size",18)
	stats.add_theme_color_override("font_shadow_color",Color.BLACK)
	stats.add_theme_constant_override("shadow_offset_x",2)
	stats.add_theme_constant_override("shadow_offset_y",2)
	prompt=Label.new()
	full.add_child(prompt)
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.offset_left=-480
	prompt.offset_right=480
	prompt.offset_top=-100
	prompt.offset_bottom=-20
	prompt.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_font_size_override("font_size",21)
	prompt.add_theme_color_override("font_shadow_color",Color.BLACK)
	prompt.add_theme_constant_override("shadow_offset_x",2)
	prompt.add_theme_constant_override("shadow_offset_y",2)
	message=Label.new()
	full.add_child(message)
	message.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	message.offset_left=-460
	message.offset_right=460
	message.offset_top=104
	message.offset_bottom=164
	message.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	message.add_theme_font_size_override("font_size",20)
	message.add_theme_color_override("font_shadow_color",Color.BLACK)
	message.add_theme_constant_override("shadow_offset_x",2)
	message.add_theme_constant_override("shadow_offset_y",2)
	mini_map=MapScript.new()
	mini_map.game=self
	full.add_child(mini_map)
	mini_map.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	mini_map.offset_left=24
	mini_map.offset_right=264
	mini_map.offset_top=-292
	mini_map.offset_bottom=-42
	navigation_label=Label.new()
	full.add_child(navigation_label)
	navigation_label.position=Vector2(28,91)
	navigation_label.add_theme_font_size_override("font_size",18)
	navigation_label.add_theme_color_override("font_shadow_color",Color.BLACK)
	navigation_label.add_theme_constant_override("shadow_offset_x",2)
	navigation_label.add_theme_constant_override("shadow_offset_y",2)
	panel=PanelContainer.new()
	full.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left=-360
	panel.offset_right=360
	panel.offset_top=-275
	panel.offset_bottom=275
	var style := StyleBoxFlat.new()
	style.bg_color=Color(0.055,0.09,0.095,0.98)
	style.content_margin_left=32
	style.content_margin_right=32
	style.content_margin_top=24
	style.content_margin_bottom=24
	style.corner_radius_top_left=14
	style.corner_radius_top_right=14
	style.corner_radius_bottom_left=14
	style.corner_radius_bottom_right=14
	panel.add_theme_stylebox_override("panel",style)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size=Vector2(656,490)
	panel.add_child(scroll)
	panel_content=VBoxContainer.new()
	panel_content.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	panel_content.add_theme_constant_override("separation",12)
	scroll.add_child(panel_content)

func clear_panel(title: String) -> void:
	paused=true
	activity_generation+=1
	activity_busy=false
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	for child in panel_content.get_children():
		panel_content.remove_child(child)
		child.queue_free()
	panel.show()
	panel.get_child(0).set_deferred("scroll_vertical",0)
	add_label(title,30)

func add_label(text: String, font_size: int=18) -> Label:
	var label := Label.new()
	label.text=text
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",Color("e4e5d9"))
	panel_content.add_child(label)
	return label

func add_button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text=text
	button.custom_minimum_size.y=42
	button.add_theme_font_size_override("font_size",18)
	button.pressed.connect(callback)
	panel_content.add_child(button)
	return button

func show_menu() -> void:
	clear_panel("ROTA 81  /  EDİRNE YOLCULUĞU")
	add_label(car_name()+" ile tarihî merkezden Karaağaç’a uzan. 16 durağı keşfet, görevleri tamamla ve polis kontrolüne hazırlan. M ile haritayı açıp gideceğin yeri seç.")
	add_label("W A S D · hareket     Fare · etrafa bak\nShift · koş     Boşluk · zıpla / araçta fren\nE · araca veya trene bin, in ya da panoyu oku\nV · kamera değiştir     L · farlar     M · harita\nR · başlangıca dön     Esc · menü",17)
	add_button("Sokağa çık",resume).grab_focus()
	add_button("Garaj · araba seç ("+car_name()+")",show_garage)
	add_button("Harita ve 16 durak",show_map)
	add_button("Türkiye haritası · 81 il",show_turkey_map)
	add_button("Gezi defterim",show_journal)
	add_button("Gerçek yapı fotoğrafları ve sesli rehber",show_heritage_library)
	add_button("Tarih anlatımı: "+("açık" if guide.enabled else "kapalı"),func(): guide.enabled=not guide.enabled; show_menu())
	if world.sky3d!=null:
		add_button("Günün saati: "+day_label(),func():
			world.set_hour(DAY_HOURS[(DAY_HOURS.find(world.hour)+1)%DAY_HOURS.size()])
			show_menu())
	if world.sky3d!=null:
		add_button("Gerçekçi ışık ve pus: "+("açık" if world.rich_light else "kapalı (daha hızlı)"),func():
			world.set_rich_light(not world.rich_light)
			save_progress()
			show_menu())
	add_button("Ses: "+("açık" if audio_enabled else "kapalı"),func(): audio_enabled=not audio_enabled; show_menu())
	add_button("Kaynaklar ve kullanılan modeller",show_credits)
	add_button("Kaydet ve çık",func(): save_progress(); get_tree().quit())
	add_label("Tarihî yapıların mimari özellikleri referanslardan modellendi. Şehir yerleşimi oyun için düzenlendi; ölçülmüş birebir şehir kopyası değildir.",14)
	add_label("Tarihî yerlere yaya yaklaşınca sesli rehber başlar. N: duraklat / sürdür. H: gerçek yapı fotoğrafları. Ses, yapay Türkçe anlatıcıyla hazırlanmıştır.",15)

func show_heritage_library() -> void:
	clear_panel("Edirne · Fotoğraflar ve sesli rehber")
	for entry in guide.entries.values():
		var id: String=entry.id
		add_button(entry.title+" · Dinleyerek gez",func(): guide.play_location(id,true); resume())
		if guide.photos.any(func(item): return item.id==id):
			add_button(entry.title+" · Gerçek fotoğraflar",func(): guide.open_gallery(id))
	add_button("Menüye dön",show_menu)

func resume() -> void:
	paused=false
	activity_generation+=1
	panel.hide()
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED


func show_credits() -> void:
	clear_panel("Kaynaklar")
	add_label("Godot Engine (MIT).\nYol, duvar dokuları ve gökyüzü: Poly Haven (CC0).\nArazi ve hareketli gökyüzü: Terrain3D ve Sky3D (MIT); Samanyolu görüntüsü ESO/S. Brunier (CC BY 4.0).\nEdirne sokak ve nehir planı ile Türkiye haritası: © OpenStreetMap katkıcıları (ODbL); il sınırları Cihad Turhan.\nTogg T10X: resmî katalogdan boyut ve dış görünüm referansıyla bu oyun için oluşturulan özgün model; üretici CAD verisi değildir.\nTarihî yapılar: Kültür Portalı, Edirne Valiliği, ilgili kurumların mimari açıklamaları ve fotoğraflarına dayanan özgün modeller. Ölçülmüş rölöve veya fotogrametri değildir.\nGarajdaki Rota Sedan, Hatch, Kamyonet ve Klasik 72 bu oyun için tasarlanmış özgün gövdelerdir; gerçek bir modelin kopyası değildir.\nHer durağın kaynak adresi gezi defterinde bulunur. Model ayrıntıları: ARCHITECTURE.md.",17)
	add_button("Menüye dön",show_menu)

func topic_text(index: int) -> String:
	if index<0 or index>=16: return ""
	var stop: Dictionary=world.stops[index]
	return stop.name+"\n\n"+"\n".join(stop.facts)

func eat(price: int,text: String) -> void:
	if money<price:
		notify("Yeterli paran yok. Önce bir keşif görevi tamamla.")
		return
	money-=price
	save_progress()
	resume()
	notify(text)

func show_topic(index: int) -> void:
	clear_panel(world.stops[index].name)
	add_label(world.stops[index].intro,18)
	add_label(topic_text(index),20)
	if not learned.has(index):
		add_button("Keşif görevine başla · 60 ₺",func(): start_activity(index))
	else:
		add_label("✓ Bu durağın görevini tamamladın.")
	add_label("Kaynak: "+world.stops[index].source,13)
	var id: String=world.stops[index].id
	var dishes := {"ciger":["Bir porsiyon tava ciğeri ye",45,"Afiyet olsun! İnce kıyılmış ciğer, kızarmış biber ve soğanla geldi."],"badem":["Badem ezmesi al",30,"Badem ezmesini aldın; ağızda dağılan Edirne tadı."]}
	if dishes.has(id):
		var dish: Array=dishes[id]
		add_button("%s · %d ₺"%[dish[0],dish[1]],func(): eat(dish[1],dish[2]))
	if guide.entries.has(id):
		add_button("Tarihini dinleyerek gez",func(): guide.play_location(id,true); resume())
		if guide.photos.any(func(item): return item.id==id):
			add_button("Gerçek yapı fotoğrafları",func(): guide.open_gallery(id))
	add_button("Sokağa dön",resume)

func start_activity(index: int) -> void:
	activity_index=index
	activity_step=0
	activity_found.clear()
	show_activity()

func show_activity() -> void:
	var stop: Dictionary=world.stops[activity_index]
	clear_panel(stop.name+" · Keşif görevi")
	var clues: Array=stop.clues
	match stop.activity:
		"observe":
			add_label("Az önce incelediğin yapının üç mimari ayrıntısını seç. Yanlış seçimde tekrar deneyebilirsin.")
			add_label("Bulunan: %d / %d"%[activity_found.size(),clues.size()])
			var options: Array=clues.duplicate()
			options.append_array(["Cam gökdelen cephesi","Beton otoyol viyadüğü"])
			options.shuffle()
			for option in options:
				var button := add_button(("✓ " if activity_found.has(option) else "")+option,func():
					if option in clues:
						if not activity_found.has(option): activity_found.append(option)
						if activity_found.size()==clues.size(): complete_stop(activity_index)
						else: show_activity()
					else: notify("Bu ayrıntı bu yapıya ait değil. Yeniden bak."))
				button.disabled=activity_found.has(option)
		"sequence":
			add_label("Hazırlık adımlarını doğru sırayla seç. Adım %d / %d"%[activity_step+1,clues.size()])
			var options: Array=clues.duplicate()
			options.shuffle()
			for option in options:
				var button := add_button(option,func():
					if option==clues[activity_step]:
						activity_step+=1
						if activity_step==clues.size(): complete_stop(activity_index)
						else: show_activity()
					else: notify("Sıra henüz bu adımda değil."))
				button.disabled=clues.find(option)<activity_step
		"memory":
			var pair: PackedStringArray=clues[activity_step].split("|")
			add_label("Doğru eşini bul: "+pair[0],24)
			var options: Array=clues.duplicate()
			options.shuffle()
			for option in options:
				var answer: String=option.split("|")[1]
				add_button(answer,func():
					if answer==pair[1]:
						activity_step+=1
						if activity_step==clues.size(): complete_stop(activity_index)
						else: show_activity()
					else: notify("Bu ikisi eşleşmiyor. Tekrar dene."))
		"rhythm":
			add_label("Çalgı sırasını izle; ardından aynı sırayla düğmelere bas.")
			var cue := add_label("Hazır",28)
			var repeat := add_button("Sırayı göster / yeniden başlat",func(): play_rhythm(cue))
			for instrument in ["DAVUL","ZURNA"]:
				add_button(instrument,func():
					if activity_busy: return
					if instrument==clues[activity_step]:
						activity_step+=1
						cue.text="%d / %d"%[activity_step,clues.size()]
						if activity_step==clues.size(): complete_stop(activity_index)
					else: activity_step=0; cue.text="Tekrar dene veya sırayı yeniden izle.")
			repeat.grab_focus()
	add_button("Bilgilere dön",func(): show_topic(activity_index))

func play_rhythm(cue: Label) -> void:
	if activity_busy: return
	activity_busy=true
	activity_step=0
	var generation := activity_generation
	for instrument in world.stops[activity_index].clues:
		if generation!=activity_generation or not is_instance_valid(cue): return
		cue.text=instrument
		await get_tree().create_timer(0.65).timeout
		if generation!=activity_generation or not is_instance_valid(cue): return
		cue.text="·"
		await get_tree().create_timer(0.2).timeout
	if generation!=activity_generation or not is_instance_valid(cue): return
	cue.text="Sıra sende"
	activity_busy=false

func award_stop(index: int) -> bool:
	if index<0 or index>=16 or learned.has(index): return false
	learned.append(index)
	money+=60
	save_progress()
	return true

func complete_stop(index: int) -> void:
	var rewarded := award_stop(index)
	clear_panel("Durak tamamlandı")
	add_label(world.stops[index].name+" gezi defterine eklendi."+(" +60 ₺" if rewarded else ""),22)
	add_label("%d / 16 durak tamamlandı."%learned.size())
	choose_next_destination()
	add_button("Sonraki durağa git",resume)
	add_button("Haritadan durak seç",show_map)

func show_journal() -> void:
	clear_panel("Gezi defterim · %d / 16"%learned.size())
	if learned.is_empty(): add_label("Haritadan bir durak seç, panoya yaklaş ve E’ye bas. Görevi tamamlayınca bilgi defterine eklenir.")
	for index in learned:
		add_label(topic_text(index),17)
		add_label("Kaynak: "+world.stops[index].source,12)
	add_label("Şehir kontrolü: "+("tamamlandı" if passed else "bekliyor"))
	add_button("Menüye dön",show_menu)

func eligible_for_checkpoint() -> bool:
	var categories: Dictionary={}
	var historic := 0
	for i in learned:
		categories[world.stops[i].category]=true
		if world.stops[i].category=="history": historic+=1
	return learned.size()>=8 and categories.size()>=3 and historic>=2

func build_quiz() -> Array:
	var questions: Array=[]
	for i in learned:
		var stop: Dictionary=world.stops[i]
		var choices: Array=stop.wrong.duplicate()
		choices.append(stop.answer)
		questions.append({"stop_id":stop.id,"text":stop.question,"answer":stop.answer,"choices":choices})
	questions.shuffle()
	return questions.slice(0,mini(10,questions.size()))

func show_checkpoint() -> void:
	clear_panel("Şehir çıkışı · Polis kontrolü")
	if passed:
		add_label("Şehir kontrolünü geçtin. Edirne’de serbestçe dolaşabilir, kalan durakları tamamlayabilirsin. Diğer illere geçiş henüz bu sürüme eklenmedi.")
	elif not eligible_for_checkpoint():
		add_label("En az 8 durak, 3 farklı kategori ve 2 tarih durağı tamamla. Topladığın bilgi: %d / 16"%learned.size())
	else:
		add_label("Yalnızca tamamladığın duraklardan %d soru. En az yüzde 70 başarıyla geçiş izni ve tek seferlik ödül kazanırsın."%mini(10,learned.size()))
		add_button("Sınava başla",func():
			quiz=build_quiz()
			quiz_index=0
			quiz_score=0
			show_question())
	add_button("Sokağa dön",resume)

func show_question() -> void:
	clear_panel("Polis kontrolü  ·  %d / %d"%[quiz_index+1,quiz.size()])
	var question: Dictionary=quiz[quiz_index]
	add_label(question.text,22)
	var choices: Array=question.choices.duplicate()
	choices.shuffle()
	for answer in choices:
		add_button(answer,func():
			var correct: bool=answer==question.answer
			if correct: quiz_score+=1
			clear_panel("Doğru cevap" if correct else "Bir daha hatırla")
			add_label("Yanıt: "+question.answer,20)
			add_button("Devam",func():
				quiz_index+=1
				if quiz_index>=quiz.size(): finish_quiz()
				else: show_question()))

func finish_quiz() -> void:
	clear_panel("%d / %d doğru"%[quiz_score,quiz.size()])
	if quiz_score>=ceili(quiz.size()*0.7):
		if not passed:
			passed=true
			money+=500+quiz_score*20
			save_progress()
		add_label("Yolun açık! Şehir kontrolünü tamamladın.")
	else:
		add_label("Geçiş için yüzde 70 başarı gerekiyor. Gezi defterini inceleyip yeniden deneyebilirsin.")
	add_button("Sokağa dön",resume)

func select_destination(index: int) -> void:
	destination=clampi(index,0,world.stops.size()-1)
	refresh_route()
	notify(world.stops[destination].name+" için rota çizildi.")
	resume()

func choose_next_destination() -> void:
	var best := INF
	destination=16
	for i in range(16):
		if not learned.has(i):
			var d: float=player.position.distance_to(world.stops[i].position)
			if d<best: destination=i; best=d
	refresh_route()

func refresh_route() -> void:
	if navigator==null: return
	route_points=navigator.route(car.position if driving else player.position,world.stops[destination].position)

const DAY_HOURS := [9.0,15.0,18.5]

func day_label() -> String:
	return ["sabah","öğleden sonra","akşamüstü"][maxi(DAY_HOURS.find(world.hour),0)]

func show_turkey_map() -> void:
	clear_panel("Türkiye · 81 il")
	var map := TurkeyMap.new()
	map.custom_minimum_size=Vector2(570,270)
	panel_content.add_child(map)
	var title := add_label("Bir ile tıkla.",22)
	var detail := add_label("Yeşil il oynanabilir. Diğer iller yol haritasında, henüz yapılmadı.",16)
	map.selected.connect(func(province: Dictionary):
		title.text="%s  ·  %s Bölgesi"%[province.name,province.region]
		if province.name=="Edirne": detail.text="Oynanabilir. Keşif: %d / 16 durak."%learned.size()
		else: detail.text="Henüz yapılmadı. Planlanan ilk tarihî durak: "+province.landmark+".")
	add_button("Edirne durakları",show_map)
	add_button("Menüye dön",show_menu)
	add_button("Sokağa dön",resume)

func show_map() -> void:
	clear_panel("Edirne · Harita ve duraklar")
	add_label("Bir numaraya veya aşağıdaki durağa tıkla. Sarı çizgi sokaklardan giden rotanı gösterir.",16)
	var map := MapScript.new()
	map.game=self
	map.overview=true
	map.custom_minimum_size=Vector2(570,340)
	panel_content.add_child(map)
	for i in range(world.stops.size()):
		var stop: Dictionary=world.stops[i]
		add_button("%02d · %s%s"%[i+1,stop.name,"  ✓" if learned.has(i) else ""],func(): select_destination(i))
	add_button("Sokağa dön",resume)

func update_hud() -> void:
	if hud==null: return
	hud.text="ROTA 81\nEdirne · Tarihin sokaklarında"
	stats.text="%d ₺   ·   %d / 16 keşif\n%d FPS  ·  %s"%[money,learned.size(),Engine.get_frames_per_second(),car_name()+" · %.0f km/sa"%(absf(car_speed)*3.6) if driving else "Yaya"]
	mini_map.visible=not paused
	navigation_label.visible=not paused
	var distance := 0.0
	for i in range(route_points.size()-1): distance+=route_points[i].distance_to(route_points[i+1])
	var turn_hint := ""
	if route_points.size()>1:
		var next: Vector3=route_points[1]-player.position
		if next.length()<10 and route_points.size()>2: next=route_points[2]-player.position
		var yaw: float=car.rotation.y if driving else camera_yaw
		var angle := wrapf(atan2(-next.x,-next.z)-yaw,-PI,PI)
		turn_hint="İleri" if absf(angle)<0.5 else ("Sola" if angle>0 else "Sağa")
	if destination<world.stops.size(): navigation_label.text="%s · %.0f m\n%s · M: harita"%[world.stops[destination].name,distance,turn_hint]
	else: navigation_label.text="Bütün duraklar tamam · M: harita"
	if paused: prompt.text=""
	elif driving: prompt.text="W · ileri     S · geri     A/D · direksiyon     Boşluk · fren     E · in"
	elif riding_train: prompt.text="E · trenden in" if train_leg==2 else "Trende · %.0f km/sa"%(train_speed*3.6)
	elif train_near(): prompt.text="E · trene bin"
	elif player.position.distance_to(car.position)<3.5: prompt.text="E · arabaya bin ("+car_name()+")\nM · harita     Esc · menü"
	elif nearest>=0: prompt.text="E · "+world.stops[nearest].name
	else: prompt.text="WASD · yürü     Shift · koş     V · kamera     M · harita     Esc · menü"

func notify(text: String) -> void:
	message.text=text
	note_time=5.0

func save_progress() -> void:
	if self_test or capture_test: return
	var ids: Array[String]=[]
	for i in learned: ids.append(world.stops[i].id)
	var data := {"version":2,"completed_ids":ids,"legacy_learned":legacy_learned,"money":money,"passed":passed,"walked":walked,"odometer":odometer,"car":car_id,"car_color":car_color,"rich_light":world.rich_light}
	if write_save(data,SAVE_FILE)==OK:
		save_failed=false
		return
	if not save_failed:
		save_failed=true
		notify("Kayıt yazılamadı. Oyunu yazılabilir klasörden aç.")

func write_save(data: Dictionary,path: String) -> Error:
	var file := FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not file: return FileAccess.get_open_error()
	file.store_string(JSON.stringify(data))
	file.close()
	return DirAccess.rename_absolute(path+".tmp",path)

func apply_progress(data: Dictionary) -> void:
	if data.get("version",0) not in [1,2]: return
	var saved_money: Variant=data.get("money",0)
	if not (saved_money is int or saved_money is float) or not is_finite(float(saved_money)) or saved_money<0: return
	money=int(saved_money)
	passed=data.get("passed",false)==true
	learned.clear()
	if data.get("version")==1:
		var old: Variant=data.get("learned",[])
		if old is Array:
			legacy_learned=old.duplicate()
			var migration := {1:0,2:13,3:5}
			for i in old:
				if (i is float or i is int) and int(i)==i and migration.has(int(i)):
					var mapped: int=migration[int(i)]
					if not learned.has(mapped): learned.append(mapped)
	else:
		var ids: Variant=data.get("completed_ids",[])
		if ids is Array:
			for i in range(16):
				if world.stops[i].id in ids: learned.append(i)
		var old: Variant=data.get("legacy_learned",[])
		if old is Array: legacy_learned=old.duplicate()
	var saved_light: Variant=data.get("rich_light",true)
	if saved_light is bool: world.set_rich_light(saved_light)
	var saved_car: Variant=data.get("car","togg")
	var saved_color: Variant=data.get("car_color","")
	if saved_car is String and CarsScript.spec_by_id(saved_car).id==saved_car:
		car_id=saved_car
		car_color=saved_color if saved_color is String else ""
		if togg!=null: build_car_model()
	for key in ["walked","odometer"]:
		var value: Variant=data.get(key,0)
		if (value is float or value is int) and is_finite(float(value)) and value>=0: set(key,float(value))

func load_progress() -> void:
	if self_test or capture_test or not FileAccess.file_exists(SAVE_FILE): return
	var data: Variant=JSON.parse_string(FileAccess.get_file_as_string(SAVE_FILE))
	if data is Dictionary: apply_progress(data)

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		save_progress()
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and not self_test and not capture_test and panel!=null:
		show_menu()

var test_failures: int = 0

func check(condition: bool,description: String) -> void:
	if not condition:
		test_failures+=1
		push_error("TEST FAILED: "+description)

func physical_key(code: Key,pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode=code
	event.pressed=pressed
	Input.parse_input_event(event)

func run_tests() -> void:
	paused=false
	panel.hide()
	for i in range(15): await get_tree().physics_frame
	var origin := player.position
	physical_key(KEY_W,true)
	for i in range(60): await get_tree().physics_frame
	physical_key(KEY_W,false)
	check(player.position.z<origin.z-2.5,"Physical W walks forward")
	check(player.position.y>-0.2,"Ground supports player")
	player.position=Vector3(-3.4,0.5,40)
	await get_tree().physics_frame
	interact()
	check(driving,"Enter Togg")
	origin=car.position
	var forward: Vector3=(togg.get_node("Front").global_position-togg.get_node("Rear").global_position).normalized()
	physical_key(KEY_W,true)
	for i in range(90): await get_tree().physics_frame
	physical_key(KEY_W,false)
	check((car.position-origin).dot(forward)>3,"W travels toward visible nose")
	check((camera.position-car.position).dot(forward)<0,"Driving camera is behind car")
	interact()
	check(driving,"Cannot exit moving car")
	physical_key(KEY_SPACE,true)
	for i in range(70): await get_tree().physics_frame
	physical_key(KEY_SPACE,false)
	check(absf(car_speed)<0.1,"Space stops vehicle")
	origin=car.position
	physical_key(KEY_S,true)
	for i in range(75): await get_tree().physics_frame
	physical_key(KEY_S,false)
	check((car.position-origin).dot(forward)<-2,"Physical S reverses toward rear")
	physical_key(KEY_SPACE,true)
	for i in range(60): await get_tree().physics_frame
	physical_key(KEY_SPACE,false)
	interact()
	check(not driving,"Safe stationary exit")
	check(player.position.distance_to(car.position)>1.2,"Exit outside vehicle")
	paused=true
	check(world.stops.size()==17,"Sixteen discoveries and one checkpoint")
	check(world.landmarks.dome_count.eskicami==9,"Eski Cami nine principal domes")
	check(world.landmarks.dome_count.bedesten==14,"Bedesten fourteen domes")
	check(world.landmarks.minaret_count.selimiye==4,"Selimiye four minarets")
	check(world.landmarks.bridge_arches.meric==12,"Meric twelve arches")
	check(world.landmarks.bridge_arches.tunca==10,"Tunca ten arches")
	var space := get_world_3d().direct_space_state
	for stop in world.stops:
		var pos: Vector3=stop.position
		var query := PhysicsShapeQueryParameters3D.new()
		var shape := CapsuleShape3D.new()
		shape.radius=0.30
		shape.height=1.8
		query.shape=shape
		query.transform=Transform3D(Basis(),pos+Vector3(0,1.0,1.8))
		query.exclude=[player.get_rid(),car.get_rid()]
		check(space.intersect_shape(query,1).is_empty(),"Stop approach clear: "+stop.id)
		var route: PackedVector3Array = navigator.route(START,pos)
		check(route.size()>=2 and route[-1].distance_to(pos)<0.01,"Route reaches "+stop.id)
		for j in range(1,route.size()-2):
			var a: Vector3=route[j]+Vector3(0,0.9,0)
			var b: Vector3=route[j+1]+Vector3(0,0.9,0)
			if a.distance_to(b)<0.1: continue
			var ray := PhysicsRayQueryParameters3D.create(a,b,1,[player.get_rid(),car.get_rid()])
			check(space.intersect_ray(ray).is_empty(),"Driving route has no wall: "+stop.id+str(j))
	# Drive a real vehicle over both bridges toward Karaağaç, including the deck seams.
	driving=true
	player.set_collision_layer_value(1,false)
	player.set_collision_mask_value(1,false)
	for id in ["tunca","meric"]:
		var n: Node3D=world.landmarks.roots[id]
		var along: Vector3=Basis(Vector3.UP,n.rotation.y)*Vector3.BACK
		var span: float=world.landmarks.bridge_arches[id]*0+(60.0 if id=="tunca" else 100.0)
		car.position=n.position-along*(span/2+12)+Vector3(0,0.15,0)
		car.rotation.y=n.rotation.y+PI
		car_speed=0
		paused=false
		var lowest := INF
		physical_key(KEY_W,true)
		for i in range(620):
			await get_tree().physics_frame
			if (car.position-n.position).dot(along)>-span/2 and (car.position-n.position).dot(along)<span/2: lowest=minf(lowest,car.position.y)
		physical_key(KEY_W,false)
		check((car.position-n.position).dot(along)>span/2+5,"Drive across "+id+" bridge: "+str(car.position))
		check(lowest>-0.25,"Bridge deck supports car: "+id)
		paused=true
		car_speed=0
	# Climb and descend the old-town slope: the car must keep its wheels on the ground.
	for lane in [[Vector3(193,0,-308),2.26],[Vector3(116,0,-232),-1.03],[Vector3(-32,0,-238),0.05]]:
		var start: Vector3=lane[0]
		car.position=Vector3(start.x,world.height_at(start.x,start.z)+0.9,start.z)
		car.rotation.y=lane[1]
		car_speed=0
		paused=false
		var highest := 0.0
		physical_key(KEY_W,true)
		for i in range(300):
			await get_tree().physics_frame
			if i>30: highest=maxf(highest,car.position.y-world.height_at(car.position.x,car.position.z))
		physical_key(KEY_W,false)
		check(highest<2.2,"Car stays on the slope: "+str(start)+" clearance "+str(snappedf(highest,0.01)))
		paused=true
		car_speed=0
	# Drive square into the kerb of the walking street: the car must mount it, not stop dead.
	car.position=Vector3(0,0.9,-10)
	car.rotation.y=-PI/2
	car_speed=0
	car_touching=false
	paused=false
	var furthest := 0.0
	physical_key(KEY_W,true)
	for i in range(180):
		await get_tree().physics_frame
		furthest=maxf(furthest,car.position.x)
	physical_key(KEY_W,false)
	check(furthest>8.5,"Car mounts the kerb: "+str(snappedf(furthest,0.1)))
	paused=true
	car_speed=0
	# Leaving a crest at speed: gravity must bring the car back down within a second.
	car.position=Vector3(193,world.height_at(193,-308)+4.5,-308)
	car.rotation.y=2.26
	car_speed=12
	paused=false
	physical_key(KEY_W,true)
	for i in range(60): await get_tree().physics_frame
	physical_key(KEY_W,false)
	var landed: float=car.position.y-world.height_at(car.position.x,car.position.z)
	check(landed<1.6,"Car lands after a crest: "+str(snappedf(landed,0.01)))
	paused=true
	car_speed=0
	driving=false
	# Board the train at Karaağaç, ride to the far end and step off on the platform.
	player.set_collision_layer_value(1,true)
	player.set_collision_mask_value(1,true)
	var train: Node3D=world.landmarks.train
	var train_start: float=train.position.x
	player.position=world.landmarks.roots["karaagac"].global_transform*Vector3(-6,1.6,-15)
	check(train_near(),"Train reachable from the platform middle")
	player.position=world.landmarks.train_door()+Vector3(0,1,0)
	paused=false
	check(train_near(),"Train door reachable")
	interact()
	check(riding_train,"Boards the train")
	var train_far := 0.0
	for i in range(2400):
		await get_tree().physics_frame
		train_far=maxf(train_far,train.position.x-train_start)
		if train_leg==2: break
	check(train_far>40,"Train rides out along the line: "+str(snappedf(train_far,0.1)))
	check(train_leg==2 and absf(train.position.x-train_start)<1.0,"Train returns to the platform")
	interact()
	check(not riding_train,"Gets off the train")
	for i in range(30): await get_tree().physics_frame
	check(player.position.y>-1.0,"Platform holds the passenger")
	# Garage: pick another car, its model and speed limit follow, then go back.
	show_garage()
	check(garage!=null and garage.model!=null,"Garage shows a car")
	garage.pick(1)
	garage.chosen.emit(CarsScript.SPECS[1].id,CarsScript.SPECS[1].colors[2])
	await get_tree().process_frame
	check(togg.name=="Rota Sedan" and is_equal_approx(car_top,36.1) and garage==null,"Garage choice changes the driven car")
	check(togg.paint_material.albedo_color==Color(CarsScript.SPECS[1].colors[2]),"Garage paint is applied")
	car_id="togg"
	car_color=""
	build_car_model()
	paused=false
	panel.hide()
	paused=true
	learned.clear()
	money=0
	check(award_stop(0),"First completion rewarded")
	check(not award_stop(0) and money==60,"Repeated completion cannot farm money")
	check(not eligible_for_checkpoint(),"Checkpoint blocks insufficient discovery")
	for i in [1,2,5,10,13,14,15]: award_stop(i)
	check(eligible_for_checkpoint(),"Eight diverse stops unlock quiz")
	var questions := build_quiz()
	check(questions.size()==8,"Quiz uses available completed stops")
	var ids: Array=[]
	for q in questions:
		check(q.answer in q.choices,"Quiz includes correct answer")
		check(not ids.has(q.stop_id),"No duplicate quiz stop")
		ids.append(q.stop_id)
		var found := false
		for i in learned:
			if world.stops[i].id==q.stop_id: found=true
		check(found,"Quiz only asks learned facts")
	for i in range(16):
		show_topic(i)
		start_activity(i)
		check(panel_content.get_child_count()>3,"Activity UI builds: "+world.stops[i].id)
	apply_progress({"version":1,"learned":[0,1,2,3],"money":440,"passed":true,"walked":12.0,"odometer":34.0})
	check(money==440 and passed and learned.has(0) and learned.has(13) and learned.has(5),"Old save preserves money, permission, learned equivalents")
	check(walked==12 and odometer==34,"Old save preserves distances")
	apply_progress({"version":2,"completed_ids":["selimiye","meric","selimiye","unknown"],"money":120,"passed":false})
	check(learned.size()==2 and learned.has(0) and learned.has(11),"Version two loads stable IDs without duplicates")
	var work_dir := ProjectSettings.globalize_path("res://").path_join("../work")
	DirAccess.make_dir_recursive_absolute(work_dir)
	var test_path := "res://../work/test-progress.json"
	check(write_save({"version":2,"money":120},test_path)==OK,"Atomic save creates file")
	check(write_save({"version":2,"money":180},test_path)==OK,"Atomic save replaces existing file")
	var roundtrip: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(test_path))
	check(roundtrip.money==180,"Save contents survive roundtrip")
	await test_interiors()
	test_heritage_guide()
	test_turkey_map()
	print("ROTA81 V2 TESTS: ","PASSED" if test_failures==0 else "FAILED", " · failures=",test_failures)
	get_tree().quit(0 if test_failures==0 else 1)

func test_heritage_guide() -> void:
	check(guide.entries.size()==12,"Twelve narrated heritage stops")
	for id in guide.entries:
		check(guide.play_location(id,true),"Narration audio loads: "+id)
		check(guide.captions.size()==guide.entries[id].sentences.size(),"Every sentence has subtitles: "+id)
		var previous_end := 0.0
		for caption in guide.captions:
			check(caption.start>=previous_end and caption.end>caption.start,"Ordered subtitle timing: "+id)
			previous_end=caption.end
		check(previous_end<=guide.narration_length()+0.1,"Subtitles fit audio: "+id)
		check(not guide.play_location(id),"Automatic narration does not repeat: "+id)
		check(guide.photos.any(func(item): return item.id==id),"Photo gallery covers: "+id)
	paused=false
	guide.manual_pause=false
	guide.toggle()
	guide.update_playback_state()
	check(guide.halted,"Narration pause works")
	guide.toggle()
	guide.update_playback_state()
	check(not guide.halted,"Narration resumes")
	audio_enabled=false
	guide.update_playback_state()
	check(guide.halted,"Global mute pauses narration")
	audio_enabled=true
	guide.open_gallery("selimiye")
	check(paused and guide.gallery.visible and guide.picture.texture!=null,"Gallery opens with photo and pauses movement")
	guide.change_photo(1)
	check(guide.gallery_index==1,"Gallery next photo")
	guide.close_gallery()
	check(not paused and not guide.gallery.visible,"Gallery returns to walking")
	guide.speaker.stop()
	guide.active_id=""
	for room in world.landmarks.interiors:
		check(guide.location_id(room.root.to_global(Vector3(0,1,0)))==room.id,"Interior triggers its own narration: "+room.id)

func test_interiors() -> void:
	paused=true
	driving=false
	player.set_collision_layer_value(1,true)
	player.set_collision_mask_value(1,true)
	check(world.landmarks.interiors.size()==6,"Six walkable heritage interiors")
	# The caravanserai stair carries a visitor to the upper gallery and its shops.
	var han: Node3D=world.landmarks.roots["rustem"]
	var han_turn := Basis(Vector3.UP,han.global_rotation.y)
	player.position=han.to_global(Vector3(-23.3,0.5,27.8))
	player.velocity=Vector3.ZERO
	for step in range(600):
		if han.to_local(player.position).z<13.2: break
		player.velocity=han_turn*Vector3(0,0,-3.0)+Vector3(0,-1,0)
		player.move_and_slide()
		await get_tree().physics_frame
	check(han.to_local(player.position).y>4.2,"Caravanserai stair reaches the upper gallery")
	for step in range(120):
		player.velocity=han_turn*Vector3(-2.0,0,0)+Vector3(0,-1,0)
		player.move_and_slide()
		await get_tree().physics_frame
	var upper: Vector3=han.to_local(player.position)
	check(upper.y>4.2 and upper.x<-24.6,"Upper gallery floor holds a visitor")
	# Walk from the gallery through a shop door to the back shelves, on both floors.
	var upper_room: Dictionary={}
	for r in world.landmarks.han_rooms:
		if r.level>1.0:
			upper_room=r
			break
	for room in [world.landmarks.han_rooms[1],upper_room]:
		var frame: Node3D=room.frame
		var into: Vector3=Basis(Vector3.UP,frame.global_rotation.y)*Vector3(0,0,-2.5)
		player.position=frame.to_global(Vector3(room.x,0.4,1.0))
		player.velocity=Vector3.ZERO
		for step in range(120):
			player.velocity=into+Vector3(0,-1,0)
			player.move_and_slide()
			await get_tree().physics_frame
		var inside: Vector3=frame.to_local(player.position)
		check(inside.z<-2.0 and inside.y>-0.3,"Walk into a caravanserai shop: level "+str(room.level))
	for room in world.landmarks.interiors:
		var node: Node3D=room.root
		player.position=node.to_global(Vector3(0,0.3,room.depth/2+3))
		player.velocity=Vector3.ZERO
		var inward: Vector3=Basis(Vector3.UP,node.global_rotation.y)*Vector3(0,0,-3.6)
		# Physical motion through the actual doorway in both directions.
		for step in range(180):
			player.velocity=inward+Vector3(0,-1,0)
			player.move_and_slide()
			await get_tree().physics_frame
		check(node.to_local(player.position).z<room.depth/2-4,"Walk through entrance: "+room.id)
		check(player.position.y>node.global_position.y-0.2,"Interior floor supports visitor: "+room.id)
		for step in range(180):
			player.velocity=-inward+Vector3(0,-1,0)
			player.move_and_slide()
			await get_tree().physics_frame
		check(node.to_local(player.position).z>room.depth/2+2,"Walk back outside: "+room.id)
		var ray := PhysicsRayQueryParameters3D.create(node.to_global(Vector3(0,1,0)),node.to_global(Vector3(room.width,1,0)),1,[player.get_rid(),car.get_rid()])
		check(not get_world_3d().direct_space_state.intersect_ray(ray).is_empty(),"Interior walls remain solid: "+room.id)

func test_turkey_map() -> void:
	show_turkey_map()
	var map: Control
	for child in panel_content.get_children():
		if child is TurkeyMap: map=child
	check(map.provinces.size()==81,"Turkey map has 81 provinces")
	map.size=Vector2(570,270)
	var picked := 0
	for province in map.provinces:
		check(not province.triangles.is_empty(),"Province can be drawn: "+province.name)
		if map.province_at(map.projected(province.center))==province: picked+=1
	check(picked==81,"Every province can be clicked (%d)"%picked)
	check(world.tree_spots[0].size()+world.tree_spots[1].size()>60,"Blender trees are planted")

func capture_scene() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://").path_join("../work"))
	paused=true
	panel.hide()
	mini_map.hide()
	navigation_label.hide()
	set_physics_process(false)
	hud.hide()
	stats.hide()
	prompt.hide()
	if "--light-off" in OS.get_cmdline_user_args(): world.set_rich_light(false)
	var suffix := "-low" if RenderingServer.get_current_rendering_method()=="gl_compatibility" else ""
	# Landmark views are given in each landmark's own frame.
	var views := [
		["edirne-overview","",Vector3(-240,430,420),Vector3(40,0,-260)],
		["edirne-hill","",Vector3(4,5,-108),Vector3(150,18,-250)],
		["street-v3","",Vector3(-5.8,2.0,42),Vector3(0,2,-20)],
		["alipasa-inside","alipasa",Vector3(0,1.8,40),Vector3(0,2.6,-10)],
		["rustem-court","rustem",Vector3(-14,7,26),Vector3(6,1,-12)],
		["rustem-ust","rustem",Vector3(-25.6,6.3,-12),Vector3(-25,5.2,20)],
		["rustem-dukkan","rustem",Vector3(-21.5,1.8,-16),Vector3(-27.5,2.2,4)],
		["rustem-ust-bak","rustem",Vector3(-21,7.5,18),Vector3(-27,10.5,-6)],
		["rustem-tepe","rustem",Vector3(-60,28,40),Vector3(0,6,-5)],
		["rustem-on","rustem",Vector3(14,5,66),Vector3(0,5.5,38)],
		["rustem-cesme","rustem",Vector3(2.6,1.7,30.6),Vector3(-4,2.2,35)],
		["rustem-giris-duvari","rustem",Vector3(6,6,-8),Vector3(0,3,30)],
		["rustem-dukkan-ici","rustem",Vector3(-27.9,1.86,2.95),Vector3(-33.5,1.36,4.25)],
		["karaagac-hall","karaagac",Vector3(-2,1.8,9),Vector3(-4,2.5,-6)],
		["karaagac-train","karaagac",Vector3(-32,3.2,-12.5),Vector3(4,1.6,-18)],
		["selimiye-interior","selimiye",Vector3(0,1.7,14),Vector3(0,7,-11)],
		["eskicami-interior","eskicami",Vector3(0,1.7,16),Vector3(-3,6,-13)],
		["ucserefeli-interior","ucserefeli",Vector3(0,1.7,8),Vector3(-6,5,-7)],
		["bayezid-interior","bayezid",Vector3(0,1.7,7),Vector3(0,4,-7)],
		["bedesten-interior","bedesten",Vector3(0,1.7,35),Vector3(2,4,-8)],
		["sinagog-interior","sinagog",Vector3(0,1.7,16),Vector3(0,7,-12)],
		["selimiye-interior-dome","selimiye",Vector3(0,1.7,6),Vector3(0.5,20,-1)],
		["selimiye-interior-qibla","selimiye",Vector3(-2,2.2,-9),Vector3(-1,3.4,-20)],
		["bayezid-interior-qibla","bayezid",Vector3(-1.5,2,-2),Vector3(-1.5,3,-10)],
		["sinagog-interior-ark","sinagog",Vector3(0,2.4,-8),Vector3(0,5.2,-21)],
		["fountain","selimiye",Vector3(-4,2.6,44),Vector3(0,1.2,36)],
		["park","",Vector3(29,1.7,-58),Vector3(34,3.2,-38)],
		["togg-front","",Vector3(-7.4,2.6,32.7),CAR_START+Vector3(0,0.8,0)],
		["togg-rear","",Vector3(0.8,2.5,44.4),CAR_START+Vector3(0,0.8,0)],
		["street-v2","",Vector3(-5.8,2.0,42),Vector3(0,2,-20)],
		["selimiye-v2","selimiye",Vector3(-60,40,94),Vector3(0,17,9)],
		["mahalle-evleri","",Vector3(-1.5,world.height_at(-1.5,-141.2)+2.2,-141.2),Vector3(-18.7,world.height_at(-18.7,-130.7)+4.0,-130.7)],
		["yamac-evi","",Vector3(-61.1,world.height_at(-61.1,-339.6)+2.5,-339.6),Vector3(-83.1,world.height_at(-83.1,-339.6)+2.0,-339.6)],
		["mahalle-evleri-2","",Vector3(-188.6,world.height_at(-188.6,-38.2)+2.2,-38.2),Vector3(-207.8,world.height_at(-207.8,-32.2)+5.0,-32.2)],
		["eskicami-v2","eskicami",Vector3(-53,28,52),Vector3(0,10,0)],
		["ucserefeli-v2","ucserefeli",Vector3(-58,38,77),Vector3(0,15,11)],
		["bayezid-v2","bayezid",Vector3(-80,45,80),Vector3(0,9,8)],
		["adalet-v2","adalet",Vector3(-33,20,42),Vector3(0,13,0)],
		["bedesten-v2","bedesten",Vector3(-42,32,56),Vector3(0,6,0)],
		["alipasa-v2","alipasa",Vector3(-31,19,68),Vector3(0,3,12)],
		["rustem-v2","rustem",Vector3(-47,32,61),Vector3(0,6,0)],
		["sinagog-v2","sinagog",Vector3(-37,20,60),Vector3(0,10,0)],
		["meric-v2","meric",Vector3(85,10,67),Vector3(0,0,0)],
		["tunca-end","tunca",Vector3(-12,8,-62),Vector3(0,0,25)],
		["tunca-v2","tunca",Vector3(55,8,44),Vector3(0,0,0)],
		["karaagac-v2","karaagac",Vector3(55,22,60),Vector3(-0,8,-0)],
		["kirkpinar-v2","kirkpinar",Vector3(-59,28,44),Vector3(0,2,0)]
	]
	for view in views:
		if "--capture-garage" in OS.get_cmdline_user_args(): break
		if "--capture-interiors" in OS.get_cmdline_user_args() and not ("interior" in view[0] or view[0]=="street-v3"): continue
		if "--capture-fast" in OS.get_cmdline_user_args() and view[0] not in ["rustem-on","rustem-cesme","rustem-giris-duvari","rustem-ust-bak","rustem-tepe","rustem-court","rustem-ust","rustem-dukkan","rustem-dukkan-ici","street-v3","yamac-evi","mahalle-evleri","mahalle-evleri-2","edirne-hill","selimiye-v2","fountain","eskicami-v2","karaagac-train"]: continue
		camera.position=view[2]
		var target: Vector3=view[3]
		if view[1]!="":
			var n: Node3D=world.landmarks.roots[view[1]]
			var turn := Basis(Vector3.UP,n.rotation.y)
			camera.position=n.position+turn*view[2]
			target=n.position+turn*target
		camera.look_at(target)
		for i in range(30): await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://../work/"+view[0]+suffix+".png")
		print("CAPTURE ",view[0],": ",Engine.get_frames_per_second()," FPS")
	show_map()
	for i in range(5): await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://../work/map-v2"+suffix+".png")
	show_turkey_map()
	for i in range(5): await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://../work/turkey-map"+suffix+".png")
	for pick in [0,3]:
		show_garage()
		garage.pick(pick)
		for i in range(40): await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://../work/garage-%d%s.png"%[pick,suffix])
		close_garage()
	show_menu()
	for i in range(5): await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://../work/menu-v2"+suffix+".png")
	# Verify the actual driving HUD, camera and navigation overlay as well.
	hud.show()
	stats.show()
	prompt.show()
	car.position=CAR_START
	car.rotation.y=0
	camera_yaw=0
	camera_pitch=-0.08
	driving=true
	player.set_collision_layer_value(1,false)
	player.set_collision_mask_value(1,false)
	set_physics_process(true)
	resume()
	destination=0
	for i in range(60): await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://../work/driving-hud"+suffix+".png")
	get_tree().quit()
