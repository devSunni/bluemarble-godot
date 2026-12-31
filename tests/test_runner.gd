extends SceneTree

var failures := 0

func _assert(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("[FAIL] " + msg)

var _done := false

func _initialize() -> void:
	print("=== Blue Marble 3D (Godot 4) Headless Verification ===")
	_test_board_data()
	_test_engine_rules()
	_test_split_sale_invariant()
	_test_100_game_monte_carlo()

func _process(_delta: float) -> bool:
	if _done:
		return true
	_done = true
	_test_main_scene_smoke()
	if failures == 0:
		print("[ALL PASS] 100% of Godot 4 tests & 100-game simulation passed!")
		quit(0)
	else:
		printerr("[FAILED] %d assertion(s) failed." % failures)
		quit(1)
	return true

func _test_board_data() -> void:
	var tiles := BoardData.get_tiles()
	_assert(tiles.size() == 40, "Expected 40 tiles, got %d" % tiles.size())
	_assert(tiles[0]["type"] == "start", "Tile 0 must be start")
	_assert(tiles[10]["type"] == "island", "Tile 10 must be island")
	_assert(tiles[20]["type"] == "welfare_receive", "Tile 20 must be welfare_receive")
	_assert(tiles[30]["type"] == "space", "Tile 30 must be space")
	_assert(tiles[38]["type"] == "welfare_pay", "Tile 38 must be welfare_pay")
	_assert(tiles[39]["name"] == "서울" and int(tiles[39]["price"]) == 100 and int(tiles[39]["toll"]) == 200, "Tile 39 Seoul spec")
	_assert(BoardData.GOLDEN_KEYS.size() == 24, "Expected 24 golden keys")
	_assert(BoardData.CHARACTERS.size() == 6, "Expected 6 characters")
	# Verify 3D perimeter positions are unique
	var pos_keys := {}
	for t in tiles:
		var wp: Vector3 = t["world_pos"]
		var k := "%.2f,%.2f" % [wp.x, wp.z]
		_assert(not pos_keys.has(k), "Duplicate 3D tile pos: %s" % k)
		pos_keys[k] = true
	print("✔ BoardData 40 tiles & 3D coordinates OK")

func _test_engine_rules() -> void:
	var eng := GameEngine.new(42)
	eng.create_game({"mode": "classic"})
	_assert(eng.get_tile_sell_value(0) == 0, "Unowned corner sell value must be 0")
	_assert(eng.get_tile_sell_value(1) == 0, "Unowned city sell value must be 0")

	_assert(eng.get_max_buildable_level(0, 1) == 2, "Lap 0 max build is 2 (building)")
	var r1 := eng.buy_or_build(0, 1, 2)
	_assert(r1["ok"], "Buy Taipei + building")
	_assert(eng.get_tile_toll(1) == 9, "Taipei building toll = 9")

	var r2 := eng.buy_or_build(0, 1, 3)
	_assert(r2["ok"], "Upgrade Taipei to hotel on revisit")
	_assert(eng.get_tile_toll(1) == 25, "Taipei hotel toll = 25")

	# AI must not attempt buying already-owned special_asset
	_assert(eng.buy_or_build(0, 5, 0)["ok"], "Buy Jeju")
	_assert(eng.choose_ai_build_level(0, 5) == -1, "AI returns -1 on own special_asset")
	_assert(eng.choose_ai_build_level(1, 5) == -1, "AI returns -1 on opponent special_asset")

	# Cumulative building tax & half-sale
	eng.state["players"][0]["cash"] = 500
	eng.state["players"][0]["laps"] = 1
	_assert(eng.buy_or_build(0, 33, 3)["ok"], "Buy Paris hotel")
	var tax := eng.calculate_building_tax(0, 3, 10, 15)
	_assert(tax["villas"] == 2 and tax["buildings"] == 2 and tax["hotels"] == 2 and tax["total"] == 56, "Cumulative tax check")

	var hs := eng.execute_half_sale(0)
	_assert(hs["sold"] and hs["tile_index"] == 33, "Half sale sells most expensive (Paris)")
	_assert(int(eng.state["ownership"][33]["owner_id"]) == -1, "Paris returned to bank")

	# Banknote breakdown sum
	var notes := eng.get_banknote_breakdown(287)
	var s := 0
	for n in notes:
		s += int(n["value"]) * int(n["count"])
	_assert(s == 287, "Banknote sum matches 287")
	print("✔ GameEngine classic rules OK")

func _test_split_sale_invariant() -> void:
	var tiles := BoardData.get_tiles()
	var checked := 0
	for t in tiles:
		if t["type"] != "city":
			continue
		var idx: int = int(t["index"])
		for lvl in [1, 2, 3]:
			var eng := GameEngine.new(100 + idx)
			eng.create_game({"mode": "classic"})
			eng.state["players"][0]["cash"] = 1000
			eng.state["players"][0]["laps"] = 1
			_assert(eng.buy_or_build(0, idx, lvl)["ok"], "Buy city %d lvl %d" % [idx, lvl])
			var full_val := eng.get_tile_sell_value(idx)
			var rb := eng.sell_buildings_only(0, idx)
			var rl := eng.sell_tile(0, idx)
			_assert(rb["ok"] and rl["ok"] and (int(rb["refund"]) + int(rl["refund"]) == full_val), "Split sale invariant failed on %s lv%d" % [t["name"], lvl])
			checked += 1
	print("✔ Exact split-sale invariant OK (%d/69 combinations)" % checked)

func _test_100_game_monte_carlo() -> void:
	var completed := 0
	for g in range(100):
		var eng := GameEngine.new(1000 + g)
		var mode := "classic" if g < 50 else "turns25"
		eng.create_game({"mode": mode})
		var steps := 0
		while str(eng.state["phase"]) != "gameover" and steps < 600:
			steps += 1
			var p := eng.get_current_player()
			var pid: int = int(p["id"])
			if p["bankrupt"]:
				eng.advance_turn()
				continue
			if p["space_ready"]:
				p["space_ready"] = false
				var tgt := eng.choose_ai_space_target(pid)
				p["pos"] = tgt
			else:
				var dr := eng.roll_random_dice()
				if int(p["island_turns"]) > 0:
					if dr["is_double"]:
						p["island_turns"] = 0
					else:
						p["island_turns"] = int(p["island_turns"]) - 1
						eng.advance_turn()
						continue
				var mp := eng.compute_move_path(int(p["pos"]), int(dr["sum"]))
				if mp["passed_start"]:
					p["cash"] = int(p["cash"]) + BoardData.START_SALARY
					p["laps"] = int(p["laps"]) + 1
				p["pos"] = int(mp["destination"])

			var pos: int = int(p["pos"])
			var tile: Dictionary = BoardData.get_tiles()[pos]
			var own: Dictionary = eng.state["ownership"][pos]
			if tile["type"] == "island":
				p["island_turns"] = 3
			elif tile["type"] == "space":
				p["space_ready"] = true
			elif tile["type"] == "welfare_pay":
				if int(p["cash"]) >= BoardData.WELFARE_FEE:
					p["cash"] = int(p["cash"]) - BoardData.WELFARE_FEE
					eng.state["welfare_fund"] = int(eng.state["welfare_fund"]) + BoardData.WELFARE_FEE
			elif tile["type"] == "welfare_receive":
				p["cash"] = int(p["cash"]) + int(eng.state["welfare_fund"])
				eng.state["welfare_fund"] = 0
			elif tile["type"] == "city" or tile["type"] == "special_asset":
				var oid: int = int(own["owner_id"])
				if oid < 0 or oid == pid:
					var lvl := eng.choose_ai_build_level(pid, pos)
					if lvl >= 0:
						eng.buy_or_build(pid, pos, lvl)
				else:
					var toll := eng.get_tile_toll(pos)
					if int(p["cash"]) < toll:
						if eng.get_max_recoverable_cash(pid) < toll:
							eng.declare_bankruptcy(pid, oid)
						else:
							for sidx in eng.choose_ai_tiles_to_sell(pid, toll - int(p["cash"])):
								eng.sell_tile(pid, sidx)
							p["cash"] = int(p["cash"]) - toll
							eng.state["players"][oid]["cash"] = int(eng.state["players"][oid]["cash"]) + toll
					else:
						p["cash"] = int(p["cash"]) - toll
						eng.state["players"][oid]["cash"] = int(eng.state["players"][oid]["cash"]) + toll

			# Invariant check
			for pl in eng.state["players"]:
				_assert(int(pl["cash"]) >= 0, "Negative cash detected in game %d" % g)
			eng.advance_turn()

		if str(eng.state["phase"]) == "gameover":
			completed += 1
	_assert(completed == 100, "Expected 100/100 completed games, got %d" % completed)
	print("✔ 100-game headless Monte Carlo OK (%d/100 completed, 0 violations)" % completed)

func _test_main_scene_smoke() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	_assert(packed != null, "Failed to load res://scenes/main.tscn")
	var inst := packed.instantiate()
	root.add_child(inst)
	_assert(inst.board_3d != null and inst.board_3d.tile_nodes.size() == 40, "Board3D must have 40 3D tiles")
	_assert(inst.dice_3d != null and inst.dice_3d.dice_bodies.size() == 2, "Dice3D must have 2 RigidBody3D dice")
	_assert(inst.hud != null, "UiHud initialized")
	inst.queue_free()
	print("✔ Main 3D scene instantiation smoke test OK")
