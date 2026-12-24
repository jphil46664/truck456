extends SceneTree

var failures := 0

func _initialize():
	call_deferred("run")

func check(condition: bool, subject: String):
	if not condition:
		push_error("Check failed: " + subject)
		failures += 1

func run():
	var scene := load("res://world.tscn") as PackedScene
	if scene == null:
		quit(1)
		return
	var world := scene.instantiate()
	root.add_child(world)
	await physics_frame
	var district: Node = world.district
	check(district.layout.roads.size() == 8, "eight map roads")
	check(district.layout.places.size() == 7, "seven places")
	for name in ["PineTurnout","StarDiner","MeadowFarm","AlderCrossing","Sawmill","Reservoir","PortAlder"]:
		check(world.has_node(name), "editable area " + name)
	var network := world.get_node("RoadNetwork")
	check(network.has_node("PineHighway/Asphalt"), "Pine Highway is an editable mesh")
	check(network.has_node("ReservoirTrack/Asphalt"), "reservoir road is an editable mesh")
	check(not network.has_node("PineHighway/Post"), "Pine sign does not share the road origin")
	check(not network.has_node("ReservoirTrack/Post"), "reservoir sign does not share the road origin")
	check(network.get_node("PineHighwaySign/Post").global_position.x > 4.1, "Pine sign is on the shoulder")
	check(network.get_node("ReservoirTrackSign/Post").global_position.x > -655.9, "reservoir sign is on the shoulder")
	check(not world.get_node("RoadLayoutPreview").current, "editor camera stays inactive in game")
	check(world.truck.has_node("FreightTruck/Coachwork"), "truck uses imported coachwork")
	check(world.truck.has_node("FreightTruck/Cluster/Speed/Needle"), "analog speedometer")
	check(world.has_node("StarDiner/NightCook"), "staffed diner")
	var trees := 0
	for stand in world.get_node("FirBelt").get_children():
		trees += stand.multimesh.instance_count
	check(trees > 5000, "district tree stands")
	check(world.locals_by_id.size() == 12, "twelve people with conversations")
	for person in world.locals_by_id.values():
		check(person.has_node("WorkingArm/Forearm"), "jointed elbow for "+str(person.name))
	for i in 3:
		world.show_presets(true)
		world.presets.get_child(i).pressed.emit()
		check(world.station == i and world.radio.stream == world.TRACKS[i], "station button %d" % i)
		check(world.radio.stream.get_length() > 59 and world.radio.stream.loop, "looping music")
		check(not world.presets.visible, "return to cab")
	check(world.truck.has_node("FreightTruck/MirrorBrackets/SteelSockets"), "mirror mounts")
	check(world.has_node("StarDiner/Parking/ParkedFreight/Collider"), "parked truck has collision")
	var origin: Vector3 = district.cars[0].body.position
	for i in range(5):
		await physics_frame
	check(origin.distance_to(district.cars[0].body.position) > .05, "moving traffic")
	district.toggle_map()
	check(district.overlay.show_map, "paper map open")
	district.toggle_map()
	district.cb_timer = 0
	district.update_cb(.02)
	check(district.answering, "incoming CB")
	district.answer(1)
	check(district.call_index == 1, "CB response")
	district.set_weather(2)
	district.update_weather(1.0)
	check(district.rain > .4, "storm")
	check(district.sheltered(Vector3(22,0,-351)), "dry diner")
	check(not district.sheltered(Vector3(1.85,0,0)), "exposed highway")
	check(world.glass.visible and district.overlay.rain == 0, "rain only on windshield while driving")
	world.truck.position = Vector3(1.85,0,-647)
	district.move_deer(.02)
	check(is_instance_valid(district.deer), "wildlife spawns")
	world.truck.position = Vector3(1.85,0,0)
	world.interact()
	check(not world.driving, "climb out")
	if not world.driving:
		world.interact()
		check(world.driving, "climb back in")
		world.interact()
		world.fuel = 15
		world.walker.global_position = world.points.fuel.global_position
		world.interact()
		check(world.fuel == 100, "diesel pump refuels")
		world.walker.global_position = world.points.diner.global_position
		world.interact()
		check(world.dialogue.visible, "diner dialogue")
		world.dialogue.get_child(0).get_child(1).pressed.emit()
		check(world.dialogue.get_child(0).get_child(0).text.contains(world.content.locals.diner[2][1]), "counter reply")
		world.close_dialogue()
		for id in world.locals_by_id:
			world.local_chat(id)
			world.dialogue.get_child(0).get_child(2).pressed.emit()
			check(world.dialogue.get_child(0).get_child(0).text.contains(world.content.locals[id][3][1]), "second choice for "+str(id))
			world.close_dialogue()
		for id in ["Mara","Ed","Wes","June"]:
			var diner: Node3D = world.locals_by_id[id]
			var table := diner.global_position
			world.walker.position = Vector3(table.x,0,-349.37 if table.z > -350 else -350.63)
			world.camera.position = world.walker.position + Vector3.UP*1.61
			world.camera.look_at(table + Vector3.UP*1.56)
			check(world.nearby() == id,"aim from aisle at "+id)
			world.interact()
			check(world.speaker == diner,"talk to "+id)
			world.close_dialogue()
		world.walker.position = Vector3(24.4,0,-344.3)
		var hinge := world.get_node("StarDiner/Diner/EntryHinge")
		world.camera.position = world.walker.position + Vector3.UP*1.61
		hinge._physics_process(.4)
		check(hinge.rotation.y < -1.5, "automatic red door opens")
		check(not world.walker.test_move(world.walker.global_transform,Vector3(0,0,-5.7)), "player fits through the diner entrance")
		world.walker.position.x = 22
		check(world.walker.test_move(world.walker.global_transform,Vector3(0,0,-3)), "windows block movement")
		world.walker.position = Vector3(20.5,0,-350.74)
		world.camera.position = world.walker.position + Vector3.UP*1.61
		world.camera.look_at(world.points.DinerNewspaper.global_position)
		check(world.nearby() == "DinerNewspaper", "inspect the newspaper between conversations")
		world.walker.global_position = world.points.passenger.global_position
		world.interact()
		if world.dialogue.get_child_count() > 0:
			world.dialogue.get_child(0).get_child(1).pressed.emit()
		check(world.passenger and not world.get_node("Hitchhiker/Person").visible, "passenger pickup")
		world.walker.global_position = world.points.depot.global_position
		world.interact()
		check(not world.delivered, "depot requires nearby truck")
		world.truck.position = Vector3(17,0,-2018)
		world.interact()
		check(world.delivered, "cargo delivery")
		world.close_dialogue()
		world.walker.global_position = world.points.MillLedger.global_position
		world.interact()
		check(world.dialogue.visible, "environment inspection")
	world.queue_free()
	await process_frame
	await process_frame
	print("District smoke test: %d failure(s)" % failures)
	quit(failures)
