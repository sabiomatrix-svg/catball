extends Node2D

## Сбитый предмет: падает вниз, крутясь. От него кот и уклоняется.
## Физического движка в игре нет — падение считается скриптом, как и всё
## остальное движение (см. комментарий в Arena.gd).

const ITEM_ART = preload("res://scripts/game/ItemArt.gd")
const GRAVITY := 980.0
const SPIN_SPEED := 3.2

var kind: int = 0
var fall_speed: float = 60.0
var _spin: float = 0.0


func setup(item_kind: int) -> void:
	kind = item_kind
	add_to_group("falling")
	queue_redraw()


func item_radius() -> float:
	return ITEM_ART.radius_for(kind)


func _process(delta: float) -> void:
	fall_speed += GRAVITY * delta
	position.y += fall_speed * delta
	_spin += SPIN_SPEED * delta
	queue_redraw()
	if position.y > get_viewport_rect().size.y + 120.0:
		queue_free()


func _draw() -> void:
	ITEM_ART.draw_item(self, Vector2.ZERO, kind, _spin)
