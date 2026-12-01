extends CharacterBody3D

enum ItemSlot {Primary, Secondary, Melee}

@export var primary : BaseWeapon = null
@export var secondary : BaseWeapon = null
@export var melee : BaseWeapon = null
@export var active_slot : ItemSlot = ItemSlot.Primary

# Movement variablesw
var SPEED: float = 3.0 # Typical walking pacwe.
var multiplier_speed_run: float = 3.0
var JUMP_VELOCITY: float = 3.5 # Based on tests I did myself. Stayed airborne about a half-second, jumping about 2 feet high.
var MOUSE_SENSITIVITY: float = 0.004
var CAMERA_PITCH_LIMIT: float = 1.4 # ~80 degrees of rotation
var camera_fov: float = 100.0 # Camera's Field-Of-View. How wide you can see in degrees.
var camera_fov_zoom: float = 4.0 # Zoom magnification when aiming. camera_fov is divided by this value when aiming.
var healthpoints: int = 1000 # Sets the player's healthpoints. This will be used later. 
var mouse_captured : bool = false

# Node references
@onready var camera = $Head
@onready var weapon_hold_pos : Node3D = camera.get_node("Weapon")

# Sets the player's camera's field of view in degrees of height. A larger value allows...
# ...the player to see more on screen, but on typical flatscreens, makes objects in...
# ...the world appear further away. An FOV of 60-80 is typical of FPS games, but the default...
# ...here is 100 degrees.
var CAMERA_FOV = 100.0

# Movement variables
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

func _ready() -> void:
	call_deferred("_update_weapon_visual") # Call defered to prevent parenting issues

func _physics_process(delta: float) -> void:
	_handle_gravity(delta)
	_handle_jump()
	_handle_movement()
	move_and_slide()
	$Head/camera.fov = CAMERA_FOV # Constantly updates the camera's FOV in case it is changed.
			


# --------------------------------------------------------------------------
# Input Functions
# --------------------------------------------------------------------------

var input_left : String = "move_left"
var input_right : String = "move_right"
var input_forward : String = "move_forward"
var input_backward : String = "move_backward"
var input_jump : String = "move_jump"
var input_run : String = "move_run"
var input_primary : String = "use_item"
var input_secondary : String = "aim"
var input_switch_next : String = "next_item"
var input_switch_previous : String = "previous_item"

func _input(event: InputEvent) -> void:
	_handle_mouse_look(event)
	
	# Weapon Actions
	if Input.is_action_just_pressed(input_primary):
		_primary_use(true)
	elif Input.is_action_just_released(input_primary):
		_primary_use(false)
	if Input.is_action_just_pressed(input_secondary):
		_secondary_use(true)
	elif Input.is_action_just_released(input_secondary):
		_secondary_use(false)
		
	# Weapon Switching
	if event.is_pressed():
		# Weapon switching
		if Input.is_action_just_pressed(input_switch_next):
			switch_weapon_n(active_slot+1)
		if Input.is_action_just_pressed(input_switch_previous):
			switch_weapon_n(active_slot-1)
		
		# A sophisticated way to map 1,2,3 to ItemSlot enum ;)
		for i in range(ItemSlot.size()):
			if Input.is_key_pressed(KEY_1+i):
				switch_weapon_n(i)

func _unhandled_input(event: InputEvent) -> void:
	# Mouse capturing
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		capture_mouse()
	if Input.is_key_pressed(KEY_ESCAPE):
		release_mouse()
		
func _handle_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta

func _handle_jump() -> void:
	if Input.is_action_just_pressed(input_jump) and is_on_floor() and mouse_captured:
		velocity.y = JUMP_VELOCITY

func _handle_movement() -> void:
	if not mouse_captured:
		return
		
	var actual_speed = SPEED
	if Input.is_action_pressed(input_run):
		actual_speed *= multiplier_speed_run
		
	var input : Vector2 = Input.get_vector(input_left, input_right, input_forward, input_backward)
	var result : Vector3 = (transform.basis * Vector3(input.x, 0, input.y)).normalized() * actual_speed
	
	velocity.x = result.x
	velocity.z = result.z

func _primary_use(inputDown):
	var equipped = get_equipped_weapon()
	
	if equipped:
		equipped.on_primary_use(inputDown)
		
func _secondary_use(inputDown):
	var equipped = get_equipped_weapon()
	
	if equipped:
		equipped.on_secondary_use(inputDown)

# Switches weapons based on slot number
func switch_weapon_n(num: int):
	switch_weapon(ItemSlot.values()[posmod(num, ItemSlot.size())])

# Switches to the specified item slot
func switch_weapon(slot: ItemSlot):
	var beforeWeapon = get_equipped_weapon()
	if beforeWeapon:
		beforeWeapon.on_unequip()
	active_slot = slot
	var afterWeapon = get_equipped_weapon()
	if afterWeapon:
		afterWeapon.on_unequip()
	_update_weapon_visual()

# --------------------------------------------------------------------------
# Camera & Input Systems
# --------------------------------------------------------------------------

func _handle_mouse_look(event: InputEvent) -> void:
	if _is_mouse_look_event(event):
		var mouse_motion := (event as InputEventMouseMotion).relative * MOUSE_SENSITIVITY
		
		# Horizontal rotation (player body)
		rotate_y(-mouse_motion.x)
		
		# Vertical rotation (camera only)
		camera.rotate_x(-mouse_motion.y)
		camera.rotation.x = clamp(camera.rotation.x, -CAMERA_PITCH_LIMIT, CAMERA_PITCH_LIMIT)

func _is_mouse_look_event(event: InputEvent) -> bool:
	return event is InputEventMouseMotion and mouse_captured


func capture_mouse():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	mouse_captured = true
func release_mouse():
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	mouse_captured = false

# --------------------------------------------------------------------------
# Action Handlers
# --------------------------------------------------------------------------

func _toggle_mouse_capture() -> void:
	if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	else:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

# Updates the currently held weapon visual
func _update_weapon_visual():
	if primary:
		primary.hide()
	if secondary:
		secondary.hide()
	if melee:
		melee.hide()
		
	var equipped_weapon = get_equipped_weapon()
	if equipped_weapon:
		_update_weapon_position(equipped_weapon)
		equipped_weapon.show()

# Updates the currently held weapon position
func _update_weapon_position(weapon : BaseWeapon):
	weapon.reparent(weapon_hold_pos)
	weapon.position = Vector3.ZERO
	weapon.rotation = Vector3.ZERO

# --------------------------------------------------------------------------
# Get Functions
# --------------------------------------------------------------------------

func get_equipped_weapon() -> BaseWeapon:
	match active_slot:
		ItemSlot.Primary:
			return primary
		ItemSlot.Secondary:
			return secondary
		ItemSlot.Melee:
			return melee
	return null
