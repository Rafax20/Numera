class_name TestPhase8BParty
extends RefCounted

## Pruebas automatizadas de Fase 8B: Modo Fiesta (2-4 jugadores) y protocolo Steam Lobbies.


static func run_all() -> Dictionary:
	var stats: Dictionary = {"passed": 0, "failed": 0}
	var details: Array[String] = []

	var record: Callable = func(test_name: String, ok: bool, msg: String = "") -> void:
		if ok:
			stats["passed"] = int(stats["passed"]) + 1
			details.append("[PASS] " + test_name)
		else:
			stats["failed"] = int(stats["failed"]) + 1
			details.append("[FAIL] " + test_name + (" - " + msg if not msg.is_empty() else ""))

	# 1. PartyMatchService: configuracion 4 jugadores asimetricos y build_board_players
	var slots: Array[Dictionary] = [
		{"display_name": "Ana", "band_id": "band_1", "topic_id": "suma"},
		{"display_name": "Luis", "band_id": "band_4", "topic_id": "multiplicacion"},
		{"display_name": "Sofia", "band_id": "band_1", "topic_id": "resta"},
		{"display_name": "Carlos", "band_id": "band_4", "topic_id": "division"},
	]
	var cfg: Dictionary = PartyMatchService.create_party_config(slots, 5, 202601, "local")
	var bp: Array[BoardPlayerState] = PartyMatchService.build_board_players(cfg)
	var cfg_ok: bool = bp.size() == 4 and int(cfg.get("match_seed", 0)) == 202601
	cfg_ok = cfg_ok and bp[0].band_id == "band_1" and bp[1].band_id == "band_4"
	cfg_ok = cfg_ok and bp[0].token_color != bp[1].token_color and bp[2].token_color != bp[3].token_color
	record.call("PartyMatchService configura 4 jugadores asimetricos con colores unicos", cfg_ok)

	# 2. Puntuacion con bono de velocidad y orden deterministico del podio
	var r_fast: MinigameResult = MinigameResult.new()
	r_fast.won = true
	r_fast.hits = 3
	r_fast.elapsed_sec = 5.5
	var r_slow: MinigameResult = MinigameResult.new()
	r_slow.won = true
	r_slow.hits = 3
	r_slow.elapsed_sec = 22.0
	var sc_fast: Dictionary = PartyMatchService.score_turn_result(r_fast)
	var sc_slow: Dictionary = PartyMatchService.score_turn_result(r_slow)

	bp[0].current_tile = 10
	bp[1].current_tile = 14
	bp[2].current_tile = 6
	bp[3].current_tile = 14
	var pstats: Dictionary = {
		"p1": {"points": int(sc_slow.get("points_earned", 0)), "turns": 1, "wins": 1, "total_time": 22.0},
		"p2": {"points": int(sc_fast.get("points_earned", 0)), "turns": 1, "wins": 1, "total_time": 5.5},
		"p3": {"points": 20, "turns": 1, "wins": 0, "total_time": 12.0},
		"p4": {"points": int(sc_fast.get("points_earned", 0)), "turns": 1, "wins": 1, "total_time": 9.0},
	}
	var standings: Array[Dictionary] = PartyMatchService.compute_standings(bp, pstats)
	var rank_ok: bool = int(sc_fast.get("speed_bonus", 0)) > int(sc_slow.get("speed_bonus", 0))
	rank_ok = rank_ok and standings.size() == 4
	rank_ok = rank_ok and str(standings[0].get("player_id", "")) == "p2" and int(standings[0].get("rank", 0)) == 1
	rank_ok = rank_ok and int(standings[0].get("bonus_coins", 0)) == 25
	rank_ok = rank_ok and str(standings[1].get("player_id", "")) == "p4"
	record.call("PartyMatchService calcula bono de velocidad y desempata el podio correctamente", rank_ok)

	# 3. SteamLobbyAdapter: handshake SHA-256, directiva deterministica y verificacion de paquetes
	var t_status: Dictionary = SteamLobbyAdapter.get_transport_status()
	var repo_script: GDScript = load("res://core/autoloads/content_repository.gd") as GDScript
	var repo_a: Node = repo_script.new()
	var repo_b: Node = repo_script.new()
	repo_a.call("load_bands_catalog")
	repo_b.call("load_bands_catalog")
	var fp_a: String = str(repo_a.call("get_curriculum_fingerprint"))
	var fp_b: String = str(repo_b.call("get_curriculum_fingerprint"))

	var hs: Dictionary = SteamLobbyAdapter.build_lobby_handshake(fp_a, "HostAna", 7777, 5)
	var hs_ok: Dictionary = SteamLobbyAdapter.validate_lobby_handshake(hs, fp_b)
	var hs_bad: Dictionary = SteamLobbyAdapter.validate_lobby_handshake(hs, "deadbeef00000000")

	var directive: Dictionary = SteamLobbyAdapter.build_round_directive(2, "arcade_targets", 7777, {"p1": "band_1", "p2": "band_4"})
	var r_seed: int = int(directive.get("round_seed", 0))

	repo_a.call("load_band", "band_4")
	repo_b.call("load_band", "band_4")
	var qa: Array = repo_a.call("get_deterministic_round", ["multiplicacion"] as Array[String], 1, 4, r_seed, true) as Array
	var qb: Array = repo_b.call("get_deterministic_round", ["multiplicacion"] as Array[String], 1, 4, r_seed, true) as Array
	var same_order: bool = qa.size() == 4 and qb.size() == 4
	for i: int in range(mini(qa.size(), qb.size())):
		if (qa[i] as QuestionData).id != (qb[i] as QuestionData).id:
			same_order = false

	var pkt_ok: bool = SteamLobbyAdapter.verify_peer_result_packet({"match_seed": r_seed, "player_id": "p2", "elapsed_sec": 6.4}, r_seed)
	var pkt_bad: bool = not SteamLobbyAdapter.verify_peer_result_packet({"match_seed": r_seed + 1, "player_id": "p2", "elapsed_sec": 6.4}, r_seed)

	repo_a.free()
	repo_b.free()
	var net_ok: bool = t_status.has("steam_available") and bool(hs_ok.get("compatible", false)) and not bool(hs_bad.get("compatible", true))
	net_ok = net_ok and same_order and pkt_ok and pkt_bad
	record.call("SteamLobbyAdapter valida huella SHA-256, sincroniza preguntas por semilla y verifica paquetes", net_ok)

	# 4. Escenas de Fase 8B cargan limpias y cumplen MOUSE_FILTER_IGNORE
	var scene_paths: Array[String] = [
		"res://features/menu/party_lobby_modal.tscn",
		"res://features/board/party_podium_modal.tscn",
	]
	var bad_nodes: Array[String] = []
	var loaded_ok: bool = true
	for spath: String in scene_paths:
		var packed: PackedScene = load(spath) as PackedScene
		if packed == null:
			loaded_ok = false
			bad_nodes.append("No cargo: " + spath)
			continue
		var inst: Node = packed.instantiate()
		if inst == null:
			loaded_ok = false
			bad_nodes.append("No instancio: " + spath)
			continue
		_check_button_children(inst, spath.get_file(), bad_nodes)
		inst.free()
	record.call("Las 2 escenas de Fase 8B cargan limpias y cumplen MOUSE_FILTER_IGNORE", loaded_ok and bad_nodes.is_empty(), ", ".join(bad_nodes))

	return {"passed": int(stats["passed"]), "failed": int(stats["failed"]), "details": details}


static func _check_button_children(node: Node, scene_label: String, bad_nodes: Array[String]) -> void:
	if node is BaseButton:
		for child: Node in node.get_children():
			if child is Label or child is TextureRect or child is RichTextLabel:
				if (child as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE:
					bad_nodes.append("%s:%s" % [scene_label, child.name])
	for child: Node in node.get_children():
		_check_button_children(child, scene_label, bad_nodes)
