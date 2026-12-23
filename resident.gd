extends Node3D
@export var seated := false
@export_range(0.0, 5.0) var sway_degrees := 1.6
@export_enum("Idle", "Wipe", "Phone", "Check list", "Drink", "Repair") var activity := 0
@onready var rest := transform
@onready var phase := global_position.x * 2.7 + global_position.z
@onready var hand := get_node_or_null("WorkingArm") as Node3D
@onready var head := get_node_or_null("Portrait") as Node3D
@onready var forearm := get_node_or_null("Forearm") as Node3D
var talking := false
var item: Node3D

func _ready():
	add_to_group("locals")
	if not hand or not forearm: return
	forearm.reparent(hand)
	if name != "Person":
		var body := StaticBody3D.new()
		var hit := CollisionShape3D.new()
		var capsule := CapsuleShape3D.new()
		capsule.height = 1.68
		capsule.radius = .25
		hit.shape = capsule
		hit.position.y = .84
		body.add_child(hit)
		add_child(body)
	var props := ["","Cloth","Receiver","Clipboard","Mug","Spanner"]
	if activity:
		item = (load("res://assets/props/"+props[activity]+".tscn") as PackedScene).instantiate() as Node3D
		forearm.add_child(item)
		item.position = Vector3(.097,-.055,.281)
		if activity == 4: item.position.y -= .06
		if activity == 1: item.position.y -= .045

func _process(delta: float) -> void:
	var eye := get_viewport().get_camera_3d()
	if not eye or eye.global_position.distance_squared_to(global_position) > 1600 or not hand or not forearm:
		return
	phase += delta
	transform = rest.rotated_local(Vector3.UP, deg_to_rad(sway_degrees) * sin(phase * .73))
	var target := Vector3.ZERO
	var elbow := 0.0
	var tilt := 0.0
	var glance := .22*sin(phase*.6)
	match activity:
		1:
			target = Vector3(-.25,.36*sin(phase*3.1),0)
			tilt = .32
		2:
			target = Vector3(-1.36,.06,.01)
			elbow = -1.27
		3:
			target = Vector3(-.12,.31,.05)
			elbow = -.58
			tilt = .37
		4:
			var lift := pow(maxf(0,sin(phase*.85)),4)
			target = Vector3(-.18-.96*lift,.36,0)
			elbow = -.22-.88*lift
		5:
			target = Vector3(.09,.15+.24*sin(phase*4),.08)
			tilt = .41
	if seated:
		target.x = minf(target.x, -.38)
		tilt = .19 + .085*sin(phase)
	if talking:
		if activity == 4:
			target = Vector3(-.41,.2,0)
			elbow = -.18
		var dir := to_local(eye.global_position)
		glance = clampf(atan2(dir.x,dir.z),-1.15,1.15)
		tilt = .045*sin(phase*4)
	hand.rotation = hand.rotation.lerp(target,minf(1,delta*8))
	forearm.rotation.x = lerpf(forearm.rotation.x,elbow,minf(1,delta*8))
	if item:
		item.rotation.x = -hand.rotation.x - forearm.rotation.x
		if activity == 3: item.rotation.x += .46
	head.rotation = head.rotation.lerp(Vector3(tilt,glance,0),minf(1,delta*6))
	$FreeArm.rotation.x = -.35 if activity == 1 else (-.38 if seated else .23+.03*sin(phase))
