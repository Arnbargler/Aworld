extends Node3D
## Geometry only. One static mesh and matching collision per 100 m tile.
const WorldData = preload("res://scripts/generation/world_data.gd")

func build(data: WorldData) -> void:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	for z in range(0, WorldData.CELLS, WorldData.CHUNK_CELLS):
		for x in range(0, WorldData.CELLS, WorldData.CHUNK_CELLS):
			_build_tile(data, x, z, material)

func _build_tile(data: WorldData, ix: int, iz: int, material: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(material)
	for z in range(iz, iz + WorldData.CHUNK_CELLS):
		for x in range(ix, ix + WorldData.CHUNK_CELLS):
			var a := data.point(x, z)
			var b := data.point(x + 1, z)
			var c := data.point(x, z + 1)
			var d := data.point(x + 1, z + 1)
			_triangle(st, a, b, c)
			_triangle(st, b, d, c)
	var terrain := MeshInstance3D.new()
	terrain.name = "Terrain_%d_%d" % [ix, iz]
	terrain.mesh = st.commit()
	add_child(terrain)
	terrain.create_trimesh_collision()

func _triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	# Godot uses clockwise front faces. The cross product is correspondingly reversed.
	var normal := (c - a).cross(b - a).normalized()
	var center := (a + b + c) / 3.0
	var color := Color("#8bab65")
	if center.y < WorldData.WATER_LEVEL + 1.5:
		color = Color("#bdb295")
	elif center.y > 44.0:
		color = Color("#879174")
	elif normal.y < 0.86:
		color = Color("#a3a187")
	else:
		color = Color("#71965c").lerp(Color("#9ebc79"), clampf(center.y / 43.0, 0.0, 1.0))
	# Small reproducible shade differences emphasize the low-poly facets.
	var shade := sin(center.x * 0.13 + center.z * 0.21) * 0.028
	color = color.lightened(maxf(shade, 0.0)).darkened(maxf(-shade, 0.0))
	for point in [a, b, c]:
		st.set_normal(normal)
		st.set_color(color)
		st.add_vertex(point)
