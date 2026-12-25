extends Node2D

## Сбитый предмет: падает вниз, крутясь. От него кот и уклоняется.
## Физического движка в игре нет — падение считается скриптом, как и всё
## остальное движение (см. комментарий в Arena.gd).

const ITEM_ART = preload("res://scripts/game/ItemArt.gd")
const GRAVITY := 980.0
const SPIN_SPEED := 3.2
const START_SPEED := 60.0

var kind: int = 0
var fall_speed: float = START_SPEED
var _spin: float = 0.0


func setup(item_kind: int) -> void:
	kind = item_kind
	add_to_group("falling")
	queue_redraw()


func item_radius() -> float:
	return ITEM_ART.radius_for(kind)


## Через сколько секунд предмет пролетит dy вниз, если сейчас падает со
## скоростью v:  dy = v*t + g*t²/2  →  t = (−v + √(v² + 2·g·dy)) / g.
## Нужно Arena, чтобы считать, какие предметы прилетят к коту ОДНОВРЕМЕННО
## и не перекрыть ему всю линию разом. Статическая и живёт здесь, потому
## что g задана здесь: две копии числа разошлись бы молча.
static func arrival_time(dy: float, v: float) -> float:
	if dy <= 0.0:
		return 0.0
	return (-v + sqrt(v * v + 2.0 * GRAVITY * dy)) / GRAVITY


## То же для предмета, который ТОЛЬКО СТОЛКНУЛИ: начальная скорость своя,
## и наружу её лучше не отдавать — Arena не должна знать, с чего падение
## начинается.
static func drop_arrival_time(dy: float) -> float:
	return arrival_time(dy, START_SPEED)


func _process(delta: float) -> void:
	fall_speed += GRAVITY * delta
	position.y += fall_speed * delta
	_spin += SPIN_SPEED * delta
	queue_redraw()
	if position.y > get_viewport_rect().size.y + 120.0:
		queue_free()


func _draw() -> void:
	ITEM_ART.draw_item(self, Vector2.ZERO, kind, _spin)
