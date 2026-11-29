extends Node
# Global progress: level / XP / money / VIP / wanted level / missions.
# VIP is just a flag here for now; the real purchase hooks in later.

signal changed
signal mission_changed

const SAVE_PATH := "user://save.json"

var xp := 0
var level := 1
var money := 0
var vip := false
var hp := 100.0
var heat := 0.0          # 0..5, stars = ceil(heat)
var mission_index := 0
var mission_progress := 0
var mission: Dictionary = {}
var _save_timer := 0.0

func _ready() -> void:
	load_game()
	_start_mission()

func stars() -> int:
	return int(ceil(heat - 0.001))

func xp_needed(l: int) -> int:
	return 100 * l + 50 * l * l

func vip_mult() -> float:
	return 1.5 if vip else 1.0

func add_xp(a: int) -> void:
	xp += int(a * vip_mult())
	while xp >= xp_needed(level):
		xp -= xp_needed(level)
		level += 1
	changed.emit()
	_save_timer = 2.0

func add_money(a: int) -> void:
	money = max(0, money + int(a * (vip_mult() if a > 0 else 1.0)))
	changed.emit()
	_save_timer = 2.0

func add_heat(h: float) -> void:
	heat = clamp(heat + h, 0.0, 5.0)
	changed.emit()
	event("wanted_%d" % stars())

func toggle_vip() -> void:
	vip = not vip
	changed.emit()
	_save_timer = 0.5

func _process(delta: float) -> void:
	if heat > 0.0:
		var before := stars()
		heat = max(0.0, heat - 0.05 * delta)
		if stars() != before:
			changed.emit()
	if _save_timer > 0.0:
		_save_timer -= delta
		if _save_timer <= 0.0:
			save_game()

# ---- missions -------------------------------------------------------------

func _make_mission(i: int) -> Dictionary:
	var n := i / 5   # every full round the numbers grow
	match i % 5:
		0: return {"title": "Take down %d thieves" % (3 + n), "ev": "kill_thief", "need": 3 + n, "xp": 120, "money": 300}
		1: return {"title": "Get in a car", "ev": "enter_car", "need": 1, "xp": 60, "money": 100}
		2: return {"title": "Reach the marker", "ev": "reach", "need": 1, "xp": 100, "money": 250, "marker": true}
		3: return {"title": "Take down %d police" % (2 + n), "ev": "kill_police", "need": 2 + n, "xp": 200, "money": 500}
		_: return {"title": "Reach 3 stars", "ev": "wanted_3", "need": 1, "xp": 150, "money": 400}

func _start_mission() -> void:
	mission = _make_mission(mission_index)
	mission_progress = 0
	mission_changed.emit()
	changed.emit()

func event(name: String) -> void:
	if mission.is_empty() or mission["ev"] != name:
		return
	mission_progress += 1
	if mission_progress >= int(mission["need"]):
		add_xp(int(mission["xp"]))
		add_money(int(mission["money"]))
		mission_index += 1
		_start_mission()
		save_game()
	else:
		changed.emit()

# ---- save -----------------------------------------------------------------

func save_game() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"xp": xp, "level": level, "money": money, "vip": vip, "mission_index": mission_index}))

func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		return
	var d: Variant = JSON.parse_string(f.get_as_text())
	if d is Dictionary:
		xp = int(d.get("xp", 0))
		level = int(d.get("level", 1))
		money = int(d.get("money", 0))
		vip = bool(d.get("vip", false))
		mission_index = int(d.get("mission_index", 0))
