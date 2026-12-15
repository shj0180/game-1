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
	var font: Font = null
	if ResourceLoader.exists("res://assets/fonts/NotoSansSC-Regular.otf"):
		font = load("res://assets/fonts/NotoSansSC-Regular.otf") as Font
	if font != null and ResourceLoader.exists("res://assets/fonts/DejaVuSans.ttf"):
		var ipa_font := load("res://assets/fonts/DejaVuSans.ttf") as Font
		if ipa_font != null:
			var fallbacks: Array[Font] = [ipa_font]
			font.fallbacks = fallbacks
	if font == null:
		var sys := SystemFont.new()
		sys.font_names = PackedStringArray(["PingFang SC", "Hiragino Sans GB", "Microsoft YaHei", "Noto Sans CJK SC", "sans-serif"])
		font = sys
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
	add_button_anim(btn)


static func _set_scale(node: Control, target: Vector2, dur: float) -> void:
	var old = node.get_meta("fx_scale_tween") if node.has_meta("fx_scale_tween") else null
	if old != null and is_instance_valid(old):
		old.kill()
	var tw := node.create_tween()
	tw.tween_property(node, "scale", target, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	node.set_meta("fx_scale_tween", tw)

static func add_button_anim(btn: Button) -> void:
	if btn.has_meta("btn_anim"):
		return
	btn.set_meta("btn_anim", true)
	btn.pivot_offset = btn.size * 0.5
	btn.resized.connect(func() -> void:
		btn.pivot_offset = btn.size * 0.5
	)
	btn.mouse_entered.connect(func() -> void:
		if not btn.disabled:
			_set_scale(btn, Vector2(1.03, 1.03), 0.08)
	)
	btn.mouse_exited.connect(func() -> void:
		_set_scale(btn, Vector2.ONE, 0.1)
	)
	btn.button_down.connect(func() -> void:
		if not btn.disabled:
			_set_scale(btn, Vector2(0.95, 0.95), 0.05)
	)
	btn.button_up.connect(func() -> void:
		_set_scale(btn, Vector2.ONE, 0.12)
	)

static func add_button_sfx(btn: Button, sfx, sound: String = "click") -> void:
	if btn.has_meta("btn_sfx"):
		return
	btn.set_meta("btn_sfx", true)
	btn.pressed.connect(func() -> void:
		if sfx != null and sfx.has_method("play"):
			sfx.play(sound, 0.05)
	)

static func pulse(ctrl: Control, amount: float = 1.06, dur: float = 0.16) -> void:
	if ctrl == null:
		return
	ctrl.pivot_offset = ctrl.size * 0.5
	var old = ctrl.get_meta("fx_pulse_tween") if ctrl.has_meta("fx_pulse_tween") else null
	if old != null and is_instance_valid(old):
		old.kill()
	var tw := ctrl.create_tween()
	tw.tween_property(ctrl, "scale", Vector2(amount, amount), dur * 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "scale", Vector2.ONE, dur * 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	ctrl.set_meta("fx_pulse_tween", tw)

static func flash_color(ctrl: CanvasItem, color: Color, dur: float = 0.25) -> void:
	if ctrl == null:
		return
	ctrl.modulate = color
	var tw := ctrl.create_tween()
	tw.tween_property(ctrl, "modulate", Color.WHITE, dur)
