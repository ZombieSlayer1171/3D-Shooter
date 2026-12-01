extends CharacterBody3D

class_name BaseProjectile

@onready var ray = $RayCast3D

# DEV NOTE:
# The debug weapon is an early 1950s AK-47. The AK-47's muzzle velocity is about 730m/s (thus 730u/s in game) when using the intended ammunition, Soviet military 7.62x39mm M43 ball.
# Keep velocity_z a float value as this will be necessary in the future.
var distance_traveled: float = 0.0 # Keeps track of distance traveled. Important for other variables.
@export var velocity_constant: float = 182.5 # Base velocity constant. Is multiplied by piercing to get true velocity.
@export var max_range: float = 1000.0 # Maximum distance (in meters) the projectile can travel before despawning.
@export var damage_constant: int = 45
@export var piercing: float = 4.0 # Millimeters of rolled steel penetrable by the projectile. Multiplies damage and velocity also.
@export var drag_coefficient: float = 0.0125 # How much the air resists the projectile's movement. A greater value means the projectile slows down faster.
 # How much the projectile is affected by drag. Larger value means less range. Piercing * (1 / (1 + ballistics_coefficient))
var velocity_z: float = 100.0 # Placeholder value for debug, ignore this.
var damage: int = 400 # Placeholder value for debug, ignore this.
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

func _process(delta):
	velocity_z = velocity_constant * piercing # Calculate velocity so that raycast knows how far to check for objects.
	damage = ceil(damage_constant * piercing) # Calculate damage so that in case it detects a damage-able object, it can damage that object.
	ray.target_position = Vector3(0, 0, (-velocity_z / 50)) # The raycast updates its detection range to be equal to how far it will move this tick.
	$MeshInstance3D.scale = Vector3(0.05, 0.05, (velocity_z / Engine.get_process_frames())) # Sets the visual length of the projectile to the projectile's velocity per tick.
	ray.force_raycast_update() # The raycast checks for objects within its detection range before it moves.
	if ray.is_colliding(): # Things to do when the projectile is close enough to detect a hit.
		var collider = ray.get_collider() # Finds what the projectile "hit".
		var point = ray.get_collision_point() # Finds the absolute position of the point of intersection.
		var normal = ray.get_collision_normal() # Idk man, DeepSeek cooked this up.
		if collider.has_method("take_damage"):
			collider.take_damage(damage)
		print("The projectile detected a collision with ", collider, " at ", point, ".")
	position += transform.basis * Vector3(0, velocity.y, -velocity_z) * delta # Moves the projectile forward.
	distance_traveled += (velocity_z / Engine.get_physics_frames()) # Remembers how far the projectile moved this tick.
	piercing = piercing * (1 - drag_coefficient) # Adjusts the projectile's momentum according as affected by drag.
	piercing = round(10000 * piercing) / 10000 # Round piercing to 5 decimal places for simplicity.
	
	# Disabled to prevent quickly clogging the console
	#_debug_print()

	if piercing <= 0.01:
		queue_free() # Despawn the projectile if the piercing is too low to prevent CPU lag.
	if distance_traveled >= max_range:
		queue_free() # Despawn the projectile when it travels a distance greater than or equal to its maximum range.

func _debug_info():
	print("\n") # Places a line break in the output.
	print("After moving forward during the tick:")
	print("Piercing: ", piercing)
	if distance_traveled < 1000:
		print("Total distance traveled: ", round((100 * (distance_traveled))) / 100, " meters.")
	if distance_traveled >= 1000:
		print("Total distance traveled: ", round((100 * (distance_traveled))) / 100000, " kilometers.")
	print("Forward velocity: ", round(velocity_z), "m/s, or ", round((100 * (velocity_z / Engine.get_physics_frames()))) / 100, "m per tick.")

func _physics_process(delta: float) -> void: # Grav
	if not is_on_floor():
		velocity.y -= gravity / Engine.get_physics_frames()
