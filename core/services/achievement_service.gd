class_name AchievementService
extends RefCounted

## Evaluacion pura de desbloqueo de logros (mapeados 1:1 con Steamworks).

const ACH_VALLEY_CLEAR: int = 1
const ACH_PERFECT_EXAM: int = 2
const ACH_SHORTCUT_MASTER: int = 3
const ACH_FIRST_PACK: int = 4
const ACH_COLLECTOR_6: int = 5
const ACH_COLLECTOR_12: int = 6
const ACH_ALBUM_COMPLETE: int = 7
const ACH_COIN_SAVER: int = 8
const COIN_SAVER_TARGET: int = 100


static func evaluate_unlocks(
	profile: PlayerProfile,
	total_collectibles: int,
	event_info: Dictionary = {}
) -> Array[int]:
	var newly_unlocked: Array[int] = []
	if profile == null:
		return newly_unlocked

	var event_name: String = str(event_info.get("event", "")).strip_edges().to_lower()
	if event_name == "exam_passed":
		_try_add(profile, newly_unlocked, ACH_VALLEY_CLEAR)
		if bool(event_info.get("perfect", false)):
			_try_add(profile, newly_unlocked, ACH_PERFECT_EXAM)
	elif event_name == "shortcut_unlocked":
		_try_add(profile, newly_unlocked, ACH_SHORTCUT_MASTER)
	elif event_name == "pack_opened":
		_try_add(profile, newly_unlocked, ACH_FIRST_PACK)

	var owned_count: int = profile.collectibles_owned.size()
	if owned_count >= 6:
		_try_add(profile, newly_unlocked, ACH_COLLECTOR_6)
	if owned_count >= 12:
		_try_add(profile, newly_unlocked, ACH_COLLECTOR_12)
	if total_collectibles > 0 and owned_count >= total_collectibles:
		_try_add(profile, newly_unlocked, ACH_ALBUM_COMPLETE)
	if profile.coins >= COIN_SAVER_TARGET:
		_try_add(profile, newly_unlocked, ACH_COIN_SAVER)

	newly_unlocked.sort()
	return newly_unlocked


static func _try_add(profile: PlayerProfile, bucket: Array[int], ach_id: int) -> void:
	if not profile.achievements_owned.has(ach_id) and not bucket.has(ach_id):
		bucket.append(ach_id)
