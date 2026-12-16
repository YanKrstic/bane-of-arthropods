extends Camera3D

@export var follow_rate := 9.0
@export var view_height := 12.0
const OFFSET = Vector3(14,21,14)

func _ready():
	projection = PROJECTION_ORTHOGONAL
	size = view_height
	position = OFFSET
	look_at(Vector3.ZERO)

func _physics_process(delta):
	position = position.lerp($"../Player".position + OFFSET, 1-exp(-follow_rate*delta))
