extends RefCounted
var nodes: Array[Vector2]=[]
var edges: Array[Vector2i]=[]

func point(p: Vector2) -> int:
	var i := nodes.find(p)
	if i>=0: return i
	nodes.append(p)
	return nodes.size()-1

func edge(a: Vector2,b: Vector2) -> void:
	edges.append(Vector2i(point(a),point(b)))

func _init() -> void:
	var xs := [-280.0,-140.0,0.0,140.0,280.0]
	var zs := [-475.0,-345.0,-220.0,-100.0,54.0,180.0]
	for x in xs:
		for j in range(zs.size()-1): edge(Vector2(x,zs[j]),Vector2(x,zs[j+1]))
	for z in zs:
		for j in range(xs.size()-1): edge(Vector2(xs[j],z),Vector2(xs[j+1],z))
	for side in [-1,1]:
		edge(Vector2(0,54),Vector2(side*68,54))
		edge(Vector2(side*68,54),Vector2(side*68,-62))
		edge(Vector2(side*68,-62),Vector2(0,-62))
		edge(Vector2(side*68,54),Vector2(side*68,180))
		edge(Vector2(side*68,180),Vector2(0,180))
	edge(Vector2(0,180),Vector2(0,420))
	edge(Vector2(-285,420),Vector2(0,420))
	edge(Vector2(0,420),Vector2(285,420))

func attach(graph: AStar2D,p: Vector2,id: int) -> Vector2:
	var best := INF
	var closest := Vector2.ZERO
	var chosen := Vector2i.ZERO
	for e in edges:
		var q := Geometry2D.get_closest_point_to_segment(p,nodes[e.x],nodes[e.y])
		var distance := p.distance_squared_to(q)
		if distance<best:
			best=distance
			closest=q
			chosen=e
	graph.add_point(id,closest)
	graph.connect_points(id,chosen.x)
	graph.connect_points(id,chosen.y)
	return closest

func route(from: Vector3,to: Vector3) -> PackedVector3Array:
	var graph := AStar2D.new()
	for i in range(nodes.size()): graph.add_point(i,nodes[i])
	for e in edges: graph.connect_points(e.x,e.y)
	var a := Vector2(from.x,from.z)
	var b := Vector2(to.x,to.z)
	var first := nodes.size()
	var last := first+1
	var pa := attach(graph,a,first)
	var pb := attach(graph,b,last)
	# Joining projections on a common segment avoids driving back to an intersection.
	for e in edges:
		if Geometry2D.get_closest_point_to_segment(pa,nodes[e.x],nodes[e.y]).distance_to(pa)<0.01 and Geometry2D.get_closest_point_to_segment(pb,nodes[e.x],nodes[e.y]).distance_to(pb)<0.01:
			graph.connect_points(first,last)
			break
	var result := PackedVector3Array([from])
	for p in graph.get_point_path(first,last): result.append(Vector3(p.x,0.12,p.y))
	result.append(to)
	return result
