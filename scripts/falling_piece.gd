class_name FallingPiece
extends Node3D
## Physics-like tumbling debris piece spawned when a misaligned house slice is cut off.

var velocity: Vector3 = Vector3.ZERO
var angular_velocity: Vector3 = Vector3.ZERO
var gravity: float = 22.0
var destroy_y: float = -25.0


func launch(p_velocity: Vector3, p_angular_velocity: Vector3, p_destroy_y: float) -> void:
	velocity = p_velocity
	angular_velocity = p_angular_velocity
	destroy_y = p_destroy_y


func _process(delta: float) -> void:
	velocity.y -= gravity * delta
	position += velocity * delta
	rotation += angular_velocity * delta

	if position.y < destroy_y:
		queue_free()
