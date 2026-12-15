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
	center=Vector2(-55,-75) if overview else Vector2(game.player.position.x,game.player.position.z)
	zoom=minf(size.x/1700,size.y/1480) if overview else 0.85
	draw_style_box(panel_style(),Rect2(Vector2.ZERO,size))
	var view := Rect2(center-size/2/zoom,size/zoom).grow(30)
	if outlines.is_empty(): prepare(game.world.layout)
	for line in outlines:
		if view.intersects(line.box): draw_polyline(PackedVector2Array(Array(line.points).map(projected)),line.color,maxf(line.least,line.width*zoom))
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

var outlines: Array=[]

func prepare(layout: Dictionary) -> void:
	# Rivers and streets of the real plan, each with its bounding box for quick skipping.
	var district: float=layout.district[1]-12
	var lines: Array=[]
	for river in layout.rivers: lines.append([river.points,river.width,Color("355d64"),1.5])
	for road in layout.roads: lines.append([road.points,road.width*0.8,Color("647169"),1.0])
	for spec in [[[0,-district],[0,district]],[[-91,-62],[91,-62]],[[-91,54],[91,54]],[[-68,-62],[-68,54]],[[68,-62],[68,54]]]: lines.append([spec,9.0,Color("647169"),1.0])
	for item in lines:
		var points := PackedVector2Array()
		for p in item[0]: points.append(Vector2(p[0],p[1]))
		var box := Rect2(points[0],Vector2.ZERO)
		for p in points: box=box.expand(p)
		outlines.append({"points":points,"box":box,"width":item[1],"color":item[2],"least":item[3]})

func panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color=Color(0.055,0.095,0.085,0.93)
	style.border_color=Color("64715d")
	style.set_border_width_all(1)
	style.set_corner_radius_all(9)
	return style
