extends CharacterBody3D
# Civilians wander and flee, thieves run from you, police hunt you when wanted.

enum Kind { CIVILIAN, THIEF, POLICE }

const GRAVITY := 20.0
const KIND_NAMES := ["civilian", "thief", "police"]

var kind: int = Kind.CIVILIAN
var hp := 40.0
var axis := 0              # which road line this NPC walks along
var target := Vector3.ZERO
var panic := 0.0
var shoot_cd := 1.0
var player: Node3D = null

func setup(k: int) -> void:
	kind = k
	axis = randi() % 2

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 2 | 4
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.8
	shape.shape = cap
	shape.position.y = 0.9
	add_child(shape)
	var color := Color(0.8, 0.8, 0.8)
	match kind:
		Kind.CIVILIAN:
			color = Color.from_hsv(randf(), 0.35, 0.9)
			hp = 40.0
		Kind.THIEF:
			color = Color(0.85, 0.12, 0.12)
			hp = 60.0
		Kind.POLICE:
			color = Color(0.1, 0.25, 0.85)
			hp = 90.0
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	var mesh := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.4
	cm.height = 1.8
	mesh.mesh = cm
	mesh.material_override = mat
	mesh.position.y = 0.9
	add_child(mesh)
	_pick_target()

func _find_player() -> Node3D:
	if player == null or not is_instance_valid(player):
		var p := get_tree().get_first_node_in_group("player")
		player = p as Node3D
	return player

func _pick_target() -> void:
	var p: Vector3 = global_position
	var off: float = randf_range(-40.0, 40.0)
	if axis == 0:
		target = Vector3(clampf(p.x + off, -170.0, 170.0), p.y, p.z)
	else:
		target = Vector3(p.x, p.y, clampf(p.z + off, -170.0, 170.0))

func _physics_process(delta: float) -> void:
	panic = maxf(0.0, panic - delta)
	var pl: Node3D = _find_player()
	var dir := Vector3.ZERO
	var speed := 2.5

	var to_player := Vector3.ZERO
	var dist := 999.0
	if pl != null:
		to_player = pl.global_position - global_position
		to_player.y = 0.0
		dist = to_player.length()

	match kind:
		Kind.POLICE:
			if GS.stars() > 0 and dist < 150.0:
				speed = 5.5
				if dist > 9.0:
					dir = to_player.normalized()
				shoot_cd -= delta
				if dist < 28.0 and shoot_cd <= 0.0:
					shoot_cd = 1.2
					if randf() < 0.35 and pl.has_method("take_damage"):
						pl.call("take_damage", 4.0 + GS.stars() * 1.5)
			else:
				dir = _wander(delta)
				speed = 2.5
		Kind.THIEF:
			if dist < 18.0 or panic > 0.0:
				dir = -to_player.normalized()
				speed = 6.0
			else:
				dir = _wander(delta)
				speed = 3.0
		_:
			if panic > 0.0 or dist < 5.0:
				dir = -to_player.normalized()
				speed = 5.5
			else:
				dir = _wander(delta)

	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0
	move_and_slide()
	if dir.length() > 0.1:
		rotation.y = atan2(-dir.x, -dir.z)

func _wander(_delta: float) -> Vector3:
	var to_t: Vector3 = target - global_position
	to_t.y = 0.0
	if to_t.length() < 1.5:
		_pick_target()
		return Vector3.ZERO
	return to_t.normalized()

func take_damage(d: float, from_player: bool = false) -> void:
	hp -= d
	panic = 6.0
	if from_player and kind == Kind.CIVILIAN:
		GS.add_heat(0.15)
	if hp > 0.0:
		return
	if from_player:
		match kind:
			Kind.THIEF:
				GS.add_xp(40)
				GS.add_money(150)
			Kind.POLICE:
				GS.add_xp(60)
				GS.add_money(100)
				GS.add_heat(1.0)
			_:
				GS.add_heat(1.5)
		GS.event("kill_" + KIND_NAMES[kind])
	queue_free()
