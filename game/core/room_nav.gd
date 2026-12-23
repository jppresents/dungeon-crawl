class_name RoomNav
extends RefCounted
## Kennt alle Hindernisse eines Raums und findet Wege darum herum. Rechnet nur, ohne
## Physik. Gegner fragen über [method Enemy.approach], Türen kennt es nicht.

const CELL := 8.0
## Wer eine Wand schon berührt, soll an ihr entlang noch freie Bahn haben.
const TOUCH_SLACK := 1.0
## So weit wird höchstens nach einem freien Feld gesucht, in Feldern.
const MAX_SEARCH := 12

## Begehbare Fläche des Raums, in Weltkoordinaten wie alles hier.
var area: Rect2

var _boxes: Array[Rect2] = []
## x, y und Radius.
var _circles: Array[Vector3] = []
## Je Körpergröße ein eigenes Raster, entsteht beim ersten Bedarf.
var _grids: Dictionary[int, AStarGrid2D] = {}


func _init(wanted_area: Rect2) -> void:
	area = wanted_area


func add_box(box: Rect2) -> void:
	_boxes.append(box)
	_grids.clear()


func add_circle(center: Vector2, radius: float) -> void:
	_circles.append(Vector3(center.x, center.y, radius))
	_grids.clear()


## Hat ein Kreis mit [param radius] hier Platz?
func is_free(point: Vector2, radius: float) -> bool:
	if not area.grow(-radius).has_point(point):
		return false
	for box in _boxes:
		if point.distance_squared_to(point.clamp(box.position, box.end)) < radius * radius:
			return false
	for circle in _circles:
		if point.distance_to(Vector2(circle.x, circle.y)) < circle.z + radius:
			return false
	return true


## [param point] selbst oder die nächste Stelle, an der Platz ist.
func free_spot(point: Vector2, radius: float) -> Vector2:
	if is_free(point, radius):
		return point
	var grid := _grid(radius)
	var cell := _free_cell(grid, point)
	return grid.get_point_position(cell) if grid.is_in_boundsv(cell) else area.get_center()


## Kommt ein Kreis mit [param radius] geradeaus von [param from] nach [param to]?
func is_straight_free(from: Vector2, to: Vector2, radius: float) -> bool:
	var gap := maxf(0.0, radius - TOUCH_SLACK)
	var lane := Rect2(from, Vector2.ZERO).expand(to).grow(gap)
	for circle in _circles:
		var center := Vector2(circle.x, circle.y)
		if lane.grow(circle.z).has_point(center) and center.distance_to(
				Geometry2D.get_closest_point_to_segment(center, from, to)) < circle.z + gap:
			return false
	for box in _boxes:
		if lane.intersects(box) and _is_box_near(box, from, to, gap):
			return false
	return true


## Weg für einen Kreis mit [param radius], ohne den Startpunkt. Ist das Ziel zugestellt,
## führt er zur nächsten freien Stelle. Leer heißt: kein Weg.
func path(from: Vector2, to: Vector2, radius: float) -> PackedVector2Array:
	var grid := _grid(radius)
	var start := _free_cell(grid, from)
	var goal := _free_cell(grid, to)
	if not grid.is_in_boundsv(start) or not grid.is_in_boundsv(goal):
		return PackedVector2Array()
	return grid.get_point_path(start, goal)


## Fernster Punkt des Weges, der sich geradeaus erreichen lässt. Ohne Weg [param from].
func next_corner(from: Vector2, to: Vector2, radius: float) -> Vector2:
	var points := path(from, to, radius)
	if points.is_empty():
		return from
	var corner := points[0]
	for point in points:
		if not is_straight_free(from, point, radius):
			# Der erste Punkt darf etwas verdeckt sein, wenn man in einer Ecke klemmt.
			if from.distance_to(corner) > CELL / 2.0:
				break
		corner = point
	return corner


static func _is_box_near(box: Rect2, from: Vector2, to: Vector2, gap: float) -> bool:
	var corners: Array[Vector2] = [box.position, Vector2(box.end.x, box.position.y),
		box.end, Vector2(box.position.x, box.end.y)]
	for i in 4:
		if Geometry2D.segment_intersects_segment(from, to, corners[i], corners[(i + 1) % 4]) != null:
			return true
		if corners[i].distance_to(Geometry2D.get_closest_point_to_segment(corners[i], from, to)) < gap:
			return true
	for point: Vector2 in [from, to]:
		if point.distance_to(point.clamp(box.position, box.end)) < gap:
			return true
	return false


func _grid(radius: float) -> AStarGrid2D:
	var size := ceili(radius)
	if size in _grids:
		return _grids[size]
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(Vector2i.ZERO, Vector2i((area.size / CELL).floor()))
	grid.cell_size = Vector2.ONE * CELL
	grid.offset = area.position + Vector2.ONE * CELL / 2.0
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	grid.fill_solid_region(grid.region)
	grid.fill_solid_region(_cells(grid, area.grow(-size)), false)
	for box in _boxes:
		grid.fill_solid_region(_cells(grid, box.grow(size)))
	for circle in _circles:
		var reach := circle.z + size
		var center := Vector2(circle.x, circle.y)
		var cells := _cells(grid, Rect2(center, Vector2.ZERO).grow(reach))
		for x in range(cells.position.x, cells.end.x):
			for y in range(cells.position.y, cells.end.y):
				if grid.get_point_position(Vector2i(x, y)).distance_to(center) < reach:
					grid.set_point_solid(Vector2i(x, y))
	_grids[size] = grid
	return grid


## Felder, deren Mitte in [param box] liegt.
static func _cells(grid: AStarGrid2D, box: Rect2) -> Rect2i:
	var first := Vector2i(((box.position - grid.offset) / CELL).ceil())
	var last := Vector2i(((box.end - grid.offset) / CELL).floor())
	return Rect2i(first, (last - first + Vector2i.ONE).max(Vector2i.ZERO)).intersection(grid.region)


## Nächstes freies Feld um [param point], sucht in wachsenden Ringen. Ohne Treffer (-1, -1).
static func _free_cell(grid: AStarGrid2D, point: Vector2) -> Vector2i:
	var last := grid.region.size - Vector2i.ONE
	var middle := Vector2i(((point - grid.offset) / CELL).round()).clamp(Vector2i.ZERO, last)
	if not grid.is_point_solid(middle):
		return middle
	var best := -Vector2i.ONE
	var shortest := INF
	for ring in range(1, MAX_SEARCH + 1):
		# Ecken eines Rings liegen weiter weg als die Seiten des nächsten.
		if ring * CELL - CELL > shortest:
			break
		for x in range(-ring, ring + 1):
			for y in range(-ring, ring + 1):
				var cell := middle + Vector2i(x, y)
				if maxi(absi(x), absi(y)) != ring or not grid.is_in_boundsv(cell) \
						or grid.is_point_solid(cell):
					continue
				var distance := grid.get_point_position(cell).distance_to(point)
				if distance < shortest:
					shortest = distance
					best = cell
	return best
