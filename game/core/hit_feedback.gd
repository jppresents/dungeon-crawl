class_name HitFeedback
extends Node
## Gibt Treffern Gewicht: Kamerawackeln und eine kurze Trefferpause.
## Gemeinsam für alle Level, hier wird das Trefferfeedback abgestimmt.

const HIT_SHAKE := 3.0
const HIT_PAUSE := 0.06
const KILL_SHAKE := 5.0
const KILL_PAUSE := 0.1
const HURT_SHAKE := 7.0
const HURT_PAUSE := 0.1
## Tempo des Spiels während der Trefferpause.
const PAUSE_TIME_SCALE := 0.05

var _camera: FollowCamera


func _init(player: Player, camera: FollowCamera) -> void:
	_camera = camera
	player.landed_hit.connect(_on_player_landed_hit)
	player.hurt.connect(_on_player_hurt)


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _on_player_landed_hit(target: Actor) -> void:
	if target.is_dead():
		_play(KILL_SHAKE, KILL_PAUSE)
	else:
		_play(HIT_SHAKE, HIT_PAUSE)


func _on_player_hurt() -> void:
	_play(HURT_SHAKE, HURT_PAUSE)


func _play(shake: float, pause: float) -> void:
	_camera.shake(shake)
	Engine.time_scale = PAUSE_TIME_SCALE
	get_tree().create_timer(pause, false, false, true).timeout.connect(_resume)


func _resume() -> void:
	Engine.time_scale = 1.0
