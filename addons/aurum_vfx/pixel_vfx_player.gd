## PixelVfxPlayer — One-line 2D pixel-art VFX + synchronized SFX spawner for Godot 4.
##
## Features:
##   - Works with any SpriteFrames + AudioStream via `PixelVfxPlayer.spawn(...)`
##   - Also supports named effect catalogs via `register_effect()` / `spawn_id(...)`
##   - Enforces crisp nearest-neighbor pixel filtering (`TEXTURE_FILTER_NEAREST`)
##   - Emits `hit_reached(effect_id)` strictly once at exact impact `hit_frame`
##   - Waits for BOTH animation and audio completion before `queue_free()`
##
## Usage (direct SpriteFrames):
##   var fx := PixelVfxPlayer.spawn(self, frames, target.global_position, sfx, 3, 2.0)
##   fx.hit_reached.connect(func(_id): target.take_damage(25))
##
## Usage (registered catalog ID):
##   AurumStarterVfx.register_all()
##   var fx := PixelVfxPlayer.spawn_id(self, "sword_slash", target.global_position, true, 2.0)
##   fx.hit_reached.connect(func(_id): target.take_damage(25))
class_name PixelVfxPlayer
extends AnimatedSprite2D

## Emitted once when a one-shot effect reaches its exact peak impact frame (hit_frame).
signal hit_reached(effect_id: StringName)

## Emitted when an effect finishes playing its animation (before optional auto-free).
signal effect_finished(effect_id: StringName)

static var _registry: Dictionary = {}

var effect_id: StringName = &""
var hit_frame: int = -1
var auto_free: bool = true
var _hit_emitted: bool = false
var _anim_done: bool = false
var _audio_done: bool = true
var _audio_player: AudioStreamPlayer = null


## Register a single effect path bundle under `id`.
static func register_effect(
	id: String,
	frames_path: String,
	sfx_path: String = "",
	p_hit_frame: int = -1,
	loop: bool = false,
	meta: Dictionary = {}
) -> void:
	var entry := meta.duplicate()
	entry["frames"] = frames_path
	entry["sfx"] = sfx_path
	entry["hit_frame"] = p_hit_frame
	entry["loop"] = loop
	_registry[id] = entry


## Register multiple effects from `{ "id": { "frames": ..., "sfx": ..., "hit_frame": ..., "loop": ... } }`.
static func register_catalog(entries: Dictionary) -> void:
	for id_key in entries:
		var info: Dictionary = entries[id_key]
		_registry[str(id_key)] = info.duplicate()


static func has_effect(id: String) -> bool:
	return _registry.has(id)


static func get_effect_info(id: String) -> Dictionary:
	if _registry.has(id):
		return (_registry[id] as Dictionary).duplicate()
	return {}


static func list_effects() -> PackedStringArray:
	var keys := PackedStringArray()
	for k in _registry.keys():
		keys.append(str(k))
	keys.sort()
	return keys


static func clear_registry() -> void:
	_registry.clear()


## Spawn any SpriteFrames + optional AudioStream under `parent` at `pos` (local position).
static func spawn(
	parent: Node,
	frames: SpriteFrames,
	pos: Vector2,
	sfx: AudioStream = null,
	p_hit_frame: int = -1,
	scale_factor: float = 1.0,
	auto_free_one_shot: bool = true,
	effect_id_str: String = "",
	audio_bus: StringName = &"Master"
) -> PixelVfxPlayer:
	assert(parent != null, "PixelVfxPlayer.spawn: parent must not be null")
	assert(frames != null, "PixelVfxPlayer.spawn: frames must not be null")

	var anim_name := &"default"
	if not frames.has_animation(anim_name):
		var names := frames.get_animation_names()
		assert(names.size() > 0, "PixelVfxPlayer.spawn: SpriteFrames has no animations")
		anim_name = names[0]

	var is_loop := frames.get_animation_loop(anim_name)
	var node := PixelVfxPlayer.new()
	node.effect_id = StringName(effect_id_str)
	node.hit_frame = p_hit_frame
	node.auto_free = auto_free_one_shot and (not is_loop)
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.position = pos
	node.scale = Vector2.ONE * scale_factor
	node.sprite_frames = frames
	node.animation = anim_name
	parent.add_child(node)

	if sfx != null:
		var ap := AudioStreamPlayer.new()
		ap.stream = sfx
		if AudioServer.get_bus_index(audio_bus) >= 0:
			ap.bus = audio_bus
		node._audio_player = ap
		node._audio_done = false
		ap.finished.connect(node._on_audio_finished)
		node.add_child(ap)
		if ap.is_inside_tree():
			ap.play()
		else:
			ap.autoplay = true

	node.frame_changed.connect(node._on_frame_changed)
	node.animation_finished.connect(node._on_animation_finished)
	node.play(anim_name)
	if p_hit_frame == 0:
		# Defer frame-0 emission so callers can connect `hit_reached` right after `spawn()`.
		node._check_hit_frame.call_deferred()
	elif p_hit_frame > 0:
		node._check_hit_frame()
	return node


## Spawn a registered effect by ID (`register_effect` / `register_catalog`).
static func spawn_id(
	parent: Node,
	effect_id_str: String,
	pos: Vector2,
	play_sfx: bool = true,
	scale_factor: float = 1.0,
	auto_free_one_shot: bool = true,
	audio_bus: StringName = &"Master"
) -> PixelVfxPlayer:
	assert(_registry.has(effect_id_str), "Unknown PixelVfxPlayer effect_id: " + effect_id_str)
	var info: Dictionary = _registry[effect_id_str]
	var frames := load(str(info["frames"])) as SpriteFrames
	assert(frames != null, "Failed to load SpriteFrames: " + str(info["frames"]))
	var sfx: AudioStream = null
	var sfx_path := str(info.get("sfx", ""))
	if play_sfx and not sfx_path.is_empty():
		sfx = load(sfx_path) as AudioStream
	var p_hit_frame := int(info.get("hit_frame", -1))
	return spawn(parent, frames, pos, sfx, p_hit_frame, scale_factor, auto_free_one_shot, effect_id_str, audio_bus)


func _on_frame_changed() -> void:
	_check_hit_frame()


func _check_hit_frame() -> void:
	if not _hit_emitted and hit_frame >= 0 and frame >= hit_frame:
		_hit_emitted = true
		hit_reached.emit(effect_id)


func _on_animation_finished() -> void:
	_anim_done = true
	effect_finished.emit(effect_id)
	if auto_free:
		visible = false
		_try_free()


func _on_audio_finished() -> void:
	_audio_done = true
	_try_free()


func _try_free() -> void:
	if auto_free and _anim_done and _audio_done:
		queue_free()


## Stop a looping or active effect (and its audio) and free it cleanly.
func stop_and_free() -> void:
	if _audio_player != null and is_instance_valid(_audio_player):
		_audio_player.stop()
	queue_free()
