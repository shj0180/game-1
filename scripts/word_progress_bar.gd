extends Control
## 单词三态掌握进度条：按比例分段显示 已掌握 / 未掌握 / 未接触。
## 视觉与语法关卡的 LevelProgressBar 保持一致（深色圆角底 + 绿/黄/灰状态色）。

const STATE_ORDER := ["mastered", "unmastered", "unseen"]
const STATE_COLORS := {
	"mastered": Color("#6fd65a"),
	"unmastered": Color("#f4c542"),
	"unseen": Color("#22362b"),
}
const STATE_LABELS := {
	"mastered": "已掌握",
	"unmastered": "未掌握",
	"unseen": "未接触",
}
const BG_COLOR := Color("#101d17")
const BORDER_COLOR := Color("#2c4a38")
const LEGEND_TEXT := "绿=已掌握  黄=未掌握  灰=未接触"

var counts: Dictionary = {"total": 0, "mastered": 0, "unmastered": 0, "unseen": 0}

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0, 6)

func configure(new_counts: Dictionary) -> void:
	counts = {
		"total": int(new_counts.get("total", 0)),
		"mastered": int(new_counts.get("mastered", 0)),
		"unmastered": int(new_counts.get("unmastered", 0)),
		"unseen": int(new_counts.get("unseen", 0)),
	}
	tooltip_text = "共 %d 个 · 已掌握 %d · 未掌握 %d · 未接触 %d" % [
		int(counts["total"]), int(counts["mastered"]), int(counts["unmastered"]), int(counts["unseen"])
	]
	queue_redraw()

func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 0.0 or h <= 0.0:
		return
	var radius := int(minf(h * 0.5, 5.0))
	var bg := StyleBoxFlat.new()
	bg.bg_color = BG_COLOR
	bg.border_color = BORDER_COLOR
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(radius)
	draw_style_box(bg, Rect2(0, 0, w, h))
	var total := int(counts.get("total", 0))
	if total <= 0:
		return
	var inner_x := 1.0
	var inner_y := 1.0
	var inner_w := maxf(1.0, w - 2.0)
	var inner_h := maxf(1.0, h - 2.0)
	# 统计非空分段，分段之间留 2px 间隙（与语法进度条的分格观感一致）。
	var present := 0
	for state in STATE_ORDER:
		if int(counts.get(state, 0)) > 0:
			present += 1
	var gap := 2.0 if present > 1 else 0.0
	var usable := maxf(1.0, inner_w - gap * float(present - 1))
	var x := inner_x
	var drawn := 0
	for state in STATE_ORDER:
		var n := int(counts.get(state, 0))
		if n <= 0:
			continue
		drawn += 1
		var seg_w := usable * float(n) / float(total)
		if drawn == present:
			# 最后一段补齐到右边界，避免浮点误差留下缝隙。
			seg_w = inner_x + inner_w - x
		var col: Color = STATE_COLORS.get(state, STATE_COLORS["unseen"])
		draw_rect(Rect2(x, inner_y, maxf(0.5, seg_w), inner_h), col)
		x += seg_w + gap
	# 最上层重画描边，保证圆角边缘干净。
	var outline := StyleBoxFlat.new()
	outline.bg_color = Color(0, 0, 0, 0)
	outline.border_color = BORDER_COLOR
	outline.set_border_width_all(1)
	outline.set_corner_radius_all(radius)
	draw_style_box(outline, Rect2(0, 0, w, h))
