extends Node3D

const Valley := preload("res://world/valley.gd")

var land := Valley.new()

func _ready() -> void:
	land.build(self)
	$Landmarks.build(land)
	$Groves.build(land)
	$Explorer.position = Vector3(0, land.height_at(0, 0) + 0.12, 0)
	$Explorer.spawn = $Explorer.position
	$Grass.build(land, $Explorer)
