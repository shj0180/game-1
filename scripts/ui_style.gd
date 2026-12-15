extends RefCounted
## 全局配色与 UI 小工具

const COL_BG := Color("#0e1a15")
const COL_PANEL := Color("#16261f")
const COL_PANEL_LIGHT := Color("#1e3529")
const COL_BORDER := Color("#2c4a38")
const COL_ACCENT := Color("#9be564")
const COL_ACCENT_DARK := Color("#5c9a3c")
const COL_TEXT := Color("#eaf4e6")
const COL_MUTED := Color("#9db3a4")
const COL_DANGER := Color("#e5614f")
const COL_GOLD := Color("#f4c542")

static func make_theme() -> Theme:
	var t := Theme.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["PingFang SC", "Hiragino Sans GB", "Microsoft YaHei", "Noto Sans CJK SC", "sans-serif"])
	t.default_font = font
	t.default_font_size = 20
	return t

static func flat(bg: Color, radius: int = 12, border: Color = Color(0, 0, 0, 0), border_w: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb

static func style_button(btn: Button, bg: Color = COL_PANEL_LIGHT, hover: Color = Color("#2b4c3c"), pressed: Color = Color("#132019"), fg: Color = COL_TEXT, font_size: int = 22, radius: int = 10) -> void:
	btn.add_theme_stylebox_override("normal", flat(bg, radius))
	btn.add_theme_stylebox_override("hover", flat(hover, radius))
	btn.add_theme_stylebox_override("pressed", flat(pressed, radius))
	btn.add_theme_stylebox_override("focus", flat(bg, radius, COL_ACCENT, 2))
	btn.add_theme_stylebox_override("disabled", flat(Color("#243229"), radius))
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", fg)
	btn.add_theme_color_override("font_focus_color", fg)
	btn.add_theme_color_override("font_disabled_color", COL_MUTED.darkened(0.25))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
