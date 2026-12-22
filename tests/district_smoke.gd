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
		world.close_dialogue()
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
