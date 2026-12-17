extends Node3D
## Temporary native-mesh scenery. Later replace these factories with catalogued models.
const WorldData = preload("res://scripts/generation/world_data.gd")

func build(data: WorldData) -> void:
	_build_water()
	var pine_trunk := CylinderMesh.new()
	pine_trunk.top_radius = 0.18
	pine_trunk.bottom_radius = 0.23
	pine_trunk.height = 2.6
	pine_trunk.radial_segments = 5
	pine_trunk.material = _material(Color("#796047"))
	var foliage := CylinderMesh.new()
	foliage.top_radius = 0.0
	foliage.bottom_radius = 1.85
	foliage.height = 3.8
	foliage.radial_segments = 6
	foliage.material = _material(Color("#396547"))
	var crown := CylinderMesh.new()
	crown.top_radius = 0.0
	crown.bottom_radius = 1.3
	crown.height = 3.0
	crown.radial_segments = 6
	crown.material = _material(Color("#4e8053"))
	var rock := BoxMesh.new()
	rock.size = Vector3(1.5, 0.85, 1.1)
	rock.material = _material(Color("#8a8e83"))
	# Render in batches rather than constructing thousands of scene nodes.
	var trunks: Array[Transform3D] = []
	var branches: Array[Transform3D] = []
	var crowns: Array[Transform3D] = []
	var stones: Array[Transform3D] = []
	var collision_tiles: Dictionary = {}
	for prop in data.props:
		var pos: Vector3 = prop.position
		var scale_factor: float = prop.scale
		var angle: float = prop.yaw
		var basis := Basis(Vector3.UP, angle).scaled(Vector3.ONE * scale_factor)
		if prop.kind == "pine":
			trunks.append(Transform3D(basis, pos + Vector3.UP * 1.3 * scale_factor))
			branches.append(Transform3D(basis, pos + Vector3.UP * 3.4 * scale_factor))
			crowns.append(Transform3D(basis, pos + Vector3.UP * 5.2 * scale_factor))
			var trunk_shape := CylinderShape3D.new()
			trunk_shape.radius = 0.23 * scale_factor
			trunk_shape.height = 2.6 * scale_factor
			_add_collision(collision_tiles, pos + Vector3.UP * 1.3 * scale_factor, trunk_shape)
		else:
			stones.append(Transform3D(basis.rotated(Vector3.RIGHT, 0.12), pos + Vector3.UP * 0.3 * scale_factor))
			var stone_shape := BoxShape3D.new()
			stone_shape.size = rock.size * scale_factor
			_add_collision(collision_tiles, pos + Vector3.UP * 0.3 * scale_factor, stone_shape, angle)
	_batch(pine_trunk, trunks)
	_batch(foliage, branches)
	_batch(crown, crowns)
	_batch(rock, stones)

func _build_water() -> void:
	var water := MeshInstance3D.new()
	water.name = "Water"
	var plane := PlaneMesh.new()
	plane.size = Vector2(WorldData.SIZE, WorldData.SIZE)
	var material := _material(Color("#4b99b7"))
	material.roughness = 0.35
	plane.material = material
	water.mesh = plane
	water.position.y = WorldData.WATER_LEVEL
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)

func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.95
	return material

func _batch(mesh: Mesh, transforms: Array[Transform3D]) -> void:
	if transforms.is_empty():
		return
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.mesh = mesh
	instances.instance_count = transforms.size()
	for i in range(transforms.size()):
		instances.set_instance_transform(i, transforms[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = instances
	add_child(node)

func _add_collision(tiles: Dictionary, pos: Vector3, shape: Shape3D, yaw: float = 0.0) -> void:
	# Partition static collision by the same 100 m tiles used by terrain.
	var tile := Vector2i(floori((pos.x + 500.0) / 100.0), floori((pos.z + 500.0) / 100.0))
	if not tiles.has(tile):
		var body := StaticBody3D.new()
		body.name = "PropCollision_%d_%d" % [tile.x, tile.y]
		add_child(body)
		tiles[tile] = body
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = pos
	collision.rotation.y = yaw
	tiles[tile].add_child(collision)
