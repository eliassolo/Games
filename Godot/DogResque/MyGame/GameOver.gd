
extends Control

func _ready():
	AudioManager.play_sfx("BossAttack")
	$CenterContainer/VBoxContainer/Control/AnimationPlayer.play("LaughingGoblinAnim")

	$Timer.wait_time = 2.25
	$Timer.one_shot = false
	$Timer.start()


func _on_Timer_timeout():
	AudioManager.play_sfx("BossAttack")
