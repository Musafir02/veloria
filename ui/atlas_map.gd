extends Control

const Atlas := preload("res://world/atlas.gd")
const Valley := preload("res://world/valley.gd")
const PALETTE := ["819962", "8c8468", "325f56", "5a947d", "ad885c", "8a7774", "cee2df", "d8b679"]
const STEP := 8
const SIDE := Valley.EXTENT * 2 / STEP
var revealed := {}
var visited := {}
var marker := Vector2.ZERO
var chart := Image.create(SIDE, SIDE, false, Image.FORMAT_RGB8)
var texture: ImageTexture
var origin := Vector2.ONE * -Valley.EXTENT
var extent := float(Valley.EXTENT * 2)
var grid := float(STEP)
var side := SIDE
var use_biome := false

func configure(top_left: Vector2, width: float, spacing: float, use_world_pack: bool) -> void:
	origin = top_left
	extent = width
	grid = spacing
	side = ceili(width / spacing)
	use_biome = use_world_pack
	chart = Image.create_empty(side, side, false, Image.FORMAT_RGB8)


func plot(land) -> void:
	chart.fill(Color("172d3b"))
	for cell: Vector2i in revealed:
		var p := origin + Vector2(cell) * grid
		var y: float = land.height_at(p.x, p.y)
		var color := Color(PALETTE[Atlas.region(p)]) if y > 0 else Color("218193")
		if use_biome:
			color = land.SWATCHES[land.biome_at(p.x, p.y)]
		var light := clampf((land.height_at(p.x + 3, p.y + 3) - y) * 0.06, -0.22, 0.28)
		chart.set_pixelv(cell, color.lightened(light))
	texture = ImageTexture.create_from_image(chart)
	queue_redraw()


func reveal(p: Vector2) -> bool:
	var tile := Vector2i(((p - origin) / grid).floor())
	var changed := false
	for j in range(maxi(0, tile.y - 5), mini(side, tile.y + 6)):
		for i in range(maxi(0, tile.x - 5), mini(side, tile.x + 6)):
			var cell := Vector2i(i, j)
			if not revealed.has(cell) and (cell - tile).length_squared() <= 25:
				revealed[cell] = true
				changed = true
	marker = p
	return changed


func _point(p: Vector2) -> Vector2:
	return ((p - origin) / extent) * size


func _draw() -> void:
	if texture:
		draw_texture_rect(texture, Rect2(Vector2.ZERO, size), false)
	for p: Vector2 in visited.values():
		draw_circle(_point(p), 3.3, Color("efc281"))
	draw_circle(_point(marker), 8, Color.WHITE, false, 2.0, true)
	draw_circle(_point(marker), 3, Color.WHITE)
