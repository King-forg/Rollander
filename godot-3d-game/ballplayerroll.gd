extends CharacterBody3D

# Time untracked here - made by claude initially and for a little bit of the velocity stuff. claude helped in making the spinning of the ball and wheel spinning kinda
# I created the stuff for jumping and the physics for velocity and stuff to make it non linear
# I created some of the audio handling
# sprint stuff by me

@export var sprint : float = 10.0
@export var speed: float = 5.0
@export var mouse_sensitivity: float = 0.003
@export var jumpheight : float = 5.0
@export var maxspeed : float = 20.0
@export var acceleration : float = 8.0
@export var friction : float = 6.0
@export var airfriction : float = 0.1
@export var brakestrength : float = 10.0
@export var spinaccel : float = 40.0
var spin := Vector3.ZERO

@onready var ball: CSGShape3D = $Ball
@onready var pivot: Node3D = $CameraPivot
@onready var spring_arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var audio : AudioStreamPlayer3D = $"Hit SFX"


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
	if Input.is_physical_key_pressed(KEY_SHIFT):
		speed = sprint
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		input.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		input.y += 1.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		input.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		input.x += 1.0
	input = input.normalized()

	var direction := Vector3(input.x, 0, input.y).rotated(Vector3.UP, pivot.global_rotation.y)
	var horizontal := Vector3(velocity.x, 0, velocity.z)

	if direction != Vector3.ZERO:
		var target := direction * maxspeed
		if is_on_floor() and horizontal.distance_to(direction * speed) < 0.5:
			target = direction * speed
		spin = spin.move_toward(target, spinaccel * delta)

	if is_on_floor():
		if direction != Vector3.ZERO:
			var grip := acceleration
			if horizontal.dot(direction) < 0.0:
				grip = brakestrength
			horizontal = horizontal.move_toward(spin.limit_length(speed), grip * delta)
		else:
			horizontal = horizontal.move_toward(Vector3.ZERO, friction * delta)
			spin = spin.move_toward(horizontal, spinaccel * delta)
	else:
		horizontal -= horizontal * horizontal.length() * airfriction * delta

	velocity.x = horizontal.x
	velocity.z = horizontal.z

	if Input.is_physical_key_pressed(KEY_SPACE) and is_on_floor():
		velocity.y = jumpheight

	if not is_on_floor():
		velocity += get_gravity() * delta

	move_and_slide()
	roll_ball(delta)
	
	var travel := get_real_velocity()
	travel.y = 0
	if travel.length() > 0.1:
		audio.global_position = global_position + travel.normalized() * 1.0
		
	speed = 5.0
	
func roll_ball(delta: float) -> void:
	var movement := spin

	if movement.length() < 0.01:
		return

	var radius: float = ball.get_aabb().size.y * 0.5 * ball.scale.y
	var axis := Vector3.UP.cross(movement).normalized()
	ball.global_rotate(axis, movement.length() * delta / radius)
