extends CharacterBody3D

# Movement variables
var SPEED: float = 3.0 # Typical walking pacwe.
var multiplier_speed_run: float = 3.0
var JUMP_VELOCITY: float = 3.5 # Based on tests I did myself. Stayed airborne about a half-second, jumping about 2 feet high.
var MOUSE_SENSITIVITY: float = 0.004
var CAMERA_PITCH_LIMIT: float = 80.0 * (PI / 180) # Converting degrees to radians: degrees * (180/pi)
var camera_fov: float = 100.0 # Camera's Field-Of-View. How wide you can see in degrees.
var camera_fov_zoom: float = 4.0 # Zoom magnification when aiming. camera_fov is divided by this value when aiming.
var healthpoints: int = 1000 # Sets the player's healthpoints. This will be used later. 
@export var interval: int = 6 # Delay between shots (interval/tick rate) seconds.
var next_frame_to_fire: int = 0 # NOTE: The first time this variable is set, it's set to 0 so that the player can fire immediately instead of waiting the interval (since the weapon hasn't been fired yet and thus shouldn't delay).

# Recoil variables
var recoil_vertical_min: float = 0.5 * (PI / 180) # Converts degrees to radians
var recoil_vertical_max: float = 0.7 * (PI / 180) # Converts degrees to radians
var recoil_horizontal_min: float = 0.2 * (PI / 180) # Converts degrees to radians
var recoil_horizontal_max: float = 0.4 * (PI / 180) # Converts degrees to radians

# Node references
@onready var camera = $Head
@onready var weapon = $Head/weapon  # Assuming weapon is child of camera
@onready var muzzle = $Head/weapon/muzzle
@onready var hud = $hud
var projectile = load("res://scenes_and_scripts/projectile.tscn")

# Sets the player's camera's field of view in degrees of height. A larger value allows...
# ...the player to see more on screen, but on typical flatscreens, makes objects in...
# ...the world appear further away. An FOV of 60-80 is typical of FPS games, but the default...
# ...here is 100 degrees.
var CAMERA_FOV = 100.0


# Movement variables
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

func _ready() -> void:
	_setup_mouse_capture()

func _physics_process(delta: float) -> void:
	_handle_gravity(delta)
	_handle_jump()
	_handle_movement()
	move_and_slide()
	$Head/camera.fov = CAMERA_FOV # Constantly updates the camera's FOV in case it is changed.
	
	# Shooting the weapon
	if Input.is_action_pressed("use_item"): # When player tries to shoot,
		print("can't shoot; still within interval range.")
		if Engine.get_physics_frames() >= next_frame_to_fire: # If the player has waited long enough to fire again,
			print(Engine.get_physics_frames(), "(Current Tick)")
			print(next_frame_to_fire, "(Next frame the player can succeed to shoot)")
			var instance = projectile.instantiate() # Instantiate projectile.
			instance.position = muzzle.global_position # Move projectile to the weapon's muzzle.
			instance.transform.basis = muzzle.global_transform.basis # Rotate projectile to align with weapon's muzzle.
			get_parent().add_child(instance) # Spawn a projectile.
			add_recoil(recoil_vertical_min)
			next_frame_to_fire = Engine.get_process_frames() + interval # Sets the weapon's interval before it can be fired again.

func _input(event: InputEvent) -> void:
	_handle_mouse_look(event)
	_handle_input_actions(event)

# --------------------------------------------------------------------------
# Movement Systems
# --------------------------------------------------------------------------

func _handle_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta

func _handle_jump() -> void:
	if Input.is_action_just_pressed("move_jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY

func _handle_movement() -> void:
	if not Input.is_action_pressed("move_run"): # Player isn't sprinting:
		var input_move := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
		var direction := (transform.basis * Vector3(input_move.x, 0, input_move.y)).normalized()
		if direction:
			velocity.x = direction.x * SPEED
			velocity.z = direction.z * SPEED
		else:
			velocity.x = move_toward(velocity.x, 0.0, SPEED)
			velocity.z = move_toward(velocity.z, 0.0, SPEED)
			
	if Input.is_action_pressed("move_run"): # Player is sprinting:
		var input_move := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
		var direction := (transform.basis * Vector3((input_move.x * multiplier_speed_run), 0, input_move.y)).normalized()
		if direction:
			velocity.x = direction.x * (SPEED * multiplier_speed_run)
			velocity.z = direction.z * (SPEED * multiplier_speed_run)
		else:
			velocity.x = move_toward(velocity.x, 0.0, (SPEED * multiplier_speed_run))
			velocity.z = move_toward(velocity.z, 0.0, (SPEED * multiplier_speed_run))


# --------------------------------------------------------------------------
# Camera & Input Systems
# --------------------------------------------------------------------------

func _setup_mouse_capture() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

var recoil_offset: float = 0.0

func _handle_mouse_look(event: InputEvent) -> void:
	if _is_mouse_look_event(event):
		var mouse_motion := (event as InputEventMouseMotion).relative * MOUSE_SENSITIVITY

		# Horizontal rotation (player body)
		rotate_y(-mouse_motion.x)

		# Vertical rotation (camera pivot)
		camera.rotate_x(-mouse_motion.y)
		
		# Apply recoil BEFORE the clamp
		# If you want the recoil to be able to push past the pitch limit, apply it AFTER the clamp instead.
		camera.rotation.x += recoil_offset
		recoil_offset = 0.0 # Reset so it becomes a permanent part of the rotation

		# Clamp the final rotation so the player can't look completely upside down
		camera.rotation.x = clamp(camera.rotation.x, -CAMERA_PITCH_LIMIT, CAMERA_PITCH_LIMIT)

# Add this so the weapon can talk to this script
func add_recoil(recoil_vertical_min: float) -> void:
	recoil_offset += -recoil_vertical_min

func _is_mouse_look_event(event: InputEvent) -> bool:
	return event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED

func _handle_input_actions(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_toggle_mouse_capture()

# --------------------------------------------------------------------------
# Action Handlers
# --------------------------------------------------------------------------

func _toggle_mouse_capture() -> void:
	if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	else:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
