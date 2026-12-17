extends CharacterBody3D
const WALK_SPEED := 5.5
const SPRINT_SPEED := 10.0
const JUMP_SPEED := 5.0
const GRAVITY := 18.0
const LOOK_SENSITIVITY := 0.0023

var camera: Camera3D
var enabled := true
var world_half_size := 500.0
var respawn_position := Vector3.ZERO

func _ready() -> void:
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.75
	var collision := CollisionShape3D.new()
	collision.shape = capsule
	collision.position.y = 0.875
	add_child(collision)
	camera = Camera3D.new()
	camera.name = "Eyes"
	camera.position.y = 1.58
	camera.far = 1800.0
	camera.fov = 77.0
	add_child(camera)
	floor_snap_length = 0.5

func reset_at(p: Vector3, target: Vector2) -> void:
	respawn_position = p
	global_position = p
	velocity = Vector3.ZERO
	var delta := target - Vector2(p.x, p.z)
	rotation.y = atan2(-delta.x, -delta.y)
	camera.rotation.x = -0.06

func _unhandled_input(event: InputEvent) -> void:
	if enabled and event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * LOOK_SENSITIVITY)
		camera.rotation.x = clampf(camera.rotation.x - event.relative.y * LOOK_SENSITIVITY, -1.53, 1.53)

func _physics_process(delta: float) -> void:
	if not enabled:
		return
	var direction := Vector2.ZERO
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		direction.x = float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
		direction.y = float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	var motion := global_transform.basis * Vector3(direction.x, 0.0, direction.y).normalized()
	var speed: float = SPRINT_SPEED if Input.is_physical_key_pressed(KEY_SHIFT) else WALK_SPEED
	velocity.x = motion.x * speed
	velocity.z = motion.z * speed
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_physical_key_pressed(KEY_SPACE):
		velocity.y = JUMP_SPEED
	move_and_slide()
	global_position.x = clampf(global_position.x, -world_half_size + 0.5, world_half_size - 0.5)
	global_position.z = clampf(global_position.z, -world_half_size + 0.5, world_half_size - 0.5)
	if global_position.y < -100.0:
		global_position = respawn_position
		velocity = Vector3.ZERO
