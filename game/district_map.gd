extends Control
var game: Node3D
var overview := false
var zoom := 1.0
var center := Vector2.ZERO

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_STOP if overview else Control.MOUSE_FILTER_IGNORE
	clip_contents=true

func projected(p: Vector2) -> Vector2:
	return size/2+(p-center)*zoom

func _process(_delta: float) -> void:
	if game!=null: queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if overview and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var best := 22.0
		var selected := -1
		for i in range(game.world.stops.size()):
			var p: Vector3=game.world.stops[i].position
			var d: float=projected(Vector2(p.x,p.z)).distance_to(event.position)
			if d<best: best=d; selected=i
		if selected>=0: game.select_destination(selected)

func _draw() -> void:
	if game==null or game.player==null: return
	center=Vector2(0,-5) if overview else Vector2(game.player.position.x,game.player.position.z)
	zoom=minf(size.x/660,size.y/1140) if overview else 0.85
	draw_style_box(panel_style(),Rect2(Vector2.ZERO,size))
	for spec in [[220.0,60.0],[340.0,100.0]]:
		draw_rect(Rect2(projected(Vector2(-320,spec[0]-spec[1]/2)),Vector2(640,spec[1])*zoom),Color("355d64"))
	for e in game.navigator.edges:
		draw_line(projected(game.navigator.nodes[e.x]),projected(game.navigator.nodes[e.y]),Color("647169"),maxf(2,8*zoom))
	if game.route_points.size()>1:
		for i in range(game.route_points.size()-1):
			var a: Vector3=game.route_points[i]
			var b: Vector3=game.route_points[i+1]
			draw_line(projected(Vector2(a.x,a.z)),projected(Vector2(b.x,b.z)),Color("f1c472"),2.5)
	var font := ThemeDB.fallback_font
	for i in range(game.world.stops.size()):
		var stop: Dictionary=game.world.stops[i]
		var point: Vector3=stop.position
		var p := projected(Vector2(point.x,point.z))
		var complete: bool=game.learned.has(i)
		var color := Color("72be9c") if complete else Color("e5ca8b")
		if i==game.destination: draw_circle(p,9,Color("f0bf67"),false,2)
		draw_circle(p,4.5,color)
		draw_string(font,p+Vector2(7,4),str(i+1),HORIZONTAL_ALIGNMENT_LEFT,-1,12,color)
	var car_p: Vector3=game.car.position
	draw_rect(Rect2(projected(Vector2(car_p.x,car_p.z))-Vector2(3,4),Vector2(6,8)),Color("99c5e4"))
	var player_p := projected(Vector2(game.player.position.x,game.player.position.z))
	var angle: float=game.car.rotation.y if game.driving else game.camera_yaw
	var triangle := PackedVector2Array()
	for v in [Vector2(0,-8),Vector2(-5,5),Vector2(5,5)]: triangle.append(player_p+v.rotated(-angle))
	draw_colored_polygon(triangle,Color.WHITE)
	draw_string(font,Vector2(10,20),"EDİRNE  ·  KUZEY ↑" if overview else "M · HARİTA",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("ecdfbb"))
	if not overview:
		draw_string(font,Vector2(10,size.y-12),"Sarı: rota  ·  Yeşil: tamamlandı",HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("c9d4ca"))

func panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color=Color(0.055,0.095,0.085,0.93)
	style.border_color=Color("64715d")
	style.set_border_width_all(1)
	style.set_corner_radius_all(9)
	return style
