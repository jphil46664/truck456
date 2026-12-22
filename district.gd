extends Node

const Chart = preload("res://atlas.gd")
var world: Node3D
var layout: Dictionary
var overlay: Control
var cb: VBoxContainer
var cb_timer := 22.0
var call_index := 0
var answering := false
var weather := 0
var weather_timer := 36.0
var rain := 0.0
var elapsed := 0.0
var storm_audio: AudioStreamPlayer
var cb_audio: AudioStreamPlayer
var cars: Array[Dictionary] = []
var road_material: StandardMaterial3D
var deer: CharacterBody3D
var deer_timer := 0.0
var crossing := Vector3.ZERO
var deer_parts: Array[Node3D] = []

func setup(host: Node3D):
	world = host
	layout = JSON.parse_string(FileAccess.get_file_as_string("res://area.json"))
	build_roads()
	build_district()
	build_traffic()
	storm_audio = make_audio(true)
	cb_audio = make_audio(false)
	storm_audio.volume_db = -60
	storm_audio.play()
	var front := CanvasLayer.new()
	front.layer = 2
	add_child(front)
	overlay = Chart.new()
	overlay.layout = layout
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	front.add_child(overlay)
	cb = VBoxContainer.new()
	cb.position = Vector2(24,365)
	cb.add_theme_constant_override("separation",2)
	front.add_child(cb)

func make_audio(weather_loop: bool) -> AudioStreamPlayer:
	var sample_rate := 16000
	var count := sample_rate*3 if weather_loop else 3200
	var data := PackedByteArray()
	data.resize(count*2)
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 1986
	var low := 0.0
	for i in range(count):
		var time := float(i)/sample_rate
		var noise := rnd.randf_range(-1,1)
		low = lerpf(low,noise,.017)
		var sample := noise*.23 + low*.9 if weather_loop else (sin(TAU*847*time)*.22 + noise*.18)*exp(-time*12.0)
		data.encode_s16(i*2,int(sample*23000))
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = sample_rate
	clip.data = data
	if weather_loop:
		clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
		clip.loop_end = count
	var player := AudioStreamPlayer.new()
	player.stream = clip
	player.volume_db = -16
	add_child(player)
	return player

func slab(at: Vector3, size: Vector3, color: Color, solid := false, emission := false) -> MeshInstance3D:
	return world.block(world,at,size,color,solid,emission)

func sign_on(at: Vector3, words: String, angle := 0.0):
	slab(at+Vector3(0,-.8,0),Vector3(.1,2.4,.1),Color("#514b4c"))
	var board := slab(at,Vector3(3.2,.53,.12),Color("#294d42"))
	board.rotation.y = angle
	world.signboard(at + Vector3(sin(angle),0,cos(angle))*.065,words,angle)

func build_roads():
	road_material = StandardMaterial3D.new()
	road_material.albedo_color = Color("#353744")
	road_material.roughness = .86
	for segment in layout.roads:
		var a := Vector3(segment.from[0],.02,segment.from[1])
		var b := Vector3(segment.to[0],.02,segment.to[1])
		var length := a.distance_to(b)
		var heading := (b-a).normalized()
		var axis := heading.cross(Vector3.UP)
		var asphalt := slab((a+b)/2,Vector3(8,.018,length),Color.WHITE)
		asphalt.rotation.y = atan2(heading.x,heading.z)
		asphalt.material_override = road_material
		for i in range(1,int(length/5)):
			var center := a+heading*(i*5)
			if at_junction(center):
				continue
			var dash := slab(center+Vector3.UP*.016,Vector3(.12,.008,2.6),Color("#bf9e62"))
			dash.rotation.y = asphalt.rotation.y
			for side in [-1,1]:
				var edge := slab(center+axis*side*3.73+Vector3.UP*.016,Vector3(.075,.008,4.99),Color("#857b75"))
				edge.rotation.y = asphalt.rotation.y
	for i in range(1,layout.roads.size()):
		var segment: Dictionary = layout.roads[i]
		var at: Array = segment.from
		var end: Array = segment.to
		sign_on(Vector3(at[0]+5.1,2.3,at[1]+4.9),segment.name)
		sign_on(Vector3(end[0]+5.1,2.3,end[1]+4.9),segment.name,PI)

func at_junction(p: Vector3) -> bool:
	for z in [-104,-205,-268]:
		if absf(p.z-z)<6 and p.x>=-61 and p.x<=5:
			return true
	return false

func build_district():
	var grass := Color("#383b2d")
	slab(Vector3(-29,-.019,-155),Vector3(43,.027,80),grass)
	for i in range(15):
		slab(Vector3(-48+i*2.7,.008,-154),Vector3(.94,.013,76),Color("#494333") if i%2 else Color("#4c4936"))
	for z in range(-189,-113,4):
		for x in [-50,-8]:
			slab(Vector3(x,.46,z),Vector3(.13,.96,.15),Color("#615244"))
			slab(Vector3(x,.59,z-2),Vector3(.08,.095,4),Color("#594739"))
	sign_on(Vector3(-50,2.25,-193),"MEADOW ROAD")
	sign_on(Vector3(5,2.3,-28),"PINE HIGHWAY")
	sign_on(Vector3(5,2.3,-99),"MILL ROAD")
	sign_on(Vector3(5,2.3,-201),"SCHOOL LANE")
	sign_on(Vector3(5,2.3,-264),"ALDER STREET")
	sign_on(Vector3(-50,2.3,-214),"ALDER CROSSING")
	for i in range(7):
		var x := -44.0 + i*5.4
		var height := 3.2 + i%3*.55
		slab(Vector3(x,height*.5,-218),Vector3(4.7,height,8),Color("#514c55").lightened(i*.035),true)
		slab(Vector3(x,height+.14,-218),Vector3(5,.28,8.35),Color("#282735"))
		for floor_index in range(2):
			for side in [-1,1]:
				slab(Vector3(x+side*1.03,1.35+floor_index*1.46,-213.96),Vector3(.88,.7,.095),Color("#bb8758") if (i+side+floor_index)%3 else Color("#282731"),false,true)
		slab(Vector3(x,.73,-213.91),Vector3(.72,1.5,.1),Color("#2b2530"))
		if i%2==0:
			slab(Vector3(x,1.25,-210.5),Vector3(.12,2.5,.12),Color("#383644"))
			slab(Vector3(x,2.55,-210.5),Vector3(.35,.15,.35),Color("#ffd19a"),false,true)
			world.light_at(Vector3(x,2.45,-210.5),Color("#ffb47a"),.85,10)
	for x in [9.0,12.0,15.0,18.0,21.0]:
		slab(Vector3(x,3.8,-65),Vector3(2.96,.28,5.8),Color("#923d3c"))
		slab(Vector3(x,3.66,-62.06),Vector3(2.94,.09,.08),Color("#f18e62"),false,true)
	for x in [9.0,21.0]:
		slab(Vector3(x,1.8,-64),Vector3(.23,3.6,.24),Color("#8d8170"),true)
		world.light_at(Vector3(x,3.51,-64),Color("#ffc087"),1.4,11)
	for i in range(9):
		slab(Vector3(12+i*1.1,.035,-306.5),Vector3(.07,.01,4.4),Color("#d6aa59"))
	for i in range(12):
		var hill := MeshInstance3D.new()
		var silhouette := SphereMesh.new()
		silhouette.radius = 1
		silhouette.height = 2
		silhouette.radial_segments = 8
		silhouette.rings = 4
		hill.mesh = silhouette
		var material := StandardMaterial3D.new()
		material.albedo_color = Color("#323444")
		hill.material_override = material
		world.add_child(hill)
		hill.position = Vector3(-120+i*23,-4,-399-i%3*13)
		hill.scale = Vector3(27,14+i%4*5,26)

func build_traffic():
	var paths := [
		[Vector3(-1.85,0,-361),Vector3(-1.85,0,15)],
		[Vector3(1.85,0,15),Vector3(1.85,0,-361)],
		[Vector3(-57.8,0,-105),Vector3(-57.8,0,-267)],
		[Vector3(-54.2,0,-267),Vector3(-54.2,0,-105)]
	]
	for i in range(4):
		var body := CharacterBody3D.new()
		body.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
		world.add_child(body)
		var paint := Color(["#584d71","#7d5039","#44576c","#655d51"][i])
		world.collider(body,Vector3(1.8,1.35,3.8),Vector3(0,.66,0))
		world.block(body,Vector3(0,.53,0),Vector3(1.82,.61,3.8),paint)
		world.block(body,Vector3(0,1.02,.37),Vector3(1.65,.53,1.74),Color("#303d50"))
		world.block(body,Vector3(0,1.32,.42),Vector3(1.68,.09,1.54),paint.lightened(.2))
		for side in [-1,1]:
			for z in [-1.12,1.16]:
				world.block(body,Vector3(side*.88,.3,z),Vector3(.32,.54,.56),Color("#171820"))
			world.block(body,Vector3(side*.65,.62,-1.92),Vector3(.42,.18,.08),Color("#fff0b0"),false,true)
			world.block(body,Vector3(side*.68,.56,1.92),Vector3(.36,.15,.08),Color("#f13f30"),false,true)
		var beam := SpotLight3D.new()
		body.add_child(beam)
		beam.position = Vector3(0,.67,-1.98)
		beam.rotation_degrees.x = -6
		beam.light_color = Color("#ffe4b2")
		beam.light_energy = 2.4
		beam.spot_angle = 33
		beam.spot_range = 29
		var from: Vector3 = paths[i][0]
		var to: Vector3 = paths[i][1]
		body.position = from.lerp(to,[.82,.22,.52,.45][i])
		body.look_at(body.position+(to-from).normalized())
		cars.append({"body":body,"from":from,"to":to,"pace":8.0+i*.7})

func move_traffic():
	for car in cars:
		var body: CharacterBody3D = car.body
		var direction: Vector3 = (car.to-car.from).normalized()
		body.velocity = direction*car.pace
		body.move_and_slide()
		if (body.position-car.to).dot(direction)>0 and world.truck.position.distance_to(car.from)>16:
			body.position = car.from

func make_deer(at: Vector3):
	deer = CharacterBody3D.new()
	deer.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	world.add_child(deer)
	deer.position = at+Vector3(-6,0,0)
	world.collider(deer,Vector3(.7,1.3,1.4),Vector3(0,.69,0))
	var fur := Color("#856044")
	world.block(deer,Vector3(0,.87,0),Vector3(.36,.37,1.28),fur)
	world.block(deer,Vector3(0,1.14,-.48),Vector3(.24,.56,.27),fur)
	world.block(deer,Vector3(0,1.42,-.68),Vector3(.27,.29,.45),fur.lightened(.17))
	world.block(deer,Vector3(0,.98,.69),Vector3(.2,.19,.12),Color("#dec2a1"))
	deer_parts.clear()
	for side in [-1,1]:
		world.block(deer,Vector3(side*.15,1.61,-.58),Vector3(.14,.21,.08),fur)
		for z in [-.39,.42]:
			deer_parts.append(world.block(deer,Vector3(side*.12,.38,z),Vector3(.085,.72,.095),fur.darkened(.24)))
	deer.rotation.y = -PI/2

func move_deer(dt: float):
	if is_instance_valid(deer):
		deer_timer += dt
		deer.velocity = Vector3(5.5,0,0)
		deer.move_and_slide()
		for i in range(deer_parts.size()):
			deer_parts[i].rotation.x = sin(deer_timer*16+i*PI*.85)*.45
		if deer.position.x>crossing.x+7 or deer_timer>6:
			deer.queue_free()
			deer = null
			deer_timer = -18
		return
	deer_timer += dt
	if deer_timer<0 or not world.driving:
		return
	for p in layout.crossings:
		var target := Vector3(p[0],0,p[1])
		var distance: float = (target-world.truck.position).dot(-world.truck.basis.z)
		if distance>15 and distance<32 and absf(world.truck.position.x-target.x)<3.7:
			crossing = target
			deer_timer = 0
			make_deer(target)
			world.notice("Deer in the headlights")
			return

func set_weather(mode: int):
	weather = mode
	weather_timer = 64
	world.notice(["Clear skies","Rain rolling in","Thunderstorm"][weather])

func update_weather(dt: float):
	weather_timer -= dt
	if weather_timer<=0:
		set_weather((weather+1)%3)
	rain = move_toward(rain,[0.0,.48,1.0][weather],dt*.5)
	var env: Environment = world.get_node("Atmosphere").environment
	env.fog_density = lerpf(.006,.029,rain)
	env.fog_light_color = Color("#554052").lerp(Color("#4b526a"),rain)
	road_material.roughness = lerpf(.89,.22,rain)
	road_material.albedo_color = Color("#393945").lerp(Color("#242734"),rain)
	storm_audio.volume_db = lerpf(-60,-19,rain)
	var flash := weather==2 and fposmod(elapsed,11.3)<.15
	env.ambient_light_energy = 1.7 if flash else lerpf(.72,.49,rain)
	overlay.rain = rain
	overlay.clock = elapsed
	overlay.queue_redraw()

func clear_cb():
	for child in cb.get_children():
		cb.remove_child(child)
		child.queue_free()

func line(words: String):
	var label := Label.new()
	label.text = words
	label.add_theme_color_override("font_color",Color("#94ecc0"))
	label.add_theme_color_override("font_shadow_color",Color.BLACK)
	label.add_theme_constant_override("shadow_offset_y",2)
	cb.add_child(label)

func update_cb(dt: float):
	cb.visible = world.driving and not overlay.show_map
	if not world.driving:
		return
	cb_timer -= dt
	if cb_timer>0:
		return
	clear_cb()
	if answering:
		answering = false
		call_index += 1
		cb_timer = 38
		return
	var call: Array = layout.cb[call_index%layout.cb.size()]
	cb_audio.play()
	line("CB 19   %s   /   %s" % [call[0],call[1]])
	line("1   "+call[2]+"       2   "+call[3])
	answering = true
	cb_timer = 17

func answer(option: int):
	if not answering or not world.driving or overlay.show_map:
		return
	var call: Array = layout.cb[call_index%layout.cb.size()]
	clear_cb()
	line("CB 19   %s   /   %s" % [call[0],call[4+option]])
	answering = false
	call_index += 1
	cb_timer = 8

func tick(dt: float):
	elapsed += dt
	move_traffic()
	move_deer(dt)
	update_weather(dt)
	update_cb(dt)

func toggle_map():
	overlay.show_map = not overlay.show_map
	overlay.queue_redraw()
