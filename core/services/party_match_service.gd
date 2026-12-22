class_name PartyMatchService
extends RefCounted

## Logica pura del Modo Fiesta (2-4 jugadores locales u online asimetricos).

const MIN_PLAYERS: int = 2
const MAX_PLAYERS: int = 4
const PODIUM_BONUSES: Array[int] = [25, 15, 10, 5]
const TOKEN_COLORS: Array[Color] = [
	Color(0.95, 0.72, 0.25, 1.0),
	Color(0.22, 0.77, 0.56, 1.0),
	Color(0.91, 0.43, 0.33, 1.0),
	Color(0.34, 0.65, 0.88, 1.0),
]
const TOKEN_COLOR_NAMES: Array[String] = ["Ambar", "Esmeralda", "Coral", "Cielo"]


static func create_party_config(
	slots: Array[Dictionary],
	total_rounds: int = 5,
	match_seed: int = 0,
	transport_mode: String = "local"
) -> Dictionary:
	var count: int = clampi(slots.size(), MIN_PLAYERS, MAX_PLAYERS)
	var players_cfg: Array[Dictionary] = []
	for i: int in range(count):
		var raw: Dictionary = slots[i] if i < slots.size() else {}
		var clean_name: String = str(raw.get("display_name", "Jugador %d" % (i + 1))).strip_edges()
		if clean_name.is_empty():
			clean_name = "Jugador %d" % (i + 1)
		var band_id: String = str(raw.get("band_id", "band_1")).strip_edges()
		if band_id.is_empty():
			band_id = "band_1"
		var topic_id: String = str(raw.get("topic_id", "suma")).strip_edges().to_lower()
		if topic_id.is_empty():
			topic_id = "suma"
		players_cfg.append({
			"player_id": "p%d" % (i + 1),
			"display_name": clean_name,
			"band_id": band_id,
			"topic_id": topic_id,
			"practice_mode": str(raw.get("practice_mode", "solo")),
			"color": TOKEN_COLORS[i],
			"color_name": TOKEN_COLOR_NAMES[i],
		})

	var resolved_seed: int = match_seed
	if resolved_seed == 0:
		resolved_seed = absi(int(Time.get_unix_time_from_system()) * 31 + 997)
	if resolved_seed == 0:
		resolved_seed = 202612

	var mode: String = transport_mode.strip_edges().to_lower()
	if mode not in ["local", "steam_lobby"]:
		mode = "local"

	return {
		"players": players_cfg,
		"total_rounds": clampi(total_rounds, 3, 20),
		"match_seed": resolved_seed,
		"transport_mode": mode,
	}


static func build_board_players(party_config: Dictionary) -> Array[BoardPlayerState]:
	var list: Array[BoardPlayerState] = []
	var raw_players: Variant = party_config.get("players", [])
	if not (raw_players is Array):
		return list
	var idx: int = 0
	for entry: Variant in (raw_players as Array):
		if not (entry is Dictionary):
			continue
		var d: Dictionary = entry as Dictionary
		var st: BoardPlayerState = BoardPlayerState.new()
		st.player_id = str(d.get("player_id", "p%d" % (idx + 1)))
		st.display_name = str(d.get("display_name", "Jugador %d" % (idx + 1)))
		st.band_id = str(d.get("band_id", "band_1"))
		st.topic_id = str(d.get("topic_id", "suma"))
		st.practice_mode = str(d.get("practice_mode", "solo"))
		var raw_col: Variant = d.get("color", TOKEN_COLORS[idx % TOKEN_COLORS.size()])
		st.token_color = raw_col as Color if raw_col is Color else TOKEN_COLORS[idx % TOKEN_COLORS.size()]
		st.current_tile = 0
		st.previous_tile = 0
		st.took_shortcut = false
		st.pending_challenge = false
		st.in_final_exam = false
		st.difficulty = 0
		st.coins = 0
		list.append(st)
		idx += 1
	return list


static func score_turn_result(result: MinigameResult) -> Dictionary:
	if result == null:
		return {"coins_earned": 0, "points_earned": 0, "speed_bonus": 0}
	var elapsed: float = maxf(0.1, result.elapsed_sec)
	var speed_bonus: int = 0
	if result.won:
		if elapsed <= 8.0:
			speed_bonus = 20
		elif elapsed <= 15.0:
			speed_bonus = 10
		elif elapsed <= 25.0:
			speed_bonus = 5
	var base_points: int = (50 if result.won else 0) + (result.hits * 15) + speed_bonus
	var coins_earned: int = BoardLogicService.NORMAL_REWARD_COINS if result.won else 0
	return {
		"coins_earned": coins_earned,
		"points_earned": base_points,
		"speed_bonus": speed_bonus,
	}


static func compute_standings(
	players: Array[BoardPlayerState],
	stats_by_player: Dictionary
) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for p: BoardPlayerState in players:
		var st: Dictionary = stats_by_player.get(p.player_id, {}) as Dictionary
		var turns: int = int(st.get("turns", 0))
		var total_time: float = float(st.get("total_time", 0.0))
		var avg_time: float = (total_time / float(turns)) if turns > 0 else 999.0
		rows.append({
			"player_id": p.player_id,
			"display_name": p.display_name,
			"band_id": p.band_id,
			"token_color": p.token_color,
			"points": int(st.get("points", 0)),
			"current_tile": p.current_tile,
			"coins": p.coins,
			"wins": int(st.get("wins", 0)),
			"avg_time_sec": snappedf(avg_time, 0.1) if turns > 0 else 0.0,
			"_sort_time": avg_time,
		})

	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa: int = int(a.get("points", 0))
		var pb: int = int(b.get("points", 0))
		if pa != pb:
			return pa > pb
		var ta: int = int(a.get("current_tile", 0))
		var tb: int = int(b.get("current_tile", 0))
		if ta != tb:
			return ta > tb
		var ca: int = int(a.get("coins", 0))
		var cb: int = int(b.get("coins", 0))
		if ca != cb:
			return ca > cb
		return float(a.get("_sort_time", 999.0)) < float(b.get("_sort_time", 999.0))
	)

	for i: int in range(rows.size()):
		rows[i]["rank"] = i + 1
		rows[i]["bonus_coins"] = PODIUM_BONUSES[mini(i, PODIUM_BONUSES.size() - 1)]
		rows[i].erase("_sort_time")
	return rows
