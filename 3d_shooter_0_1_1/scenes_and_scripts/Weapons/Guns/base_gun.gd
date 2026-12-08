extends BaseWeapon

class_name BaseGun

# Is holding down shoot allowed
@export var is_full_auto : bool = false
# The max bullet fire rate per second
@export var fire_rate : float = 5
# The projectile type to shoot
@export var projectile : PackedScene
# The min vertical range in degrees the camera will experience recoil
@export var recoil_vertical_min: float = 1.0 * (PI / 180)
# The max vertical range in degrees the camera will experience recoil
@export var recoil_vertical_max: float = 1.6 * (PI / 180)
# The min horizontal range in degrees the camera will experience recoil
@export var recoil_horizontal_min: float = -0.3 * (PI / 180)
# The max horizontal range in degrees the camera will experience recoil
@export var recoil_horizontal_max: float = 0.65 * (PI / 180)

var player: Player = null # Will be assigned when weapon is equipped
# The position relative to the camera to move the gun when ads-ing
@onready var ads_offset: Node3D = $AdsOffset
# The position to spawn the projectile
@onready var muzzle_position : Node3D = $Muzzle

var ads_zoom: float = 2.0 # When aiming, divide FOV by this number for a zoom effect.

# Runtime Variables
var is_trigger_down = false
var last_shot = 0
@onready var MS_FIRE_DELAY = 1000/fire_rate

func _ready():
	assert(ads_offset != null, "ERROR: ads_offset for %s is null! Please create a Node3D with the name 'AdsOffset' in the gun" % [self])
	assert(muzzle_position != null, "ERROR: muzzle_position for %s is null! Please create a Node3D with the name 'Muzzle' in the gun" % [self])

func on_primary_use(is_down : bool):
	super.on_primary_use(is_down)
	is_trigger_down = is_down

func on_secondary_use(is_down : bool):
	ads(is_down)

func on_equip(plr):
	super.on_equip(plr)
	player = plr

func on_unequip(plr):
	super.on_unequip(plr)
	player = plr
	is_trigger_down = false
	ads(false)

func ads(enable):
	if enable:
		player.set_camera_fov(player.DEFAULT_CAMERA_FOV/ads_zoom)
		player.set_hand_pos_to(-ads_offset.position)
	else:
		player.reset_camera_fov()
		player.reset_hand_pos()


func _physics_process(delta: float) -> void:
	if is_trigger_down:
		var time_ms = Time.get_ticks_msec()
		var time_since_last_shot_ms = time_ms - last_shot
		if time_since_last_shot_ms >= MS_FIRE_DELAY:
			fire()
			last_shot = time_ms
			if not is_full_auto:
				is_trigger_down = false

func _handle_recoil():
	var recoil_rotation = Vector2(randf_range(-recoil_horizontal_min, -recoil_horizontal_max),
			randf_range(recoil_vertical_min, recoil_vertical_max))

	player.move_camera(recoil_rotation)

func fire():
	var new_projectile : Node3D = projectile.instantiate() # Instantiate projectile.
	new_projectile.position = muzzle_position.global_position # Move projectile to the weapon's muzzle.
	new_projectile.basis = muzzle_position.global_transform.basis # Rotate projectile to align with weapon's muzzle.
	get_tree().root.add_child(new_projectile)
	_handle_recoil()
