extends Node2D

@export var size: float = 36.0
var velocity: Vector2 = Vector2.ZERO
var held: bool = false

func update_free(delta: float) -> void:
	# drift with slight damping
	velocity *= 0.998
	position += velocity * delta

func _draw() -> void:
	var s: float = size
	var ink := PushyStyle.INK
	var r := Rect2(Vector2(-s/2, -s/2), Vector2(s, s))
	# hard drop shadow, always down-right on screen
	var sh := Vector2(5, 6).rotated(-global_rotation)
	draw_rect(Rect2(r.position + sh, r.size), Color(0, 0, 0, 0.25))
	draw_rect(r, Color8(255,184,107))
	# planks
	draw_line(Vector2(-s/2, -s/6), Vector2(s/2, -s/6), Color(ink, 0.25), 2.0)
	draw_line(Vector2(-s/2, s/6), Vector2(s/2, s/6), Color(ink, 0.25), 2.0)
	draw_rect(r, ink, false, 3.0)
	draw_circle(Vector2.ZERO, s*0.2, Color8(255,184,107))
	draw_arc(Vector2.ZERO, s*0.2, 0, TAU, 32, ink, 3.0, true)

func _process(_delta: float) -> void:
	queue_redraw()
