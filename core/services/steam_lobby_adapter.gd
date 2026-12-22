class_name SteamLobbyAdapter
extends RefCounted

## Adaptador desacoplado de Steam Lobbies / Networking Sockets (ADR-009).
## Funciona 100% offline cuando GodotSteam no esta cargado.

const PROTOCOL_VERSION: int = 1


static func get_transport_status() -> Dictionary:
	var has_steam: bool = Engine.has_singleton("Steam")
	if has_steam:
		return {
			"steam_available": true,
			"mode": "steam_lobby",
			"status_text": "GodotSteam detectado: listo para Steam Lobbies P2P (Fase 9).",
		}
	return {
		"steam_available": false,
		"mode": "local",
		"status_text": "Modo Local / Remote Play Together activo (GodotSteam opcional en Fase 9).",
	}


static func build_lobby_handshake(
	curriculum_fingerprint: String,
	host_name: String,
	match_seed: int,
	total_rounds: int
) -> Dictionary:
	return {
		"protocol_version": PROTOCOL_VERSION,
		"curriculum_fingerprint": curriculum_fingerprint.strip_edges(),
		"host_name": host_name.strip_edges(),
		"match_seed": match_seed,
		"total_rounds": clampi(total_rounds, 3, 20),
	}


static func validate_lobby_handshake(
	host_handshake: Dictionary,
	local_fingerprint: String
) -> Dictionary:
	if host_handshake.is_empty():
		return {"compatible": false, "reason": "Handshake vacio."}
	var remote_proto: int = int(host_handshake.get("protocol_version", -1))
	if remote_proto != PROTOCOL_VERSION:
		return {
			"compatible": false,
			"reason": "Version de protocolo distinta (%d != %d)." % [remote_proto, PROTOCOL_VERSION],
		}
	var remote_fp: String = str(host_handshake.get("curriculum_fingerprint", "")).strip_edges()
	var my_fp: String = local_fingerprint.strip_edges()
	if remote_fp.is_empty() or my_fp.is_empty() or remote_fp != my_fp:
		return {
			"compatible": false,
			"reason": "Banco de preguntas incompatible (%s != %s). Actualiza el juego." % [remote_fp, my_fp],
		}
	return {"compatible": true, "reason": "OK - bancos sincronizados."}


static func build_round_directive(
	round_index: int,
	minigame_id: String,
	match_seed: int,
	player_bands: Dictionary
) -> Dictionary:
	var round_seed: int = match_seed + maxi(1, round_index) * 1009
	return {
		"protocol_version": PROTOCOL_VERSION,
		"round_index": maxi(1, round_index),
		"minigame_id": minigame_id.strip_edges(),
		"round_seed": round_seed,
		"player_bands": player_bands.duplicate(true),
	}


static func verify_peer_result_packet(packet: Dictionary, expected_seed: int) -> bool:
	if packet.is_empty():
		return false
	var seed_val: int = int(packet.get("match_seed", 0))
	var pid: String = str(packet.get("player_id", "")).strip_edges()
	var elapsed: float = float(packet.get("elapsed_sec", -1.0))
	return seed_val == expected_seed and not pid.is_empty() and elapsed > 0.0
