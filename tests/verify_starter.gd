extends SceneTree

const PIXEL_EXPECTED := [
	{"id": "fireball", "frames": 12, "fps": 14.0, "loop": true, "hit_frame": -1},
	{"id": "abyss_crush", "frames": 10, "fps": 15.0, "loop": false, "hit_frame": 2},
	{"id": "sword_slash", "frames": 10, "fps": 16.0, "loop": false, "hit_frame": 3},
	{"id": "heal_chime", "frames": 14, "fps": 12.0, "loop": true, "hit_frame": -1},
]


func _initialize() -> void:
	var failures := 0
	var root_2d := Node2D.new()
	var root_3d := Node3D.new()
	root.add_child(root_2d)
	root.add_child(root_3d)

	AurumStarterVfx.register_all()
	var reg_list := PixelVfxPlayer.list_effects()
	if reg_list.size() != 4:
		printerr("FAIL expected 4 registered effects, got ", reg_list.size())
		failures += 1

	# 1. Verify Pixel VFX SpriteFrames, OGG streams, spawn_id(), NEAREST filter, and hit_reached exact-frame emission
	for item in PIXEL_EXPECTED:
		var eid: String = item["id"]
		var sf := load("res://samples/pixel_vfx/frames/" + eid + ".tres") as SpriteFrames
		if sf == null:
			printerr("FAIL null SpriteFrames: ", eid)
			failures += 1
			continue
		if not sf.has_animation(&"default"):
			printerr("FAIL missing default animation: ", eid)
			failures += 1
			continue
		var fc := sf.get_frame_count(&"default")
		if fc != int(item["frames"]):
			printerr("FAIL frame count ", eid, " got=", fc, " expected=", item["frames"])
			failures += 1
		if sf.get_animation_loop(&"default") != bool(item["loop"]):
			printerr("FAIL loop flag ", eid)
			failures += 1
		for fi in fc:
			if sf.get_frame_texture(&"default", fi) == null:
				printerr("FAIL null AtlasTexture ", eid, " frame=", fi)
				failures += 1

		var sfx := load("res://samples/pixel_vfx/sfx/" + eid + ".ogg") as AudioStream
		if sfx == null or sfx.get_length() <= 0.05:
			printerr("FAIL invalid OGG stream: ", eid)
			failures += 1

		var fx := PixelVfxPlayer.spawn_id(root_2d, eid, Vector2.ZERO, true, 1.5, false)
		if fx == null or not fx.is_playing():
			printerr("FAIL PixelVfxPlayer.spawn_id: ", eid)
			failures += 1
			continue
		if fx.texture_filter != CanvasItem.TEXTURE_FILTER_NEAREST:
			printerr("FAIL texture_filter not NEAREST: ", eid)
			failures += 1

		var expected_hf: int = int(item["hit_frame"])
		if expected_hf >= 0:
			var emitted_frames := []
			fx.hit_reached.connect(func(_id: StringName) -> void: emitted_frames.append(fx.frame))
			for f in range(0, expected_hf + 2):
				fx.frame = f
				fx._on_frame_changed()
			if emitted_frames.size() != 1 or int(emitted_frames[0]) != expected_hf:
				printerr("FAIL hit_reached ", eid, " emitted=", emitted_frames, " expected=[", expected_hf, "]")
				failures += 1

		fx.stop_and_free()

	# 2. Verify PixelSheetLoader dynamic strip slicing + PixelVfxPlayer.spawn()
	var raw_sheet := load("res://samples/pixel_vfx/sprites/sword_slash_sheet.png") as Texture2D
	if raw_sheet == null:
		printerr("FAIL load sword_slash_sheet.png")
		failures += 1
	else:
		var dyn_sf := PixelSheetLoader.build_sprite_frames(raw_sheet, Vector2i(64, 64), 10, 16.0, false)
		if dyn_sf == null or dyn_sf.get_frame_count(&"default") != 10:
			printerr("FAIL PixelSheetLoader frame count")
			failures += 1
		else:
			for fi in 10:
				var atlas := dyn_sf.get_frame_texture(&"default", fi) as AtlasTexture
				if atlas == null or atlas.region != Rect2(fi * 64, 0, 64, 64):
					printerr("FAIL PixelSheetLoader Rect2 at frame ", fi)
					failures += 1
			var dyn_fx := PixelVfxPlayer.spawn(root_2d, dyn_sf, Vector2(10, 20), null, 3, 2.0, false, "dyn_slash")
			if dyn_fx == null or dyn_fx.scale != Vector2(2.0, 2.0):
				printerr("FAIL PixelVfxPlayer.spawn dynamic SpriteFrames")
				failures += 1
			else:
				dyn_fx.stop_and_free()

	# 3. Verify Magic Circle 2D & 3D resources and MagicCircleCaster material isolation
	var mc_frames := load("res://samples/magic_circle/fire-pentagram.tres") as SpriteFrames
	if mc_frames == null or not mc_frames.has_animation(&"cast") or not mc_frames.has_animation(&"loop"):
		printerr("FAIL fire-pentagram.tres missing cast/loop")
		failures += 1
	elif mc_frames.get_frame_count(&"cast") != 24 or mc_frames.get_frame_count(&"loop") != 48:
		printerr("FAIL fire-pentagram.tres unexpected frame counts")
		failures += 1

	var mc_2d_ps := load("res://samples/magic_circle/fire-pentagram_2d.tscn") as PackedScene
	var mc_3d_ps := load("res://samples/magic_circle/fire-pentagram_3d.tscn") as PackedScene
	if mc_2d_ps == null or mc_3d_ps == null:
		printerr("FAIL loading magic circle 2D/3D PackedScenes")
		failures += 1
	else:
		var spawned_2d := MagicCircleCaster.spawn_2d(mc_2d_ps, root_2d, Vector2(64, 64))
		if spawned_2d == null:
			printerr("FAIL MagicCircleCaster.spawn_2d")
			failures += 1

		var tint_a := Color(1.0, 0.4, 0.2, 1.0)
		var tint_b := Color(0.2, 0.8, 1.0, 1.0)
		var c1 := MagicCircleCaster.spawn_3d(mc_3d_ps, root_3d, 1.5, tint_a)
		var c2 := MagicCircleCaster.spawn_3d(mc_3d_ps, root_3d, 1.5, tint_b)
		if c1 == null or c2 == null:
			printerr("FAIL MagicCircleCaster.spawn_3d")
			failures += 1
		else:
			var m1 := c1.get_surface_override_material(0) as ShaderMaterial
			var m2 := c2.get_surface_override_material(0) as ShaderMaterial
			if m1 == null or m2 == null or m1 == m2:
				printerr("FAIL 3D ShaderMaterial not duplicated per instance")
				failures += 1
			elif m1.get_shader_parameter("tint") != tint_a or m2.get_shader_parameter("tint") != tint_b:
				printerr("FAIL 3D per-instance tint mismatch")
				failures += 1

	# 4. Verify interactive demo scenes load, enter tree (_ready runs), and free cleanly
	for demo_path in ["res://demo/demo_2d.tscn", "res://demo/demo_3d.tscn"]:
		var ps := load(demo_path) as PackedScene
		if ps == null:
			printerr("FAIL load demo scene: ", demo_path)
			failures += 1
		else:
			var inst := ps.instantiate()
			if inst == null:
				printerr("FAIL instantiate demo scene: ", demo_path)
				failures += 1
			else:
				root.add_child(inst)
				root.remove_child(inst)
				inst.free()

	root_2d.free()
	root_3d.free()
	print("STARTER_VERIFY_DONE effects=", reg_list.size(), " failures=", failures)
	quit(failures)
