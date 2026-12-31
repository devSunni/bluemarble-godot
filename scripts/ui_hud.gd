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

var _lobby_root: Control = null
var _hud_root: Control = null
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
var _turn_banner_label: Label = null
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
	{"name": "레오", "char_id": "leo", "type": "human"},
	{"name": "루비", "char_id": "ruby", "type": "ai_normal"},
	{"name": "포포", "char_id": "popo", "type": "ai_easy"},
	{"name": "코코", "char_id": "coco", "type": "ai_normal"},
]

var modal_kind := "" # "" | "info" | "game"
var _modal_closable := false
var _splash_seq := 0
var _toast_seq := 0

func _ready() -> void:
	layer = 10
	_build_lobby_ui()
	_build_game_hud()
	_build_modal_overlay()
	_build_toast_and_splash()

func _make_box(bg: Color, border: Color = Color.TRANSPARENT, radius: int = 14, border_w: int = 0, pad_h: int = 12, pad_v: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	if border_w > 0:
		sb.border_color = border
		sb.set_border_width_all(border_w)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	sb.shadow_color = Color(0.06, 0.09, 0.16, 0.16)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 3)
	return sb

func _style_button(btn: Button, bg: Color, text_col: Color = Color.WHITE, font_size: int = 18, radius: int = 12) -> void:
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
	btn.add_theme_color_override("font_disabled_color", Color(0.9, 0.9, 0.9, 0.7))
	btn.add_theme_stylebox_override("normal", _make_box(bg, bg.darkened(0.18), radius, 2, 14, 9))
	btn.add_theme_stylebox_override("hover", _make_box(bg.lightened(0.08), bg.darkened(0.15), radius, 2, 14, 9))
	btn.add_theme_stylebox_override("pressed", _make_box(bg.darkened(0.12), bg.darkened(0.25), radius, 2, 14, 9))
	btn.add_theme_stylebox_override("disabled", _make_box(Color("#94a3b8"), Color("#64748b"), radius, 2, 14, 9))

# ================= LOBBY =================
func _build_lobby_ui() -> void:
	_lobby_root = CenterContainer.new()
	_lobby_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_lobby_root)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(760, 0)
	card.add_theme_stylebox_override("panel", _make_box(Color(1.0, 0.992, 0.96, 0.95), Color.WHITE, 24, 4, 24, 20))
	_lobby_root.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	card.add_child(vbox)

	var badge := Label.new()
	badge.text = "🌍 씨앗사 정통 오리지널 40칸 · Godot 4 3D 에디션"
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_theme_font_size_override("font_size", 15)
	badge.add_theme_color_override("font_color", Color("#0f766e"))
	vbox.add_child(badge)

	var title := Label.new()
	title.text = "🎲 오리지널 부루마불 3D"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 38)
	title.add_theme_color_override("font_color", Color("#115e59"))
	vbox.add_child(title)

	var sub := Label.new()
	sub.text = "물리 3D 주사위 · 하늘에서 쿵! 떨어지는 별장·빌딩·호텔 · 정통 황금열쇠 24장"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 15)
	sub.add_theme_color_override("font_color", Color("#475569"))
	vbox.add_child(sub)

	# Resume saved match banner
	_resume_box = PanelContainer.new()
	_resume_box.visible = false
	_resume_box.add_theme_stylebox_override("panel", _make_box(Color("#d1fae5"), Color("#10b981"), 14, 2, 14, 8))
	var rh := HBoxContainer.new()
	rh.add_theme_constant_override("separation", 10)
	_resume_box.add_child(rh)
	var rl := Label.new()
	rl.text = "💾 저장된 세계여행이 있어요! 이어서 플레이할까요?"
	rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rl.add_theme_font_size_override("font_size", 16)
	rl.add_theme_color_override("font_color", Color("#065f46"))
	rh.add_child(rl)
	var rbtn := Button.new()
	rbtn.text = "▶ 이어하기"
	_style_button(rbtn, Color("#059669"), Color.WHITE, 16, 10)
	rbtn.pressed.connect(func(): resume_game_requested.emit())
	rh.add_child(rbtn)
	var dbtn := Button.new()
	dbtn.text = "지우기"
	_style_button(dbtn, Color("#e2e8f0"), Color("#334155"), 15, 10)
	dbtn.pressed.connect(func(): discard_save_requested.emit())
	rh.add_child(dbtn)
	vbox.add_child(_resume_box)

	# Controls row (2/3/4 players + classic/25 turns)
	var ctrl_panel := PanelContainer.new()
	ctrl_panel.add_theme_stylebox_override("panel", _make_box(Color("#f8fafc"), Color("#e2e8f0"), 14, 2, 14, 8))
	var ch := HBoxContainer.new()
	ch.add_theme_constant_override("separation", 10)
	ctrl_panel.add_child(ch)

	var cl1 := Label.new()
	cl1.text = "인원:"
	cl1.add_theme_font_size_override("font_size", 16)
	cl1.add_theme_color_override("font_color", Color("#334155"))
	ch.add_child(cl1)
	for cnt in [2, 3, 4]:
		var b := Button.new()
		b.text = "%d인" % cnt
		b.set_meta("count", cnt)
		b.pressed.connect(func():
			_lobby_player_count = cnt
			_refresh_lobby()
		)
		ch.add_child(b)
		_count_btns.append(b)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ch.add_child(spacer)

	var cl2 := Label.new()
	cl2.text = "방식:"
	cl2.add_theme_font_size_override("font_size", 16)
	cl2.add_theme_color_override("font_color", Color("#334155"))
	ch.add_child(cl2)
	for m in [["classic", "♾️ 끝까지 정통전"], ["turns25", "⏱️ 25턴 대결"]]:
		var mb := Button.new()
		mb.text = m[1]
		mb.set_meta("mode", m[0])
		mb.pressed.connect(func():
			_lobby_mode = m[0]
			_refresh_lobby()
		)
		ch.add_child(mb)
		_mode_btns.append(mb)
	vbox.add_child(ctrl_panel)

	# 2x2 Player slots grid
	_lobby_slots_grid = GridContainer.new()
	_lobby_slots_grid.columns = 2
	_lobby_slots_grid.add_theme_constant_override("h_separation", 10)
	_lobby_slots_grid.add_theme_constant_override("v_separation", 10)
	vbox.add_child(_lobby_slots_grid)

	# Footer buttons
	var fh := HBoxContainer.new()
	fh.add_theme_constant_override("separation", 12)
	var rules_b := Button.new()
	rules_b.text = "📖 정통 규칙"
	_style_button(rules_b, Color("#0284c7"), Color.WHITE, 18, 14)
	rules_b.pressed.connect(func(): rules_requested.emit())
	fh.add_child(rules_b)

	var start_b := Button.new()
	start_b.text = "🚀 3D 세계여행 출발!"
	start_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(start_b, Color("#0f766e"), Color.WHITE, 22, 16)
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
		_style_button(b, Color("#0f766e") if active else Color("#e2e8f0"), Color.WHITE if active else Color("#475569"), 15, 10)
	for b in _mode_btns:
		var active: bool = str(b.get_meta("mode")) == _lobby_mode
		_style_button(b, Color("#0f766e") if active else Color("#e2e8f0"), Color.WHITE if active else Color("#475569"), 15, 10)

	for c in _lobby_slots_grid.get_children():
		c.queue_free()

	for i in range(_lobby_player_count):
		var slot: Dictionary = _lobby_slots[i]
		var ch := BoardData.get_character(str(slot["char_id"]))
		var pc := PanelContainer.new()
		pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pc.add_theme_stylebox_override("panel", _make_box(ch["light"], ch["color"], 14, 3, 12, 10))
		var sv := VBoxContainer.new()
		sv.add_theme_constant_override("separation", 6)
		pc.add_child(sv)

		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 8)
		var av := Button.new()
		av.text = "%s 🔄" % ch["emoji"]
		_style_button(av, ch["color"], Color.WHITE, 20, 12)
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
		le.add_theme_font_size_override("font_size", 18)
		le.add_theme_color_override("font_color", Color("#0f172a"))
		le.add_theme_stylebox_override("normal", _make_box(Color.WHITE, Color("#cbd5e1"), 9, 1, 8, 5))
		le.text_changed.connect(func(new_t: String): _lobby_slots[i]["name"] = new_t)
		top.add_child(le)
		sv.add_child(top)

		var tr := HBoxContainer.new()
		tr.add_theme_constant_override("separation", 4)
		for tpair in [["human", "👤 사람"], ["ai_easy", "🤖 AI쉬움"], ["ai_normal", "🧠 AI보통"]]:
			var tb := Button.new()
			tb.text = tpair[1]
			tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var is_sel: bool = str(slot["type"]) == tpair[0]
			_style_button(tb, ch["color"] if is_sel else Color.WHITE, Color.WHITE if is_sel else Color("#475569"), 13, 8)
			tb.pressed.connect(func():
				_lobby_slots[i]["type"] = tpair[0]
				_refresh_lobby()
			)
			tr.add_child(tb)
		sv.add_child(tr)
		_lobby_slots_grid.add_child(pc)

func show_lobby(has_save: bool) -> void:
	_lobby_root.visible = true
	_hud_root.visible = false
	_resume_box.visible = has_save
	_refresh_lobby()

func show_game_hud() -> void:
	_lobby_root.visible = false
	_hud_root.visible = true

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
	top_margin.add_theme_constant_override("margin_left", 14)
	top_margin.add_theme_constant_override("margin_right", 14)
	top_margin.add_theme_constant_override("margin_top", 10)
	top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(top_margin)

	var top_h := HBoxContainer.new()
	top_h.add_theme_constant_override("separation", 10)
	top_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_margin.add_child(top_h)

	var round_panel := PanelContainer.new()
	round_panel.add_theme_stylebox_override("panel", _make_box(Color(1, 0.99, 0.96, 0.94), Color("#0f766e"), 14, 2, 14, 6))
	_round_label = Label.new()
	_round_label.text = "🌍 1턴 · 정통"
	_round_label.add_theme_font_size_override("font_size", 17)
	_round_label.add_theme_color_override("font_color", Color("#0f766e"))
	round_panel.add_child(_round_label)
	top_h.add_child(round_panel)

	var sp1 := Control.new()
	sp1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_h.add_child(sp1)

	_turn_banner_panel = PanelContainer.new()
	_turn_banner_panel.add_theme_stylebox_override("panel", _make_box(Color("#fffdf5"), Color("#dc2626"), 999, 3, 20, 6))
	_turn_banner_label = Label.new()
	_turn_banner_label.text = "🦁 레오의 차례!"
	_turn_banner_label.add_theme_font_size_override("font_size", 20)
	_turn_banner_label.add_theme_color_override("font_color", Color("#0f172a"))
	_turn_banner_panel.add_child(_turn_banner_label)
	top_h.add_child(_turn_banner_panel)

	var sp2 := Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_h.add_child(sp2)

	_cam_btn = Button.new()
	_cam_btn.text = "🎥 3D"
	_style_button(_cam_btn, Color.WHITE, Color("#0f172a"), 14, 10)
	_cam_btn.pressed.connect(func(): camera_toggle_requested.emit())
	top_h.add_child(_cam_btn)

	_speed_btn = Button.new()
	_speed_btn.text = "1x"
	_style_button(_speed_btn, Color.WHITE, Color("#0f172a"), 14, 10)
	_speed_btn.pressed.connect(func(): speed_toggle_requested.emit())
	top_h.add_child(_speed_btn)

	_sfx_btn = Button.new()
	_sfx_btn.text = "🔊"
	_style_button(_sfx_btn, Color.WHITE, Color("#0f172a"), 14, 10)
	_sfx_btn.pressed.connect(func(): sfx_toggle_requested.emit())
	top_h.add_child(_sfx_btn)

	_tts_btn = Button.new()
	_tts_btn.text = "🗣️"
	_style_button(_tts_btn, Color.WHITE, Color("#0f172a"), 14, 10)
	_tts_btn.pressed.connect(func(): tts_toggle_requested.emit())
	top_h.add_child(_tts_btn)

	var qbtn := Button.new()
	qbtn.text = "❓"
	_style_button(qbtn, Color.WHITE, Color("#0f172a"), 14, 10)
	qbtn.pressed.connect(func(): rules_requested.emit())
	top_h.add_child(qbtn)

	var hbtn := Button.new()
	hbtn.text = "🏠"
	_style_button(hbtn, Color.WHITE, Color("#0f172a"), 14, 10)
	hbtn.pressed.connect(func(): lobby_requested.emit())
	top_h.add_child(hbtn)

	# Right floating players column
	var right_m := MarginContainer.new()
	right_m.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	right_m.offset_left = -275
	right_m.add_theme_constant_override("margin_top", 66)
	right_m.add_theme_constant_override("margin_right", 14)
	right_m.add_theme_constant_override("margin_bottom", 94)
	right_m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(right_m)

	_players_box = VBoxContainer.new()
	_players_box.add_theme_constant_override("separation", 8)
	_players_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_m.add_child(_players_box)

	# Bottom dock (Log + Giant Roll Button + Wallet Button)
	var bot_m := MarginContainer.new()
	bot_m.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot_m.offset_top = -86
	bot_m.add_theme_constant_override("margin_left", 14)
	bot_m.add_theme_constant_override("margin_right", 14)
	bot_m.add_theme_constant_override("margin_bottom", 12)
	bot_m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(bot_m)

	var bot_h := HBoxContainer.new()
	bot_h.add_theme_constant_override("separation", 12)
	bot_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot_m.add_child(bot_h)

	var log_panel := PanelContainer.new()
	log_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_panel.add_theme_stylebox_override("panel", _make_box(Color(1, 0.992, 0.96, 0.92), Color.WHITE, 14, 2, 14, 8))
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 2)
	log_panel.add_child(lv)
	_log_label = Label.new()
	_log_label.text = "🌍 오리지널 부루마불 3D 세계여행을 시작합니다!"
	_log_label.add_theme_font_size_override("font_size", 15)
	_log_label.add_theme_color_override("font_color", Color("#0f172a"))
	_log_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lv.add_child(_log_label)
	_tip_label = Label.new()
	_tip_label.text = "💡 3D 보드 칸 클릭: 씨앗증서 보기 · 우클릭 드래그/휠: 카메라 회전·줌"
	_tip_label.add_theme_font_size_override("font_size", 12)
	_tip_label.add_theme_color_override("font_color", Color("#475569"))
	lv.add_child(_tip_label)
	bot_h.add_child(log_panel)

	_wallet_btn = Button.new()
	_wallet_btn.text = "📜 증서·지폐"
	_wallet_btn.custom_minimum_size = Vector2(150, 60)
	_style_button(_wallet_btn, Color("#f59e0b"), Color.WHITE, 17, 16)
	_wallet_btn.pressed.connect(func(): wallet_requested.emit(-1))
	bot_h.add_child(_wallet_btn)

	_roll_btn = Button.new()
	_roll_btn.text = "🎲 주사위 굴리기!"
	_roll_btn.custom_minimum_size = Vector2(240, 60)
	_style_button(_roll_btn, Color("#0f766e"), Color.WHITE, 21, 16)
	_roll_btn.pressed.connect(func(): roll_requested.emit())
	bot_h.add_child(_roll_btn)

func sync_hud(engine: GameEngine, busy: bool, speed_mult: float, sfx_on: bool, tts_on: bool, cam_label: String) -> void:
	var s := engine.state
	var p := engine.get_current_player()
	if s["mode"] == "turns25":
		_round_label.text = "🌍 %d / %d턴" % [mini(int(s["round"]), int(s["max_turns"])), int(s["max_turns"])]
	else:
		_round_label.text = "🌍 %d턴 · 정통" % int(s["round"])

	var pcol := Color.html(str(p["color_hex"]))
	_turn_banner_panel.add_theme_stylebox_override("panel", _make_box(Color("#fffdf5"), pcol, 999, 3, 20, 6))
	if str(s["phase"]) == "space_select":
		_turn_banner_label.text = "🚀 %s 우주여행 목적지를 클릭하세요!" % p["name"]
	elif int(p["double_streak"]) > 0:
		_turn_banner_label.text = "%s %s의 차례! (🔥더블×%d)" % [p["emoji"], p["name"], int(p["double_streak"])]
	else:
		_turn_banner_label.text = "%s %s의 차례!" % [p["emoji"], p["name"]]

	_cam_btn.text = "🎥 " + cam_label
	_speed_btn.text = "%dx" % int(speed_mult)
	_sfx_btn.text = "🔊" if sfx_on else "🔇"
	_tts_btn.text = "🗣️" if tts_on else "🤫"

	var can_roll: bool = (not busy and str(s["phase"]) == "ready" and not engine.is_player_ai(p) and not bool(p["bankrupt"]))
	_roll_btn.disabled = not can_roll
	if str(s["phase"]) == "gameover":
		_roll_btn.text = "🏆 게임 종료"
	elif engine.is_player_ai(p):
		_roll_btn.text = "🤖 %s 생각 중..." % p["name"]
	elif str(s["phase"]) == "space_select":
		_roll_btn.text = "🚀 보드에서 칸 클릭!"
	else:
		_roll_btn.text = "🎲 주사위 굴리기!"

	var owned_cnt := engine.get_player_owned_tiles(int(p["id"])).size()
	_wallet_btn.text = "📜 증서 %d · 지폐" % owned_cnt

	if not s["logs"].is_empty():
		_log_label.text = str(s["logs"][0]["text"])

	# Rebuild 4 player status cards
	for c in _players_box.get_children():
		c.queue_free()
	for pl in s["players"]:
		var pid: int = int(pl["id"])
		var active: bool = (pid == int(s["turn_index"]) and not pl["bankrupt"])
		var col := Color.html(str(pl["color_hex"]))
		var light := Color.html(str(pl["light_hex"]))
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var nw := engine.get_player_net_worth(pid)
		var deeds := engine.get_player_owned_tiles(pid).size()
		var extras := ""
		if int(pl["island_turns"]) > 0:
			extras += " 🌴%d" % int(pl["island_turns"])
		if pl["space_ready"]:
			extras += " 🚀"
		if int(pl["pass_cards"]) > 0:
			extras += " 🎫%d" % int(pl["pass_cards"])
		if int(pl["escape_cards"]) > 0:
			extras += " 🗝️%d" % int(pl["escape_cards"])
		var tag := "" if pl["type"] == "human" else " [AI]"
		var crown := "👑 " if active else ""
		var cash_str := "파산" if pl["bankrupt"] else ("💵 %d만" % int(pl["cash"]))
		btn.text = "%s%s %s%s   %s\n자산 %d만 · 증서 %d%s" % [crown, pl["emoji"], pl["name"], tag, cash_str, nw, deeds, extras]
		var bg := light if active else Color(1, 0.992, 0.96, 0.92)
		var border := col if active else Color.WHITE
		btn.add_theme_font_size_override("font_size", 14)
		btn.add_theme_color_override("font_color", Color("#0f172a"))
		btn.add_theme_color_override("font_hover_color", Color("#0f172a"))
		btn.add_theme_stylebox_override("normal", _make_box(bg, border, 14, 3 if active else 2, 12, 8))
		btn.add_theme_stylebox_override("hover", _make_box(bg.lightened(0.05), col, 14, 3, 12, 8))
		btn.add_theme_stylebox_override("pressed", _make_box(bg.darkened(0.05), col, 14, 3, 12, 8))
		btn.pressed.connect(func(): wallet_requested.emit(pid))
		_players_box.add_child(btn)

# ================= MODAL SYSTEM =================
func _build_modal_overlay() -> void:
	_modal_backdrop = ColorRect.new()
	_modal_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_backdrop.color = Color(0.06, 0.09, 0.16, 0.56)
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
	_modal_panel.custom_minimum_size = Vector2(490, 0)
	_modal_panel.add_theme_stylebox_override("panel", _make_box(Color("#fffdf5"), Color.WHITE, 22, 4, 0, 0))
	cc.add_child(_modal_panel)

	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 0)
	_modal_panel.add_child(mv)

	_modal_header_panel = PanelContainer.new()
	_modal_header_panel.add_theme_stylebox_override("panel", _make_box(Color("#0f766e"), Color.TRANSPARENT, 18, 0, 18, 12))
	var hh := HBoxContainer.new()
	_modal_header_panel.add_child(hh)
	var hv := VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_modal_kicker = Label.new()
	_modal_kicker.add_theme_font_size_override("font_size", 13)
	_modal_kicker.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	hv.add_child(_modal_kicker)
	_modal_title = Label.new()
	_modal_title.add_theme_font_size_override("font_size", 24)
	_modal_title.add_theme_color_override("font_color", Color.WHITE)
	hv.add_child(_modal_title)
	hh.add_child(hv)

	_modal_close_btn = Button.new()
	_modal_close_btn.text = "✕"
	_style_button(_modal_close_btn, Color(1, 1, 1, 0.25), Color.WHITE, 16, 10)
	_modal_close_btn.pressed.connect(func(): close_modal(null))
	hh.add_child(_modal_close_btn)
	mv.add_child(_modal_header_panel)

	var bm := MarginContainer.new()
	bm.add_theme_constant_override("margin_left", 18)
	bm.add_theme_constant_override("margin_right", 18)
	bm.add_theme_constant_override("margin_top", 14)
	bm.add_theme_constant_override("margin_bottom", 14)
	mv.add_child(bm)
	_modal_body = VBoxContainer.new()
	_modal_body.add_theme_constant_override("separation", 10)
	bm.add_child(_modal_body)

	var fm := MarginContainer.new()
	fm.add_theme_constant_override("margin_left", 18)
	fm.add_theme_constant_override("margin_right", 18)
	fm.add_theme_constant_override("margin_bottom", 16)
	mv.add_child(fm)
	_modal_footer = HBoxContainer.new()
	_modal_footer.add_theme_constant_override("separation", 10)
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
	_modal_header_panel.add_theme_stylebox_override("panel", _make_box(accent, Color.TRANSPARENT, 18, 0, 18, 12))
	_modal_close_btn.visible = closable
	for c in _modal_body.get_children():
		c.queue_free()
	for c in _modal_footer.get_children():
		c.queue_free()
	_modal_backdrop.visible = true
	return {"body": _modal_body, "footer": _modal_footer}

func add_modal_button(label: String, bg: Color, text_col: Color, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = label
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(b, bg, text_col, 17, 12)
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
	_splash_panel.offset_left = -220
	_splash_panel.offset_right = 220
	_splash_panel.offset_top = -54
	_splash_panel.offset_bottom = 54
	_splash_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_splash_panel.visible = false
	_splash_panel.add_theme_stylebox_override("panel", _make_box(Color(0.06, 0.09, 0.16, 0.9), Color("#fbbf24"), 20, 3, 20, 14))
	_splash_label = Label.new()
	_splash_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_splash_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_splash_label.add_theme_font_size_override("font_size", 24)
	_splash_label.add_theme_color_override("font_color", Color("#fde047"))
	_splash_panel.add_child(_splash_label)
	add_child(_splash_panel)

	_toast_panel = PanelContainer.new()
	_toast_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_panel.offset_top = 64
	_toast_panel.offset_left = -220
	_toast_panel.offset_right = 220
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.visible = false
	_toast_panel.add_theme_stylebox_override("panel", _make_box(Color(0.06, 0.09, 0.16, 0.92), Color.WHITE, 999, 2, 18, 8))
	_toast_label = Label.new()
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_size_override("font_size", 15)
	_toast_label.add_theme_color_override("font_color", Color.WHITE)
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

func make_info_box(text: String, bg: Color = Color.WHITE, border: Color = Color("#e7e5e4")) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _make_box(bg, border, 12, 2, 12, 8))
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", Color("#1e293b"))
	p.add_child(l)
	return p
