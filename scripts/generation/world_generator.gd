extends RefCounted
## Deterministic world generation. Renderers only consume the output.
const WorldData = preload("res://scripts/generation/world_data.gd")

func generate(world_seed: int) -> WorldData:
	var data := WorldData.new()
	data.world_seed = world_seed
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed
	data.lake_center = Vector2(rng.randf_range(-100.0, 100.0), rng.randf_range(-230.0, -110.0))
	var broad := _noise(world_seed, 0.004, 3)
	var detail := _noise(world_seed ^ 47219, 0.018, 2)
	var forest := _noise(world_seed ^ 90211, 0.012, 2)
	data.elevations.resize(WorldData.SAMPLES * WorldData.SAMPLES)

	for iz in range(WorldData.SAMPLES):
		for ix in range(WorldData.SAMPLES):
			var x := ix * WorldData.STEP - WorldData.HALF_SIZE
			var z := iz * WorldData.STEP - WorldData.HALF_SIZE
			var distance_squared := Vector2(x, z).distance_squared_to(data.lake_center)
			var basin := 43.0 * exp(-distance_squared / (125.0 * 125.0))
			var h := 26.0 + broad.get_noise_2d(x, z) * 41.0 + detail.get_noise_2d(x, z) * 5.0 - basin
			# The central lake always has a floor below the water plane.
			h = lerpf(h, -12.0, exp(-distance_squared / (65.0 * 65.0)))
			data.elevations[iz * WorldData.SAMPLES + ix] = h

	data.spawn = _choose_spawn(data)
	# One jittered sample per cell gives evenly spread objects without an O(n²) search.
	for iz in range(3, 97):
		for ix in range(3, 97):
			var x := -500.0 + ix * 10.0 + rng.randf_range(-3.0, 3.0)
			var z := -500.0 + iz * 10.0 + rng.randf_range(-3.0, 3.0)
			var h := data.height_at(x, z)
			var position := Vector3(x, h, z)
			if h < WorldData.WATER_LEVEL + 3.0 or position.distance_to(data.spawn) < 14.0:
				continue
			var slope := maxf(absf(data.height_at(x + 1.0, z) - h), absf(data.height_at(x, z + 1.0) - h))
			if slope > 0.55:
				continue
			var density := forest.get_noise_2d(x, z)
			var chance := rng.randf()
			var kind := ""
			if chance < (0.24 if density > 0.0 else 0.035):
				kind = "pine"
			elif chance > 0.97:
				kind = "rock"
			if not kind.is_empty():
				data.props.append({
					"kind": kind,
					"position": position,
					"scale": rng.randf_range(0.7, 1.5),
					"yaw": rng.randf_range(0.0, TAU),
				})
	return data

func _noise(value: int, frequency: float, octaves: int) -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.seed = value
	noise.frequency = frequency
	noise.fractal_octaves = octaves
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	return noise

func _choose_spawn(data: WorldData) -> Vector3:
	# Prefer safe dry land near the lake, away from cliffs.
	var preferred := data.lake_center + Vector2(0.0, 175.0)
	for radius in range(0, 360, 8):
		for i in range(16):
			var offset := Vector2.from_angle(TAU * i / 16.0) * radius
			var p := preferred + offset
			if absf(p.x) > 450.0 or absf(p.y) > 450.0:
				continue
			var h := data.height_at(p.x, p.y)
			var slope := maxf(absf(data.height_at(p.x + 2.0, p.y) - h), absf(data.height_at(p.x, p.y + 2.0) - h))
			if h > WorldData.WATER_LEVEL + 4.0 and slope < 0.65:
				return Vector3(p.x, h + 0.15, p.y)
	# Fallback: highest inner-grid sample (always above the basin).
	var best := Vector3(0.0, -INF, 0.0)
	for z in range(15, 236, 5):
		for x in range(15, 236, 5):
			if data.sample(x, z) > best.y:
				best = data.point(x, z)
	return best + Vector3.UP * 0.15
