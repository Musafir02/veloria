extends Node

const Atlas := preload("res://world/atlas.gd")
var hero: CharacterBody3D
var world: Node3D
var climate: Node3D
var loops := {}
var samples := {}
var step := AudioStreamPlayer.new()
var rumble := AudioStreamPlayer.new()
var score := AudioStreamPlayer.new()
var stride := 0.0
var region := -1


func _clip(id: String, repeat := false) -> AudioStreamOggVorbis:
	if samples.has(id):
		return samples[id]
	var clip: AudioStreamOggVorbis = load("res://assets/sound/" + id + ".ogg")
	clip.loop = repeat
	samples[id] = clip
	return clip


func build(scene: Node3D) -> void:
	world = scene
	hero = scene.get_node("Explorer")
	climate = scene.climate
	add_child(step)
	add_child(score)
	add_child(rumble)
	rumble.stream = _clip("thunder")
	rumble.volume_db = -10
	climate.thunder.connect(rumble.play)
	for id in ["birds", "crickets", "wind", "surf", "rain"]:
		var player := AudioStreamPlayer.new()
		add_child(player)
		player.stream = _clip(id, true)
		player.volume_linear = 0
		player.play()
		loops[id] = player
	var fall_points: Array = [] if world.has_method("sound_region") else Atlas.FALLS
	for p: Vector2 in fall_points:
		var falls := AudioStreamPlayer3D.new()
		add_child(falls)
		falls.stream = _clip("falls", true)
		falls.position = scene.sites.floor_at(p) + Vector3.UP * 2
		falls.volume_db = -13
		falls.unit_size = 7.0
		falls.max_distance = 54
		falls.play()


func _exit_tree() -> void:
	for player in get_children():
		player.stop()


func _process(delta: float) -> void:
	var p := Vector2(hero.position.x, hero.position.z)
	var next: int = world.sound_region(p) if world.has_method("sound_region") else Atlas.region(p)
	if next != region:
		score.volume_linear = move_toward(score.volume_linear, 0, delta * 0.35)
		if score.volume_linear < 0.001 or region < 0:
			region = next
			score.stream = _clip("score%d" % region, true)
			score.volume_linear = 0
			score.play()
	else:
		score.volume_linear = move_toward(score.volume_linear, 0.16, delta * 0.08)
	var air := 0.12 if climate.sheltered or hero.diving else 1.0
	var coastal := float(region == 7) if world.has_method("sound_region") else smoothstep(205, 258, p.y)
	_mix("surf", coastal * air * 0.39, delta)
	_mix("wind", smoothstep(20, 92, hero.position.y) * air * 0.32, delta)
	_mix("rain", climate.rain * air * 0.22 if region != 6 else 0.0, delta)
	_mix("birds", climate.daylight * air * 0.12 if region != 6 else 0.0, delta)
	_mix("crickets", (1 - climate.daylight) * air * 0.055, delta)
	if hero.seated or not (hero.is_on_floor() or hero.swimming):
		return
	var speed := Vector2(hero.velocity.x, hero.velocity.z).length()
	stride += speed * delta
	if stride < clampf(0.44 + speed * 0.19, 0.72, 1.86):
		return
	stride = 0
	var sound := "grass"
	if hero.swimming:
		sound = "water"
	elif climate.sheltered or region in [1, 4, 5]:
		sound = "stone"
	elif region == 6:
		sound = "snow"
	step.bus = "Cavern" if climate.sheltered else "Master"
	step.stream = _clip(sound)
	step.pitch_scale = randf_range(0.87, 1.14)
	step.volume_db = -13
	step.play()


func _mix(id: String, gain: float, delta: float) -> void:
	var track: AudioStreamPlayer = loops[id]
	track.volume_linear = move_toward(track.volume_linear, gain, delta * 0.15)
