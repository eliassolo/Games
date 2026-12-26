extends Sprite

var changing_level = false

var next_levels = {
	"Level1": "res://Level2.tscn",
	"Level2": "res://Level3.tscn",
	"Level3": "res://Level4.tscn",
	"Level4": "res://Level5.tscn"
}


func _ready():
	$AnimationPlayer.play("PortalAnimation")



func _on_Area2D_body_entered(body):
	if changing_level:
		return
	if not body.is_in_group("Player"):
		return

	var current_level = get_parent().name
	if next_levels.has(current_level):
		changing_level = true
		var next_level = next_levels[current_level]
		var _error = get_tree().change_scene(next_level)
	else:
		print("No next level defined for: ", current_level)
