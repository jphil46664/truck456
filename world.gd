extends Node3D

const District = preload("res://district.gd")
var district: Node

var walker: CharacterBody3D
var truck: CharacterBody3D
var camera: Camera3D
var lamp: SpotLight3D
var hud: Label
var prompt: Label
var dialogue: PanelContainer
var radio: AudioStreamPlayer
var station := 0
var muted := false
var driving := true
var speed := 0.0
var yaw := 0.0
var pitch := 0.0
var fuel := 64.0
var passenger := false
var delivered := false
var content: Dictionary
var status := ""
var status_time := 0.0
var points := {}
var rng := RandomNumberGenerator.new()

func block(parent: Node3D, at: Vector3, size: Vector3, color: Color, solid := false, emission := false) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = size
	mesh.mesh = shape
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	if emission:
		mat.emission_enabled = true
		mat.emission = color
	mesh.material_override = mat
	parent.add_child(mesh)
	mesh.position = at
	if solid:
		var body := StaticBody3D.new()
		mesh.add_child(body)
		collider(body, size, Vector3.ZERO)
	return mesh

func collider(body: Node3D, size: Vector3, offset: Vector3):
	var hit := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	hit.shape = shape
	body.add_child(hit)
	hit.position = offset

func signboard(at: Vector3, words: String, angle := 0.0):
	var sign_text := Label3D.new()
	sign_text.text = words
	sign_text.font_size = 60
	sign_text.pixel_size = 0.009
	sign_text.modulate = Color("#ffc18c")
	sign_text.outline_size = 12
	add_child(sign_text)
	sign_text.position = at
	sign_text.rotation.y = angle

func light_at(at: Vector3, color: Color, energy: float, reach: float):
	var bulb := OmniLight3D.new()
	bulb.light_color = color
	bulb.light_energy = energy
	bulb.omni_range = reach
	add_child(bulb)
	bulb.position = at

func building(x: float, z: float, kind: String, title: String):
	var wall := Color("#6a5751")
	var roof := Color("#372c38")
	block(self, Vector3(x, 0.03, z), Vector3(14, 0.12, 12), Color("#796860"))
	block(self, Vector3(x, 3.2, z), Vector3(14.5, 0.48, 12.5), roof, true)
	block(self, Vector3(x, 1.5, z-6), Vector3(14, 3, 0.22), wall, true)
	for side in [-1, 1]:
		block(self, Vector3(x+7*side, 1.5, z), Vector3(.2, 3, 12), wall, true)
		block(self, Vector3(x+4*side, 1.5, z+6), Vector3(6, 3, .2), wall, true)
		block(self, Vector3(x+4*side, 1.7, z+6.13), Vector3(3.2, 1.32, .13), Color("#f3ab72"), false, true)
	block(self, Vector3(x, 2.65, z+6), Vector3(2, 1, .2), wall, true)
	signboard(Vector3(x, 3.55, z+6.3), title)
	light_at(Vector3(x, 2.65, z), Color("#ffb276"), 2.2, 14)
	light_at(Vector3(x, 2.9, z+6.4), Color("#ffa568"), 1.7, 12)
	for i in range(-3, 4):
		block(self, Vector3(x+i*1.9, .92, z-3.1), Vector3(1.7, 1.75, 1.4), Color("#372a32"), true)
		block(self, Vector3(x+i*1.9, 1.79, z-3.1), Vector3(1.75, .12, 1.48), Color("#a46350"))
	points[kind] = Vector3(x, 1.25, z-1.6)
	signboard(Vector3(x, 2.5, z-2.8), "COUNTER" if kind == "diner" else "DISPATCH")

func person(at: Vector3):
	block(self, at+Vector3(0, .85, 0), Vector3(.49, .64, .29), Color("#a1513e"), true)
	block(self, at+Vector3(0, 1.35, 0), Vector3(.29, .33, .29), Color("#d49b74"))
	block(self, at+Vector3(0, 1.53, 0), Vector3(.37, .1, .36), Color("#271f29"))
	for side in [-1, 1]:
		block(self, at+Vector3(side*.14, .3, 0), Vector3(.18, .57, .22), Color("#34394e"))

func build_route():
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#24213c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#9b9abc")
	env.ambient_light_energy = .65
	env.fog_enabled = true
	env.fog_light_color = Color("#493348")
	env.fog_density = .008
	var atmosphere := WorldEnvironment.new()
	atmosphere.name = "Atmosphere"
	atmosphere.environment = env
	add_child(atmosphere)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-21, -48, 0)
	moon.light_color = Color("#bbb2ed")
	moon.light_energy = .55
	moon.shadow_enabled = true
	add_child(moon)
	block(self, Vector3(0, -.54, -180), Vector3(320, 1, 440), Color("#252822"), true)
	building(16, -78, "diner", "STAR DINER")
	building(16, -315, "depot", "PORT ALDER FREIGHT")
	var pump := Vector3(9, 0, -64)
	block(self, pump+Vector3(0,.66,0), Vector3(.85,1.3,.51), Color("#9b4036"), true)
	block(self, pump+Vector3(0,1.1,.263), Vector3(.63,.24,.03), Color("#f7cd8b"), false, true)
	light_at(pump+Vector3(0,2,0), Color("#ff8570"), 1.6, 9)
	points["fuel"] = pump + Vector3(0,.9,.55)
	signboard(pump+Vector3(0,1.68,.3), "DIESEL")
	points["passenger"] = Vector3(5.5,1,-178)
	person(Vector3(5.5,0,-178))
	signboard(Vector3(4.7, 2.8, -54), "DINER >")
	signboard(Vector3(4.7, 2.8, -291), "FREIGHT >")
	rng.seed = 1986
	for i in range(170):
		var z := rng.randf_range(-368, 12)
		var x := rng.randf_range(8, 64) * (-1 if i%2 else 1)
		if x < 0 and z > -281 and z < -97:
			continue
		if x > 0 and ((z > -89 and z < -50) or (z > -330 and z < -284) or abs(z+178)<7):
			continue
		var h := rng.randf_range(3, 9)
		block(self, Vector3(x,h*.22,z), Vector3(.46,h*.44,.46), Color("#312527"), abs(x)<17)
		for j in range(3):
			var crown := MeshInstance3D.new()
			var cone := CylinderMesh.new()
			cone.top_radius = .02
			cone.bottom_radius = h*(.27-j*.052)
			cone.height = h*.54
			cone.radial_segments = 5
			crown.mesh = cone
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color("#252d2f").lightened(j*.025)
			crown.material_override = mat
			add_child(crown)
			crown.position = Vector3(x,h*(.45+j*.16),z)
	for z in [19.0,-366.0]:
		block(self,Vector3(0,.45,z),Vector3(9,.9,.4),Color("#8b6656"),true)

func make_truck():
	truck = CharacterBody3D.new()
	truck.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	add_child(truck)
	truck.position = Vector3(1.85, 0, 0)
	collider(truck, Vector3(2.3,2.1,5.3), Vector3(0,1.1,.8))
	var paint := Color("#8e4333")
	block(truck,Vector3(0,.63,.1),Vector3(2.25,.62,5.5),paint)
	block(truck,Vector3(0,1.13,-1.7),Vector3(2.21,.55,1.24),paint)
	block(truck,Vector3(0,2.64,-.25),Vector3(2.26,.19,2.08),paint)
	block(truck,Vector3(0,1.66,.48),Vector3(2.25,1.9,.14),paint)
	block(truck,Vector3(0,1.83,2.12),Vector3(2.24,2.3,2.72),Color("#686265"))
	block(truck,Vector3(0,1.58,-.99),Vector3(2.23,.31,.54),Color("#332526"))
	for side in [-1, 1]:
		block(truck,Vector3(side*1.07,2.12,-.87),Vector3(.14,1.05,.17),paint)
		block(truck,Vector3(side*1.06,1.32,-.24),Vector3(.14,.45,1.43),paint)
		block(truck,Vector3(side*.8,.99,-2.36),Vector3(.37,.2,.08),Color("#fff0c1"),false,true)
		for z in [-1.4,1.92]:
			block(truck,Vector3(side*1.09,.39,z),Vector3(.35,.76,.76),Color("#1a1920"))
		var beam := SpotLight3D.new()
		truck.add_child(beam)
		beam.position = Vector3(side*.79,1,-2.45)
		beam.rotation_degrees.x = -5
		beam.light_color = Color("#ffd6a2")
		beam.light_energy = 4
		beam.spot_range = 44
		beam.spot_angle = 33
	for i in range(12):
		block(truck,Vector3(-.9+i*.16,1.59,-.712),Vector3(.12,.06,.02),Color("#884832"))
	block(truck,Vector3(.57,1.73,-.686),Vector3(.66,.21,.06),Color("#171821"))
	block(truck,Vector3(.57,1.75,-.647),Vector3(.35,.076,.02),Color("#56a783"),false,true)
	for j in range(6):
		block(truck,Vector3(.34+j*.085,1.677,-.647),Vector3(.06,.027,.02),Color("#b67554"))
	for i in range(8):
		block(truck,Vector3(-.69+i*.09,1.76,-.77),Vector3(.044,.045,.02),Color("#e4a857"),false,true)

func make_interface():
	var overlay := CanvasLayer.new()
	add_child(overlay)
	hud = Label.new()
	hud.position = Vector2(18,14)
	hud.add_theme_color_override("font_color",Color("#ffcf9f"))
	hud.add_theme_color_override("font_shadow_color",Color.BLACK)
	hud.add_theme_constant_override("shadow_offset_y",2)
	overlay.add_child(hud)
	prompt = Label.new()
	overlay.add_child(prompt)
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.offset_left = -370
	prompt.offset_right = 370
	prompt.offset_top = -76
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_color_override("font_shadow_color",Color.BLACK)
	prompt.add_theme_constant_override("shadow_offset_y",2)
	dialogue = PanelContainer.new()
	overlay.add_child(dialogue)
	dialogue.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	dialogue.offset_left = -220
	dialogue.offset_right = 220
	dialogue.hide()
	var reticle := Label.new()
	overlay.add_child(reticle)
	reticle.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	reticle.text = "·"
	reticle.modulate.a = .65

func make_radio():
	radio = AudioStreamPlayer.new()
	radio.volume_db = -25
	add_child(radio)
	tune()

func tune():
	var song := AudioStreamWAV.new()
	var rate := 16000
	var seconds := 8
	var samples := PackedByteArray()
	samples.resize(rate*seconds*2)
	var grooves := [[110.0,130.81,164.81,98.0],[98.0,146.83,123.47,110.0],[82.41,110.0,130.81,73.42]]
	var root: Array = grooves[station]
	for i in range(rate*seconds):
		var t := float(i)/rate
		var freq: float = root[int(t/2)]
		var pulse := exp(-fmod(t,.5 if station != 2 else 1.0)*5)
		var chord := sin(TAU*freq*t)*.38 + sin(TAU*freq*1.5*t)*.17
		var melody := sin(TAU*freq*(2.0 if int(t*4)%3==0 else 3.0)*t)*pulse*.18
		var fade := minf(1, minf(t,8-t)*15)
		samples.encode_s16(i*2,int((chord*pulse+melody)*fade*26000))
	song.data = samples
	song.mix_rate = rate
	song.format = AudioStreamWAV.FORMAT_16_BITS
	song.loop_mode = AudioStreamWAV.LOOP_FORWARD
	song.loop_end = rate*seconds
	radio.stream = song
	if not muted:
		radio.play()

func _ready():
	content = JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))
	build_route()
	make_truck()
	walker = CharacterBody3D.new()
	walker.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	add_child(walker)
	collider(walker,Vector3(.58,1.67,.58),Vector3(0,.84,0))
	walker.position = Vector3(5,0,0)
	walker.collision_layer = 0
	camera = Camera3D.new()
	camera.fov = 77
	camera.near = .055
	add_child(camera)
	camera.current = true
	lamp = SpotLight3D.new()
	camera.add_child(lamp)
	lamp.spot_range = 18
	lamp.spot_angle = 33
	lamp.light_energy = 2.8
	lamp.hide()
	make_interface()
	make_radio()
	district = District.new()
	add_child(district)
	district.setup(self)
	status = "Deliver to Port Alder. Star Diner is the first turnout on the right."
	status_time = 9
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent):
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not dialogue.visible:
		yaw = clampf(yaw-event.relative.x*.0024,-1.45,1.45) if driving else yaw-event.relative.x*.0024
		pitch = clampf(pitch-event.relative.y*.0024,-1.05,1.05)
	if event is InputEventMouseButton and event.pressed and not dialogue.visible:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE:
				if dialogue.visible:
					close_dialogue()
				else:
					Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			KEY_E:
				if not dialogue.visible and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
					interact()
			KEY_F:
				lamp.visible = not lamp.visible
			KEY_R:
				station = (station+1)%3
				tune()
			KEY_M:
				if not dialogue.visible:
					district.toggle_map()
			KEY_1:
				district.answer(0)
			KEY_2:
				district.answer(1)
			KEY_T:
				district.set_weather((district.weather+1)%3)
			KEY_V:
				muted = not muted
				if muted:
					radio.stop()
				else:
					radio.play()

func nearby() -> String:
	if driving:
		return ""
	if walker.position.distance_to(truck.position) < 3.4:
		return "truck"
	for id in points:
		if id == "passenger" and passenger:
			continue
		if walker.position.distance_to(points[id]) < 2.7:
			return id
	return ""

func notice(words: String):
	status = words
	status_time = 5

func interact():
	if driving:
		if absf(speed)>0.5:
			notice("Stop the truck before getting out.")
			return
		var hit: CollisionShape3D = walker.get_child(0)
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = hit.shape
		query.exclude = [walker.get_rid(), truck.get_rid()]
		for side in [-1,1]:
			var target: Vector3 = truck.position+truck.basis.x*2*side
			query.transform = Transform3D(Basis.IDENTITY,target+hit.position)
			if get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():
				walker.position = target
				walker.collision_layer = 1
				yaw += truck.rotation.y
				driving = false
				return
		notice("No room to open the door here.")
		return
	match nearby():
		"truck":
			walker.collision_layer = 0
			driving = true
			yaw = 0
			pitch = 0
		"fuel":
			fuel = 100
			notice("Tank topped up.")
		"diner":
			converse(content.diner,"Thanks","Back to the truck")
		"passenger":
			converse(content.passenger,"Hop in","Keep going",true)
		"depot":
			if truck.position.distance_to(points.depot)>36:
				notice("Bring the truck to the freight yard first.")
			else:
				delivered = true
				converse(content.depot,"Sign the receipt","Close")

func close_dialogue():
	dialogue.hide()
	for child in dialogue.get_children():
		dialogue.remove_child(child)
		child.queue_free()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func converse(words: String, accept: String, decline: String, pickup := false):
	var stack := VBoxContainer.new()
	dialogue.add_child(stack)
	var line := Label.new()
	line.text = words
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(line)
	for text in [accept,decline]:
		var button := Button.new()
		button.text = text
		stack.add_child(button)
		button.pressed.connect(func():
			if pickup and text == accept:
				passenger = true
				notice("Passenger aboard.")
			close_dialogue())
	dialogue.show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func held(key: int) -> float:
	return float(Input.is_physical_key_pressed(key))

func _physics_process(dt: float):
	status_time -= dt
	var active := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	district.tick(dt)
	if driving:
		if active and held(KEY_SPACE):
			speed = move_toward(speed,0,lerpf(16,9,district.rain)*dt)
		elif active and (held(KEY_W) or held(KEY_S)) and fuel>0:
			speed = move_toward(speed,18 if held(KEY_W) else -4,5.5*dt)
		else:
			speed = move_toward(speed,0,.7*dt)
		if active and absf(speed)>.12:
			truck.rotate_y((held(KEY_A)-held(KEY_D))*clampf(speed*.14,-.8,1.15)*dt)
		truck.velocity = -truck.basis.z*speed
		if truck.move_and_slide():
			speed = 0
		fuel = maxf(0,fuel-absf(speed)*dt*.045)
		camera.position = truck.to_global(Vector3(-.47,2.1,-.08))
		camera.rotation = Vector3(pitch,truck.rotation.y+yaw,0)
	else:
		walker.rotation.y = yaw
		var movement := Vector3.ZERO
		if active:
			movement = Vector3(held(KEY_D)-held(KEY_A),0,held(KEY_S)-held(KEY_W)).normalized()
		walker.velocity = walker.basis*movement*(6.1 if held(KEY_SHIFT) else 3.7)
		walker.move_and_slide()
		camera.position = walker.position+Vector3(0,1.61,0)
		camera.rotation = Vector3(pitch,yaw,0)
	hud.text = "NIGHT HAUL   /   %s   /   FUEL %d%%\n%s%s" % [
		("%d mph" % roundi(absf(speed)*2.237)) if driving else "ON FOOT",roundi(fuel),
		"RADIO OFF" if muted else content.stations[station], "   •   DELIVERED" if delivered else ""]
	var action: String = {"truck":"Enter truck","fuel":"Refuel","diner":"Talk to attendant","passenger":"Offer a ride","depot":"Deliver cargo"}.get(nearby(),"")
	var hint := "W/S throttle & reverse   ·   A/D steer   ·   SPACE brake   ·   E exit   ·   M map" if driving else "WASD walk   ·   SHIFT run   ·   F flashlight   ·   M map"
	if action != "":
		hint = "E   " + action
	prompt.text = ("%s\n" % status if status_time>0 else "") + (hint if active else "Click to resume   ·   Esc releases mouse")
