extends SceneTree
## Run: godot --headless --path . --script res://tests/smoke.gd
const WorldData = preload("res://scripts/generation/world_data.gd")
const Generator = preload("res://scripts/generation/world_generator.gd")
const MainScene = preload("res://scenes/main.tscn")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func _run() -> void:
	var generator := Generator.new()
	var a := generator.generate(4271)
	var b := generator.generate(4271)
	var c := generator.generate(4272)
	check(a.elevations == b.elevations, "Same seed must reproduce all terrain samples")
	check(a.props == b.props, "Same seed must reproduce scenery")
	check(a.spawn == b.spawn, "Same seed must reproduce spawn")
	check(a.elevations != c.elevations, "Different seed must change terrain")
	check(a.elevations.size() == 63001, "Expected 251 x 251 elevation samples")
	check(a.point(0, 0).x == -500.0 and a.point(250, 250).z == 500.0, "World bounds must be exactly 1 km")
	check(a.height_at(-500, -500) == a.sample(0, 0), "Minimum grid corner should interpolate exactly")
	check(a.height_at(500, 500) == a.sample(250, 250), "Maximum grid corner should interpolate exactly")
	for seed_value in [0, 1, -1, 95, 1000, 4271, 4272, 12345, 2147483647]:
		var data := generator.generate(seed_value)
		check(data.height_at(data.lake_center.x, data.lake_center.y) < WorldData.WATER_LEVEL, "Lake must have water for seed %d" % seed_value)
		check(data.spawn.y > WorldData.WATER_LEVEL + 2.0, "Spawn must be dry for seed %d" % seed_value)
		check(data.contains(data.spawn.x, data.spawn.z), "Spawn must be in bounds")
		check(data.props.size() > 100, "Scenery should not be empty")
		for prop in data.props:
			var p: Vector3 = prop.position
			check(data.contains(p.x, p.z), "Prop must be in bounds")
			check(p.y > WorldData.WATER_LEVEL, "Props should be on dry terrain")
			check(is_equal_approx(p.y, data.height_at(p.x, p.z)), "Prop must rest on terrain")
	var game = MainScene.instantiate()
	root.add_child(game)
	await physics_frame
	await physics_frame
	check(game.generated.get_node("Terrain").get_child_count() == 100, "Expected 100 terrain tiles")
	check(game.player.camera.is_current(), "First-person camera should be active by default")
	var start: Vector3 = game.world_data.spawn
	var ray := PhysicsRayQueryParameters3D.create(start + Vector3.UP * 10.0, start - Vector3.UP * 10.0)
	ray.exclude = [game.player.get_rid()]
	var hit: Dictionary = game.get_world_3d().direct_space_state.intersect_ray(ray)
	check(not hit.is_empty(), "Terrain must be collidable at spawn")
	if not hit.is_empty():
		check(absf(hit.position.y - game.world_data.height_at(start.x, start.z)) < 0.02, "Collision height must match generated data")
	for i in range(45):
		await physics_frame
	check(game.player.is_on_floor(), "Player must settle on terrain")
	check(absf(game.player.global_position.y - game.world_data.height_at(start.x, start.z)) < 0.2, "Player must stand on terrain")
	# Verify overview, regeneration (including replacing old nodes), and return to exploration.
	game._set_overview(true)
	check(game.overview.is_current() and not game.player.enabled, "Overview must switch cameras and disable movement")
	game.generate_world(4272)
	await physics_frame
	await physics_frame
	check(game.world_data.world_seed == 4272, "Regeneration must change the world seed")
	check(game.get_node("GeneratedWorld/Terrain").get_child_count() == 100, "Regeneration must not duplicate terrain")
	game._set_overview(false)
	check(game.player.camera.is_current() and game.player.enabled, "Returning to exploration must restore movement")
	for i in range(45):
		await physics_frame
	check(game.player.is_on_floor(), "Player must settle on regenerated terrain")
	game.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: deterministic generation, bounds, lake, safe spawn, scenery, terrain physics, overview and regeneration")
	quit(0 if failures == 0 else 1)
