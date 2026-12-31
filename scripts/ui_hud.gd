class_name UiHud
extends CanvasLayer

signal start_game_requested(config: Dictionary)
signal resume_game_requested
signal discard_save_requested
signal roll_requested
signal wallet_requested(player_id: int)
signal camera_toggle_requested
signal speed_toggle_requested
signal sfx_toggle_requested
signal tts_toggle_requested
signal rules_requested
signal lobby_requested
signal modal_closed(result)

# Modern Scandinavian / Editorial Design Tokens
const COL_GLASS := Color(0.99, 0.986, 0.978, 0.93)
const COL_SURFACE := Color("#fcfaf6")
const COL_SURFACE_SUB := Color("#f3f0e8")
const COL_BORDER := Color(0.11, 0.15, 0.20, 0.10)
const COL_BORDER_STRONG := Color(0.11, 0.15, 0.20, 0.16)
const COL_INK := Color("#1f2b36")
const COL_INK_MUTED := Color("#61707d")
const COL_PRIMARY := Color("#235d52")
const COL_SLATE := Color("#2c3c4c")
const COL_SAGE_SOFT := Color("#eaf3ee")
const COL_SAGE_BORDER := Color("#bad6c7")
const COL_SAGE_INK := Color("#1e4e44")

var _lobby_root: Control = null
var _lobby_card: PanelContainer = null
var _lobby_ctrl_box: BoxContainer = null
var _hud_root: Control = null
var _right_players_margin: MarginContainer = null
var _portrait_players_margin: MarginContainer = null
var _portrait_players_row: HBoxContainer = null
var _bot_margin: MarginContainer = null
var _bot_layout: BoxContainer = null
var _log_panel: PanelContainer = null
var _action_row: HBoxContainer = null

var _modal_backdrop: Control = null
var _modal_panel: PanelContainer = null
var _modal_header_panel: PanelContainer = null
var _modal_kicker: Label = null
var _modal_title: Label = null
var _modal_body: VBoxContainer = null
var _modal_footer: HBoxContainer = null
var _modal_close_btn: Button = null

var _resume_box: PanelContainer = null
var _lobby_slots_grid: GridContainer = null
var _count_btns: Array[Button] = []
var _mode_btns: Array[Button] = []

var _round_label: Label = null
var _turn_banner_panel: PanelContainer = null
var _turn_banner_icon: TextureRect = null
var _turn_banner_label: Label = null
var _avatar_cache: Dictionary = {}
var _cam_btn: Button = null
var _speed_btn: Button = null
var _sfx_btn: Button = null
var _tts_btn: Button = null
var _players_box: VBoxContainer = null
var _roll_btn: Button = null
var _wallet_btn: Button = null
var _log_label: Label = null
var _tip_label: Label = null
var _splash_panel: PanelContainer = null
var _splash_label: Label = null
var _toast_panel: PanelContainer = null
var _toast_label: Label = null

var _lobby_player_count := 4
var _lobby_mode := "classic"
var _lobby_slots: Array[Dictionary] = [
	{"name": "모찌", "char_id": "mochi", "type": "human"},
	{"name": "하치", "char_id": "hachi", "type": "ai_normal"},
	{"name": "우사", "char_id": "usa", "type": "ai_easy"},
	{"name": "몽이", "char_id": "mong", "type": "ai_normal"},
]

var modal_kind := "" # "" | "info" | "game"
var _modal_closable := false
var _splash_seq := 0
var _toast_seq := 0
var _is_portrait := false

func _get_avatar_tex(char_id: String) -> Texture2D:
	var ch := BoardData.get_character(char_id)
	var cid := str(ch["id"])
	if _avatar_cache.has(cid):
		return _avatar_cache[cid]
	var path := str(ch.get("avatar", ""))
	if not path.is_empty() and ResourceLoader.exists(path):
		var tex := load(path) as Texture2D
		_avatar_cache[cid] = tex
		return tex
	return null

func _ready() -> void:
	layer = 10
	_build_lobby_ui()
	_build_game_hud()
	_build_modal_overlay()
	_build_toast_and_splash()
	get_viewport().size_changed.connect(_apply_responsive_layout)
	call_deferred("_apply_responsive_layout")

func _make_box(bg: Color, border: Color = Color.TRANSPARENT, radius: int = 16, border_w: int = 0, pad_h: int = 14, pad_v: int = 10, elevation: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	if border_w > 0 and border.a > 0.0:
		sb.border_color = border
		sb.set_border_width_all(border_w)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	if elevation > 0:
		sb.shadow_color = Color(0.06, 0.09, 0.13, 0.08)
		sb.shadow_size = elevation
		sb.shadow_offset = Vector2(0, int(maxf(2.0, elevation * 0.35)))
	return sb

func _make_header_box(bg: Color, radius: int = 22, pad_h: int = 18, pad_v: int = 14) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = 0
	sb.corner_radius_bottom_right = 0
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb

func _style_button(btn: Button, bg: Color, text_col: Color = Color.WHITE, font_size: int = 17, radius: int = 13, pad_h: int = 14, pad_v: int = 9, border_col: Color = Color.TRANSPARENT, elevation: int = 0) -> void:
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
	btn.add_theme_color_override("font_disabled_color", Color("#808d96"))
	var bw := 1 if border_col.a > 0.0 else 0
	var hover_bg := bg.darkened(0.05) if bg.get_luminance() > 0.72 else bg.lightened(0.08)
	var press_bg := bg.darkened(0.11)
	btn.add_theme_stylebox_override("normal", _make_box(bg, border_col, radius, bw, pad_h, pad_v, elevation))
	btn.add_theme_stylebox_override("hover", _make_box(hover_bg, border_col, radius, bw, pad_h, pad_v, elevation))
	btn.add_theme_stylebox_override("pressed", _make_box(press_bg, border_col, radius, bw, pad_h, pad_v, 0))
	btn.add_theme_stylebox_override("disabled", _make_box(Color("#dce2df"), Color(0.11, 0.15, 0.20, 0.06), radius, 1, pad_h, pad_v, 0))

func _style_pill_ghost(btn: Button, font_size: int = 13, pad_h: int = 10, pad_v: int = 6) -> void:
	_style_button(btn, COL_GLASS, COL_INK, font_size, 11, pad_h, pad_v, COL_BORDER, 4)

func _apply_responsive_layout() -> void:
	var vp := get_viewport()
	if vp == null:
		return
	var win_sz := DisplayServer.window_get_size()
	if win_sz.x > 0 and win_sz.y > 0:
		var want_portrait := win_sz.x < win_sz.y
		var target_scale_sz := Vector2i(520, 920) if want_portrait else Vector2i(1280, 760)
		if get_tree().root.content_scale_size != target_scale_sz:
			get_tree().root.content_scale_size = target_scale_sz
			call_deferred("_apply_responsive_layout")
			return
	var sz := vp.get_visible_rect().size
	_is_portrait = sz.x < sz.y * 0.98
	var compact := sz.x < 640.0

	# Responsive Lobby
	if _lobby_card != null:
		_lobby_card.custom_minimum_size = Vector2(clampf(sz.x - 28.0, 310.0, 740.0), 0.0)
	if _lobby_slots_grid != null:
		_lobby_slots_grid.columns = 1 if compact else 2
	if _lobby_ctrl_box != null:
		_lobby_ctrl_box.vertical = compact

	# Responsive In-Game HUD (Landscape Right Column vs Portrait Top Strip)
	if _right_players_margin != null:
		_right_players_margin.visible = not _is_portrait
	if _portrait_players_margin != null:
		_portrait_players_margin.visible = _is_portrait
	if _turn_banner_panel != null:
		_turn_banner_panel.visible = not compact
	if _tip_label != null:
		_tip_label.visible = not _is_portrait
	if _bot_layout != null:
		_bot_layout.vertical = _is_portrait
	if _bot_margin != null:
		_bot_margin.offset_top = -124 if _is_portrait else -84
	if _roll_btn != null:
		_roll_btn.custom_minimum_size = Vector2(180 if _is_portrait else 236, 54 if _is_portrait else 56)
		_roll_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL if _is_portrait else Control.SIZE_FILL
	if _wallet_btn != null:
		_wallet_btn.custom_minimum_size = Vector2(114 if _is_portrait else 138, 54 if _is_portrait else 56)

	# Responsive Modal Width
	if _modal_panel != null:
		_modal_panel.custom_minimum_size = Vector2(clampf(sz.x - 28.0, 300.0, 480.0), 0.0)
	if _splash_panel != null:
		var sw := clampf(sz.x - 44.0, 280.0, 430.0)
		_splash_panel.offset_left = -sw * 0.5
		_splash_panel.offset_right = sw * 0.5
	if _toast_panel != null:
		var tw := clampf(sz.x - 44.0, 280.0, 430.0)
		_toast_panel.offset_left = -tw * 0.5
		_toast_panel.offset_right = tw * 0.5
		_toast_panel.offset_top = 122 if _is_portrait else 62

# ================= LOBBY =================
func _build_lobby_ui() -> void:
	_lobby_root = ScrollContainer.new()
	_lobby_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lobby_root.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_lobby_root)

	var cc := CenterContainer.new()
	cc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_lobby_root.add_child(cc)

	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 14)
	pad.add_theme_constant_override("margin_right", 14)
	pad.add_theme_constant_override("margin_top", 16)
	pad.add_theme_constant_override("margin_bottom", 16)
	cc.add_child(pad)

	_lobby_card = PanelContainer.new()
	_lobby_card.custom_minimum_size = Vector2(720, 0)
	_lobby_card.add_theme_stylebox_override("panel", _make_box(Color(0.992, 0.988, 0.98, 0.94), COL_BORDER, 26, 1, 24, 22, 18))
	pad.add_child(_lobby_card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 13)
	_lobby_card.add_child(vbox)

	# Minimalist editorial header
	var hdr_box := VBoxContainer.new()
	hdr_box.add_theme_constant_override("separation", 3)
	vbox.add_child(hdr_box)

	var badge := Label.new()
	badge.text = "씨앗사 정통 오리지널 40칸 · 3D 보드게임"
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	badge.add_theme_font_size_override("font_size", 13)
	badge.add_theme_color_override("font_color", COL_PRIMARY)
	hdr_box.add_child(badge)

	var title := Label.new()
	title.text = "부루마불 3D"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", COL_INK)
	hdr_box.add_child(title)

	var sub := Label.new()
	sub.text = "물리 3D 주사위 · 별장·빌딩·호텔 미니어처 · 황금열쇠 24장"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", COL_INK_MUTED)
	hdr_box.add_child(sub)

	_resume_box = PanelContainer.new()
	_resume_box.visible = false
	_resume_box.add_theme_stylebox_override("panel", _make_box(COL_SAGE_SOFT, COL_SAGE_BORDER, 16, 1, 14, 10, 0))
	var rh := HBoxContainer.new()
	rh.add_theme_constant_override("separation", 8)
	_resume_box.add_child(rh)
	var rl := Label.new()
	rl.text = "저장된 게임이 있어요"
	rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rl.add_theme_font_size_override("font_size", 15)
	rl.add_theme_color_override("font_color", COL_SAGE_INK)
	rh.add_child(rl)
	var rbtn := Button.new()
	rbtn.text = "이어하기"
	_style_button(rbtn, COL_PRIMARY, Color.WHITE, 14, 10, 14, 7)
	rbtn.pressed.connect(func(): resume_game_requested.emit())
	rh.add_child(rbtn)
	var dbtn := Button.new()
	dbtn.text = "지우기"
	_style_button(dbtn, Color.WHITE, COL_INK_MUTED, 14, 10, 12, 7, COL_BORDER)
	dbtn.pressed.connect(func(): discard_save_requested.emit())
	rh.add_child(dbtn)
	vbox.add_child(_resume_box)

	var ctrl_panel := PanelContainer.new()
	ctrl_panel.add_theme_stylebox_override("panel", _make_box(COL_SURFACE_SUB, COL_BORDER, 16, 1, 14, 10, 0))
	_lobby_ctrl_box = BoxContainer.new()
	_lobby_ctrl_box.add_theme_constant_override("separation", 10)
	ctrl_panel.add_child(_lobby_ctrl_box)

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 6)
	var cl1 := Label.new()
	cl1.text = "인원"
	cl1.add_theme_font_size_override("font_size", 14)
	cl1.add_theme_color_override("font_color", COL_INK_MUTED)
	row1.add_child(cl1)
	for cnt in [2, 3, 4]:
		var b := Button.new()
		b.text = "%d인" % cnt
		b.set_meta("count", cnt)
		b.pressed.connect(func():
			_lobby_player_count = cnt
			_refresh_lobby()
		)
		row1.add_child(b)
		_count_btns.append(b)
	_lobby_ctrl_box.add_child(row1)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lobby_ctrl_box.add_child(sp)

	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 6)
	var cl2 := Label.new()
	cl2.text = "방식"
	cl2.add_theme_font_size_override("font_size", 14)
	cl2.add_theme_color_override("font_color", COL_INK_MUTED)
	row2.add_child(cl2)
	for m in [["classic", "정통전"], ["turns25", "25턴전"]]:
		var mb := Button.new()
		mb.text = m[1]
		mb.set_meta("mode", m[0])
		mb.pressed.connect(func():
			_lobby_mode = m[0]
			_refresh_lobby()
		)
		row2.add_child(mb)
		_mode_btns.append(mb)
	_lobby_ctrl_box.add_child(row2)
	vbox.add_child(ctrl_panel)

	_lobby_slots_grid = GridContainer.new()
	_lobby_slots_grid.columns = 2
	_lobby_slots_grid.add_theme_constant_override("h_separation", 10)
	_lobby_slots_grid.add_theme_constant_override("v_separation", 10)
	vbox.add_child(_lobby_slots_grid)

	var fh := HBoxContainer.new()
	fh.add_theme_constant_override("separation", 10)
	var rules_b := Button.new()
	rules_b.text = "게임 규칙"
	rules_b.custom_minimum_size = Vector2(118, 52)
	_style_button(rules_b, COL_SURFACE_SUB, COL_INK, 16, 15, 16, 10, COL_BORDER)
	rules_b.pressed.connect(func(): rules_requested.emit())
	fh.add_child(rules_b)

	var start_b := Button.new()
	start_b.text = "세계여행 시작하기"
	start_b.custom_minimum_size = Vector2(0, 52)
	start_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(start_b, COL_PRIMARY, Color.WHITE, 19, 15, 18, 11, Color.TRANSPARENT, 6)
	start_b.pressed.connect(func():
		start_game_requested.emit({
			"mode": _lobby_mode,
			"players": _lobby_slots.slice(0, _lobby_player_count),
		})
	)
	fh.add_child(start_b)
	vbox.add_child(fh)

	_refresh_lobby()

func _refresh_lobby() -> void:
	for b in _count_btns:
		var active: bool = int(b.get_meta("count")) == _lobby_player_count
		_style_button(b, COL_SLATE if active else Color.WHITE, Color.WHITE if active else COL_INK_MUTED, 14, 10, 12, 6, Color.TRANSPARENT if active else COL_BORDER)
	for b in _mode_btns:
		var active: bool = str(b.get_meta("mode")) == _lobby_mode
		_style_button(b, COL_SLATE if active else Color.WHITE, Color.WHITE if active else COL_INK_MUTED, 14, 10, 13, 6, Color.TRANSPARENT if active else COL_BORDER)

	for c in _lobby_slots_grid.get_children():
		c.queue_free()

	for i in range(_lobby_player_count):
		var slot: Dictionary = _lobby_slots[i]
		var ch := BoardData.get_character(str(slot["char_id"]))
		var ccol: Color = ch["color"]
		var clight: Color = ch["light"]
		var pc := PanelContainer.new()
		pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var card_bg := Color.WHITE.lerp(clight, 0.35)
		var card_bd := Color(ccol.r, ccol.g, ccol.b, 0.35)
		pc.add_theme_stylebox_override("panel", _make_box(card_bg, card_bd, 16, 1, 12, 11, 2))
		var sv := VBoxContainer.new()
		sv.add_theme_constant_override("separation", 8)
		pc.add_child(sv)

		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 8)
		var av := Button.new()
		var av_tex := _get_avatar_tex(str(ch["id"]))
		if av_tex != null:
			av.icon = av_tex
			av.expand_icon = true
			av.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		else:
			av.text = "%s" % ch["emoji"]
		av.custom_minimum_size = Vector2(48, 48)
		_style_button(av, Color.WHITE, COL_INK, 18, 24, 2, 2, Color(ccol.r, ccol.g, ccol.b, 0.45))
		av.pressed.connect(func():
			var cur_idx := 0
			for ci in range(BoardData.CHARACTERS.size()):
				if BoardData.CHARACTERS[ci]["id"] == _lobby_slots[i]["char_id"]:
					cur_idx = ci
					break
			var nxt: Dictionary = BoardData.CHARACTERS[(cur_idx + 1) % BoardData.CHARACTERS.size()]
			var prev: Dictionary = BoardData.CHARACTERS[cur_idx]
			_lobby_slots[i]["char_id"] = nxt["id"]
			if _lobby_slots[i]["name"] == prev["name"] or str(_lobby_slots[i]["name"]).is_empty():
				_lobby_slots[i]["name"] = nxt["name"]
			_refresh_lobby()
		)
		top.add_child(av)

		var le := LineEdit.new()
		le.text = str(slot["name"])
		le.max_length = 10
		le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		le.add_theme_font_size_override("font_size", 17)
		le.add_theme_color_override("font_color", COL_INK)
		le.add_theme_stylebox_override("normal", _make_box(Color.WHITE, COL_BORDER_STRONG, 11, 1, 10, 6, 0))
		le.add_theme_stylebox_override("focus", _make_box(Color.WHITE, ccol, 11, 1, 10, 6, 0))
		le.text_changed.connect(func(new_t: String): _lobby_slots[i]["name"] = new_t)
		top.add_child(le)
		sv.add_child(top)

		var seg_tray := PanelContainer.new()
		seg_tray.add_theme_stylebox_override("panel", _make_box(Color(0.11, 0.15, 0.20, 0.05), Color.TRANSPARENT, 11, 0, 3, 3, 0))
		var tr := HBoxContainer.new()
		tr.add_theme_constant_override("separation", 3)
		seg_tray.add_child(tr)
		for tpair in [["human", "사람"], ["ai_easy", "AI 쉬움"], ["ai_normal", "AI 보통"]]:
			var tb := Button.new()
			tb.text = tpair[1]
			tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var is_sel: bool = str(slot["type"]) == tpair[0]
			_style_button(tb, ccol if is_sel else Color(1, 1, 1, 0.0), Color.WHITE if is_sel else COL_INK_MUTED, 13, 8, 6, 5)
			tb.pressed.connect(func():
				_lobby_slots[i]["type"] = tpair[0]
				_refresh_lobby()
			)
			tr.add_child(tb)
		sv.add_child(seg_tray)
		_lobby_slots_grid.add_child(pc)

func show_lobby(has_save: bool) -> void:
	_lobby_root.visible = true
	_hud_root.visible = false
	_resume_box.visible = has_save
	_refresh_lobby()
	_apply_responsive_layout()

func show_game_hud() -> void:
	_lobby_root.visible = false
	_hud_root.visible = true
	_apply_responsive_layout()

# ================= GAME HUD =================
func _build_game_hud() -> void:
	_hud_root = Control.new()
	_hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.visible = false
	add_child(_hud_root)

	# Top Bar
	var top_margin := MarginContainer.new()
	top_margin.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_margin.add_theme_constant_override("margin_left", 12)
	top_margin.add_theme_constant_override("margin_right", 12)
	top_margin.add_theme_constant_override("margin_top", 10)
	top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(top_margin)

	var top_h := HBoxContainer.new()
	top_h.add_theme_constant_override("separation", 6)
	top_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_margin.add_child(top_h)

	var round_panel := PanelContainer.new()
	round_panel.add_theme_stylebox_override("panel", _make_box(COL_GLASS, COL_BORDER, 12, 1, 12, 6, 4))
	_round_label = Label.new()
	_round_label.text = "1턴"
	_round_label.add_theme_font_size_override("font_size", 14)
	_round_label.add_theme_color_override("font_color", COL_PRIMARY)
	round_panel.add_child(_round_label)
	top_h.add_child(round_panel)

	var sp1 := Control.new()
	sp1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_h.add_child(sp1)

	_turn_banner_panel = PanelContainer.new()
	_turn_banner_panel.add_theme_stylebox_override("panel", _make_box(COL_GLASS, COL_PRIMARY, 999, 2, 16, 5, 6))
	var tb_h := HBoxContainer.new()
	tb_h.add_theme_constant_override("separation", 8)
	_turn_banner_panel.add_child(tb_h)
	_turn_banner_icon = TextureRect.new()
	_turn_banner_icon.custom_minimum_size = Vector2(28, 28)
	_turn_banner_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_turn_banner_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tb_h.add_child(_turn_banner_icon)
	_turn_banner_label = Label.new()
	_turn_banner_label.text = "모찌의 차례"
	_turn_banner_label.add_theme_font_size_override("font_size", 17)
	_turn_banner_label.add_theme_color_override("font_color", COL_INK)
	tb_h.add_child(_turn_banner_label)
	top_h.add_child(_turn_banner_panel)

	var sp2 := Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_h.add_child(sp2)

	_cam_btn = Button.new()
	_cam_btn.text = "고정"
	_style_pill_ghost(_cam_btn, 13, 10, 6)
	_cam_btn.pressed.connect(func(): camera_toggle_requested.emit())
	top_h.add_child(_cam_btn)

	_speed_btn = Button.new()
	_speed_btn.text = "1x"
	_style_pill_ghost(_speed_btn, 13, 10, 6)
	_speed_btn.pressed.connect(func(): speed_toggle_requested.emit())
	top_h.add_child(_speed_btn)

	_sfx_btn = Button.new()
	_sfx_btn.text = "소리"
	_style_pill_ghost(_sfx_btn, 13, 9, 6)
	_sfx_btn.pressed.connect(func(): sfx_toggle_requested.emit())
	top_h.add_child(_sfx_btn)

	_tts_btn = Button.new()
	_tts_btn.text = "음성"
	_style_pill_ghost(_tts_btn, 13, 9, 6)
	_tts_btn.pressed.connect(func(): tts_toggle_requested.emit())
	top_h.add_child(_tts_btn)

	var qbtn := Button.new()
	qbtn.text = "규칙"
	_style_pill_ghost(qbtn, 13, 9, 6)
	qbtn.pressed.connect(func(): rules_requested.emit())
	top_h.add_child(qbtn)

	var hbtn := Button.new()
	hbtn.text = "로비"
	_style_pill_ghost(hbtn, 13, 9, 6)
	hbtn.pressed.connect(func(): lobby_requested.emit())
	top_h.add_child(hbtn)

	# Portrait Top 4-Player Horizontal Strip (Phones & Unfolded Portrait)
	_portrait_players_margin = MarginContainer.new()
	_portrait_players_margin.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_portrait_players_margin.offset_top = 52
	_portrait_players_margin.add_theme_constant_override("margin_left", 10)
	_portrait_players_margin.add_theme_constant_override("margin_right", 10)
	_portrait_players_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_players_margin.visible = false
	_hud_root.add_child(_portrait_players_margin)

	_portrait_players_row = HBoxContainer.new()
	_portrait_players_row.add_theme_constant_override("separation", 6)
	_portrait_players_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_players_margin.add_child(_portrait_players_row)

	# Landscape Right Floating Players Column
	_right_players_margin = MarginContainer.new()
	_right_players_margin.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_right_players_margin.offset_left = -264
	_right_players_margin.add_theme_constant_override("margin_top", 62)
	_right_players_margin.add_theme_constant_override("margin_right", 12)
	_right_players_margin.add_theme_constant_override("margin_bottom", 94)
	_right_players_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(_right_players_margin)

	_players_box = VBoxContainer.new()
	_players_box.add_theme_constant_override("separation", 8)
	_players_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right_players_margin.add_child(_players_box)

	# Bottom Dock
	_bot_margin = MarginContainer.new()
	_bot_margin.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_bot_margin.offset_top = -84
	_bot_margin.add_theme_constant_override("margin_left", 12)
	_bot_margin.add_theme_constant_override("margin_right", 12)
	_bot_margin.add_theme_constant_override("margin_bottom", 12)
	_bot_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(_bot_margin)

	_bot_layout = BoxContainer.new()
	_bot_layout.add_theme_constant_override("separation", 8)
	_bot_layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bot_margin.add_child(_bot_layout)

	_log_panel = PanelContainer.new()
	_log_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_log_panel.add_theme_stylebox_override("panel", _make_box(COL_GLASS, COL_BORDER, 16, 1, 14, 9, 6))
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 2)
	_log_panel.add_child(lv)
	_log_label = Label.new()
	_log_label.text = "오리지널 부루마불 3D 세계여행을 시작합니다."
	_log_label.add_theme_font_size_override("font_size", 14)
	_log_label.add_theme_color_override("font_color", COL_INK)
	_log_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lv.add_child(_log_label)
	_tip_label = Label.new()
	_tip_label.text = "보드 칸·주사위 터치 가능 · 두 손가락 확대/축소 · 상단 버튼으로 탑뷰 전환"
	_tip_label.add_theme_font_size_override("font_size", 12)
	_tip_label.add_theme_color_override("font_color", COL_INK_MUTED)
	lv.add_child(_tip_label)
	_bot_layout.add_child(_log_panel)

	_action_row = HBoxContainer.new()
	_action_row.add_theme_constant_override("separation", 8)
	_bot_layout.add_child(_action_row)

	_wallet_btn = Button.new()
	_wallet_btn.text = "증서 0"
	_wallet_btn.custom_minimum_size = Vector2(132, 56)
	_style_button(_wallet_btn, COL_GLASS, COL_INK, 16, 16, 14, 10, COL_BORDER_STRONG, 6)
	_wallet_btn.pressed.connect(func(): wallet_requested.emit(-1))
	_action_row.add_child(_wallet_btn)

	_roll_btn = Button.new()
	_roll_btn.text = "주사위 굴리기"
	_roll_btn.custom_minimum_size = Vector2(228, 56)
	_style_button(_roll_btn, COL_PRIMARY, Color.WHITE, 19, 16, 18, 10, Color.TRANSPARENT, 8)
	_roll_btn.pressed.connect(func(): roll_requested.emit())
	_action_row.add_child(_roll_btn)

func sync_hud(engine: GameEngine, busy: bool, speed_mult: float, sfx_on: bool, tts_on: bool, cam_label: String) -> void:
	var s := engine.state
	var p := engine.get_current_player()
	if s["mode"] == "turns25":
		_round_label.text = "%d / %d턴" % [mini(int(s["round"]), int(s["max_turns"])), int(s["max_turns"])]
	else:
		_round_label.text = "%d턴" % int(s["round"])

	var pcol := Color.html(str(p["color_hex"]))
	_turn_banner_panel.add_theme_stylebox_override("panel", _make_box(COL_GLASS, pcol, 999, 2, 16, 5, 6))
	if _turn_banner_icon != null:
		_turn_banner_icon.texture = _get_avatar_tex(str(p["char_id"]))
	if str(s["phase"]) == "space_select":
		_turn_banner_label.text = "%s · 우주여행 목적지 터치" % p["name"]
	elif int(p["double_streak"]) > 0:
		_turn_banner_label.text = "%s의 차례 · 더블 ×%d" % [p["name"], int(p["double_streak"])]
	else:
		_turn_banner_label.text = "%s의 차례" % p["name"]

	_cam_btn.text = cam_label
	_speed_btn.text = "%dx" % int(speed_mult)
	_sfx_btn.text = "소리" if sfx_on else "무음"
	_tts_btn.text = "음성" if tts_on else "음성끔"
	_style_button(_sfx_btn, COL_GLASS if sfx_on else COL_SURFACE_SUB, COL_INK if sfx_on else COL_INK_MUTED, 13, 11, 9, 6, COL_BORDER, 4 if sfx_on else 0)
	_style_button(_tts_btn, COL_GLASS if tts_on else COL_SURFACE_SUB, COL_INK if tts_on else COL_INK_MUTED, 13, 11, 9, 6, COL_BORDER, 4 if tts_on else 0)

	var can_roll: bool = (not busy and str(s["phase"]) == "ready" and not engine.is_player_ai(p) and not bool(p["bankrupt"]))
	_roll_btn.disabled = not can_roll
	if str(s["phase"]) == "gameover":
		_roll_btn.text = "게임 종료"
	elif engine.is_player_ai(p):
		_roll_btn.text = "%s 진행 중..." % p["name"]
	elif str(s["phase"]) == "space_select":
		_roll_btn.text = "목적지 칸 터치"
	else:
		_roll_btn.text = "주사위 굴리기"

	var owned_cnt := engine.get_player_owned_tiles(int(p["id"])).size()
	_wallet_btn.text = "증서 %d" % owned_cnt

	if not s["logs"].is_empty():
		_log_label.text = str(s["logs"][0]["text"])

	for c in _players_box.get_children():
		c.queue_free()
	for c in _portrait_players_row.get_children():
		c.queue_free()

	for pl in s["players"]:
		var pid: int = int(pl["id"])
		var active: bool = (pid == int(s["turn_index"]) and not bool(pl["bankrupt"]))
		var col := Color.html(str(pl["color_hex"]))
		var light := Color.html(str(pl["light_hex"]))
		var nw := engine.get_player_net_worth(pid)
		var deeds := engine.get_player_owned_tiles(pid).size()
		var extras := ""
		if int(pl["island_turns"]) > 0:
			extras += " · 무인도%d" % int(pl["island_turns"])
		if pl["space_ready"]:
			extras += " · 우주"
		if int(pl["pass_cards"]) > 0:
			extras += " · 우대%d" % int(pl["pass_cards"])
		if int(pl["escape_cards"]) > 0:
			extras += " · 탈출%d" % int(pl["escape_cards"])
		var tag := "" if pl["type"] == "human" else " AI"
		var dot := "● " if active else ""
		var cash_str := "파산" if pl["bankrupt"] else ("%d만" % int(pl["cash"]))
		var active_bg := Color(0.995, 0.993, 0.988, 0.96).lerp(light, 0.45)
		var bg := active_bg if active else COL_GLASS
		var border := col if active else COL_BORDER
		var bw := 2 if active else 1

		var av_tex := _get_avatar_tex(str(pl["char_id"]))

		# Landscape right card
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if av_tex != null:
			btn.icon = av_tex
			btn.expand_icon = true
		btn.text = " %s%s%s   %s\n 총자산 %d만 · 증서 %d%s" % [dot, pl["name"], tag, cash_str, nw, deeds, extras]
		btn.custom_minimum_size = Vector2(0, 56)
		btn.add_theme_font_size_override("font_size", 14)
		btn.add_theme_color_override("font_color", COL_INK if not bool(pl["bankrupt"]) else COL_INK_MUTED)
		btn.add_theme_color_override("font_hover_color", COL_INK)
		btn.add_theme_stylebox_override("normal", _make_box(bg, border, 15, bw, 10, 7, 6 if active else 3))
		btn.add_theme_stylebox_override("hover", _make_box(bg.lightened(0.03), col, 15, 2, 10, 7, 6))
		btn.add_theme_stylebox_override("pressed", _make_box(bg.darkened(0.04), col, 15, 2, 10, 7, 2))
		btn.pressed.connect(func(): wallet_requested.emit(pid))
		_players_box.add_child(btn)

		# Portrait compact top pill
		var pbtn := Button.new()
		pbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if av_tex != null:
			pbtn.icon = av_tex
			pbtn.expand_icon = true
		pbtn.text = "%s%s\n%s·%d" % [dot, pl["name"], cash_str, deeds]
		pbtn.custom_minimum_size = Vector2(0, 46)
		pbtn.add_theme_font_size_override("font_size", 12)
		pbtn.add_theme_color_override("font_color", COL_INK if not bool(pl["bankrupt"]) else COL_INK_MUTED)
		pbtn.add_theme_color_override("font_hover_color", COL_INK)
		pbtn.add_theme_stylebox_override("normal", _make_box(bg, border, 13, bw, 6, 5, 5 if active else 2))
		pbtn.add_theme_stylebox_override("hover", _make_box(bg.lightened(0.03), col, 13, 2, 6, 5, 5))
		pbtn.add_theme_stylebox_override("pressed", _make_box(bg.darkened(0.04), col, 13, 2, 6, 5, 2))
		pbtn.pressed.connect(func(): wallet_requested.emit(pid))
		_portrait_players_row.add_child(pbtn)

# ================= MODAL SYSTEM =================
func _build_modal_overlay() -> void:
	_modal_backdrop = ColorRect.new()
	_modal_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_backdrop.color = Color(0.08, 0.11, 0.14, 0.45)
	_modal_backdrop.visible = false
	_modal_backdrop.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and _modal_closable:
			close_modal(null)
	)
	add_child(_modal_backdrop)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_PASS
	_modal_backdrop.add_child(cc)

	_modal_panel = PanelContainer.new()
	_modal_panel.custom_minimum_size = Vector2(460, 0)
	_modal_panel.add_theme_stylebox_override("panel", _make_box(COL_SURFACE, COL_BORDER, 22, 1, 0, 0, 22))
	cc.add_child(_modal_panel)

	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 0)
	_modal_panel.add_child(mv)

	_modal_header_panel = PanelContainer.new()
	_modal_header_panel.add_theme_stylebox_override("panel", _make_header_box(COL_PRIMARY, 22, 18, 14))
	var hh := HBoxContainer.new()
	_modal_header_panel.add_child(hh)
	var hv := VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.add_theme_constant_override("separation", 2)
	_modal_kicker = Label.new()
	_modal_kicker.add_theme_font_size_override("font_size", 13)
	_modal_kicker.add_theme_color_override("font_color", Color(1, 1, 1, 0.84))
	hv.add_child(_modal_kicker)
	_modal_title = Label.new()
	_modal_title.add_theme_font_size_override("font_size", 22)
	_modal_title.add_theme_color_override("font_color", Color.WHITE)
	_modal_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hv.add_child(_modal_title)
	hh.add_child(hv)

	_modal_close_btn = Button.new()
	_modal_close_btn.text = "✕"
	_style_button(_modal_close_btn, Color(1, 1, 1, 0.18), Color.WHITE, 15, 11, 11, 6)
	_modal_close_btn.pressed.connect(func(): close_modal(null))
	hh.add_child(_modal_close_btn)
	mv.add_child(_modal_header_panel)

	var bm := MarginContainer.new()
	bm.add_theme_constant_override("margin_left", 16)
	bm.add_theme_constant_override("margin_right", 16)
	bm.add_theme_constant_override("margin_top", 14)
	bm.add_theme_constant_override("margin_bottom", 14)
	mv.add_child(bm)
	_modal_body = VBoxContainer.new()
	_modal_body.add_theme_constant_override("separation", 10)
	bm.add_child(_modal_body)

	var fm := MarginContainer.new()
	fm.add_theme_constant_override("margin_left", 16)
	fm.add_theme_constant_override("margin_right", 16)
	fm.add_theme_constant_override("margin_bottom", 16)
	mv.add_child(fm)
	_modal_footer = HBoxContainer.new()
	_modal_footer.add_theme_constant_override("separation", 8)
	fm.add_child(_modal_footer)

func open_modal(kicker: String, title: String, accent: Color, kind: String, closable: bool) -> Dictionary:
	if kind == "info" and modal_kind == "game":
		return {}
	if not modal_kind.is_empty():
		close_modal(null)
	modal_kind = kind
	_modal_closable = closable
	_modal_kicker.text = kicker
	_modal_title.text = title
	_modal_header_panel.add_theme_stylebox_override("panel", _make_header_box(accent, 22, 18, 14))
	_modal_close_btn.visible = closable
	for c in _modal_body.get_children():
		c.queue_free()
	for c in _modal_footer.get_children():
		c.queue_free()
	_modal_backdrop.visible = true
	_apply_responsive_layout()
	return {"body": _modal_body, "footer": _modal_footer}

func add_modal_button(label: String, bg: Color, text_col: Color, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = label
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bd := COL_BORDER if bg.get_luminance() > 0.72 else Color.TRANSPARENT
	_style_button(b, bg, text_col, 16, 13, 12, 11, bd)
	b.pressed.connect(on_press)
	_modal_footer.add_child(b)
	return b

func close_modal(result = null) -> void:
	var was_open := _modal_backdrop.visible
	_modal_backdrop.visible = false
	modal_kind = ""
	_modal_closable = false
	if was_open:
		modal_closed.emit(result)

# ================= SPLASH & TOAST =================
func _build_toast_and_splash() -> void:
	_splash_panel = PanelContainer.new()
	_splash_panel.set_anchors_preset(Control.PRESET_CENTER)
	_splash_panel.offset_left = -205
	_splash_panel.offset_right = 205
	_splash_panel.offset_top = -44
	_splash_panel.offset_bottom = 44
	_splash_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_splash_panel.visible = false
	_splash_panel.add_theme_stylebox_override("panel", _make_box(Color(0.13, 0.17, 0.21, 0.90), Color(1, 1, 1, 0.14), 18, 1, 20, 14, 14))
	_splash_label = Label.new()
	_splash_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_splash_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_splash_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_splash_label.add_theme_font_size_override("font_size", 21)
	_splash_label.add_theme_color_override("font_color", Color("#f6e7c4"))
	_splash_panel.add_child(_splash_label)
	add_child(_splash_panel)

	_toast_panel = PanelContainer.new()
	_toast_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_panel.offset_top = 62
	_toast_panel.offset_left = -205
	_toast_panel.offset_right = 205
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.visible = false
	_toast_panel.add_theme_stylebox_override("panel", _make_box(Color(0.15, 0.19, 0.23, 0.90), Color(1, 1, 1, 0.12), 999, 1, 18, 8, 10))
	_toast_label = Label.new()
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_label.add_theme_font_size_override("font_size", 14)
	_toast_label.add_theme_color_override("font_color", Color("#f8fafc"))
	_toast_panel.add_child(_toast_label)
	add_child(_toast_panel)

func show_splash(text: String, duration: float = 1.15) -> void:
	_splash_seq += 1
	var my_seq := _splash_seq
	_splash_label.text = text
	_splash_panel.visible = true
	await get_tree().create_timer(duration).timeout
	if my_seq == _splash_seq:
		_splash_panel.visible = false

func show_toast(text: String, duration: float = 2.4) -> void:
	_toast_seq += 1
	var my_seq := _toast_seq
	_toast_label.text = text
	_toast_panel.visible = true
	await get_tree().create_timer(duration).timeout
	if my_seq == _toast_seq:
		_toast_panel.visible = false

func make_info_box(text: String, bg: Color = COL_SURFACE_SUB, border: Color = COL_BORDER) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _make_box(bg, border, 14, 1, 14, 10, 0))
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", COL_INK)
	p.add_child(l)
	return p
