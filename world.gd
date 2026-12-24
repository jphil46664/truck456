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
var presets := HBoxContainer.new()
var locals_by_id := {}
var speaker: Node3D
var glass: MeshInstance3D
const TRACKS = [preload("res://assets/audio/velvet.ogg"),preload("res://assets/audio/spurs.ogg"),preload("res://assets/audio/drift.ogg")]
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
	glass = cab.get_node("RainOnGlass")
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
	overlay.add_child(presets)
	presets.position = Vector2(484,395)
	for i in 3:
		var key := Button.new()
		key.text = content.stations[i]
		key.custom_minimum_size = Vector2(147,46)
		key.add_theme_color_override("font_color",Color("ffcf93"))
		key.pressed.connect(select_preset.bind(i))
		presets.add_child(key)
	presets.hide()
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
	dialogue.offset_left = -303
	dialogue.offset_right = 303
	dialogue.offset_top = 46
	dialogue.offset_bottom = 46
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color("101a20f7")
	frame.border_color = Color("ce7951")
	frame.border_width_top = 3
	frame.set_content_margin_all(12)
	dialogue.add_theme_stylebox_override("panel",frame)
	dialogue.add_theme_color_override("font_color",Color("ffdaa7"))
	dialogue.hide()
	var reticle := Label.new()
	overlay.add_child(reticle)
	reticle.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	reticle.text = "·"
	reticle.modulate.a = .65

func make_radio():
	radio = AudioStreamPlayer.new()
	radio.volume_db = -13
	add_child(radio)
	tune()

func tune():
	var song: AudioStreamOggVorbis = TRACKS[station]
	song.loop = true
	radio.stream = song
	if not muted:
		radio.play(fposmod(Time.get_ticks_msec()*.001,song.get_length()))

func show_presets(open: bool):
	for i in presets.get_child_count():
		presets.get_child(i).text = ("● " if i == station and not muted else "") + content.stations[i]
	presets.visible = open
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED

func select_preset(index: int):
	station = index
	muted = false
	tune()
	show_presets(false)

func aiming_at_radio() -> bool:
	var ray := -camera.global_basis.z
	var normal := cluster.global_basis.z
	if normal.dot(ray) > -.1: return false
	var distance := normal.dot(cluster.global_position-camera.global_position)/normal.dot(ray)
	var hit := cluster.to_local(camera.global_position+ray*distance)
	return distance > 0 and absf(hit.x-.485)<.144 and absf(hit.y)<.107

func _ready():
	content = JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))
	find_interactions()
	for person in get_tree().get_nodes_in_group("locals"):
		var id := String(person.name)
		if id == "NightCook": id = "diner"
		if content.locals.has(id):
			locals_by_id[id] = person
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
	status = "Deliver to Port Alder. Moonlight Diner is the first turnout on the right."
	status_time = 9
	if not OS.has_feature("web") and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent):
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not dialogue.visible:
		yaw = clampf(yaw-event.relative.x*.0024,-1.45,1.45) if driving else yaw-event.relative.x*.0024
		pitch = clampf(pitch-event.relative.y*.0024,-1.05,1.05)
	if event is InputEventMouseButton and event.pressed and not dialogue.visible and not presets.visible:
		if driving and not district.overlay.show_map and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and event.button_index == MOUSE_BUTTON_LEFT and aiming_at_radio():
			show_presets(true)
			return
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventKey and event.pressed and not event.echo:
		if presets.visible and event.physical_keycode in [KEY_ESCAPE,KEY_R,KEY_M]:
			show_presets(false)
			return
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
				if driving and not district.overlay.show_map: show_presets(true)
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
		if id == "diner" and walker.global_position.distance_to(points[id].global_position) > 1.18:
			continue
		if id == "DinerNewspaper":
			var paper: Vector3 = points[id].global_position
			if -camera.global_basis.z.dot(camera.global_position.direction_to(paper)) < .72:
				continue
		if id == "passenger" and passenger:
			continue
		var distance: float = walker.global_position.distance_to(points[id].global_position)
		if distance < radius:
			nearest = id
			radius = distance
	# At shared tables, let the center dot choose between diners and the newspaper.
	var best_aim := .954
	if nearest == "DinerNewspaper":
		var paper_dir := camera.global_position.direction_to(points[nearest].global_position)
		best_aim = maxf(best_aim,-camera.global_basis.z.dot(paper_dir))
	var guest := ""
	for id in locals_by_id:
		var person: Node3D = locals_by_id[id]
		var distance := walker.global_position.distance_to(person.global_position)
		if person.get("seated"):
			if distance > interaction_radius: continue
			var face := person.global_position + Vector3.UP*1.56
			var aim := -camera.global_basis.z.dot(camera.global_position.direction_to(face))
			if aim > best_aim:
				var ray := PhysicsRayQueryParameters3D.create(camera.global_position,face)
				ray.exclude = [walker.get_rid()]
				var hit := get_world_3d().direct_space_state.intersect_ray(ray)
				if hit.is_empty() or person.is_ancestor_of(hit.collider):
					best_aim = aim
					guest = id
			continue
		if distance < minf(radius,2.4):
			var delta := person.global_position-camera.global_position
			if -camera.global_basis.z.dot(Vector3(delta.x,0,delta.z).normalized()) > .42:
				nearest = id
				radius = distance
	return guest if guest != "" else nearest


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
	var target := nearby()
	if locals_by_id.has(target):
		local_chat(target)
		return
	match target:
		"truck":
			walker.collision_layer = 0
			driving = true
			yaw = 0
			pitch = -.235
		"fuel","town_fuel":
			fuel = 100
			notice("Tank topped up.")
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

func local_chat(id: String, branch := 0):
	if dialogue.visible: close_dialogue()
	speaker = locals_by_id[id]
	speaker.set("talking",true)
	var lines: Array = content.locals[id]
	var stack := VBoxContainer.new()
	dialogue.add_child(stack)
	var line := Label.new()
	line.add_theme_color_override("font_color",Color("ffdaa7"))
	line.text = lines[0]+"   /   "+(lines[1] if branch == 0 else lines[branch][1])
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(line)
	for i in range(2,lines.size()):
		if branch == i: continue
		var option := Button.new()
		option.text = lines[i][0]
		option.pressed.connect(local_chat.bind(id,i))
		stack.add_child(option)
	var leave := Button.new()
	leave.text = "See you around."
	leave.pressed.connect(close_dialogue)
	stack.add_child(leave)
	dialogue.show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func close_dialogue():
	if speaker:
		speaker.set("talking",false)
		speaker = null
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
	var active := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or presets.visible
	district.tick(dt)
	if glass.visible:
		var wet := glass.get_active_material(0) as ShaderMaterial
		wet.set_shader_parameter("rainfall",district.rain)
		wet.set_shader_parameter("airflow",absf(speed)/maximum_speed)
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
	var focus := nearby()
	var action: String = {"truck":"Enter truck","fuel":"Refuel","town_fuel":"Refuel","diner":"Talk to attendant","passenger":"Offer a ride","depot":"Deliver cargo"}.get(focus,"")
	var hint := "W/S throttle & reverse   ·   A/D steer   ·   SPACE brake   ·   E exit   ·   M map   ·   R radio" if driving else "WASD walk   ·   SHIFT run   ·   F flashlight   ·   M map"
	if action == "" and points.has(focus):
		action = "Inspect"
	if driving and absf(speed) > 1:
		hint = ""
	if locals_by_id.has(focus): action = "Talk to "+content.locals[focus][0]
	if driving and not district.overlay.show_map and aiming_at_radio(): hint = "Click radio for presets"
	if action != "":
		hint = "E   " + action
	prompt.visible = not presets.visible and not dialogue.visible
	prompt.text = ("%s\n" % status if status_time>0 else "") + (hint if active else "Click to resume   ·   Esc releases mouse")
