extends CharacterBody3D

# Movement variables
var SPEED: float = 3.0 # Typical walking pacwe.
var multiplier_speed_run: float = 3.0
var JUMP_VELOCITY: float = 3.5 # Based on tests I did myself. Stayed airborne about a half-second, jumping about 2 feet high.
var MOUSE_SENSITIVITY: float = 0.004
var CAMERA_PITCH_LIMIT: float = 1.4 # ~80 degrees of rotation

# Camera variables
var camera_fov: float = 100.0 # Camera's Field-Of-View. How wide you can see in degrees.
var camera_fov_zoom: float = 4.0 # Zoom magnification when aiming. camera_fov is divided by this value when aiming.

var healthpoints: int = 1000 # Sets the player's healthpoints. This will be used later.

# Weapon-related variables.
@export var interval: int = 6 # Delay between shots in ticks. 50 ticks in a second.
var next_frame_to_fire: int = 0 # NOTE: The first time this variable is set, it's set to 0 so that the player can fire immediately instead of waiting the interval (since the weapon hasn't been fired yet and thus shouldn't delay).
var recoil_vertical_min: float = 1.0 * (PI / 180) # Converts Radians to Degrees.
var recoil_vertical_max: float = 1.6 * (PI / 180) # Converts Radians to Degrees.
var recoil_horizontal_min: float = -0.3 * (PI / 180) # Converts Radians to Degrees.
var recoil_horizontal_max: float = 0.65 * (PI / 180) # Converts Radians to Degrees.
var is_ads: bool = false # The player isn't aiming by default.
var ads_zoom: float = 2.0 # When aiming, divide FOV by this number for a zoom effect.
# NOTE: ads_zoom doesn't actually affect zoom yet. The weapon has a camera of its own with...
# ...that camera's FOV set in the weapon's script. Code the player's ads_zoom to be set by...
# ...the weapon's equivalent zoom variable.

# Node references
@onready var camera = $Head
@onready var camera_recoil = $Head/recoil
@onready var weapon = $Head/recoil/weapon  # Assuming weapon is child of camera
@onready var muzzle = $Head/recoil/weapon/muzzle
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
	
	# Shooting the weapon
	if Input.is_action_pressed("use_item"): # When player tries to shoot,
		print("can't shoot; still within interval range.")
		if Engine.get_process_frames() >= next_frame_to_fire: # If the player has waited long enough to fire again,
			print(Engine.get_physics_frames(), "(Current Tick)")
			print(next_frame_to_fire, "(Next frame the player can succeed to shoot)")
			var instance = projectile.instantiate() # Instantiate projectile.
			instance.position = muzzle.global_position # Move projectile to the weapon's muzzle.
			instance.transform.basis = muzzle.global_transform.basis # Rotate projectile to align with weapon's muzzle.
			get_parent().add_child(instance) # Spawn a projectile.
			next_frame_to_fire = Engine.get_process_frames() + interval # Sets the weapon's interval before it can be fired again.
			_handle_recoil()
	
	if Input.is_action_pressed("aim"):
		is_ads = true
	else:
		is_ads = false
	
	if is_ads == false:
		$Head/recoil/camera.fov = CAMERA_FOV # Constantly updates the camera's FOV in case it is changed.
		$Head/recoil/camera.current = true
	
	if is_ads == true:
		#$Head/recoil/camera.fov = CAMERA_FOV / ads_zoom # Zooms when aiming.
		$Head/recoil/camera.current = false

func _handle_recoil():
	camera_recoil.rotate_x(randf_range(recoil_vertical_min, recoil_vertical_max))
	rotate_y(randf_range(-recoil_horizontal_min, -recoil_horizontal_max))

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

func _handle_mouse_look(event: InputEvent) -> void:
	if _is_mouse_look_event(event):
		var mouse_motion := (event as InputEventMouseMotion).relative * MOUSE_SENSITIVITY
		
		if Input.is_action_pressed("aim"):
			# Horizontal rotation (player body) wnen ads.
			rotate_y(-mouse_motion.x / (2 * ads_zoom))
			# Vertical rotation (camera only) when ads.
			camera_recoil.rotate_x(-mouse_motion.y / (2 * ads_zoom))
			camera_recoil.rotation.x = clamp(camera_recoil.rotation.x, -CAMERA_PITCH_LIMIT, CAMERA_PITCH_LIMIT)
		else:
			# Horizontal rotation (player body)
			rotate_y(-mouse_motion.x)
			# Vertical rotation (camera only)
			camera_recoil.rotate_x(-mouse_motion.y)
			camera_recoil.rotation.x = clamp(camera_recoil.rotation.x, -CAMERA_PITCH_LIMIT, CAMERA_PITCH_LIMIT)
			# Vertical rotation (camera only)
			camera_recoil.rotate_x(-mouse_motion.y)
			camera_recoil.rotation.x = clamp(camera_recoil.rotation.x, -CAMERA_PITCH_LIMIT, CAMERA_PITCH_LIMIT)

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
