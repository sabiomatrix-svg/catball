extends Control

## Подсказка левой зоны: «води пальцем — кот идёт влево-вправо».
## Не интерактивна, движение ловит Cat.gd по всей левой половине экрана.

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.42
	if r <= 0.0:
		return
	var col := Color(1, 1, 1, 0.4)
	for side in [-1.0, 1.0]:
		var tip := c + Vector2(side * r * 1.25, 0)
		draw_colored_polygon(PackedVector2Array([
			tip,
			tip - Vector2(side * r * 0.5, r * 0.42),
			tip - Vector2(side * r * 0.5, -r * 0.42),
		]), col)
	draw_arc(c, r * 0.55, 0, TAU, 24, Color(1, 1, 1, 0.22), 3.0, true)
