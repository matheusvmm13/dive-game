class_name Quota
extends RefCounted

## Final scoring: points still banked after Dive 3 and any purchases.

const NONE := ""
const DEFEAT := "defeat"
const BRONZE := "bronze"
const SILVER := "silver"
const GOLD := "gold"

const BRONZE_MIN := 45
const SILVER_MIN := 65
const GOLD_MIN := 85


static func tier_for(points: int) -> String:
	if points >= GOLD_MIN:
		return GOLD
	if points >= SILVER_MIN:
		return SILVER
	if points >= BRONZE_MIN:
		return BRONZE
	return DEFEAT
