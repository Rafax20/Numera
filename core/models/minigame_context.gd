class_name MinigameContext
extends RefCounted

## Contrato de entrada que el Tablero entrega a todo minijuego.

var minigame_id: String = ""
var level_band: String = "band_1"
var topic_ids: Array[String] = []
var difficulty: int = 0
var target_hits: int = 3
var max_lives: int = 3
var questions: Array[QuestionData] = []
var theme_id: String = "dino_valley"
var match_seed: int = 0
var player_id: String = "default"
