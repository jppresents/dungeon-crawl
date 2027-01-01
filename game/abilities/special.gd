class_name Special
extends Resource
## Spezialfähigkeit einer Waffe. Der Spieler lädt sie durch Schaden in Stufen auf und löst
## immer die höchste geladene aus. Diese Grundform führt nichts aus, Unterklassen je Waffe
## nutzen meist den normalen Angriffsablauf mit eigenen [AttackData].
## Alle Werte stehen in den .tres daneben. Schaden gilt für Waffenlevel 0.

## Power je Sekunde Angriff, der einen Gegner trifft. Langsame Waffen bekommen so je
## Treffer mehr und laden bei Dauerangriff gleich schnell. Ein Dolchtreffer gibt 10.
const POWER_PER_SECOND := 40.0
## So viel länger dauert jeder Treffer durch die Trefferpause, siehe HitFeedback.
const HIT_DELAY := 0.05

## Power, ab der jede Stufe bereit ist, von null an gezählt: 6 Dolchtreffer je Stufe.
## Jeder verlorene HP gibt einen Punkt.
@export var power_needed: Array[int] = [60, 120]

var player: Player
var stage := 0


## Eigene Kopie für einen Einsatz, denn sie merkt sich ihren Zustand.
func copy_for(user: Player, wanted_stage: int) -> Special:
	var result: Special = duplicate()
	result.player = user
	result.stage = wanted_stage
	return result


## Power für einen Treffer mit dem normalen Angriff [param data].
static func power_per_hit(data: AttackData) -> int:
	return roundi((data.duration() + HIT_DELAY) * POWER_PER_SECOND)


## Höchste Stufe, für die [param power] reicht, 0 heißt noch keine.
func stage_at(power: float) -> int:
	return power_needed.filter(func(needed: int) -> bool: return power >= needed).size()


func max_power() -> int:
	return power_needed.back()


## Ohne passendes Ziel bleibt die Power erhalten.
func can_start() -> bool:
	return true


func begin() -> void:
	pass


## In jedem Tick, nachdem der Spieler sich bewegt hat.
func tick(_delta: float) -> void:
	pass


func is_over() -> bool:
	return not player.attack.is_running()


## Vorbei oder abgebrochen.
func end() -> void:
	pass


## Ein Schlag dieser Fähigkeit hat getroffen.
func on_hit(_target: Actor) -> void:
	pass


## Solange ist der Spieler unverwundbar und geht durch Gegner hindurch.
func is_rushing() -> bool:
	return false


## Die Waffe fliegt gerade: Angreifen geht nicht, Laufen und Rollen schon.
func is_weapon_away() -> bool:
	return false


## Eigenes Bild für die Waffe in der Hand oder null.
func weapon_frame(_angle: float) -> Texture2D:
	return null


## Im ersten Tick, in dem der laufende Angriff trifft, und danach.
func _is_striking() -> bool:
	return player.attack.phase == AttackRunner.Phase.ACTIVE
