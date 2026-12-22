class_name BossData
extends Resource
## Ein Zwischenboss: ein Körper und ein Kopf mit je einer Fähigkeit. Endbosse nehmen
## den Körper des einen und setzen den Kopf eines anderen auf.

## Namensanfang der Sprites, siehe tools/make_boss_sprites.py.
@export var id := &""
@export var title := ""
## Leer: Es gibt nur den Kopf, für Endbosse.
@export var body_skill: BossSkill
@export var head_skill: BossSkill

@export_group("Körper")
@export var speed := 60.0
## 0: geht ganz heran.
@export var keep_distance := 0.0
## Zieht auf diesem Abstand Kreise.
@export var orbits := false
