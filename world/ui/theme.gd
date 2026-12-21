extends RefCounted
## Unified Jinxing V4 Automotive Minimalist Design System.
## Slate-charcoal frosted glass, alabaster ink, jade-emerald primary accent,
## amber caution, coral-red alert. Clear states for Normal / Hover / Focus / Pressed / Disabled.

const BG_GLASS := Color(0.055, 0.082, 0.106, 0.86)
const BG_PANEL := Color(0.068, 0.098, 0.125, 0.93)
const BG_CARD := Color(0.095, 0.132, 0.165, 0.78)
const BG_CARD_HOVER := Color(0.135, 0.184, 0.228, 0.90)
const BG_CHIP := Color(1.0, 1.0, 1.0, 0.09)
const BG_SCRIM := Color(0.025, 0.040, 0.055, 0.62)

const BORDER_SOFT := Color(1.0, 1.0, 1.0, 0.12)
const BORDER_STRONG := Color(1.0, 1.0, 1.0, 0.24)

const INK_PRIMARY := Color(0.95, 0.965, 0.975, 1.0)
const INK_SECONDARY := Color(0.71, 0.77, 0.82, 1.0)
const INK_MUTED := Color(0.50, 0.57, 0.63, 1.0)

const ACCENT := Color(0.176, 0.831, 0.627, 1.0) # #2DD4A0 Jade Emerald
const ACCENT_DARK := Color(0.095, 0.56, 0.42, 1.0)
const ACCENT_SOFT := Color(0.176, 0.831, 0.627, 0.18)
const AMBER := Color(0.961, 0.651, 0.137, 1.0) # #F5A623
const AMBER_SOFT := Color(0.961, 0.651, 0.137, 0.20)
const DANGER := Color(0.937, 0.325, 0.314, 1.0) # #EF5350
const DANGER_SOFT := Color(0.937, 0.325, 0.314, 0.20)

static var _font_reg: Font = null
static var _font_semi: Font = null
static var _font_bold: Font = null

static func font(weight: int = 500) -> Font:
	if _font_reg == null:
		var use_embedded := OS.has_feature("web") or OS.has_feature("mobile")
		if use_embedded and ResourceLoader.exists("res://brand/ui_zh.ttf"):
			var f := load("res://brand/ui_zh.ttf")
			if f is FontFile:
				var fv_s := FontVariation.new()
				fv_s.base_font = f
				fv_s.variation_embolden = 0.28
				var fv_b := FontVariation.new()
				fv_b.base_font = f
				fv_b.variation_embolden = 0.55
				_font_reg = f
				_font_semi = fv_s
				_font_bold = fv_b
		if _font_reg == null:
			var sf := SystemFont.new()
			sf.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "PingFang SC", "Noto Sans CJK SC", "SimHei"])
			sf.font_weight = 400
			sf.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
			var sfs := SystemFont.new()
			sfs.font_names = sf.font_names
			sfs.font_weight = 600
			var sfb := SystemFont.new()
			sfb.font_names = sf.font_names
			sfb.font_weight = 700
			_font_reg = sf
			_font_semi = sfs
			_font_bold = sfb
	if weight >= 700:
		return _font_bold
	if weight >= 600:
		return _font_semi
	return _font_reg

static func box(bg: Color, radius: int = 10, border: Color = Color(0, 0, 0, 0), bw: int = 0, pad_h: int = 16, pad_v: int = 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	if bw > 0:
		sb.border_color = border
		sb.set_border_width_all(bw)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb

static func label(text: String, size: int = 15, color: Color = INK_PRIMARY, weight: int = 400) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(weight))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func keycap(text: String, accent: bool = false) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(
		ACCENT_SOFT if accent else Color(1, 1, 1, 0.12),
		5,
		ACCENT if accent else Color(1, 1, 1, 0.28),
		1,
		7,
		2
	))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := label(text, 12, ACCENT if accent else INK_PRIMARY, 700)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p

static func style_button(btn: Button, variant: String = "secondary", font_sz: int = 16, pad_h: int = 20, pad_v: int = 11):
	btn.add_theme_font_override("font", font(600 if variant != "ghost" else 500))
	btn.add_theme_font_size_override("font_size", font_sz)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.focus_mode = Control.FOCUS_ALL
	var norm_bg := BG_CARD
	var hov_bg := BG_CARD_HOVER
	var press_bg := Color(0.08, 0.11, 0.14, 0.96)
	var border_c := BORDER_SOFT
	var ink := INK_PRIMARY
	var hov_ink := INK_PRIMARY
	if variant == "primary":
		norm_bg = ACCENT
		hov_bg = Color(0.24, 0.89, 0.69, 1.0)
		press_bg = ACCENT_DARK
		border_c = Color(0, 0, 0, 0)
		ink = Color(0.035, 0.085, 0.070, 1.0)
		hov_ink = ink
	elif variant == "hero_menu":
		norm_bg = Color(0.08, 0.12, 0.155, 0.84)
		hov_bg = Color(0.13, 0.20, 0.23, 0.94)
		press_bg = Color(0.176, 0.831, 0.627, 0.26)
		border_c = Color(1.0, 1.0, 1.0, 0.14)
	elif variant == "danger":
		norm_bg = Color(0.32, 0.11, 0.12, 0.85)
		hov_bg = DANGER
		press_bg = Color(0.72, 0.20, 0.20, 1.0)
		border_c = Color(0.937, 0.325, 0.314, 0.45)
	elif variant == "ghost":
		norm_bg = Color(0, 0, 0, 0)
		hov_bg = Color(1, 1, 1, 0.10)
		press_bg = Color(1, 1, 1, 0.16)
		border_c = Color(0, 0, 0, 0)
		ink = INK_SECONDARY
	elif variant == "tab":
		norm_bg = Color(0, 0, 0, 0)
		hov_bg = Color(1, 1, 1, 0.08)
		press_bg = ACCENT_SOFT
		border_c = Color(0, 0, 0, 0)
		ink = INK_SECONDARY
	elif variant == "tab_active":
		norm_bg = ACCENT_SOFT
		hov_bg = Color(0.176, 0.831, 0.627, 0.26)
		press_bg = ACCENT_SOFT
		border_c = ACCENT
		ink = ACCENT
		hov_ink = ACCENT

	var bw := 1 if (variant in ["secondary", "hero_menu", "danger", "tab_active"]) else 0
	var rad := 9 if variant != "tab" and variant != "tab_active" else 7
	var n_sb := box(norm_bg, rad, border_c, bw, pad_h, pad_v)
	if variant == "hero_menu":
		n_sb.border_width_left = 3
		n_sb.border_color = Color(1, 1, 1, 0.20)
	var h_sb := box(hov_bg, rad, ACCENT if variant != "danger" else DANGER, 1, pad_h, pad_v)
	if variant == "hero_menu":
		h_sb.border_width_left = 4
		h_sb.border_color = ACCENT
	var p_sb := box(press_bg, rad, ACCENT if variant != "danger" else DANGER, 1, pad_h, pad_v)
	var f_sb := box(hov_bg, rad, ACCENT, 2, pad_h, pad_v)
	var d_sb := box(Color(1, 1, 1, 0.05), rad, Color(1, 1, 1, 0.06), 1, pad_h, pad_v)

	btn.add_theme_stylebox_override("normal", n_sb)
	btn.add_theme_stylebox_override("hover", h_sb)
	btn.add_theme_stylebox_override("pressed", p_sb)
	btn.add_theme_stylebox_override("focus", f_sb)
	btn.add_theme_stylebox_override("disabled", d_sb)
	btn.add_theme_color_override("font_color", ink)
	btn.add_theme_color_override("font_hover_color", hov_ink)
	btn.add_theme_color_override("font_pressed_color", hov_ink)
	btn.add_theme_color_override("font_focus_color", hov_ink)
	btn.add_theme_color_override("font_disabled_color", INK_MUTED)

static func build_app_theme() -> Theme:
	var th := Theme.new()
	th.default_font = font(400)
	th.default_font_size = 15
	# HSlider styling
	th.set_stylebox("slider", "HSlider", box(Color(1, 1, 1, 0.14), 4, Color(0, 0, 0, 0), 0, 0, 3))
	th.set_stylebox("grabber_area", "HSlider", box(ACCENT, 4, Color(0, 0, 0, 0), 0, 0, 3))
	th.set_stylebox("grabber_area_highlight", "HSlider", box(Color(0.28, 0.90, 0.71, 1.0), 4, Color(0, 0, 0, 0), 0, 0, 3))
	# CheckButton / OptionButton
	th.set_color("font_color", "OptionButton", INK_PRIMARY)
	th.set_stylebox("normal", "OptionButton", box(BG_CARD, 8, BORDER_SOFT, 1, 14, 8))
	th.set_stylebox("hover", "OptionButton", box(BG_CARD_HOVER, 8, ACCENT, 1, 14, 8))
	th.set_stylebox("pressed", "OptionButton", box(BG_CARD_HOVER, 8, ACCENT, 1, 14, 8))
	th.set_stylebox("focus", "OptionButton", box(BG_CARD_HOVER, 8, ACCENT, 2, 14, 8))
	# PopupMenu
	th.set_stylebox("panel", "PopupMenu", box(BG_PANEL, 8, BORDER_STRONG, 1, 6, 6))
	th.set_stylebox("hover", "PopupMenu", box(ACCENT_SOFT, 5, Color(0, 0, 0, 0), 0, 6, 4))
	th.set_color("font_color", "PopupMenu", INK_PRIMARY)
	th.set_color("font_hover_color", "PopupMenu", ACCENT)
	# ScrollBar
	th.set_stylebox("scroll", "VScrollBar", box(Color(1, 1, 1, 0.05), 4, Color(0, 0, 0, 0), 0, 2, 2))
	th.set_stylebox("grabber", "VScrollBar", box(Color(1, 1, 1, 0.24), 4, Color(0, 0, 0, 0), 0, 2, 2))
	th.set_stylebox("grabber_highlight", "VScrollBar", box(ACCENT, 4, Color(0, 0, 0, 0), 0, 2, 2))
	return th
