class_name Board25D
extends Node3D

## Tablero 2.5D data-driven del Valle Prehistorico (arquitectura multi-jugador 1-4 lista para Fase 8B).

enum TurnState {
	IDLE,
	ROLLING,
	MOVING,
	CHALLENGE,
	EXAM_SUMMARY,
	TUTORIAL,
	PARTY_PODIUM,
}

const MAIN_MENU_SCENE: String = "res://features/menu/main_menu.tscn"
const TILE_COLOR_NORMAL: Color = Color(0.89, 0.83, 0.67, 1.0)
const TILE_COLOR_SHORTCUT: Color = Color(0.34, 0.72, 0.56, 1.0)
const TILE_COLOR_BRANCH: Color = Color(0.92, 0.65, 0.22, 1.0)
const TILE_COLOR_FINISH: Color = Color(0.98, 0.84, 0.28, 1.0)

@onready var main_camera: Camera3D = $MainCamera
@onready var main_path_3d: Path3D = $MainPath3D
@onready var shortcut_path_3d: Path3D = $ShortcutPath3D
@onready var tile_markers_root: Node3D = $DioramaRoot/TileMarkers
@onready var tokens_root: Node3D = $TokensRoot
@onready var dice_anchor: Node3D = $DiceAnchor
@onready var dice_3d: Dice3D = $DiceAnchor/Dice3D

@onready var player_label: Label = $HUDLayer/Root/TopBar/Margin/Row/PlayerLabel
@onready var tile_label: Label = $HUDLayer/Root/TopBar/Margin/Row/TileLabel
@onready var coins_label: Label = $HUDLayer/Root/TopBar/Margin/Row/CoinsLabel
@onready var difficulty_label: Label = $HUDLayer/Root/TopBar/Margin/Row/DifficultyLabel
@onready var menu_button: Button = $HUDLayer/Root/TopBar/Margin/Row/MenuButton

@onready var roll_button: Button = $HUDLayer/Root/BottomBar/Margin/Row/RollButton
@onready var status_label: Label = $HUDLayer/Root/BottomBar/Margin/Row/StatusLabel
@onready var route_label: Label = $HUDLayer/Root/BottomBar/Margin/Row/RouteLabel

@onready var minigame_host: Control = $HUDLayer/Root/MinigameHost
@onready var challenge_panel: ChallengePanel = $HUDLayer/Root/ChallengePanel
@onready var exam_summary_modal: ExamSummaryModal = $HUDLayer/Root/ExamSummaryModal
@onready var tutorial_overlay: BoardTutorialOverlay = $HUDLayer/Root/BoardTutorialOverlay
@onready var achievement_toast: AchievementToast = $HUDLayer/Root/AchievementToast
@onready var party_podium_modal: PartyPodiumModal = $HUDLayer/Root/PartyPodiumModal

var players: Array[BoardPlayerState] = []
var active_player_index: int = 0

var _board: BoardDefinition = null
var _state: TurnState = TurnState.IDLE
var _last_dice: int = 1
var _active_challenge_kind: String = "normal"
var _active_minigame: MinigameBase = null
var _seed_counter: int = 1
var _path_follows: Dictionary = {}
var _camera_offset: Vector3 = Vector3(0.0, 14.5, 13.0)
var _pending_exam_passed: bool = false
var _pending_exam_perfect: bool = false
var _pending_exam_reward: int = 0
var _pending_exam_achievement: int = 0
var _is_party_mode: bool = false
var _party_round: int = 1
var _party_total_rounds: int = 5
var _party_match_seed: int = 0
var _party_stats: Dictionary = {}


func _ready() -> void:
	_load_curriculum_and_board()
	_init_players()
	_build_tile_markers()
	_spawn_player_tokens()
	_connect_signals()
	_refresh_hud()
	_position_camera_immediate()
	_handle_resume_or_tutorial()


func _process(delta: float) -> void:
	if main_camera == null:
		return
	var active_p: BoardPlayerState = get_active_player()
	if active_p == null or active_p.token_node == null:
		return
	var focus_pos: Vector3 = active_p.token_node.global_position
	var desired_pos: Vector3 = focus_pos + _camera_offset
	main_camera.global_position = main_camera.global_position.lerp(desired_pos, clampf(delta * 3.5, 0.0, 1.0))
	main_camera.look_at(focus_pos + Vector3(0.0, 0.4, 0.0), Vector3.UP)


func get_active_player() -> BoardPlayerState:
	if players.is_empty():
		return null
	var idx: int = clampi(active_player_index, 0, players.size() - 1)
	return players[idx]


func get_board_definition() -> BoardDefinition:
	return _board


func _load_curriculum_and_board() -> void:
	_board = BoardLogicService.load_board_definition()
	if ContentRepository != null:
		if ContentRepository.get_bands().is_empty():
			ContentRepository.load_bands_catalog()
		var profile: PlayerProfile = SessionManager.current_profile
		if profile != null:
			var band: BandDefinition = ContentRepository.get_band(profile.active_band_id)
			if band != null:
				if ContentRepository.get_active_band_id() != band.band_id:
					ContentRepository.load_band(band.band_id)
				AdaptiveEngine.configure_for_band(band)


func _init_players() -> void:
	players.clear()
	_party_stats.clear()
	_is_party_mode = SessionManager.is_party_mode()
	if _is_party_mode:
		var cfg: Dictionary = SessionManager.active_party_config
		players = PartyMatchService.build_board_players(cfg)
		_party_total_rounds = clampi(int(cfg.get("total_rounds", 5)), 3, 20)
		_party_match_seed = int(cfg.get("match_seed", 202612))
		_party_round = 1
		for ps: BoardPlayerState in players:
			_party_stats[ps.player_id] = {"points": 0, "turns": 0, "wins": 0, "total_time": 0.0}
		active_player_index = 0
		if not players.is_empty():
			_ensure_band_loaded(players[0].band_id)
		return

	var profile: PlayerProfile = SessionManager.current_profile
	if profile == null:
		profile = PlayerProfile.create_default("default", "Jugador")
	var p_state: BoardPlayerState = BoardPlayerState.from_profile(profile, Color(0.95, 0.72, 0.25, 1.0))
	if _board != null:
		var max_t: int = _board.get_max_tile(p_state.took_shortcut)
		p_state.current_tile = clampi(p_state.current_tile, 0, max_t)
		p_state.previous_tile = clampi(p_state.previous_tile, 0, max_t)
	players.append(p_state)
	active_player_index = 0


func _ensure_band_loaded(band_id: String) -> void:
	if ContentRepository == null:
		return
	if ContentRepository.get_bands().is_empty():
		ContentRepository.load_bands_catalog()
	var band: BandDefinition = ContentRepository.get_band(band_id)
	if band != null:
		if ContentRepository.get_active_band_id() != band.band_id:
			ContentRepository.load_band(band.band_id)
		AdaptiveEngine.configure_for_band(band)


func _connect_signals() -> void:
	if menu_button != null:
		menu_button.pressed.connect(_on_menu_pressed)
	if roll_button != null:
		roll_button.pressed.connect(_on_roll_pressed)
	if dice_3d != null:
		dice_3d.roll_finished.connect(_on_dice_roll_finished)
	if challenge_panel != null:
		challenge_panel.challenge_finished.connect(_on_challenge_finished)
	if exam_summary_modal != null:
		exam_summary_modal.continue_pressed.connect(_on_exam_summary_continue)
	if tutorial_overlay != null:
		tutorial_overlay.tutorial_completed.connect(_on_tutorial_completed)
	if party_podium_modal != null:
		party_podium_modal.rematch_pressed.connect(_on_party_rematch)
		party_podium_modal.menu_pressed.connect(_on_party_exit_to_menu)


func _build_tile_markers() -> void:
	if tile_markers_root == null or _board == null:
		return
	for child: Node in tile_markers_root.get_children():
		child.queue_free()

	if main_path_3d != null and main_path_3d.curve != null:
		var main_len: float = main_path_3d.curve.get_baked_length()
		for tile: Dictionary in _board.main_path:
			var idx: int = int(tile.get("index", 0))
			var ratio: float = clampf(float(tile.get("ratio", 0.0)), 0.0, 1.0)
			var ttype: String = str(tile.get("type", "challenge"))
			var pos: Vector3 = main_path_3d.to_global(main_path_3d.curve.sample_baked(ratio * main_len))
			_create_tile_marker(pos, str(idx), ttype, false)

	if shortcut_path_3d != null and shortcut_path_3d.curve != null:
		var short_len: float = shortcut_path_3d.curve.get_baked_length()
		for tile: Dictionary in _board.shortcut_path:
			var idx: int = int(tile.get("index", 0))
			if idx == _board.branch_tile:
				continue
			var ttype: String = str(tile.get("type", "challenge"))
			if ttype == "final_exam":
				continue
			var ratio: float = clampf(float(tile.get("ratio", 0.0)), 0.0, 1.0)
			var pos: Vector3 = shortcut_path_3d.to_global(shortcut_path_3d.curve.sample_baked(ratio * short_len))
			_create_tile_marker(pos, str(idx), ttype, true)


func _create_tile_marker(world_pos: Vector3, label_text: String, tile_type: String, is_shortcut: bool) -> void:
	var holder: Node3D = Node3D.new()
	holder.position = world_pos + Vector3(0.0, 0.05, 0.0)

	var disc: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	var radius: float = 0.62
	var height: float = 0.16
	var color: Color = TILE_COLOR_SHORTCUT if is_shortcut else TILE_COLOR_NORMAL
	if tile_type == "branch":
		radius = 0.85
		height = 0.24
		color = TILE_COLOR_BRANCH
	elif tile_type == "final_exam":
		radius = 0.96
		height = 0.28
		color = TILE_COLOR_FINISH
	cyl.top_radius = radius
	cyl.bottom_radius = radius + 0.08
	cyl.height = height
	cyl.radial_segments = 16
	disc.mesh = cyl

	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.65
	disc.material_override = mat
	holder.add_child(disc)

	var lbl: Label3D = Label3D.new()
	lbl.text = label_text
	lbl.font_size = 44
	lbl.position = Vector3(0.0, height * 0.5 + 0.08, 0.0)
	lbl.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	lbl.modulate = Color(0.11, 0.18, 0.15, 1.0)
	lbl.outline_size = 6
	lbl.outline_modulate = Color(1.0, 0.98, 0.92, 1.0)
	holder.add_child(lbl)

	tile_markers_root.add_child(holder)


func _spawn_player_tokens() -> void:
	_path_follows.clear()
	for p_state: BoardPlayerState in players:
		var use_shortcut: bool = p_state.took_shortcut and _board != null and p_state.current_tile >= _board.branch_tile
		var parent_path: Path3D = shortcut_path_3d if use_shortcut else main_path_3d
		if parent_path == null:
			continue
		var pf: PathFollow3D = PathFollow3D.new()
		pf.name = "Follow_" + p_state.player_id
		pf.loop = false
		pf.rotation_mode = PathFollow3D.ROTATION_NONE
		parent_path.add_child(pf)

		var token: Node3D = _build_token_mesh(p_state.token_color)
		token.name = "Token_" + p_state.player_id
		if players.size() > 1:
			var p_idx: int = players.find(p_state)
			var offsets: Array[Vector3] = [
				Vector3(-0.38, 0.0, -0.32),
				Vector3(0.38, 0.0, -0.32),
				Vector3(-0.38, 0.0, 0.32),
				Vector3(0.38, 0.0, 0.32),
			]
			token.position = offsets[p_idx % offsets.size()]
		pf.add_child(token)

		p_state.token_node = token
		_path_follows[p_state.player_id] = pf
		_snap_player_to_tile(p_state)


func _build_token_mesh(accent_color: Color) -> Node3D:
	var root: Node3D = Node3D.new()

	var base_mat: StandardMaterial3D = StandardMaterial3D.new()
	base_mat.albedo_color = accent_color
	base_mat.roughness = 0.35

	var trim_mat: StandardMaterial3D = StandardMaterial3D.new()
	trim_mat.albedo_color = Color(0.18, 0.56, 0.44, 1.0)
	trim_mat.roughness = 0.45

	var base: MeshInstance3D = MeshInstance3D.new()
	var base_mesh: CylinderMesh = CylinderMesh.new()
	base_mesh.top_radius = 0.42
	base_mesh.bottom_radius = 0.52
	base_mesh.height = 0.22
	base.mesh = base_mesh
	base.position = Vector3(0.0, 0.22, 0.0)
	base.material_override = base_mat
	root.add_child(base)

	var body: MeshInstance3D = MeshInstance3D.new()
	var body_mesh: CapsuleMesh = CapsuleMesh.new()
	body_mesh.radius = 0.28
	body_mesh.height = 0.85
	body.mesh = body_mesh
	body.position = Vector3(0.0, 0.72, 0.0)
	body.material_override = trim_mat
	root.add_child(body)

	var head: MeshInstance3D = MeshInstance3D.new()
	var head_mesh: SphereMesh = SphereMesh.new()
	head_mesh.radius = 0.26
	head_mesh.height = 0.52
	head.mesh = head_mesh
	head.position = Vector3(0.0, 1.32, 0.0)
	head.material_override = base_mat
	root.add_child(head)

	return root


func _reparent_player_follow(p_state: BoardPlayerState, use_shortcut: bool) -> PathFollow3D:
	var target_path: Path3D = shortcut_path_3d if use_shortcut else main_path_3d
	if target_path == null:
		return null
	var existing: PathFollow3D = _path_follows.get(p_state.player_id, null) as PathFollow3D
	if existing == null:
		return null
	if existing.get_parent() != target_path:
		existing.get_parent().remove_child(existing)
		target_path.add_child(existing)
	return existing


func _snap_player_to_tile(p_state: BoardPlayerState) -> void:
	if p_state == null or _board == null:
		return
	var use_shortcut: bool = p_state.took_shortcut and p_state.current_tile >= _board.branch_tile
	var pf: PathFollow3D = _reparent_player_follow(p_state, use_shortcut)
	if pf == null:
		return
	pf.progress_ratio = BoardLogicService.get_tile_ratio(p_state.current_tile, use_shortcut, _board)
	_position_dice_near_player(p_state)


func _position_dice_near_player(p_state: BoardPlayerState) -> void:
	if dice_anchor == null or p_state == null or p_state.token_node == null:
		return
	dice_anchor.global_position = p_state.token_node.global_position + Vector3(1.8, 0.65, 1.4)


func _position_camera_immediate() -> void:
	if main_camera == null:
		return
	var active_p: BoardPlayerState = get_active_player()
	if active_p == null or active_p.token_node == null:
		return
	var focus_pos: Vector3 = active_p.token_node.global_position
	main_camera.global_position = focus_pos + _camera_offset
	main_camera.look_at(focus_pos + Vector3(0.0, 0.4, 0.0), Vector3.UP)


func _handle_resume_or_tutorial() -> void:
	var active_p: BoardPlayerState = get_active_player()
	if active_p == null:
		return
	if _is_party_mode:
		_state = TurnState.IDLE
		_set_status("Modo Fiesta - Ronda %d / %d: turno de %s (%s)." % [_party_round, _party_total_rounds, active_p.display_name, active_p.band_id])
		_update_roll_button()
		return
	if active_p.in_final_exam:
		_set_status("Retomando Examen Final del Valle...")
		_open_final_exam()
		return
	if active_p.pending_challenge and active_p.current_tile > 0:
		_set_status("Retomando el reto pendiente de la casilla %d..." % active_p.current_tile)
		_open_challenge_for_tile(active_p.current_tile)
		return
	if not SessionManager.current_profile.tutorial_seen and tutorial_overlay != null:
		_state = TurnState.TUTORIAL
		_update_roll_button()
		tutorial_overlay.start_tutorial()
		return
	_state = TurnState.IDLE
	_set_status("Pulsa 'Lanzar Dado' para avanzar por el Valle Prehistorico.")
	_update_roll_button()


func _on_tutorial_completed() -> void:
	SessionManager.current_profile.tutorial_seen = true
	PersistenceService.save_profile(SessionManager.current_profile)
	_state = TurnState.IDLE
	_set_status("Todo listo! Pulsa 'Lanzar Dado' para empezar.")
	_update_roll_button()


func _on_menu_pressed() -> void:
	_clear_active_minigame()
	_persist_active_player()
	SceneRouter.change_scene(MAIN_MENU_SCENE, true)


func _clear_active_minigame() -> void:
	if _active_minigame != null:
		if _active_minigame.minigame_finished.is_connected(_on_minigame_finished):
			_active_minigame.minigame_finished.disconnect(_on_minigame_finished)
		_active_minigame.queue_free()
		_active_minigame = null
	if minigame_host != null:
		minigame_host.visible = false


func _on_minigame_finished(result: MinigameResult) -> void:
	_clear_active_minigame()
	_on_challenge_finished(result)


func _on_roll_pressed() -> void:
	if _state != TurnState.IDLE or dice_3d == null or dice_3d.is_rolling():
		return
	var active_p: BoardPlayerState = get_active_player()
	if active_p == null:
		return
	_state = TurnState.ROLLING
	_update_roll_button()
	_position_dice_near_player(active_p)
	_set_status("Lanzando el dado...")
	AudioManager.play_sfx("res://assets/audio/sfx/sfx_dice_roll.wav")
	dice_3d.roll()


func _unhandled_input(event: InputEvent) -> void:
	if _state == TurnState.IDLE and event.is_action_pressed("submit"):
		_on_roll_pressed()


func _on_dice_roll_finished(result_value: int) -> void:
	var active_p: BoardPlayerState = get_active_player()
	if active_p == null or _board == null:
		_state = TurnState.IDLE
		_update_roll_button()
		return

	_last_dice = result_value
	active_p.previous_tile = active_p.current_tile
	var target_tile: int = BoardLogicService.calculate_target_tile(
		active_p.current_tile,
		result_value,
		active_p.took_shortcut,
		_board
	)
	active_p.current_tile = target_tile
	active_p.pending_challenge = true

	var max_tile: int = _board.get_max_tile(active_p.took_shortcut)
	if target_tile == max_tile:
		active_p.in_final_exam = true
		active_p.exam_answered = 0
		active_p.exam_correct = 0
		active_p.exam_history = []

	_persist_active_player()
	_refresh_hud()
	_set_status("Dado: %d -> Avanzando a la casilla %d..." % [result_value, target_tile])
	_tween_player_to_tile(active_p, target_tile, true)


func _tween_player_to_tile(p_state: BoardPlayerState, tile_index: int, open_challenge_after: bool) -> void:
	_state = TurnState.MOVING
	var use_shortcut: bool = p_state.took_shortcut and _board != null and tile_index >= _board.branch_tile
	var pf: PathFollow3D = _reparent_player_follow(p_state, use_shortcut)
	if pf == null or _board == null:
		if open_challenge_after:
			_open_challenge_for_tile(tile_index)
		elif _state != TurnState.PARTY_PODIUM:
			_state = TurnState.IDLE
			_update_roll_button()
		return

	var target_ratio: float = BoardLogicService.get_tile_ratio(tile_index, use_shortcut, _board)
	var dist: float = absf(target_ratio - pf.progress_ratio)
	var duration: float = clampf(0.45 + dist * 2.0, 0.45, 1.15)
	var tween: Tween = create_tween()
	tween.tween_property(pf, "progress_ratio", target_ratio, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.finished.connect(func() -> void:
		_position_dice_near_player(p_state)
		if open_challenge_after:
			_open_challenge_for_tile(tile_index)
		elif _state != TurnState.PARTY_PODIUM:
			_state = TurnState.IDLE
			_update_roll_button()
	)


func _get_active_topic_ids(p_state: BoardPlayerState) -> Array[String]:
	var band: BandDefinition = ContentRepository.get_band(p_state.band_id)
	var topics: Array[String] = [p_state.topic_id]
	if band != null and p_state.practice_mode == "acumulativo":
		topics = band.get_cumulative_topics(p_state.topic_id)
	return topics


func _next_seed() -> int:
	_seed_counter += 1
	if _is_party_mode:
		return _party_match_seed + _party_round * 1009
	return int(Time.get_unix_time_from_system()) + _seed_counter * 97


func _open_challenge_for_tile(tile_index: int) -> void:
	var active_p: BoardPlayerState = get_active_player()
	if active_p == null or _board == null or challenge_panel == null:
		_state = TurnState.IDLE
		_update_roll_button()
		return
	if active_p.in_final_exam:
		_open_final_exam()
		return

	_state = TurnState.CHALLENGE
	_update_roll_button()
	_ensure_band_loaded(active_p.band_id)
	var tile_data: Dictionary = _board.get_tile(tile_index, active_p.took_shortcut)
	var tile_type: String = str(tile_data.get("type", "challenge"))
	var tile_name: String = str(tile_data.get("label", "Casilla %d" % tile_index))
	var band: BandDefinition = ContentRepository.get_band(active_p.band_id)
	var minigame_id: String = BoardLogicService.resolve_minigame_id(tile_data, band, _board)
	if minigame_id.is_empty():
		minigame_id = "circuit_match"

	var topic_ids: Array[String] = _get_active_topic_ids(active_p)
	var seed_val: int = _next_seed()
	_active_challenge_kind = "branch" if tile_type == "branch" else "normal"

	if minigame_host != null and MinigameRegistry.has_minigame(minigame_id):
		var mg_cfg: Dictionary = MinigameRegistry.get_config(minigame_id)
		var preferred_topic: String = str(mg_cfg.get("preferred_topic", "")).strip_edges().to_lower()
		var mg_topics: Array[String] = topic_ids
		if not preferred_topic.is_empty() and band != null and band.has_topic(preferred_topic):
			mg_topics = [preferred_topic]
		var q_count: int = maxi(1, int(mg_cfg.get("question_count", 4)))
		var mg_questions: Array[QuestionData] = ContentRepository.get_deterministic_round(
			mg_topics,
			active_p.difficulty,
			q_count,
			seed_val,
			true
		)
		var mg_instance: MinigameBase = MinigameRegistry.instantiate_minigame(minigame_id)
		if mg_instance != null:
			_clear_active_minigame()
			var mg_ctx: MinigameContext = MinigameContext.new()
			mg_ctx.minigame_id = minigame_id
			mg_ctx.level_band = active_p.band_id
			mg_ctx.topic_ids = mg_topics
			mg_ctx.difficulty = active_p.difficulty
			mg_ctx.target_hits = maxi(1, int(mg_cfg.get("target_hits", 3)))
			mg_ctx.max_lives = maxi(1, int(mg_cfg.get("max_lives", 3)))
			mg_ctx.questions = mg_questions
			mg_ctx.theme_id = "dino_valley"
			mg_ctx.match_seed = seed_val
			mg_ctx.player_id = active_p.player_id
			_active_minigame = mg_instance
			minigame_host.add_child(mg_instance)
			minigame_host.visible = true
			mg_instance.minigame_finished.connect(_on_minigame_finished)
			mg_instance.setup(mg_ctx)
			mg_instance.start_minigame()
			return

	var questions: Array[QuestionData] = ContentRepository.get_deterministic_round(
		topic_ids,
		active_p.difficulty,
		1,
		seed_val,
		true
	)

	var ctx: MinigameContext = MinigameContext.new()
	ctx.minigame_id = minigame_id
	ctx.level_band = active_p.band_id
	ctx.topic_ids = topic_ids
	ctx.difficulty = active_p.difficulty
	ctx.target_hits = 1
	ctx.max_lives = 1
	ctx.questions = questions
	ctx.theme_id = "dino_valley"
	ctx.match_seed = seed_val
	ctx.player_id = active_p.player_id

	if tile_type == "branch":
		challenge_panel.start_challenge(
			ctx,
			"Puente de Bifurcacion (Casilla %d)" % tile_index,
			"Acierta para desbloquear el atajo corto del valle."
		)
	else:
		challenge_panel.start_challenge(
			ctx,
			"%s (Casilla %d)" % [tile_name, tile_index],
			"Resuelve este reto (%s) para asegurar tu casilla." % minigame_id
		)


func _open_final_exam() -> void:
	var active_p: BoardPlayerState = get_active_player()
	if active_p == null or challenge_panel == null:
		_state = TurnState.IDLE
		_update_roll_button()
		return

	_state = TurnState.CHALLENGE
	_update_roll_button()
	_active_challenge_kind = "final_exam"

	var remaining: int = maxi(1, BoardLogicService.EXAM_TOTAL_QUESTIONS - active_p.exam_answered)
	var topic_ids: Array[String] = _get_active_topic_ids(active_p)
	var seed_val: int = _next_seed()
	var questions: Array[QuestionData] = ContentRepository.get_deterministic_round(
		topic_ids,
		active_p.difficulty,
		remaining,
		seed_val,
		true
	)

	var ctx: MinigameContext = MinigameContext.new()
	ctx.minigame_id = "final_exam"
	ctx.level_band = active_p.band_id
	ctx.topic_ids = topic_ids
	ctx.difficulty = active_p.difficulty
	ctx.target_hits = BoardLogicService.EXAM_PASS_SCORE
	ctx.max_lives = BoardLogicService.EXAM_TOTAL_QUESTIONS
	ctx.questions = questions
	ctx.theme_id = "dino_valley"
	ctx.match_seed = seed_val
	ctx.player_id = active_p.player_id

	challenge_panel.start_challenge(
		ctx,
		"Examen Final - Arco del Valle",
		"Responde %d preguntas. Apruebas con %d o mas aciertos." % [remaining, BoardLogicService.EXAM_PASS_SCORE]
	)


func _on_challenge_finished(result: MinigameResult) -> void:
	var active_p: BoardPlayerState = get_active_player()
	if active_p == null or _board == null:
		_state = TurnState.IDLE
		_update_roll_button()
		return

	for attempt: AttemptRecord in result.attempts:
		active_p.difficulty = AdaptiveEngine.evaluate_attempt(active_p.difficulty, attempt)
		if not _is_party_mode:
			PersistenceService.record_attempt(SessionManager.current_profile, attempt)

	if _is_party_mode and _active_challenge_kind != "final_exam":
		_record_party_turn_stats(active_p, result)

	if _active_challenge_kind == "final_exam":
		active_p.exam_correct += result.hits
		active_p.exam_answered += result.attempts.size()
		if challenge_panel != null:
			for entry: Dictionary in challenge_panel.get_last_history():
				active_p.exam_history.append(entry)
		var eval: Dictionary = BoardLogicService.evaluate_final_exam(
			active_p.exam_correct,
			BoardLogicService.EXAM_TOTAL_QUESTIONS
		)
		_pending_exam_passed = bool(eval.get("passed", false))
		_pending_exam_perfect = bool(eval.get("perfect", false))
		_pending_exam_reward = int(eval.get("reward_coins", 0))
		_pending_exam_achievement = int(eval.get("achievement_id", 0))
		_state = TurnState.EXAM_SUMMARY
		if exam_summary_modal != null:
			exam_summary_modal.show_summary(
				_pending_exam_passed,
				active_p.exam_correct,
				BoardLogicService.EXAM_TOTAL_QUESTIONS,
				_pending_exam_reward,
				active_p.exam_history
			)
		else:
			_on_exam_summary_continue()
		return

	active_p.pending_challenge = false

	if _active_challenge_kind == "branch":
		if result.won:
			active_p.took_shortcut = true
			active_p.coins += BoardLogicService.NORMAL_REWARD_COINS
			AudioManager.play_sfx("res://assets/audio/sfx/sfx_correct.wav")
			AudioManager.play_praise()
			_set_status("Atajo desbloqueado! +%d monedas. Ahora tomas la ruta corta." % BoardLogicService.NORMAL_REWARD_COINS)
			_snap_player_to_tile(active_p)
			_persist_active_player()
			_check_and_unlock_achievements({"event": "shortcut_unlocked"})
			_refresh_hud()
			if _is_party_mode:
				_advance_party_turn_or_finish("")
			else:
				_state = TurnState.IDLE
				_update_roll_button()
		else:
			active_p.took_shortcut = false
			var rollback_branch: int = BoardLogicService.compute_rollback_tile(
				active_p.current_tile,
				active_p.previous_tile,
				_last_dice
			)
			active_p.current_tile = rollback_branch
			AudioManager.play_sfx("res://assets/audio/sfx/sfx_wrong.wav")
			AudioManager.play_encouragement()
			_set_status("Sigue practicando. Regresas a la casilla %d." % rollback_branch)
			_persist_active_player()
			_refresh_hud()
			_tween_player_to_tile(active_p, rollback_branch, false)
			if _is_party_mode:
				_advance_party_turn_or_finish("")
		return

	# Casilla normal
	if result.won:
		active_p.coins += BoardLogicService.NORMAL_REWARD_COINS
		AudioManager.play_sfx("res://assets/audio/sfx/sfx_correct.wav")
		AudioManager.play_praise()
		_set_status("Muy bien! Aseguras la casilla %d (+%d monedas)." % [active_p.current_tile, BoardLogicService.NORMAL_REWARD_COINS])
		_persist_active_player()
		_check_and_unlock_achievements({})
		_refresh_hud()
		if _is_party_mode:
			_advance_party_turn_or_finish("")
		else:
			_state = TurnState.IDLE
			_update_roll_button()
	else:
		var rollback_tile: int = BoardLogicService.compute_rollback_tile(
			active_p.current_tile,
			active_p.previous_tile,
			_last_dice
		)
		active_p.current_tile = rollback_tile
		AudioManager.play_sfx("res://assets/audio/sfx/sfx_wrong.wav")
		AudioManager.play_encouragement()
		_set_status("Buen intento. Retrocedes a la casilla %d para reforzar." % rollback_tile)
		_persist_active_player()
		_refresh_hud()
		_tween_player_to_tile(active_p, rollback_tile, false)
		if _is_party_mode:
			_advance_party_turn_or_finish("")


func _on_exam_summary_continue() -> void:
	var active_p: BoardPlayerState = get_active_player()
	if active_p == null:
		_state = TurnState.IDLE
		_update_roll_button()
		return

	active_p.pending_challenge = false
	active_p.in_final_exam = false
	active_p.exam_correct = 0
	active_p.exam_answered = 0
	active_p.exam_history = []

	if _pending_exam_passed:
		active_p.coins += _pending_exam_reward
		active_p.current_tile = 0
		active_p.previous_tile = 0
		active_p.took_shortcut = false
		_persist_active_player()
		if _pending_exam_achievement > 0:
			PersistenceService.unlock_achievement(SessionManager.current_profile, _pending_exam_achievement)
			if achievement_toast != null:
				achievement_toast.show_achievements_by_ids([_pending_exam_achievement])
		_check_and_unlock_achievements({"event": "exam_passed", "perfect": _pending_exam_perfect})
		AudioManager.play_sfx("res://assets/audio/sfx/sfx_correct.wav")
		AudioManager.play_praise()
		_set_status("Felicidades! Completaste el Valle Prehistorico (+%d monedas)." % _pending_exam_reward)
	else:
		var back_tile: int = BoardLogicService.compute_rollback_tile(
			active_p.current_tile,
			active_p.previous_tile,
			_last_dice
		)
		active_p.current_tile = back_tile
		_persist_active_player()
		AudioManager.play_sfx("res://assets/audio/sfx/sfx_wrong.wav")
		AudioManager.play_encouragement()
		_set_status("Vuelve a intentarlo! Retrocedes a la casilla %d para practicar." % back_tile)

	_snap_player_to_tile(active_p)
	_refresh_hud()
	if _is_party_mode:
		if _pending_exam_passed:
			_advance_party_turn_or_finish("%s supero el Arco del Valle!" % active_p.display_name)
		else:
			_advance_party_turn_or_finish("")
		return
	_state = TurnState.IDLE
	_update_roll_button()


func _record_party_turn_stats(p_state: BoardPlayerState, result: MinigameResult) -> void:
	var score: Dictionary = PartyMatchService.score_turn_result(result)
	var st: Dictionary = _party_stats.get(p_state.player_id, {"points": 0, "turns": 0, "wins": 0, "total_time": 0.0}) as Dictionary
	st["points"] = int(st.get("points", 0)) + int(score.get("points_earned", 0))
	st["turns"] = int(st.get("turns", 0)) + 1
	st["wins"] = int(st.get("wins", 0)) + (1 if result.won else 0)
	st["total_time"] = float(st.get("total_time", 0.0)) + maxf(0.1, result.elapsed_sec)
	_party_stats[p_state.player_id] = st


func _advance_party_turn_or_finish(win_reason: String) -> void:
	var finish_reason: String = win_reason
	if finish_reason.is_empty():
		var next_idx: int = active_player_index + 1
		if next_idx >= players.size():
			if _party_round >= _party_total_rounds:
				finish_reason = "Completadas las %d rondas del Modo Fiesta!" % _party_total_rounds
			else:
				_party_round += 1
				active_player_index = 0
		else:
			active_player_index = next_idx

	if not finish_reason.is_empty():
		_state = TurnState.PARTY_PODIUM
		_update_roll_button()
		var standings: Array[Dictionary] = PartyMatchService.compute_standings(players, _party_stats)
		if not standings.is_empty() and SessionManager.current_profile != null:
			SessionManager.current_profile.coins += int(standings[0].get("bonus_coins", 0))
			PersistenceService.save_profile(SessionManager.current_profile)
		AudioManager.play_sfx("res://assets/audio/sfx/sfx_achievement.wav")
		if party_podium_modal != null:
			party_podium_modal.show_podium(standings, finish_reason)
		return

	var next_p: BoardPlayerState = get_active_player()
	if next_p != null:
		_ensure_band_loaded(next_p.band_id)
		_set_status("Ronda %d / %d - Turno de %s (%s). Pulsa 'Lanzar Dado'!" % [_party_round, _party_total_rounds, next_p.display_name, next_p.band_id])
	_refresh_hud()
	_state = TurnState.IDLE
	_update_roll_button()


func _on_party_rematch() -> void:
	if _is_party_mode:
		SessionManager.active_party_config["match_seed"] = absi(int(Time.get_unix_time_from_system()) * 17 + 1337)
	SceneRouter.change_scene("res://features/board/board_25d.tscn", true)


func _on_party_exit_to_menu() -> void:
	_clear_active_minigame()
	SessionManager.clear_party_session()
	SceneRouter.change_scene(MAIN_MENU_SCENE, true)


func _persist_active_player() -> void:
	if _is_party_mode:
		return
	var active_p: BoardPlayerState = get_active_player()
	if active_p == null:
		return
	active_p.apply_to_profile(SessionManager.current_profile)
	PersistenceService.save_profile(SessionManager.current_profile)


func _check_and_unlock_achievements(event_info: Dictionary = {}) -> void:
	if _is_party_mode:
		return
	var total_collectibles: int = MetagameCatalogService.load_collectibles().size()
	var candidates: Array[int] = AchievementService.evaluate_unlocks(
		SessionManager.current_profile,
		total_collectibles,
		event_info
	)
	var unlocked_now: Array[int] = []
	for ach_id: int in candidates:
		if PersistenceService.unlock_achievement(SessionManager.current_profile, ach_id):
			unlocked_now.append(ach_id)
	if not unlocked_now.is_empty() and achievement_toast != null:
		achievement_toast.show_achievements_by_ids(unlocked_now)


func _refresh_hud() -> void:
	var active_p: BoardPlayerState = get_active_player()
	if active_p == null or _board == null:
		return
	var max_tile: int = _board.get_max_tile(active_p.took_shortcut)
	if player_label != null:
		if _is_party_mode:
			player_label.text = "%s (R%d/%d)" % [active_p.display_name, _party_round, _party_total_rounds]
		else:
			player_label.text = active_p.display_name
	if tile_label != null:
		tile_label.text = "Casilla %d / %d" % [active_p.current_tile, max_tile]
	if coins_label != null:
		coins_label.text = "Monedas: %d" % active_p.coins
	if difficulty_label != null:
		difficulty_label.text = "Nivel: %s" % BoardLogicService.get_difficulty_label(active_p.difficulty)
	if route_label != null:
		route_label.text = "Ruta: %s" % ("Atajo" if active_p.took_shortcut else "Principal")


func _set_status(msg: String) -> void:
	if status_label != null:
		status_label.text = msg


func _update_roll_button() -> void:
	if roll_button != null:
		roll_button.disabled = (_state != TurnState.IDLE)
