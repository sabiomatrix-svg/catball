extends Node2D

## Игровой цикл уровня.
##
## ФИЗИЧЕСКОГО ДВИЖКА В ИГРЕ НЕТ — ни Area2D, ни тел. Всё движется
## скриптом, попадания считаются расстоянием между центрами каждый кадр.
## Это осознанно: раньше Area2D.body_entered не срабатывал НИ РАЗУ по
## телам, которым позиция присваивается напрямую, и баг стоил нескольких
## сборок вслепую. Проверка расстоянием детерминирована и отлаживается
## печатью чисел.
##
## Правила уровня:
##   мышей = 12 + 3*(N-1), предметов на полке = 1 + (N-1) (до потолка);
##   мыши появляются по одной на полку раз в интервал (с уровнями чаще);
##   пробегая мимо предмета, мышь сталкивает ЕГО КОПИЮ вниз, а предмет
##   остаётся на полке — следующая мышь столкнёт его снова;
##   кокос в мышь = очки по её размеру, предмет по коту = минус жизнь;
##   одновременно в воздухе не больше 1 + level/10 предметов, и какой
##   именно из толкнутых за кадр полетит — выбирается случайно;
##   мышь с уровня НЕ УХОДИТ: за краем она возвращается с другой стороны
##   и бежит по кругу, а уровень засчитан, только когда перебиты ВСЕ.
##
## И КОТУ ВСЕГДА ОСТАЁТСЯ КУДА ОТОЙТИ — см. _drop_leaves_escape.

const START_LIVES := 3
const COCONUT_SPEED := 980.0
const SPAWN_JITTER := 0.35
const SIZE_WEIGHTS := [0.52, 0.31, 0.17]   # мелкая / средняя / крупная
const CAT_LINE_FRACTION := 0.88

## «Одновременно» для падающих предметов: разница во времени прилёта к
## линии кота. 0.5 с взято из геометрии полок — предметы с верхней и
## нижней полки, сброшенные в один момент, долетают за 1.38 и 0.95 с,
## то есть разница 0.43 с и все три полки считаются ОДНОЙ волной.
## Что прилетит позже — отдельное решение со своей проверкой.
const DODGE_WINDOW := 0.5
## Просвет, который волна обязана оставить, в ширинах кота.
const DODGE_GAP_FACTOR := 1.2

@onready var background = $Background
@onready var entities = $Entities
@onready var cat = $Cat

@onready var level_label: Label = $HUD/Root/LevelLabel
@onready var score_label: Label = $HUD/Root/TopRight/ScoreLabel
@onready var stars_label: Label = $HUD/Root/TopRight/StarsLabel
@onready var lives_label: Label = $HUD/Root/LivesLabel
@onready var home_button: Button = $HUD/Root/TopLeft/HomeButton
@onready var joystick: Control = $HUD/Root/Joystick

@onready var panel: Control = $HUD/Root/Panel
@onready var panel_title: Label = $HUD/Root/Panel/Box/TitleLabel
@onready var panel_sub: Label = $HUD/Root/Panel/Box/SubLabel
@onready var panel_button: Button = $HUD/Root/Panel/ActionButton

const MOUSE_SCRIPT = preload("res://scripts/game/Mouse.gd")
const SHELF_ITEM_SCRIPT = preload("res://scripts/game/ShelfItem.gd")
const FALLING_SCRIPT = preload("res://scripts/game/FallingItem.gd")
const COCONUT_SCRIPT = preload("res://scripts/game/Coconut.gd")

var level_id: int = 1
var lives: int = START_LIVES
var mice_to_spawn: int = 0
var level_points: int = 0
var finished: bool = false
var _spawn_left: Array = []
var _spawn_interval: float = 1.6
var _max_falling: int = 1
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	get_tree().paused = false
	level_id = GameState.current_level
	_rng.seed = level_id * 7919 + 17

	var vp := get_viewport_rect().size
	background.set_theme_for_level(level_id)

	var skin: Dictionary = ShopCatalog.get_skin(GameState.selected_skin)
	cat.joystick = joystick
	cat.setup(
		Vector2(vp.x * 0.5, vp.y * CAT_LINE_FRACTION),
		skin["color"], String(skin.get("pattern", "solid"))
	)
	cat.threw.connect(_on_cat_threw)
	cat.took_hit.connect(_on_cat_took_hit)

	mice_to_spawn = LevelData.mice_for_level(level_id)
	_spawn_interval = LevelData.spawn_interval_for_level(level_id)
	_max_falling = LevelData.max_falling_for_level(level_id)
	_place_shelf_items(vp)
	for i in range(background.shelf_count()):
		# разводим полки по фазе, иначе мыши выбегают строем
		_spawn_left.append(0.4 + 0.33 * float(i))

	level_label.text = "Level %d" % level_id
	_update_labels()

	home_button.pressed.connect(_on_home_pressed)
	panel_button.pressed.connect(_on_panel_button)
	panel.visible = false

	GameState.score_changed.connect(func(_s): _update_labels())
	GameState.stars_changed.connect(func(_s): _update_labels())

	print("[Arena] level=", level_id, " mice=", mice_to_spawn,
		" items/shelf=", LevelData.items_per_shelf_for_level(level_id),
		" max_falling=", _max_falling,
		" interval=", _spawn_interval)


## Предметы стоят на полках СЛУЧАЙНО. Раньше место считалось по номеру
## предмета одинаковой формулой для всех полок, и предметы всех трёх
## выстраивались в одну вертикальную линию. Теперь полка делится на
## ячейки по числу предметов (чтобы они не налезали друг на друга), а
## внутри ячейки место берётся случайно — у каждой полки свой рисунок.
func _place_shelf_items(vp: Vector2) -> void:
	var per_shelf := LevelData.items_per_shelf_for_level(level_id)
	var left := vp.x * 0.12
	var cell := (vp.x * 0.88 - left) / float(per_shelf)
	for shelf in range(background.shelf_count()):
		var shelf_top: float = background.shelf_y(shelf, vp.y)
		for i in range(per_shelf):
			var item = SHELF_ITEM_SCRIPT.new()
			entities.add_child(item)
			item.setup(_rng.randi_range(0, 4))
			var r: float = item.item_radius()
			var lo := left + cell * float(i) + r
			var hi := left + cell * float(i + 1) - r
			var x := _rng.randf_range(minf(lo, hi), maxf(lo, hi))
			item.position = Vector2(clampf(x, r, vp.x - r), shelf_top - r)
			item.set_meta("shelf", shelf)


func _process(delta: float) -> void:
	if finished:
		return
	_spawn_tick(delta)
	_check_mice_vs_items()
	_check_coconuts_vs_mice()
	_check_falling_vs_cat()
	_check_level_end()


func _spawn_tick(delta: float) -> void:
	var vp := get_viewport_rect().size
	for shelf in range(_spawn_left.size()):
		if mice_to_spawn <= 0:
			return
		_spawn_left[shelf] = float(_spawn_left[shelf]) - delta
		if float(_spawn_left[shelf]) > 0.0:
			continue
		_spawn_left[shelf] = _spawn_interval + _rng.randf_range(-SPAWN_JITTER, SPAWN_JITTER)
		_spawn_mouse(shelf, vp)
		mice_to_spawn -= 1


func _spawn_mouse(shelf: int, vp: Vector2) -> void:
	var mouse = MOUSE_SCRIPT.new()
	entities.add_child(mouse)
	var dir := 1 if _rng.randf() < 0.5 else -1
	mouse.setup(_pick_size(), dir)
	var shelf_top: float = background.shelf_y(shelf, vp.y)
	mouse.enter_from_edge(shelf_top, vp.x)
	mouse.set_meta("shelf", shelf)


func _pick_size() -> int:
	var roll := _rng.randf()
	var acc := 0.0
	for i in range(SIZE_WEIGHTS.size()):
		acc += float(SIZE_WEIGHTS[i])
		if roll <= acc:
			return i
	return 0


## Мышь столкнула предмет, если за этот кадр перешла через его x.
## Сам предмет остаётся на полке — падает его копия.
##
## Одновременно в воздухе не больше _max_falling предметов, а КАКОЙ из
## толкнутых за кадр полетит — выбирается случайно. Брать первый по
## порядку обхода нельзя: при потолке в один предмет падал бы всегда
## один и тот же — левый на верхней полке.
func _check_mice_vs_items() -> void:
	var mice := get_tree().get_nodes_in_group("mouse")
	if mice.is_empty():
		return
	var room := _max_falling - get_tree().get_nodes_in_group("falling").size()
	if room <= 0:
		return

	var pushed: Array = []
	for item in get_tree().get_nodes_in_group("shelf_item"):
		var item_shelf: int = item.get_meta("shelf", -1)
		var item_x: float = item.position.x
		for mouse in mice:
			if int(mouse.get_meta("shelf", -1)) != item_shelf:
				continue
			var before: float = float(mouse.prev_x) - item_x
			var after: float = mouse.position.x - item_x
			if before == 0.0 or (before < 0.0) == (after < 0.0):
				continue
			# один предмет — одно падение за кадр: мышей на полке
			# скапливается много, а две копии в одной точке неотличимы
			# от одной и просто тратят кадры
			pushed.append(item)
			break

	while room > 0 and not pushed.is_empty():
		var pick := _rng.randi_range(0, pushed.size() - 1)
		var chosen = pushed[pick]
		pushed.remove_at(pick)
		if _drop_item(chosen):
			room -= 1


## Возвращает true, если предмет действительно полетел.
func _drop_item(item) -> bool:
	if not _drop_leaves_escape(item):
		return false
	var falling = FALLING_SCRIPT.new()
	entities.add_child(falling)
	falling.setup(int(item.kind))
	falling.position = item.position
	return true


## Коту ВСЕГДА должно оставаться место, куда отойти.
##
## Считаем, когда этот предмет долетит до линии кота, берём все уже
## летящие, которые придут туда примерно тогда же (DODGE_WINDOW), и
## смотрим, остаётся ли на линии свободный промежуток шире кота. Не
## остаётся — мышь пробегает мимо, и предмет в этот раз не падает.
##
## Это сознательное отступление от «мышь всегда сталкивает предмет»:
## иначе на высоких уровнях, где мыши бегают по кругу и предметов на
## полке шесть, линия перекрывается целиком и уклониться нельзя в
## принципе — уровень проигрывается не рукой, а арифметикой.
func _drop_leaves_escape(item) -> bool:
	var vp := get_viewport_rect().size
	var line_y: float = vp.y * CAT_LINE_FRACTION
	var cat_r: float = float(cat.hit_radius())
	var bounds: Vector2 = cat.lane_bounds(vp.x)
	var item_x: float = item.position.x
	var item_y: float = item.position.y
	var item_r: float = float(item.item_radius()) + cat_r
	var t0: float = FALLING_SCRIPT.drop_arrival_time(line_y - item_y)

	# отрезок занят, если его центр ближе суммы радиусов — тогда кот,
	# стоящий там, получает по голове
	var spans: Array = [Vector2(item_x - item_r, item_x + item_r)]
	for falling in get_tree().get_nodes_in_group("falling"):
		var fy: float = falling.position.y
		var t: float = FALLING_SCRIPT.arrival_time(line_y - fy, float(falling.fall_speed))
		if absf(t - t0) > DODGE_WINDOW:
			continue
		var fx: float = falling.position.x
		var r: float = float(falling.item_radius()) + cat_r
		spans.append(Vector2(fx - r, fx + r))

	return _widest_gap(spans, bounds) >= cat_r * 2.0 * DODGE_GAP_FACTOR


## Самый широкий свободный промежуток между занятыми отрезками на
## отрезке bounds (x = начало, y = конец). Отрезки приходят как Vector2
## (левая граница, правая) и могут перекрываться.
func _widest_gap(spans: Array, bounds: Vector2) -> float:
	spans.sort_custom(func(a, b): return a.x < b.x)
	var gap := 0.0
	var edge: float = bounds.x
	for span in spans:
		var lo: float = span.x
		var hi: float = span.y
		if lo > edge:
			gap = maxf(gap, lo - edge)
		edge = maxf(edge, hi)
	return maxf(gap, bounds.y - edge)


func _check_coconuts_vs_mice() -> void:
	var coconuts := get_tree().get_nodes_in_group("coconut")
	if coconuts.is_empty():
		return
	var mice := get_tree().get_nodes_in_group("mouse")
	for nut in coconuts:
		for mouse in mice:
			if not is_instance_valid(mouse) or not is_instance_valid(nut):
				continue
			var reach: float = float(nut.hit_radius()) + float(mouse.hit_radius())
			if nut.position.distance_to(mouse.position) > reach:
				continue
			level_points += int(mouse.points)
			GameState.add_points(int(mouse.points))
			AudioManager.play_sfx("score")
			mouse.queue_free()
			nut.queue_free()
			break


func _check_falling_vs_cat() -> void:
	if not cat.alive or cat.is_invulnerable():
		return
	var reach_cat: float = float(cat.hit_radius())
	for falling in get_tree().get_nodes_in_group("falling"):
		var reach: float = reach_cat + float(falling.item_radius())
		if falling.position.distance_to(cat.position) > reach:
			continue
		falling.queue_free()
		if cat.take_hit():
			break


## Уровень пройден, только когда перебиты ВСЕ мыши: уйти со сцены мышь
## не может — за краем она возвращается с другой стороны.
func _check_level_end() -> void:
	if mice_to_spawn > 0:
		return
	if not get_tree().get_nodes_in_group("mouse").is_empty():
		return
	_finish(true)


func _on_cat_threw(direction: Vector2) -> void:
	var nut = COCONUT_SCRIPT.new()
	entities.add_child(nut)
	nut.setup(direction * COCONUT_SPEED)
	nut.position = cat.position + direction * 46.0
	AudioManager.play_sfx("tap")


func _on_cat_took_hit() -> void:
	lives -= 1
	AudioManager.play_sfx("jump")   # мяу: по коту прилетело
	_update_labels()
	if lives <= 0:
		_finish(false)


func _finish(won: bool) -> void:
	if finished:
		return
	finished = true
	cat.stop_control()
	if won:
		GameState.complete_level(level_id)
		panel_title.text = "Level %d complete" % level_id
		panel_sub.text = "+%d points, +%d star" % [level_points, GameState.STARS_PER_LEVEL]
		panel_button.text = "Next level"
	else:
		panel_title.text = "Game over"
		panel_sub.text = "Out of lives. +%d points" % level_points
		panel_button.text = "Try again"
	panel.visible = true
	get_tree().paused = true


func _update_labels() -> void:
	score_label.text = "Score: %d" % GameState.score
	stars_label.text = "★ %d" % GameState.stars
	lives_label.text = "♥ %d" % maxi(lives, 0)


func _on_panel_button() -> void:
	AudioManager.play_tap()
	get_tree().paused = false
	if lives > 0:
		GameState.set_current_level(level_id + 1)
	get_tree().reload_current_scene()


func _on_home_pressed() -> void:
	AudioManager.play_tap()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
