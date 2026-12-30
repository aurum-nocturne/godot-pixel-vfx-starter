# Aurum VFX Starter for Godot 4

Lightweight MIT-licensed Godot 4 runtime for frame-accurate pixel VFX playback, runtime sprite-sheet slicing, and 2D/3D cast-to-loop magic circles — bundled with 5 commercial-ready starter effects and an interactive F5 demo.

Godot 4.3–4.6 | MIT Code License | CC BY 4.0 Bundled Starter Samples

![Aurum VFX Starter preview showing PixelVfxPlayer hit-frame signals and 2D/3D MagicCircleCaster](docs/preview.gif)

---

## Quick Start

### 1. Run the Demo
Clone or download this repository, open `project.godot` in Godot 4.3–4.6, and press **F5**.

| Input | Action |
|---|---|
| Click tile / `[1]`–`[4]` | Spawn the 4 bundled pixel VFX |
| `[C]` | Cast the 2D `fire-pentagram` magic circle |
| `[Space]` | Replay all active demo effects |
| `[M]` | Mute / unmute SFX |
| `[Tab]` | Switch between 2D and 3D demo scenes |

### 2. Use in Your Own Project
1. Copy `addons/aurum_vfx/` into your project at `res://addons/aurum_vfx/`.
2. *(Optional)* Enable **Aurum VFX Starter** in **Project → Project Settings → Plugins**, or use the `class_name` types directly (`PixelVfxPlayer`, `PixelSheetLoader`, `MagicCircleCaster`).
3. *(Optional)* Copy `samples/` if you want to use the 5 bundled starter effects.

---

## Repository Structure

```text
godot-pixel-vfx-starter/
├── LICENSE                         # MIT License (code, shaders, scenes, addon)
├── project.godot                   # Open in Godot 4.3+ and press F5
├── addons/aurum_vfx/
│   ├── plugin.cfg                  # EditorPlugin metadata ("Aurum VFX Starter" v1.0.1)
│   ├── plugin.gd
│   ├── icon.svg
│   ├── pixel_vfx_player.gd         # class_name PixelVfxPlayer extends AnimatedSprite2D
│   ├── sprite_sheet_loader.gd      # class_name PixelSheetLoader extends RefCounted
│   ├── magic_circle_caster.gd      # class_name MagicCircleCaster extends RefCounted
│   └── shaders/
│       └── magic_circle_flipbook.gdshader
├── docs/
│   ├── .gdignore                   # Keeps README/store media out of Godot project imports
│   ├── assetlib_icon.png           # 256x256 Asset Library icon
│   ├── preview.gif                 # Animated README preview
│   └── social_preview.png          # 1280x640 social card
├── samples/
│   ├── ASSET_LICENSE.txt           # CC BY 4.0 (5 bundled starter samples only)
│   ├── pixel_vfx/
│   │   ├── starter_catalog.gd      # class_name AurumStarterVfx (registers the 4 pixel VFX)
│   │   ├── sprites/<id>_sheet.png  # 4 horizontal 64x64 strips (32-color palette)
│   │   ├── sfx/<id>.ogg            # 4 stereo OGG Vorbis SFX normalized to -14 LUFS
│   │   └── frames/<id>.tres        # Pre-sliced SpriteFrames
│   └── magic_circle/
│       ├── fire-pentagram.png      # 8x6 loop sheet (48 frames, 256x256 per cell)
│       ├── fire-pentagram_cast.png # 8x3 one-shot cast sheet (24 frames, 256x256 per cell)
│       ├── fire-pentagram.tres     # SpriteFrames ("cast" 24f + "loop" 48f @ 12 fps)
│       ├── fire-pentagram_2d.tscn  # Additive AnimatedSprite2D
│       └── fire-pentagram_3d.tscn  # Additive 2x2 QuadMesh + flipbook ShaderMaterial
├── demo/
│   ├── demo_2d.tscn / demo_2d.gd   # Main F5 scene: 4 pixel VFX + 2D magic circle + hit-frame flash
│   └── demo_3d.tscn / demo_3d.gd   # 3D glow demo: 3 differently-tinted circles side-by-side
└── tests/
    └── verify_starter.gd           # Headless Godot 4 test script (verified on Godot 4.6.1)
```

---

## API Reference

### 1. `PixelVfxPlayer` — Direct Spawn

Use any `SpriteFrames` resource (pre-saved `.tres` or built at runtime via `PixelSheetLoader`) with an optional `AudioStream`:

```gdscript
PixelVfxPlayer.spawn(
	parent: Node,
	frames: SpriteFrames,
	pos: Vector2,
	sfx: AudioStream = null,
	hit_frame: int = -1,
	scale_factor: float = 1.0,
	auto_free_one_shot: bool = true,
	effect_id_str: String = "",
	audio_bus: StringName = &"Master"
) -> PixelVfxPlayer
```

Example paired with `PixelSheetLoader`:

```gdscript
var sheet := preload("res://my_slash_sheet.png")
var frames := PixelSheetLoader.build_sprite_frames(sheet, Vector2i(64, 64), 10, 16.0, false)
var fx := PixelVfxPlayer.spawn(self, frames, target.global_position, my_sfx, 3, 2.0)
fx.hit_reached.connect(func(_id): target.take_damage(25))
```

Why this exists:
- **Exact hit-frame signaling:** `hit_reached` emits **strictly once** when the animation reaches `hit_frame`, avoiding damage applied on frame `0` or frame-number polling inside `_process`.
- **Unclipped audio & pixel-crisp lifecycle:** One-shot nodes wait for **both** the sprite animation and the `AudioStreamPlayer` to finish before calling `queue_free()`, preventing cut-off impact tails. `TEXTURE_FILTER_NEAREST` is enforced per node, and looping effects remain alive until you call `fx.stop_and_free()`.

---

### 2. `PixelVfxPlayer` — Registry / Catalog Spawn

Register effects once at startup (via `AurumStarterVfx.register_all()` for the bundled samples or your own catalog) and spawn by string ID:

```gdscript
AurumStarterVfx.register_all()
var fx := PixelVfxPlayer.spawn_id(self, "abyss_crush", target.global_position, true, 2.0)
fx.hit_reached.connect(func(_id): target.take_damage(40))
```

Registry methods on `PixelVfxPlayer`:
- `register_effect(id, frames_path, sfx_path = "", hit_frame = -1, loop = false, meta = {})`
- `register_catalog(entries)`
- `has_effect(id)`
- `get_effect_info(id)`
- `list_effects()`
- `clear_registry()`

---

### 3. `PixelSheetLoader` — Runtime Strip & Grid Slicer

Slices horizontal strips (`columns = 0`) or multi-row sprite grids into a `SpriteFrames` resource at runtime using `AtlasTexture`:

```gdscript
PixelSheetLoader.build_sprite_frames(
	sheet: Texture2D,
	frame_size: Vector2i,
	frame_count: int,
	fps: float = 12.0,
	loop: bool = false,
	columns: int = 0,
	anim_name: StringName = &"default"
) -> SpriteFrames
```

---

### 4. `MagicCircleCaster` — 2D & 3D Cast-to-Loop with Per-Instance Tints

#### 3D Signature

```gdscript
MagicCircleCaster.spawn_3d(
	scene: PackedScene,
	parent: Node3D,
	hold: float = 1.5,
	tint: Color = Color.WHITE,
	peak: float = 1.5,
	fade_in: float = 0.25,
	fade_out: float = 0.4,
	play_cast: bool = true
) -> MeshInstance3D
```

`spawn_3d` automatically calls `.duplicate()` on the instance's `ShaderMaterial` so tinting one circle never mutates other active circles on screen. It drives the shader's `clock` uniform through the 24-frame draw-in `cast` phase into the seamless 48-frame `loop`, fades intensity down, and calls `queue_free()`.

```gdscript
const CIRCLE_3D := preload("res://samples/magic_circle/fire-pentagram_3d.tscn")
MagicCircleCaster.spawn_3d(CIRCLE_3D, self, 2.0, Color(0.35, 0.75, 1.0), 1.8)
```

#### 2D Signature

```gdscript
MagicCircleCaster.spawn_2d(
	scene: PackedScene,
	parent: Node,
	at: Vector2,
	hold: float = 1.5,
	fade_in: float = 0.25,
	fade_out: float = 0.4,
	play_cast: bool = true,
	tint: Color = Color.WHITE,
	scale_factor: float = 1.0
) -> AnimatedSprite2D
```

```gdscript
const CIRCLE_2D := preload("res://samples/magic_circle/fire-pentagram_2d.tscn")
MagicCircleCaster.spawn_2d(CIRCLE_2D, self, caster.global_position, 2.0, 0.25, 0.4, true, Color(1.0, 0.6, 0.2), 1.0)
```

---

## Bundled Free Starter Samples (5 Effects)

| ID | Type | Frames & FPS | Timing / Behavior | Source Pack |
|---|---|---|---|---|
| `fireball` | 64x64 Pixel Projectile + OGG SFX | 12 frames @ 14 fps | Seamless loop | Pixel Spell & Hit VFX Vol.1 |
| `abyss_crush` | 64x64 Pixel Impact + OGG SFX | 10 frames @ 15 fps | One-shot (`hit_frame = 2`) | Pixel Spell & Hit VFX Vol.2 |
| `sword_slash` | 64x64 Pixel Melee Slash + OGG SFX | 10 frames @ 16 fps | One-shot (`hit_frame = 3`) | Pixel Spell & Hit VFX Vol.3 |
| `heal_chime` | 64x64 Pixel Status Buff + OGG SFX | 14 frames @ 12 fps | Seamless loop | Pixel Spell & Hit VFX Vol.3 |
| `fire-pentagram` | 256x256 Magic Circle (2D & 3D) | 24f cast + 48f loop @ 12 fps | Additive blend (`cast -> loop`) | Magic Circle VFX Vol.1 |

---

## Headless Verification

Verified on Godot 4.6.1:

```bash
godot --headless --path . --import
godot --headless --path . --script res://tests/verify_starter.gd
```

---

## Full Paid Packs & Companion Free Tools

This repository includes the MIT Godot 4 runtime and 5 free sample effects. Full libraries built on the same 32-color palette, frame timing conventions, and Godot 4 player interface are available separately on itch.io:

### Asset Packs & Bundles
- **[Pixel Spell & Hit VFX Vol.1–3 Complete Trilogy Bundle](https://itch.io/s/231495/pixel-spell-hit-vfx-vol1-3-trilogy-bundle-48-fx)** — **48 combat, spell, melee & status VFX + 48 synced SFX** (16 per volume across Fire/Ice/Lightning/Arcane, Holy/Shadow/Poison/Nature, and Melee Slashes/Impacts/Status Loops) — **$10.99** (instead of $14.97)
  - Individual packs (**$4.99** list; each includes a free 4-effect sample):
    - [Vol.1 (Fire, Ice, Lightning, Arcane)](https://usasori-data.itch.io/pixel-spell-hit-vfx-vol1)
    - [Vol.2 (Holy, Shadow, Poison, Nature)](https://usasori-data.itch.io/pixel-spell-hit-vfx-vol2)
    - [Vol.3 (Melee, Slashes, Impacts & Status Buffs)](https://usasori-data.itch.io/pixel-spell-hit-vfx-vol3)
- **[Godot 4 Combat & Magic VFX Bundle (9 Packs, 114 FX)](https://itch.io/s/233458/godot-4-combat-magic-vfx-bundle-9-packs-114-fx)** — All **66 animated magic circles** (Magic Circle VFX Vol.1–6) + **48 Pixel Spell & Hit VFX + 48 synced SFX** (Vol.1–3) — **$19.99** (instead of $47.91)
  - [Magic Circle VFX Vol.1–6 Complete Bundle (66 circles)](https://itch.io/s/214497/magic-circle-vfx-complete-vol16-66-animated-circles)
  - [Magic Circle VFX Vol.1](https://usasori-data.itch.io/magic-circle-vfx-vol1)
- **[Aurum Nocturne Complete Asset Megapack (19 Packs)](https://itch.io/s/233456/aurum-nocturne-complete-asset-megapack-19-packs)** — All 19 asset packs (Magic Circle VFX Vol.1–6, Pixel Spell & Hit VFX Vol.1–3, Arcane Curiosities Vol.1–6 [72 animated props], Millreach & Ashveil 32px tilesets, Arcane Grimoires Vol.1–2 [6 animated 3D spellbooks]) — **$39.99** (instead of $157.81)

### Free Browser Companion Tools & Notes
- **[Sprite Sheet Kit](https://tessarune.dev/tools/sprite-sheet-kit/)** — Client-side converter for GIF/strip → PNG sprite sheet, JSON metadata, Godot 4 `.tres` `SpriteFrames`, and palette extraction.
- **[Pixel Art Technique Notes](https://tessarune.dev/techniques/)** — Frame-level technical notes on pixel VFX, hit-frame timing, shared palettes, and shaders.
- **[Aurum Nocturne Catalog](https://aurum-nocturne.github.io/)** — Full index of available packs and tools.

---

## License

This repository uses a two-tier license:

- **Code, addon scripts, shaders, scenes, and tests** (`addons/`, `demo/`, `tests/`): **MIT License** — see [`LICENSE`](LICENSE).
- **Bundled starter art & SFX** (`samples/` — 5 effects only): **Creative Commons Attribution 4.0 International (CC BY 4.0)** — see [`samples/ASSET_LICENSE.txt`](samples/ASSET_LICENSE.txt). Free to share, modify, and use commercially with attribution (`Aurum Nocturne`). Full paid asset packs on itch.io are governed by their own commercial pack licenses.
