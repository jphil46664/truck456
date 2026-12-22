extends Node3D

const District = preload("res://district.gd")
var district: Node

var walker: CharacterBody3D
var truck: CharacterBody3D
var camera: Camera3D
var steering_wheel: Node3D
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
var pitch := -.235
var cluster: Node3D
@export_range(0.0,1.0) var film_strength := .55
var fuel := 64.0
var passenger := false
var delivered := false
var content: Dictionary
var status := ""
var status_time := 0.0
var points := {}
@export_range(4.0,28.0) var maximum_speed := 18.0
@export_range(0.002,0.06,0.001) var fuel_per_meter := 0.020
@export_range(1.0,4.0,.1) var interaction_radius := 2.7
@export var stop_reach := 44.0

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

func find_interactions():
	for point in get_tree().get_nodes_in_group("interaction_points"):
		points[String(point.name)] = point
	if points.has("passenger") and has_node("Hitchhiker"):
		$Hitchhiker.show()

func make_truck():
	truck = CharacterBody3D.new()
	truck.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	add_child(truck)
	truck.global_position = $StartTruck.global_position
	collider(truck, Vector3(2.48,2.93,6.27), Vector3(0,1.515,.49))
	var cab := preload("res://assets/props/FreightTruck.tscn").instantiate()
	truck.add_child(cab)
	cluster = cab.get_node("Cluster")
	steering_wheel = cab.get_node("SteeringWheel")
	for side in [-1, 1]:
		var beam := SpotLight3D.new()
		truck.add_child(beam)
		beam.position = Vector3(side*.79,1,-2.63)
		beam.rotation_degrees.x = -5
		beam.light_color = Color("#ffd6a2")
		beam.light_energy = 4
		beam.spot_range = 54
		beam.spot_angle = 33

func make_interface():
	var overlay := CanvasLayer.new()
	add_child(overlay)
	if film_strength > 0:
		var film := ColorRect.new()
		film.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var stock := ShaderMaterial.new()
		stock.shader = preload("res://film.gdshader")
		stock.set_shader_parameter("strength",film_strength)
		film.material = stock
		overlay.add_child(film)
		film.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud = Label.new()
	hud.position = Vector2(18,14)
	hud.add_theme_color_override("font_color",Color("#ffcf9f"))
	hud.add_theme_color_override("font_shadow_color",Color.BLACK)
	hud.add_theme_constant_override("shadow_offset_y",2)
	overlay.add_child(hud)
	prompt = Label.new()
	prompt.add_theme_font_size_override("font_size",14)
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
	find_interactions()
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
	camera.far = 375.0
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
	if not OS.has_feature("web") and DisplayServer.get_name() != "headless":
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
	var nearest := ""
	var radius := interaction_radius
	for id in points:
		if id == "passenger" and passenger:
			continue
		var distance: float = walker.global_position.distance_to(points[id].global_position)
		if distance < radius:
			nearest = id
			radius = distance
	return nearest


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
			pitch = -.235
		"fuel","town_fuel":
			fuel = 100
			notice("Tank topped up.")
		"diner":
			converse(content.diner,"Thanks","Back to the truck")
		"passenger":
			converse(content.passenger,"Hop in","Keep going",true)
		"depot":
			if truck.global_position.distance_to(points.depot.global_position)>stop_reach:
				notice("Bring the truck to the freight yard first.")
			else:
				delivered = true
				converse(content.depot,"Sign the receipt","Close")
		_:
			if points.has(nearby()) and points[nearby()].has_meta("answer"):
				converse(points[nearby()].get_meta("answer"),"Put it back","Close")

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
				$Hitchhiker/Person.hide()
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
			speed = move_toward(speed,maximum_speed if held(KEY_W) else -4,5.5*dt)
		else:
			speed = move_toward(speed,0,.7*dt)
		if active and absf(speed)>.12:
			truck.rotate_y((held(KEY_A)-held(KEY_D))*clampf(speed*.14,-.8,1.15)*dt)
		var wheel_angle := (held(KEY_D)-held(KEY_A))*-.6 if active else 0.0
		steering_wheel.rotation.z = lerpf(steering_wheel.rotation.z,wheel_angle,minf(1,dt*8))
		truck.velocity = -truck.basis.z*speed
		if truck.move_and_slide():
			speed = 0
		fuel = maxf(0,fuel-absf(speed)*dt*fuel_per_meter)
		camera.position = truck.to_global(Vector3(-.47,2.046,.137))
		cluster.get_node("Speed").rotation_degrees.z = 130 - absf(speed)*2.237*260/80
		cluster.get_node("RPM").rotation_degrees.z = 130 - (7 + fmod(absf(speed),6.0)*3)*6.5
		cluster.get_node("Fuel").rotation_degrees.z = 130 - fuel*2.6
		cluster.get_node("Tuner").position.x = .479 + (station-1)*.04
		cluster.get_node("Tuner").visible = not muted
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
	var action: String = {"truck":"Enter truck","fuel":"Refuel","town_fuel":"Refuel","diner":"Talk to attendant","passenger":"Offer a ride","depot":"Deliver cargo"}.get(nearby(),"")
	var hint := "W/S throttle & reverse   ·   A/D steer   ·   SPACE brake   ·   E exit   ·   M map" if driving else "WASD walk   ·   SHIFT run   ·   F flashlight   ·   M map"
	if action == "" and points.has(nearby()):
		action = "Inspect"
	if driving and absf(speed) > 1:
		hint = ""
	if action != "":
		hint = "E   " + action
	prompt.text = ("%s\n" % status if status_time>0 else "") + (hint if active else "Click to resume   ·   Esc releases mouse")
