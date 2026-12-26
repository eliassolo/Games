
extends KinematicBody2D

const SPEED = 90
const JUMP_VELOCITY = -400
const GRAVITY = 980
const JUMP_BUFFER_TIME = 0.15

export(PackedScene) var ArrowScene

var velocity = Vector2.ZERO
var is_attacking = false
var jump_buffer = 0.0

var enemy_in_range = null
var already_hit = false

var knockback_timer = 0.0
var damage_cooldown = 0.0

var spikes_hit = false
var spikes_timer = 0.0


func _ready():

	add_to_group("Player")

	$Sprite.flip_h = false
	$Sprite.frame = 0
	$AnimationPlayer.playback_speed = 0.4

	global_position = get_parent().get_node("SpawnPoint").global_position

	var level = get_parent()

	$Camera2D.limit_left = level.camera_limit_left
	$Camera2D.limit_right = level.camera_limit_right
	$Camera2D.limit_top = level.camera_limit_top
	$Camera2D.limit_bottom = level.camera_limit_bottom


func _physics_process(delta):

	if spikes_hit:

		spikes_timer -= delta

		if spikes_timer <= 0:

			if Global.lives <= 0:

				var _error = get_tree().change_scene(
					"res://GameOver.tscn"
				)

			else:

				respawn()

		return

	if knockback_timer > 0:
		knockback_timer -= delta

	if damage_cooldown > 0:
		damage_cooldown -= delta

	if not is_on_floor():

		velocity.y += GRAVITY * delta

	else:

		if velocity.y > 0:
			velocity.y = 0

	if Input.is_action_just_pressed("jump"):

		jump_buffer = JUMP_BUFFER_TIME

	else:

		jump_buffer -= delta

	if jump_buffer > 0 and is_on_floor():

		velocity.y = JUMP_VELOCITY
		jump_buffer = 0

		AudioManager.play_sfx("Jump")

	if not is_attacking:

		if Input.is_action_just_pressed("swordAttack"):

			is_attacking = true
			already_hit = false

			AudioManager.play_sfx("Sword")

			$AnimationPlayer.play("SwordAttack")

		elif Input.is_action_just_pressed("bowAttack"):

			if Global.arrows > 0 and ArrowScene != null:

				is_attacking = true

				AudioManager.play_sfx("Arrow")

				$AnimationPlayer.play("BowAttack")

				shoot_arrow_after_delay()

	if is_instance_valid(enemy_in_range):

		if is_attacking and $AnimationPlayer.current_animation == "SwordAttack":

			if $Sprite.frame > 11 and not already_hit:

				enemy_in_range.take_damage(global_position)

				if not enemy_in_range.is_in_group("Boss"):

					enemy_in_range = null

				already_hit = true

	else:

		enemy_in_range = null

	if knockback_timer <= 0:

		var direction = Input.get_action_strength("right") - Input.get_action_strength("left")

		if direction != 0:

			velocity.x = direction * SPEED

			$Sprite.flip_h = direction < 0

			if not is_attacking:

				$AnimationPlayer.playback_speed = 0.8

				if $AnimationPlayer.current_animation != "WalkIdle":

					$AnimationPlayer.play("WalkIdle")

				if is_on_floor() and velocity.y == 0:

					if not AudioManager.is_sfx_playing("Walk"):

						AudioManager.play_sfx("Walk")

			else:

				pass

		else:

			velocity.x = move_toward(velocity.x, 0, SPEED)

			if not is_attacking and $AnimationPlayer.current_animation == "WalkIdle":

				$AnimationPlayer.stop()
				$Sprite.frame = 0

	velocity = move_and_slide(velocity, Vector2.UP)

	var spikes_tilemap = get_parent().get_node("SpikesTileMap")

	for i in range(get_slide_count()):

		var collision = get_slide_collision(i)

		if collision.collider == spikes_tilemap:

			if not spikes_hit:

				Global.lives -= 1

				AudioManager.play_sfx("Hit")

				spikes_hit = true
				spikes_timer = 0.2

				velocity = Vector2.ZERO

				$AnimationPlayer.stop()
				$Sprite.modulate = Color(1, 0.4, 0.4)

			return


func shoot_arrow_after_delay():

	yield(
		get_tree().create_timer(0.12),
		"timeout"
	)

	if not is_inside_tree():
		return

	if $AnimationPlayer.current_animation != "BowAttack":
		return

	if not $AnimationPlayer.is_playing():
		return

	if use_arrow():

		shoot_arrow()


func _on_AnimationPlayer_animation_finished(anim_name):

	if anim_name == "SwordAttack":

		is_attacking = false
		$Sprite.frame = 5

	elif anim_name == "BowAttack":

		is_attacking = false
		$Sprite.frame = 15


func _on_Area2D_body_entered(body):

	if body.is_in_group("Enemies"):

		enemy_in_range = body


func _on_Area2D_body_exited(body):

	if body == enemy_in_range:

		enemy_in_range = null


func _on_GettingHit_body_entered(body):

	if not body.is_in_group("Enemies"):
		return

	if body.is_in_group("Boss") and body.is_exhausted:
		return

	if damage_cooldown > 0:
		return

	damage_cooldown = 0.8

	Global.lives -= 1

	AudioManager.play_sfx("Hit")

	var knockback_direction = sign(
		global_position.x - body.global_position.x
	)

	if knockback_direction == 0:

		knockback_direction = -1 if not $Sprite.flip_h else 1

	velocity.x = knockback_direction * 250
	velocity.y = -120

	knockback_timer = 0.25

	var original_color = $Sprite.modulate

	$Sprite.modulate = Color(1, 0.4, 0.4)

	if Global.lives <= 0:

		var _error = get_tree().change_scene(
			"res://GameOver.tscn"
		)

		return

	yield(
		get_tree().create_timer(0.12),
		"timeout"
	)

	$Sprite.modulate = original_color


func use_arrow():

	if Global.arrows > 0:

		Global.arrows -= 1

		return true

	return false


func add_arrow(amount):

	Global.arrows += amount


func shoot_arrow():

	var arrow = ArrowScene.instance()

	arrow.direction = -1 if $Sprite.flip_h else 1

	var spawn_offset = $ArrowSpawn.position

	if arrow.direction == -1:

		spawn_offset.x = -spawn_offset.x

	var spawn_position = to_global(spawn_offset)

	get_parent().add_child(arrow)

	arrow.global_position = spawn_position


func respawn():

	global_position = get_parent().get_node("SpawnPoint").global_position

	velocity = Vector2.ZERO

	is_attacking = false
	already_hit = false

	jump_buffer = 0
	knockback_timer = 0

	enemy_in_range = null

	spikes_hit = false
	spikes_timer = 0.0

	$AnimationPlayer.stop()

	$Sprite.frame = 0
	$Sprite.modulate = Color(1, 1, 1)
