tool
extends Node2D

export(int) var camera_limit_left = 0 setget set_camera_limit_left
export(int) var camera_limit_right = 2000 setget set_camera_limit_right

export(int) var camera_limit_top = 0 setget set_camera_limit_top
export(int) var camera_limit_bottom = 1200 setget set_camera_limit_bottom

var BossDefeated = false

func _ready():
	BossDefeated = false
	if get_parent().name == "Level4" and BossDefeated == false:
		$CanvasLayer/ColorRect.color = Color(0.0,0.0,0.0,0.0)
		$CanvasLayer/ColorRect.visible = true
	update()


# UPDATE WHEN LIMITS CHANGE
func set_camera_limit_left(value):
	camera_limit_left = value
	update()


func set_camera_limit_right(value):
	camera_limit_right = value
	update()


func set_camera_limit_top(value):
	camera_limit_top = value
	update()


func set_camera_limit_bottom(value):
	camera_limit_bottom = value
	update()


# DRAW CAMERA LIMITS
func _draw():

	# Draw only inside the Godot editor
	if not Engine.editor_hint:
		return

	var top_left = to_local(Vector2(
		camera_limit_left,
		camera_limit_top
	))

	var bottom_right = to_local(Vector2(
		camera_limit_right,
		camera_limit_bottom
	))

	var limit_rect = Rect2(
		top_left,
		bottom_right - top_left
	)

	# Transparent blue area
	draw_rect(
		limit_rect,
		Color(0.1, 0.6, 1.0, 0.10),
		true
	)

	# Blue border
	draw_rect(
		limit_rect,
		Color(0.1, 0.6, 1.0, 1.0),
		false,
		3
	)



func _on_Boss_boss_defeated():
	print("x")
	BossDefeated = true
	$AnimationPlayer.play("BlackOut")
	
	


func _on_AnimationPlayer_animation_finished(_anim_name):
	var _error = get_tree().change_scene("res://WinScene.tscn")
