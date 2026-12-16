## Interactive 2D Starter Demo — PixelVfxPlayer + MagicCircleCaster
## Click any pixel VFX card to spawn it with synced SFX & hit-frame pulse.
## Click the bottom altar pad (or press [C]) to cast the 2D additive magic circle.
## Shortcuts: [1-4] Cast VFX · [C] Cast Circle · [Space] Replay All · [M] Mute · [Tab] 3D Demo
extends Node2D

const CIRCLE_2D_SCENE := preload("res://samples/magic_circle/fire-pentagram_2d.tscn")
const IDS: Array[String] = ["fireball", "abyss_crush", "sword_slash", "heal_chime"]
const CARD_W := 270.0
const CARD_H := 230.0
const CARD_GAP := 20.0
const ORIGIN := Vector2(70.0, 96.0)

var muted: bool = false
var _active_vfx: Dictionary = {}
var _active_circle: AnimatedSprite2D = null
var _card_rects: Array[Rect2] = []
var _circle_rect := Rect2(70.0, 352.0, 1140.0, 326.0)
var _hit_badges: Array[ColorRect] = []
var _hit_labels: Array[Label] = []
var _status_label: Label = null


func _ready() -> void:
	AurumStarterVfx.register_all()
	_build_ui()
	for i in IDS.size():
		_cast_vfx(i, false)
	_cast_circle()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.075, 0.06, 0.105, 1.0)
	bg.size = Vector2(1280, 720)
	add_child(bg)

	var hdr := Label.new()
	hdr.text = "Aurum VFX Starter — 2D Demo  |  Click tile [1-4]  |  [C] Cast Circle  |  [Space] Replay  |  [M] SFX  |  [Tab] 3D"
	hdr.position = Vector2(70, 24)
	hdr.add_theme_font_size_override("font_size", 18)
	hdr.add_theme_color_override("font_color", Color(0.90, 0.72, 0.29, 1.0))
	add_child(hdr)

	_status_label = Label.new()
	_status_label.text = "SFX: ON  |  Click any VFX or the summoning pad below"
	_status_label.position = Vector2(70, 56)
	_status_label.add_theme_font_size_override("font_size", 14)
	_status_label.add_theme_color_override("font_color", Color(0.74, 0.70, 0.76, 1.0))
	add_child(_status_label)

	for i in IDS.size():
		var eid := IDS[i]
		var info := PixelVfxPlayer.get_effect_info(eid)
		var pos := ORIGIN + Vector2(i * (CARD_W + CARD_GAP), 0.0)
		var rect := Rect2(pos, Vector2(CARD_W, CARD_H))
		_card_rects.append(rect)

		var card := ColorRect.new()
		card.position = rect.position
		card.size = rect.size
		card.color = Color(0.115, 0.095, 0.16, 1.0)
		add_child(card)

		var badge := ColorRect.new()
		badge.position = rect.position + Vector2(12, 12)
		badge.size = Vector2(96, 24)
		badge.color = Color(0.18, 0.15, 0.24, 1.0)
		add_child(badge)
		_hit_badges.append(badge)

		var b_lbl := Label.new()
		var is_loop := bool(info.get("loop", false))
		var hf := int(info.get("hit_frame", -1))
		b_lbl.text = "LOOP" if is_loop else ("HIT f" + str(hf))
		b_lbl.position = badge.position + Vector2(8, 2)
		b_lbl.add_theme_font_size_override("font_size", 13)
		b_lbl.add_theme_color_override("font_color", Color(0.82, 0.78, 0.88, 1.0))
		add_child(b_lbl)
		_hit_labels.append(b_lbl)

		var lbl := Label.new()
		lbl.text = "[" + str(i + 1) + "] " + str(info.get("name", eid)) + " · " + str(info.get("category", "fx"))
		lbl.position = rect.position + Vector2(12, rect.size.y - 30)
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", Color(0.92, 0.89, 0.84, 1.0))
		add_child(lbl)

	var pad := ColorRect.new()
	pad.position = _circle_rect.position
	pad.size = _circle_rect.size
	pad.color = Color(0.095, 0.08, 0.135, 1.0)
	add_child(pad)

	var pad_lbl := Label.new()
	pad_lbl.text = "[C] MagicCircleCaster.spawn_2d() — Fire Pentagram (24f cast -> 48f loop -> fade out, additive blend)"
	pad_lbl.position = _circle_rect.position + Vector2(16, 14)
	pad_lbl.add_theme_font_size_override("font_size", 15)
	pad_lbl.add_theme_color_override("font_color", Color(0.90, 0.72, 0.29, 1.0))
	add_child(pad_lbl)


func _cast_vfx(idx: int, with_sfx: bool = true) -> void:
	if idx < 0 or idx >= IDS.size():
		return
	var eid := IDS[idx]
	if _active_vfx.has(idx) and is_instance_valid(_active_vfx[idx]):
		(_active_vfx[idx] as PixelVfxPlayer).stop_and_free()

	var info := PixelVfxPlayer.get_effect_info(eid)
	var is_loop := bool(info.get("loop", false))
	var hf := int(info.get("hit_frame", -1))
	_hit_badges[idx].color = Color(0.18, 0.15, 0.24, 1.0)
	_hit_labels[idx].text = "LOOP" if is_loop else ("HIT f" + str(hf))

	var rect := _card_rects[idx]
	var center := rect.position + Vector2(rect.size.x * 0.5, rect.size.y * 0.5)
	var fx := PixelVfxPlayer.spawn_id(self, eid, center, with_sfx and (not muted), 2.25, false)
	if not is_loop:
		var slot := idx
		fx.hit_reached.connect(func(id: StringName) -> void:
			if slot < _hit_badges.size():
				_hit_badges[slot].color = Color(0.75, 0.42, 0.14, 1.0)
				_hit_labels[slot].text = "HIT! " + str(id)
		)
	_active_vfx[idx] = fx


func _cast_circle() -> void:
	if _active_circle != null and is_instance_valid(_active_circle):
		_active_circle.queue_free()
	var center := _circle_rect.position + _circle_rect.size * 0.5 + Vector2(0.0, 12.0)
	_active_circle = MagicCircleCaster.spawn_2d(CIRCLE_2D_SCENE, self, center, 2.2, 0.25, 0.45, true, Color.WHITE, 0.95)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var mp: Vector2 = event.position
		for i in _card_rects.size():
			if _card_rects[i].has_point(mp):
				_cast_vfx(i, true)
				_status_label.text = "Cast PixelVfxPlayer: " + IDS[i] + (" (muted)" if muted else "")
				return
		if _circle_rect.has_point(mp):
			_cast_circle()
			_status_label.text = "Cast MagicCircleCaster.spawn_2d: fire-pentagram"
			return
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE:
			for i in IDS.size():
				_cast_vfx(i, i == 0)
			_cast_circle()
			_status_label.text = "Replayed all 2D effects + magic circle"
		elif event.keycode == KEY_C:
			_cast_circle()
			_status_label.text = "Cast MagicCircleCaster.spawn_2d: fire-pentagram"
		elif event.keycode == KEY_M:
			muted = not muted
			_status_label.text = "SFX: OFF" if muted else "SFX: ON"
		elif event.keycode == KEY_TAB:
			get_tree().change_scene_to_file("res://demo/demo_3d.tscn")
		elif event.keycode >= KEY_1 and event.keycode <= KEY_4:
			var slot: int = event.keycode - KEY_1
			_cast_vfx(slot, true)
			_status_label.text = "Cast PixelVfxPlayer: " + IDS[slot]
