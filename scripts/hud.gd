extends CanvasLayer
# Heads-up display: level/XP, money, VIP, wanted stars, mission, health.

var lv: Label
var money: Label
var stars: Label
var mission: Label
var xp_bar: ProgressBar
var hp_bar: ProgressBar

func _label(pos: Vector2, size: int, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	l.horizontal_alignment = align
	add_child(l)
	return l

func _bar(pos: Vector2, sz: Vector2, col: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.position = pos
	b.size = sz
	b.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = col
	fill.set_corner_radius_all(6)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.5)
	bg.set_corner_radius_all(6)
	b.add_theme_stylebox_override("fill", fill)
	b.add_theme_stylebox_override("background", bg)
	add_child(b)
	return b

func _ready() -> void:
	lv = _label(Vector2(24, 14), 26)
	xp_bar = _bar(Vector2(24, 54), Vector2(260, 12), Color(0.3, 0.6, 1.0))
	money = _label(Vector2(24, 72), 26)
	hp_bar = _bar(Vector2(24, 112), Vector2(260, 14), Color(0.2, 0.85, 0.35))
	stars = _label(Vector2(0, 14), 40, HORIZONTAL_ALIGNMENT_CENTER)
	mission = _label(Vector2(0, 74), 24, HORIZONTAL_ALIGNMENT_CENTER)
	var cross := _label(Vector2(0, 0), 28, HORIZONTAL_ALIGNMENT_CENTER)
	cross.text = "+"
	cross.name = "Cross"
	GS.changed.connect(_refresh)
	_refresh()

func _process(_delta: float) -> void:
	var s: Vector2 = get_viewport().get_visible_rect().size
	stars.position.x = s.x * 0.5 - 250
	stars.size.x = 500
	mission.position.x = s.x * 0.5 - 350
	mission.size.x = 700
	var cross := get_node("Cross") as Label
	cross.size = Vector2(40, 40)
	cross.position = s * 0.5 - Vector2(20, 24)

func _refresh() -> void:
	lv.text = "LV %d%s" % [GS.level, "   VIP" if GS.vip else ""]
	lv.add_theme_color_override("font_color", Color(1, 0.85, 0.2) if GS.vip else Color.WHITE)
	xp_bar.max_value = GS.xp_needed(GS.level)
	xp_bar.value = GS.xp
	money.text = "$ %d" % GS.money
	hp_bar.value = GS.hp
	var n: int = GS.stars()
	stars.text = "★".repeat(n) + "☆".repeat(5 - n)
	stars.add_theme_color_override("font_color", Color(1, 0.3, 0.3) if n > 0 else Color(1, 1, 1, 0.5))
	if GS.mission.is_empty():
		mission.text = ""
	else:
		mission.text = "%s  (%d/%d)" % [GS.mission["title"], GS.mission_progress, int(GS.mission["need"])]
