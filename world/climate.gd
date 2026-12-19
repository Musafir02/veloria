extends Node3D

signal thunder
const Atlas := preload("res://world/atlas.gd")
const SECONDS_PER_HOUR := 45.0
var hour := 9.2
var wet := 0.0
var rain := 0.0
var daylight := 1.0
var flash := 0.0
var next_flash := 0.0
var elapsed := 0.0
var hero: CharacterBody3D
var sky: ShaderMaterial
var sun: DirectionalLight3D
var environment: Environment
var water: ShaderMaterial
var ground: ShaderMaterial
var drops: CPUParticles3D
var snow: CPUParticles3D
var sheltered := false
var world: Node3D


func build(scene: Node3D, surface: ShaderMaterial) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	world = scene
	hero = scene.get_node("Explorer")
	environment = scene.get_node("Sky").environment
	sky = environment.sky.sky_material
	sun = scene.get_node("Sun")
	ground = scene.land.ground
	water = surface
	drops = _weather(true)
	snow = _weather(false)
	_update(0)


func _weather(is_rain: bool) -> CPUParticles3D:
	var cloud := CPUParticles3D.new()
	cloud.amount = 620 if is_rain else 330
	cloud.lifetime = 1.0 if is_rain else 7.0
	cloud.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	cloud.emission_box_extents = Vector3(12, 3, 12)
	cloud.direction = Vector3(0.18, -1, 0.12)
	cloud.spread = 5 if is_rain else 28
	cloud.initial_velocity_min = 18 if is_rain else 2.3
	cloud.initial_velocity_max = cloud.initial_velocity_min * 1.3
	cloud.gravity = Vector3.ZERO
	var drop := SphereMesh.new()
	drop.radial_segments = 4
	drop.rings = 1
	drop.radius = 0.012 if is_rain else 0.035
	drop.height = 0.43 if is_rain else 0.07
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("85aecd") if is_rain else Color.WHITE
	drop.material = mat
	cloud.mesh = drop
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloud.emitting = false
	add_child(cloud)
	return cloud


func _process(delta: float) -> void:
	hour = fposmod(hour + delta / SECONDS_PER_HOUR, 24)
	elapsed += delta
	position = hero.position + Vector3(-2, 10, -1)
	if elapsed >= 0.12:
		_update(elapsed)
		elapsed = 0.0


func _update(delta: float) -> void:
	var p := Vector2(hero.position.x, hero.position.z)
	var islands := world.has_method("is_winter")
	var winter: bool = world.is_winter(p) if islands else Atlas.snow(p)
	var camera_position: Vector3 = hero.get_node("Pivot/Arm/Camera").global_position
	var waterline: float = hero.water_query.call(Vector2(camera_position.x, camera_position.z)) if hero.water_query.is_valid() else 0.0
	var submerged := camera_position.y < waterline - 0.06
	var angle := (hour - 6) * TAU / 24.0
	var altitude := sin(angle)
	daylight = smoothstep(-0.18, 0.35, altitude)
	var dusk := 1.0 - smoothstep(0.0, 0.38, absf(altitude))
	# Fronts pass through the valley twice each day.
	var front := fposmod(hour + (0.00035 if islands else 0.002) * p.x, 12)
	rain = smoothstep(0.5, 1.2, front) * (1 - smoothstep(2.65, 3.5, front))
	var storm := rain > 0.9 and hour < 15 and not winter
	next_flash -= delta
	flash = maxf(0.0, flash - delta * 6)
	if storm and next_flash <= 0:
		next_flash = randf_range(6, 15)
		flash = 1.0
		thunder.emit()
	wet = move_toward(wet, rain, delta * (0.09 if rain > wet else 0.008))
	drops.emitting = rain > 0.24 and not winter and not sheltered and not submerged
	snow.emitting = winter and not sheltered
	var solar := Vector3(cos(angle), altitude * (0.69 if islands else 1.0), 0.48).normalized()
	var direction := solar if altitude >= 0 else -solar
	sun.look_at(sun.global_position - direction, Vector3.UP)
	sun.light_color = Color("91baff").lerp(Color("ffedcf"), daylight).lerp(Color("ff9855"), dusk)
	sun.light_energy = (
		(0.15 + 1.12 * daylight) * smoothstep(0.0, 0.12, absf(altitude)) * (1 - 0.65 * rain) + flash * 2.0
	)
	environment.ambient_light_color = Color("6387bf").lerp(Color("88cafa"), daylight)
	environment.ambient_light_energy = 0.32 + 0.25 * daylight + flash
	var fog := Color("27375d").lerp(Color("70bde9"), daylight).lerp(Color("ffb189"), dusk * 0.7)
	var dawn := 1.0 - smoothstep(0.3, 2.0, absf(hour - 6))
	environment.fog_light_color = Color("086d83") if submerged else fog
	environment.fog_density = 0.088 if submerged else 0.00191 + dawn * 0.007 + rain * 0.006
	if islands:
		environment.fog_sun_scatter = 0.0 if submerged else 0.19 * daylight * (1.0 - rain)
	if islands and not submerged:
		sun.light_color = Color("91baff").lerp(Color("ffdeac"), daylight).lerp(Color("ff9855"), dusk)
		sun.light_energy *= 1.0 + daylight * 0.41
		environment.ambient_light_color = Color("6387bf").lerp(Color("a4bced"), daylight)
		environment.ambient_light_energy = 0.32 + 0.21 * daylight + flash
		environment.fog_light_color = Color("27375d").lerp(Color("adc9ed"), daylight).lerp(Color("ffb189"), dusk * 0.7)
		environment.fog_density *= 1.19
	environment.fog_sky_affect = 0.88 if submerged else 0.08
	sky.set_shader_parameter("solar", solar)
	sky.set_shader_parameter("daylight", daylight)
	sky.set_shader_parameter("dusk", dusk)
	sky.set_shader_parameter("storm", rain)
	sky.set_shader_parameter("aurora", (1 - daylight) if winter else 0.0)
	water.set_shader_parameter("sky_tint", Vector3(fog.r * 1.63, fog.g * 1.29, fog.b * 1.08) * (0.23 + daylight * 0.81))
	ground.set_shader_parameter("wet", wet)
