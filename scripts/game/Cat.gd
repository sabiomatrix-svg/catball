extends Node2D

## Кот внизу экрана. Двигается только влево-вправо по одной линии.
##
## УПРАВЛЕНИЕ РАЗВЕДЕНО ПО ПОЛОВИНАМ ЭКРАНА:
##   левая  — водишь пальцем, кот едет за движением пальца (относительный
##            драг, а не «куда ткнул»: палец слева, а кот может быть справа);
##   правая — джойстик прицела, отпустил — полетел кокос. Короткий тап без
##            сдвига бросает прямо вверх.
##
## Два пальца держатся по индексам касания, поэтому ходить и целиться
## можно одновременно — иначе игра требовала бы отпускать движение ради
## каждого броска.
##
## Физического движка в игре нет: всё движение и попадания считаются
## скриптом (см. Arena.gd).

signal threw(direction)
signal took_hit

const MOVE_SENSITIVITY := 1.35
const SIDE_MARGIN := 58.0
const MAX_AIM_DEG := 70.0
const MIN_AIM_DRAG := 14.0
const INVULN_TIME := 1.2
const BODY_RADIUS := 44.0
const THROW_COOLDOWN := 0.28

var alive: bool = true
var joystick = null

var _move_touch: int = -1
var _aim_touch: int = -1
var _last_move_x: float = 0.0
var _aim_start: Vector2 = Vector2.ZERO
var _aim_dir: Vector2 = Vector2.UP
var _aim_dragged: bool = false
var _invuln_left: float = 0.0
var _throw_left: float = 0.0

@onready var cat_visual := $CatVisual


func setup(start_pos: Vector2, color: Color, pattern: String) -> void:
	position = start_pos
	cat_visual.set_look(color, pattern)


func hit_radius() -> float:
	return BODY_RADIUS


## Отрезок, по которому кот может ходить. Arena считает по нему, остаётся
## ли коту куда отойти, и границу нельзя держать двумя копиями числа.
func lane_bounds(viewport_width: float) -> Vector2:
	return Vector2(SIDE_MARGIN, viewport_width - SIDE_MARGIN)


func is_invulnerable() -> bool:
	return _invuln_left > 0.0


## Возвращает true, если удар засчитан (не в неуязвимости).
func take_hit() -> bool:
	if not alive or _invuln_left > 0.0:
		return false
	_invuln_left = INVULN_TIME
	took_hit.emit()
	return true


func stop_control() -> void:
	alive = false
	_move_touch = -1
	_aim_touch = -1
	if joystick:
		joystick.reset_knob()


func _process(delta: float) -> void:
	if _throw_left > 0.0:
		_throw_left -= delta
	if _invuln_left > 0.0:
		_invuln_left -= delta
		# мигание на время неуязвимости — видно, что удар засчитан
		var blink := 0.35 + 0.65 * absf(sin(_invuln_left * 18.0))
		cat_visual.modulate.a = blink
		if _invuln_left <= 0.0:
			cat_visual.modulate.a = 1.0


func _input(event: InputEvent) -> void:
	if not alive:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_press(event.index, event.position)
		else:
			_release(event.index, event.position)
	elif event is InputEventScreenDrag:
		_drag(event.index, event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press(0, event.position)
		else:
			_release(0, event.position)
	elif event is InputEventMouseMotion and (_move_touch == 0 or _aim_touch == 0):
		_drag(0, event.position)


func _press(index: int, pos: Vector2) -> void:
	var vp := get_viewport_rect().size
	if pos.x < vp.x * 0.5:
		if _move_touch == -1:
			_move_touch = index
			_last_move_x = pos.x
	else:
		if _aim_touch == -1:
			_aim_touch = index
			_aim_start = pos
			_aim_dir = Vector2.UP
			_aim_dragged = false
			if joystick:
				joystick.set_knob(Vector2.UP, 0.0)


func _drag(index: int, pos: Vector2) -> void:
	if index == _move_touch:
		var vp := get_viewport_rect().size
		position.x = clampf(
			position.x + (pos.x - _last_move_x) * MOVE_SENSITIVITY,
			SIDE_MARGIN, vp.x - SIDE_MARGIN
		)
		_last_move_x = pos.x
	elif index == _aim_touch:
		var raw: Vector2 = pos - _aim_start
		if raw.length() > MIN_AIM_DRAG:
			_aim_dragged = true
			# бросок зажат в конус вверх: кидать вниз по мышам на полках незачем
			var angle := clampf(
				atan2(raw.x, -raw.y),
				deg_to_rad(-MAX_AIM_DEG), deg_to_rad(MAX_AIM_DEG)
			)
			_aim_dir = Vector2(sin(angle), -cos(angle))
		if joystick:
			joystick.set_knob(_aim_dir, clampf(raw.length() / 90.0, 0.0, 1.0))


func _release(index: int, _pos: Vector2) -> void:
	if index == _move_touch:
		_move_touch = -1
	elif index == _aim_touch:
		_aim_touch = -1
		if joystick:
			joystick.reset_knob()
		var dir := _aim_dir if _aim_dragged else Vector2.UP
		if _throw_left <= 0.0:
			_throw_left = THROW_COOLDOWN
			threw.emit(dir)
