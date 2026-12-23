class_name RewardShow
extends Node2D
## Zeigt nach dem Endboss nacheinander, was der Sieg gebracht hat: Pixel fliegen vom
## Spieler zum HP-Balken, lassen ihn wachsen und füllen ihn ganz auf, dann steigen die XP der Waffe, dann
## erscheint die neue Waffe. Was es nicht gab, fällt weg.
## Verbucht ist da schon alles, hier wird nur angezeigt.

signal health_arrived
signal level_gained
signal weapon_shown
signal finished

## Erst zerfällt der Boss.
const START_PAUSE := 0.9
const PIXELS := 140
## In dieser Zeit lösen sich alle Pixel vom Spieler.
const STREAM_TIME := 1.1
## So lange ist ein einzelner unterwegs.
const FLY_TIME := 0.8
## So weit sprühen sie erst zur Seite, bevor es sie zum Balken zieht.
const SPRAY := 60.0
const FLASH_FADE := 5.0
const HEALTH_HOLD := 0.8
const COOL_TIME := 0.4
const PANEL_FADE := 0.2
const XP_TIME := 1.1
const XP_HOLD := 1.1
const WEAPON_HOLD := 1.8
const PANEL_SIZE := Vector2(172, 50)
const PANEL_TOP := 48.0
const WEAPON_ZOOM := 2.0
const RAYS := 12

enum Page { NONE, XP, WEAPON }

var _reward: Progress.Reward
## HP, die der Spieler dazubekommen hat: die neuen und alles, was fehlte.
var _healed := 0
var _hud: Hud
## Gibt die Stelle des Spielers im Bild zurück.
var _source: Callable
var _time := 0.0

## Sekunden seit dem ersten Pixel.
var _stream := 0.0
var _starts: Array[Vector2] = []
var _bends: Array[Vector2] = []
var _arrived := 0

var _page := Page.NONE
var _alpha := 0.0
var _xp := 0.0
var _level := 0
var _level_flash := 0.0


func _init(reward: Progress.Reward, healed: int, hud: Hud, source: Callable) -> void:
	_reward = reward
	_healed = healed
	_hud = hud
	_source = source
	# Der Balken wächst erst, wenn die Pixel ankommen.
	hud.pending_health = reward.health
	hud.pending_healing = healed
	_xp = reward.xp_before
	_level = reward.level_before


func _ready() -> void:
	var steps := create_tween()
	steps.tween_interval(START_PAUSE)
	if _reward.health:
		var seconds := STREAM_TIME + FLY_TIME
		steps.tween_property(self, "_stream", seconds, seconds)
		steps.tween_interval(HEALTH_HOLD)
		steps.tween_property(_hud, "fresh_health", 0.0, COOL_TIME)
	if _reward.xp:
		_open_page(steps, Page.XP)
		steps.tween_method(_count_xp, float(_reward.xp_before),
			float(_reward.xp_before + _reward.xp), XP_TIME).set_trans(Tween.TRANS_SINE)
		_close_page(steps, XP_HOLD)
	if _reward.new_weapon:
		steps.tween_callback(weapon_shown.emit)
		_open_page(steps, Page.WEAPON)
		_close_page(steps, WEAPON_HOLD)
	steps.tween_callback(finished.emit)
	steps.tween_callback(queue_free)


func _exit_tree() -> void:
	_hud.pending_health = 0.0
	_hud.pending_healing = 0.0
	_hud.fresh_health = 0.0
	_hud.flash = 0.0


func _process(delta: float) -> void:
	_time += delta
	_level_flash = maxf(0.0, _level_flash - 2.0 * delta)
	_hud.flash = maxf(0.0, _hud.flash - FLASH_FADE * delta)
	if _stream > 0.0:
		_move_pixels()
	queue_redraw()


func _open_page(steps: Tween, page: Page) -> void:
	steps.tween_callback(func() -> void: _page = page)
	steps.tween_property(self, "_alpha", 1.0, PANEL_FADE)


func _close_page(steps: Tween, hold: float) -> void:
	steps.tween_interval(hold)
	steps.tween_property(self, "_alpha", 0.0, PANEL_FADE)
	steps.tween_callback(func() -> void: _page = Page.NONE)


func _count_xp(xp: float) -> void:
	_xp = xp
	# Gerechnet wird mit ganzen XP, dazwischen gleitet nur der Balken.
	var level := Progress.level_at(floori(xp + 0.001))
	if level > _level:
		_level = level
		_level_flash = 1.0
		level_gained.emit()


# --- Pixel zum HP-Balken ---

func _move_pixels() -> void:
	while _starts.size() < PIXELS and _launch_time(_starts.size()) <= _stream:
		var body := Vector2(randf_range(-7, 7), randf_range(-9, 9))
		_starts.append(_source.call() + body)
		_bends.append(Vector2.from_angle(randf() * TAU) * randf_range(0.4, 1.0) * SPRAY)
	var arrived := 0
	while arrived < _starts.size() and _age(arrived) >= 1.0:
		arrived += 1
	if arrived == _arrived:
		return
	if _arrived == 0:
		health_arrived.emit()
	_arrived = arrived
	_hud.flash = 1.0
	var share := float(arrived) / PIXELS
	_hud.fresh_health = _healed * share
	_hud.pending_health = _reward.health * (1.0 - share)
	_hud.pending_healing = _healed * (1.0 - share)


func _launch_time(pixel: int) -> float:
	return STREAM_TIME * pixel / PIXELS


## Anteil des Wegs, den ein Pixel hinter sich hat. Alle sind gleich lang unterwegs.
func _age(pixel: int) -> float:
	return (_stream - _launch_time(pixel)) / FLY_TIME


func _pixel_at(pixel: int, age: float) -> Vector2:
	var bar := _hud.player_bar()
	var goal := Vector2(bar.end.x - 2.0, bar.get_center().y)
	var start := _starts[pixel]
	var way := smoothstep(0.0, 1.0, age) * age
	return start.lerp(goal, way) + _bends[pixel] * sin(PI * sqrt(age)) * (1.0 - way)


func _draw_pixels() -> void:
	for i in range(_arrived, _starts.size()):
		var age := clampf(_age(i), 0.0, 1.0)
		var tint := Glow.GOLD if i % 3 else Fonts.STONE
		var size := Vector2.ONE * (3 if i % 3 == 1 else 2)
		for step: int in [2, 1]:
			var before := _pixel_at(i, maxf(0.0, age - 0.035 * step))
			draw_rect(Rect2(before.round(), Vector2.ONE * 2), Color(tint, 0.35 / step))
		draw_rect(Rect2(_pixel_at(i, age).round(), size), tint)


func _draw_health_gain() -> void:
	var bar := _hud.player_bar()
	var since := _stream - FLY_TIME
	var rise := roundf(6.0 * (1.0 - minf(1.0, since * 4.0)))
	_draw_text(Vector2(bar.end.x + 8, bar.end.y - 3 + rise), "+%d HP" % _reward.health, Glow.GOLD_BRIGHT)


# --- Tafeln ---

func _draw() -> void:
	if _arrived > 0 and _page == Page.NONE:
		_draw_health_gain()
	if _stream > 0.0:
		_draw_pixels()
	match _page:
		Page.XP: _draw_xp(_open_panel())
		Page.WEAPON: _draw_weapon(_open_panel())


func _open_panel() -> Rect2:
	var middle := get_viewport_rect().size.x / 2.0
	var area := Rect2(Vector2(roundf(middle - PANEL_SIZE.x / 2.0), PANEL_TOP), PANEL_SIZE)
	draw_rect(area, Color(Hud.INK, _alpha))
	draw_rect(area.grow(-0.5), Color(Glow.GOLD.lerp(Color.WHITE, _level_flash), _alpha), false, 1.0)
	return area


func _draw_xp(area: Rect2) -> void:
	var weapon := _reward.weapon
	PixelArt.draw(self, weapon.floor_sprite, area.position + Vector2(24, 25), Color(1, 1, 1, _alpha))
	var left := area.position.x + 46
	var right := area.end.x - 10
	_draw_text(Vector2(left, area.position.y + 15), weapon.title, Fonts.STONE)
	_draw_right(Vector2(right, area.position.y + 15), "Level %d" % _level,
		Fonts.STONE.lerp(Color.WHITE, _level_flash))
	var share := 1.0
	if _level < Progress.MAX_LEVEL:
		share = (_xp - Progress.xp_for_level(_level)) / Progress.level_cost(_level + 1)
	# Auf der Tafel gibt es keine Deckkraft für den Balken, sie blendet nur kurz.
	if _alpha >= 1.0:
		Hud.draw_bar(self, Rect2(left, area.position.y + 20, right - left, 9), share, _level_flash)
	_draw_text(Vector2(left, area.position.y + 42), "+%d XP" % _reward.xp, Glow.GOLD_BRIGHT)
	if _level > _reward.level_before:
		_draw_right(Vector2(right, area.position.y + 42), "+%d%% Schaden" % roundi(
			100 * Progress.DAMAGE_PER_LEVEL * (_level - _reward.level_before)), Glow.GOLD_BRIGHT)


func _draw_weapon(area: Rect2) -> void:
	var weapon := _reward.new_weapon
	var middle := area.position + Vector2(30, 25)
	for i in RAYS:
		# Funken, die von der Waffe wegfliegen.
		var age := fposmod(_time * 0.8 + i * 0.37, 1.0)
		var spark := Vector2.from_angle(TAU * i / RAYS + _time * 0.5) * lerpf(8.0, 34.0, age)
		draw_rect(Rect2((middle + spark).round(), Vector2.ONE * 2), Color(Glow.GOLD, _alpha * (1.0 - age)))
	draw_set_transform(middle, 0.0, Vector2.ONE * WEAPON_ZOOM)
	PixelArt.draw(self, weapon.floor_sprite, Vector2.ZERO, Color(1, 1, 1, _alpha))
	draw_set_transform(Vector2.ZERO)
	var left := area.position.x + 66
	_draw_text(Vector2(left, area.position.y + 18), "Neue Waffe", Glow.GOLD_BRIGHT)
	Fonts.draw(self, Fonts.TITLE, Vector2(left, area.position.y + 39), weapon.title, Color(1, 1, 1, _alpha))


func _draw_text(at: Vector2, text: String, tint: Color) -> void:
	Fonts.draw(self, Fonts.SMALL, at, text, Color(tint, 1.0 if _page == Page.NONE else _alpha))


func _draw_right(at: Vector2, text: String, tint: Color) -> void:
	var width := Fonts.SMALL.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, Fonts.SMALL.fixed_size).x
	_draw_text(at - Vector2(width, 0), text, tint)
