extends Node3D

const Valley := preload("res://world/valley.gd")
const Waterways := preload("res://world/waterways.gd")

var journal := preload("res://ui/journal.gd").new()
var sites := preload("res://world/sites.gd").new()
var climate := preload("res://world/climate.gd").new()
var land := Valley.new()
var sample_time := 0.0
var sample_frames := 0
var startup := 3.0
var quality_scale := 1.0
var stable_windows := 0

func _ready() -> void:
	set_process(OS.has_feature("android"))
	quality_scale = get_viewport().scaling_3d_scale
	if OS.has_feature("android"):
		$Sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		$Sun.directional_shadow_max_distance = 31.0
	$Groves.build(land, $Explorer)
	add_child(sites)
	sites.build(land)
	preload("res://world/ridge.gd").new().build(self, land)
	land.build(self)
	$Landmarks.build(land)
	$Explorer.position = Vector3(0, land.height_at(0, 0) + 0.12, 0)
	$Explorer.spawn = $Explorer.position
	$Explorer.reset_physics_interpolation()
	land.stream($Explorer.position)
	$Grass.build(land, $Explorer)
	var water := Waterways.new()
	add_child(water)
	water.build(land, $Explorer)
	add_child(climate)
	climate.build(self, water.surface)
	$HUD.add_child(journal)
	journal.build(self)
	var wildlife := preload("res://world/wildlife.gd").new()
	add_child(wildlife)
	wildlife.build(self)
	if DisplayServer.get_name() == "headless":
		return
	var sound := preload("res://world/soundscape.gd").new()
	add_child(sound)
	sound.build(self)
	var tree := get_tree()
	if tree.auto_accept_quit:
		tree.auto_accept_quit = false
		tree_exiting.connect(func(): tree.auto_accept_quit = true)
		get_window().close_requested.connect(_close.bind(sound), CONNECT_ONE_SHOT)

func _close(sound: Node) -> void:
	# Release looping players while the audio mixer is still running.
	sound.queue_free()
	var tree := get_tree()
	await tree.create_timer(0.12, true, false, true).timeout
	tree.quit()

func _physics_process(_delta: float) -> void:
	land.stream($Explorer.position)

func _process(delta: float) -> void:
	if startup > 0.0:
		startup -= delta
		return
	sample_time += delta
	sample_frames += 1
	if sample_time < 2.0:
		return
	var fps := sample_frames / sample_time
	var viewport := get_viewport()
	stable_windows = stable_windows + 1 if fps > 44.0 else 0
	if fps < 41.0 and viewport.scaling_3d_scale > 0.58:
		viewport.scaling_3d_scale = 0.56
	elif stable_windows >= 10 and viewport.scaling_3d_scale < quality_scale:
		viewport.scaling_3d_scale = quality_scale
		startup = 2.0
	sample_time = 0.0
	sample_frames = 0
