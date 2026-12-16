extends Node3D

const Valley := preload("res://world/valley.gd")
const Waterways := preload("res://world/waterways.gd")

var journal := preload("res://ui/journal.gd").new()
var sites := preload("res://world/sites.gd").new()
var climate := preload("res://world/climate.gd").new()
var land := Valley.new()

func _ready() -> void:
	$Groves.build(land, $Explorer)
	add_child(sites)
	sites.build(land)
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
