extends Control

signal look(distance: Vector2)
signal jump

const RADIUS := 82.0
const BUTTON := 54.0
const INK := Color(0.045, 0.13, 0.17, 0.48)
const PAPER := Color(1.0, 0.985, 0.86, 0.95)
const KEYS := {
	"west": [KEY_A, KEY_LEFT], "east": [KEY_D, KEY_RIGHT],
	"north": [KEY_W, KEY_UP], "south": [KEY_S, KEY_DOWN],
	"leap": [KEY_SPACE], "sprint": [KEY_SHIFT], "walk": [KEY_CTRL], "lower": [KEY_C]
}

var stick := Vector2.ZERO
var move_id := -1
var look_id := -1
var lower_id := -1
var lower_button: Vector2
var jump_id := -1
var fast := false
var touch := false
var home: Vector2
var leap: Vector2
var dash: Vector2

func _ready() -> void:
	for action: String in KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for key: int in KEYS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)
	touch = DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")
	resized.connect(_layout)
	_layout()

func _layout() -> void:
	home = Vector2(156, size.y - 146)
	leap = size - Vector2(118, 124)
	lower_button = leap - Vector2(0, 126)
	dash = leap - Vector2(128, -24)
	queue_redraw()

func direction() -> Vector2:
	return stick if move_id >= 0 else Input.get_vector("west", "east", "north", "south")

func jump_held() -> bool:
	return jump_id >= 0 or Input.is_action_pressed("leap")

func lowering() -> bool:
	return lower_id >= 0 or Input.is_action_pressed("lower")

func walking() -> bool:
	return Input.is_action_pressed("walk")

func sprinting() -> bool:
	return fast or Input.is_action_pressed("sprint")

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		clear_input()

func clear_input() -> void:
	move_id = -1
	look_id = -1
	jump_id = -1
	stick = Vector2.ZERO
	fast = false
	lower_id = -1
	queue_redraw()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("leap"):
		jump.emit()
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		look.emit(event.relative)
	elif event is InputEventScreenTouch:
		touch = true
		if event.pressed:
			if event.position.distance_to(home) < RADIUS * 1.65 and move_id < 0:
				move_id = event.index
				_move(event.position)
			elif event.position.distance_to(leap) < BUTTON:
				jump_id = event.index
				jump.emit()
			elif event.position.distance_to(lower_button) < BUTTON:
				lower_id = event.index
			elif event.position.distance_to(dash) < BUTTON:
				fast = not fast
			elif event.position.x > size.x * 0.36 and look_id < 0:
				look_id = event.index
		else:
			if event.index == move_id:
				move_id = -1
				stick = Vector2.ZERO
			if event.index == look_id:
				look_id = -1
			if event.index == lower_id:
				lower_id = -1
			if event.index == jump_id:
				jump_id = -1
		queue_redraw()
	elif event is InputEventScreenDrag:
		if event.index == move_id:
			_move(event.position)
		elif event.index == look_id:
			look.emit(event.relative)

func _move(point: Vector2) -> void:
	stick = ((point - home) / RADIUS).limit_length()
	if stick.length() < 0.16:
		stick = Vector2.ZERO
	queue_redraw()

func _disc(center: Vector2, radius: float, active: bool) -> void:
	draw_circle(center, radius, Color(0.06, 0.55, 0.52, 0.75) if active else INK, true, -1, true)
	draw_circle(center, radius - 4, PAPER, false, 1.7, true)

func _draw() -> void:
	if not touch:
		return
	_disc(home, RADIUS, false)
	draw_circle(home + stick * 58, 30, PAPER, true, -1, true)
	_disc(leap, BUTTON, jump_id >= 0)
	_disc(dash, BUTTON - 6, fast)
	_disc(lower_button, BUTTON - 6, lower_id >= 0)
	draw_polyline(PackedVector2Array([lower_button + Vector2(-16, -8), lower_button + Vector2(0, 9), lower_button + Vector2(16, -8)]), PAPER, 5, true)
	draw_line(leap + Vector2(0, 17), leap - Vector2(0, 19), PAPER, 5, true)
	draw_line(leap + Vector2(-15, 21), leap + Vector2(15, 21), PAPER, 4, true)
	for p: Vector2 in [leap + Vector2(0, -10), dash + Vector2(0, -9), dash + Vector2(0, 7)]:
		draw_polyline(PackedVector2Array([p + Vector2(-17, 8), p + Vector2(0, -8), p + Vector2(17, 8)]), PAPER, 5, true)
