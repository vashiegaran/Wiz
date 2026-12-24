extends Node2D


class PatternNode:
	var index: int = -1
	var position: Vector2 = Vector2.ZERO
	var sprite: Sprite2D
	var linked: bool = false


class PatternCanvas extends Node2D:
	var node_points: Array[Vector2] = []
	var node_linked: Array[bool] = []
	var node_steps: Array[int] = []
	var linked_points: PackedVector2Array = PackedVector2Array()
	var node_radius: float = 22.0

	func _draw() -> void:
		if linked_points.size() >= 2:
			draw_polyline(linked_points, Color(0.62, 1.0, 0.58, 0.45), 5.0, true)

		var font = ThemeDB.fallback_font
		for i in range(node_points.size()):
			var point: Vector2 = node_points[i]
			var is_linked: bool = node_linked[i]

			var fill = Color(0.06, 0.08, 0.07, 0.55)
			var ring = Color(0.74, 0.66, 0.44, 0.55)
			var ring_width = 2.0
			if is_linked:
				fill = Color(0.14, 0.34, 0.18, 0.70)
				ring = Color(0.60, 1.0, 0.62, 0.95)
				ring_width = 3.0

			draw_circle(point, node_radius, fill)
			draw_arc(point, node_radius, 0.0, TAU, 28, ring, ring_width, true)

			var step: int = node_steps[i]
			if is_linked and step >= 0 and font != null:
				var text = str(step + 1)
				var text_size = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
				var origin = point + Vector2(-text_size.x * 0.5, -node_radius - 6.0)
				draw_string(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1.0, 0.95, 0.80, 0.9))


enum SpellType { SLASH, TRIANGLE, DIAMOND, RECTANGLE }

# What a drawn stroke is read as. Only LINE/TRIANGLE/RECTANGLE/DIAMOND can counter a spell;
# the rest are valid patterns that simply match nothing.
enum Shape { NOTHING, LINE, BEND, ZIGZAG, TRIANGLE, RECTANGLE, DIAMOND, POLYGON }


const VIEWPORT_SIZE := Vector2(1280.0, 720.0)
const PLAYER_POSITION := Vector2(390.0, 385.0)
const PLAYER_TARGET_HEIGHT := 110.0

const ENEMY_SPELL_SPAWN := Vector2(1130.0, 360.0)
const ENEMY_SPELL_TARGET := Vector2(470.0, 380.0)
const PLAYER_SPELL_TARGET := Vector2(1160.0, 360.0)
const SPELL_MAX_SIZE := Vector2(130.0, 100.0)
const PLAYER_SPELL_TRAVEL_TIME := 0.55

const PATTERN_PANEL_RECT := Rect2(50.0, 196.0, 320.0, 364.0)
const PATTERN_NODE_AREA := Rect2(108.0, 280.0, 204.0, 204.0)
const NODE_DISPLAY_SIZE := 34.0
const NODE_HIT_RADIUS := 44.0
const SLASH_HEIGHT := 44.0

const ROUND_ONE_TIME := 10.0
const ROUND_TWO_TIME := 8.0
# Flat from round 3 onward for the first survival pass.
const ROUND_THREE_PLUS_TIME := 7.0

const DISPEL_DURATION := 0.18
const ATTACK_POSE_DURATION := 0.40
const HIT_POSE_DURATION := 0.45
const STATUS_DURATION := 1.2
const DELAY_AFTER_CLEAR := 0.55
const SCORE_PER_COUNTER := 100

const TEX_ARENA := preload("res://assets/arena.png")
const TEX_PLAYER_IDLE := preload("res://assets/player_idle.png")
const TEX_PLAYER_ATTACK := preload("res://assets/player_attack.png")
const TEX_PLAYER_HIT := preload("res://assets/player_being_attack.png")
const TEX_SLASH := preload("res://assets/slash.png")
const TEX_NODE := preload("res://assets/node_.png")

const PLAYER_SPELL_TEXTURES := {
	SpellType.SLASH: preload("res://assets/slash.png"),
	SpellType.TRIANGLE: preload("res://assets/triangle.png"),
	SpellType.DIAMOND: preload("res://assets/diamond.png"),
	SpellType.RECTANGLE: preload("res://assets/rectangle.png")
}

const ENEMY_SPELL_TEXTURES := {
	SpellType.SLASH: preload("res://assets/enemy_slash.png"),
	SpellType.TRIANGLE: preload("res://assets/enemy_triangle_attack.png"),
	SpellType.DIAMOND: preload("res://assets/enemy_diamond_attack.png"),
	SpellType.RECTANGLE: preload("res://assets/enemy_rectangle_attack.png")
}

# Difficulty ladder by shape identity, not by node count.
const SPELL_SHAPES := [
	{"name": "SLASH", "shape": Shape.LINE, "texture": SpellType.SLASH},
	{"name": "TRIANGLE", "shape": Shape.TRIANGLE, "texture": SpellType.TRIANGLE},
	{"name": "RECTANGLE", "shape": Shape.RECTANGLE, "texture": SpellType.RECTANGLE},
	{"name": "DIAMOND", "shape": Shape.DIAMOND, "texture": SpellType.DIAMOND}
]

# What the player's own fizzled spell looks like when the shape has no dedicated art.
const SHAPE_TEXTURES := {
	Shape.LINE: SpellType.SLASH,
	Shape.TRIANGLE: SpellType.TRIANGLE,
	Shape.RECTANGLE: SpellType.RECTANGLE,
	Shape.DIAMOND: SpellType.DIAMOND
}

# Grid points are exact, so a true pass-through cross product is 0; this only absorbs float drift.
const COLLINEAR_EPSILON := 1.0
# Half the 45 degrees between an axis edge and a diagonal edge.
const AXIS_ANGLE_TOLERANCE := 22.5
# Well under the smallest real triangle on this grid (5202), well over float noise.
const MIN_POLYGON_AREA := 500.0

# Fixed 3x3 Android-unlock style grid, normalized within PATTERN_NODE_AREA.
const GRID_LAYOUT := [
	Vector2(0.0, 0.0), Vector2(0.5, 0.0), Vector2(1.0, 0.0),
	Vector2(0.0, 0.5), Vector2(0.5, 0.5), Vector2(1.0, 0.5),
	Vector2(0.0, 1.0), Vector2(0.5, 1.0), Vector2(1.0, 1.0)
]


var arena: TextureRect
var world: Node2D
var player: Sprite2D
var spell_layer: Node2D
var pattern_layer: Node2D
var hud: CanvasLayer

var round_label: Label
var status_label: Label
var time_label: Label
var score_label: Label
var stats_label: Label
var incoming_label: Label
var progress_label: Label
var hint_label: Label
var pattern_panel: Panel
var pattern_canvas: PatternCanvas
var cast_button: Button
var clear_button: Button
var restart_button: Button

var score := 0
var rounds_survived := 0
var counter_count := 0
var miss_count := 0
var current_round := 0
var round_time_left := 0.0
var round_token := 0
var status_token := 0

var round_active := false
var game_over := false
var input_locked := false

var dragging := false
var drag_pointer_id := -1
var last_drag_position := Vector2.ZERO

var current_spell_level: Dictionary = {}
var required_shape: Shape = Shape.LINE
var enemy_spell: Sprite2D
var enemy_spell_tween: Tween

var pattern_nodes: Array[PatternNode] = []
var linked_order: Array[int] = []
var linked_segments: Array[Sprite2D] = []


func _ready() -> void:
	randomize()
	_create_scene()
	_restart_run()


func _process(delta: float) -> void:
	if not round_active or game_over:
		return
	round_time_left -= delta
	_update_time_label()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R:
			_restart_run()
		elif event.keycode == KEY_SPACE:
			_on_cast_pressed()
		elif event.keycode == KEY_C:
			_on_clear_pressed()
		return

	if _input_blocked():
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_begin_drag(event.position, -1)
		else:
			_end_drag(event.position, -1)
	elif event is InputEventMouseMotion:
		if dragging and drag_pointer_id == -1 and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			_continue_drag(event.position, -1)
	elif event is InputEventScreenTouch:
		if event.pressed:
			_begin_drag(event.position, event.index)
		else:
			_end_drag(event.position, event.index)
	elif event is InputEventScreenDrag and dragging and drag_pointer_id == event.index:
		_continue_drag(event.position, event.index)


# --- Scene construction --------------------------------------------------

func _create_scene() -> void:
	arena = TextureRect.new()
	arena.texture = TEX_ARENA
	arena.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	arena.position = Vector2.ZERO
	arena.size = VIEWPORT_SIZE
	arena.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arena.z_index = -100
	add_child(arena)

	world = Node2D.new()
	world.name = "World"
	add_child(world)

	player = Sprite2D.new()
	player.name = "Player"
	player.centered = true
	player.position = PLAYER_POSITION
	player.z_index = 10
	world.add_child(player)
	_set_player_texture(TEX_PLAYER_IDLE)

	spell_layer = Node2D.new()
	spell_layer.name = "SpellLayer"
	spell_layer.z_index = 30
	world.add_child(spell_layer)

	_build_pattern_panel()

	pattern_canvas = PatternCanvas.new()
	pattern_canvas.name = "PatternCanvas"
	pattern_canvas.z_index = 8
	world.add_child(pattern_canvas)

	pattern_layer = Node2D.new()
	pattern_layer.name = "PatternLayer"
	pattern_layer.z_index = 12
	world.add_child(pattern_layer)

	_build_hud()


func _build_pattern_panel() -> void:
	pattern_panel = Panel.new()
	pattern_panel.name = "PatternPanel"
	pattern_panel.position = PATTERN_PANEL_RECT.position
	pattern_panel.size = PATTERN_PANEL_RECT.size
	pattern_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pattern_panel.z_index = 5
	pattern_panel.add_theme_stylebox_override("panel", _create_wood_style())
	world.add_child(pattern_panel)

	for i in range(1, 4):
		var plank = ColorRect.new()
		plank.color = Color(0.09, 0.05, 0.02, 0.14)
		plank.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plank.position = Vector2(12.0, PATTERN_PANEL_RECT.size.y * float(i) / 4.0)
		plank.size = Vector2(PATTERN_PANEL_RECT.size.x - 24.0, 2.0)
		pattern_panel.add_child(plank)

	var title = Label.new()
	title.text = "CAST PATTERN"
	title.position = Vector2(0.0, 8.0)
	title.size = Vector2(PATTERN_PANEL_RECT.size.x, 26.0)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(0.95, 0.88, 0.72))
	pattern_panel.add_child(title)

	incoming_label = Label.new()
	incoming_label.name = "IncomingLabel"
	incoming_label.position = Vector2(0.0, 34.0)
	incoming_label.size = Vector2(PATTERN_PANEL_RECT.size.x, 24.0)
	incoming_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	incoming_label.add_theme_font_size_override("font_size", 17)
	incoming_label.add_theme_color_override("font_color", Color(1.0, 0.72, 0.62))
	pattern_panel.add_child(incoming_label)

	progress_label = Label.new()
	progress_label.name = "ProgressLabel"
	progress_label.position = Vector2(0.0, 58.0)
	progress_label.size = Vector2(PATTERN_PANEL_RECT.size.x, 22.0)
	progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	progress_label.add_theme_font_size_override("font_size", 15)
	progress_label.add_theme_color_override("font_color", Color(0.78, 0.92, 0.76))
	pattern_panel.add_child(progress_label)

	hint_label = Label.new()
	hint_label.name = "HintLabel"
	hint_label.text = "Draw the enemy's shape, then press Cast"
	hint_label.position = Vector2(0.0, PATTERN_PANEL_RECT.size.y - 28.0)
	hint_label.size = Vector2(PATTERN_PANEL_RECT.size.x, 22.0)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.add_theme_font_size_override("font_size", 13)
	hint_label.add_theme_color_override("font_color", Color(0.85, 0.80, 0.66, 0.85))
	pattern_panel.add_child(hint_label)


func _create_wood_style() -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.21, 0.13, 0.07, 0.55)
	style.border_color = Color(0.62, 0.43, 0.23, 0.78)
	style.set_border_width_all(3)
	style.set_corner_radius_all(16)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.3)
	style.shadow_size = 8
	return style


func _build_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)

	var safe_area = Control.new()
	safe_area.name = "SafeArea"
	safe_area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	safe_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(safe_area)

	var top_bar = HBoxContainer.new()
	top_bar.name = "TopBar"
	top_bar.position = Vector2(24.0, 18.0)
	top_bar.size = Vector2(VIEWPORT_SIZE.x - 48.0, 54.0)
	top_bar.add_theme_constant_override("separation", 14)
	safe_area.add_child(top_bar)

	round_label = Label.new()
	round_label.custom_minimum_size = Vector2(170.0, 54.0)
	round_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	round_label.add_theme_font_size_override("font_size", 26)
	top_bar.add_child(round_label)

	top_bar.add_child(_make_spacer())

	status_label = Label.new()
	status_label.custom_minimum_size = Vector2(440.0, 54.0)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size", 26)
	status_label.add_theme_color_override("font_color", Color("fff2b2"))
	top_bar.add_child(status_label)

	top_bar.add_child(_make_spacer())

	time_label = Label.new()
	time_label.custom_minimum_size = Vector2(140.0, 54.0)
	time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	time_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	time_label.add_theme_font_size_override("font_size", 24)
	top_bar.add_child(time_label)

	top_bar.add_child(_make_spacer())

	score_label = Label.new()
	score_label.custom_minimum_size = Vector2(190.0, 54.0)
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	score_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	score_label.add_theme_font_size_override("font_size", 24)
	top_bar.add_child(score_label)

	stats_label = Label.new()
	stats_label.position = Vector2(24.0, 74.0)
	stats_label.size = Vector2(560.0, 32.0)
	stats_label.add_theme_font_size_override("font_size", 20)
	safe_area.add_child(stats_label)

	cast_button = Button.new()
	cast_button.name = "CastButton"
	cast_button.text = "CAST"
	cast_button.position = Vector2(50.0, VIEWPORT_SIZE.y - 96.0)
	cast_button.size = Vector2(200.0, 72.0)
	cast_button.add_theme_font_size_override("font_size", 24)
	cast_button.focus_mode = Control.FOCUS_NONE
	cast_button.pressed.connect(_on_cast_pressed)
	safe_area.add_child(cast_button)

	clear_button = Button.new()
	clear_button.name = "ClearButton"
	clear_button.text = "CLEAR"
	clear_button.position = Vector2(262.0, VIEWPORT_SIZE.y - 96.0)
	clear_button.size = Vector2(150.0, 72.0)
	clear_button.add_theme_font_size_override("font_size", 22)
	clear_button.focus_mode = Control.FOCUS_NONE
	clear_button.pressed.connect(_on_clear_pressed)
	safe_area.add_child(clear_button)

	restart_button = Button.new()
	restart_button.name = "RestartButton"
	restart_button.text = "RESTART"
	restart_button.position = Vector2(VIEWPORT_SIZE.x - 224.0, VIEWPORT_SIZE.y - 96.0)
	restart_button.size = Vector2(200.0, 72.0)
	restart_button.add_theme_font_size_override("font_size", 22)
	restart_button.focus_mode = Control.FOCUS_NONE
	restart_button.pressed.connect(_restart_run)
	safe_area.add_child(restart_button)


func _make_spacer() -> Control:
	var spacer = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return spacer


# --- Run / round flow ----------------------------------------------------

func _restart_run() -> void:
	round_token += 1
	round_active = false
	game_over = false
	input_locked = false
	dragging = false
	drag_pointer_id = -1
	score = 0
	rounds_survived = 0
	counter_count = 0
	miss_count = 0
	current_round = 0
	round_time_left = 0.0

	_despawn_enemy_spell()
	_clear_pattern()
	_clear_spell_layer()
	_set_player_texture(TEX_PLAYER_IDLE)
	_update_hud()
	_update_cast_button()
	_update_time_label()
	round_label.text = "Round -"
	incoming_label.text = ""
	progress_label.text = ""
	_set_status("Get ready")

	var token = round_token
	await get_tree().create_timer(0.4).timeout
	if token != round_token:
		return
	_start_round(1)


func _start_round(round_number: int) -> void:
	current_round = round_number
	round_active = true
	game_over = false
	input_locked = false
	dragging = false
	drag_pointer_id = -1

	_despawn_enemy_spell()
	_clear_pattern()
	_clear_spell_layer()

	current_spell_level = _pick_spell_level(round_number)
	required_shape = current_spell_level["shape"]
	round_time_left = _get_round_time(round_number)

	_spawn_pattern_nodes()
	_spawn_enemy_spell(round_time_left)

	round_label.text = "Round %d" % current_round
	_update_hud()
	_update_incoming_label()
	_update_progress_label()
	_update_cast_button()
	_update_time_label()
	_set_status("Incoming %s" % current_spell_level["name"])


# Shapes are introduced one at a time so the player learns each silhouette before the next.
func _unlocked_spell_count(round_number: int) -> int:
	if round_number <= 2:
		return 1
	if round_number <= 4:
		return 2
	if round_number <= 6:
		return 3
	return SPELL_SHAPES.size()


func _pick_spell_level(round_number: int) -> Dictionary:
	var unlocked = mini(_unlocked_spell_count(round_number), SPELL_SHAPES.size())
	return SPELL_SHAPES[randi() % unlocked]


func _get_round_time(round_number: int) -> float:
	if round_number == 1:
		return ROUND_ONE_TIME
	if round_number == 2:
		return ROUND_TWO_TIME
	return ROUND_THREE_PLUS_TIME


# --- Enemy spell ---------------------------------------------------------

func _spawn_enemy_spell(travel_time: float) -> void:
	enemy_spell = Sprite2D.new()
	enemy_spell.name = "EnemySpell"
	enemy_spell.texture = ENEMY_SPELL_TEXTURES[current_spell_level["texture"]]
	enemy_spell.centered = true
	enemy_spell.position = ENEMY_SPELL_SPAWN
	enemy_spell.scale = _fit_scale(enemy_spell.texture, SPELL_MAX_SIZE)
	enemy_spell.z_index = 30
	spell_layer.add_child(enemy_spell)

	var token = round_token
	enemy_spell_tween = create_tween()
	enemy_spell_tween.tween_property(enemy_spell, "position", ENEMY_SPELL_TARGET, travel_time).set_trans(Tween.TRANS_LINEAR)
	enemy_spell_tween.finished.connect(_on_enemy_spell_landed.bind(token))


func _on_enemy_spell_landed(token: int) -> void:
	if token != round_token or not round_active or game_over:
		return
	_fail_round("%s hit you" % current_spell_level["name"])


func _despawn_enemy_spell() -> void:
	if enemy_spell_tween != null and enemy_spell_tween.is_valid():
		enemy_spell_tween.kill()
	enemy_spell_tween = null
	if is_instance_valid(enemy_spell):
		enemy_spell.queue_free()
	enemy_spell = null


func _dispel_enemy_spell() -> void:
	if not is_instance_valid(enemy_spell):
		return
	var spell = enemy_spell
	enemy_spell = null

	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(spell, "scale", spell.scale * 0.1, DISPEL_DURATION)
	tween.tween_property(spell, "modulate", Color(1.0, 1.0, 1.0, 0.0), DISPEL_DURATION)
	tween.chain().tween_callback(spell.queue_free)


# --- Pattern input -------------------------------------------------------

func _spawn_pattern_nodes() -> void:
	var node_scale = 1.0
	var texture_size = TEX_NODE.get_size()
	if texture_size.y > 0.0:
		node_scale = NODE_DISPLAY_SIZE / texture_size.y

	for i in range(GRID_LAYOUT.size()):
		var node = PatternNode.new()
		node.index = i
		node.position = PATTERN_NODE_AREA.position + GRID_LAYOUT[i] * PATTERN_NODE_AREA.size
		node.linked = false
		node.sprite = Sprite2D.new()
		node.sprite.texture = TEX_NODE
		node.sprite.centered = true
		node.sprite.position = node.position
		node.sprite.scale = Vector2(node_scale, node_scale)
		node.sprite.modulate = Color(1.0, 1.0, 1.0, 0.45)
		node.sprite.z_index = 20
		pattern_layer.add_child(node.sprite)
		pattern_nodes.append(node)

	_refresh_pattern_visuals()


func _begin_drag(pointer_position: Vector2, pointer_id: int) -> void:
	dragging = true
	drag_pointer_id = pointer_id
	last_drag_position = pointer_position
	_link_nodes_along(pointer_position, pointer_position)


func _continue_drag(pointer_position: Vector2, pointer_id: int) -> void:
	if not dragging or drag_pointer_id != pointer_id:
		return
	_link_nodes_along(last_drag_position, pointer_position)
	last_drag_position = pointer_position


func _end_drag(pointer_position: Vector2, pointer_id: int) -> void:
	if drag_pointer_id != pointer_id:
		return
	_link_nodes_along(last_drag_position, pointer_position)
	dragging = false
	drag_pointer_id = -1


# Sweeps the whole swipe segment, not just the sampled point, so a fast drag between
# two motion events can't jump straight over a node.
func _link_nodes_along(from_position: Vector2, to_position: Vector2) -> void:
	var hits: Array = []
	for node in pattern_nodes:
		var ratio = _closest_point_ratio(from_position, to_position, node.position)
		var closest = from_position.lerp(to_position, ratio)
		if closest.distance_to(node.position) <= NODE_HIT_RADIUS:
			hits.append({"ratio": ratio, "index": node.index})

	hits.sort_custom(func(a, b): return a["ratio"] < b["ratio"])
	for hit in hits:
		_link_node(hit["index"])


func _closest_point_ratio(from_position: Vector2, to_position: Vector2, point: Vector2) -> float:
	var span = to_position - from_position
	var length_squared = span.length_squared()
	if length_squared < 0.0001:
		return 0.0
	return clampf((point - from_position).dot(span) / length_squared, 0.0, 1.0)


func _get_pattern_node(grid_index: int) -> PatternNode:
	for node in pattern_nodes:
		if node.index == grid_index:
			return node
	return null


# Fully freeform: any node, any order, nodes may be revisited so a loop can be closed.
# The only block is repeating the node the finger is already resting on.
func _link_node(node_index: int) -> void:
	var node = _get_pattern_node(node_index)
	if node == null:
		return
	if linked_order.size() > 0 and linked_order[linked_order.size() - 1] == node_index:
		return

	if linked_order.size() > 0:
		var previous = _get_pattern_node(linked_order[linked_order.size() - 1])
		_spawn_link_segment(previous.position, node.position)

	node.linked = true
	linked_order.append(node_index)
	_refresh_pattern_visuals()
	_update_progress_label()
	_update_cast_button()


func _spawn_link_segment(from_position: Vector2, to_position: Vector2) -> void:
	linked_segments.append(_make_link_sprite(from_position, to_position))


func _make_link_sprite(from_position: Vector2, to_position: Vector2) -> Sprite2D:
	var segment = Sprite2D.new()
	segment.texture = TEX_SLASH
	segment.centered = true
	segment.position = (from_position + to_position) * 0.5
	segment.rotation = (to_position - from_position).angle()

	var texture_size = TEX_SLASH.get_size()
	if texture_size.x > 0.0 and texture_size.y > 0.0:
		var distance = from_position.distance_to(to_position)
		segment.scale = Vector2(distance / texture_size.x, SLASH_HEIGHT / texture_size.y)

	segment.modulate = Color(1.0, 1.0, 1.0, 0.95)
	segment.z_index = 14
	pattern_layer.add_child(segment)
	return segment


func _reset_links() -> void:
	for segment in linked_segments:
		if is_instance_valid(segment):
			segment.queue_free()
	linked_segments.clear()
	linked_order.clear()
	for node in pattern_nodes:
		node.linked = false
	_refresh_pattern_visuals()
	_update_progress_label()
	_update_cast_button()


func _clear_pattern() -> void:
	if pattern_layer != null:
		for child in pattern_layer.get_children():
			child.queue_free()
	pattern_nodes.clear()
	linked_segments.clear()
	linked_order.clear()
	_sync_pattern_canvas()


func _clear_spell_layer() -> void:
	if spell_layer == null:
		return
	for child in spell_layer.get_children():
		if child != enemy_spell:
			child.queue_free()


func _refresh_pattern_visuals() -> void:
	for node in pattern_nodes:
		if not is_instance_valid(node.sprite):
			continue
		if node.linked:
			node.sprite.modulate = Color(0.85, 1.2, 0.85, 1.0)
		else:
			node.sprite.modulate = Color(1.0, 1.0, 1.0, 0.45)
	_sync_pattern_canvas()


func _sync_pattern_canvas() -> void:
	if pattern_canvas == null:
		return

	var points: Array[Vector2] = []
	var flags: Array[bool] = []
	var steps: Array[int] = []
	for node in pattern_nodes:
		points.append(node.position)
		flags.append(node.linked)
		steps.append(linked_order.find(node.index))

	var polyline = PackedVector2Array()
	for node_index in linked_order:
		var node = _get_pattern_node(node_index)
		if node != null:
			polyline.append(node.position)

	pattern_canvas.node_points = points
	pattern_canvas.node_linked = flags
	pattern_canvas.node_steps = steps
	pattern_canvas.linked_points = polyline
	pattern_canvas.node_radius = NODE_DISPLAY_SIZE * 0.55
	pattern_canvas.queue_redraw()


# --- Shape recognition ---------------------------------------------------

# Reads the stroke the way an eye does: drop dots the line merely passed over, then judge
# by corner count, whether it closed, and which way the edges run.
func _classify_linked_path() -> Shape:
	if linked_order.size() < 2:
		return Shape.NOTHING

	var path: Array[int] = linked_order.duplicate()
	var closed: bool = path.size() >= 4 and path[0] == path[path.size() - 1]
	if closed:
		path.remove_at(path.size() - 1)

	var points := PackedVector2Array()
	for node_index in path:
		var node = _get_pattern_node(node_index)
		if node != null:
			points.append(node.position)

	if closed:
		var ring := _collapse_collinear(points, true)
		# A loop that folds back on itself encloses nothing, so read it as an open stroke.
		if _polygon_area(ring) > MIN_POLYGON_AREA:
			if ring.size() == 3:
				return Shape.TRIANGLE
			if ring.size() == 4:
				return _classify_quad(ring)
			return Shape.POLYGON

	var corners := _collapse_collinear(points, false)
	var corner_count := corners.size()
	if corner_count <= 1:
		return Shape.NOTHING
	if corner_count == 2:
		return Shape.LINE
	if corner_count == 3:
		return Shape.BEND
	return Shape.ZIGZAG


func _polygon_area(corners: PackedVector2Array) -> float:
	if corners.size() < 3:
		return 0.0
	var total := 0.0
	for i in range(corners.size()):
		var current: Vector2 = corners[i]
		var next: Vector2 = corners[(i + 1) % corners.size()]
		total += current.cross(next)
	return absf(total) * 0.5


# A dot sitting straight between its two neighbours is not a corner, just a dot on the way.
func _collapse_collinear(points: PackedVector2Array, closed: bool) -> PackedVector2Array:
	var result := points.duplicate()
	var minimum := 3 if closed else 2
	var changed := true
	while changed and result.size() > minimum:
		changed = false
		for i in range(result.size()):
			if not closed and (i == 0 or i == result.size() - 1):
				continue
			var previous: Vector2 = result[(i - 1 + result.size()) % result.size()]
			var current: Vector2 = result[i]
			var next: Vector2 = result[(i + 1) % result.size()]
			var incoming := current - previous
			var outgoing := next - current
			if absf(incoming.cross(outgoing)) > COLLINEAR_EPSILON:
				continue
			# Same line but reversing direction is a fold, not a pass-through.
			if incoming.dot(outgoing) <= 0.0:
				continue
			result.remove_at(i)
			changed = true
			break
	return result


# A square and a diamond are the same polygon rotated; orientation is what the player sees.
func _classify_quad(corners: PackedVector2Array) -> Shape:
	var axis_edges := 0
	var diagonal_edges := 0
	for i in range(corners.size()):
		var edge: Vector2 = corners[(i + 1) % corners.size()] - corners[i]
		var degrees := fposmod(rad_to_deg(edge.angle()), 90.0)
		if minf(degrees, 90.0 - degrees) < AXIS_ANGLE_TOLERANCE:
			axis_edges += 1
		else:
			diagonal_edges += 1
	return Shape.DIAMOND if diagonal_edges > axis_edges else Shape.RECTANGLE


func _shape_name(shape: Shape) -> String:
	match shape:
		Shape.LINE:
			return "SLASH"
		Shape.BEND:
			return "BEND"
		Shape.ZIGZAG:
			return "ZIGZAG"
		Shape.TRIANGLE:
			return "TRIANGLE"
		Shape.RECTANGLE:
			return "RECTANGLE"
		Shape.DIAMOND:
			return "DIAMOND"
		Shape.POLYGON:
			return "POLYGON"
	return "NOTHING"


# --- Casting -------------------------------------------------------------

func _on_cast_pressed() -> void:
	if _input_blocked():
		return
	if linked_order.size() < 2:
		return

	var drawn := _classify_linked_path()
	if drawn == required_shape:
		_counter_success()
	else:
		_counter_miss(drawn)


func _on_clear_pressed() -> void:
	if _input_blocked():
		return
	_reset_links()


func _counter_success() -> void:
	round_active = false
	input_locked = true
	dragging = false
	drag_pointer_id = -1

	if enemy_spell_tween != null and enemy_spell_tween.is_valid():
		enemy_spell_tween.kill()
	enemy_spell_tween = null

	score += SCORE_PER_COUNTER
	counter_count += 1
	rounds_survived += 1
	_update_hud()
	_update_cast_button()
	_set_status("%s countered!" % current_spell_level["name"])

	_set_player_texture(TEX_PLAYER_ATTACK)
	_spawn_player_spell(true, Shape.NOTHING)
	_fade_pattern()

	var token = round_token
	await get_tree().create_timer(PLAYER_SPELL_TRAVEL_TIME * 0.55).timeout
	if token != round_token:
		return

	_dispel_enemy_spell()

	await get_tree().create_timer(ATTACK_POSE_DURATION).timeout
	if token != round_token:
		return

	_set_player_texture(TEX_PLAYER_IDLE)

	await get_tree().create_timer(DELAY_AFTER_CLEAR).timeout
	if token != round_token:
		return

	input_locked = false
	_start_round(current_round + 1)


# Wrong shape: your spell actually fires and visibly fizzles out, but the enemy spell is
# untouched and keeps flying - only its real landing (see _on_enemy_spell_landed) does damage.
func _counter_miss(drawn: Shape) -> void:
	input_locked = true
	dragging = false
	drag_pointer_id = -1
	_update_cast_button()
	_set_status("%s fizzled! %s still incoming" % [_shape_name(drawn), current_spell_level["name"]])

	_set_player_texture(TEX_PLAYER_ATTACK)
	_spawn_player_spell(false, drawn)
	_fade_pattern()

	var token = round_token
	await get_tree().create_timer(ATTACK_POSE_DURATION).timeout
	if token != round_token or not round_active:
		return

	_set_player_texture(TEX_PLAYER_IDLE)
	_reset_links()
	input_locked = false
	_update_cast_button()


func _spawn_player_spell(success: bool, drawn: Shape) -> void:
	var spell = Sprite2D.new()
	spell.name = "PlayerSpell"
	var spell_type: SpellType = current_spell_level["texture"] if success else SHAPE_TEXTURES.get(drawn, SpellType.SLASH)
	spell.texture = PLAYER_SPELL_TEXTURES[spell_type]
	spell.centered = true
	spell.position = PLAYER_POSITION + Vector2(46.0, -12.0)
	spell.scale = _fit_scale(spell.texture, SPELL_MAX_SIZE)
	spell.z_index = 31
	spell_layer.add_child(spell)

	var travel_target = PLAYER_SPELL_TARGET
	if is_instance_valid(enemy_spell):
		travel_target = enemy_spell.position

	var tween = create_tween()
	if success:
		tween.tween_property(spell, "position", travel_target, PLAYER_SPELL_TRAVEL_TIME).set_trans(Tween.TRANS_LINEAR)
		tween.tween_property(spell, "modulate", Color(1.0, 1.0, 1.0, 0.0), 0.18)
	else:
		var fizzle_duration = PLAYER_SPELL_TRAVEL_TIME * 0.4
		var fizzle_target = spell.position.lerp(travel_target, 0.35)
		tween.tween_property(spell, "position", fizzle_target, fizzle_duration).set_trans(Tween.TRANS_LINEAR)
		tween.parallel().tween_property(spell, "modulate", Color(1.0, 0.55, 0.45, 0.0), fizzle_duration)
		tween.parallel().tween_property(spell, "scale", spell.scale * 0.3, fizzle_duration)
	tween.tween_callback(spell.queue_free)


func _fade_pattern() -> void:
	var tween = create_tween()
	tween.set_parallel(true)
	var faded_any = false
	for segment in linked_segments:
		if is_instance_valid(segment):
			tween.tween_property(segment, "modulate", Color(1.0, 1.0, 1.0, 0.0), DISPEL_DURATION)
			faded_any = true
	for node in pattern_nodes:
		if is_instance_valid(node.sprite) and node.linked:
			tween.tween_property(node.sprite, "modulate", Color(0.85, 1.2, 0.85, 0.0), DISPEL_DURATION)
			faded_any = true
	if not faded_any:
		tween.kill()


func _fail_round(reason: String) -> void:
	if game_over:
		return

	round_active = false
	game_over = true
	input_locked = true
	dragging = false
	drag_pointer_id = -1
	miss_count += 1
	round_time_left = 0.0

	_update_hud()
	_update_cast_button()
	_update_time_label()
	_set_status("Hit! %s" % reason, false)
	_set_player_texture(TEX_PLAYER_HIT)
	_despawn_enemy_spell()

	var token = round_token
	await get_tree().create_timer(HIT_POSE_DURATION).timeout
	if token != round_token:
		return

	_set_player_texture(TEX_PLAYER_IDLE)
	_clear_pattern()
	status_label.text = "Game over - survived %d rounds. Press Restart (R)" % rounds_survived
	input_locked = false


# --- Helpers -------------------------------------------------------------

func _input_blocked() -> bool:
	return game_over or input_locked or not round_active


func _fit_scale(texture: Texture2D, max_size: Vector2) -> Vector2:
	var size = texture.get_size()
	if size.x <= 0.0 or size.y <= 0.0:
		return Vector2.ONE
	var factor = minf(max_size.x / size.x, max_size.y / size.y)
	return Vector2(factor, factor)


func _set_player_texture(texture: Texture2D) -> void:
	player.texture = texture
	var size = texture.get_size()
	if size.y > 0.0:
		var factor = PLAYER_TARGET_HEIGHT / size.y
		player.scale = Vector2(factor, factor)


func _update_hud() -> void:
	score_label.text = "Score: %d" % score
	stats_label.text = "Countered: %d    Missed: %d    Survived: %d" % [counter_count, miss_count, rounds_survived]


func _update_incoming_label() -> void:
	incoming_label.text = "Counter: %s" % current_spell_level["name"]


func _update_progress_label() -> void:
	progress_label.text = "Your pattern: %s" % _shape_name(_classify_linked_path())


func _update_cast_button() -> void:
	if cast_button == null:
		return
	var blocked = _input_blocked()
	cast_button.disabled = blocked or linked_order.size() < 2
	if clear_button != null:
		clear_button.disabled = blocked or linked_order.is_empty()


func _update_time_label() -> void:
	if time_label == null:
		return
	time_label.text = "Time: %.1f" % maxf(round_time_left, 0.0)
	if round_active and round_time_left <= 3.0:
		time_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.45))
	else:
		time_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))


func _set_status(message: String, auto_clear: bool = true) -> void:
	status_token += 1
	status_label.text = message
	if auto_clear:
		_clear_status_later(status_token)


func _clear_status_later(token: int) -> void:
	await get_tree().create_timer(STATUS_DURATION).timeout
	if token != status_token or game_over:
		return
	status_label.text = ""
