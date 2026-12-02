extends Control
## Animated, hand-drawn-style backdrop for the title screen: dusk sky,
## rolling hills, little trees, drifting clouds... and a strange light.
## (Try clicking the light.)

var _t := 0.0
var _light_pos := Vector2(0.72, 0.22)
var _light_vel := Vector2.ZERO
var _light_fled := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS


func _process(delta: float) -> void:
	_t += delta
	if _light_fled:
		_light_vel += Vector2(0.3, -0.6) * delta
		_light_pos += _light_vel * delta
	else:
		_light_pos = Vector2(0.72 + sin(_t * 0.13) * 0.06, 0.2 + sin(_t * 0.31) * 0.015)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and not _light_fled:
		var lp := _light_pos * size
		if (event as InputEventMouseButton).position.distance_to(lp) < 30.0:
			_light_fled = true
			SoundBank.play("boing", null, -8.0, 2.0)


func _draw() -> void:
	var w := size.x
	var h := size.y
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]),
		PackedColorArray([Color(0.16, 0.18, 0.38), Color(0.2, 0.2, 0.42), Color(0.98, 0.7, 0.52), Color(0.98, 0.68, 0.5)]))
	# Stars.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 70:
		var p := Vector2(rng.randf() * w, rng.randf() * h * 0.4)
		var a := 0.3 + 0.3 * sin(_t * 2.0 + i)
		draw_circle(p, rng.randf_range(0.8, 1.8), Color(1, 1, 1, a * (1.0 - p.y / (h * 0.4))))
	# Sun.
	draw_circle(Vector2(w * 0.28, h * 0.62), h * 0.11, Color(1.0, 0.86, 0.62, 0.95))
	draw_circle(Vector2(w * 0.28, h * 0.62), h * 0.16, Color(1.0, 0.8, 0.6, 0.18))
	# The light.
	var lp := _light_pos * size
	draw_circle(lp, 14.0, Color(0.6, 1.0, 0.9, 0.18))
	draw_circle(lp, 4.5, Color(0.8, 1.0, 0.95))
	# Clouds.
	for i in 5:
		var cx := fposmod(i * 0.27 * w + _t * (8.0 + i * 3.0), w + 300.0) - 150.0
		var cy := h * (0.12 + i * 0.07)
		for j in 4:
			draw_circle(Vector2(cx + j * 32.0, cy + sin(j * 1.7) * 6.0), 26.0 - absf(j - 1.5) * 6.0, Color(1, 0.88, 0.85, 0.35))
	# Hills, far to near.
	_hill(h * 0.62, 50.0, 0.004, 0.0, Color(0.47, 0.48, 0.62), false)
	_hill(h * 0.72, 40.0, 0.006, 1.7, Color(0.3, 0.42, 0.42), true)
	_hill(h * 0.84, 30.0, 0.009, 4.2, Color(0.2, 0.31, 0.24), true)


func _hill(base: float, amp: float, freq: float, phase: float, col: Color, trees: bool) -> void:
	var w := size.x
	var pts := PackedVector2Array()
	pts.append(Vector2(0, size.y))
	var x := 0.0
	while x <= w + 20.0:
		pts.append(Vector2(x, base - sin(x * freq + phase) * amp - sin(x * freq * 2.3 + phase * 2.0) * amp * 0.4))
		x += 20.0
	pts.append(Vector2(w, size.y))
	draw_colored_polygon(pts, col)
	if trees:
		var rng := RandomNumberGenerator.new()
		rng.seed = int(phase * 100.0)
		for i in 28:
			var tx := rng.randf() * w
			var ty := base - sin(tx * freq + phase) * amp - sin(tx * freq * 2.3 + phase * 2.0) * amp * 0.4 + 4.0
			var th := rng.randf_range(18.0, 38.0) * (base / size.y)
			draw_colored_polygon(PackedVector2Array([Vector2(tx - th * 0.35, ty), Vector2(tx + th * 0.35, ty), Vector2(tx, ty - th)]), col.darkened(0.15))
