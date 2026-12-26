
extends Area2D

const SPEED = 350

var direction = 1


func _ready():

	$Sprite.flip_h = direction < 0


func _physics_process(delta):

	global_position.x += SPEED * direction * delta


func _on_Arrow_body_entered(body):

	if body.is_in_group("Player"):
		return

	if body.is_in_group("Enemies"):

		if body.has_method("take_damage"):
			body.take_damage(global_position)

	queue_free()

