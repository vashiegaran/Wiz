extends Node2D

# --- Gameplay constants (easy to tune) ---
const VIEWPORT_SIZE = Vector2(1280, 720)

const PLAYER_POSITION = Vector2(390, 385)
const SPELL_SPAWN = Vector2(1020, 385)
const SPELL_TARGET = Vector2(450, 385)
const RELEASE_TARGET = Vector2(960, 385)
const RELEASE_TRAVEL_TIME = 2.5

const FIRST_SPELL_DELAY = 1.0
const TRAVEL_TIME = 2.5
const DELAY_AFTER_CORRECT = 0.50
const DELAY_AFTER_MISS = 0.75
const WRONG_INPUT_LOCKOUT = 0.35
const CORRECT_DISPEL_DURATION = 0.18
const ATTACK_POSE_DURATION = 0.40
const HIT_POSE_DURATION = 0.45
const WRONG_FLASH_DURATION = 0.12
const STATUS_DURATION = 0.65
const CORRECT_SCORE = 100
const SPELL_MAX_W = 110.0
const SPELL_MAX_H = 80.0
const PLAYER_TARGET_HEIGHT = 110.0
const ATTACK_PULSE_SCALE = 1.18
const DEBUG_INPUT = true

enum SpellType { TRIANGLE, DIAMOND, RECTANGLE }

const ASSETS_PATH = "res://assets/"
const TEX_ARENA = preload("res://assets/arena.png")
const TEX_PLAYER_IDLE = preload("res://assets/player_idle.png")
const TEX_PLAYER_ATTACK = preload("res://assets/player_attack.png")
const TEX_PLAYER_HIT = preload("res://assets/player_being_attack.png")
const SPELL_TEXTURES = {
	SpellType.TRIANGLE: preload("res://assets/triangle.png"),
	SpellType.DIAMOND: preload("res://assets/diamond.png"),
	SpellType.RECTANGLE: preload("res://assets/rectangle.png")
}
# Incoming spells cast by the enemy (right side)
const ENEMY_SPELL_TEXTURES = {
	SpellType.TRIANGLE: preload("res://assets/enemy_triangle_attack.png"),
	SpellType.DIAMOND: preload("res://assets/enemy_diamond_attack.png"),
	SpellType.RECTANGLE: preload("res://assets/enemy_rectangle_attack.png")
}

var arena: TextureRect
var world: Node2D
var player: Sprite2D
var spell_layer: Node2D
var hud: CanvasLayer

var score_label: Label
var status_label: Label
var stats_label: Label
var triangle_button: Button
var diamond_button: Button
var rectangle_button: Button
var restart_button: Button

var active_spell: Sprite2D = null
var active_spell_type = -1
var score = 0
var correct_count = 0
var miss_count = 0
var input_locked = false
var player_base_scale = Vector2.ONE

func _ready() -> void:
	randomize()
	_create_scene()
	_update_stats()
	await get_tree().create_timer(FIRST_SPELL_DELAY).timeout
	_spawn_random_spell()

func _create_scene() -> void:
	arena = TextureRect.new()
	arena.texture = TEX_ARENA
	arena.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	arena.position = Vector2.ZERO
	arena.size = VIEWPORT_SIZE
	add_child(arena)

	world = Node2D.new()
	add_child(world)

	player = Sprite2D.new()
	player.texture = TEX_PLAYER_IDLE
	player.centered = true
	player.position = PLAYER_POSITION
	if player.texture:
		var h = float(player.texture.get_height())
		if h > 0.0:
			var s = PLAYER_TARGET_HEIGHT / h
			player.scale = Vector2(s, s)
	player_base_scale = player.scale
	world.add_child(player)

	spell_layer = Node2D.new()
	world.add_child(spell_layer)

	hud = CanvasLayer.new()
	add_child(hud)

	var safe = Control.new()
	safe.position = Vector2.ZERO
	safe.size = VIEWPORT_SIZE
	hud.add_child(safe)

	var top = HBoxContainer.new()
	top.position = Vector2(24, 24)
	top.size = Vector2(VIEWPORT_SIZE.x - 48.0, 44)
	top.add_theme_constant_override("separation", 12)
	safe.add_child(top)

	score_label = Label.new()
	score_label.text = "Score: 0"
	top.add_child(score_label)

	var spacer = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)

	status_label = Label.new()
	status_label.text = ""
	top.add_child(status_label)

	var spacer2 = Control.new()
	spacer2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer2)

	stats_label = Label.new()
	stats_label.text = "Correct: 0   Miss: 0"
	top.add_child(stats_label)

	var button_panel = HBoxContainer.new()
	button_panel.position = Vector2(24, VIEWPORT_SIZE.y - 24 - 76)
	button_panel.size = Vector2(VIEWPORT_SIZE.x - 48.0, 76)
	button_panel.add_theme_constant_override("separation", 24)
	button_panel.alignment = BoxContainer.ALIGNMENT_CENTER
	safe.add_child(button_panel)

	triangle_button = Button.new()
	triangle_button.text = "Triangle (1)"
	triangle_button.custom_minimum_size = Vector2(170, 76)
	triangle_button.set_meta("spell_type", SpellType.TRIANGLE)
	triangle_button.pressed.connect(Callable(self, "_on_button_pressed"), [triangle_button])
	button_panel.add_child(triangle_button)

	diamond_button = Button.new()
	diamond_button.text = "Diamond (2)"
	diamond_button.custom_minimum_size = Vector2(170, 76)
	diamond_button.set_meta("spell_type", SpellType.DIAMOND)
	diamond_button.pressed.connect(Callable(self, "_on_button_pressed"), [diamond_button])
	button_panel.add_child(diamond_button)

	rectangle_button = Button.new()
	rectangle_button.text = "Rectangle (3)"
	rectangle_button.custom_minimum_size = Vector2(170, 76)
	rectangle_button.set_meta("spell_type", SpellType.RECTANGLE)
	rectangle_button.pressed.connect(Callable(self, "_on_button_pressed"), [rectangle_button])
	button_panel.add_child(rectangle_button)

	restart_button = Button.new()
	restart_button.text = "Restart"
	restart_button.position = Vector2(VIEWPORT_SIZE.x - 24 - 130, VIEWPORT_SIZE.y - 24 - 48)
	restart_button.size = Vector2(130, 48)
	restart_button.pressed.connect(_on_restart_pressed)
	safe.add_child(restart_button)

func _on_restart_pressed() -> void:
	if active_spell:
		active_spell.queue_free()
		active_spell = null

	score = 0
	correct_count = 0
	miss_count = 0
	active_spell_type = -1
	input_locked = false
	_set_buttons_enabled(true)
	player.texture = TEX_PLAYER_IDLE
	status_label.text = ""
	_update_stats()

	await get_tree().create_timer(0.25).timeout
	_spawn_random_spell()

func _update_stats() -> void:
	score_label.text = "Score: %d" % score
	stats_label.text = "Correct: %d   Miss: %d" % [correct_count, miss_count]

func _set_buttons_enabled(enabled: bool) -> void:
	triangle_button.disabled = not enabled
	diamond_button.disabled = not enabled
	rectangle_button.disabled = not enabled

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.keycode == KEY_1:
			_on_counter_pressed(SpellType.TRIANGLE)
		elif ev.keycode == KEY_2:
			_on_counter_pressed(SpellType.DIAMOND)
		elif ev.keycode == KEY_3:
			_on_counter_pressed(SpellType.RECTANGLE)

func _on_counter_pressed(spell_type: int) -> void:
	if input_locked:
		return
	if active_spell == null:
		_handle_wrong_flash_only()
		return

	if DEBUG_INPUT:
		print("INPUT pressed:", spell_type, " active:", active_spell_type)

	if spell_type == active_spell_type:
		_handle_correct()
	else:
		_handle_wrong()

func _on_button_pressed(btn: Button) -> void:
	var t = btn.get_meta("spell_type")
	_on_counter_pressed(t)

func _handle_correct() -> void:
	input_locked = true
	_set_buttons_enabled(false)
	player.texture = TEX_PLAYER_ATTACK
	var attack_tween = create_tween()
	attack_tween.tween_property(player, "scale", player_base_scale * ATTACK_PULSE_SCALE, ATTACK_POSE_DURATION * 0.5)
	attack_tween.tween_property(player, "scale", player_base_scale, ATTACK_POSE_DURATION * 0.5)

	if active_spell:
		var sp = active_spell
		active_spell = null
		var tween = create_tween()
		tween.tween_property(sp, "scale", sp.scale * 1.15, CORRECT_DISPEL_DURATION)
		tween.tween_property(sp, "modulate:a", 0.0, CORRECT_DISPEL_DURATION)
		tween.finished.connect(sp.queue_free)

	_spawn_player_release(active_spell_type)

	score += CORRECT_SCORE
	correct_count += 1
	_update_stats()
	status_label.text = "Correct"

	await get_tree().create_timer(ATTACK_POSE_DURATION).timeout
	player.texture = TEX_PLAYER_IDLE
	player.scale = player_base_scale
	await get_tree().create_timer(STATUS_DURATION).timeout
	status_label.text = ""

	input_locked = false
	_set_buttons_enabled(true)
	await get_tree().create_timer(DELAY_AFTER_CORRECT).timeout
	_spawn_random_spell()

func _handle_wrong() -> void:
	input_locked = true
	_set_buttons_enabled(false)
	status_label.text = "Wrong"
	await get_tree().create_timer(WRONG_FLASH_DURATION).timeout
	status_label.text = ""
	await get_tree().create_timer(WRONG_INPUT_LOCKOUT - WRONG_FLASH_DURATION).timeout
	input_locked = false
	_set_buttons_enabled(true)

func _handle_wrong_flash_only() -> void:
	status_label.text = "Wrong"
	await get_tree().create_timer(WRONG_FLASH_DURATION).timeout
	status_label.text = ""

func _spawn_random_spell() -> void:
	if active_spell != null:
		return
	var spell_type = randi() % 3
	_spawn_spell(spell_type)

func _spawn_player_release(spell_type: int) -> void:
	var sp = Sprite2D.new()
	sp.texture = SPELL_TEXTURES[spell_type]
	sp.centered = true
	sp.position = PLAYER_POSITION

	if sp.texture:
		var w = float(sp.texture.get_width())
		var h = float(sp.texture.get_height())
		if w > 0.0 and h > 0.0:
			var sx = SPELL_MAX_W / w
			var sy = SPELL_MAX_H / h
			var s = min(sx, sy)
			sp.scale = Vector2(s, s)

	spell_layer.add_child(sp)

	var tween = create_tween()
	tween.tween_property(sp, "position", RELEASE_TARGET, RELEASE_TRAVEL_TIME).set_trans(Tween.TRANS_LINEAR)
	tween.parallel().tween_property(sp, "modulate:a", 0.0, RELEASE_TRAVEL_TIME)
	tween.finished.connect(sp.queue_free)

func _spawn_spell(spell_type: int) -> void:
	active_spell_type = spell_type

	var sp = Sprite2D.new()
	sp.texture = ENEMY_SPELL_TEXTURES[spell_type]
	sp.centered = true
	sp.position = SPELL_SPAWN

	if sp.texture:
		var w = float(sp.texture.get_width())
		var h = float(sp.texture.get_height())
		if w > 0.0 and h > 0.0:
			var sx = SPELL_MAX_W / w
			var sy = SPELL_MAX_H / h
			var s = min(sx, sy)
			sp.scale = Vector2(s, s)

	spell_layer.add_child(sp)
	active_spell = sp

	var tween = create_tween()
	tween.tween_property(sp, "position", SPELL_TARGET, TRAVEL_TIME).set_trans(Tween.TRANS_LINEAR)
	tween.tween_callback(_on_spell_reached)

func _on_spell_reached() -> void:
	if active_spell == null:
		return

	active_spell.queue_free()
	active_spell = null
	active_spell_type = -1

	player.texture = TEX_PLAYER_HIT
	miss_count += 1
	_update_stats()
	status_label.text = "Miss"

	await get_tree().create_timer(HIT_POSE_DURATION).timeout
	player.texture = TEX_PLAYER_IDLE
	await get_tree().create_timer(STATUS_DURATION).timeout
	status_label.text = ""
	await get_tree().create_timer(DELAY_AFTER_MISS).timeout
	_spawn_random_spell()
