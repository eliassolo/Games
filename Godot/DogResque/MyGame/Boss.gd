
extends KinematicBody2D

# ==========================================
# SCENES
# ==========================================

const ARROW_POWERUP_SCENE = preload("res://ArrowPowerUp.tscn")
const GOBLIN_SCENE = preload("res://Goblin.tscn")
const GOBLIN_DOG_SCENE = preload("res://GoblinDog.tscn")
const FIREBALL_SCENE = preload("res://FireBall.tscn")

# ==========================================
# SIGNALS
# ==========================================

signal boss_defeated

# ==========================================
# BOSS SETTINGS
# ==========================================

export(int) var MAX_HEALTH = 12
export(int) var MAX_ACTIVE_MINIONS = 3
export(int, 1, 10) var EXHAUSTED_PLAY_COUNT = 2
export(float) var MINION_CLEAR_DELAY = 0.5

# ==========================================
# MINION SPAWN SETTINGS
# ==========================================

export(float) var ROAR_SPAWN_START = 0.4
export(float) var ROAR_SPAWN_END = 1.4
export(float) var MINION_SPAWN_INTERVAL = 0.4

# ==========================================
# FIREBALL SETTINGS
# ==========================================

export(float) var FIREBALL_SPAWN_START = 1.2
export(float) var FIREBALL_SPAWN_END = 1.8
export(int) var FIREBALL_COUNT = 9
export(float) var FIREBALL_SPREAD_DEGREES = 55.0

# ==========================================
# ARROW POWERUP SETTINGS
# ==========================================

export(float) var ARROW_RANDOM_X_MIN = 0.0
export(float) var ARROW_RANDOM_X_MAX = 300.0
export(float) var ARROW_MIN_HORIZONTAL_DISTANCE = 45.0

# ==========================================
# IMMUNITY SHINING EFFECT
# ==========================================

export(Color) var IMMUNITY_GLOW_COLOR = Color(0.65, 0.85, 1.0, 1.0)
export(float) var IMMUNITY_GLOW_STRENGTH = 0.45
export(float) var IMMUNITY_GLOW_SPEED = 1.5

# ==========================================
# DEATH FLASH SETTINGS
# ==========================================

export(float) var DEATH_FLASH_INTERVAL = 0.12
export(int) var DEATH_FLASH_COUNT = 8

# ==========================================
# NODES
# ==========================================

onready var sprite = $Sprite
onready var animation_player = $AnimationPlayer
onready var mouth_spawn = $SpawnPoints/MouthSpawn
onready var powerup_spawn = $SpawnPoints/ArrowPowerUpSpawn

# ==========================================
# VARIABLES
# ==========================================

var health = 0
var phase = ""
var is_exhausted = false
var is_dead = false

var minion_spawning_finished = true
var minion_clear_delay_started = false

var minions_to_spawn = 0
var minions_spawned = 0

var exhausted_plays_completed = 0

var immunity_tween = null
var original_sprite_modulate = Color(1, 1, 1, 1)

# TIMERS

var minion_spawn_timer = null
var minion_wait_timer = null
var fireball_spawn_timer = null
var damage_flash_timer = null
var death_flash_timer = null

# DEATH FLASH STATE

var death_flash_count = 0
var death_flash_red = false

# FIREBALL STATE

var fireballs_spawned = 0
var fireball_interval = 0.0
var fireball_base_direction = Vector2(-1, 0)

# ==========================================
# READY
# ==========================================

func _ready():

	randomize()

	add_to_group("Enemies")
	add_to_group("Boss")

	health = MAX_HEALTH
	original_sprite_modulate = sprite.modulate

	if not animation_player.is_connected(
		"animation_finished",
		self,
		"_on_AnimationPlayer_animation_finished"
	):
		animation_player.connect(
			"animation_finished",
			self,
			"_on_AnimationPlayer_animation_finished"
		)

	minion_spawn_timer = Timer.new()
	minion_spawn_timer.one_shot = true
	add_child(minion_spawn_timer)
	minion_spawn_timer.connect(
		"timeout",
		self,
		"_on_minion_spawn_timer_timeout"
	)

	minion_wait_timer = Timer.new()
	minion_wait_timer.one_shot = true
	add_child(minion_wait_timer)
	minion_wait_timer.connect(
		"timeout",
		self,
		"_on_minion_wait_timer_timeout"
	)

	fireball_spawn_timer = Timer.new()
	fireball_spawn_timer.one_shot = true
	add_child(fireball_spawn_timer)
	fireball_spawn_timer.connect(
		"timeout",
		self,
		"_on_fireball_spawn_timer_timeout"
	)

	damage_flash_timer = Timer.new()
	damage_flash_timer.one_shot = true
	add_child(damage_flash_timer)
	damage_flash_timer.connect(
		"timeout",
		self,
		"_on_damage_flash_timer_timeout"
	)

	death_flash_timer = Timer.new()
	death_flash_timer.one_shot = true
	add_child(death_flash_timer)
	death_flash_timer.connect(
		"timeout",
		self,
		"_on_death_flash_timer_timeout"
	)

	start_roar()

# ==========================================
# IMMUNITY SHINING EFFECT
# ==========================================

func start_immunity_glow():

	if immunity_tween != null:
		immunity_tween.stop_all()
		immunity_tween.queue_free()

	immunity_tween = Tween.new()
	add_child(immunity_tween)

	sprite.modulate = original_sprite_modulate

	var glow_color = original_sprite_modulate.linear_interpolate(
		IMMUNITY_GLOW_COLOR,
		clamp(IMMUNITY_GLOW_STRENGTH, 0.0, 1.0)
	)

	immunity_tween.interpolate_property(
		sprite,
		"modulate",
		original_sprite_modulate,
		glow_color,
		IMMUNITY_GLOW_SPEED,
		Tween.TRANS_SINE,
		Tween.EASE_IN_OUT
	)

	immunity_tween.interpolate_property(
		sprite,
		"modulate",
		glow_color,
		original_sprite_modulate,
		IMMUNITY_GLOW_SPEED,
		Tween.TRANS_SINE,
		Tween.EASE_IN_OUT,
		IMMUNITY_GLOW_SPEED
	)

	immunity_tween.connect(
		"tween_all_completed",
		self,
		"_on_immunity_glow_completed"
	)

	immunity_tween.start()


func _on_immunity_glow_completed():

	if is_dead or is_exhausted:
		return

	if immunity_tween != null:
		immunity_tween.queue_free()
		immunity_tween = null

	start_immunity_glow()


func stop_immunity_glow():

	if immunity_tween != null:
		immunity_tween.stop_all()
		immunity_tween.queue_free()
		immunity_tween = null

	sprite.modulate = original_sprite_modulate

# ==========================================
# BOSS PHASES
# ==========================================

func start_roar():

	if is_dead:
		return

	phase = "roar"
	is_exhausted = false

	fireball_spawn_timer.stop()
	minion_wait_timer.stop()
	minion_spawn_timer.stop()
	damage_flash_timer.stop()

	minion_clear_delay_started = false

	start_immunity_glow()

	minion_spawning_finished = false

	# BOSS ATTACK SOUND
	AudioManager.play_sfx("BossAttack")

	animation_player.play("BossAttack2Roar")

	spawn_minions_during_roar()

func start_fire_attack():

	if is_dead:
		return

	phase = "fire"
	is_exhausted = false

	minion_wait_timer.stop()
	minion_spawn_timer.stop()

	animation_player.play("BossAttackFireAnimation")

	spawn_fireballs_during_animation()

func start_exhausted():

	if is_dead:
		return

	phase = "exhausted"
	is_exhausted = true

	fireball_spawn_timer.stop()
	minion_wait_timer.stop()
	minion_spawn_timer.stop()

	stop_immunity_glow()

	exhausted_plays_completed = 1

	# BOSS TIRED SOUND
	AudioManager.play_sfx("BossTired")

	animation_player.play("ExhaustedAnimation")

	spawn_random_arrow_powerups()
# ==========================================
# SPAWN MINIONS
# ==========================================

func spawn_minions_during_roar():

	minions_to_spawn = 2 + (randi() % 2)
	minions_spawned = 0

	minion_spawning_finished = false

	minion_spawn_timer.start(max(0.0, ROAR_SPAWN_START))


func _on_minion_spawn_timer_timeout():

	if is_dead or phase != "roar":
		minion_spawning_finished = true
		return

	if minions_spawned == 0:
		spawn_minion(GOBLIN_DOG_SCENE)
	else:
		spawn_minion(GOBLIN_SCENE)

	minions_spawned += 1

	if minions_spawned < minions_to_spawn:
		minion_spawn_timer.start(
			max(0.0, MINION_SPAWN_INTERVAL)
		)
	else:
		minion_spawning_finished = true

# ==========================================
# ANIMATION FINISHED
# ==========================================

func _on_AnimationPlayer_animation_finished(anim_name):

	if is_dead:
		return

	if anim_name == "BossAttack2Roar":
		wait_for_minions_to_die()

	elif anim_name == "BossAttackFireAnimation":
		start_exhausted()

	elif anim_name == "ExhaustedAnimation":

		if exhausted_plays_completed < EXHAUSTED_PLAY_COUNT:
			exhausted_plays_completed += 1
			animation_player.play("ExhaustedAnimation")
		else:
			start_roar()

# ==========================================
# WAIT FOR MINIONS
# ==========================================

func wait_for_minions_to_die():

	minion_clear_delay_started = false

	minion_wait_timer.stop()
	minion_wait_timer.start(0.25)


func _on_minion_wait_timer_timeout():

	if is_dead or phase != "roar":
		return

	if not minion_clear_delay_started:

		if not minion_spawning_finished or has_active_minions():
			minion_wait_timer.start(0.25)
			return

		minion_clear_delay_started = true

		minion_wait_timer.start(
			max(0.0, MINION_CLEAR_DELAY)
		)

		return

	minion_clear_delay_started = false
	start_fire_attack()


func has_active_minions():

	for minion in get_tree().get_nodes_in_group("BossMinions"):

		if is_instance_valid(minion):
			return true

	return false

# ==========================================
# SPAWN MINION
# ==========================================

func spawn_minion(enemy_scene):

	if enemy_scene == null:
		return

	var active_count = 0

	for minion in get_tree().get_nodes_in_group("BossMinions"):

		if is_instance_valid(minion):
			active_count += 1

	if active_count >= MAX_ACTIVE_MINIONS:
		return

	var enemy = enemy_scene.instance()

	enemy.add_to_group("BossMinions")

	get_parent().add_child(enemy)

	enemy.global_position = mouth_spawn.global_position

# ==========================================
# FIREBALL SPAWNING
# ==========================================

func spawn_fireballs_during_animation():

	if FIREBALL_COUNT <= 0:
		return

	fireball_spawn_timer.stop()

	fireballs_spawned = 0

	fireball_base_direction = Vector2(-1, 0)

	var players = get_tree().get_nodes_in_group("Player")

	if players.size() > 0 and is_instance_valid(players[0]):

		var direction_to_player = (
			players[0].global_position -
			mouth_spawn.global_position
		)

		if direction_to_player.length() > 0.01:
			fireball_base_direction = direction_to_player.normalized()

	if FIREBALL_COUNT > 1:

		fireball_interval = max(
			0.0,
			(
				FIREBALL_SPAWN_END -
				FIREBALL_SPAWN_START
			) / float(FIREBALL_COUNT - 1)
		)

	else:
		fireball_interval = 0.0

	fireball_spawn_timer.start(
		max(0.0, FIREBALL_SPAWN_START)
	)


func _on_fireball_spawn_timer_timeout():

	if is_dead or phase != "fire":
		return

	if animation_player.current_animation != "BossAttackFireAnimation":
		return

	var portion = 0.0

	if FIREBALL_COUNT > 1:
		portion = (
			float(fireballs_spawned) /
			float(FIREBALL_COUNT - 1)
		)

	var angle = lerp(
		-FIREBALL_SPREAD_DEGREES,
		FIREBALL_SPREAD_DEGREES,
		portion
	)

	var fireball = FIREBALL_SCENE.instance()

	fireball.direction = fireball_base_direction.rotated(
		deg2rad(angle)
	)

	get_parent().add_child(fireball)

	fireball.global_position = mouth_spawn.global_position

	fireball.add_collision_exception_with(self)

	# FIREBALL SOUND
	AudioManager.play_sfx("Fireball")

	fireballs_spawned += 1

	if fireballs_spawned < FIREBALL_COUNT:
		fireball_spawn_timer.start(fireball_interval)
# ==========================================
# RANDOM ARROW POWERUPS
# ==========================================

func spawn_random_arrow_powerups():

	var weighted_counts = [1, 2, 2, 2, 3, 3, 3, 4]

	var powerup_count = weighted_counts[randi() % weighted_counts.size()]

	var spawned_positions = []

	for _i in range(powerup_count):

		var random_x = 0.0
		var position_found = false

		for _attempt in range(100):

			random_x = rand_range(
				ARROW_RANDOM_X_MIN,
				ARROW_RANDOM_X_MAX
			)

			var too_close = false

			for previous_x in spawned_positions:

				if abs(random_x - previous_x) < ARROW_MIN_HORIZONTAL_DISTANCE:
					too_close = true
					break

			if not too_close:
				position_found = true
				break

		if position_found:
			spawned_positions.append(random_x)
			spawn_arrow_powerup(random_x)


func spawn_arrow_powerup(random_x):

	var level = get_parent()

	var powerup = ARROW_POWERUP_SCENE.instance()

	level.add_child(powerup)

	powerup.global_position = Vector2(
		level.global_position.x + random_x,
		powerup_spawn.global_position.y
	)

# ==========================================
# DAMAGE FLASH
# ==========================================

func _on_damage_flash_timer_timeout():

	if is_dead:
		return

	sprite.modulate = original_sprite_modulate

# ==========================================
# BOSS DEATH EFFECT
# ==========================================

func start_death_effect():

	if is_dead:
		return

	is_dead = true

	minion_spawn_timer.stop()
	minion_wait_timer.stop()
	fireball_spawn_timer.stop()
	damage_flash_timer.stop()

	stop_immunity_glow()

	animation_player.stop()

	death_flash_count = 0
	death_flash_red = false

	sprite.modulate = Color(1, 0.4, 0.4)

	death_flash_timer.start(DEATH_FLASH_INTERVAL)


func _on_death_flash_timer_timeout():

	if death_flash_count >= DEATH_FLASH_COUNT:

		sprite.modulate = Color(1, 1, 1)

		emit_signal("boss_defeated")

		queue_free()

		return

	death_flash_red = not death_flash_red

	if death_flash_red:
		sprite.modulate = Color(1, 0.4, 0.4)
	else:
		sprite.modulate = Color(1, 1, 1)

	death_flash_count += 1

	death_flash_timer.start(DEATH_FLASH_INTERVAL)

# ==========================================
# BOSS DAMAGE
# ==========================================

func take_damage(_attacker_position = null):

	if is_dead:
		return

	if not is_exhausted:
		return

	health -= 1

	# BOSS HIT SOUND
	AudioManager.play_sfx("Hit")

	if health <= 0:

		start_death_effect()

		return

	sprite.modulate = Color(1, 0.4, 0.4)

	damage_flash_timer.start(0.12)
