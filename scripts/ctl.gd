extends Node
# Input hub: keyboard/mouse (PC) and the on-screen touch controls (mobile)
# both write/read here, so the player code doesn't care which one is used.

var touch_move := Vector2.ZERO
var look := Vector2.ZERO
var touch_fire := false
var jump_req := false
var interact_req := false

func get_move() -> Vector2:
	var v := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A): v.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D): v.x += 1.0
	if Input.is_physical_key_pressed(KEY_W): v.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S): v.y += 1.0
	v += touch_move
	return v.limit_length(1.0)

func is_fire() -> bool:
	if touch_fire:
		return true
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)

func consume_look() -> Vector2:
	var l: Vector2 = look
	look = Vector2.ZERO
	return l

func consume_jump() -> bool:
	var r: bool = jump_req
	jump_req = false
	return r

func consume_interact() -> bool:
	var r: bool = interact_req
	interact_req = false
	return r

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look += event.relative * 0.0025
	elif event is InputEventMouseButton and event.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not OS.has_feature("mobile"):
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_SPACE:
			jump_req = true
		elif event.physical_keycode == KEY_E:
			interact_req = true
		elif event.physical_keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
