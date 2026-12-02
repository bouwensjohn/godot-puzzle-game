extends Node

# Shared look & feel, matching the Pushy web page (web/index.html):
# teal backdrop, cream cards, orange buttons, thick "ink" outlines and
# hard offset shadows. Applied to every Control via the root window theme.

const TEAL_900 := Color8(18, 61, 62)
const TEAL_800 := Color8(26, 83, 82)
const TEAL_700 := Color8(34, 112, 109)
const TEAL_500 := Color8(60, 154, 146)
const TEAL_300 := Color8(140, 201, 189)
const CREAM := Color8(246, 232, 198)
const CREAM_2 := Color8(255, 246, 224)
const ORANGE := Color8(234, 138, 37)
const ORANGE_DK := Color8(184, 96, 26)
const INK := Color8(28, 26, 23)
const PURPLE := Color8(155, 93, 229)
const GREEN := Color8(98, 255, 154)
const RED := Color8(195, 42, 42)
const GROUND := Color8(63, 90, 20)

const SCRIM := Color(TEAL_900.r, TEAL_900.g, TEAL_900.b, 0.78)
const CONFETTI_COLORS := [ORANGE, CREAM, GREEN, PURPLE, TEAL_500, Color8(255, 184, 107), RED]

var display_font: Font
var body_font: Font
var theme: Theme

func _ready() -> void:
	display_font = load("res://fonts/LilitaOne-Regular.ttf")
	var nunito: FontFile = load("res://fonts/Nunito.ttf")
	var fv := FontVariation.new()
	fv.base_font = nunito
	fv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 800}
	body_font = fv
	theme = _build_theme()
	# The game's UI hangs off Node2D/CanvasLayer parents, which break theme
	# inheritance from the window, so merge into the engine default theme.
	var def := ThemeDB.get_default_theme()
	def.merge_with(theme)
	def.default_font = body_font
	def.default_font_size = theme.default_font_size
	ThemeDB.fallback_font = body_font

# A rounded box with an ink border and a hard offset shadow, like the web cards.
func box(bg: Color, border := 4, radius := 18, shadow := 8, margin := 20) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_border_width_all(border)
	sb.border_color = INK
	sb.set_corner_radius_all(radius)
	sb.corner_detail = 6
	if shadow > 0:
		sb.shadow_color = INK
		sb.shadow_size = 1
		sb.shadow_offset = Vector2(shadow, shadow)
	sb.set_content_margin_all(margin)
	sb.anti_aliasing = true
	return sb

func _build_theme() -> Theme:
	var t := Theme.new()
	t.default_font = body_font
	t.default_font_size = 32

	# Labels: cream text with a chunky ink drop shadow
	t.set_color("font_color", "Label", CREAM)
	t.set_color("font_shadow_color", "Label", INK)
	t.set_constant("shadow_offset_x", "Label", 3)
	t.set_constant("shadow_offset_y", "Label", 3)

	# Panels: dark teal card
	t.set_stylebox("panel", "PanelContainer", box(TEAL_900, 4, 22, 10, 28))
	t.set_stylebox("panel", "Panel", box(TEAL_900, 4, 22, 10, 28))

	# Buttons: orange, ink border, hard shadow that "presses in"
	var normal := box(ORANGE, 4, 16, 8, 16)
	normal.content_margin_left = 28
	normal.content_margin_right = 28
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color8(246, 160, 70)
	hover.shadow_offset = Vector2(10, 10)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.shadow_offset = Vector2(2, 2)
	pressed.bg_color = ORANGE_DK
	var focus := normal.duplicate() as StyleBoxFlat
	focus.draw_center = false
	focus.border_color = CREAM
	focus.shadow_size = 0
	focus.set_expand_margin_all(4)
	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(CREAM.r, CREAM.g, CREAM.b, 0.35)
	disabled.border_color = Color(INK.r, INK.g, INK.b, 0.6)
	disabled.shadow_offset = Vector2(4, 4)
	for type in ["Button", "CheckButton"]:
		t.set_font("font", type, display_font)
		t.set_color("font_color", type, INK)
		t.set_color("font_hover_color", type, INK)
		t.set_color("font_pressed_color", type, CREAM)
		t.set_color("font_focus_color", type, INK)
		t.set_color("font_hover_pressed_color", type, CREAM)
		t.set_color("font_disabled_color", type, Color(INK.r, INK.g, INK.b, 0.55))
	t.set_stylebox("normal", "Button", normal)
	t.set_stylebox("hover", "Button", hover)
	t.set_stylebox("pressed", "Button", pressed)
	t.set_stylebox("hover_pressed", "Button", pressed)
	t.set_stylebox("focus", "Button", focus)
	t.set_stylebox("disabled", "Button", disabled)

	# CheckButton sits on a panel, so it reads as a cream label with no box
	var empty := StyleBoxEmpty.new()
	for st in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		t.set_stylebox(st, "CheckButton", empty)
	t.set_color("font_color", "CheckButton", CREAM)
	t.set_color("font_hover_color", "CheckButton", ORANGE)
	t.set_color("font_pressed_color", "CheckButton", CREAM)
	t.set_color("font_hover_pressed_color", "CheckButton", ORANGE)
	t.set_color("font_focus_color", "CheckButton", CREAM)

	# Text fields: cream card with ink text
	var le := box(CREAM_2, 4, 12, 6, 14)
	var le_focus := le.duplicate() as StyleBoxFlat
	le_focus.border_color = ORANGE
	t.set_stylebox("normal", "LineEdit", le)
	t.set_stylebox("focus", "LineEdit", le_focus)
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("font_placeholder_color", "LineEdit", Color(INK.r, INK.g, INK.b, 0.45))
	t.set_color("caret_color", "LineEdit", INK)
	t.set_color("selection_color", "LineEdit", Color(ORANGE.r, ORANGE.g, ORANGE.b, 0.5))
	t.set_color("font_selected_color", "LineEdit", INK)

	# Sliders: cream track, orange fill
	var track := box(CREAM, 3, 8, 0, 0)
	track.content_margin_top = 6
	track.content_margin_bottom = 6
	var fill := box(ORANGE, 3, 8, 0, 0)
	fill.content_margin_top = 6
	fill.content_margin_bottom = 6
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	t.set_icon("grabber", "HSlider", _knob(ORANGE))
	t.set_icon("grabber_highlight", "HSlider", _knob(CREAM_2))

	var sep := StyleBoxLine.new()
	sep.color = Color(CREAM.r, CREAM.g, CREAM.b, 0.35)
	sep.thickness = 4
	t.set_stylebox("separator", "HSeparator", sep)
	t.set_constant("separation", "HSeparator", 12)
	return t

func _knob(fill: Color) -> Texture2D:
	var s := 36
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var c := Vector2(s, s) * 0.5 - Vector2(0.5, 0.5)
	for y in s:
		for x in s:
			var d := Vector2(x, y).distance_to(c)
			if d <= s * 0.5 - 1.0:
				img.set_pixel(x, y, INK if d > s * 0.5 - 5.0 else fill)
	return ImageTexture.create_from_image(img)

# Big title label with display font and heavy ink shadow.
func style_title(l: Label, size: int, color := CREAM) -> void:
	l.add_theme_font_override("font", display_font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", maxi(6, size / 8))
	l.add_theme_constant_override("shadow_offset_x", maxi(4, size / 12))
	l.add_theme_constant_override("shadow_offset_y", maxi(4, size / 12))

# Two party-popper confetti bursts from the bottom corners of the screen.
# Pass `below` to keep the confetti underneath that node (e.g. a message label).
func confetti_burst(parent: Node, screen: Vector2, below: Node = null) -> void:
	_popper(parent, Vector2(screen.x * 0.08, screen.y + 20), Vector2(0.45, -1), below)
	_popper(parent, Vector2(screen.x * 0.92, screen.y + 20), Vector2(-0.45, -1), below)

func _popper(parent: Node, at: Vector2, dir: Vector2, below: Node) -> void:
	var p := CPUParticles2D.new()
	p.position = at
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = 160
	p.lifetime = 3.2
	p.direction = dir.normalized()
	p.spread = 22.0
	p.initial_velocity_min = 1100.0
	p.initial_velocity_max = 1900.0
	p.gravity = Vector2(0, 1100)
	p.damping_min = 60.0
	p.damping_max = 160.0
	p.angular_velocity_min = -720.0
	p.angular_velocity_max = 720.0
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.scale_amount_min = 10.0
	p.scale_amount_max = 18.0
	var ramp := Gradient.new()
	var offs := PackedFloat32Array()
	var cols := PackedColorArray()
	for i in CONFETTI_COLORS.size():
		offs.append(float(i) / float(CONFETTI_COLORS.size()))
		cols.append(CONFETTI_COLORS[i])
	ramp.offsets = offs
	ramp.colors = cols
	ramp.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	p.color_initial_ramp = ramp
	# Little paper strips: a 1x2 white texture, scaled up and tinted
	var img := Image.create(1, 2, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	p.texture = ImageTexture.create_from_image(img)
	parent.add_child(p)
	if below and below.get_parent() == parent:
		parent.move_child(p, below.get_index())
	p.emitting = true
	p.finished.connect(p.queue_free)
