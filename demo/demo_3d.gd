## Interactive 3D Starter Demo — MagicCircleCaster.spawn_3d()
## Spawns three Fire Pentagram instances side-by-side with isolated per-instance tints.
## Shortcuts: [Space] / Click Recast · [Tab] Switch back to 2D Demo
extends Node3D

const CIRCLE_3D_SCENE := preload("res://samples/magic_circle/fire-pentagram_3d.tscn")
const TINTS: Array[Color] = [
	Color(1.0, 1.0, 1.0, 1.0),
	Color(0.35, 0.85, 1.0, 1.0),
	Color(0.82, 0.48, 1.0, 1.0),
]
const OFFSETS_X: Array[float] = [-2.7, 0.0, 2.7]

var _circles: Array[MeshInstance3D] = []
var _timer: Timer = null


func _ready() -> void:
	_build_overlay()
	_cast_all()
	_timer = Timer.new()
	_timer.wait_time = 5.4
	_timer.autostart = true
	_timer.timeout.connect(_cast_all)
	add_child(_timer)


func _build_overlay() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var lbl := Label.new()
	lbl.text = "Aurum VFX Starter — 3D MagicCircleCaster (per-instance ShaderMaterial tint)  |  [Space] Recast  |  [Tab] 2D Demo"
	lbl.position = Vector2(36, 24)
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_color", Color(0.90, 0.72, 0.29, 1.0))
	layer.add_child(lbl)


func _cast_all() -> void:
	for c in _circles:
		if is_instance_valid(c):
			c.queue_free()
	_circles.clear()

	for i in TINTS.size():
		var circle := MagicCircleCaster.spawn_3d(CIRCLE_3D_SCENE, self, 2.2, TINTS[i], 1.5, 0.25, 0.45, true)
		circle.position = Vector3(OFFSETS_X[i], 0.02, 0.0)
		circle.scale = Vector3.ONE * 1.15
		_circles.append(circle)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_cast_all()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE:
			_cast_all()
		elif event.keycode == KEY_TAB:
			get_tree().change_scene_to_file("res://demo/demo_2d.tscn")
