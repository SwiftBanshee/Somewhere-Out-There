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


## --- Paper look (the journal and the town board) -----------------------------

const PAPER := Color(0.97, 0.94, 0.85)
const PAPER_INK := Color(0.2, 0.15, 0.11)
const PAPER_DONE := Color(0.62, 0.36, 0.06)   ## ticked-off things, in brown-gold ink
const PAPER_HEAD := Color(0.5, 0.16, 0.1)     ## headings, in red-brown ink
const LEATHER := Color(0.34, 0.2, 0.12)

static var _paper_theme: Theme
static var _hand_font: Font


## A handwriting font for headings (falls back to the serif title font).
static func hand_font() -> Font:
	if _hand_font == null:
		var f := SystemFont.new()
		f.font_names = PackedStringArray(["Segoe Print", "Ink Free", "Bradley Hand", "Georgia", "Serif"])
		_hand_font = f
	return _hand_font


## Dark ink on cream paper: for windows that are meant to look like a notebook or notices.
static func paper_theme() -> Theme:
	if _paper_theme:
		return _paper_theme
	var t := get_theme().duplicate() as Theme
	t.set_color("font_color", "Label", PAPER_INK)
	t.set_constant("outline_size", "Label", 0)
	for cls in ["CheckBox", "CheckButton"]:
		for c in ["font_color", "font_pressed_color", "font_focus_color"]:
			t.set_color(c, cls, PAPER_INK)
		t.set_color("font_hover_color", cls, PAPER_HEAD)
		t.set_color("font_hover_pressed_color", cls, PAPER_HEAD)
	t.set_icon("unchecked", "CheckBox", _tick_icon(false, PAPER_INK))
	t.set_icon("checked", "CheckBox", _tick_icon(true, PAPER_INK))
	var btn := _box(Color(0.86, 0.77, 0.6), 8, 14)
	btn.set_border_width_all(2)
	btn.border_color = LEATHER.lightened(0.2)
	t.set_stylebox("normal", "Button", btn)
	t.set_stylebox("disabled", "Button", _box(Color(0.5, 0.45, 0.4, 0.25), 8, 14))
	t.set_color("font_disabled_color", "Button", Color(0.3, 0.25, 0.2, 0.6))
	# Tabs are bookmark ribbons sticking out of the top of the page.
	t.set_color("font_selected_color", "TabContainer", PAPER)
	t.set_color("font_unselected_color", "TabContainer", PAPER_INK)
	t.set_color("font_hovered_color", "TabContainer", PAPER_HEAD)
	var sel := _box(Color(0.66, 0.2, 0.15), 6, 14)
	sel.corner_radius_bottom_left = 0
	sel.corner_radius_bottom_right = 0
	t.set_stylebox("tab_selected", "TabContainer", sel)
	var unsel := _box(Color(0.36, 0.22, 0.12, 0.14), 6, 14)
	unsel.corner_radius_bottom_left = 0
	unsel.corner_radius_bottom_right = 0
	t.set_stylebox("tab_unselected", "TabContainer", unsel)
	t.set_stylebox("tab_hovered", "TabContainer", _box(Color(0.36, 0.22, 0.12, 0.25), 6, 14))
	var under := _box(Color(0, 0, 0, 0), 0, 12)
	under.border_width_top = 2
	under.border_color = Color(0.66, 0.2, 0.15, 0.6)
	t.set_stylebox("panel", "TabContainer", under)
	t.set_stylebox("background", "ProgressBar", _box(Color(0.36, 0.22, 0.12, 0.2), 4, 0))
	t.set_stylebox("fill", "ProgressBar", _box(Color(0.5, 0.62, 0.3), 4, 0))
	_paper_theme = t
	return t


## A leather notebook cover (put a page() inside it).
static func cover_box() -> StyleBoxFlat:
	var s := _box(LEATHER, 14, 14)
	s.content_margin_top = 14
	s.content_margin_bottom = 14
	s.set_border_width_all(3)
	s.border_color = LEATHER.darkened(0.35)
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 18
	return s


## Lined notebook paper with a red margin line.
static func page_box(margin := 30.0) -> StyleBoxTexture:
	var img := Image.create(256, 30, false, Image.FORMAT_RGBA8)
	img.fill(PAPER)
	for x in 256:
		img.set_pixel(x, 29, Color(0.62, 0.74, 0.86, 0.9))
	var tex := ImageTexture.create_from_image(img)
	var s := StyleBoxTexture.new()
	s.texture = tex
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	s.content_margin_left = margin + 14
	s.content_margin_right = margin
	s.content_margin_top = margin * 0.6
	s.content_margin_bottom = margin * 0.6
	return s


## A plain sheet of paper (a notice pinned to the board).
static func sheet_box(tint := PAPER) -> StyleBoxFlat:
	var s := _box(tint, 2, 16)
	s.content_margin_top = 18
	s.content_margin_bottom = 12
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 6
	s.shadow_offset = Vector2(3, 4)
	return s


## "1 coin", "5 coins".
static func coins(n: int) -> String:
	return "%d coin%s" % [n, "" if n == 1 else "s"]


## "1 carrot", "2 carrots", "2 fish", "2 bread".
static func count_of(n: int, item_name: String) -> String:
	var plural := item_name if n == 1 or item_name.ends_with("fish") or item_name.ends_with("bread") or item_name.ends_with("s") else item_name + "s"
	return "%d %s" % [n, plural]


static func _tick_icon(on: bool, edge_col := CREAM) -> ImageTexture:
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
				img.set_pixel(x, y, edge_col)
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
