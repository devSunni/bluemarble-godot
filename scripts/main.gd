extends Node3D

var engine := GameEngine.new()
var board_3d: Board3D = null
var dice_3d: Dice3D = null
var camera_rig: CameraRig = null
var fx_3d: Fx3D = null
var sound_fx: SoundFX = null
var hud: UiHud = null

var busy := false
var speed_mult := 1.0
var game_session_id := 0
var _in_lobby := true
var _cam_label := "고정"
var _touch_down_pos := Vector2.ZERO
var _touch_active := false

func _ready() -> void:
	_setup_lighting_and_sky()

	board_3d = Board3D.new()
	add_child(board_3d)

	dice_3d = Dice3D.new()
	add_child(dice_3d)

	camera_rig = CameraRig.new()
	add_child(camera_rig)

	fx_3d = Fx3D.new()
	add_child(fx_3d)

	sound_fx = SoundFX.new()
	add_child(sound_fx)

	dice_3d.dice_bounced.connect(func(): sound_fx.play_sfx("dice_clack"))

	hud = UiHud.new()
	add_child(hud)
	hud.start_game_requested.connect(_on_start_game)
	hud.resume_game_requested.connect(_on_resume_game)
	hud.discard_save_requested.connect(_on_discard_save)
	hud.roll_requested.connect(_on_human_roll)
	hud.wallet_requested.connect(_on_wallet_requested)
	hud.camera_toggle_requested.connect(_on_camera_toggle)
	hud.speed_toggle_requested.connect(_on_speed_toggle)
	hud.sfx_toggle_requested.connect(_on_sfx_toggle)
	hud.tts_toggle_requested.connect(_on_tts_toggle)
	hud.rules_requested.connect(_open_rules_modal)
	hud.lobby_requested.connect(_on_return_lobby)

	# Show live 3D board behind lobby!
	engine.create_game()
	board_3d.setup_pawns(engine.state["players"])
	board_3d.sync_board_state(engine)
	hud.show_lobby(engine.has_saved_game())

func _setup_lighting_and_sky() -> void:
	# Studio softbox PBR environment (Vulkan Mobile + ACES Filmic + real sky reflections!)
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#b8c8d4")
	sky_mat.sky_horizon_color = Color("#f4ede2")
	sky_mat.ground_bottom_color = Color("#2a363e")
	sky_mat.ground_horizon_color = Color("#4a5860")
	sky_mat.sun_angle_max = 35.0
	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#26333b")
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.72
	env.ambient_light_color = Color("#e8edf2")
	env.ambient_light_energy = 0.46
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.88
	env.tonemap_white = 4.2
	env.glow_enabled = true
	env.glow_intensity = 0.20
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.18
	env.fog_enabled = false
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	# Warm studio softbox key light with crisp 4K soft shadows
	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.02
	sun.light_color = Color("#fff4e4")
	sun.shadow_enabled = true
	sun.shadow_bias = 0.025
	sun.shadow_normal_bias = 1.2
	sun.shadow_blur = 1.8
	sun.directional_shadow_max_distance = 48.0
	sun.rotation_degrees = Vector3(-54.0, 32.0, 0.0)
	add_child(sun)

	# Cool studio rim/fill light for sculptural depth on beveled walnut, dice & buildings
	var fill := DirectionalLight3D.new()
	fill.light_energy = 0.30
	fill.light_color = Color("#cbe2f6")
	fill.shadow_enabled = false
	fill.rotation_degrees = Vector3(-32.0, -142.0, 0.0)
	add_child(fill)

func _process(_delta: float) -> void:
	# Keep lobby 3D board completely still (zero spinning motion sickness)
	pass

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if hud != null and hud.modal_kind == "info":
			hud.close_modal(null)
		elif not _in_lobby and not busy:
			_on_return_lobby()

func _unhandled_input(event: InputEvent) -> void:
	if _in_lobby or not hud.modal_kind.is_empty():
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			_handle_3d_tap(mb.position)
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.index == 0:
			if st.pressed:
				_touch_down_pos = st.position
				_touch_active = true
			elif _touch_active:
				_touch_active = false
				if st.position.distance_to(_touch_down_pos) < 18.0:
					_handle_3d_tap(st.position)

func _handle_3d_tap(screen_pos: Vector2) -> void:
	var hit := camera_rig.raycast_hit(screen_pos)
	if hit.has("tile"):
		_on_board_tile_clicked(int(hit["tile"]))
	elif hit.has("dice"):
		_on_human_roll()

func _is_stale(sid: int) -> bool:
	return sid != game_session_id or _in_lobby

func _wait_sec(sec: float) -> void:
	await get_tree().create_timer(maxf(0.04, sec / speed_mult)).timeout

func _sync_all(animate_tile: int = -1) -> void:
	board_3d.sync_board_state(engine, animate_tile)
	hud.sync_hud(engine, busy, speed_mult, sound_fx.sfx_enabled, sound_fx.tts_enabled, _cam_label)

# ================= LOBBY / TOOLBAR HANDLERS =================
func _on_start_game(config: Dictionary) -> void:
	sound_fx.play_sfx("click")
	game_session_id += 1
	var sid := game_session_id
	_in_lobby = false
	busy = false
	hud.close_modal(null)
	engine.create_game(config)
	engine.save_to_disk()
	board_3d.setup_pawns(engine.state["players"])
	dice_3d.park_dice_display(1, 1)
	camera_rig.focus_overview()
	hud.show_game_hud()
	_sync_all()
	sound_fx.play_sfx("win")
	sound_fx.speak_korean("오리지널 부루마불 3D 세계여행을 시작합니다! %s님부터 주사위를 굴려주세요!" % engine.state["players"][0]["name"])
	_schedule_turn_start(sid)

func _on_resume_game() -> void:
	sound_fx.play_sfx("click")
	if not engine.load_from_disk():
		hud.show_toast("저장된 게임을 불러오지 못했어요.")
		return
	game_session_id += 1
	var sid := game_session_id
	_in_lobby = false
	busy = false
	hud.close_modal(null)
	board_3d.setup_pawns(engine.state["players"])
	var ld: Array = engine.state["last_dice"]
	dice_3d.park_dice_display(int(ld[0]), int(ld[1]))
	camera_rig.focus_overview()
	hud.show_game_hud()
	_sync_all()
	hud.show_toast("💾 이전 3D 세계여행을 이어서 시작합니다!")
	_schedule_turn_start(sid)

func _on_discard_save() -> void:
	sound_fx.play_sfx("click")
	engine.clear_saved_game()
	hud.show_lobby(false)
	hud.show_toast("저장된 게임을 지웠어요.")

func _on_return_lobby() -> void:
	sound_fx.play_sfx("click")
	if not busy and (str(engine.state["phase"]) == "ready" or str(engine.state["phase"]) == "space_select"):
		engine.save_to_disk()
	game_session_id += 1
	_in_lobby = true
	busy = false
	hud.close_modal(null)
	sound_fx.stop_speech()
	hud.show_lobby(engine.has_saved_game())

func _on_camera_toggle() -> void:
	sound_fx.play_sfx("click")
	_cam_label = camera_rig.toggle_mode()
	_sync_all()

func _on_speed_toggle() -> void:
	sound_fx.play_sfx("click")
	speed_mult = 2.0 if speed_mult < 1.5 else 1.0
	_sync_all()
	hud.show_toast("⚡ 2배속 빠른 진행!" if speed_mult > 1.5 else "🐢 1배속 기본 진행")

func _on_sfx_toggle() -> void:
	sound_fx.sfx_enabled = not sound_fx.sfx_enabled
	if sound_fx.sfx_enabled:
		sound_fx.play_sfx("click")
	_sync_all()

func _on_tts_toggle() -> void:
	sound_fx.tts_enabled = not sound_fx.tts_enabled
	if sound_fx.tts_enabled:
		sound_fx.speak_korean("한국어 음성 안내를 켰어요!")
	else:
		sound_fx.stop_speech()
	_sync_all()

# ================= TURN PIPELINE =================
func _schedule_turn_start(sid: int) -> void:
	if _is_stale(sid) or str(engine.state["phase"]) == "gameover":
		return
	var p := engine.get_current_player()
	if p["bankrupt"]:
		_finish_turn(false, sid)
		return

	if p["space_ready"] or str(engine.state["phase"]) == "space_select":
		p["space_ready"] = true
		_handle_space_turn(p, sid)
		return

	if int(p["island_turns"]) > 0:
		_handle_island_turn(p, sid)
		return

	engine.state["phase"] = "ready"
	camera_rig.focus_overview()
	_sync_all()
	engine.save_to_disk()

	if engine.is_player_ai(p):
		await _wait_sec(0.65)
		if _is_stale(sid) or str(engine.state["phase"]) != "ready" or busy:
			return
		_execute_dice_roll(false, sid)

func _on_human_roll() -> void:
	if _in_lobby or busy or str(engine.state["phase"]) != "ready":
		return
	var p := engine.get_current_player()
	if engine.is_player_ai(p) or p["bankrupt"]:
		return
	sound_fx.play_sfx("click")
	_execute_dice_roll(false, game_session_id)

func _handle_space_turn(p: Dictionary, sid: int) -> void:
	busy = true
	var col_owner_id: int = int(engine.state["ownership"][32]["owner_id"])
	if not p["space_fee_paid"] and col_owner_id >= 0 and col_owner_id != int(p["id"]) and not engine.state["players"][col_owner_id]["bankrupt"]:
		var col_owner: Dictionary = engine.state["players"][col_owner_id]
		hud.show_toast("🛸 컬럼비아호 주인 %s님에게 탑승료 %d만 원!" % [col_owner["name"], BoardData.SPACE_FEE])
		var paid := await _pay_money_with_check(p, BoardData.SPACE_FEE, col_owner_id, "우주여행 탑승료", sid)
		if _is_stale(sid):
			return
		if paid and not p["bankrupt"]:
			p["space_fee_paid"] = true
			col_owner["stats"]["tolls_earned"] = int(col_owner["stats"]["tolls_earned"]) + BoardData.SPACE_FEE
			engine.add_log("🛸 %s님 → %s님 우주여행 탑승료 %d만 원" % [p["name"], col_owner["name"], BoardData.SPACE_FEE], "warn")
			fx_3d.spawn_cash_float(BoardData.get_tile_world_pos(30), -BoardData.SPACE_FEE)
		if p["bankrupt"] or not engine.state["winner"].is_empty():
			busy = false
			_finish_turn(false, sid)
			return

	engine.state["phase"] = "space_select"
	busy = false
	camera_rig.focus_overview()
	_sync_all()
	engine.save_to_disk()
	sound_fx.play_sfx("rocket")
	sound_fx.speak_korean("%s님 우주여행 출발! 보드에서 가고 싶은 칸을 클릭하세요!" % p["name"])

	if engine.is_player_ai(p):
		busy = true
		await _wait_sec(0.85)
		if _is_stale(sid):
			return
		await _launch_space_rocket(p, engine.choose_ai_space_target(int(p["id"])), sid)

func _launch_space_rocket(p: Dictionary, target_idx: int, sid: int) -> void:
	if _is_stale(sid):
		return
	busy = true
	p["space_ready"] = false
	p["space_fee_paid"] = false
	engine.state["phase"] = "moving"
	_sync_all()
	var target_tile: Dictionary = BoardData.get_tiles()[target_idx]
	var info := engine.compute_teleport_path(int(p["pos"]), target_idx, true)
	sound_fx.play_sfx("rocket")
	hud.show_splash("🚀 우주여행! %s(으)로!" % target_tile["name"], 1.1)
	engine.add_log("🚀 %s %s님이 우주여행으로 %s(으)로 이동!" % [p["emoji"], p["name"], target_tile["name"]], "info")

	if info["passed_start"]:
		p["cash"] = int(p["cash"]) + BoardData.START_SALARY
		p["laps"] = int(p["laps"]) + 1
		sound_fx.play_sfx("coin")
		engine.add_log("🏁 %s님 출발 통과! 월급 +%d만 원" % [p["name"], BoardData.START_SALARY], "buy")
		fx_3d.spawn_coin_burst(BoardData.get_tile_world_pos(0))
		fx_3d.spawn_cash_float(BoardData.get_tile_world_pos(0), BoardData.START_SALARY)

	p["pos"] = target_idx
	await board_3d.animate_pawn_rocket(engine, int(p["id"]), target_idx)
	if _is_stale(sid):
		return
	_sync_all()
	await _resolve_landing(p, target_idx, false, sid, info["passed_start"])

func _handle_island_turn(p: Dictionary, sid: int) -> void:
	busy = true
	_sync_all()
	if engine.is_player_ai(p):
		await _wait_sec(0.6)
		if _is_stale(sid):
			return
		if int(p["escape_cards"]) > 0:
			p["escape_cards"] = int(p["escape_cards"]) - 1
			p["island_turns"] = 0
			engine.add_log("🗝️ %s님 무인도 탈출권 사용!" % p["name"], "buy")
			sound_fx.play_sfx("key")
			hud.show_splash("🗝️ %s님 무인도 탈출!" % p["name"], 0.9)
			_sync_all()
			engine.save_to_disk()
			await _wait_sec(0.6)
			if _is_stale(sid):
				return
			_execute_dice_roll(false, sid, true)
			return
		if int(p["cash"]) >= BoardData.ISLAND_BAIL + 90:
			p["cash"] = int(p["cash"]) - BoardData.ISLAND_BAIL
			p["island_turns"] = 0
			engine.add_log("🛥️ %s님 %d만 원으로 무인도 탈출!" % [p["name"], BoardData.ISLAND_BAIL], "info")
			sound_fx.play_sfx("coin")
			fx_3d.spawn_cash_float(BoardData.get_tile_world_pos(10), -BoardData.ISLAND_BAIL)
			_sync_all()
			engine.save_to_disk()
			await _wait_sec(0.55)
			if _is_stale(sid):
				return
			_execute_dice_roll(false, sid, true)
			return
		_execute_dice_roll(true, sid, true)
		return

	var m := hud.open_modal("무인도 휴식 중", "🌴 %s님 탈출 선택 (남은 %d턴)" % [p["name"], int(p["island_turns"])], Color("#b88635"), "game", false)
	m["body"].add_child(hud.make_info_box("주사위 두 개가 같은 숫자(더블)가 나오면 무료로 바로 탈출해서 이동해요!"))
	if int(p["escape_cards"]) > 0:
		hud.add_modal_button("탈출권 사용 (%d장)" % int(p["escape_cards"]), Color("#b88635"), Color.WHITE, func(): hud.close_modal("card"))
	if int(p["cash"]) >= BoardData.ISLAND_BAIL:
		hud.add_modal_button("%d만 원 탈출" % BoardData.ISLAND_BAIL, Color("#235d52"), Color.WHITE, func(): hud.close_modal("pay"))
	hud.add_modal_button("더블 도전", Color("#2c3c4c"), Color.WHITE, func(): hud.close_modal("roll"))
	var choice = await hud.modal_closed
	if _is_stale(sid):
		return

	if choice == "card" and int(p["escape_cards"]) > 0:
		p["escape_cards"] = int(p["escape_cards"]) - 1
		p["island_turns"] = 0
		sound_fx.play_sfx("key")
		engine.add_log("🗝️ %s님 무인도 탈출권 사용!" % p["name"], "buy")
		busy = false
		engine.state["phase"] = "ready"
		_sync_all()
		engine.save_to_disk()
		return
	if choice == "pay" and int(p["cash"]) >= BoardData.ISLAND_BAIL:
		p["cash"] = int(p["cash"]) - BoardData.ISLAND_BAIL
		p["island_turns"] = 0
		sound_fx.play_sfx("coin")
		fx_3d.spawn_cash_float(BoardData.get_tile_world_pos(10), -BoardData.ISLAND_BAIL)
		engine.add_log("🛥️ %s님 %d만 원으로 무인도 탈출!" % [p["name"], BoardData.ISLAND_BAIL], "info")
		busy = false
		engine.state["phase"] = "ready"
		_sync_all()
		engine.save_to_disk()
		return

	_execute_dice_roll(true, sid, true)

func _execute_dice_roll(is_island_attempt: bool, sid: int, from_busy: bool = false) -> void:
	if _is_stale(sid) or (not from_busy and busy) or str(engine.state["phase"]) == "gameover":
		return
	var p := engine.get_current_player()
	if p["bankrupt"]:
		return
	if hud.modal_kind == "info":
		hud.close_modal(null)

	busy = true
	engine.state["phase"] = "rolling"
	_sync_all()
	camera_rig.focus_dice()

	var vals := await dice_3d.throw_and_settle(speed_mult)
	if _is_stale(sid):
		return
	var res := engine.apply_dice_roll(vals[0], vals[1])

	if is_island_attempt or int(p["island_turns"]) > 0:
		if res["is_double"]:
			p["island_turns"] = 0
			sound_fx.play_sfx("double")
			hud.show_splash("🎉 더블 탈출 성공! (%d+%d=%d)" % [res["d1"], res["d2"], res["sum"]], 1.0)
			sound_fx.speak_korean("%s님 더블로 무인도 탈출 성공!" % p["name"])
			engine.add_log("🎉 %s님 더블(%d+%d)로 무인도 탈출!" % [p["name"], res["d1"], res["d2"]], "buy")
			await _wait_sec(0.55)
			if _is_stale(sid):
				return
			await _move_player_steps(p, int(res["sum"]), false, sid)
			return
		else:
			p["island_turns"] = maxi(0, int(p["island_turns"]) - 1)
			sound_fx.play_sfx("island")
			hud.show_splash("🌴 탈출 실패! (남은 %d턴)" % int(p["island_turns"]), 0.95)
			engine.add_log("🌴 %s님 무인도 휴식 (남은 %d턴)" % [p["name"], int(p["island_turns"])], "warn")
			_sync_all()
			await _wait_sec(0.8)
			if _is_stale(sid):
				return
			busy = false
			_finish_turn(false, sid)
			return

	var extra_turn := false
	if res["is_double"]:
		p["double_streak"] = int(p["double_streak"]) + 1
		if int(p["double_streak"]) >= 3:
			p["double_streak"] = 0
			p["pos"] = 10
			p["island_turns"] = 3
			sound_fx.play_sfx("island")
			hud.show_splash("🌪️ 3연속 더블! 무인도 직행!", 1.2)
			sound_fx.speak_korean("%s님 3연속 더블로 무인도에 갇혔어요!" % p["name"])
			engine.add_log("🌪️ %s님 3연속 더블로 무인도 직행!" % p["name"], "danger")
			_sync_all()
			await _wait_sec(1.0)
			if _is_stale(sid):
				return
			busy = false
			_finish_turn(false, sid)
			return
		extra_turn = true
		sound_fx.play_sfx("double")
		hud.show_splash("✨ %d + %d = %d DOUBLE!" % [res["d1"], res["d2"], res["sum"]], 0.85)
	else:
		p["double_streak"] = 0
		hud.show_splash("🎲 %d + %d = %d칸 전진!" % [res["d1"], res["d2"], res["sum"]], 0.65)

	await _wait_sec(0.45)
	if _is_stale(sid):
		return
	await _move_player_steps(p, int(res["sum"]), extra_turn, sid)

func _move_player_steps(p: Dictionary, steps: int, extra_turn: bool, sid: int) -> void:
	engine.state["phase"] = "moving"
	var mp := engine.compute_move_path(int(p["pos"]), steps)
	var path: Array = mp["path"]
	var got_salary := false

	for i in range(path.size()):
		var nxt: int = int(path[i])
		p["pos"] = nxt
		camera_rig.focus_tile(BoardData.get_tile_world_pos(nxt))
		sound_fx.play_sfx("hop", i)
		await board_3d.animate_pawn_hop(engine, int(p["id"]), nxt, 0.17 / speed_mult)
		if _is_stale(sid):
			return
		if steps > 0 and nxt == 0:
			p["cash"] = int(p["cash"]) + BoardData.START_SALARY
			p["laps"] = int(p["laps"]) + 1
			got_salary = true
			sound_fx.play_sfx("coin")
			engine.add_log("🏁 %s %s님 출발 통과! 월급 +%d만 원" % [p["emoji"], p["name"], BoardData.START_SALARY], "buy")
			fx_3d.spawn_coin_burst(BoardData.get_tile_world_pos(0))
			fx_3d.spawn_cash_float(BoardData.get_tile_world_pos(0), BoardData.START_SALARY)
			hud.show_splash("💵 월급 +%d만 원!" % BoardData.START_SALARY, 0.85)
			_sync_all()

	camera_rig.focus_overview()
	await _wait_sec(0.22)
	if _is_stale(sid):
		return
	await _resolve_landing(p, int(mp["destination"]), extra_turn, sid, got_salary)

func _resolve_landing(p: Dictionary, tile_idx: int, extra_turn: bool, sid: int, got_salary: bool) -> void:
	if _is_stale(sid):
		return
	engine.state["phase"] = "action"
	var tile: Dictionary = BoardData.get_tiles()[tile_idx]
	var own: Dictionary = engine.state["ownership"][tile_idx]
	var tpos := BoardData.get_tile_world_pos(tile_idx)

	match tile["type"]:
		"start":
			if got_salary:
				sound_fx.speak_korean("%s님 출발지 도착! 월급 이십만 원을 받았어요!" % p["name"])
			await _wait_sec(0.45)
			busy = false
			_finish_turn(extra_turn, sid)
			return
		"island":
			p["island_turns"] = 3
			sound_fx.play_sfx("island")
			hud.show_splash("🌴 무인도 도착! 3턴 휴식", 1.05)
			sound_fx.speak_korean("%s님 무인도에 갇혔어요!" % p["name"])
			engine.add_log("🌴 %s %s님 무인도에 도착!" % [p["emoji"], p["name"]], "warn")
			_sync_all()
			await _wait_sec(0.8)
			busy = false
			_finish_turn(false, sid)
			return
		"space":
			p["space_ready"] = true
			p["space_fee_paid"] = false
			sound_fx.play_sfx("rocket")
			hud.show_splash("🚀 우주여행 도착! 다음 턴에 발사!", 1.1)
			sound_fx.speak_korean("%s님 우주여행 도착! 다음 차례에 원하는 도시로 날아갈 수 있어요!" % p["name"])
			engine.add_log("🚀 %s %s님 우주여행 대기!" % [p["emoji"], p["name"]], "info")
			_sync_all()
			await _wait_sec(0.85)
			busy = false
			_finish_turn(false, sid)
			return
		"welfare_pay":
			sound_fx.play_sfx("pay")
			hud.show_splash("💝 사회복지기금 %d만 원 납부!" % BoardData.WELFARE_FEE, 0.9)
			var paid := await _pay_money_with_check(p, BoardData.WELFARE_FEE, -1, "사회복지기금 납부", sid)
			if _is_stale(sid):
				return
			if paid:
				engine.state["welfare_fund"] = int(engine.state["welfare_fund"]) + BoardData.WELFARE_FEE
				engine.add_log("💝 %s님 사회복지기금 %d만 원 납부" % [p["name"], BoardData.WELFARE_FEE], "info")
				fx_3d.spawn_cash_float(tpos, -BoardData.WELFARE_FEE)
			_sync_all()
			await _wait_sec(0.6)
			busy = false
			_finish_turn(false if p["bankrupt"] else extra_turn, sid)
			return
		"welfare_receive":
			var wf: int = int(engine.state["welfare_fund"])
			if wf > 0:
				p["cash"] = int(p["cash"]) + wf
				engine.state["welfare_fund"] = 0
				sound_fx.play_sfx("hotel")
				fx_3d.spawn_coin_burst(tpos, 28)
				fx_3d.spawn_confetti_burst(tpos, 40)
				fx_3d.spawn_cash_float(tpos, wf)
				hud.show_splash("🎁 사회복지기금 +%d만 원 잭팟!" % wf, 1.2)
				sound_fx.speak_korean("축하해요! %s님이 사회복지기금 %d만 원을 모두 받았어요!" % [p["name"], wf])
				engine.add_log("🎁 %s %s님 사회복지기금 %d만 원 전액 수령!" % [p["emoji"], p["name"], wf], "hotel")
			else:
				hud.show_toast("🎁 아직 모여있는 사회복지기금이 없어요!")
			_sync_all()
			await _wait_sec(0.8)
			busy = false
			_finish_turn(extra_turn, sid)
			return
		"key":
			await _handle_golden_key(p, extra_turn, sid)
			return
		"city", "special_asset":
			var oid: int = int(own["owner_id"])
			if oid < 0:
				await _handle_buy_or_upgrade(p, tile_idx, false, sid)
				if _is_stale(sid):
					return
				busy = false
				_finish_turn(extra_turn, sid)
				return
			if oid == int(p["id"]):
				if tile["type"] == "city" and int(own["level"]) < engine.get_max_buildable_level(int(p["id"]), tile_idx):
					await _handle_buy_or_upgrade(p, tile_idx, true, sid)
					if _is_stale(sid):
						return
				else:
					hud.show_toast("🏡 내 소유지 %s에서 쉬어가요!" % tile["name"])
					await _wait_sec(0.45)
				busy = false
				_finish_turn(extra_turn, sid)
				return

			# Opponent owned!
			var owner: Dictionary = engine.state["players"][oid]
			var toll := engine.get_tile_toll(tile_idx)
			var waived := false
			if int(p["pass_cards"]) > 0:
				if engine.is_player_ai(p):
					waived = (toll >= 25 or int(p["cash"]) < toll + 30)
				else:
					var pm := hud.open_modal("오리지널 우대권", "%s 통행료 %d만 원" % [tile["name"], toll], Color("#b88635"), "game", false)
					pm["body"].add_child(hud.make_info_box("주인: %s %s\n보유 우대권(%d장)을 사용하면 무료로 통과해요!" % [owner["emoji"], owner["name"], int(p["pass_cards"])]))
					hud.add_modal_button("통행료 · %d만" % toll, Color("#f3f0e8"), Color("#1f2b36"), func(): hud.close_modal(false))
					hud.add_modal_button("우대권 사용", Color("#b88635"), Color.WHITE, func(): hud.close_modal(true))
					var ans = await hud.modal_closed
					if _is_stale(sid):
						return
					waived = bool(ans)

			if waived:
				p["pass_cards"] = int(p["pass_cards"]) - 1
				sound_fx.play_sfx("key")
				hud.show_splash("🎫 우대권! %d만 원 무료 통과!" % toll, 1.05)
				sound_fx.speak_korean("%s님 우대권으로 통행료를 면제받았어요!" % p["name"])
				engine.add_log("🎫 %s님 우대권으로 %s 통행료(%d만) 면제!" % [p["name"], tile["name"], toll], "buy")
			else:
				sound_fx.play_sfx("pay")
				hud.show_splash("💵 %s 통행료 %d만 원!" % [tile["name"], toll], 1.1)
				sound_fx.speak_korean("%s님, %s님의 %s에 도착! 통행료 %d만 원입니다." % [p["name"], owner["name"], tile["name"], toll])
				var paid := await _pay_money_with_check(p, toll, oid, "%s 통행료" % tile["name"], sid)
				if _is_stale(sid):
					return
				if paid and not p["bankrupt"]:
					owner["stats"]["tolls_earned"] = int(owner["stats"]["tolls_earned"]) + toll
					engine.add_log("💵 %s님 → %s님 %s 통행료 %d만 원" % [p["name"], owner["name"], tile["name"], toll], "warn")
					fx_3d.spawn_cash_float(tpos, -toll)
					fx_3d.spawn_coin_burst(BoardData.get_tile_world_pos(int(owner["pos"])), 14)

			_sync_all()
			await _wait_sec(0.6)
			busy = false
			_finish_turn(false if p["bankrupt"] else extra_turn, sid)

func _handle_buy_or_upgrade(p: Dictionary, tile_idx: int, is_upgrade: bool, sid: int) -> void:
	var tile: Dictionary = BoardData.get_tiles()[tile_idx]
	var own: Dictionary = engine.state["ownership"][tile_idx]
	var tpos := BoardData.get_tile_world_pos(tile_idx)

	if engine.is_player_ai(p):
		await _wait_sec(0.5)
		if _is_stale(sid):
			return
		var lvl := engine.choose_ai_build_level(int(p["id"]), tile_idx)
		if lvl >= 0:
			var res := engine.buy_or_build(int(p["id"]), tile_idx, lvl)
			if res["ok"]:
				_sync_all(tile_idx)
				fx_3d.spawn_build_dust(tpos)
				fx_3d.spawn_cash_float(tpos, -int(res["cost"]))
				if lvl == 3:
					sound_fx.play_sfx("hotel")
					fx_3d.spawn_confetti_burst(tpos, 36)
					hud.show_splash("🏨 %s 호텔 완성!" % tile["name"], 1.15)
					sound_fx.speak_korean("%s님 %s에 빨간 호텔을 지었어요!" % [p["name"], tile["name"]])
				else:
					sound_fx.play_sfx("buy")
				await _wait_sec(0.6)
		return

	if tile["type"] == "special_asset":
		var price: int = int(tile["price"])
		if int(p["cash"]) < price:
			hud.show_toast("💵 현금이 부족해요! (%d만 원 필요)" % price)
			await _wait_sec(0.55)
			return
		var accent := Color("#b88635") if tile["is_flagship"] else Color("#3c7f99")
		var m := hud.open_modal("특수 씨앗증서", "%s %s (%s)" % [tile["icon"], tile["name"], tile["country"]], accent, "game", false)
		m["body"].add_child(hud.make_info_box("내 현금: %d만 → 구입 후 %d만 원\n씨앗증서 가격: %d만 원 · 고정 통행료: %d만 원" % [int(p["cash"]), int(p["cash"]) - price, price, int(tile["toll"])]))
		m["body"].add_child(hud.make_info_box(tile["desc"], Color("#fcfaf6")))
		hud.add_modal_button("안 살래요", Color("#f3f0e8"), Color("#1f2b36"), func(): hud.close_modal(false))
		hud.add_modal_button("구입 · %d만" % price, Color("#235d52"), Color.WHITE, func(): hud.close_modal(true))
		var buy = await hud.modal_closed
		if _is_stale(sid):
			return
		if buy:
			var res := engine.buy_or_build(int(p["id"]), tile_idx, 0)
			if res["ok"]:
				_sync_all(tile_idx)
				fx_3d.spawn_build_dust(tpos)
				fx_3d.spawn_cash_float(tpos, -price)
				sound_fx.play_sfx("hotel" if tile["is_flagship"] else "buy")
				if tile["is_flagship"]:
					fx_3d.spawn_confetti_burst(tpos, 48)
				sound_fx.speak_korean("%s님 %s 씨앗증서를 구입했어요!" % [p["name"], tile["name"]])
				await _wait_sec(0.55)
		return

	# Regular city Buy / Upgrade modal!
	var grp: Dictionary = BoardData.COLOR_GROUPS[tile["group"]]
	var max_lvl := engine.get_max_buildable_level(int(p["id"]), tile_idx)
	var min_lvl := int(own["level"]) + 1 if is_upgrade else 0
	var min_cost := engine.get_build_cost(tile_idx, min_lvl)
	if int(p["cash"]) < min_cost:
		hud.show_toast("💵 현금이 부족해요! (최소 %d만 원 필요)" % min_cost)
		await _wait_sec(0.55)
		return

	var selected_lvl := min_lvl
	for l in range(max_lvl, min_lvl - 1, -1):
		if int(p["cash"]) >= engine.get_build_cost(tile_idx, l):
			selected_lvl = l
			break

	var m := hud.open_modal("%s · %s" % [grp["name"], "건물 추가" if is_upgrade else "씨앗증서 구입"], "%s (%s)" % [tile["name"], tile["country"]], grp["color"], "game", false)
	var preview_lbl := Label.new()
	preview_lbl.add_theme_font_size_override("font_size", 15)
	preview_lbl.add_theme_color_override("font_color", Color("#1e4e44"))
	var preview_box := PanelContainer.new()
	preview_box.add_theme_stylebox_override("panel", hud._make_box(Color("#eaf3ee"), Color("#bad6c7"), 14, 1, 14, 10, 0))
	preview_box.add_child(preview_lbl)
	m["body"].add_child(preview_box)

	var opt_grid := GridContainer.new()
	opt_grid.columns = 2
	opt_grid.add_theme_constant_override("h_separation", 8)
	opt_grid.add_theme_constant_override("v_separation", 8)
	m["body"].add_child(opt_grid)

	var names := ["대지만 구입", "별장 건설", "빌딩 건설", "호텔 건설"]
	var opt_btns: Array[Button] = []
	var state_holder := {"lvl": selected_lvl}

	hud.add_modal_button("안 지을래요", Color("#f3f0e8"), Color("#1f2b36"), func(): hud.close_modal(-1))
	var confirm_btn := hud.add_modal_button("확정", Color("#235d52"), Color.WHITE, func(): hud.close_modal(state_holder["lvl"]))

	var refresh_selection := func():
		var cur_l: int = int(state_holder["lvl"])
		var c := engine.get_build_cost(tile_idx, cur_l)
		preview_lbl.text = "보유 현금 %d만 → 구입 후 %d만 원" % [int(p["cash"]), int(p["cash"]) - c]
		confirm_btn.text = ("호텔 완성 · %d만" % c) if cur_l == 3 else ("확정 · %d만" % c)
		for b in opt_btns:
			var bl: int = int(b.get_meta("lvl"))
			var sel := (bl == cur_l)
			hud._style_button(b, Color("#235d52") if sel else Color.WHITE, Color.WHITE if sel else Color("#1f2b36"), 15, 13, 12, 10, Color.TRANSPARENT if sel else Color(0.11, 0.15, 0.20, 0.12))

	for l in range(min_lvl, max_lvl + 1):
		var cost := engine.get_build_cost(tile_idx, l)
		var toll: int = int(tile["tolls"][l])
		var ob := Button.new()
		ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ob.text = "%s\n%d만 원 (통행료 %d만)" % [names[l], cost, toll]
		ob.set_meta("lvl", l)
		ob.disabled = int(p["cash"]) < cost
		ob.pressed.connect(func():
			sound_fx.play_sfx("click")
			state_holder["lvl"] = l
			refresh_selection.call()
		)
		opt_grid.add_child(ob)
		opt_btns.append(ob)

	m["body"].add_child(hud.make_info_box(tile["desc"], Color("#f8fafc")))
	refresh_selection.call()

	var chosen = await hud.modal_closed
	if _is_stale(sid):
		return
	if typeof(chosen) == TYPE_INT and chosen >= 0:
		var res := engine.buy_or_build(int(p["id"]), tile_idx, int(chosen))
		if res["ok"]:
			_sync_all(tile_idx)
			fx_3d.spawn_build_dust(tpos)
			fx_3d.spawn_cash_float(tpos, -int(res["cost"]))
			if int(chosen) == 3:
				sound_fx.play_sfx("hotel")
				fx_3d.spawn_confetti_burst(tpos, 45)
				hud.show_splash("🏨 %s 호텔 완성!" % tile["name"], 1.2)
				sound_fx.speak_korean("멋져요! %s님 %s에 빨간 호텔을 완성했어요!" % [p["name"], tile["name"]])
			else:
				sound_fx.play_sfx("buy")
				sound_fx.speak_korean("%s님 %s 씨앗증서를 얻었어요!" % [p["name"], tile["name"]])
			await _wait_sec(0.55)

func _handle_golden_key(p: Dictionary, extra_turn: bool, sid: int) -> void:
	var card := engine.draw_golden_key()
	board_3d.bump_key_deck()
	sound_fx.play_sfx("key")
	sound_fx.speak_korean("황금열쇠! %s!" % card["title"])

	if engine.is_player_ai(p):
		hud.show_splash("🔑 %s: %s" % [p["name"], card["title"]], 1.15)
		await _wait_sec(1.0)
		if _is_stale(sid):
			return
	else:
		var m := hud.open_modal("오리지널 황금열쇠", "%s %s" % [card["icon"], card["title"]], Color("#b88635"), "game", false)
		m["body"].add_child(hud.make_info_box(card["desc"], Color("#faf4e4"), Color("#e5cf97")))
		hud.add_modal_button("확인", Color("#235d52"), Color.WHITE, func(): hud.close_modal(true))
		await hud.modal_closed
		if _is_stale(sid):
			return

	engine.add_log("🔑 %s님 황금열쇠: %s" % [p["name"], card["title"]], "info")
	var tpos := BoardData.get_tile_world_pos(int(p["pos"]))

	match card["kind"]:
		"keep":
			if card["item"] == "escape":
				p["escape_cards"] = int(p["escape_cards"]) + 1
			elif card["item"] == "pass":
				p["pass_cards"] = int(p["pass_cards"]) + 1
			sound_fx.play_sfx("coin")
		"gain":
			var amt: int = int(card["amount"])
			p["cash"] = int(p["cash"]) + amt
			sound_fx.play_sfx("coin")
			fx_3d.spawn_coin_burst(tpos, 18)
			fx_3d.spawn_cash_float(tpos, amt)
		"collect_all":
			var total := 0
			for other in engine.state["players"]:
				if int(other["id"]) == int(p["id"]) or other["bankrupt"]:
					continue
				var gift := mini(int(other["cash"]), int(card["amount"]))
				other["cash"] = int(other["cash"]) - gift
				p["cash"] = int(p["cash"]) + gift
				total += gift
			sound_fx.play_sfx("coin")
			if total > 0:
				fx_3d.spawn_coin_burst(tpos, 20)
				fx_3d.spawn_cash_float(tpos, total)
		"half_sale":
			var hs := engine.execute_half_sale(int(p["id"]))
			if hs["sold"]:
				sound_fx.play_sfx("pay")
				hud.show_splash("🏷️ 반액 대매출! %s (+%d만)" % [hs["tile_name"], int(hs["refund"])], 1.25)
				fx_3d.spawn_cash_float(BoardData.get_tile_world_pos(int(hs["tile_index"])), int(hs["refund"]))
			else:
				hud.show_toast("🏷️ 보유한 부동산이 없어 무사히 넘겼어요!")
		"building_tax":
			var tax := engine.calculate_building_tax(int(p["id"]), int(card["villa_fee"]), int(card["building_fee"]), int(card["hotel_fee"]))
			if int(tax["total"]) > 0:
				sound_fx.play_sfx("pay")
				hud.show_splash("%s %s %d만 원!" % [card["icon"], card["title"], int(tax["total"])], 1.1)
				var paid := await _pay_money_with_check(p, int(tax["total"]), -1, card["title"], sid)
				if _is_stale(sid):
					return
				if paid and not p["bankrupt"]:
					fx_3d.spawn_cash_float(tpos, -int(tax["total"]))
		"pay_bank":
			sound_fx.play_sfx("pay")
			var paid := await _pay_money_with_check(p, int(card["amount"]), -1, card["title"], sid)
			if _is_stale(sid):
				return
			if paid and not p["bankrupt"]:
				fx_3d.spawn_cash_float(tpos, -int(card["amount"]))
		"go_island":
			p["pos"] = 10
			p["island_turns"] = 3
			sound_fx.play_sfx("island")
			_sync_all()
			await _wait_sec(0.7)
			busy = false
			_finish_turn(false, sid)
			return
		"move_rel":
			_sync_all()
			await _move_player_steps(p, int(card["steps"]), extra_turn, sid)
			return
		"move_to":
			var target: int = int(card["target"])
			var info := engine.compute_teleport_path(int(p["pos"]), target, bool(card["collect_salary"]))
			var got_sal: bool = info["passed_start"] or (target == 0 and bool(card["collect_salary"]))
			if got_sal:
				p["cash"] = int(p["cash"]) + BoardData.START_SALARY
				p["laps"] = int(p["laps"]) + 1
				sound_fx.play_sfx("coin")
				fx_3d.spawn_coin_burst(BoardData.get_tile_world_pos(0))
				fx_3d.spawn_cash_float(BoardData.get_tile_world_pos(0), BoardData.START_SALARY)
			p["pos"] = target
			await board_3d.animate_pawn_rocket(engine, int(p["id"]), target)
			if _is_stale(sid):
				return
			_sync_all()
			await _resolve_landing(p, target, extra_turn, sid, got_sal)
			return

	_sync_all()
	await _wait_sec(0.55)
	if _is_stale(sid):
		return
	busy = false
	_finish_turn(false if p["bankrupt"] else extra_turn, sid)

func _pay_money_with_check(p: Dictionary, amount: int, creditor_id: int, reason: String, sid: int) -> bool:
	if int(p["cash"]) >= amount:
		p["cash"] = int(p["cash"]) - amount
		if creditor_id >= 0 and creditor_id != int(p["id"]) and not engine.state["players"][creditor_id]["bankrupt"]:
			engine.state["players"][creditor_id]["cash"] = int(engine.state["players"][creditor_id]["cash"]) + amount
		_sync_all()
		return true

	if engine.get_max_recoverable_cash(int(p["id"])) < amount:
		sound_fx.play_sfx("island")
		hud.show_splash("💥 %s님 파산!" % p["name"], 1.3)
		sound_fx.speak_korean("아쉽지만 %s님이 파산했어요!" % p["name"])
		engine.declare_bankruptcy(int(p["id"]), creditor_id)
		_sync_all()
		await _wait_sec(0.9)
		return false

	if engine.is_player_ai(p):
		for idx in engine.choose_ai_tiles_to_sell(int(p["id"]), amount - int(p["cash"])):
			engine.sell_tile(int(p["id"]), idx)
		p["cash"] = int(p["cash"]) - amount
		if creditor_id >= 0 and creditor_id != int(p["id"]):
			engine.state["players"][creditor_id]["cash"] = int(engine.state["players"][creditor_id]["cash"]) + amount
		_sync_all()
		await _wait_sec(0.45)
		return true

	while int(p["cash"]) < amount:
		var owned := engine.get_player_owned_tiles(int(p["id"]))
		if owned.is_empty():
			break
		var m := hud.open_modal("은행 긴급 매각 (반액 50%)", "%s %d만 원 필요 (부족 %d만)" % [reason, amount, amount - int(p["cash"])], Color("#b84b4b"), "game", false)
		m["body"].add_child(hud.make_info_box("건물만 반값에 팔아 땅을 지키거나, 도시 증서 전체를 반값에 매각하세요!"))
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(0, 210)
		var sv := VBoxContainer.new()
		sv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sv.add_theme_constant_override("separation", 6)
		scroll.add_child(sv)
		for idx in owned:
			var t: Dictionary = BoardData.get_tiles()[idx]
			var row := HBoxContainer.new()
			var rl := Label.new()
			rl.text = "%s (Lv.%d)" % [t["name"], int(engine.state["ownership"][idx]["level"])]
			rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			rl.add_theme_font_size_override("font_size", 15)
			rl.add_theme_color_override("font_color", Color("#1f2b36"))
			row.add_child(rl)
			var bval := engine.get_buildings_only_sell_value(idx)
			if bval > 0:
				var bb := Button.new()
				bb.text = "건물 +%d만" % bval
				hud._style_button(bb, Color("#b88635"), Color.WHITE, 13, 9, 10, 6)
				bb.pressed.connect(func(): hud.close_modal(["b", idx]))
				row.add_child(bb)
			var fval := engine.get_tile_sell_value(idx)
			var fb := Button.new()
			fb.text = "증서 +%d만" % fval
			hud._style_button(fb, Color("#b84b4b"), Color.WHITE, 13, 9, 10, 6)
			fb.pressed.connect(func(): hud.close_modal(["all", idx]))
			row.add_child(fb)
			sv.add_child(row)
		m["body"].add_child(scroll)
		var act = await hud.modal_closed
		if _is_stale(sid):
			return false
		if act is Array and act.size() == 2:
			sound_fx.play_sfx("coin")
			if act[0] == "b":
				engine.sell_buildings_only(int(p["id"]), int(act[1]))
			else:
				engine.sell_tile(int(p["id"]), int(act[1]))
			_sync_all()
		else:
			break

	if int(p["cash"]) >= amount:
		p["cash"] = int(p["cash"]) - amount
		if creditor_id >= 0 and creditor_id != int(p["id"]):
			engine.state["players"][creditor_id]["cash"] = int(engine.state["players"][creditor_id]["cash"]) + amount
		_sync_all()
		return true

	sound_fx.play_sfx("island")
	hud.show_splash("💥 %s님 파산!" % p["name"], 1.3)
	engine.declare_bankruptcy(int(p["id"]), creditor_id)
	_sync_all()
	await _wait_sec(0.85)
	return false

func _finish_turn(extra_turn: bool, sid: int) -> void:
	if _is_stale(sid):
		return
	if not engine.state["winner"].is_empty():
		_show_victory_modal(sid)
		return
	var surv := engine.check_survivor_victory()
	if not surv.is_empty():
		engine.state["winner"] = surv
		engine.state["phase"] = "gameover"
		_show_victory_modal(sid)
		return

	var p := engine.get_current_player()
	if extra_turn and not p["bankrupt"] and int(p["island_turns"]) == 0 and not p["space_ready"]:
		engine.state["phase"] = "ready"
		_sync_all()
		engine.save_to_disk()
		if engine.is_player_ai(p):
			await _wait_sec(0.65)
			if not _is_stale(sid) and str(engine.state["phase"]) == "ready" and not busy:
				_execute_dice_roll(false, sid)
		else:
			hud.show_toast("✨ %s님 더블! 주사위를 한 번 더 굴리세요!" % p["name"])
		return

	var adv := engine.advance_turn()
	_sync_all()
	engine.save_to_disk()
	if adv["gameover"]:
		_show_victory_modal(sid)
		return
	_schedule_turn_start(sid)

func _show_victory_modal(sid: int) -> void:
	if _is_stale(sid):
		return
	engine.clear_saved_game()
	engine.state["phase"] = "gameover"
	_sync_all()
	var win: Dictionary = engine.state["winner"]
	var wp: Dictionary = engine.state["players"][int(win["player_id"])]
	sound_fx.play_sfx("win")
	fx_3d.spawn_confetti_burst(Vector3.ZERO, 90)
	sound_fx.speak_korean("축하합니다! %s님이 부루마불 세계여행에서 우승했어요!" % wp["name"])

	var m := hud.open_modal(str(win["reason_text"]), "🏆 %s %s 우승!" % [wp["emoji"], wp["name"]], Color("#b88635"), "game", false)
	var medals := ["1위", "2위", "3위", "4위"]
	var ranks := engine.get_player_rankings()
	for i in range(ranks.size()):
		var r: Dictionary = ranks[i]
		var txt := "%s  %s %s — %s (증서 %d장 · 호텔 %d채)" % [medals[i], r["emoji"], r["name"], "파산" if r["bankrupt"] else ("총 %d만 원" % int(r["net_worth"])), int(r["tile_count"]), int(r["hotels"])]
		m["body"].add_child(hud.make_info_box(txt, Color("#faf4e4") if i == 0 else Color("#f3f0e8"), Color("#e5cf97") if i == 0 else Color(0.11, 0.15, 0.20, 0.10)))
	hud.add_modal_button("로비로", Color("#f3f0e8"), Color("#1f2b36"), func(): hud.close_modal("lobby"))
	hud.add_modal_button("다시 하기", Color("#235d52"), Color.WHITE, func(): hud.close_modal("rematch"))
	var act = await hud.modal_closed
	if _is_stale(sid):
		return
	if act == "rematch":
		_on_start_game({"mode": engine.state["mode"], "players": engine.state["players"]})
	else:
		_on_return_lobby()

# ================= 3D TILE CLICK / WALLET / RULES =================
func _on_board_tile_clicked(tile_idx: int) -> void:
	var p := engine.get_current_player()
	if str(engine.state["phase"]) == "space_select" and not busy and not engine.is_player_ai(p):
		if tile_idx == 30:
			hud.show_toast("🚀 현재 우주여행 칸이에요! 다른 칸을 선택하세요.")
			return
		sound_fx.play_sfx("click")
		_launch_space_rocket(p, tile_idx, game_session_id)
		return

	if busy or not hud.modal_kind.is_empty():
		return
	sound_fx.play_sfx("click")
	_open_tile_inspector(tile_idx)

func _open_tile_inspector(tile_idx: int) -> void:
	var tile: Dictionary = BoardData.get_tiles()[tile_idx]
	var own: Dictionary = engine.state["ownership"][tile_idx]
	var oid: int = int(own["owner_id"])
	var owner_str := "미소유 (은행)"
	if oid >= 0:
		var ow: Dictionary = engine.state["players"][oid]
		owner_str = "%s %s" % [ow["emoji"], ow["name"]]

	if tile["type"] == "city":
		var grp: Dictionary = BoardData.COLOR_GROUPS[tile["group"]]
		var m := hud.open_modal("%s · 씨앗증서" % grp["name"], "%s (%s)" % [tile["name"], tile["country"]], grp["color"], "info", true)
		if m.is_empty():
			return
		var tolls: Array = tile["tolls"]
		var b: Dictionary = tile["build"]
		var txt := "주인: %s   |   땅값: %d만 원\n\n· 대지 통행료: %d만 원\n· 별장 (+%d만): %d만 원\n· 빌딩 (+%d만): %d만 원\n· 호텔 (+%d만): %d만 원" % [
			owner_str, int(tile["price"]),
			int(tolls[0]), int(b["villa"]), int(tolls[1]),
			int(b["building"]), int(tolls[2]), int(b["hotel"]), int(tolls[3])
		]
		m["body"].add_child(hud.make_info_box(txt))
		m["body"].add_child(hud.make_info_box(tile["desc"], Color("#fcfaf6")))
		hud.add_modal_button("닫기", Color("#2c3c4c"), Color.WHITE, func(): hud.close_modal(null))
	elif tile["type"] == "special_asset":
		var accent := Color("#b88635") if tile["is_flagship"] else Color("#3c7f99")
		var m := hud.open_modal("특수 씨앗증서", "%s %s" % [tile["icon"], tile["name"]], accent, "info", true)
		if m.is_empty():
			return
		m["body"].add_child(hud.make_info_box("주인: %s\n구입가: %d만 원 · 통행료: %d만 원\n\n%s" % [owner_str, int(tile["price"]), int(tile["toll"]), tile["desc"]]))
		hud.add_modal_button("닫기", Color("#2c3c4c"), Color.WHITE, func(): hud.close_modal(null))
	else:
		var m := hud.open_modal("특수 칸 안내", "%s %s" % [tile["icon"], tile["name"]], Color("#235d52"), "info", true)
		if m.is_empty():
			return
		m["body"].add_child(hud.make_info_box(tile["desc"]))
		hud.add_modal_button("확인", Color("#2c3c4c"), Color.WHITE, func(): hud.close_modal(null))

func _on_wallet_requested(player_id: int) -> void:
	if busy or hud.modal_kind == "game":
		return
	sound_fx.play_sfx("click")
	var pid := int(engine.state["turn_index"]) if player_id < 0 else player_id
	var p: Dictionary = engine.state["players"][pid]
	var prop_val := engine.get_player_property_value(pid)
	var owned := engine.get_player_owned_tiles(pid)
	var m := hud.open_modal("오리지널 부루마불 지갑 · 씨앗증서함", "%s %s님의 재산" % [p["emoji"], p["name"]], Color.html(str(p["color_hex"])), "info", true)
	if m.is_empty():
		return
	m["body"].add_child(hud.make_info_box("현금 %d만 + 부동산 %d만 = 총자산 %d만 원\n🎫 우대권 %d장 · 🗝️ 무인도 탈출권 %d장" % [int(p["cash"]), prop_val, int(p["cash"]) + prop_val, int(p["pass_cards"]), int(p["escape_cards"])]))

	# Paper banknote breakdown
	var notes := engine.get_banknote_breakdown(int(p["cash"]))
	var note_parts: PackedStringArray = []
	for n in notes:
		note_parts.append("💵 %s ×%d" % [n["label"], int(n["count"])])
	var note_txt := "보유 현금 0원" if note_parts.is_empty() else "  ".join(note_parts)
	m["body"].add_child(hud.make_info_box(note_txt, Color("#faf4e4"), Color("#e5cf97")))

	# Owned deeds list
	if owned.is_empty():
		m["body"].add_child(hud.make_info_box("아직 보유한 씨앗증서가 없어요.", Color("#fcfaf6")))
	else:
		var lines: PackedStringArray = []
		var lvl_icons := ["대지", "별장", "빌딩", "호텔"]
		for idx in owned:
			var t: Dictionary = BoardData.get_tiles()[idx]
			var lv: int = int(engine.state["ownership"][idx]["level"])
			lines.append("[%s] %s — 통행료 %d만 원" % [lvl_icons[lv], t["name"], engine.get_tile_toll(idx)])
		m["body"].add_child(hud.make_info_box("보유 씨앗증서 (%d장)\n" % owned.size() + "\n".join(lines)))

	hud.add_modal_button("닫기", Color("#2c3c4c"), Color.WHITE, func(): hud.close_modal(null))

func _open_rules_modal() -> void:
	if not _in_lobby and (busy or hud.modal_kind == "game"):
		return
	sound_fx.play_sfx("click")
	var m := hud.open_modal("씨앗사 정통 오리지널 부루마불", "정통 3D 부루마불 규칙", Color("#235d52"), "info", true)
	if m.is_empty():
		return
	m["body"].add_child(hud.make_info_box("1. 3D 물리 주사위 & 더블\n두 주사위가 같은 숫자면 한 번 더 굴려요. 3연속 더블은 무인도로 이동합니다."))
	m["body"].add_child(hud.make_info_box("2. 3D 별장 · 빌딩 · 호텔\n첫 바퀴는 빌딩까지, 한 바퀴 돌거나 내 땅에 다시 도착하면 호텔까지 건설할 수 있어요."))
	m["body"].add_child(hud.make_info_box("3. 정통 황금열쇠 24장 & 은행 반액 매각\n우대권·무인도 탈출권·반액 대매출·정기종합소득세·제주/부산/서울 관광여행 완비! 현금이 부족하면 건물만 반값에 팔거나 증서를 반액 매각할 수 있어요."))
	hud.add_modal_button("확인", Color("#235d52"), Color.WHITE, func(): hud.close_modal(null))
