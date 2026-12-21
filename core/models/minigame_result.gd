class_name MinigameResult
extends RefCounted

## Contrato de salida que todo minijuego emite al finalizar.

var minigame_id: String = ""
var won: bool = false
var hits: int = 0
var mistakes: int = 0
var elapsed_sec: float = 0.0
var attempts: Array[AttemptRecord] = []
var match_seed: int = 0
var player_id: String = "default"
