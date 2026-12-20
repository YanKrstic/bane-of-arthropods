extends Node3D

const ARENA = preload("res://arena/arena.tscn")
const CAVE = preload("res://cave/cavern.tscn")
var level: Node3D

func _ready():
	level = (CAVE if get_tree().get_meta("cavern",false) else ARENA).instantiate()
	add_child(level)

# The combat fixtures insert temporary obstacles into the test scene.
func block(at: Vector3, size: Vector3):
	level.block(at,size)
