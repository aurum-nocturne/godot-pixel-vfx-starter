## AurumStarterVfx — Registers the 4 bundled free sample VFX with PixelVfxPlayer.
class_name AurumStarterVfx
extends RefCounted

const EFFECTS: Dictionary = {
	"fireball": {
		"name": "Fireball",
		"frames": "res://samples/pixel_vfx/frames/fireball.tres",
		"sfx": "res://samples/pixel_vfx/sfx/fireball.ogg",
		"hit_frame": -1,
		"loop": true,
		"element": "fire",
		"category": "projectile",
	},
	"abyss_crush": {
		"name": "Abyss Crush",
		"frames": "res://samples/pixel_vfx/frames/abyss_crush.tres",
		"sfx": "res://samples/pixel_vfx/sfx/abyss_crush.ogg",
		"hit_frame": 2,
		"loop": false,
		"element": "shadow",
		"category": "impact",
	},
	"sword_slash": {
		"name": "Sword Slash",
		"frames": "res://samples/pixel_vfx/frames/sword_slash.tres",
		"sfx": "res://samples/pixel_vfx/sfx/sword_slash.ogg",
		"hit_frame": 3,
		"loop": false,
		"element": "steel",
		"category": "slash",
	},
	"heal_chime": {
		"name": "Heal Chime",
		"frames": "res://samples/pixel_vfx/frames/heal_chime.tres",
		"sfx": "res://samples/pixel_vfx/sfx/heal_chime.ogg",
		"hit_frame": -1,
		"loop": true,
		"element": "buff",
		"category": "buff",
	},
}


## Register all 4 starter effects into PixelVfxPlayer's registry.
static func register_all() -> void:
	PixelVfxPlayer.register_catalog(EFFECTS)
