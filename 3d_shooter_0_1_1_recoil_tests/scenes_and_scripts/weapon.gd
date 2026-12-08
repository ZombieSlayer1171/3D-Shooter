extends Node3D


var aim_fov: float = 45.0
@onready var aim_camera = $Camera3D

func _physics_process(delta):
	aim_camera.fov = aim_fov
