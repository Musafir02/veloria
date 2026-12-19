extends Node3D

const Terrain := preload("res://world/archipelago/terrain.gd")
const START := Vector2(2758.0, 1873.0)
const SETTINGS := "user://graphics.cfg"

var land := Terrain.new()
var water := preload("res://world/archipelago/water.gd").new()
var foliage := preload("res://world/archipelago/vegetation.gd").new()
var sites := preload("res://world/archipelago/landmarks.gd").new()
var climate := preload("res://world/climate.gd").new()
var journal := preload("res://world/archipelago/journal.gd").new()
var ready_to_play := false
var graphics := 1
var frame_samples := 0
var sample_time := 0.0
var fast_windows := 0
var scale_target := 1.0
var shafts: MeshInstance3D
var scatter := ShaderMaterial.new()

@onready var hero := $Explorer

func _ready() -> void:
	if not land.load_pack():
		get_tree().quit(1)
		return
	add_child(land)
	land.name = "Terrain"
	hero.play_area = Rect2(0, 0, Terrain.WORLD_SIZE, Terrain.WORLD_SIZE)
	hero.water_query = water.surface_at
	hero.gust_query = _skyfall_gust
	hero.gust_ceiling = 686.0
	hero.get_node("Pivot/Arm/Camera").far = 3700.0
	hero.position = _arrival(START)
	hero.spawn = hero.position
	hero.pivot.rotation.y = -0.15
	hero.arm.spring_length = 6.8
	hero.arm.rotation.x = -0.028
	hero.visual.rotation.y = hero.pivot.rotation.y + PI
	hero.reset_physics_interpolation()
	land.update_nearby(hero.position, Vector3.ZERO)
	add_child(water)
	water.build(land)
	hero.water_entered.connect(water.splash_at)
	add_child(sites)
	if foliage.mobile:
		sites.tree_detail = foliage.tree_detail
	sites.build(land, hero.position)
	add_child(foliage)
	foliage.build(land, hero)
	add_child(climate)
	climate.build(self, water.surface)
	shafts = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	scatter.shader = preload("res://world/archipelago/sun_shafts.gdshader")
	quad.material = scatter
	shafts.mesh = quad
	shafts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shafts.ignore_occlusion_culling = true
	shafts.position.z = -1.0
	shafts.visible = false
	hero.get_node("Pivot/Arm/Camera").add_child(shafts)
	var config := ConfigFile.new()
	var device_default := 1 if OS.has_feature("android") else 2
	graphics = clampi(int(config.get_value("video", "preset", device_default)), 0, 2) if config.load(SETTINGS) == OK else device_default
	_update_graphics()
	$HUD.add_child(journal)
	journal.build(self)
	if DisplayServer.get_name() != "headless":
		var sound := preload("res://world/soundscape.gd").new()
		sound.name = "Soundscape"
		add_child(sound)
		sound.build(self)
		var tree := get_tree()
		tree.auto_accept_quit = false
		tree_exiting.connect(func(): tree.auto_accept_quit = true)
		get_window().close_requested.connect(_close.bind(sound), CONNECT_ONE_SHOT)
	ready_to_play = true

func _close(sound: Node) -> void:
	sound.queue_free()
	await get_tree().create_timer(0.12, true, false, true).timeout
	get_tree().quit()

func _physics_process(_delta: float) -> void:
	if ready_to_play:
		land.update_nearby(hero.position, hero.velocity)

func _process(delta: float) -> void:
	if not ready_to_play:
		return
	land.build_horizon(2400)
	water.update(delta, hero)
	foliage.populate()
	_update_shafts()
	sites.update(hero.position)
	if OS.has_feature("android"):
		_adapt_resolution(delta)

func _update_shafts() -> void:
	var camera := get_viewport().get_camera_3d()
	var under_load := foliage.mobile and get_viewport().scaling_3d_scale < scale_target * 0.89
	if graphics < 2 or under_load or not camera or climate.daylight < 0.3 or climate.rain > 0.86:
		shafts.visible = false
		return
	var solar: Vector3 = climate.sky.get_shader_parameter("solar")
	var alignment := -camera.global_basis.z.dot(solar)
	if alignment < 0.42 or solar.y < 0.015 or climate.environment.fog_density > 0.04:
		shafts.visible = false
		return
	scatter.set_shader_parameter("solar", solar)
	scatter.set_shader_parameter("strength", 0.29 * smoothstep(0.42, 0.82, alignment) * climate.daylight * (1.0 - climate.rain))
	shafts.visible = true

func _adapt_resolution(delta: float) -> void:
	sample_time += delta
	frame_samples += 1
	if sample_time < 2.0:
		return
	var fps := frame_samples / sample_time
	var target := 30.0 if graphics == 0 else 60.0
	fast_windows = fast_windows + 1 if fps > target * 0.92 else 0
	var viewport := get_viewport()
	if fps < target * 0.79:
		viewport.scaling_3d_scale = maxf(scale_target * 0.79, viewport.scaling_3d_scale - 0.055)
	elif fast_windows >= 5:
		viewport.scaling_3d_scale = minf(scale_target, viewport.scaling_3d_scale + 0.025)
	sample_time = 0.0
	frame_samples = 0

func _update_graphics() -> void:
	var mobile := OS.has_feature("android")
	scale_target = [0.60, 0.73, 0.87][graphics] if mobile else [0.68, 0.83, 1.0][graphics]
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		scale_target = 1.0
	get_viewport().scaling_3d_scale = scale_target
	get_viewport().msaa_3d = Viewport.MSAA_2X if graphics == 2 and not mobile else Viewport.MSAA_DISABLED
	$Sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if graphics == 2 else DirectionalLight3D.SHADOW_ORTHOGONAL
	$Sun.directional_shadow_max_distance = [27.0, 48.0, 85.0][graphics]
	get_viewport().use_occlusion_culling = true
	foliage.set_quality(graphics)
	if mobile:
		Engine.max_fps = 30 if graphics == 0 else 60

func select_graphics(level: int) -> void:
	graphics = clampi(level, 0, 2)
	_update_graphics()
	var config := ConfigFile.new()
	config.set_value("video", "preset", graphics)
	if config.save(SETTINGS) != OK:
		push_warning("Veloria could not store the graphics preset.")

func _arrival(point: Vector2) -> Vector3:
	return Vector3(point.x, land.surface_height_at(point.x, point.y) + 0.15, point.y)

func travel_to(point: Vector2) -> void:
	hero.seated = false
	hero.traversal.reset()
	hero.velocity = Vector3.ZERO
	hero.slide = 0
	hero.jump_buffer = 0
	hero.look_delta = Vector2.ZERO
	hero.swimming = false
	hero.landing_time = 0.0
	hero.jump_origin = INF
	hero.airborne_time = 0.0
	# The atlas marker is inside the embedded blade. Use the trail below its tip.
	if point.is_equal_approx(Vector2(2771.48, 1812.5)):
		point += Vector2(0, 7.5)
	hero.position = _arrival(point)
	hero.reset_physics_interpolation()
	land.update_nearby(hero.position, Vector3.ZERO)

func _skyfall_gust(point: Vector2) -> bool:
	return point.distance_squared_to(Vector2(1160.16, 539.06)) < 125.0 * 125.0

func is_winter(point: Vector2) -> bool:
	return land.biome_at(point.x, point.y) >= 7 and Terrain.skyfall_meadow(point) < 0.52

func sound_region(point: Vector2) -> int:
	match land.biome_at(point.x, point.y):
		0, 2: return 7
		1: return 2
		4: return 3
		5, 7, 8: return 6
		6: return 1
	return 0
