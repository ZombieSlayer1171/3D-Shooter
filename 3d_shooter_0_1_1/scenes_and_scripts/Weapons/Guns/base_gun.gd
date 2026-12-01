extends BaseWeapon

class_name BaseGun

# Is holding down shoot allowed
@export var is_full_auto : bool = false
# The max bullet fire rate per second
@export var fire_rate : float = 5
# The projectile type to shoot
@export var projectile : PackedScene
# The position to spawn the projectile
@export var muzzle_position : Node3D

var is_trigger_down = false
var last_shot = 0
var MS_FIRE_DELAY = 1000/fire_rate

func on_primary_use(is_down : bool):
	super.on_primary_use(is_down)
	is_trigger_down = is_down

func on_unequip():
	super.on_unequip()
	is_trigger_down = false

func _physics_process(delta: float) -> void:
	if is_trigger_down:
		var time_ms = Time.get_ticks_msec()
		var time_since_last_shot_ms = time_ms - last_shot
		if time_since_last_shot_ms >= MS_FIRE_DELAY:
			fire()
			last_shot = time_ms
			if not is_full_auto:
				is_trigger_down = false

func fire():
	var new_projectile : Node3D = projectile.instantiate() # Instantiate projectile.
	new_projectile.position = muzzle_position.global_position # Move projectile to the weapon's muzzle.
	new_projectile.basis = muzzle_position.global_transform.basis # Rotate projectile to align with weapon's muzzle.
	get_tree().root.add_child(new_projectile)
