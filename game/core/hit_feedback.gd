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
var _player: Player
## Nur im Koop: wer gerade stockt.
var _paused: Array[Actor] = []


func _init(player: Player, camera: FollowCamera) -> void:
	_camera = camera
	_player = player
	player.landed_hit.connect(_on_player_landed_hit)
	player.hurt.connect(_on_player_hurt)


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _on_player_landed_hit(target: Actor) -> void:
	if target.is_dead():
		_play(KILL_SHAKE, KILL_PAUSE, target)
	else:
		_play(HIT_SHAKE, HIT_PAUSE, target)


func _on_player_hurt() -> void:
	_play(HURT_SHAKE, HURT_PAUSE)


func _play(shake: float, pause: float, target: Actor = null) -> void:
	_camera.shake(shake)
	if Coop.session:
		_play_alone(pause, target)
		return
	Engine.time_scale = PAUSE_TIME_SCALE
	get_tree().create_timer(pause, false, false, true).timeout.connect(_resume)


## Im Koop darf die Zeit nicht stocken. Nur die eigene Figur und das Bild des
## Getroffenen halten kurz inne.
func _play_alone(pause: float, target: Actor) -> void:
	_resume_alone()
	_paused = [_player]
	if target:
		_paused.append(target)
	_player.set_physics_process(false)
	for actor in _paused:
		_set_pace(actor, PAUSE_TIME_SCALE)
	get_tree().create_timer(pause).timeout.connect(_resume_alone)


func _resume_alone() -> void:
	_player.set_physics_process(true)
	for actor: Variant in _paused:
		if is_instance_valid(actor):
			_set_pace(actor, 1.0)
	_paused.clear()


func _set_pace(actor: Actor, pace: float) -> void:
	var view := actor.get_node("View") as ActorView
	view.pace_scale = pace


func _resume() -> void:
	Engine.time_scale = 1.0
