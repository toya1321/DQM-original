extends "res://scripts/trail/town_scenery.gd"

const City := preload("res://scripts/trail/capital_layout.gd")
const MASONRY := preload("res://scripts/trail/capital_masonry.gdshader")
const LIMESTONE := Color("#c0a37b")
const BASE_STONE := Color("#9f8c6d")
const IRON := Color("#4b4842")
const STONEWARE := Color("#9f644f")
const BLUE_CLOTH := Color("#48667d")
const WINE_CLOTH := Color("#764c56")
var terrain: Node3D
var _batches: Dictionary = {}


func build(field: Node3D) -> void:
	terrain = field
	_fortifications()
	for id: String in City.LOTS:
		_building(id, City.LOTS[id])
	_market()
	_esplanade()
	_upper_court()
	_coastal_beacon()
	_flush_blocks()


func _ground_at(at: Vector2) -> Vector3:
	return terrain.locate(at)


func _piece(p: Vector3, size: Vector3, material: Material, yaw := 0.0, pitch := 0.0, roll := 0.0) -> void:
	var band := Vector2(floorf(p.x/16.0),floorf(p.z/16.0))
	var key := [band, material.get_instance_id()]
	if not _batches.has(key):
		_batches[key] = [material, []]
	var transform := Transform3D(Basis.from_euler(Vector3(pitch,yaw,roll)).scaled_local(size),p)
	_batches[key][1].append(transform)


func _flush_blocks() -> void:
	for data: Array in _batches.values():
		var unit := BoxMesh.new()
		unit.size = Vector3.ONE
		unit.material = data[0]
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = unit
		batch.instance_count = data[1].size()
		for index in batch.instance_count:
			batch.set_instance_transform(index,data[1][index])
		var cluster := MultiMeshInstance3D.new()
		cluster.multimesh = batch
		add_child(cluster)
	_batches.clear()


func _masonry(tint: Color, spacing := Vector2(1.06,0.48)) -> Material:
	var key := [tint.to_rgba32(),spacing]
	if not _surface_cache.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = MASONRY
		mat.set_shader_parameter("grain",STONE_TEXTURE)
		mat.set_shader_parameter("wall_paint",preload("res://assets/town/city_wall.webp"))
		mat.set_shader_parameter("stone_color",tint)
		mat.set_shader_parameter("block_size",spacing)
		_surface_cache[key] = mat
	return _surface_cache[key]


func _register(p: Vector3, size: Vector3) -> void:
	var at := Vector2(p.x,p.z)
	var ext := Vector2(size.x,size.z)
	terrain.add_footprint(Rect2(at-ext*0.5,ext))
	terrain.add_camera_box(AABB(p-size*0.5,size))


func _wall(a: Vector2, b: Vector2, high := 3.65, depth := 0.84) -> void:
	var distance := a.distance_to(b)
	var segments := maxi(1,ceili(distance/1.55))
	var angle := 0.0 if absf(a.x-b.x)>0.01 else PI*0.5
	var stone := _masonry(BASE_STONE)
	for i in segments:
		var at := a.lerp(b,(i+0.5)/segments)
		var p := _ground_at(at)
		var span := distance/segments
		var length := span+0.04
		_piece(p+Vector3.UP*(high*0.5-0.35),Vector3(length,high+0.7,depth),stone,angle)
		_piece(p+Vector3.UP*(high-0.06),Vector3(length,0.24,depth+0.24),_masonry(LIMESTONE),angle)
		if high > 1.8:
			_piece(p+Vector3.UP*(high+0.19),Vector3(span*0.55,0.48,depth+0.17),stone,angle)
	var mid := _ground_at((a+b)*0.5)
	var extent := Vector2(distance,depth) if angle==0.0 else Vector2(depth,distance)
	terrain.add_footprint(Rect2(Vector2(mid.x,mid.z)-extent*0.5,extent))
	terrain.add_camera_box(AABB(mid-Vector3(extent.x*0.5,0.4,extent.y*0.5),Vector3(extent.x,high+1.1,extent.y)))


func _fortifications() -> void:
	var x0 := City.WALL.position.x
	var x1 := City.WALL.end.x
	var z0 := City.WALL.position.y
	var z1 := City.WALL.end.y
	_wall(Vector2(x0,z0),Vector2(x1,z0),4.65,1.28)
	_wall(Vector2(x0,z1),Vector2(x1,z1),4.35,1.12)
	for gate: Vector2 in [City.WEST_GATE,City.EAST_GATE]:
		_wall(Vector2(gate.x,z0),gate-Vector2.DOWN*2.30,4.65,1.26)
		_wall(gate+Vector2.DOWN*2.30,Vector2(gate.x,z1),4.35,1.12)
		_gateway(gate)
	for at: Vector2 in [Vector2(x0,z0),Vector2(x1,z0),Vector2(x0,z1),Vector2(x1,z1),Vector2(129,z0),Vector2(x0,-137),Vector2(x0,-120),Vector2(x1,-136),Vector2(x1,-119)]:
		_tower(_ground_at(at),1.53,6.45 if at.y< -128.0 else 5.85,Color("#526e85"),true)


func _gateway(at: Vector2) -> void:
	var p := _ground_at(at)
	for side in [-1.0,1.0]:
		_tower(_ground_at(at+Vector2(0,side*3.30)),1.48,6.65,Color("#536a83"),true)
		_piece(p+Vector3(0,1.05,side*2.18),Vector3(1.64,2.05,0.59),_masonry(LIMESTONE))
	_gateway_arch(p)
	_piece(p+Vector3.UP*4.60,Vector3(1.75,1.74,5.72),_masonry(BASE_STONE))
	_piece(p+Vector3.UP*5.49,Vector3(2.08,0.23,5.93),_masonry(LIMESTONE))
	for z in [-1.8,-0.9,0.0,0.9,1.8]:
		_piece(p+Vector3(0,5.81,z),Vector3(1.58,0.52,0.45),_masonry(BASE_STONE))
	for side in [-1.0,1.0]:
		var banner := p+Vector3(side*0.96,4.91,0)
		_piece(banner,Vector3(0.043,1.23,0.80),_surface("cloth",WINE_CLOTH))
		_piece(banner+Vector3(side*0.027,0.12,0),Vector3(0.042,0.48,0.11),_surface("",Color("#ebba70")))


func _arch_quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, facing: Vector3) -> void:
	var clockwise := (b-a).cross(c-a).dot(facing)<0.0
	var points := [a,b,c,a,c,d] if clockwise else [a,c,b,a,d,c]
	for v: Vector3 in points:
		tool.set_normal(facing)
		tool.add_vertex(v)


func _gateway_arch(p: Vector3) -> void:
	var fill := SurfaceTool.new()
	fill.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring := SurfaceTool.new()
	ring.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 20:
		var a := PI * float(i)/20.0
		var b := PI * float(i+1)/20.0
		var ia := Vector2(cos(a)*1.96,2.12+sin(a)*1.52)
		var ib := Vector2(cos(b)*1.96,2.12+sin(b)*1.52)
		var oa := Vector2(cos(a)*2.31,2.12+sin(a)*1.93)
		var ob := Vector2(cos(b)*2.31,2.12+sin(b)*1.93)
		for side in [-1.0,1.0]:
			var x: float=side*0.75
			var f: Vector3=Vector3.RIGHT*side
			_arch_quad(fill,Vector3(x,ia.y,ia.x),Vector3(x,ib.y,ib.x),Vector3(x,4.25,ib.x),Vector3(x,4.25,ia.x),f)
			var q: float=side*0.92
			_arch_quad(ring,Vector3(q,ia.y,ia.x),Vector3(q,ib.y,ib.x),Vector3(q,ob.y,ob.x),Vector3(q,oa.y,oa.x),f)
		var inward := Vector3(0,-sin((a+b)*0.5),-cos((a+b)*0.5)).normalized()
		_arch_quad(ring,Vector3(-0.92,ia.y,ia.x),Vector3(0.92,ia.y,ia.x),Vector3(0.92,ib.y,ib.x),Vector3(-0.92,ib.y,ib.x),inward)
	var body := _mesh(fill.commit(),p,"",BASE_STONE)
	body.material_override = _masonry(BASE_STONE)
	var crown := _mesh(ring.commit(),p,"",LIMESTONE)
	crown.material_override = _masonry(LIMESTONE,Vector2(0.69,0.39))


func _tower(p: Vector3, radius: float, high: float, roof: Color, banner: bool) -> void:
	var body := CylinderMesh.new()
	body.radial_segments=10
	body.top_radius=radius*0.92
	body.bottom_radius=radius
	body.height=high+0.48
	var stack := _mesh(body,p+Vector3.UP*(high*0.5-0.18),"",BASE_STONE)
	stack.material_override=_masonry(BASE_STONE)
	_register(p+Vector3.UP*(high*0.5-0.05),Vector3(radius*1.67,high,radius*1.67))
	for level in [0.42,high-0.26]:
		var ledge := CylinderMesh.new()
		ledge.radial_segments=10
		ledge.top_radius=radius*1.07
		ledge.bottom_radius=radius*1.07
		ledge.height=0.20
		_mesh(ledge,p+Vector3.UP*level,"stone",LIMESTONE)
	var cap := CylinderMesh.new()
	cap.radial_segments=10
	cap.top_radius=0.13
	cap.bottom_radius=radius*1.14
	cap.height=high*0.34
	_mesh(cap,p+Vector3.UP*(high+cap.height*0.29),"roof",roof)
	for side in [-1.0,1.0]:
		_piece(p+Vector3(radius*0.93*side,high*0.61,0),Vector3(0.07,0.78,0.14),_surface("",IRON))
	if banner:
		var flag := p+Vector3(-radius*0.96,high*0.66,0)
		_piece(flag,Vector3(0.045,1.27,0.65),_surface("cloth",BLUE_CLOTH))


func _building(id: String, data: Dictionary) -> void:
	var at: Vector2 = data["at"]
	var w: Vector2 = data["size"]
	var h: float = data["h"]
	var roof: Color = data["roof"]
	var kind: String = data["style"]
	var p := _ground_at(at)
	var civic := kind in ["archive","shrine","palace","wing","yard"]
	var walls := _masonry(LIMESTONE,Vector2(0.87,0.44)) if civic else _surface("plaster",[Color("#f2e3bd"),Color("#e8b79a"),Color("#cfdbc4"),Color("#c9d6e2"),Color("#f0d28a"),Color("#f4efe4")][absi(hash(id))%6])
	_piece(p+Vector3.UP*(h*0.5-0.18),Vector3(w.x,h+0.36,w.y),walls)
	_register(p+Vector3.UP*(h*0.5),Vector3(w.x,h,w.y))
	_piece(p+Vector3.UP*0.16,Vector3(w.x+0.16,0.73,w.y+0.17),_masonry(BASE_STONE))
	_piece(p+Vector3.UP*(h-0.03),Vector3(w.x+0.36,0.14,w.y+0.34),_masonry(LIMESTONE) if civic else _surface("wood",BINDING))
	var front := p+Vector3(0,0,w.y*0.5)
	match kind:
		"shrine":
			_gable_roof(p,w*0.5,h,roof,1.72)
			_arcade(front+Vector3(0,0,0.36),w.x*0.73,2.40,roof,3)
			_tower(p+Vector3(-1.98,0,-1.48),0.68,5.68,roof,false)
		"palace":
			_hip_roof(p,w*0.5+Vector2.ONE*0.38,h,2.70,roof,true)
			_arcade(front+Vector3(0,0,0.52),w.x*0.72,3.58,roof,6)
			_tower(_ground_at(at+Vector2(-6.52,-2.45)),1.69,11.2,roof,true)
			_tower(_ground_at(at+Vector2(6.52,-2.45)),1.69,11.2,roof,true)
			_central_spire(p+Vector3(0,0,-2.66),h,roof)
			for x in [-4.1,-2.1,0.0,2.1,4.1]:
				_stained_window(front+Vector3(x,5.22,0.082))
				_stained_window(front+Vector3(x,7.08,0.082))
			for side in [-1.0,1.0]:
				var fabric := front+Vector3(side*5.58,4.92,0.12)
				_piece(fabric,Vector3(0.66,2.11,0.07),_surface("cloth",WINE_CLOTH))
				_piece(fabric+Vector3(0,0.87,0.11),Vector3(0.88,0.12,0.12),_surface("wood",BINDING))
		"wing":
			_hip_roof(p,w*0.5+Vector2.ONE*0.31,h,1.92,roof,false)
			_piece(front+Vector3(0,h*0.52,0.14),Vector3(w.x+0.09,0.24,0.34),_masonry(BASE_STONE))
			for x in [-w.x*0.28,0.0,w.x*0.28]:
				_stained_window(front+Vector3(x,h*0.74,0.09))
		"rowhouse":
			if int(at.x+at.y)%2==0:
				_hip_roof(p,w*0.5+Vector2.ONE*0.25,h,1.24,roof,true)
			else:
				_gable_roof(p,w*0.5,h,roof,1.28+absf(sin(at.y))*0.37)
			_chimney(p+Vector3(w.x*0.26,h+0.57,-w.y*0.24),1.61)
			_piece(front+Vector3(0,2.04,0.052),Vector3(w.x,0.23,0.20),_surface("wood",BINDING))
			for side in [-1.0,1.0]:
				_piece(front+Vector3(side*w.x*0.25,2.81,0.066),Vector3(0.14,1.32,0.14),_surface("wood",BINDING),0,0,side*0.43)
			if h>4.2:
				_shutters(front+Vector3(0,h-0.66,0.05),roof.darkened(0.24))
		"archive":
			_hip_roof(p,w*0.5+Vector2.ONE*0.27,h,1.52,roof,true)
			_arcade(front+Vector3(0,0,0.52),w.x*0.76,2.14,roof,4)
			_piece(front+Vector3.UP*2.71,Vector3(w.x,0.13,0.29),_masonry(BASE_STONE))
		"yard":
			_gable_roof(p,w*0.5,h,roof,1.12)
			_arcade(front+Vector3(0,0,0.62),w.x*0.83,2.17,roof,5)
		"inn","tavern":
			_hip_roof(p,w*0.5+Vector2.ONE*0.24,h,1.29,roof,true)
			_chimney(p+Vector3(w.x*0.26,h+0.64,-w.y*0.24),1.66)
			_piece(front+Vector3(0,h*0.57,0.054),Vector3(w.x,0.19,0.15),_surface("wood",BINDING))
			_awning(front+Vector3(0,1.98,0.55),w.x*0.88,1.37,WINE_CLOTH if kind=="tavern" else BLUE_CLOTH)
		"shop":
			_gable_roof(p,w*0.5,h,roof,0.95)
			_awning(front+Vector3(0,1.89,0.62),w.x*0.97,1.35,Color("#a57d47"))
		_:
			_gable_roof(p,w*0.5,h,roof,0.85+(int(at.x)%3)*0.19)
			_chimney(p+Vector3(w.x*0.26,h+0.58,-w.y*0.24),1.38)
	for side in [-1.0,1.0]:
		var vertical := front+Vector3(side*(w.x*0.5-0.12),h*0.50,0.013)
		_piece(vertical,Vector3(0.17,h,0.16),_masonry(LIMESTONE) if civic else _surface("wood",BINDING))
		var window := front+Vector3(side*w.x*0.31,h*0.47,0.07)
		if civic:
			_stained_window(window+Vector3.UP*0.28)
		else:
			_shutters(window,roof.darkened(0.28))
			_flower_box(window-Vector3.UP*0.56,1+int(at.x)%2)
		if h>2.80:
			_shutters(window+Vector3.UP*1.01,roof.darkened(0.20))
		for z in [-w.y*0.29,w.y*0.23]:
			_side_window(p+Vector3(side*w.x*0.5,1.50,z),side,roof)
	_door(front,id)
	if kind in ["house","rowhouse"]:
		_variation(id,p,front,w,h,roof)
	if City.ICONS.has(id):
		_sign(front+Vector3(-w.x*0.31,1.58,1.08 if kind in ["inn","tavern","shop"] else 0.19),City.ICONS[id])


func _central_spire(p: Vector3, hall_height: float, roof: Color) -> void:
	var drum := BoxMesh.new()
	drum.size=Vector3(3.0,4.7,3.15)
	var drum_base := p+Vector3.UP*(hall_height+0.85)
	var lantern := _mesh(drum,drum_base+Vector3.UP*1.96,"",LIMESTONE)
	lantern.material_override=_masonry(LIMESTONE)
	_piece(drum_base+Vector3.UP*4.12,Vector3(3.27,0.31,3.43),_masonry(BASE_STONE))
	for x in [-0.90,0.0,0.90]:
		_stained_window(drum_base+Vector3(x,2.72,1.60))
	var cap := CylinderMesh.new()
	cap.radial_segments=4
	cap.top_radius=0.15
	cap.bottom_radius=2.60
	cap.height=3.5
	var tiled := _mesh(cap,drum_base+Vector3.UP*5.77,"roof",roof)
	tiled.rotation.y=PI*0.25
	_piece(drum_base+Vector3.UP*7.84,Vector3(0.085,1.19,0.085),_surface("",IRON))
	_piece(drum_base+Vector3(0,8.07,0.64),Vector3(0.07,0.59,1.29),_surface("cloth",WINE_CLOTH))


func _sign(p: Vector3, icon: Texture2D) -> void:
	_piece(p+Vector3(0,0.31,-0.12),Vector3(0.12,0.34,0.36),_surface("wood",BINDING))
	_piece(p,Vector3(0.61,0.61,0.08),_surface("wood",BINDING))
	var sign_panel := Sprite3D.new()
	sign_panel.texture=icon
	sign_panel.pixel_size=0.009
	sign_panel.position=p+Vector3(0,0,0.052)
	sign_panel.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
	sign_panel.shaded=true
	add_child(sign_panel)


func _arcade(p: Vector3, width: float, height: float, roof_tint: Color, feet: int) -> void:
	_piece(p+Vector3(0,0.08,0.12),Vector3(width+0.43,0.28,1.31),_masonry(BASE_STONE))
	for i in feet:
		var x := width*(float(i)/(feet-1)-0.5)
		if absf(x)<0.65:
			continue
		var position_on_floor := p+Vector3(x,0,0.64)
		_piece(position_on_floor+Vector3.UP*(height*0.50),Vector3(0.27,height,0.31),_masonry(LIMESTONE))
		_piece(position_on_floor+Vector3.UP*0.19,Vector3(0.50,0.29,0.48),_masonry(BASE_STONE))
		_register(position_on_floor+Vector3.UP*height*0.5,Vector3(0.31,height,0.34))
	_piece(p+Vector3(0,height,0.20),Vector3(width+0.50,0.19,1.47),_masonry(LIMESTONE))
	_piece(p+Vector3(0,height+0.12,0.16),Vector3(width+0.68,0.15,1.60),_surface("roof",roof_tint),0,0.19)


func _awning(p: Vector3, width: float, depth: float, cloth: Color) -> void:
	for stripe in 9:
		var tone := cloth if stripe%2==0 else cloth.lerp(Color("#e3c593"),0.64)
		var x := (stripe-4)*width/9.0
		_piece(p+Vector3(x,0,0),Vector3(width/9.0+0.016,0.057,depth),_surface("cloth",tone),0,0.24)
		_piece(p+Vector3(x,-0.21,depth*0.48),Vector3(width/9.0+0.011,0.20,0.045),_surface("cloth",tone))
	for side in [-1.0,1.0]:
		_piece(p+Vector3(side*(width*0.50-0.08),-0.99,depth*0.46),Vector3(0.09,1.79,0.09),_surface("wood",BINDING))


func _market() -> void:
	for at: Vector2 in [Vector2(128.4,-102.4),Vector2(138.8,-98.7),Vector2(130.1,-110.25)]:
		var p := _ground_at(at)
		_awning(p+Vector3.UP*1.75,2.39,1.68,Color("#87564d") if at.x<130 else BLUE_CLOTH)
		_piece(p+Vector3.UP*0.43,Vector3(2.08,0.73,0.73),_surface("wood",WOOD_COLOR))
		_register(p+Vector3.UP*0.39,Vector3(2.09,0.77,0.75))
		for i in 4:
			var pot := CylinderMesh.new()
			pot.radial_segments=10
			pot.top_radius=0.13
			pot.bottom_radius=0.16
			pot.height=0.23
			_mesh(pot,p+Vector3(-0.74+i*0.48,0.89,0.03),"",STONEWARE.lightened(0.04*i))
	for at: Vector2 in [Vector2(135.75,-106.0),Vector2(122.65,-122.5),Vector2(145.3,-116.0)]:
		var p := _ground_at(at)
		_piece(p+Vector3.UP*0.27,Vector3(1.46,0.66,1.46),_masonry(BASE_STONE))
		_piece(p+Vector3.UP*0.63,Vector3(1.59,0.17,1.59),_masonry(LIMESTONE))
		_piece(p+Vector3.UP*0.87,Vector3(0.58,0.44,0.58),_masonry(BASE_STONE))
		_register(p+Vector3.UP*0.34,Vector3(1.57,0.73,1.57))
		_flower_box(p+Vector3.UP*1.03,1)


func _esplanade() -> void:
	_wall(Vector2(121.3,-123.4),Vector2(128,-123.4),0.76,0.62)
	_wall(Vector2(136.7,-123.4),Vector2(145.2,-123.4),0.76,0.62)
	for at: Vector2 in [Vector2(128.7,-123.1),Vector2(135.9,-123.1),Vector2(127.7,-108.7),Vector2(140.2,-104.75)]:
		var p := _ground_at(at)
		_piece(p+Vector3.UP*0.31,Vector3(0.34,0.61,0.34),_masonry(BASE_STONE))
		_piece(p+Vector3.UP*0.96,Vector3(0.11,0.94,0.11),_surface("wood",BINDING))
		_door_lamp(p+Vector3(0,1.55,0.02))
		_register(p+Vector3.UP*0.31,Vector3(0.34,0.62,0.34))


func _upper_court() -> void:
	for at: Vector2 in [Vector2(118.6,-146.1),Vector2(126.4,-147.05),Vector2(134.1,-147.2),Vector2(143.9,-145.1)]:
		var p := _ground_at(at)
		_piece(p+Vector3.UP*0.31,Vector3(1.52,0.62,0.92),_masonry(BASE_STONE))
		_piece(p+Vector3.UP*0.59,Vector3(1.65,0.17,1.05),_masonry(LIMESTONE))
		_register(p+Vector3.UP*0.31,Vector3(1.56,0.67,0.96))
		_flower_box(p+Vector3.UP*0.76,1 if at.x<130 else 2)
	for at: Vector2 in [Vector2(128.3,-130.4),Vector2(133.55,-130.4),Vector2(117.1,-135.1),Vector2(144.9,-148.0)]:
		var p := _ground_at(at)
		_piece(p+Vector3.UP*0.25,Vector3(0.48,0.52,0.50),_masonry(BASE_STONE))
		_piece(p+Vector3.UP*1.02,Vector3(0.11,1.55,0.11),_surface("wood",BINDING))
		_door_lamp(p+Vector3(0,1.76,0.018))
		_register(p+Vector3.UP*0.26,Vector3(0.48,0.54,0.50))


func _coastal_beacon() -> void:
	var p := _ground_at(Vector2(151,-50))
	_tower(p,1.20,5.20,Color("#8a5544"),false)
	var lantern := CylinderMesh.new()
	lantern.radial_segments=10
	lantern.top_radius=0.61
	lantern.bottom_radius=0.61
	lantern.height=0.66
	var glass := _mesh(lantern,p+Vector3.UP*5.35,"",Color("#e9b775"))
	var emissive := StandardMaterial3D.new()
	emissive.albedo_color=Color("#f4d593")
	emissive.emission_enabled=true
	emissive.emission=Color("#e9ab58")
	emissive.emission_energy_multiplier=0.8
	glass.material_override=emissive
	for at: Vector2 in [Vector2(147.7,-46.5),Vector2(148.8,-46.1),Vector2(150.0,-45.4)]:
		var base := _ground_at(at)
		_piece(base+Vector3.UP*0.23,Vector3(0.87,0.51,0.52),_masonry(BASE_STONE))


func _variation(id: String, p: Vector3, front: Vector3, w: Vector2, h: float, roof: Color) -> void:
	var wood := _surface("wood",BINDING)
	var pick := absi(hash(id+"v"))%4
	if pick==0:
		# Balcony with a railing.
		var y := minf(h-0.55,2.45)
		_piece(front+Vector3(0,y,0.36),Vector3(w.x*0.82,0.12,0.72),wood)
		_piece(front+Vector3(0,y+0.50,0.70),Vector3(w.x*0.82,0.08,0.08),wood)
		for i in 9:
			_piece(front+Vector3((i-4)*w.x*0.10,y+0.27,0.70),Vector3(0.06,0.45,0.06),wood)
	elif pick==1:
		# Striped awning over the door.
		_awning(front+Vector3(0,1.90,0.45),w.x*0.66,0.95,roof.lightened(0.2))
	elif pick==2:
		# Climbing ivy.
		for i in 16:
			_piece(front+Vector3(-w.x*0.5+0.12+(i%3)*0.17,0.35+i*(h-0.6)/16.0,0.09),Vector3(0.34,0.26,0.09),_surface("cloth",Color("#4f7f35").lightened(0.06*(i%3))),0,0,i*0.8)
	else:
		# Side annex with its own little roof.
		for side in [-1.0,1.0]:
			_piece(front+Vector3(side*w.x*0.28,h*0.62,0.20),Vector3(0.92,0.90,0.34),_surface("plaster",Color("#f4e6c4")))
			_piece(front+Vector3(side*w.x*0.28,h*0.62+0.55,0.24),Vector3(1.10,0.16,0.54),_surface("roof",roof))
			_shutters(front+Vector3(side*w.x*0.28,h*0.62,0.38),roof.darkened(0.25))
