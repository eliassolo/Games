
extends KinematicBody2D

export(float) var SPEED = 260.0
export(float) var MAX_LIFETIME = 4.0

var direction = Vector2.ZERO
var lifetime = 0.0


func _ready():
	$AnimationPlayer.play("FireBall")
	add_to_group("Enemies")


func _physics_process(delta):

	lifetime += delta

	if lifetime >= MAX_LIFETIME:
		queue_free()
		return

	# MOVE FIREBALL
	var collision = move_and_collide(
		direction * SPEED * delta
	)

	# DESTROY ON COLLISION WITH WORLD OR PLAYER
	if collision != null:
		queue_free()


# ALLOW SWORD TO DESTROY FIREBALL
func take_damage(_attacker_position = null):

	queue_free()
