extends Node3D
# Builds the city, spawns player / NPCs / cars / police and runs the missions.

const PITCH := 52.0     # distance between block centres
const BLOCK := 40.0
const HALF := 3         # blocks from -3..3 in both directions

const NPC_SCRIPT := preload("res://scripts/npc.gd")
const CAR_SCRIPT := preload("res://scripts/car.gd")
const PLAYER_SCRIPT := preload("res://scripts/player.gd")
const HUD_SCRIPT := preload("res://scripts/hud.gd")
const TOUCH_SCRIPT := preload("res://scripts/touch_ui.gd")

var player: CharacterBody3D
var marker: MeshInstance3D
var marker_pos := Vector3.ZERO
var spawn_timer := 0.0
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.randomize()
	_environment()
	_city()
	player = PLAYER_SCRIPT.new()
	player.position = Vector3(26, 1.5, 26)
	add_child(player)
	for i in 5:
		_spawn_car()
	for i in 10:
		_spawn_npc(NPC_SCRIPT.Kind.CIVILIAN)
	for i in 4:
		_spawn_npc(NPC_SCRIPT.Kind.THIEF)
	var hud := HUD_SCRIPT.new()
	add_child(hud)
	var ui_layer := CanvasLayer.new()
	ui_layer.layer = 5
	add_child(ui_layer)
	var touch := TOUCH_SCRIPT.new()
	ui_layer.add_child(touch)
	marker = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 3.0
	cm.bottom_radius = 3.0
	cm.height = 60.0
	marker.mesh = cm
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(1, 0.9, 0.2, 0.35)
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	marker.material_override = mm
	marker.visible = false
	add_child(marker)
	GS.mission_changed.connect(_on_mission)
	_on_mission()

func _environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	add_child(sun)

func _box(size: Vector3, pos: Vector3, color: Color, solid: bool) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mi.material_override = mat
	if solid:
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.position = pos
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		body.add_child(cs)
		body.add_child(mi)
		add_child(body)
	else:
		mi.position = pos
		add_child(mi)

func _city() -> void:
	var extent: float = (HALF * 2 + 2) * PITCH
	# ground = road
	_box(Vector3(extent, 1.0, extent), Vector3(0, -0.5, 0), Color(0.16, 0.16, 0.18), true)
	var palette := [Color(0.55, 0.57, 0.62), Color(0.7, 0.62, 0.55), Color(0.45, 0.5, 0.6), Color(0.65, 0.65, 0.6), Color(0.5, 0.42, 0.45)]
	for i in range(-HALF, HALF + 1):
		for j in range(-HALF, HALF + 1):
			var c := Vector3(i * PITCH, 0, j * PITCH)
			_box(Vector3(BLOCK, 0.3, BLOCK), c + Vector3(0, 0.15, 0), Color(0.42, 0.42, 0.44), false)
			if i == 0 and j == 0:
				continue
			var n := rng.randi_range(1, 3)
			for k in n:
				var w := rng.randf_range(10.0, 18.0)
				var d := rng.randf_range(10.0, 18.0)
				var h := rng.randf_range(8.0, 38.0)
				var ox := rng.randf_range(-(BLOCK - w) * 0.5, (BLOCK - w) * 0.5)
				var oz := rng.randf_range(-(BLOCK - d) * 0.5, (BLOCK - d) * 0.5)
				_box(Vector3(w, h, d), c + Vector3(ox, h * 0.5 + 0.3, oz), palette[rng.randi() % palette.size()], true)

func _road_point() -> Vector3:
	# a random point on one of the road lines (roads sit at odd multiples of PITCH/2)
	var line: float = (rng.randi_range(-HALF - 1, HALF)) * PITCH + PITCH * 0.5
	var along: float = rng.randf_range(-170.0, 170.0)
	if rng.randi() % 2 == 0:
		return Vector3(line, 1.2, along)
	return Vector3(along, 1.2, line)

func _spawn_car() -> void:
	var c: CharacterBody3D = CAR_SCRIPT.new()
	c.position = _road_point()
	add_child(c)

func _spawn_npc(kind: int, near_player := false) -> void:
	var n: CharacterBody3D = NPC_SCRIPT.new()
	n.setup(kind)
	var p: Vector3 = _road_point()
	if near_player:
		for t in 12:
			var cand: Vector3 = _road_point()
			var d: float = cand.distance_to(player.global_position)
			if d > 35.0 and d < 80.0:
				p = cand
				break
	n.position = p
	add_child(n)

func _process(delta: float) -> void:
	# keep the streets populated
	spawn_timer -= delta
	if spawn_timer <= 0.0:
		spawn_timer = 1.5
		var civ := 0
		var thief := 0
		var police := 0
		for n in get_children():
			if n.get_script() == NPC_SCRIPT:
				match int(n.get("kind")):
					0: civ += 1
					1: thief += 1
					2: police += 1
		if civ < 10:
			_spawn_npc(NPC_SCRIPT.Kind.CIVILIAN)
		if thief < 4:
			_spawn_npc(NPC_SCRIPT.Kind.THIEF)
		var want := GS.stars() * 2
		if police < want:
			_spawn_npc(NPC_SCRIPT.Kind.POLICE, true)
		elif police > want and GS.stars() == 0:
			for n in get_children():
				if n.get_script() == NPC_SCRIPT and int(n.get("kind")) == 2:
					var nn := n as Node3D
					if nn.global_position.distance_to(player.global_position) > 70.0:
						nn.queue_free()
						break
	# mission marker
	if marker.visible:
		var pp: Vector3 = player.global_position
		if Vector2(pp.x - marker_pos.x, pp.z - marker_pos.z).length() < 4.0:
			marker.visible = false
			GS.event("reach")

func _on_mission() -> void:
	var m: Dictionary = GS.mission
	if not m.is_empty() and m.get("marker", false):
		marker_pos = _road_point()
		marker_pos.y = 30.0
		marker.position = marker_pos
		marker.visible = true
	else:
		marker.visible = false
