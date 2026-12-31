class_name GameEngine
extends RefCounted

const SAVE_PATH := "user://bluemarble_classic_save_v1.json"

var state: Dictionary = {}
var rng := RandomNumberGenerator.new()

func _init(seed_val: int = -1) -> void:
	if seed_val >= 0:
		rng.seed = seed_val
	else:
		rng.randomize()

func create_game(config: Dictionary = {}) -> Dictionary:
	var mode: String = "turns25" if config.get("mode", "classic") == "turns25" else "classic"
	var max_turns: int = int(config.get("max_turns", BoardData.DEFAULT_TURN_LIMIT)) if mode == "turns25" else 0
	var raw_players: Array = config.get("players", [])
	if raw_players.size() < 2:
		raw_players = [
			{"name": "모찌", "char_id": "mochi", "type": "human"},
			{"name": "하치", "char_id": "hachi", "type": "ai_normal"},
			{"name": "우사", "char_id": "usa", "type": "ai_easy"},
			{"name": "몽이", "char_id": "mong", "type": "ai_normal"},
		]

	var players: Array = []
	for i in range(mini(4, raw_players.size())):
		var rp: Dictionary = raw_players[i]
		var char_def: Dictionary = BoardData.get_character(str(rp.get("char_id", BoardData.CHARACTERS[i]["id"])))
		var pname: String = str(rp.get("name", char_def["name"])).strip_edges()
		if pname.is_empty():
			pname = char_def["name"]
		if pname.length() > 10:
			pname = pname.substr(0, 10)
		players.append({
			"id": i,
			"name": pname,
			"char_id": char_def["id"],
			"emoji": char_def["emoji"],
			"color_hex": char_def["color"].to_html(false),
			"light_hex": char_def["light"].to_html(false),
			"dark_hex": char_def["dark"].to_html(false),
			"type": str(rp.get("type", "human" if i == 0 else "ai_normal")),
			"cash": BoardData.STARTING_CASH,
			"pos": 0,
			"laps": 0,
			"bankrupt": false,
			"island_turns": 0,
			"space_ready": false,
			"space_fee_paid": false,
			"escape_cards": 0,
			"pass_cards": 0,
			"double_streak": 0,
			"stats": {"rolls": 0, "doubles": 0, "hotels": 0, "tolls_earned": 0},
		})

	var ownership: Array = []
	for _i in range(40):
		ownership.append({"owner_id": -1, "level": 0})

	state = {
		"version": 1,
		"mode": mode,
		"max_turns": max_turns, # 0 means endless classic
		"round": 1,
		"turn_index": 0,
		"phase": "ready", # ready | rolling | moving | action | space_select | gameover
		"welfare_fund": 0,
		"last_dice": [1, 1],
		"last_was_double": false,
		"players": players,
		"ownership": ownership,
		"key_deck": _shuffled_key_ids(),
		"winner": {},
		"logs": [{"text": "🌍 오리지널 부루마불 3D 세계여행을 시작합니다!", "tone": "info"}],
	}
	return state

func _shuffled_key_ids() -> Array:
	var ids: Array = []
	for k in BoardData.GOLDEN_KEYS:
		ids.append(k["id"])
	for i in range(ids.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = ids[i]
		ids[i] = ids[j]
		ids[j] = tmp
	return ids

func is_player_ai(player: Dictionary) -> bool:
	var t := str(player.get("type", "human"))
	return t == "ai_easy" or t == "ai_normal"

func get_current_player() -> Dictionary:
	return state["players"][int(state["turn_index"])]

func get_active_players() -> Array:
	var res: Array = []
	for p in state["players"]:
		if not p["bankrupt"]:
			res.append(p)
	return res

func get_tile_invested_value(tile_index: int) -> int:
	var tiles := BoardData.get_tiles()
	if tile_index < 0 or tile_index >= tiles.size():
		return 0
	var own: Dictionary = state["ownership"][tile_index]
	if int(own["owner_id"]) < 0:
		return 0
	var tile: Dictionary = tiles[tile_index]
	if tile["type"] == "special_asset":
		return int(tile["price"])
	if tile["type"] != "city":
		return 0
	var total: int = int(tile["price"])
	var lvl: int = int(own["level"])
	if lvl >= 1:
		total += int(tile["build"]["villa"])
	if lvl >= 2:
		total += int(tile["build"]["building"])
	if lvl >= 3:
		total += int(tile["build"]["hotel"])
	return total

func get_tile_sell_value(tile_index: int) -> int:
	var invested := get_tile_invested_value(tile_index)
	if invested <= 0:
		return 0
	return maxi(1, int(floor(float(invested) * BoardData.SELL_RATE)))

func get_buildings_only_sell_value(tile_index: int) -> int:
	var tiles := BoardData.get_tiles()
	var tile: Dictionary = tiles[tile_index]
	var own: Dictionary = state["ownership"][tile_index]
	if tile["type"] != "city" or int(own["owner_id"]) < 0 or int(own["level"]) <= 0:
		return 0
	var full_val := get_tile_sell_value(tile_index)
	var land_only := maxi(1, int(floor(float(int(tile["price"])) * BoardData.SELL_RATE)))
	return maxi(1, full_val - land_only)

func get_build_cost(tile_index: int, target_level: int) -> int:
	var tiles := BoardData.get_tiles()
	var tile: Dictionary = tiles[tile_index]
	if tile["type"] != "city":
		return 0
	var own: Dictionary = state["ownership"][tile_index]
	var cur_lvl: int = -1 if int(own["owner_id"]) < 0 else int(own["level"])
	if target_level <= cur_lvl:
		return 0
	var cost := 0
	if cur_lvl < 0 and target_level >= 0:
		cost += int(tile["price"])
	if cur_lvl < 1 and target_level >= 1:
		cost += int(tile["build"]["villa"])
	if cur_lvl < 2 and target_level >= 2:
		cost += int(tile["build"]["building"])
	if cur_lvl < 3 and target_level >= 3:
		cost += int(tile["build"]["hotel"])
	return cost

func get_max_buildable_level(player_id: int, tile_index: int) -> int:
	var tile: Dictionary = BoardData.get_tiles()[tile_index]
	if tile["type"] != "city":
		return 0
	var player: Dictionary = state["players"][player_id]
	var own: Dictionary = state["ownership"][tile_index]
	if int(own["owner_id"]) < 0:
		return 3 if int(player["laps"]) >= 1 else 2
	if int(own["owner_id"]) == player_id:
		return 3
	return 0

func get_tile_toll(tile_index: int) -> int:
	var tile: Dictionary = BoardData.get_tiles()[tile_index]
	var own: Dictionary = state["ownership"][tile_index]
	if int(own["owner_id"]) < 0:
		return 0
	if tile["type"] == "special_asset":
		return int(tile["toll"])
	if tile["type"] == "city":
		var lvl := clampi(int(own["level"]), 0, 3)
		return int(tile["tolls"][lvl])
	return 0

func get_player_owned_tiles(player_id: int) -> Array[int]:
	var list: Array[int] = []
	for i in range(40):
		if int(state["ownership"][i]["owner_id"]) == player_id:
			list.append(i)
	return list

func get_player_property_value(player_id: int) -> int:
	var total := 0
	for i in range(40):
		if int(state["ownership"][i]["owner_id"]) == player_id:
			total += get_tile_invested_value(i)
	return total

func get_player_net_worth(player_id: int) -> int:
	var p: Dictionary = state["players"][player_id]
	if p["bankrupt"]:
		return 0
	return int(p["cash"]) + get_player_property_value(player_id)

func get_player_rankings() -> Array:
	var list: Array = []
	for p in state["players"]:
		var pid: int = int(p["id"])
		var owned := get_player_owned_tiles(pid)
		var hotels := 0
		for idx in owned:
			if int(state["ownership"][idx]["level"]) == 3:
				hotels += 1
		list.append({
			"player_id": pid,
			"name": p["name"],
			"emoji": p["emoji"],
			"bankrupt": p["bankrupt"],
			"cash": int(p["cash"]),
			"net_worth": get_player_net_worth(pid),
			"tile_count": owned.size(),
			"hotels": hotels,
		})
	list.sort_custom(func(a, b):
		if a["bankrupt"] != b["bankrupt"]:
			return not a["bankrupt"]
		if a["net_worth"] != b["net_worth"]:
			return a["net_worth"] > b["net_worth"]
		if a["cash"] != b["cash"]:
			return a["cash"] > b["cash"]
		return a["tile_count"] > b["tile_count"]
	)
	return list

func get_banknote_breakdown(cash: int) -> Array:
	var rem := maxi(0, cash)
	var result: Array = []
	for note in BoardData.BANKNOTES:
		var v: int = int(note["value"])
		var cnt: int = rem / v
		if cnt > 0:
			var item: Dictionary = note.duplicate()
			item["count"] = cnt
			result.append(item)
			rem -= cnt * v
	return result

func add_log(text: String, tone: String = "info") -> void:
	var logs: Array = state["logs"]
	logs.push_front({"text": text, "tone": tone})
	if logs.size() > 35:
		logs.resize(35)

func apply_dice_roll(d1: int, d2: int) -> Dictionary:
	var p := get_current_player()
	var sum := d1 + d2
	var is_double := (d1 == d2)
	state["last_dice"] = [d1, d2]
	state["last_was_double"] = is_double
	p["stats"]["rolls"] = int(p["stats"]["rolls"]) + 1
	if is_double:
		p["stats"]["doubles"] = int(p["stats"]["doubles"]) + 1
	return {"d1": d1, "d2": d2, "sum": sum, "is_double": is_double}

func roll_random_dice() -> Dictionary:
	return apply_dice_roll(rng.randi_range(1, 6), rng.randi_range(1, 6))

func compute_move_path(from_pos: int, steps: int) -> Dictionary:
	var path: Array[int] = []
	var cur := from_pos
	var passed_start := false
	var dir := 1 if steps >= 0 else -1
	for _i in range(absi(steps)):
		var nxt := (cur + dir + 40) % 40
		if dir > 0 and nxt == 0:
			passed_start = true
		path.append(nxt)
		cur = nxt
	return {"path": path, "destination": cur, "passed_start": passed_start}

func compute_teleport_path(from_pos: int, target_pos: int, allow_salary: bool) -> Dictionary:
	var steps := (target_pos - from_pos + 40) % 40
	var passed_start := allow_salary and (steps > 0 and (from_pos + steps >= 40))
	return {"destination": target_pos, "passed_start": passed_start}

func draw_golden_key() -> Dictionary:
	var deck: Array = state["key_deck"]
	if deck.is_empty():
		deck = _shuffled_key_ids()
		state["key_deck"] = deck
	var kid: String = str(deck.pop_front())
	for k in BoardData.GOLDEN_KEYS:
		if k["id"] == kid:
			return k
	return BoardData.GOLDEN_KEYS[0]

func buy_or_build(player_id: int, tile_index: int, target_level: int) -> Dictionary:
	var tile: Dictionary = BoardData.get_tiles()[tile_index]
	var p: Dictionary = state["players"][player_id]
	var own: Dictionary = state["ownership"][tile_index]
	if p["bankrupt"]:
		return {"ok": false, "error": "bankrupt"}

	if tile["type"] == "special_asset":
		if int(own["owner_id"]) >= 0:
			return {"ok": false, "error": "already_owned"}
		var price: int = int(tile["price"])
		if int(p["cash"]) < price:
			return {"ok": false, "error": "insufficient_cash"}
		p["cash"] = int(p["cash"]) - price
		own["owner_id"] = player_id
		own["level"] = 0
		add_log("%s %s님, %s 씨앗증서 구입 (-%d만)" % [p["emoji"], p["name"], tile["name"], price], "buy")
		return {"ok": true, "cost": price, "level": 0}

	if tile["type"] != "city":
		return {"ok": false, "error": "not_buyable"}
	if int(own["owner_id"]) >= 0 and int(own["owner_id"]) != player_id:
		return {"ok": false, "error": "owned_by_other"}

	var max_lvl := get_max_buildable_level(player_id, tile_index)
	var lvl := clampi(target_level, 0, max_lvl)
	var cost := get_build_cost(tile_index, lvl)
	if cost <= 0:
		return {"ok": false, "error": "nothing_to_build"}
	if int(p["cash"]) < cost:
		return {"ok": false, "error": "insufficient_cash"}

	p["cash"] = int(p["cash"]) - cost
	var was_hotel: bool = int(own["level"]) == 3
	own["owner_id"] = player_id
	own["level"] = lvl
	if lvl == 3 and not was_hotel:
		p["stats"]["hotels"] = int(p["stats"]["hotels"]) + 1

	var labels := ["대지 구입", "별장 건설", "빌딩 건설", "호텔 건설!"]
	add_log("%s %s님, %s %s (-%d만)" % [p["emoji"], p["name"], tile["name"], labels[lvl], cost], "hotel" if lvl == 3 else "buy")
	return {"ok": true, "cost": cost, "level": lvl}

func sell_buildings_only(player_id: int, tile_index: int) -> Dictionary:
	var own: Dictionary = state["ownership"][tile_index]
	var tile: Dictionary = BoardData.get_tiles()[tile_index]
	var p: Dictionary = state["players"][player_id]
	if int(own["owner_id"]) != player_id or tile["type"] != "city" or int(own["level"]) <= 0:
		return {"ok": false, "error": "no_buildings"}
	var refund := get_buildings_only_sell_value(tile_index)
	p["cash"] = int(p["cash"]) + refund
	own["level"] = 0
	add_log("🏦 %s님, %s 건물을 은행에 반액 매각 (+%d만)" % [p["name"], tile["name"], refund], "warn")
	return {"ok": true, "refund": refund}

func sell_tile(player_id: int, tile_index: int) -> Dictionary:
	var own: Dictionary = state["ownership"][tile_index]
	var tile: Dictionary = BoardData.get_tiles()[tile_index]
	var p: Dictionary = state["players"][player_id]
	if int(own["owner_id"]) != player_id:
		return {"ok": false, "error": "not_owner"}
	var refund := get_tile_sell_value(tile_index)
	p["cash"] = int(p["cash"]) + refund
	own["owner_id"] = -1
	own["level"] = 0
	add_log("🏦 %s님, %s 증서를 은행에 반액 매각 (+%d만)" % [p["name"], tile["name"], refund], "warn")
	return {"ok": true, "refund": refund}

func execute_half_sale(player_id: int) -> Dictionary:
	var owned := get_player_owned_tiles(player_id)
	if owned.is_empty():
		return {"sold": false}
	owned.sort_custom(func(a, b): return get_tile_invested_value(a) > get_tile_invested_value(b))
	var target_idx := owned[0]
	var tile: Dictionary = BoardData.get_tiles()[target_idx]
	var res := sell_tile(player_id, target_idx)
	return {"sold": true, "tile_index": target_idx, "tile_name": tile["name"], "refund": res["refund"]}

func calculate_building_tax(player_id: int, villa_fee: int, building_fee: int, hotel_fee: int) -> Dictionary:
	var total := 0
	var villas := 0
	var buildings := 0
	var hotels := 0
	var tiles := BoardData.get_tiles()
	for i in range(40):
		var own: Dictionary = state["ownership"][i]
		if int(own["owner_id"]) != player_id or tiles[i]["type"] != "city":
			continue
		var lvl: int = int(own["level"])
		if lvl >= 1:
			villas += 1
			total += villa_fee
		if lvl >= 2:
			buildings += 1
			total += building_fee
		if lvl >= 3:
			hotels += 1
			total += hotel_fee
	return {"total": total, "villas": villas, "buildings": buildings, "hotels": hotels}

func get_max_recoverable_cash(player_id: int) -> int:
	var total: int = int(state["players"][player_id]["cash"])
	for i in range(40):
		if int(state["ownership"][i]["owner_id"]) == player_id:
			total += get_tile_sell_value(i)
	return total

func check_survivor_victory() -> Dictionary:
	var alive := get_active_players()
	if alive.size() == 1:
		return {
			"player_id": int(alive[0]["id"]),
			"reason": "last_standing",
			"reason_text": "세계여행 최후의 승자!",
		}
	return {}

func declare_bankruptcy(player_id: int, creditor_id: int = -1) -> Dictionary:
	var p: Dictionary = state["players"][player_id]
	if p["bankrupt"]:
		return {"ok": false}
	if creditor_id >= 0 and creditor_id != player_id:
		var cred: Dictionary = state["players"][creditor_id]
		if not cred["bankrupt"]:
			cred["cash"] = int(cred["cash"]) + maxi(0, int(p["cash"]))
	p["cash"] = 0
	p["bankrupt"] = true
	p["island_turns"] = 0
	p["space_ready"] = false
	p["space_fee_paid"] = false
	for i in range(40):
		if int(state["ownership"][i]["owner_id"]) == player_id:
			state["ownership"][i] = {"owner_id": -1, "level": 0}
	add_log("💥 %s %s님이 파산했습니다!" % [p["emoji"], p["name"]], "danger")
	var win := check_survivor_victory()
	if not win.is_empty():
		state["winner"] = win
		state["phase"] = "gameover"
	return {"ok": true, "win": win}

func advance_turn() -> Dictionary:
	if not state["winner"].is_empty():
		state["phase"] = "gameover"
		return {"gameover": true, "winner": state["winner"]}
	var surv := check_survivor_victory()
	if not surv.is_empty():
		state["winner"] = surv
		state["phase"] = "gameover"
		return {"gameover": true, "winner": surv}

	var count: int = state["players"].size()
	var cur: int = int(state["turn_index"])
	var nxt := cur
	var wrapped := false
	for _s in range(count):
		nxt = (nxt + 1) % count
		if nxt <= cur:
			wrapped = true
		if not state["players"][nxt]["bankrupt"]:
			break

	if wrapped:
		state["round"] = int(state["round"]) + 1
		if state["mode"] == "turns25" and int(state["max_turns"]) > 0 and int(state["round"]) > int(state["max_turns"]):
			var ranks := get_player_rankings()
			var top: Dictionary = ranks[0]
			state["winner"] = {
				"player_id": int(top["player_id"]),
				"reason": "turn_limit",
				"reason_text": "%d턴 종료! 총자산 %d만 원으로 1위!" % [int(state["max_turns"]), int(top["net_worth"])],
			}
			state["phase"] = "gameover"
			return {"gameover": true, "winner": state["winner"]}

	state["turn_index"] = nxt
	state["players"][nxt]["double_streak"] = 0
	state["phase"] = "ready"
	return {"gameover": false, "next_player_id": nxt, "round": int(state["round"])}

# --- AI 의사결정 ---
func choose_ai_build_level(player_id: int, tile_index: int) -> int:
	var p: Dictionary = state["players"][player_id]
	var tile: Dictionary = BoardData.get_tiles()[tile_index]
	var own: Dictionary = state["ownership"][tile_index]
	var is_easy: bool = (str(p["type"]) == "ai_easy")

	if tile["type"] == "special_asset":
		if int(own["owner_id"]) >= 0:
			return -1
		var resv := 60 if is_easy else 25
		return 0 if int(p["cash"]) - int(tile["price"]) >= resv else -1

	if tile["type"] != "city":
		return -1
	if int(own["owner_id"]) >= 0 and int(own["owner_id"]) != player_id:
		return -1

	var max_lvl := get_max_buildable_level(player_id, tile_index)
	var min_lvl := 0 if int(own["owner_id"]) < 0 else int(own["level"]) + 1
	if min_lvl > max_lvl:
		return -1

	var reserve := 65 if is_easy else 30
	for lvl in range(max_lvl, min_lvl - 1, -1):
		var cost := get_build_cost(tile_index, lvl)
		if int(p["cash"]) - cost >= reserve:
			return lvl
	var min_cost := get_build_cost(tile_index, min_lvl)
	if int(own["owner_id"]) < 0 and int(p["cash"]) >= min_cost + 10:
		return min_lvl
	return -1

func choose_ai_space_target(player_id: int) -> int:
	var p: Dictionary = state["players"][player_id]
	var tiles := BoardData.get_tiles()
	if int(state["welfare_fund"]) >= 30:
		return 20
	if int(state["ownership"][39]["owner_id"]) < 0 and int(p["cash"]) >= 115:
		return 39
	for i in range(37, 10, -1):
		if tiles[i]["type"] == "city" and int(state["ownership"][i]["owner_id"]) == player_id and int(state["ownership"][i]["level"]) < 3:
			if int(p["cash"]) >= get_build_cost(i, 3) + 25:
				return i
	var best_idx := -1
	var best_price := -1
	for t in tiles:
		var idx: int = int(t["index"])
		if (t["type"] == "city" or t["type"] == "special_asset") and int(state["ownership"][idx]["owner_id"]) < 0:
			var pr: int = int(t["price"])
			if int(p["cash"]) >= pr + 20 and pr > best_price:
				best_price = pr
				best_idx = idx
	return best_idx if best_idx >= 0 else 0

func choose_ai_tiles_to_sell(player_id: int, needed_cash: int) -> Array[int]:
	var owned := get_player_owned_tiles(player_id)
	owned.sort_custom(func(a, b): return get_tile_toll(a) < get_tile_toll(b))
	var res: Array[int] = []
	var raised := 0
	for idx in owned:
		if raised >= needed_cash:
			break
		res.append(idx)
		raised += get_tile_sell_value(idx)
	return res

# --- 저장 / 불러오기 ---
func save_to_disk() -> bool:
	if state.is_empty():
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(state))
	f.close()
	return true

func has_saved_game() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func load_from_disk() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var txt := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	if int(parsed.get("version", 0)) != 1:
		return false
	if not (parsed.get("players") is Array) or parsed["players"].size() < 2:
		return false
	if not (parsed.get("ownership") is Array) or parsed["ownership"].size() != 40:
		return false
	state = parsed
	if state["phase"] != "gameover" and state["phase"] != "space_select":
		state["phase"] = "ready"
	return true

func clear_saved_game() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
