extends Node2D

@export var size: float = 48.0
var snapped: bool = false
var locked: bool = false
const SLOT_TEX: Texture2D = preload("res://textures/slot.jpg")
const LOCK_COLOR: Color = GameConfig.SLOT_LOCK_COLOR

func _draw() -> void:
	var s: float = size
	var ink := PushyStyle.INK
	var glow := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * 4.0)
	var ring_r := GameConfig.SNAP_RADIUS * 1.3 + glow * 4.0
	var ring_col: Color = GameConfig.SLOT_LOCK_COLOR if locked else GameConfig.SLOT_NORMAL_ARC_COLOR
	if snapped:
		ring_col = PushyStyle.GREEN
	elif not locked:
		ring_col.a = 0.55 + glow * 0.45
	# pulsing ring with ink rims
	draw_arc(Vector2.ZERO, ring_r + 6.0, 0, TAU, 64, ink, 3.0, true)
	draw_arc(Vector2.ZERO, ring_r, 0, TAU, 64, ring_col, 9.0, true)
	draw_arc(Vector2.ZERO, ring_r - 6.0, 0, TAU, 64, ink, 2.0, true)
	draw_texture_rect(SLOT_TEX, Rect2(Vector2(-s/2, -s/2), Vector2(s, s)), false)
	var col: Color = PushyStyle.GREEN if snapped else Color8(154,166,255)
	draw_rect(Rect2(Vector2(-s/2, -s/2), Vector2(s, s)), ink, false, 6.0)
	draw_rect(Rect2(Vector2(-s/2 + 3, -s/2 + 3), Vector2(s - 6, s - 6)), col, false, 3.0)

func _process(_delta: float) -> void:
	queue_redraw()
