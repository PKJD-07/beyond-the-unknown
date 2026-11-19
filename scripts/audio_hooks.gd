extends Node
## Autoload "AudioHooks". Plays every sound in the game, except the monster's
## growl, which is an AudioStreamPlayer2D on the creature (so it fades with distance).
## Most sounds react to GameManager signals. Two events have no signal, so
## their scripts call us directly: creature.gd (creature_returned) and
## trap_door.gd (play_sfx "denied"). Buses (Master, Music, SFX) are in default_bus_layout.tres.

# ---- Tuning (sound only, no effect on gameplay) ----
const MUSIC_FADE_SECONDS := 2.0     # music fades out this long on win / game over
const MUSIC_SILENT_DB := -40.0      # "faded out" volume, then the music stops
const LAND_DELAY_SECONDS := 0.4     # land plays when the screen is back (hud.gd fade is 0.1 + 0.3 s)
const FOOTSTEP_PITCH_MIN := 0.95    # footsteps get a new random pitch every time they start
const FOOTSTEP_PITCH_MAX := 1.05
const HEART_FAR := 400.0            # monster further than this: no heartbeat
const HEART_NEAR := 100.0           # monster closer than this: loudest heartbeat
const HEART_QUIET_DB := -24.0       # volume just inside HEART_FAR
const HEART_LOUD_DB := 0.0          # volume at HEART_NEAR
const HEART_SLOW_PITCH := 0.9       # pitch just inside HEART_FAR
const HEART_FAST_PITCH := 1.4       # pitch at HEART_NEAR (faster beat)
const SILENT_DB := -80.0            # used to mute a loop without stopping it

const BGM := preload("res://audio/music/bgm.ogg")
const FOOTSTEP := preload("res://audio/sfx/footstep.ogg")
const HEARTBEAT := preload("res://audio/sfx/heartbeat.ogg")

# One-shot sounds by name. Each gets its own player, so different sounds can overlap.
const ONE_SHOTS := {
	"drop": preload("res://audio/sfx/drop.wav"),
	"land": preload("res://audio/sfx/land.wav"),
	"risky_sting": preload("res://audio/sfx/risky_sting.wav"),
	"monster_fall": preload("res://audio/sfx/monster_fall.wav"),
	"monster_return": preload("res://audio/sfx/monster_return.wav"),
	"death": preload("res://audio/sfx/death.wav"),
	"cell_pickup": preload("res://audio/sfx/cell_pickup.wav"),
	"exit_unlock": preload("res://audio/sfx/exit_unlock.wav"),
	"win": preload("res://audio/sfx/win.wav"),
	"game_over": preload("res://audio/sfx/game_over.wav"),
	"denied": preload("res://audio/sfx/denied.wav"),
}

var _music: AudioStreamPlayer
var _music_tween: Tween
var _footstep: AudioStreamPlayer
var _heartbeat: AudioStreamPlayer
var _sfx := {}  # sound name (String) -> AudioStreamPlayer


func _ready() -> void:
	_music = _make_player(BGM, &"Music")
	_footstep = _make_player(FOOTSTEP, &"SFX")
	_heartbeat = _make_player(HEARTBEAT, &"SFX")
	_heartbeat.volume_db = SILENT_DB
	_heartbeat.play()  # always running; _update_heartbeat sets the volume
	for sound_name in ONE_SHOTS:
		_sfx[sound_name] = _make_player(ONE_SHOTS[sound_name], &"SFX")
	# Signals are listed in docs/CONTRACT.md.
	GameManager.player_died.connect(_on_player_died)
	GameManager.player_dropped.connect(_on_player_dropped)
	GameManager.creature_gone.connect(_on_creature_gone)
	GameManager.cells_changed.connect(_on_cells_changed)
	GameManager.exit_unlocked.connect(_on_exit_unlocked)
	GameManager.game_over.connect(_on_game_over)
	_start_music()


## A non-positional player for one stream, added as our child.
func _make_player(stream: AudioStream, bus: StringName) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = bus
	add_child(player)
	return player


## Play a one-shot by name (a key of ONE_SHOTS). Restarts it if already playing.
func play_sfx(sound_name: String) -> void:
	var player: AudioStreamPlayer = _sfx[sound_name]
	player.play()


func _process(_delta: float) -> void:
	_update_footsteps()
	_update_heartbeat()


## Footsteps loop while the player moves. The player sets velocity to zero when
## standing still, dying or after the game ends, so that stops them too.
func _update_footsteps() -> void:
	var player := get_tree().get_first_node_in_group("player") as CharacterBody2D
	var moving := player != null and player.velocity != Vector2.ZERO
	if moving and not _footstep.playing:
		_footstep.pitch_scale = randf_range(FOOTSTEP_PITCH_MIN, FOOTSTEP_PITCH_MAX)
		_footstep.play()
	elif not moving and _footstep.playing:
		_footstep.stop()


## Heartbeat: silent beyond HEART_FAR, louder and faster as the monster gets
## closer, loudest from HEART_NEAR. Silent while the monster is hidden (gone)
## and after the game ends.
func _update_heartbeat() -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	var creature := get_tree().get_first_node_in_group("creature") as Node2D
	if player == null or creature == null or not creature.visible or GameManager.is_over:
		_heartbeat.volume_db = SILENT_DB
		return
	var distance := player.global_position.distance_to(creature.global_position)
	# closeness: 0 at HEART_FAR (or further), 1 at HEART_NEAR (or closer)
	var closeness := clampf((HEART_FAR - distance) / (HEART_FAR - HEART_NEAR), 0.0, 1.0)
	if closeness == 0.0:
		_heartbeat.volume_db = SILENT_DB
	else:
		_heartbeat.volume_db = lerpf(HEART_QUIET_DB, HEART_LOUD_DB, closeness)
	_heartbeat.pitch_scale = lerpf(HEART_SLOW_PITCH, HEART_FAST_PITCH, closeness)


## Start the music from the beginning at full volume (game start and restart).
func _start_music() -> void:
	if _music_tween:
		_music_tween.kill()  # stop a fade-out that is still running
	_music.volume_db = 0.0  # the Music bus itself is at -8 dB
	_music.play()


## Title screen calls this. Starts the music if it stopped or is fading out
## (after a win or game over). If it is playing, it keeps going without a jump.
func ensure_music() -> void:
	var fading := _music_tween != null and _music_tween.is_running()
	if fading or not _music.playing:
		_start_music()


## Fade the music out, then stop it.
func _fade_out_music() -> void:
	if _music_tween:
		_music_tween.kill()
	_music_tween = create_tween()
	_music_tween.tween_property(_music, "volume_db", MUSIC_SILENT_DB, MUSIC_FADE_SECONDS)
	_music_tween.tween_callback(_music.stop)


func _on_player_died(_deaths_here: int) -> void:
	play_sfx("death")


## Drop now; land (and the risky sting) once the HUD fade is over.
func _on_player_dropped(_position: Vector2, risky: bool) -> void:
	play_sfx("drop")
	await get_tree().create_timer(LAND_DELAY_SECONDS).timeout
	play_sfx("land")
	if risky:
		play_sfx("risky_sting")


## The monster fell in: fall sound, and its growl stops until it comes back.
func _on_creature_gone(_seconds: float) -> void:
	play_sfx("monster_fall")
	var growl := _creature_growl()
	if growl != null:
		growl.stop()


## creature.gd calls this when the monster reappears (emerge frame):
## after falling in, or after resting.
func creature_returned() -> void:
	play_sfx("monster_return")
	var growl := _creature_growl()
	if growl != null and not growl.playing:
		growl.play()  # it was stopped while the monster was gone


## The Growl player on the monster, or null if there is no monster.
func _creature_growl() -> AudioStreamPlayer2D:
	var creature := get_tree().get_first_node_in_group("creature")
	if creature == null:
		return null
	return creature.get_node("Growl") as AudioStreamPlayer2D


## collected 0 only comes from GameManager.start_new_game(): a restart.
func _on_cells_changed(collected: int, _needed: int) -> void:
	if collected == 0:
		_start_music()
	else:
		play_sfx("cell_pickup")


func _on_exit_unlocked() -> void:
	play_sfx("exit_unlock")


func _on_game_over(won: bool, _reason: String) -> void:
	_fade_out_music()
	if won:
		play_sfx("win")
	else:
		play_sfx("game_over")
