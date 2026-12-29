extends CharacterBody3D

# Time untracked here - made by claude
# I created the stuff for jumping

@export var speed: float = 5.0
@export var mouse_sensitivity: float = 0.003
@export var jumpheight : float = 5.0

@onready var ball: CSGShape3D = $Ball
@onready var pivot: Node3D = $CameraPivot
@onready var spring_arm: SpringArm3D = $CameraPivot/SpringArm3D

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	spring_arm.add_excluded_object(get_rid())

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		pivot.rotation.y -= event.relative.x * mouse_sensitivity
		pivot.rotation.x = clamp(pivot.rotation.x - event.relative.y * mouse_sensitivity, -1.4, 1.4)
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float) -> void:
	var input := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		input.y -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		input.y += 1
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		input.x -= 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		input.x += 1
	input = input.normalized()

	var direction := Vector3(input.x, 0, input.y).rotated(Vector3.UP, pivot.global_rotation.y)
	if Input.is_physical_key_pressed(KEY_SPACE) and is_on_floor():
		velocity.y = jumpheight
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed

	if not is_on_floor():
		velocity += get_gravity() * delta

	move_and_slide()
	roll_ball(delta)


func roll_ball(delta: float) -> void:
	var movement := get_real_velocity()
	movement.y = 0

	if movement.length() < 0.01:
		return

	var radius: float = ball.get_aabb().size.y * 0.5 * ball.scale.y
	var axis := Vector3.UP.cross(movement).normalized()
	ball.global_rotate(axis, movement.length() * delta / radius)
