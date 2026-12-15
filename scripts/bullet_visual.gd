extends Control
## 子弹：发光弹丸 + 拖尾 + 星芒。位置由 battle.gd 的 tween 驱动。

const COL_CORE := Color("#fff9d6")
const COL_MID := Color("#ffd94a")
const COL_OUTER := Color("#ff9c2e")
const MAX_TRAIL := 16

var trail: Array = []
var spin := 0.0
var _last_pos := Vector2.INF

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)

func _process(delta: float) -> void:
	spin += delta * 14.0
	var p := position + size * 0.5
	if _last_pos == Vector2.INF or p.distance_to(_last_pos) > 4.0:
		trail.append(p)
		_last_pos = p
		if trail.size() > MAX_TRAIL:
			trail.pop_front()
	queue_redraw()

func _draw() -> void:
	# 拖尾：由远到近渐亮渐大
	for i in trail.size():
		var t := float(i + 1) / float(trail.size())
		var local: Vector2 = trail[i] - position
		var r := 2.0 + 7.5 * t
		draw_circle(local, r, Color(COL_OUTER.r, COL_OUTER.g, COL_OUTER.b, 0.10 + 0.22 * t))
		draw_circle(local, r * 0.55, Color(COL_MID.r, COL_MID.g, COL_MID.b, 0.12 + 0.35 * t))
	var c := size * 0.5
	draw_circle(c, size.x * 0.62, Color(COL_OUTER.r, COL_OUTER.g, COL_OUTER.b, 0.16))
	draw_circle(c, size.x * 0.42, Color(COL_MID.r, COL_MID.g, COL_MID.b, 0.42))
	var star := PackedVector2Array()
	for i in 8:
		var ang := spin + TAU * float(i) / 8.0
		var r := size.x * (0.52 if i % 2 == 0 else 0.2)
		star.append(c + Vector2(cos(ang), sin(ang)) * r)
	draw_colored_polygon(star, Color(COL_MID.r, COL_MID.g, COL_MID.b, 0.85))
	draw_circle(c, size.x * 0.26, COL_CORE)
