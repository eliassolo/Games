extends CanvasLayer

onready var hearts_label = $MarginContainer/HBoxContainer/HearsGroup/Label
onready var arrows_label = $MarginContainer/HBoxContainer/ArrowsGroup/Label


func _process(_delta):

	hearts_label.text = str(Global.lives)
	arrows_label.text = str(Global.arrows)
