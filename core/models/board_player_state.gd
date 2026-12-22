class_name BoardPlayerState
extends RefCounted

## Estado en memoria de un jugador en el tablero (preparado para 1-4 jugadores en Fase 8B).

var player_id: String = "default"
var display_name: String = "Jugador"
var token_color: Color = Color(0.95, 0.72, 0.25)
var band_id: String = "band_1"
var topic_id: String = "suma"
var practice_mode: String = "solo"
var current_tile: int = 0
var previous_tile: int = 0
var took_shortcut: bool = false
var pending_challenge: bool = false
var in_final_exam: bool = false
var difficulty: int = 0
var coins: int = 0
var exam_correct: int = 0
var exam_answered: int = 0
var exam_history: Array[Dictionary] = []
var token_node: Node3D = null


static func from_profile(
	profile: PlayerProfile,
	p_color: Color = Color(0.95, 0.72, 0.25)
) -> BoardPlayerState:
	var state := BoardPlayerState.new()
	if profile == null:
		return state
	state.player_id = profile.profile_id
	state.display_name = profile.display_name
	state.token_color = p_color
	state.band_id = profile.active_band_id
	state.topic_id = profile.active_topic_id
	state.practice_mode = profile.practice_mode
	state.current_tile = maxi(0, profile.current_tile)
	state.previous_tile = maxi(0, profile.previous_tile)
	state.took_shortcut = profile.took_shortcut
	state.pending_challenge = profile.pending_challenge
	state.in_final_exam = profile.in_final_exam
	state.difficulty = clampi(profile.difficulty, 0, 2)
	state.coins = maxi(0, profile.coins)
	state.exam_correct = maxi(0, profile.exam_correct)
	state.exam_answered = maxi(0, profile.exam_answered)
	state.exam_history = []
	return state


func apply_to_profile(profile: PlayerProfile) -> void:
	if profile == null:
		return
	profile.active_band_id = band_id
	profile.active_topic_id = topic_id
	profile.practice_mode = practice_mode
	profile.current_tile = maxi(0, current_tile)
	profile.previous_tile = maxi(0, previous_tile)
	profile.took_shortcut = took_shortcut
	profile.pending_challenge = pending_challenge
	profile.in_final_exam = in_final_exam
	profile.difficulty = clampi(difficulty, 0, 2)
	profile.coins = maxi(0, coins)
	profile.exam_correct = maxi(0, exam_correct)
	profile.exam_answered = maxi(0, exam_answered)
