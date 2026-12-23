extends SceneTree
## Aufruf: ./start.sh teleport [Seed] [Tier]
## Startet einen Dungeon mit besiegtem Miniboss neben dem aktiven Portal. Den Miniboss
## gibt es ab Tier 3.

const DEFAULT_TIER := 3
const DISTANCE := Vector2(-50, 0)


func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	var args := OS.get_cmdline_user_args()
	Dungeon.start_new(args[0].to_int() if args else randi_range(1, Dungeon.MAX_SEED),
		args[1].to_int() if args.size() > 1 else DEFAULT_TIER)
	Dungeon.run.miniboss_beaten = true
	change_scene_to_file("res://levels/dungeon/dungeon.tscn")
	while current_scene == null or not current_scene.is_node_ready():
		await process_frame
	var player := (current_scene as Dungeon).player
	player.position += Dungeon.PORTAL_OFFSET + DISTANCE
	player.reset_physics_interpolation()
