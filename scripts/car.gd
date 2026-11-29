extends CharacterBody3D
# Simple arcade car. Steering/throttle come from Ctl while a player is inside.

const MAX_SPEED := 26.0
const ACCEL := 14.0
const BRAKE := 20.0
const GRAVITY := 25.0

var occupied := false
var speed := 0.0

func _ready() -> void:
	add_to_group("car")
	collision_layer = 8
	collision_mask = 1 | 2
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2.0, 1.2, 4.2)
	shape.shape = bs
	shape.position.y = 0.7
	add_child(shape)
	var col := Color.from_hsv(randf(), 0.7, 0.85)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(2.0, 0.8, 4.2)
	body.mesh = bm
	body.material_override = mat
	body.position.y = 0.6
	add_child(body)
	var cabin := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(1.7, 0.6, 2.0)
	cabin.mesh = cm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.1, 0.12, 0.16)
	cabin.material_override = gm
	cabin.position = Vector3(0, 1.2, 0.2)
	add_child(cabin)

func _physics_process(delta: float) -> void:
	var throttle := 0.0
	var steer := 0.0
	if occupied:
		var m: Vector2 = Ctl.get_move()
		throttle = -m.y
		steer = m.x
	if absf(throttle) > 0.05:
		speed = move_toward(speed, throttle * MAX_SPEED, ACCEL * delta)
	else:
		speed = move_toward(speed, 0.0, BRAKE * 0.4 * delta)
	rotate_y(-steer * 1.7 * delta * clampf(speed / 6.0, -1.0, 1.0))
	var fwd: Vector3 = -global_transform.basis.z
	velocity.x = fwd.x * speed
	velocity.z = fwd.z * speed
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0
	move_and_slide()
	for i in get_slide_collision_count():
		var c: Object = get_slide_collision(i).get_collider()
		if c == null:
			continue
		if c.has_method("take_damage") and absf(speed) > 5.0:
			c.call("take_damage", 70.0, occupied)
		elif absf(speed) > 8.0:
			speed *= 0.4
