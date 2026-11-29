extends CharacterBody3D
# First-person player: on foot or inside a car.

const SPEED := 7.0
const JUMP_V := 6.5
const GRAVITY := 20.0

var yaw := 0.0
var pitch := 0.0
var cam: Camera3D
var shape: CollisionShape3D
var gun: MeshInstance3D
var flash: OmniLight3D
var car: Node3D = null
var fire_cd := 0.0
var spawn_pos := Vector3(26, 1.5, 26)

func _ready() -> void:
	add_to_group("player")
	collision_layer = 4
	collision_mask = 1 | 2 | 8
	shape = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.8
	shape.shape = cap
	shape.position.y = 0.9
	add_child(shape)
	cam = Camera3D.new()
	cam.position = Vector3(0, 1.6, 0)
	cam.fov = 80.0
	cam.current = true
	add_child(cam)
	gun = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.1, 0.14, 0.5)
	gun.mesh = bm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.12, 0.12, 0.14)
	gun.material_override = gm
	gun.position = Vector3(0.28, -0.25, -0.55)
	cam.add_child(gun)
	flash = OmniLight3D.new()
	flash.light_color = Color(1, 0.8, 0.4)
	flash.omni_range = 6.0
	flash.visible = false
	flash.position = Vector3(0.28, -0.2, -1.0)
	cam.add_child(flash)
	spawn_pos = global_position if is_inside_tree() else spawn_pos

func _physics_process(delta: float) -> void:
	var l: Vector2 = Ctl.consume_look()
	yaw -= l.x
	pitch = clamp(pitch - l.y, -1.4, 1.4)
	rotation.y = yaw
	cam.rotation.x = pitch

	if Ctl.consume_interact():
		_toggle_car()

	if car != null:
		global_position = car.global_position + Vector3(0, 1.0, 0)
		velocity = Vector3.ZERO
		gun.visible = false
		return
	gun.visible = true

	var m: Vector2 = Ctl.get_move()
	var dir: Vector3 = (global_transform.basis * Vector3(m.x, 0, m.y))
	velocity.x = dir.x * SPEED
	velocity.z = dir.z * SPEED
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif Ctl.consume_jump():
		velocity.y = JUMP_V
	move_and_slide()

	fire_cd -= delta
	flash.visible = false
	if Ctl.is_fire() and fire_cd <= 0.0:
		fire_cd = 0.14
		_shoot()
	gun.position.z = lerp(gun.position.z, -0.55, 0.3)

func _shoot() -> void:
	flash.visible = true
	gun.position.z = -0.45
	var from: Vector3 = cam.global_position
	var to: Vector3 = from + (-cam.global_transform.basis.z) * 120.0
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.exclude = [get_rid()]
	q.collision_mask = 1 | 2 | 8
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return
	var c: Object = hit["collider"]
	if c != null and c.has_method("take_damage"):
		c.call("take_damage", 25.0, true)

func _toggle_car() -> void:
	if car != null:
		var side: Vector3 = car.global_transform.basis.x * 2.6
		car.set("occupied", false)
		global_position = car.global_position + side + Vector3(0, 0.5, 0)
		car = null
		shape.disabled = false
		return
	var best: Node3D = null
	var bd := 5.0
	for n in get_tree().get_nodes_in_group("car"):
		var c3 := n as Node3D
		if c3 == null:
			continue
		var d: float = global_position.distance_to(c3.global_position)
		if d < bd and not bool(c3.get("occupied")):
			bd = d
			best = c3
	if best != null:
		car = best
		best.set("occupied", true)
		shape.disabled = true
		GS.event("enter_car")

func take_damage(d: float, _from_player: bool = false) -> void:
	GS.hp -= d
	GS.changed.emit()
	if GS.hp <= 0.0:
		GS.hp = 100.0
		GS.heat = 0.0
		GS.add_money(-int(GS.money * 0.1))
		if car != null:
			car.set("occupied", false)
			car = null
			shape.disabled = false
		global_position = spawn_pos
		velocity = Vector3.ZERO
