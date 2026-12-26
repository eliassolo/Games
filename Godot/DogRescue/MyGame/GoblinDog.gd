
extends KinematicBody2D

export(float) var SPEED = 45.0
export(float) var CHASE_SPEED = 70.0

export(float) var EDGE_CHECK_DISTANCE = 24.0
export(float) var EDGE_CHECK_DEPTH = 24.0

export(float) var JUMP_DISTANCE = 90.0
export(float) var JUMP_VELOCITY = -220.0
export(float) var JUMP_HORIZONTAL_SPEED = 110.0
export(float) var JUMP_COOLDOWN = 0.8

const GRAVITY = 900.0

const DAMAGE_FLASH_TIME = 0.12
const KNOCKBACK_SPEED = 90.0
const KNOCKBACK_UP = -45.0

onready var sprite = $Sprite
onready var detection_area = $Area2D

var velocity = Vector2.ZERO

var direction = 1
var player_target = null

var jump_cooldown = 0.0
var is_dying = false


func _ready():

	add_to_group("Enemies")

	direction = -1 if sprite.flip_h else 1
	sprite.flip_h = direction == -1

	$AnimationPlayer.play("GoblinDogRunning")

	if not detection_area.is_connected(
		"body_entered",
		self,
		"_on_Area2D_body_entered"
	):
		detection_area.connect(
			"body_entered",
			self,
			"_on_Area2D_body_entered"
		)

	if not detection_area.is_connected(
		"body_exited",
		self,
		"_on_Area2D_body_exited"
	):
		detection_area.connect(
			"body_exited",
			self,
			"_on_Area2D_body_exited"
		)


func _physics_process(delta):

	if is_dying:

		velocity.y += GRAVITY * delta

		velocity = move_and_slide(velocity, Vector2.UP)

		return

	if jump_cooldown > 0:
		jump_cooldown -= delta

	if not is_on_floor():
		velocity.y += GRAVITY * delta
	else:
		if velocity.y > 0:
			velocity.y = 0

	if is_instance_valid(player_target):

		var distance = abs(
			player_target.global_position.x - global_position.x
		)

		var new_direction = sign(
			player_target.global_position.x - global_position.x
		)

		if new_direction != 0:
			direction = new_direction
			sprite.flip_h = direction == -1

		if is_on_floor():

			velocity.x = direction * CHASE_SPEED

			if distance <= JUMP_DISTANCE and jump_cooldown <= 0:

				velocity.y = JUMP_VELOCITY

				velocity.x = direction * JUMP_HORIZONTAL_SPEED

				jump_cooldown = JUMP_COOLDOWN

		else:

			velocity.x = direction * JUMP_HORIZONTAL_SPEED

	else:

		if is_on_floor():

			var check_transform = global_transform.translated(
				Vector2(direction * EDGE_CHECK_DISTANCE, 0)
			)

			var has_ground_ahead = test_move(
				check_transform,
				Vector2(0, EDGE_CHECK_DEPTH)
			)

			if not has_ground_ahead:
				turn()

		velocity.x = direction * SPEED

	velocity = move_and_slide(velocity, Vector2.UP)

	var spikes_tilemap = get_parent().get_node("SpikesTileMap")

	for i in range(get_slide_count()):

		var collision = get_slide_collision(i)
		var collider = collision.collider

		if collider == spikes_tilemap:

			if not is_instance_valid(player_target):
				turn()

			break

		if is_instance_valid(collider) and collider.is_in_group("Enemies"):

			turn()
			break


func turn():

	direction *= -1

	sprite.flip_h = direction == -1


func _on_Area2D_body_entered(body):

	if body.is_in_group("Player"):
		AudioManager.play_sfx("DogBark")
		player_target = body


func _on_Area2D_body_exited(body):

	if body == player_target:
		player_target = null


func take_damage(attacker_position = null):

	if is_dying:
		return

	is_dying = true

	# HIT SOUND
	AudioManager.play_sfx("Hit")

	if attacker_position == null:

		var players = get_tree().get_nodes_in_group("Player")

		if players.size() > 0:
			attacker_position = players[0].global_position

	var knockback_direction = direction

	if attacker_position != null:

		knockback_direction = sign(
			global_position.x - attacker_position.x
		)

		if knockback_direction == 0:
			knockback_direction = direction

	velocity.x = knockback_direction * KNOCKBACK_SPEED
	velocity.y = KNOCKBACK_UP

	sprite.modulate = Color(1, 0.4, 0.4)

	yield(
		get_tree().create_timer(DAMAGE_FLASH_TIME),
		"timeout"
	)

	queue_free()
