extends Node2D
# Walls share thick ink outlines and hard shadows. The brick pattern marks
# walls that also block cargo; other walls keep their teal diagonal stripes.

const SHADOW_OFFSET := Vector2(10, 10)
const STRIPE_SPACING := 40.0
const STRIPE_WIDTH := 20.0
const BRICK_SIZE := Vector2(48, 24)

@export_enum("Stripes", "Bricks") var pattern: String = "Stripes"

var _stripes: Array[PackedVector2Array] = []
var _last_size: Vector2 = Vector2.ZERO
var _shadow: Node2D

func _ready() -> void:
	_shadow = Node2D.new()
	_shadow.z_index = -1
	_shadow.draw.connect(_draw_shadow)
	add_child(_shadow)
	queue_redraw()

func _size() -> Vector2:
	var p := get_parent()
	return p.get("size") if p else Vector2(20, 640)

func _fill_color() -> Color:
	# Keep a hint of each level's wall tint, but make it a solid slab.
	var p := get_parent()
	var c: Color = p.get("color") if p else PushyStyle.TEAL_700
	if pattern == "Bricks":
		return Color(c, 1.0)
	return PushyStyle.TEAL_700.lerp(Color(c.r, c.g, c.b), 0.25)

func _draw_shadow() -> void:
	var s := _size()
	_shadow.draw_rect(Rect2(-s * 0.5 + SHADOW_OFFSET, s), Color(0, 0, 0, 0.35))

func _draw() -> void:
	var s := _size()
	var rect := Rect2(-s * 0.5, s)
	var fill := _fill_color()
	if pattern == "Bricks":
		_draw_bricks(rect, fill)
	else:
		draw_rect(rect, fill)
		_ensure_stripes(s)
		var stripe := Color(PushyStyle.INK, 0.12)
		for poly in _stripes:
			draw_colored_polygon(poly, stripe)
	draw_rect(rect.grow(-2.0), PushyStyle.INK, false, 4.0)
	if _shadow:
		_shadow.queue_redraw()

func _draw_bricks(rect: Rect2, fill: Color) -> void:
	# Staggered masonry joints remain readable on both thin and thick walls.
	draw_rect(rect, fill.darkened(0.5))
	var row := 0
	var y := rect.position.y
	while y < rect.end.y:
		var x := rect.position.x - (BRICK_SIZE.x * 0.5 if row % 2 else 0.0)
		var column := 0
		while x < rect.end.x:
			var brick := Rect2(Vector2(x, y), BRICK_SIZE).intersection(rect).grow(-1.5)
			if brick.has_area():
				var tint := fill.lightened(0.1) if (row + column) % 3 == 0 else fill
				draw_rect(brick, tint)
				if brick.size.x > 6.0 and brick.size.y > 6.0:
					draw_line(brick.position + Vector2(2, 2),
						Vector2(brick.end.x - 2, brick.position.y + 2), tint.lightened(0.2), 1.5)
			x += BRICK_SIZE.x
			column += 1
		y += BRICK_SIZE.y
		row += 1

func _ensure_stripes(s: Vector2) -> void:
	if s == _last_size and not _stripes.is_empty():
		return
	_last_size = s
	_stripes.clear()
	var box := PackedVector2Array([-s * 0.5, Vector2(s.x, -s.y) * 0.5, s * 0.5, Vector2(-s.x, s.y) * 0.5])
	var t := -s.x * 0.5 - s.y
	while t < s.x * 0.5 + s.y:
		# 45-degree band, clipped to the wall rectangle
		var band := PackedVector2Array([
			Vector2(t, -s.y * 0.5), Vector2(t + STRIPE_WIDTH, -s.y * 0.5),
			Vector2(t + STRIPE_WIDTH + s.y, s.y * 0.5), Vector2(t + s.y, s.y * 0.5)])
		for clipped in Geometry2D.intersect_polygons(band, box):
			_stripes.append(clipped)
		t += STRIPE_SPACING
