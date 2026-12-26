extends KinematicBody2D


# Declare member variables here. Examples:
# var a = 2
# var b = "text"


# Called when the node enters the scene tree for the first time.
func _ready():
	$AnimationPlayer.play("ArrowPowerUpAnimation")



func _on_Area2D_body_entered(body):
	if body.is_in_group("Player"):
		AudioManager.play_sfx("PowerUp")
		Global.arrows+=1
		queue_free()
