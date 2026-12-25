extends Node2D

## Предмет, стоящий на полке. Мышь, пробегая мимо, сталкивает его —
## но сам предмет С ПОЛКИ НЕ ПРОПАДАЕТ: падает его копия (FallingItem),
## а этот остаётся, и следующая мышь столкнёт его снова.

const ITEM_ART = preload("res://scripts/game/ItemArt.gd")

var kind: int = 0


func setup(item_kind: int) -> void:
	kind = item_kind
	add_to_group("shelf_item")
	queue_redraw()


func item_radius() -> float:
	return ITEM_ART.radius_for(kind)


func _draw() -> void:
	ITEM_ART.draw_item(self, Vector2.ZERO, kind, 0.0)
