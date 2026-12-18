extends Control
## 关卡逐题进度条：每一道题占一格。
## 绿色 = 该题已连续答对 6 次；黄色 = 答对过但未满 6 连；红色 = 最近一次做错；空 = 还没做过。

const GREEN_STREAK := 6
const STATE_COLORS := {
	"green": Color("#6fd65a"),
	"yellow": Color("#f4c542"),
	"red": Color("#e5614f"),
	"empty": Color("#22362b"),
}
const BG_COLOR := Color("#101d17")
const BORDER_COLOR := Color("#2c4a38")
const LEGEND_TEXT := "绿=连续答对6次  黄=答对未满6次  红=做错  空=未做"

var states: Array = []

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func configure(new_states: Array) -> void:
	states = new_states.duplicate()
	queue_redraw()

func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 0.0 or h <= 0.0:
		return
	var bg := StyleBoxFlat.new()
	bg.bg_color = BG_COLOR
	bg.border_color = BORDER_COLOR
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(int(minf(h * 0.5, 5.0)))
	draw_style_box(bg, Rect2(0, 0, w, h))
	var n := states.size()
	if n <= 0:
		return
	var inner_x := 1.0
	var inner_w := maxf(1.0, w - 2.0)
	var inner_y := 1.0
	var inner_h := maxf(1.0, h - 2.0)
	var seg := inner_w / float(n)
	var gap := 0.0
	if seg > 5.0:
		gap = minf(2.0, seg * 0.18)
	elif seg > 2.0:
		gap = 0.5
	for i in n:
		var col: Color = STATE_COLORS.get(String(states[i]), STATE_COLORS["empty"])
		var x := inner_x + float(i) * seg + gap * 0.5
		var sw := maxf(0.5, seg - gap)
		draw_rect(Rect2(x, inner_y, sw, inner_h), col)
