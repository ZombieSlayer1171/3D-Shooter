extends CharacterBody3D

var healthpoints: int = 1000 # healthpoints is the variable name given to objects that can be killed or destroyed.

func _on_ready():
	pass

func _physics_process(delta): # On every tick:
	if healthpoints <= 0: # If the enemy entity's health is less than or equal to 0:
		print("Since the object hit's healthpoints have decreased to 0 or less, it is destroyed.")
		queue_free() # Remove the node from the scene entirely.

func take_damage(damage):
	print($enemy, " is hit and can take damage. The enemy's healthpoints started at ", healthpoints, ".")
	healthpoints -= damage # Change this when you figure out how to deal damage differently depending on the weapon.
	print($enemy, " received ", damage, " damage. Healthpoints changed to ", healthpoints, ".")
