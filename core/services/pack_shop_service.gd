class_name PackShopService
extends RefCounted

## Logica pura de la tienda de sobres coleccionables (sin acceso a disco ni UI).

const PACK_COST_COINS: int = 20
const CARDS_PER_PACK: int = 3
const DUPLICATE_REFUND_COINS: int = 5


static func can_afford_pack(profile: PlayerProfile, cost: int = PACK_COST_COINS) -> bool:
	if profile == null:
		return false
	return profile.coins >= maxi(0, cost)


static func open_pack(
	profile: PlayerProfile,
	catalog: Array[Dictionary],
	seed_value: int = 0,
	cost: int = PACK_COST_COINS
) -> Dictionary:
	if profile == null:
		return {"ok": false, "error": "Perfil invalido."}
	if catalog.is_empty():
		return {"ok": false, "error": "El catalogo de laminas esta vacio."}
	var safe_cost: int = maxi(0, cost)
	if profile.coins < safe_cost:
		return {"ok": false, "error": "Necesitas %d monedas para abrir un sobre." % safe_cost}

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	if seed_value != 0:
		rng.seed = seed_value
	else:
		rng.randomize()

	profile.coins -= safe_cost

	var owned_set: Dictionary = {}
	for existing_id: int in profile.collectibles_owned:
		owned_set[existing_id] = true

	var missing_pool: Array[Dictionary] = []
	for entry: Dictionary in catalog:
		var cid: int = int(entry.get("id", 0))
		if cid > 0 and not owned_set.has(cid):
			missing_pool.append(entry)

	var drawn_items: Array[Dictionary] = []
	var new_ids: Array[int] = []
	var duplicate_ids: Array[int] = []
	var refund_coins: int = 0

	for slot: int in range(CARDS_PER_PACK):
		var chosen: Dictionary
		if slot == 0 and not missing_pool.is_empty():
			chosen = _pick_weighted(missing_pool, rng)
		else:
			chosen = _pick_weighted(catalog, rng)

		var cid: int = int(chosen.get("id", 0))
		var is_new: bool = cid > 0 and not owned_set.has(cid)
		if is_new:
			owned_set[cid] = true
			new_ids.append(cid)
		else:
			duplicate_ids.append(cid)
			refund_coins += DUPLICATE_REFUND_COINS

		var card_info: Dictionary = chosen.duplicate(true)
		card_info["is_new"] = is_new
		card_info["refund_coins"] = 0 if is_new else DUPLICATE_REFUND_COINS
		drawn_items.append(card_info)

	profile.coins += refund_coins

	return {
		"ok": true,
		"error": "",
		"drawn_items": drawn_items,
		"new_ids": new_ids,
		"duplicate_ids": duplicate_ids,
		"refund_coins": refund_coins,
		"remaining_coins": profile.coins,
	}


static func _rarity_weight(rarity: String) -> int:
	match rarity.strip_edges().to_lower():
		"epico":
			return 10
		"raro":
			return 30
		_:
			return 60


static func _pick_weighted(pool: Array[Dictionary], rng: RandomNumberGenerator) -> Dictionary:
	var total_weight: int = 0
	for item: Dictionary in pool:
		total_weight += _rarity_weight(str(item.get("rarity", "comun")))
	if total_weight <= 0:
		return pool[0]
	var roll: int = rng.randi_range(1, total_weight)
	var acc: int = 0
	for item: Dictionary in pool:
		acc += _rarity_weight(str(item.get("rarity", "comun")))
		if roll <= acc:
			return item
	return pool[pool.size() - 1]
