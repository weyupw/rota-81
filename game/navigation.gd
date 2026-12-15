extends RefCounted
## Street graph of the real Edirne plan plus the hand-built street at the start.
var nodes: Array[Vector2]=[]
var edges: Array[Vector2i]=[]
var index: Dictionary={}
var height: Callable

func point(p: Vector2) -> int:
	var key := Vector2(snappedf(p.x,0.01),snappedf(p.y,0.01))
	if index.has(key): return index[key]
	index[key]=nodes.size()
	nodes.append(key)
	return nodes.size()-1

func line(a: Vector2,b: Vector2) -> void:
	# Short pieces let a route follow the ground over the hill.
	var count := maxi(1,ceili(a.distance_to(b)/8.0))
	for i in range(count):
		var p := a.lerp(b,float(i)/count)
		var q := b if i==count-1 else a.lerp(b,float(i+1)/count)
		if p.distance_to(q)>0.01: edges.append(Vector2i(point(p),point(q)))

func _init(world: Node3D) -> void:
	height=world.height_at
	for road in world.layout.roads:
		var pts: Array=road.points
		for i in range(pts.size()-1): line(Vector2(pts[i][0],pts[i][1]),Vector2(pts[i+1][0],pts[i+1][1]))
	var end: float=world.layout.district[1]-12
	line(Vector2(0,-end),Vector2(0,-62))
	line(Vector2(0,-62),Vector2(0,54))
	line(Vector2(0,54),Vector2(0,end))
	for side in [-1,1]:
		line(Vector2(0,-62),Vector2(side*68,-62))
		line(Vector2(side*68,-62),Vector2(side*91,-62))
		line(Vector2(0,54),Vector2(side*68,54))
		line(Vector2(side*68,54),Vector2(side*91,54))
		line(Vector2(side*68,-62),Vector2(side*68,54))

func ground(p: Vector2) -> float:
	# Rivers are the only ground below zero; there the route runs on a bridge deck.
	return maxf(height.call(p.x,p.y),0.0)+0.12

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
	graph.reserve_space(nodes.size()+2)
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
	for p in graph.get_point_path(first,last): result.append(Vector3(p.x,ground(p),p.y))
	result.append(to)
	return result
