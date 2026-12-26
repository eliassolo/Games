
extends Node

const MAX_PLAYERS = 12

var sound_library = {
	"Hit": preload("res://Audio/SFX/hitHurt.wav"),
	"Jump": preload("res://Audio/SFX/jump.wav"),
	"PowerUp": preload("res://Audio/SFX/powerUp.wav"),
	"Walk": preload("res://Audio/SFX/Walk.wav"),
	"Arrow": preload("res://Audio/SFX/Arrow.wav"),
	"Sword": preload("res://Audio/SFX/SwordSwing.wav"),
	"Fireball": preload("res://Audio/SFX/fireball.wav"),
	"BossAttack": preload("res://Audio/SFX/ΑngryEnemy.wav"),
	"BossTired": preload("res://Audio/SFX/Tired.wav"),
	"Button": preload("res://Audio/SFX/blipSelect.wav"),
	"DogBark": preload("res://Audio/SFX/DogBark.wav")

}

var audio_players = []


func _ready():

	for _i in range(MAX_PLAYERS):

		var player = AudioStreamPlayer.new()

		add_child(player)
		audio_players.append(player)


func play_sfx(sound_name, volume_db = 0.0):

	if not sound_library.has(sound_name):

		print("Sound not found: ", sound_name)
		return

	var available_player = null

	for player in audio_players:

		if not player.playing:

			available_player = player
			break

	if available_player == null:

		available_player = AudioStreamPlayer.new()

		add_child(available_player)
		audio_players.append(available_player)

	available_player.stream = sound_library[sound_name]
	available_player.volume_db = volume_db
	available_player.play()


func is_sfx_playing(sound_name):

	if not sound_library.has(sound_name):
		return false

	for player in audio_players:

		if player.playing and player.stream == sound_library[sound_name]:

			return true

	return false
