extends Control
## 大地图区域高亮：按各大陆地形轮廓绘制描边（悬停时显示）。

var polygons: Dictionary = {}   # rid -> Array[PackedVector2Array]
var accent_colors: Dictionary = {}  # rid -> Color
var hovered_id := ""

func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(1160, 560)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_hover(rid: String) -> void:
	if rid == hovered_id:
		return
	hovered_id = rid
	queue_redraw()

func _draw() -> void:
	if hovered_id == "" or not polygons.has(hovered_id):
		return
	var col: Color = accent_colors.get(hovered_id, Color(0.6, 0.9, 0.4))
	var shapes: Array = polygons[hovered_id]
	for raw in shapes:
		var pts: PackedVector2Array = raw
		if pts.size() < 3:
			continue
		draw_colored_polygon(pts, Color(col.r, col.g, col.b, 0.10))
		var closed := PackedVector2Array(pts)
		closed.append(pts[0])
		draw_polyline(closed, Color(col.r, col.g, col.b, 0.16), 14.0, true)
		draw_polyline(closed, Color(col.r, col.g, col.b, 0.42), 7.0, true)
		draw_polyline(closed, Color(col.r, col.g, col.b, 0.95), 3.0, true)
