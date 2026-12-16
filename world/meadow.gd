extends Node3D

const Valley := preload("res://world/valley.gd")
const Waterways := preload("res://world/waterways.gd")

var land := Valley.new()

func _ready() -> void:
	$Groves.build(land)
	land.build(self)
	$Landmarks.build(land)
	$Explorer.position = Vector3(0, land.height_at(0, 0) + 0.12, 0)
	$Explorer.spawn = $Explorer.position
	$Grass.build(land, $Explorer)
	var water := Waterways.new()
	add_child(water)
	water.build(land, $Explorer)
