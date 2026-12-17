extends RefCounted
## Pure generated world data. No scene tree, meshes, physics or external assets.

const GENERATOR_VERSION: int = 1
const SIZE: float = 1000.0
const HALF_SIZE: float = SIZE / 2.0
const STEP: float = 4.0
const CELLS: int = 250
const SAMPLES: int = CELLS + 1
const CHUNK_CELLS: int = 25
const WATER_LEVEL: float = 3.0

var world_seed: int
var elevations := PackedFloat32Array()
var props: Array[Dictionary] = []
var spawn := Vector3.ZERO
var lake_center := Vector2.ZERO

func sample(ix: int, iz: int) -> float:
	return elevations[iz * SAMPLES + ix]

func point(ix: int, iz: int) -> Vector3:
	return Vector3(ix * STEP - HALF_SIZE, sample(ix, iz), iz * STEP - HALF_SIZE)

func contains(x: float, z: float) -> bool:
	return absf(x) <= HALF_SIZE and absf(z) <= HALF_SIZE

func height_at(x: float, z: float) -> float:
	# Interpolate the same two triangles used by the rendered/collision mesh.
	var gx := clampf((x + HALF_SIZE) / STEP, 0.0, CELLS)
	var gz := clampf((z + HALF_SIZE) / STEP, 0.0, CELLS)
	var ix := mini(floori(gx), CELLS - 1)
	var iz := mini(floori(gz), CELLS - 1)
	var u := gx - ix
	var v := gz - iz
	var a := sample(ix, iz)
	var b := sample(ix + 1, iz)
	var c := sample(ix, iz + 1)
	var d := sample(ix + 1, iz + 1)
	if u + v <= 1.0:
		return a + u * (b - a) + v * (c - a)
	return d + (1.0 - u) * (c - d) + (1.0 - v) * (b - d)
