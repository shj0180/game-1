extends Control
## 机枪手：身体贴图 + 独立旋转枪管 + 枪口火光

const BODY_TEX := preload("res://data/sprites/gunner_body.svg")
const BARREL_TEX := preload("res://data/sprites/gunner_barrel.svg")
const PIVOT_Y := 0.55

var aim_angle := -PI * 0.5
var flash := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	draw_texture_rect(BODY_TEX, Rect2(Vector2.ZERO, size), false)
	var pivot := Vector2(size.x * 0.5, size.y * PIVOT_Y)
	draw_set_transform(pivot, aim_angle, Vector2.ONE)
	var bw := size.x * 1.08
	var bh := bw * 64.0 / 180.0
	var kick := flash * 7.0
	draw_texture_rect(BARREL_TEX, Rect2(Vector2(-kick, -bh * 0.5), Vector2(bw, bh)), false)
	if flash > 0.02:
		var tip := Vector2(bw - kick - bh * 0.35, 0.0)
		var a: float = clampf(flash, 0.0, 1.0)
		draw_circle(tip, bh * 0.62 * (0.5 + a * 0.5), Color(1.0, 0.72, 0.25, a * 0.5))
		var star := PackedVector2Array()
		var n := 8
		for i in n:
			var ang := TAU * float(i) / float(n)
			var r := bh * (0.46 if i % 2 == 0 else 0.18) * (0.6 + a * 0.4)
			star.append(tip + Vector2(cos(ang), sin(ang)) * r)
		draw_colored_polygon(star, Color(1.0, 0.95, 0.7, a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
