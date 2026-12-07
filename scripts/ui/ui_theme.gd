class_name UITheme
extends RefCounted
## One shared look for every menu and HUD element. Change colours here.

const CREAM := Color(0.98, 0.95, 0.87)
const INK := Color(0.13, 0.15, 0.13)
const ACCENT := Color(0.96, 0.74, 0.38)
const PANEL := Color(0.09, 0.12, 0.1, 0.94)  ## (nearly opaque: the world behind made the text hard to read)

static var _theme: Theme
static var _title_font: Font


static func title_font() -> Font:
	if _title_font == null:
		var f := SystemFont.new()
		f.font_names = PackedStringArray(["Georgia", "Palatino Linotype", "Book Antiqua", "Serif"])
		_title_font = f
	return _title_font


static func get_theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	var body := SystemFont.new()
	body.font_names = PackedStringArray(["Segoe UI", "Helvetica", "Arial", "Sans-Serif"])
	t.default_font = body
	t.default_font_size = 20

	t.set_color("font_color", "Label", CREAM)
	t.set_color("font_outline_color", "Label", Color(0, 0, 0, 0.7))
	t.set_constant("outline_size", "Label", 5)

	var panel := _box(PANEL, 14, 20)
	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_stylebox("panel", "Panel", panel)

	t.set_stylebox("normal", "Button", _box(Color(0.97, 0.93, 0.83), 10, 14))
	t.set_stylebox("hover", "Button", _box(ACCENT, 10, 14))
	t.set_stylebox("pressed", "Button", _box(ACCENT.darkened(0.15), 10, 14))
	t.set_stylebox("disabled", "Button", _box(Color(0.6, 0.6, 0.6, 0.6), 10, 14))
	var focus := _box(Color(0, 0, 0, 0), 10, 14)
	focus.draw_center = false
	focus.set_border_width_all(3)
	focus.border_color = Color(1, 1, 1, 0.8)
	t.set_stylebox("focus", "Button", focus)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(c, "Button", INK)
	t.set_font_size("font_size", "Button", 22)

	for cls in ["CheckBox", "CheckButton"]:
		t.set_color("font_color", cls, CREAM)
		t.set_color("font_hover_color", cls, ACCENT)
		t.set_color("font_pressed_color", cls, CREAM)
		t.set_color("font_hover_pressed_color", cls, ACCENT)
		t.set_color("font_focus_color", cls, CREAM)
	# Tick boxes you can actually see on the dark panels: a cream outline, gold and ticked when on.
	t.set_icon("unchecked", "CheckBox", _tick_icon(false))
	t.set_icon("checked", "CheckBox", _tick_icon(true))
	t.set_constant("h_separation", "CheckBox", 12)

	t.set_color("font_selected_color", "TabContainer", INK)
	t.set_color("font_unselected_color", "TabContainer", CREAM)
	t.set_color("font_hovered_color", "TabContainer", ACCENT)
	t.set_stylebox("tab_selected", "TabContainer", _box(ACCENT, 8, 14))
	t.set_stylebox("tab_unselected", "TabContainer", _box(Color(1, 1, 1, 0.08), 8, 14))
	t.set_stylebox("tab_hovered", "TabContainer", _box(Color(1, 1, 1, 0.16), 8, 14))
	t.set_stylebox("panel", "TabContainer", _box(Color(0, 0, 0, 0.0), 0, 12))
	_theme = t
	return t


## "1 coin", "5 coins".
static func coins(n: int) -> String:
	return "%d coin%s" % [n, "" if n == 1 else "s"]


## "1 carrot", "2 carrots", "2 fish", "2 bread".
static func count_of(n: int, item_name: String) -> String:
	var plural := item_name if n == 1 or item_name.ends_with("fish") or item_name.ends_with("bread") or item_name.ends_with("s") else item_name + "s"
	return "%d %s" % [n, plural]


static func _tick_icon(on: bool) -> ImageTexture:
	const N := 26
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in N:
		for x in N:
			var edge := x < 3 or y < 3 or x >= N - 3 or y >= N - 3
			var corner := (x < 3 or x >= N - 3) and (y < 3 or y >= N - 3)
			if corner:
				continue  # (slightly rounded)
			if on:
				img.set_pixel(x, y, ACCENT if not edge else ACCENT.darkened(0.25))
			elif edge:
				img.set_pixel(x, y, CREAM)
			else:
				img.set_pixel(x, y, Color(1, 1, 1, 0.08))
	if on:
		# A thick tick: down-stroke then up-stroke.
		var pts := [Vector2(6, 13), Vector2(11, 18), Vector2(20, 7)]
		for i in 2:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			for k in 40:
				var p := a.lerp(b, k / 39.0)
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						var q := Vector2i(int(p.x) + dx, int(p.y) + dy)
						if q.x >= 0 and q.y >= 0 and q.x < N and q.y < N:
							img.set_pixelv(q, INK)
	return ImageTexture.create_from_image(img)


static func _box(c: Color, radius: int, margin: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(radius)
	s.content_margin_left = margin
	s.content_margin_right = margin
	s.content_margin_top = margin * 0.5
	s.content_margin_bottom = margin * 0.5
	return s


static func make_label(text: String, size := 20, title := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	if title:
		l.add_theme_font_override("font", title_font())
	return l
