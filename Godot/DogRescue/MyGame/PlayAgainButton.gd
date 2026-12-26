extends Button


# Declare member variables here. Examples:
# var a = 2
# var b = "text"


# Called when the node enters the scene tree for the first time.
func _ready():
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
#func _process(delta):
#	pass


func _on_PlayAgainButton_pressed():
	AudioManager.play_sfx("Button")
	var _error = get_tree().change_scene("res://Level1.tscn")
	Global.arrows = 0
	Global.lives = 3
