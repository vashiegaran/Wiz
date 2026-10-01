# Godot Pattern Counter Prototype: Exact Implementation Specification

## 1. Purpose

Build a small playable Godot 4 prototype for a landscape magical pattern-counter game.

The prototype must use these seven image assets:

```text
arena.png
player_idle.png
player_attack.png
player_being_attack.png
triangle.png
diamond.png
rectangle.png
```

The asset base names are exactly:

```text
arena
player_idle
player_attack
player_being_attack
triangle
diamond
rectangle
```

Do not rename the assets in code. File names must be lowercase.

The prototype must prove this gameplay loop:

```text
1. Show the magical arena.
2. Show `player_idle.png` on the left platform.
3. Spawn one random shape spell at the right platform.
4. Move the spell from right to left toward the player.
5. Let the user press Triangle, Diamond, or Rectangle.
6. If the selected shape matches, show `player_attack.png` and dispel the spell.
7. If the selected shape is wrong, briefly lock all buttons.
8. If the spell reaches the player, show `player_being_attack.png` and count a miss.
9. Return the player to `player_idle.png` after either reaction.
10. Spawn the next spell.
11. Continue until the user restarts or closes the game.
```

This is a mechanics prototype. Do not add unrequested systems.

---

## 2. Engine and Project Requirements

Use:

```text
Engine: Godot 4.x
Language: GDScript
Renderer: Mobile
Primary orientation: Landscape
Logical viewport: 1280 x 720
Target aspect ratio: 16:9
```

Do not use Godot 3 syntax.

Do not use C#.

Do not install plugins.

Do not require third-party libraries.

---

## 3. Scope

### 3.1 Required

Implement all of the following:

- A 16:9 landscape game window.
- The arena image filling the game window.
- The idle player image placed on the left arena platform.
- Player state switching between idle, attack, and being attacked.
- One active incoming spell at a time.
- Three spell types: Triangle, Diamond, Rectangle.
- Random spell selection.
- Right-to-left spell movement.
- Three large counter buttons.
- Keyboard controls `1`, `2`, and `3` for desktop testing.
- Correct-match detection.
- A short correct-dispel animation.
- Wrong-input global lockout.
- Miss detection when a spell reaches the player.
- Score display.
- Correct-count display.
- Miss-count display.
- Short status messages.
- Restart button.
- Responsive scaling through Godot's viewport stretch settings.

### 3.2 Explicitly Excluded

Do not implement any of these in this prototype:

- Enemy character art.
- Enemy health.
- Player health.
- Damage numbers.
- Rounds or bouts.
- Player counterattack projectile.
- Story or dialogue.
- Character selection.
- Upgrades.
- Multiplayer.
- Online networking.
- Mobile vibration.
- Sound or music.
- Particle systems.
- Animated character sprite sheets; use the three discrete player state images instead.
- More than one simultaneous spell.
- More spell types.
- Dodge or movement controls.
- Automatic attacks.
- Save data.
- Menus other than restart.

The right platform remains empty. Incoming spells originate there as though an unseen opponent cast them.

---

## 4. Required Folder Structure

Create this exact structure:

```text
res://
├── project.godot
├── assets/
│   ├── arena.png
│   ├── player_idle.png
│   ├── player_attack.png
│   ├── player_being_attack.png
│   ├── triangle.png
│   ├── diamond.png
│   └── rectangle.png
├── scenes/
│   └── main.tscn
└── scripts/
    └── main.gd
```

Do not place the images in another folder.

Do not add spaces or uppercase letters to the asset file names.

---

## 5. Asset Requirements

### 5.1 `arena.png`

- Landscape magical arena image.
- Expected aspect ratio: 16:9.
- It contains a left platform and a right platform.
- It is the full-screen background.
- Do not modify the source image in code.
- Scale it to cover the viewport without distorting its aspect ratio.

### 5.2 `player_idle.png`

- Transparent PNG.
- Full-body player character.
- Character faces right.
- Place the character on the left platform.
- Do not horizontally flip the player.
- Keep the player's entire body visible.
- This is the default texture.
- Use it while waiting for a spell and while a spell approaches.
- Return to this texture after attack and hit reactions finish.

### 5.3 `player_attack.png`

- Transparent PNG.
- Same character, costume, direction, and approximate scale as `player_idle.png`.
- Use it immediately after the player chooses the correct matching spell.
- Keep it visible for `0.40` seconds.
- Return to `player_idle.png` afterward.

### 5.4 `player_being_attack.png`

- Transparent PNG.
- Same character, costume, direction, and approximate scale as `player_idle.png`.
- Use it only when an incoming spell reaches the player.
- Keep it visible for `0.45` seconds.
- Return to `player_idle.png` afterward.

### 5.5 `triangle.png`

- Transparent PNG.
- Incoming spell shape.
- Must remain recognizable while moving.

### 5.6 `diamond.png`

- Transparent PNG.
- Incoming spell shape.
- Must remain recognizable while moving.

### 5.7 `rectangle.png`

- Transparent PNG.
- Incoming spell shape.
- Must remain recognizable while moving.

### 5.8 Import Settings

For each PNG:

- Keep filtering enabled because the artwork is illustrated, not pixel art.
- Do not enable texture repeating.
- Use lossless compression if available.
- Preserve transparency for player and spell images.

---

## 6. Project Configuration

The project must use these logical dimensions:

```text
Viewport width: 1280
Viewport height: 720
Stretch mode: canvas_items
Stretch aspect: keep
```

The prototype must keep the 16:9 composition. On screens that are not exactly 16:9, letterboxing is acceptable. Do not stretch the image non-uniformly.

A minimal `project.godot` should contain equivalent settings:

```ini
[application]

config/name="Pattern Counter Prototype"
run/main_scene="res://scenes/main.tscn"

[display]

window/size/viewport_width=1280
window/size/viewport_height=720
window/size/window_width_override=1280
window/size/window_height_override=720
window/stretch/mode="canvas_items"
window/stretch/aspect="keep"

[rendering]

renderer/rendering_method="mobile"
renderer/rendering_method.mobile="mobile"
textures/default_filters/use_nearest_mipmap_filter=false
```

If Godot rewrites property ordering or adds generated values, that is acceptable. The behavior must remain equivalent.

---

## 7. Main Scene

Create `res://scenes/main.tscn`.

Use a `Node2D` root named `Main`.

Attach `res://scripts/main.gd` to the root.

The scene may contain only the root node because the script below creates all prototype nodes programmatically. This reduces manual editor setup and prevents node-path mistakes.

Use this scene content:

```ini
[gd_scene load_steps=2 format=3]

[ext_resource path="res://scripts/main.gd" type="Script" id="1_main"]

[node name="Main" type="Node2D"]
script = ExtResource("1_main")
```

Do not create a second gameplay scene.

---

## 8. Final Runtime Node Tree

The script must create this runtime hierarchy:

```text
Main                          Node2D
├── Arena                     TextureRect
├── World                     Node2D
│   ├── Player                Sprite2D
│   └── SpellLayer            Node2D
└── HUD                       CanvasLayer
    └── SafeArea              Control
        ├── TopBar            HBoxContainer
        │   ├── ScoreLabel    Label
        │   ├── Spacer        Control
        │   ├── StatusLabel   Label
        │   ├── Spacer2       Control
        │   └── StatsLabel    Label
        ├── ButtonPanel       PanelContainer
        │   └── CounterButtons HBoxContainer
        │       ├── TriangleButton Button
        │       ├── DiamondButton  Button
        │       └── RectangleButton Button
        └── RestartButton     Button
```

The currently active spell is created dynamically as a `Sprite2D` child of `SpellLayer`.

---

## 9. Coordinate System

All coordinates in this document use the fixed logical viewport `1280 x 720`.

Use these starting values:

```text
Arena center:                fills Rect2(0, 0, 1280, 720)
Left platform center:        approximately Vector2(320, 335)
Right platform center:       approximately Vector2(960, 335)
Player sprite position:      Vector2(320, 280)
Spell spawn position:        Vector2(930, 305)
Spell target position:       Vector2(390, 305)
Top HUD margin:              24 px
Bottom button margin:        24 px
Counter button size:         170 x 76 px minimum
```

The player sprite uses center anchoring, so its visual feet should end around the platform surface. The script scales the player to approximately `210 px` tall. If the supplied player image has unusual transparent padding, adjust only `PLAYER_POSITION` and `PLAYER_TARGET_HEIGHT` near the top of the script.

The spell moves through the open lane between the two platforms. It should not move along the very bottom of the arena.

---

## 10. Gameplay Constants

Use these values for the first test:

```text
First-spell delay:        1.0 seconds
Travel time:              2.5 seconds
Delay after correct:      0.50 seconds
Delay after miss:         0.75 seconds
Wrong-input lockout:      0.35 seconds
Correct dispel duration:  0.18 seconds
Attack pose duration:     0.40 seconds
Hit pose duration:        0.45 seconds
Wrong flash duration:     0.12 seconds
Status duration:          approximately 0.65 seconds
Correct score:            100 points
Spell maximum width:      230 px
Spell maximum height:     170 px
Player target height:     210 px
```

Keep these values together near the top of `main.gd` so they are easy to tune.

---

## 11. Spell Type Mapping

Use exactly this enum order:

```gdscript
enum SpellType {
    TRIANGLE,
    DIAMOND,
    RECTANGLE
}
```

Use this texture mapping:

```text
SpellType.TRIANGLE  -> res://assets/triangle.png
SpellType.DIAMOND   -> res://assets/diamond.png
SpellType.RECTANGLE -> res://assets/rectangle.png
```

Use this button mapping:

```text
Triangle button  -> SpellType.TRIANGLE
Diamond button   -> SpellType.DIAMOND
Rectangle button -> SpellType.RECTANGLE
```

Use this keyboard mapping:

```text
1 -> Triangle
2 -> Diamond
3 -> Rectangle
```

Do not change the order after implementation. Fixed ordering allows the player to build muscle memory.

---

## 12. Required `main.gd`

Create `res://scripts/main.gd` with the following implementation.

```gdscript
extends Node2D


enum SpellType {
    TRIANGLE,
    DIAMOND,
    RECTANGLE
}


const VIEWPORT_SIZE := Vector2(1280.0, 720.0)
const PLAYER_POSITION := Vector2(320.0, 280.0)
const SPELL_SPAWN_POSITION := Vector2(930.0, 305.0)
const SPELL_TARGET_POSITION := Vector2(390.0, 305.0)

const PLAYER_TARGET_HEIGHT := 210.0
const SPELL_MAXIMUM_SIZE := Vector2(230.0, 170.0)

const FIRST_SPELL_DELAY := 1.0
const SPELL_TRAVEL_TIME := 2.5
const NEXT_SPELL_DELAY_AFTER_CORRECT := 0.50
const NEXT_SPELL_DELAY_AFTER_MISS := 0.75
const WRONG_INPUT_LOCKOUT := 0.35
const DISPEL_DURATION := 0.18
const ATTACK_POSE_DURATION := 0.40
const HIT_POSE_DURATION := 0.45
const WRONG_FLASH_DURATION := 0.12
const STATUS_DURATION := 0.65
const SCORE_PER_CORRECT := 100

const ARENA_TEXTURE := preload("res://assets/arena.png")
const PLAYER_IDLE_TEXTURE := preload("res://assets/player_idle.png")
const PLAYER_ATTACK_TEXTURE := preload("res://assets/player_attack.png")
const PLAYER_BEING_ATTACK_TEXTURE := preload(
    "res://assets/player_being_attack.png"
)
const TRIANGLE_TEXTURE := preload("res://assets/triangle.png")
const DIAMOND_TEXTURE := preload("res://assets/diamond.png")
const RECTANGLE_TEXTURE := preload("res://assets/rectangle.png")

const SPELL_NAMES := {
    SpellType.TRIANGLE: "TRIANGLE",
    SpellType.DIAMOND: "DIAMOND",
    SpellType.RECTANGLE: "RECTANGLE"
}

const SPELL_TEXTURES := {
    SpellType.TRIANGLE: TRIANGLE_TEXTURE,
    SpellType.DIAMOND: DIAMOND_TEXTURE,
    SpellType.RECTANGLE: RECTANGLE_TEXTURE
}

var arena: TextureRect
var world: Node2D
var player: Sprite2D
var spell_layer: Node2D

var score_label: Label
var status_label: Label
var stats_label: Label
var triangle_button: Button
var diamond_button: Button
var rectangle_button: Button
var counter_buttons: Array[Button] = []

var active_spell: Sprite2D
var active_spell_type: SpellType = SpellType.TRIANGLE
var active_spell_tween: Tween
var active_spell_serial := 0

var score := 0
var correct_count := 0
var miss_count := 0
var input_locked := false
var game_started := false


func _ready() -> void:
    randomize()
    _build_arena()
    _build_world()
    _build_hud()
    _update_hud()
    _set_status("GET READY")
    game_started = true
    _schedule_next_spell(FIRST_SPELL_DELAY)


func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        match event.keycode:
            KEY_1:
                _on_counter_pressed(SpellType.TRIANGLE)
            KEY_2:
                _on_counter_pressed(SpellType.DIAMOND)
            KEY_3:
                _on_counter_pressed(SpellType.RECTANGLE)
            KEY_R:
                _restart_prototype()


func _build_arena() -> void:
    arena = TextureRect.new()
    arena.name = "Arena"
    arena.texture = ARENA_TEXTURE
    arena.position = Vector2.ZERO
    arena.size = VIEWPORT_SIZE
    arena.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    arena.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    arena.mouse_filter = Control.MOUSE_FILTER_IGNORE
    arena.z_index = -100
    add_child(arena)


func _build_world() -> void:
    world = Node2D.new()
    world.name = "World"
    add_child(world)

    player = Sprite2D.new()
    player.name = "Player"
    player.texture = PLAYER_IDLE_TEXTURE
    player.position = PLAYER_POSITION
    player.scale = _scale_texture_to_height(
        PLAYER_IDLE_TEXTURE,
        PLAYER_TARGET_HEIGHT
    )
    player.z_index = 10
    world.add_child(player)

    spell_layer = Node2D.new()
    spell_layer.name = "SpellLayer"
    spell_layer.z_index = 20
    world.add_child(spell_layer)


func _build_hud() -> void:
    var hud := CanvasLayer.new()
    hud.name = "HUD"
    add_child(hud)

    var safe_area := Control.new()
    safe_area.name = "SafeArea"
    safe_area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    safe_area.mouse_filter = Control.MOUSE_FILTER_PASS
    hud.add_child(safe_area)

    var top_bar := HBoxContainer.new()
    top_bar.name = "TopBar"
    top_bar.position = Vector2(24.0, 18.0)
    top_bar.size = Vector2(1232.0, 54.0)
    top_bar.add_theme_constant_override("separation", 14)
    safe_area.add_child(top_bar)

    score_label = Label.new()
    score_label.name = "ScoreLabel"
    score_label.custom_minimum_size = Vector2(260.0, 54.0)
    score_label.add_theme_font_size_override("font_size", 28)
    score_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    top_bar.add_child(score_label)

    var spacer := Control.new()
    spacer.name = "Spacer"
    spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    top_bar.add_child(spacer)

    status_label = Label.new()
    status_label.name = "StatusLabel"
    status_label.custom_minimum_size = Vector2(330.0, 54.0)
    status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    status_label.add_theme_font_size_override("font_size", 30)
    status_label.add_theme_color_override("font_color", Color("fff2b2"))
    top_bar.add_child(status_label)

    var spacer2 := Control.new()
    spacer2.name = "Spacer2"
    spacer2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    top_bar.add_child(spacer2)

    stats_label = Label.new()
    stats_label.name = "StatsLabel"
    stats_label.custom_minimum_size = Vector2(300.0, 54.0)
    stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    stats_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    stats_label.add_theme_font_size_override("font_size", 24)
    top_bar.add_child(stats_label)

    var button_panel := PanelContainer.new()
    button_panel.name = "ButtonPanel"
    button_panel.position = Vector2(329.0, 610.0)
    button_panel.size = Vector2(622.0, 92.0)
    button_panel.add_theme_stylebox_override("panel", _create_panel_style())
    safe_area.add_child(button_panel)

    var counter_buttons_container := HBoxContainer.new()
    counter_buttons_container.name = "CounterButtons"
    counter_buttons_container.add_theme_constant_override("separation", 18)
    counter_buttons_container.alignment = BoxContainer.ALIGNMENT_CENTER
    button_panel.add_child(counter_buttons_container)

    triangle_button = _create_counter_button("1  TRIANGLE")
    triangle_button.name = "TriangleButton"
    triangle_button.pressed.connect(
        _on_counter_pressed.bind(SpellType.TRIANGLE)
    )
    counter_buttons_container.add_child(triangle_button)

    diamond_button = _create_counter_button("2  DIAMOND")
    diamond_button.name = "DiamondButton"
    diamond_button.pressed.connect(
        _on_counter_pressed.bind(SpellType.DIAMOND)
    )
    counter_buttons_container.add_child(diamond_button)

    rectangle_button = _create_counter_button("3  RECTANGLE")
    rectangle_button.name = "RectangleButton"
    rectangle_button.pressed.connect(
        _on_counter_pressed.bind(SpellType.RECTANGLE)
    )
    counter_buttons_container.add_child(rectangle_button)

    counter_buttons = [
        triangle_button,
        diamond_button,
        rectangle_button
    ]

    var restart_button := Button.new()
    restart_button.name = "RestartButton"
    restart_button.text = "RESTART (R)"
    restart_button.position = Vector2(1090.0, 646.0)
    restart_button.size = Vector2(166.0, 50.0)
    restart_button.add_theme_font_size_override("font_size", 19)
    restart_button.pressed.connect(_restart_prototype)
    safe_area.add_child(restart_button)


func _create_counter_button(button_text: String) -> Button:
    var button := Button.new()
    button.text = button_text
    button.custom_minimum_size = Vector2(180.0, 68.0)
    button.focus_mode = Control.FOCUS_NONE
    button.add_theme_font_size_override("font_size", 21)
    return button


func _create_panel_style() -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.025, 0.035, 0.045, 0.82)
    style.border_color = Color(0.86, 0.70, 0.31, 0.88)
    style.set_border_width_all(2)
    style.set_corner_radius_all(8)
    style.content_margin_left = 16.0
    style.content_margin_right = 16.0
    style.content_margin_top = 10.0
    style.content_margin_bottom = 10.0
    return style


func _scale_texture_to_height(texture: Texture2D, target_height: float) -> Vector2:
    var texture_size := texture.get_size()
    if texture_size.y <= 0.0:
        return Vector2.ONE

    var uniform_scale := target_height / texture_size.y
    return Vector2(uniform_scale, uniform_scale)


func _set_player_texture(texture: Texture2D) -> void:
    player.texture = texture
    player.scale = _scale_texture_to_height(texture, PLAYER_TARGET_HEIGHT)


func _scale_texture_to_fit(texture: Texture2D, maximum_size: Vector2) -> Vector2:
    var texture_size := texture.get_size()
    if texture_size.x <= 0.0 or texture_size.y <= 0.0:
        return Vector2.ONE

    var width_scale := maximum_size.x / texture_size.x
    var height_scale := maximum_size.y / texture_size.y
    var uniform_scale := minf(width_scale, height_scale)
    return Vector2(uniform_scale, uniform_scale)


func _schedule_next_spell(delay_seconds: float) -> void:
    if not game_started:
        return

    await get_tree().create_timer(delay_seconds).timeout

    if game_started and not is_instance_valid(active_spell):
        _spawn_random_spell()


func _spawn_random_spell() -> void:
    if is_instance_valid(active_spell):
        return

    var spell_types: Array[SpellType] = [
        SpellType.TRIANGLE,
        SpellType.DIAMOND,
        SpellType.RECTANGLE
    ]

    active_spell_type = spell_types.pick_random()
    active_spell_serial += 1
    var spell_serial := active_spell_serial

    active_spell = Sprite2D.new()
    active_spell.name = "%sSpell" % SPELL_NAMES[active_spell_type]
    active_spell.texture = SPELL_TEXTURES[active_spell_type]
    active_spell.position = SPELL_SPAWN_POSITION
    active_spell.scale = _scale_texture_to_fit(
        active_spell.texture,
        SPELL_MAXIMUM_SIZE
    )
    active_spell.modulate = Color.WHITE
    active_spell.z_index = 20
    spell_layer.add_child(active_spell)

    _set_status("INCOMING: %s" % SPELL_NAMES[active_spell_type])

    active_spell_tween = create_tween()
    active_spell_tween.set_trans(Tween.TRANS_LINEAR)
    active_spell_tween.set_ease(Tween.EASE_IN_OUT)
    active_spell_tween.tween_property(
        active_spell,
        "position",
        SPELL_TARGET_POSITION,
        SPELL_TRAVEL_TIME
    )
    active_spell_tween.finished.connect(
        _on_spell_reached_player.bind(spell_serial)
    )


func _on_counter_pressed(counter_type: SpellType) -> void:
    if input_locked:
        return

    if not is_instance_valid(active_spell):
        return

    if counter_type == active_spell_type:
        _handle_correct_counter()
    else:
        _handle_wrong_counter(counter_type)


func _handle_correct_counter() -> void:
    input_locked = true
    _set_buttons_disabled(true)
    _set_player_texture(PLAYER_ATTACK_TEXTURE)

    if active_spell_tween:
        active_spell_tween.kill()
        active_spell_tween = null

    score += SCORE_PER_CORRECT
    correct_count += 1
    _update_hud()
    _set_status("CORRECT: %s" % SPELL_NAMES[active_spell_type])

    var spell_being_dispelled := active_spell
    active_spell = null

    var original_scale := spell_being_dispelled.scale
    var dispel_tween := create_tween()
    dispel_tween.set_parallel(true)
    dispel_tween.set_trans(Tween.TRANS_BACK)
    dispel_tween.set_ease(Tween.EASE_IN)
    dispel_tween.tween_property(
        spell_being_dispelled,
        "scale",
        original_scale * 0.05,
        DISPEL_DURATION
    )
    dispel_tween.tween_property(
        spell_being_dispelled,
        "modulate:a",
        0.0,
        DISPEL_DURATION
    )

    await dispel_tween.finished

    if is_instance_valid(spell_being_dispelled):
        spell_being_dispelled.queue_free()

    var remaining_attack_pose := maxf(
        0.0,
        ATTACK_POSE_DURATION - DISPEL_DURATION
    )
    await get_tree().create_timer(remaining_attack_pose).timeout

    _set_player_texture(PLAYER_IDLE_TEXTURE)

    input_locked = false
    _set_buttons_disabled(false)
    _schedule_next_spell(NEXT_SPELL_DELAY_AFTER_CORRECT)


func _handle_wrong_counter(counter_type: SpellType) -> void:
    input_locked = true
    _set_buttons_disabled(true)
    _set_status("WRONG: %s" % SPELL_NAMES[counter_type])

    if is_instance_valid(active_spell):
        var original_modulate := active_spell.modulate
        active_spell.modulate = Color(1.0, 0.28, 0.28, 1.0)
        await get_tree().create_timer(WRONG_FLASH_DURATION).timeout

        if is_instance_valid(active_spell):
            active_spell.modulate = original_modulate

    var remaining_lockout := maxf(
        0.0,
        WRONG_INPUT_LOCKOUT - WRONG_FLASH_DURATION
    )
    await get_tree().create_timer(remaining_lockout).timeout

    input_locked = false
    _set_buttons_disabled(false)


func _on_spell_reached_player(spell_serial: int) -> void:
    if spell_serial != active_spell_serial:
        return

    if not is_instance_valid(active_spell):
        return

    miss_count += 1
    _update_hud()
    _set_status("MISSED: %s" % SPELL_NAMES[active_spell_type])
    _set_player_texture(PLAYER_BEING_ATTACK_TEXTURE)

    var missed_spell := active_spell
    active_spell = null
    active_spell_tween = null

    var miss_tween := create_tween()
    miss_tween.set_parallel(true)
    miss_tween.tween_property(
        missed_spell,
        "modulate:a",
        0.0,
        0.16
    )
    miss_tween.tween_property(
        missed_spell,
        "scale",
        missed_spell.scale * 1.25,
        0.16
    )

    await miss_tween.finished

    if is_instance_valid(missed_spell):
        missed_spell.queue_free()

    var remaining_hit_pose := maxf(
        0.0,
        HIT_POSE_DURATION - 0.16
    )
    await get_tree().create_timer(remaining_hit_pose).timeout

    _set_player_texture(PLAYER_IDLE_TEXTURE)

    _schedule_next_spell(NEXT_SPELL_DELAY_AFTER_MISS)


func _set_buttons_disabled(disabled: bool) -> void:
    for button in counter_buttons:
        button.disabled = disabled


func _set_status(message: String) -> void:
    status_label.text = message

    var displayed_message := message
    _clear_status_later(displayed_message)


func _clear_status_later(expected_message: String) -> void:
    await get_tree().create_timer(STATUS_DURATION).timeout

    if status_label.text == expected_message:
        status_label.text = ""


func _update_hud() -> void:
    score_label.text = "SCORE  %06d" % score
    stats_label.text = "CORRECT %d    MISSED %d" % [
        correct_count,
        miss_count
    ]


func _restart_prototype() -> void:
    game_started = false
    active_spell_serial += 1

    if active_spell_tween:
        active_spell_tween.kill()
        active_spell_tween = null

    if is_instance_valid(active_spell):
        active_spell.queue_free()
        active_spell = null

    for spell_child in spell_layer.get_children():
        spell_child.queue_free()

    score = 0
    correct_count = 0
    miss_count = 0
    input_locked = false
    _set_player_texture(PLAYER_IDLE_TEXTURE)
    _set_buttons_disabled(false)
    _update_hud()
    _set_status("GET READY")

    game_started = true
    _schedule_next_spell(FIRST_SPELL_DELAY)
```

---

## 13. Important Implementation Notes

### 13.1 Indentation

GDScript requires consistent indentation. Use four spaces throughout the file. Do not mix tabs and spaces.

### 13.2 Preloads

The script uses `preload`. All seven image files must exist at the exact paths before Godot parses the script.

If the files do not exist, Godot will show parser or resource errors.

### 13.3 One Spell at a Time

Never spawn a second spell while `active_spell` is valid.

The guard is:

```gdscript
if is_instance_valid(active_spell):
    return
```

Do not remove this guard.

### 13.4 Spell Timing

The spell tween begins at:

```gdscript
Vector2(930.0, 305.0)
```

It ends at:

```gdscript
Vector2(390.0, 305.0)
```

The travel duration is:

```gdscript
2.5 seconds
```

The spell is missed only after its movement tween finishes.

### 13.5 Correct Counter

A correct input must:

1. Stop the movement tween.
2. Add 100 score.
3. Increment correct count.
4. Shrink and fade the spell.
5. Remove the spell.
6. Re-enable controls.
7. Spawn another spell after 0.5 seconds.

### 13.6 Wrong Counter

A wrong input must:

1. Keep the incoming spell moving.
2. Lock every counter button.
3. Briefly tint the spell red.
4. Show the wrong selected name.
5. Unlock buttons after 0.35 seconds.

Do not delete the spell after a wrong input.

Do not stop the spell tween after a wrong input.

### 13.7 Miss

A miss must:

1. Increment missed count.
2. Show the missed shape name.
3. Enlarge and fade the spell briefly.
4. Remove the spell.
5. Spawn the next spell after 0.75 seconds.

There is no health loss in this prototype.

### 13.8 Button Layout

Keep the button order:

```text
Triangle | Diamond | Rectangle
```

Do not randomize button positions.

### 13.9 Mobile Touch

Godot `Button` nodes already respond to touch. No custom touch code is needed for this prototype.

The three buttons are large and grouped near the bottom center. This supports landscape phone use.

---

## 14. First Run Procedure

After creating the project files:

1. Open the project in Godot 4.
2. Wait for all image imports to finish.
3. Open `res://scenes/main.tscn`.
4. Run the project with `F6` or `F5`.
5. Confirm the arena fills the window.
6. Confirm the player appears on the left platform.
7. Confirm a random spell appears after one second.
8. Confirm the spell moves from right to left.
9. Press the matching button.
10. Confirm the spell shrinks and disappears.
11. Press a wrong button on another spell.
12. Confirm all buttons lock briefly while the spell continues.
13. Do nothing for one spell.
14. Confirm the miss count increases.
15. Press `R` or the Restart button.
16. Confirm score and counts reset to zero.

---

## 15. Expected Visual Result

At runtime, the approximate screen should be:

```text
+------------------------------------------------------------------+
| SCORE 000000              status             CORRECT 0  MISSED 0 |
|                                                                  |
|                                                                  |
|        PLAYER             incoming spell                empty    |
|        on left     <-----------------------------     platform   |
|       platform                                                   |
|                                                                  |
|                                                                  |
|               [1 TRIANGLE] [2 DIAMOND] [3 RECTANGLE]   [RESTART]|
+------------------------------------------------------------------+
```

The arena remains visible behind all gameplay elements.

The player remains stationary.

The spell is the only moving gameplay object.

---

## 16. Asset Alignment Tuning

The supplied artwork may contain transparent padding. If alignment is wrong, modify only these constants first:

```gdscript
const PLAYER_POSITION := Vector2(320.0, 280.0)
const SPELL_SPAWN_POSITION := Vector2(930.0, 305.0)
const SPELL_TARGET_POSITION := Vector2(390.0, 305.0)
const PLAYER_TARGET_HEIGHT := 210.0
const SPELL_MAXIMUM_SIZE := Vector2(230.0, 170.0)
```

### Player Too High

Increase the player's Y coordinate:

```gdscript
Vector2(320.0, 295.0)
```

### Player Too Low

Decrease the player's Y coordinate:

```gdscript
Vector2(320.0, 265.0)
```

### Player Too Large

Reduce:

```gdscript
const PLAYER_TARGET_HEIGHT := 190.0
```

### Player Too Small

Increase:

```gdscript
const PLAYER_TARGET_HEIGHT := 230.0
```

### Spells Too Large

Reduce:

```gdscript
const SPELL_MAXIMUM_SIZE := Vector2(190.0, 140.0)
```

### Spells Too Small

Increase:

```gdscript
const SPELL_MAXIMUM_SIZE := Vector2(260.0, 190.0)
```

Do not resize source images manually until these constants have been tested.

---

## 17. Error Checklist

### Error: Cannot preload asset

Cause:

- File missing.
- File name has uppercase letters.
- File extension differs.
- File is outside `res://assets/`.

Fix:

Verify these exact paths:

```text
res://assets/arena.png
res://assets/player_idle.png
res://assets/player_attack.png
res://assets/player_being_attack.png
res://assets/triangle.png
res://assets/diamond.png
res://assets/rectangle.png
```

### Error: Main scene is missing

Fix:

Set:

```text
run/main_scene="res://scenes/main.tscn"
```

### Error: Player appears behind arena

Fix:

Confirm:

```gdscript
arena.z_index = -100
player.z_index = 10
```

### Error: Spell appears behind arena

Fix:

Confirm:

```gdscript
spell_layer.z_index = 20
active_spell.z_index = 20
```

### Error: Buttons do not respond

Check:

- Buttons are not disabled.
- The HUD is inside a `CanvasLayer`.
- Arena uses `MOUSE_FILTER_IGNORE`.
- Button signals are connected.

### Error: Spell immediately counts as missed after correct input

Check:

- The active spell tween is killed on correct input.
- `active_spell` is set to `null` before awaiting the dispel animation.
- The serial check remains in `_on_spell_reached_player`.

### Error: More than one spell appears

Check:

- `_spawn_random_spell` still guards against an existing spell.
- No second timer or duplicate script calls `_spawn_random_spell`.

### Error: Arena is distorted

Check:

```gdscript
arena.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
```

Also confirm the viewport remains 16:9.

---

## 18. Validation Checklist

The implementation is complete only if every item passes.

### Project

- [ ] Godot opens the project without parser errors.
- [ ] `main.tscn` is the default scene.
- [ ] The project runs at a 1280 x 720 logical viewport.
- [ ] The composition remains 16:9.

### Assets

- [ ] `arena.png` displays correctly.
- [ ] `player_idle.png` displays correctly.
- [ ] `player_attack.png` displays correctly.
- [ ] `player_being_attack.png` displays correctly.
- [ ] `triangle.png` displays correctly.
- [ ] `diamond.png` displays correctly.
- [ ] `rectangle.png` displays correctly.
- [ ] Transparent regions remain transparent.

### Layout

- [ ] Arena fills the screen.
- [ ] Player is centered on the left platform.
- [ ] Player faces toward the right platform.
- [ ] Spell begins near the right platform.
- [ ] Spell travels through the center lane.
- [ ] Buttons do not cover the player or active spell.

### Gameplay

- [ ] Only one spell exists at a time.
- [ ] Spell selection is random.
- [ ] Triangle button matches only Triangle.
- [ ] Diamond button matches only Diamond.
- [ ] Rectangle button matches only Rectangle.
- [ ] Correct input removes the spell.
- [ ] Correct input adds 100 score.
- [ ] Correct count increments.
- [ ] Correct input switches the player to `player_attack.png`.
- [ ] Player returns to `player_idle.png` after the attack pose.
- [ ] Wrong input does not remove the spell.
- [ ] Wrong input disables all buttons briefly.
- [ ] Spell continues moving during wrong-input lockout.
- [ ] Unanswered spell increments miss count.
- [ ] A landed spell switches the player to `player_being_attack.png`.
- [ ] Player returns to `player_idle.png` after the hit pose.
- [ ] Next spell appears after each resolution.
- [ ] Restart clears score and counts.

### Controls

- [ ] Touching each button works.
- [ ] Keyboard key `1` selects Triangle.
- [ ] Keyboard key `2` selects Diamond.
- [ ] Keyboard key `3` selects Rectangle.
- [ ] Keyboard key `R` restarts.

---

## 19. Manual Playtest Questions

After the prototype works, test these questions before adding features:

1. Are all three spells instantly recognizable while moving?
2. Is `2.5` seconds too slow, too fast, or comfortable?
3. Is the player correctly grounded on the left platform?
4. Are the buttons reachable on a landscape phone?
5. Can a user understand the rule without explanation?
6. Does the correct dispel feel clear even without sound?
7. Is the rectangle visually distinct from the diamond?
8. Does the green diamond remain visible against the green banners and player clothing?
9. Are the status labels helpful or distracting?
10. Does the user want to continue matching spells for at least one minute?

Record answers before implementing enemy health or rounds.

---

## 20. Next Phase, Not Part of This Task

After this prototype passes validation, the next implementation phase should add:

1. An enemy sprite on the right platform.
2. A proper player defence pose.
3. Spell fracture and absorption effects.
4. Automatic player counterattack.
5. Player and enemy ward integrity.
6. Three-round duel structure.
7. Speed progression between rounds.
8. Audio and impact feedback.

Do not implement these items while building the first prototype.

---

## 21. Definition of Done

The prototype is done when a user can launch it and repeatedly perform this interaction:

```text
See Triangle, Diamond, or Rectangle approaching from the right.
Press the matching control before it reaches the player.
Watch the matching spell disappear.
Receive score.
Repeat.
```

The prototype must be stable for at least five minutes of continuous play without duplicate spells, frozen controls, invalid node errors, or crashes.
