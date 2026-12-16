extends Label

var remaining := 0.0

func _ready() -> void:
	get_viewport().size_changed.connect(_place)
	_place()

func _place() -> void:
	position = Vector2(18, 12)
	if OS.has_feature("mobile"):
		var safe := DisplayServer.get_display_safe_area()
		var scale_factor := get_viewport().get_visible_rect().size / Vector2(DisplayServer.window_get_size())
		position += Vector2(safe.position) * scale_factor

func _process(delta: float) -> void:
	remaining -= delta
	if remaining <= 0.0:
		text = "%d FPS" % Engine.get_frames_per_second()
		remaining = 0.4
