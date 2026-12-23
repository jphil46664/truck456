extends Node

const Chart = preload("res://atlas.gd")
var world: Node3D
var shelters: Array[AABB] = []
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
	for pattern in ["Roof","SlopingRoof*","Canopy","FuelCanopy"]:
		for roof in host.find_children(pattern,"MeshInstance3D",true,false):
			shelters.append(roof.global_transform * roof.get_aabb())
	layout = JSON.parse_string(FileAccess.get_file_as_string("res://area.json"))
	road_material = preload("res://assets/materials/ash.tres")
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

func build_traffic():
	for i in range(layout.traffic.size()):
		var lane: Array = layout.traffic[i]
		var body := CharacterBody3D.new()
		body.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
		world.add_child(body)
		world.collider(body,Vector3(1.95,1.4,4.23),Vector3(0,.72,0))
		body.add_child(preload("res://assets/props/RoadSedan.tscn").instantiate())
		var beam := SpotLight3D.new()
		body.add_child(beam)
		beam.position = Vector3(0,.67,-1.98)
		beam.rotation_degrees.x = -6
		beam.light_color = Color("#ffe4b2")
		beam.light_energy = 2.4
		beam.spot_angle = 33
		beam.spot_range = 29
		var from := Vector3(lane[0][0],0,lane[0][1])
		var to := Vector3(lane[1][0],0,lane[1][1])
		body.position = from.lerp(to,[.91,.31,.52,.45,.69][i%5])
		body.look_at(body.position+(to-from).normalized())
		cars.append({"body":body,"from":from,"to":to,"pace":float(lane[2])})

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

func sheltered(at: Vector3) -> bool:
	for roof in shelters:
		if roof.intersects_ray(at,Vector3.UP) != null: return true
	return false

func update_weather(dt: float):
	weather_timer -= dt
	if weather_timer<=0:
		set_weather((weather+1)%3)
	rain = move_toward(rain,[0.0,.48,1.0][weather],dt*.5)
	var env: Environment = world.get_node("Atmosphere").environment
	env.fog_density = lerpf(.0049,.017,rain)
	env.fog_light_color = Color("#24293b").lerp(Color("#353f51"),rain)
	road_material.roughness = lerpf(.89,.22,rain)
	road_material.albedo_color = Color("#393945").lerp(Color("#242734"),rain)
	var under_cover := rain > 0 and sheltered(world.truck.global_position if world.driving else world.walker.global_position)
	storm_audio.volume_db = lerpf(-60,-28 if under_cover else -19,rain)
	world.glass.visible = world.driving and not under_cover and rain > .005
	var flash := weather==2 and fposmod(elapsed,11.3)<.15
	env.ambient_light_energy = 1.7 if flash else lerpf(.72,.49,rain)
	overlay.rain = 0.0 if world.driving or under_cover else rain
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
