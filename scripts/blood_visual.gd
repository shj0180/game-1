extends Control
## 不规则血泊：随机凹凸边缘的多边形+边缘血斑+飞溅血点，整体不透明。

var _rng := RandomNumberGenerator.new()
var _seed := 0

func setup(seed_value: int = 0) -> void:
	_seed = seed_value if seed_value != 0 else randi()
	_rng.seed = _seed
	queue_redraw()

func _draw() -> void:
	_rng.seed = _seed
	var c := size * 0.5
	# 主血泊（不规则边缘）
	_blob(c, size.x * 0.40, size.y * 0.34, 24, Color("#4a0609"))
	# 边缘外溢的血块，打破椭圆轮廓
	for i in 7:
		var a := TAU * float(i) / 7.0 + _rng.randf_range(-0.25, 0.25)
		var p := c + Vector2(cos(a) * size.x * 0.38, sin(a) * size.y * 0.32)
		draw_circle(p, _rng.randf_range(2.0, 5.0), Color("#4a0609"))
	# 深色凝血中心
	_blob(c + Vector2(size.x * 0.05, size.y * 0.04), size.x * 0.22, size.y * 0.18, 16, Color("#330407"))
	# 稍亮的血层
	_blob(c + Vector2(-size.x * 0.04, -size.y * 0.02), size.x * 0.24, size.y * 0.17, 16, Color("#7a0d13"))
	# 飞溅血滴（长短不一，带方向感）
	for i in 16:
		var ang := _rng.randf_range(0.0, TAU)
		var dist := _rng.randf_range(0.44, 0.68)
		var p := c + Vector2(cos(ang) * size.x * dist, sin(ang) * size.y * dist * 0.85)
		var r := _rng.randf_range(1.0, 3.4)
		var streak := _rng.randf() < 0.35
		if streak:
			var dir := Vector2.from_angle(ang)
			var len := r * _rng.randf_range(2.2, 4.0)
			draw_line(p - dir * len, p, Color("#5c080d"), r * 1.5, true)
			draw_circle(p, r, Color("#5c080d"))
		else:
			draw_circle(p, r, Color("#5c080d"))

func _blob(center: Vector2, rx: float, ry: float, n: int, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * float(i) / float(n)
		var wob := _rng.randf_range(0.76, 1.14)
		pts.append(center + Vector2(cos(a) * rx * wob, sin(a) * ry * wob))
	draw_colored_polygon(pts, col)
