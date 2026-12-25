extends Node2D

## Кокос, который кот бросает в мышей. Летит по прямой с постоянной
## скоростью, пока не попадёт в мышь (проверяет Arena) или не улетит
## за край экрана.

const RADIUS := 17.0

var velocity: Vector2 = Vector2.UP * 900.0
var _spin: float = 0.0


func setup(start_velocity: Vector2) -> void:
	velocity = start_velocity
	add_to_group("coconut")


func hit_radius() -> float:
	return RADIUS


func _process(delta: float) -> void:
	position += velocity * delta
	_spin += 6.0 * delta
	queue_redraw()
	var vp := get_viewport_rect().size
	if position.y < -80.0 or position.y > vp.y + 80.0 \
			or position.x < -80.0 or position.x > vp.x + 80.0:
		queue_free()


func _draw() -> void:
	draw_circle(Vector2.ZERO, RADIUS, Color8(102, 72, 48))
	draw_arc(Vector2.ZERO, RADIUS, 0, TAU, 18, Color8(74, 50, 32), 2.0, true)
	for i in range(3):
		var a := _spin + float(i) * TAU / 3.0
		draw_circle(Vector2(cos(a), sin(a)) * RADIUS * 0.45, RADIUS * 0.17, Color8(68, 46, 30))
