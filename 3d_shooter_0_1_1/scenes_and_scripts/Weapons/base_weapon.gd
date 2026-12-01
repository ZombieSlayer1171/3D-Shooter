extends Node3D

class_name BaseWeapon

@onready var ray: RayCast3D = $RayCast3D

func on_primary_use(is_down : bool):
	pass
	
func on_secondary_use(is_down : bool):
	pass

func on_equip():
	pass
	
func on_unequip():
	pass
