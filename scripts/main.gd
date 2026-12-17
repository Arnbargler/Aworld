extends Node3D
const WorldData = preload("res://scripts/generation/world_data.gd")
const Generator = preload("res://scripts/generation/world_generator.gd")
const TerrainRenderer = preload("res://scripts/presentation/terrain_renderer.gd")
const SceneryRenderer = preload("res://scripts/presentation/scenery_renderer.gd")
const Player = preload("res://scripts/presentation/player.gd")

var world_seed := 4271
var world_data: WorldData
var generated: Node3D
var player: Player
var overview: Camera3D
var stats: Label
var instructions: Label
var crosshair: Label
var overview_mode := false

func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--seed="):
			var value := argument.trim_prefix("--seed=")
			if value.is_valid_int():
				world_seed = int(value)
	_make_environment()
	player = Player.new()
	add_child(player)
	overview = Camera3D.new()
	overview.far = 2200.0
	overview.fov = 58.0
	add_child(overview)
	overview.position = Vector3(0, 1000, 0)
	overview.rotation_degrees.x = -90.0
	_make_hud()
	generate_world(world_seed)
	_set_overview(false)

func generate_world(value: int) -> void:
	var started := Time.get_ticks_msec()
	if is_instance_valid(generated):
		remove_child(generated)
		generated.queue_free()
	world_seed = value
	world_data = Generator.new().generate(value)
	generated = Node3D.new()
	generated.name = "GeneratedWorld"
	add_child(generated)
	var terrain := TerrainRenderer.new()
	terrain.name = "Terrain"
	generated.add_child(terrain)
	terrain.build(world_data)
	var scenery := SceneryRenderer.new()
	scenery.name = "Scenery"
	generated.add_child(scenery)
	scenery.build(world_data)
	player.reset_at(world_data.spawn, world_data.lake_center)
	print("Aworld: seed %d | %d scenery objects | generated in %d ms" % [world_seed, world_data.props.size(), Time.get_ticks_msec() - started])

func _make_environment() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("#66a8d7")
	sky_material.sky_horizon_color = Color("#c6e0eb")
	sky_material.ground_bottom_color = Color("#9da18c")
	sky_material.ground_horizon_color = Color("#c6e0eb")
	var sky := Sky.new()
	sky.sky_material = sky_material
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#e1e7ed")
	environment.ambient_light_energy = 0.72
	environment.fog_enabled = true
	environment.fog_light_color = Color("#c6e0eb")
	environment.fog_density = 0.0007
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	add_child(world_environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -36.0, 0.0)
	sun.light_color = Color("#fff0d1")
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 170.0
	add_child(sun)

func _make_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	stats = Label.new()
	stats.position = Vector2(20, 16)
	stats.add_theme_font_size_override("font_size", 18)
	_style_label(stats)
	layer.add_child(stats)
	instructions = Label.new()
	instructions.anchor_top = 1.0
	instructions.anchor_bottom = 1.0
	instructions.offset_left = 20.0
	instructions.offset_top = -60.0
	_style_label(instructions)
	layer.add_child(instructions)
	crosshair = Label.new()
	crosshair.text = "+"
	crosshair.anchor_left = 0.5
	crosshair.anchor_right = 0.5
	crosshair.anchor_top = 0.5
	crosshair.anchor_bottom = 0.5
	crosshair.offset_left = -8.0
	crosshair.offset_right = 8.0
	crosshair.offset_top = -12.0
	crosshair.offset_bottom = 12.0
	crosshair.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crosshair.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style_label(crosshair)
	layer.add_child(crosshair)

func _style_label(label: Label) -> void:
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", Color("#ffffff"))
	label.add_theme_color_override("font_outline_color", Color("#182c24"))
	label.add_theme_constant_override("outline_size", 5)

func _process(_delta: float) -> void:
	if not is_instance_valid(player):
		return
	var p := player.global_position
	stats.text = "Aworld  /  v0.1\nSeed %d  ·  %d FPS\nX %.1f  Y %.1f  Z %.1f" % [world_seed, Engine.get_frames_per_second(), p.x, p.y, p.z]

func _set_overview(active: bool) -> void:
	overview_mode = active
	player.enabled = not active
	player.velocity = Vector3.ZERO
	crosshair.visible = not active
	if active:
		overview.make_current()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		instructions.text = "Overview  ·  1 km²\nTab  explore     R  new world     T  respawn     Esc  release mouse"
	else:
		player.camera.make_current()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		instructions.text = "WASD  move     Mouse  look     Shift  sprint     Space  jump\nTab  overview     R  new world     T  respawn     Esc  release mouse"

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			KEY_TAB:
				_set_overview(not overview_mode)
			KEY_R:
				generate_world((world_seed + 1) & 0x7fffffff)
			KEY_T:
				player.reset_at(world_data.spawn, world_data.lake_center)
	if event is InputEventMouseButton and event.pressed and not overview_mode:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
