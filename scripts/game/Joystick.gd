extends Control

## Круглый джойстик прицела в правом нижнем углу. Сам он не ловит тач —
## касание обрабатывает Cat.gd по всей правой половине экрана, а джойстик
## только ПОКАЗЫВАЕТ направление броска. Так ребёнку не нужно попадать
## пальцем точно в кружок.

var _dir: Vector2 = Vector2.UP
var _amount: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_knob(dir: Vector2, amount: float) -> void:
	_dir = dir
	_amount = clampf(amount, 0.0, 1.0)
	queue_redraw()


func reset_knob() -> void:
	_dir = Vector2.UP
	_amount = 0.0
	queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.5
	if r <= 0.0:
		return
	draw_circle(c, r * 0.9, Color(1, 1, 1, 0.08))
	draw_arc(c, r * 0.9, 0, TAU, 32, Color(1, 1, 1, 0.5), r * 0.1, true)
	var knob := c + _dir * (r * 0.55 * _amount)
	draw_circle(knob, r * 0.34, Color(1, 1, 1, 0.55))
	if _amount > 0.05:
		draw_line(c, knob, Color(0.35, 0.95, 0.5, 0.8), 4.0, true)
