extends "res://togg.gd"
## Original garage cars, built from the same loft tools as the T10X.
## These are generic body styles made for this game; no real model is copied.
## Sections: [z, half width, bottom, shoulder, crown]; nose is -Z.

const SPECS := [
	{"id":"togg","name":"Togg T10X","kind":"Elektrikli SUV","paint":"376979",
	 "stats":[["Güç","218 PS"],["0-100 km/sa","7,6 sn"],["Oyunda azami","120 km/sa"]],
	 "top":33.4,"accel":6.5,"colors":["376979","e9e6df","2a2d31","8a1d24"]},
	{"id":"sedan","name":"Rota Sedan","kind":"Aile sedanı","paint":"5c6670","length":4.7,"wheelbase":2.8,
	 "stats":[["Güç","150 PS"],["0-100 km/sa","8,9 sn"],["Oyunda azami","130 km/sa"]],
	 "top":36.1,"accel":6.0,"colors":["5c6670","f1efe9","142034","6b1a1f"],
	 "body":[[-2.35,0.70,0.38,0.70,0.74],[-2.2,0.86,0.30,0.78,0.84],[-1.6,0.91,0.28,0.86,0.92],[0.0,0.91,0.28,0.88,0.94],[1.5,0.91,0.29,0.90,0.96],[2.2,0.87,0.33,0.92,0.97],[2.35,0.76,0.40,0.88,0.92]],
	 "glass":[[-1.25,0.80,0.90,0.93,0.95],[-0.45,0.74,0.92,1.36,1.42],[0.6,0.74,0.92,1.38,1.45],[1.3,0.76,0.92,1.18,1.22],[1.8,0.80,0.92,0.95,0.97]],
	 "roof":[[-0.4,0.735,1.37,1.40,1.43],[0.6,0.735,1.39,1.42,1.455]]},
	{"id":"hatch","name":"Rota Hatch","kind":"Şehir arabası","paint":"d2a23a","length":4.0,"wheelbase":2.55,
	 "stats":[["Güç","110 PS"],["0-100 km/sa","10,8 sn"],["Oyunda azami","115 km/sa"]],
	 "top":31.9,"accel":7.0,"colors":["d2a23a","3b7a4e","e9e6df","b0302a"],
	 "body":[[-2.0,0.70,0.40,0.72,0.76],[-1.85,0.85,0.31,0.80,0.86],[-1.2,0.88,0.29,0.88,0.94],[0.6,0.88,0.29,0.90,0.96],[1.85,0.86,0.32,0.94,0.98],[2.0,0.80,0.38,0.92,0.95]],
	 "glass":[[-0.95,0.80,0.92,0.95,0.97],[-0.25,0.74,0.95,1.40,1.47],[1.3,0.74,0.95,1.42,1.50],[1.85,0.78,0.94,1.32,1.38],[1.95,0.80,0.94,0.96,0.98]],
	 "roof":[[-0.2,0.735,1.42,1.45,1.48],[1.3,0.735,1.44,1.47,1.50]]},
	{"id":"pickup","name":"Rota Kamyonet","kind":"Çift kabin kamyonet","paint":"e9e6df","length":5.2,"wheelbase":3.1,
	 "stats":[["Güç","190 PS"],["0-100 km/sa","10,2 sn"],["Oyunda azami","105 km/sa"]],
	 "top":29.2,"accel":5.6,"colors":["e9e6df","2a2d31","6b7451","9a3b22"],
	 "body":[[-2.6,0.78,0.50,0.92,0.98],[-2.45,0.90,0.40,1.02,1.08],[-1.6,0.93,0.40,1.08,1.12],[0.6,0.93,0.40,1.08,1.12],[2.45,0.93,0.42,1.08,1.12],[2.6,0.88,0.48,1.06,1.10]],
	 "glass":[[-1.15,0.82,1.06,1.10,1.12],[-0.55,0.77,1.09,1.70,1.76],[0.45,0.77,1.09,1.72,1.78],[0.6,0.79,1.09,1.12,1.14]],
	 "roof":[[-0.5,0.765,1.70,1.73,1.76],[0.45,0.765,1.72,1.75,1.78]],"bed":true},
	{"id":"klasik","name":"Rota Klasik 72","kind":"Klasik sedan","paint":"9c2b22","length":4.3,"wheelbase":2.5,
	 "stats":[["Güç","68 PS"],["0-100 km/sa","17,5 sn"],["Oyunda azami","95 km/sa"]],
	 "top":26.4,"accel":4.6,"colors":["9c2b22","e8dcc0","2d4a6b","3f5a3a"],
	 "body":[[-2.15,0.72,0.36,0.78,0.80],[-2.1,0.82,0.32,0.82,0.84],[-1.4,0.83,0.32,0.86,0.88],[1.4,0.83,0.32,0.86,0.88],[2.1,0.82,0.33,0.84,0.86],[2.15,0.74,0.38,0.80,0.82]],
	 "glass":[[-0.9,0.76,0.86,0.89,0.90],[-0.55,0.70,0.88,1.34,1.38],[0.75,0.70,0.88,1.34,1.38],[1.1,0.75,0.86,0.89,0.90]],
	 "roof":[[-0.55,0.69,1.33,1.36,1.40],[0.75,0.69,1.33,1.36,1.40]],"chrome_bumpers":true},
]

var spec: Dictionary

static func spec_by_id(id: String) -> Dictionary:
	for s in SPECS:
		if s.id==id: return s
	return SPECS[0]

func build(world: Node3D) -> void:
	w=world
	name=spec.name
	var half: float=spec.length/2.0
	paint_material=material(spec.paint,0.24,0.6).duplicate()
	var black := material("10181c",0.36)
	var glass := material("182b36",0.12,0.65)
	var chrome := material("c0c9cc",0.2,0.9)
	var white := glowing("e5f8ff")
	brake_material=glowing("e82130").duplicate()
	loft(spec.body,paint_material)
	loft(spec.glass,glass)
	loft(spec.roof,paint_material)
	var belt: float=spec.body[2][3]
	if spec.get("bed",false):
		# Open load bed behind the cab.
		w.box(self,Vector3(0,belt+0.03,1.6),Vector3(1.7,0.06,1.9),black)
		for side in [-1,1]: w.box(self,Vector3(side*0.88,belt+0.24,1.6),Vector3(0.12,0.42,1.95),paint_material)
		w.box(self,Vector3(0,belt+0.24,2.52),Vector3(1.86,0.42,0.12),paint_material)
		w.box(self,Vector3(0,belt+0.24,0.66),Vector3(1.7,0.42,0.08),black)
	# Grille, lamps and bumpers at both ends.
	w.box(self,Vector3(0,belt*0.62,-half+0.02),Vector3(1.0,belt*0.3,0.06),black)
	var round_lamps: bool=spec.get("chrome_bumpers",false)
	for side in [-1,1]:
		if round_lamps: w.cylinder(self,Vector3(side*0.62,belt*0.8,-half+0.02),0.09,0.05,white).rotation.x=PI/2
		else: w.box(self,Vector3(side*0.62,belt*0.82,-half+0.03),Vector3(0.34,0.1,0.05),white)
		w.box(self,Vector3(side*0.66,belt*0.85,half-0.02),Vector3(0.36,0.12,0.05),brake_material)
	var bumper: Material=chrome if round_lamps else black
	for end in [-1,1]:
		w.box(self,Vector3(0,0.42,end*(half+0.02)),Vector3(1.6,0.13,0.1),bumper)
		w.box(self,Vector3(0,0.56,end*(half+0.045)),Vector3(0.52,0.115,0.016),material("f3f2e7"))
		var plate: Label3D=w.text3d(self,"22 ROTA 81",Vector3(0,0.56,end*(half+0.055)),28,Color("18212c"))
		plate.pixel_size=0.0019
		plate.rotation.y=PI if end==-1 else 0.0
	for side in [-1,1]:
		for z in [-spec.wheelbase/2.0,spec.wheelbase/2.0]:
			create_wheel(side,z,black,chrome)
	for marker in [["Front",-half],["Rear",half]]:
		var m := Marker3D.new()
		m.name=marker[0]
		m.position=Vector3(0,0.75,marker[1])
		add_child(m)
