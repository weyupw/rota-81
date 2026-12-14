extends Control
## Clickable map of Turkey. Outlines: © OpenStreetMap contributors, ODbL 1.0.

signal selected(province: Dictionary)

const WEST := 25.6
const EAST := 44.9
const SOUTH := 35.75
const NORTH := 42.2
var provinces: Array = []
var hovered: Dictionary = {}
var current: Dictionary = {}

func _init() -> void:
	for source in JSON.parse_string(FileAccess.get_file_as_string("res://provinces.json")):
		var province: Dictionary=source
		province.shapes=[]
		province.triangles=[]
		for ring in source.rings:
			var shape := PackedVector2Array()
			for p in ring: shape.append(Vector2(p[0],p[1]))
			# Rounding can pinch an outline; a zero offset splits it into clean parts.
			for part in clean(shape):
				province.shapes.append(part)
				province.triangles.append(Geometry2D.triangulate_polygon(part))
		province.center=inner_point(province)
		provinces.append(province)

func clean(shape: PackedVector2Array) -> Array:
	if not Geometry2D.triangulate_polygon(shape).is_empty(): return [shape]
	var parts: Array=[]
	for part in Geometry2D.offset_polygon(shape,-0.002):
		if not Geometry2D.triangulate_polygon(part).is_empty(): parts.append(part)
	return parts

func inner_point(province: Dictionary) -> Vector2:
	# The middle of the largest triangle always lies inside the province.
	var best := -1.0
	var point := Vector2.ZERO
	for i in range(province.shapes.size()):
		var s: PackedVector2Array=province.shapes[i]
		var t: PackedInt32Array=province.triangles[i]
		for k in range(0,t.size(),3):
			var a := s[t[k]]; var b := s[t[k+1]]; var c := s[t[k+2]]
			var area := absf((b-a).cross(c-a))
			if area>best: best=area; point=(a+b+c)/3
	return point

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	mouse_exited.connect(func(): hovered={}; queue_redraw())

func map_scale() -> Vector2:
	# Shrink longitude at Turkey's latitude to keep the country's true proportions.
	var squeeze := cos(deg_to_rad((SOUTH+NORTH)/2))
	var unit: float=minf(size.x/((EAST-WEST)*squeeze),size.y/(NORTH-SOUTH))
	return Vector2(unit*squeeze,-unit)

func projected(p: Vector2) -> Vector2:
	return size/2+(p-Vector2((WEST+EAST)/2,(SOUTH+NORTH)/2))*map_scale()

func province_at(point: Vector2) -> Dictionary:
	var p := (point-size/2)/map_scale()+Vector2((WEST+EAST)/2,(SOUTH+NORTH)/2)
	for province in provinces:
		for shape in province.shapes:
			if Geometry2D.is_point_in_polygon(p,shape): return province
	return {}

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		hovered=province_at(event.position)
		queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var hit := province_at(event.position)
		if not hit.is_empty():
			current=hit
			selected.emit(hit)
			queue_redraw()

func _draw() -> void:
	var font := ThemeDB.fallback_font
	for province in provinces:
		var color := Color("4e9a75") if province.name=="Edirne" else Color("3a4a43")
		if not current.is_empty() and current.name==province.name: color=color.lightened(0.28)
		elif not hovered.is_empty() and hovered.name==province.name: color=color.lightened(0.14)
		for shape in province.shapes:
			var points := PackedVector2Array()
			for p in shape: points.append(projected(p))
			draw_colored_polygon(points,color)
			points.append(points[0])
			draw_polyline(points,Color("8b9a86"),1.0,true)
	draw_string(font,Vector2(4,size.y-4),"© OpenStreetMap katkıcıları · ODbL",HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color("84928a"))
	var label: Dictionary=hovered if not hovered.is_empty() else current
	if label.is_empty(): return
	var width := font.get_string_size(label.name,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
	var at := projected(label.center)+Vector2(-width/2,-8)
	at.x=clampf(at.x,4,size.x-width-4)
	draw_rect(Rect2(at+Vector2(-5,-15),Vector2(width+10,21)),Color(0.05,0.08,0.07,0.9))
	draw_string(font,at,label.name,HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("f1e6c4"))
