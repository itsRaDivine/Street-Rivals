extends Control
# On-screen controls: left stick (move), right-side drag (look), buttons.

const STICK_R := 90.0

var stick_id := -1
var look_id := -1
var btn_ids := {}          # touch index -> button name
var stick_origin := Vector2.ZERO
var stick_pos := Vector2.ZERO
var last_pos := {}         # touch index -> last position (for look)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

func _buttons() -> Dictionary:
	var s: Vector2 = get_viewport_rect().size
	return {
		"fire": {"c": Vector2(s.x - 120, s.y - 130), "r": 64.0, "t": "FIRE"},
		"jump": {"c": Vector2(s.x - 255, s.y - 80), "r": 44.0, "t": "JUMP"},
		"car": {"c": Vector2(s.x - 120, s.y - 270), "r": 44.0, "t": "CAR"},
		"vip": {"c": Vector2(s.x - 60, 60), "r": 30.0, "t": "VIP"},
	}

func _hit_button(pos: Vector2) -> String:
	var b := _buttons()
	for k in b:
		if pos.distance_to(b[k]["c"]) <= float(b[k]["r"]) + 14.0:
			return k
	return ""

func _press(name: String) -> void:
	match name:
		"fire": Ctl.touch_fire = true
		"jump": Ctl.jump_req = true
		"car": Ctl.interact_req = true
		"vip": GS.toggle_vip()

func _release(name: String) -> void:
	if name == "fire":
		Ctl.touch_fire = false

func _input(event: InputEvent) -> void:
	var s: Vector2 = get_viewport_rect().size
	if event is InputEventScreenTouch:
		var idx: int = event.index
		if event.pressed:
			var pos: Vector2 = event.position
			var b := _hit_button(pos)
			if b != "":
				btn_ids[idx] = b
				_press(b)
			elif pos.x < s.x * 0.45 and stick_id == -1:
				stick_id = idx
				stick_origin = pos
				stick_pos = pos
			elif look_id == -1:
				look_id = idx
				last_pos[idx] = pos
		else:
			if btn_ids.has(idx):
				_release(btn_ids[idx])
				btn_ids.erase(idx)
			if idx == stick_id:
				stick_id = -1
				Ctl.touch_move = Vector2.ZERO
			if idx == look_id:
				look_id = -1
			last_pos.erase(idx)
	elif event is InputEventScreenDrag:
		var idx: int = event.index
		if idx == stick_id:
			stick_pos = event.position
			var d: Vector2 = stick_pos - stick_origin
			Ctl.touch_move = (d / STICK_R).limit_length(1.0)
		elif idx == look_id:
			Ctl.look += event.relative * 0.006
	queue_redraw()

func _draw() -> void:
	if stick_id != -1:
		draw_circle(stick_origin, STICK_R, Color(1, 1, 1, 0.12))
		var knob: Vector2 = stick_origin + (stick_pos - stick_origin).limit_length(STICK_R)
		draw_circle(knob, 38.0, Color(1, 1, 1, 0.35))
	else:
		var s: Vector2 = get_viewport_rect().size
		draw_circle(Vector2(s.x * 0.15, s.y - 130), STICK_R, Color(1, 1, 1, 0.06))
	var font: Font = ThemeDB.fallback_font
	var b := _buttons()
	for k in b:
		var c: Vector2 = b[k]["c"]
		var r: float = b[k]["r"]
		var down: bool = btn_ids.values().has(k)
		draw_circle(c, r, Color(1, 1, 1, 0.35 if down else 0.16))
		draw_arc(c, r, 0, TAU, 40, Color(1, 1, 1, 0.5), 2.0)
		var t: String = b[k]["t"]
		var fs := int(r * 0.4)
		var w: float = font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, c + Vector2(-w / 2.0, fs * 0.35), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, 0.9))

func _process(_delta: float) -> void:
	queue_redraw()
