extends Control
## 道路绘制：弯曲道路、圆角、虚线中线与方向箭头。

const PathData := preload("res://scripts/path_data.gd")

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var pts: Array = PathData.POINTS
	# 外缘
	for i in range(pts.size() - 1):
		draw_line(pts[i], pts[i + 1], Color("#2a4058"), 58.0, true)
	for p in pts:
		draw_circle(p, 29.0, Color("#2a4058"))
	# 路面
	for i in range(pts.size() - 1):
		draw_line(pts[i], pts[i + 1], Color("#173042"), 46.0, true)
	for p in pts:
		draw_circle(p, 23.0, Color("#173042"))
	# 中线虚线
	var total := PathData.total_length()
	var d := 14.0
	while d < total:
		var a := PathData.sample(d)
		var b := PathData.sample(minf(total, d + 9.0))
		draw_line(a, b, Color(0.72, 0.95, 0.65, 0.30), 2.5, true)
		d += 28.0
	# 方向箭头
	d = 70.0
	while d < total - 30.0:
		var a := PathData.sample(d)
		var b := PathData.sample(d + 12.0)
		var dir := (b - a).normalized()
		var side := dir.rotated(PI * 0.5)
		draw_polyline(PackedVector2Array([a - dir * 6.0 + side * 7.0, a, a - dir * 6.0 - side * 7.0]),
			Color(0.72, 0.95, 0.65, 0.38), 2.5, true)
		d += 110.0
