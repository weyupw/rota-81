extends Control
## Garage: the chosen car turns on a lit stage, with its name, figures and paint
## choices beside it. Runs in its own small 3D world so the city is untouched.
signal chosen(id: String, color: String)
signal closed

const Cars = preload("res://cars.gd")
const ToggScript = preload("res://togg.gd")

var helper: Node3D
var index := 0
var color_index := 0
var stage: Node3D
var turntable: Node3D
var model: Node3D
var backdrop_text: Label3D
var accent: StandardMaterial3D
var name_label: Label
var kind_label: Label
var stats_box: VBoxContainer
var swatches: HBoxContainer
var thumbs: HBoxContainer

func setup(world_helper: Node3D, current_id: String, current_color: String) -> void:
	helper=world_helper
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	var view_box := SubViewportContainer.new()
	view_box.stretch=true
	view_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(view_box)
	var view := SubViewport.new()
	view.own_world_3d=true
	view.msaa_3d=Viewport.MSAA_4X
	view_box.add_child(view)
	stage=Node3D.new()
	view.add_child(stage)
	build_stage()
	build_panel()
	for i in range(Cars.SPECS.size()):
		if Cars.SPECS[i].id==current_id: index=i
	var colors: Array=Cars.SPECS[index].colors
	color_index=maxi(0,colors.find(current_color))
	show_car()

func build_stage() -> void:
	var env := Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("0b0d10")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("3a4048")
	env.ambient_light_energy=0.6
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.glow_enabled=true
	env.ssr_enabled=true
	var we := WorldEnvironment.new()
	we.environment=env
	stage.add_child(we)
	var floor_mat: StandardMaterial3D=helper.solid(Color("15181c"),0.18,0.35).duplicate()
	helper.box(stage,Vector3(0,-0.05,0),Vector3(60,0.1,60),floor_mat)
	turntable=Node3D.new()
	stage.add_child(turntable)
	helper.cylinder(turntable,Vector3(0,0.02,0),3.4,0.06,helper.solid(Color("23272c"),0.3,0.5))
	var ring: StandardMaterial3D=helper.solid(Color("ffffff")).duplicate()
	ring.emission_enabled=true
	ring.emission=Color("d9e6ff")
	ring.emission_energy_multiplier=1.5
	helper.cylinder(stage,Vector3(0,0.005,0),3.55,0.02,ring)
	# Coloured backdrop wall with the car's name in large letters, as in a showroom.
	accent=helper.solid(Color("8a1d24"),0.6).duplicate()
	accent.emission_enabled=true
	accent.emission_energy_multiplier=0.35
	helper.box(stage,Vector3(4,4,-9),Vector3(16,8,0.2),accent)
	helper.box(stage,Vector3(-10,4,-9),Vector3(12,8,0.2),helper.solid(Color("101317"),0.7))
	backdrop_text=helper.text3d(stage,"",Vector3(4.5,4.3,-8.85),230,Color(1,1,1,0.92))
	backdrop_text.outline_size=0
	for x in [-12.0,-8.0,-4.0,0.0]:
		var bar: StandardMaterial3D=helper.solid(Color("ffffff")).duplicate()
		bar.emission_enabled=true
		bar.emission=Color("ffffff")
		bar.emission_energy_multiplier=2.0
		helper.box(stage,Vector3(x,4,-8.85),Vector3(0.08,7.6,0.05),bar)
	for p in [Vector3(-3,6,3),Vector3(3.5,6,1),Vector3(0,7,-3)]:
		var light := SpotLight3D.new()
		stage.add_child(light)
		light.position=p
		light.look_at_from_position(p,Vector3(0,0.6,0))
		light.spot_angle=34
		light.spot_range=14
		light.light_energy=4.0
		light.shadow_enabled=true
	var rim := OmniLight3D.new()
	stage.add_child(rim)
	rim.position=Vector3(-5,2,-4)
	rim.light_color=Color("9ec4ff")
	rim.light_energy=1.5
	rim.omni_range=10
	var camera := Camera3D.new()
	stage.add_child(camera)
	camera.fov=42
	camera.look_at_from_position(Vector3(-4.2,2.3,8.0),Vector3(2.3,0.9,0))
	camera.current=true

func build_panel() -> void:
	var side := PanelContainer.new()
	add_child(side)
	side.anchor_left=1.0
	side.anchor_right=1.0
	side.anchor_bottom=1.0
	side.offset_left=-400
	side.offset_right=-24
	side.offset_top=24
	side.offset_bottom=-110
	var style := StyleBoxFlat.new()
	style.bg_color=Color(0.05,0.06,0.07,0.82)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(22)
	side.add_theme_stylebox_override("panel",style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",12)
	side.add_child(box)
	var head := label("GARAJ",14,Color("8b96a3"))
	box.add_child(head)
	kind_label=label("",16,Color("c9d2dc"))
	box.add_child(kind_label)
	name_label=label("",38,Color.WHITE)
	box.add_child(name_label)
	box.add_child(HSeparator.new())
	stats_box=VBoxContainer.new()
	box.add_child(stats_box)
	box.add_child(label("Renk",15,Color("8b96a3")))
	swatches=HBoxContainer.new()
	swatches.add_theme_constant_override("separation",10)
	box.add_child(swatches)
	var spacer := Control.new()
	spacer.size_flags_vertical=Control.SIZE_EXPAND_FILL
	box.add_child(spacer)
	var nav := HBoxContainer.new()
	box.add_child(nav)
	for step in [-1,1]:
		var b := Button.new()
		b.text="◀  Önceki" if step<0 else "Sonraki  ▶"
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.pressed.connect(func(): pick(posmod(index+step,Cars.SPECS.size())))
		nav.add_child(b)
	var choose := Button.new()
	choose.text="Bu arabayı seç"
	choose.custom_minimum_size=Vector2(0,48)
	choose.add_theme_font_size_override("font_size",20)
	choose.pressed.connect(func(): chosen.emit(Cars.SPECS[index].id,Cars.SPECS[index].colors[color_index]))
	box.add_child(choose)
	var back := Button.new()
	back.text="Menüye dön"
	back.pressed.connect(func(): closed.emit())
	box.add_child(back)
	# Bottom strip of every car, like a showroom line-up.
	thumbs=HBoxContainer.new()
	add_child(thumbs)
	thumbs.anchor_top=1.0
	thumbs.anchor_bottom=1.0
	thumbs.anchor_right=1.0
	thumbs.offset_left=24
	thumbs.offset_right=-24
	thumbs.offset_top=-86
	thumbs.offset_bottom=-24
	thumbs.add_theme_constant_override("separation",10)
	for i in range(Cars.SPECS.size()):
		var b := Button.new()
		b.text=Cars.SPECS[i].name
		b.toggle_mode=true
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.pressed.connect(func(): pick(i))
		thumbs.add_child(b)

func label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text=text
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",color)
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	return l

func pick(i: int) -> void:
	index=i
	color_index=0
	show_car()

func show_car() -> void:
	var spec: Dictionary=Cars.SPECS[index]
	if model!=null: model.queue_free()
	if spec.id=="togg":
		model=ToggScript.new()
	else:
		model=Cars.new()
		model.spec=spec
	turntable.add_child(model)
	model.build(helper)
	model.set_paint(spec.colors[color_index])
	name_label.text=spec.name
	kind_label.text=spec.kind
	backdrop_text.text=spec.name.split(" ")[-1].to_upper()
	accent.albedo_color=Color(spec.colors[color_index]).darkened(0.25)
	accent.emission=accent.albedo_color
	for child in stats_box.get_children(): child.queue_free()
	for row in spec.stats:
		var line := HBoxContainer.new()
		var k := label(row[0],17,Color("aeb8c3"))
		k.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		line.add_child(k)
		var value := label(row[1],19,Color.WHITE)
		value.autowrap_mode=TextServer.AUTOWRAP_OFF
		line.add_child(value)
		stats_box.add_child(line)
	for child in swatches.get_children(): child.queue_free()
	for c in range(spec.colors.size()):
		var b := Button.new()
		b.custom_minimum_size=Vector2(44,44)
		var sb := StyleBoxFlat.new()
		sb.bg_color=Color(spec.colors[c])
		sb.set_corner_radius_all(22)
		sb.set_border_width_all(3 if c==color_index else 1)
		sb.border_color=Color.WHITE if c==color_index else Color(1,1,1,0.3)
		for state in ["normal","hover","pressed","focus"]: b.add_theme_stylebox_override(state,sb)
		b.pressed.connect(func(): color_index=c; show_car())
		swatches.add_child(b)
	for i in range(thumbs.get_child_count()): thumbs.get_child(i).button_pressed=i==index

func _process(delta: float) -> void:
	if turntable!=null and visible: turntable.rotation.y+=delta*0.35
