extends Node3D
# The showroom: open the project in Godot and press F5. Left and right arrow keys switch boss.
const SPIN := 0.5                  # how fast the boss turns, in radians per second
const NAMES := ["Molgrath", "Scyrus", "The Conductor"]
const LOOK := [[5.0, 19.0], [4.6, 17.0], [3.2, 12.0]]    # for each boss: how high the camera looks, how far away it stands

var now := 0
@onready var bosses := [$Molgrath, $Scyrus, $Conductor]

func _ready() -> void:
	var glow := ShaderMaterial.new(); glow.shader = load("res://glow.gdshader")
	for b in bosses:
		for part: Node in b.find_children("*", "MeshInstance3D", true, false):
			if not (part.name.begins_with("core") and b == $Molgrath) and not part.name.begins_with("lamp"): part.material_override = glow
	show_boss(0)

func show_boss(i: int) -> void:
	now = posmod(i, bosses.size())
	for k in bosses.size(): bosses[k].visible = k == now
	$Camera.position = Vector3(0, LOOK[now][0] + 1.5, LOOK[now][1])
	$Camera.look_at(Vector3(0, LOOK[now][0], 0))
	$Name.text = NAMES[now] + "\n\u2190  \u2192  switch boss"

func _process(dt: float) -> void:
	bosses[now].rotate_y(SPIN * dt)
	if Input.is_action_just_pressed("ui_right"): show_boss(now + 1)
	if Input.is_action_just_pressed("ui_left"): show_boss(now - 1)
