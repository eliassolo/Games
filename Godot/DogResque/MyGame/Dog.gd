extends KinematicBody2D

const GRAVITY = 900.0

var velocity = Vector2.ZERO


func _ready():
	$AnimationPlayer.play("DogIdle")


func _physics_process(delta):

	if not is_on_floor():
		velocity.y += GRAVITY * delta
	else:
		velocity.y = 0

	velocity = move_and_slide(velocity, Vector2.UP)
