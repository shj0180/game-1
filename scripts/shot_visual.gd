extends Node2D
## 飞行物/刀光/命中特效的小型绘制节点。

var style := "arrow"
var direction := Vector2.RIGHT
var tint := Color("#e6d9b0")
var _t := 0.0

func _ready() -> void:
	z_index = 3000
	set_process(true)

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	var d := direction.normalized() if direction.length() > 0.01 else Vector2.RIGHT
	var p := Vector2(-d.y, d.x)
	match style:
		"arrow":
			draw_line(-d * 16.0, d * 12.0, Color("#d9c9a0"), 2.5)
			draw_colored_polygon(PackedVector2Array([d * 18.0, d * 8.0 + p * 4.5, d * 8.0 - p * 4.5]), Color("#f4f0e0"))
			draw_line(-d * 16.0, -d * 8.0, Color("#c8433f"), 2.5)
		"spear":
			draw_line(-d * 26.0, d * 16.0, Color("#8a6a3a"), 3.5)
			draw_colored_polygon(PackedVector2Array([d * 24.0, d * 10.0 + p * 5.0, d * 10.0 - p * 5.0]), Color("#b8c2c8"))
		"orb", "orb_purple":
			draw_circle(Vector2.ZERO, 10.0, Color(tint.r, tint.g, tint.b, 0.22))
			draw_circle(Vector2.ZERO, 5.5, tint)
			draw_circle(Vector2(-1.5, -1.5), 2.0, Color(1, 1, 1, 0.8))
		"holy":
			draw_circle(Vector2.ZERO, 12.0, Color(tint.r, tint.g, tint.b, 0.24))
			draw_circle(Vector2.ZERO, 6.5, tint)
			draw_line(Vector2(-4.5, 0), Vector2(4.5, 0), Color(1, 1, 1, 0.9), 2.0)
			draw_line(Vector2(0, -4.5), Vector2(0, 4.5), Color(1, 1, 1, 0.9), 2.0)
		"orb_green", "curse":
			draw_circle(Vector2.ZERO, 11.0, Color(tint.r, tint.g, tint.b, 0.20))
			draw_circle(Vector2.ZERO, 5.5, tint)
			draw_arc(Vector2.ZERO, 8.0 + sin(_t * 9.0) * 1.5, 0.0, TAU, 16, Color(tint.r, tint.g, tint.b, 0.7), 1.4)
		"slash":
			var a := Color(tint.r, tint.g, tint.b, 0.85)
			draw_arc(Vector2.ZERO, 16.0, -1.2, 1.2, 12, a, 3.0)
			draw_arc(Vector2.ZERO, 12.0, -0.6, 0.9, 10, Color(1, 1, 1, 0.5), 1.6)
		"hit":
			for i in 5:
				var ang := _t * 18.0 + i * TAU / 5.0
				var r := 4.0 + fmod(_t * 30.0, 10.0)
				draw_circle(Vector2(cos(ang), sin(ang)) * r, 2.2, Color(tint.r, tint.g, tint.b, 0.8))
		"heal":
			draw_arc(Vector2.ZERO, 8.0 + sin(_t * 8.0) * 2.0, 0.0, TAU, 20, Color("#9be564"), 2.0)
			draw_line(Vector2(-5, 0), Vector2(5, 0), Color("#9be564"), 2.5)
			draw_line(Vector2(0, -5), Vector2(0, 5), Color("#9be564"), 2.5)
		"spawn":
			draw_arc(Vector2.ZERO, 14.0 + _t * 30.0, 0.0, TAU, 24, Color(tint.r, tint.g, tint.b, maxf(0.0, 0.8 - _t * 2.0)), 2.5)
		_:
			draw_circle(Vector2.ZERO, 4.0, tint)
