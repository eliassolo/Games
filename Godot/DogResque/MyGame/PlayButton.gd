extends Button


# Declare member variables here. Examples:
# var a = 2
# var b = "text"


# Called when the node enters the scene tree for the first time.
func _ready():
	pass # Replace with function body.


func _on_PlayButton_pressed():
	AudioManager.play_sfx("Button")
	var _error = get_tree().change_scene("res://Level1.tscn")
	Global.lives = 3
	Global.arrows = 0
