extends Node

## Lightweight stats computation helpers.
## Supports primary → derived formulas and combining modifiers with flat/percent-add/percent-mult stages.

enum Stage { FLAT = 0, PERCENT_ADD = 1, PERCENT_MULT = 2 }

static func combine(base_value: float, modifiers: Array) -> float:
	var flat_sum := 0.0
	var percent_add_sum := 0.0
	var percent_mult_product := 1.0
	for m in modifiers:
		if not m or not m.is_valid():
			continue
		match String(m.mode):
			"flat":
				flat_sum += m.value
			"percent_add":
				percent_add_sum += m.value
			"percent_mult":
				percent_mult_product *= (1.0 + m.value)
			_:
				pass
	var v := base_value + flat_sum
	v += floor(v * percent_add_sum)
	v *= percent_mult_product
	return v

static func eval_with_mods(base_val: float, stat_name: String, mods_by_stat: Dictionary) -> float:
	var mods: Array = mods_by_stat.get(stat_name, []) as Array
	return combine(base_val, mods)

static func snapshot_from_primary(primary: Dictionary, extra_mods: Array) -> Dictionary:
	# primary contains STR/DEX/VIT/INT/MAG/AGI totals
	# Return a dictionary of all derived secondaries for easy UI/usage.
	var STR := float(primary.get("STR", 0))
	var DEX := float(primary.get("DEX", 0))
	var VIT := float(primary.get("VIT", 0))
	var INTL := float(primary.get("INT", 0))
	var MAG := float(primary.get("MAG", 0))
	var AGI := float(primary.get("AGI", 0))

	# Baselines
	var base_hp: float = 100.0 + VIT * 2.2
	var base_mp: float = 50.0 + MAG * 2.2
	var base_move: float = 5.0 + AGI * 0.05
	var base_hp_regen: float = floor(VIT / 3.0)
	var base_mp_regen: float = floor(INTL / 3.0)
	var base_phys_dmg_mult: float = 1.0 + max(0.0, STR - 5.0) * 0.02
	var base_ranged_dmg_mult: float = 1.0 + max(0.0, AGI - 5.0) * 0.02
	var base_spell_power_mult: float = 1.0 + max(0.0, MAG - 5.0) * 0.02
	var base_attack_speed: float = 0.0 # as percent add
	var base_cast_speed: float = 0.0
	var base_accuracy: float = 0.0 + DEX * 1.0
	var base_dodge: float = clamp(AGI * 0.004, 0.0, 0.40) # ~0.4 cap

	var mods_by_stat: Dictionary = {}
	for m in extra_mods:
		if not m or not m.is_valid():
			continue
		var key := String(m.stat)
		if not mods_by_stat.has(key):
			mods_by_stat[key] = []
		mods_by_stat[key].append(m)

	var out := {}
	out["MAX_HP"] = int(round(eval_with_mods(base_hp, "MAX_HP", mods_by_stat)))
	out["MAX_MP"] = int(round(eval_with_mods(base_mp, "MAX_MP", mods_by_stat)))
	out["HP_REGEN"] = int(round(eval_with_mods(base_hp_regen, "HP_REGEN", mods_by_stat)))
	out["MP_REGEN"] = int(round(eval_with_mods(base_mp_regen, "MP_REGEN", mods_by_stat)))
	out["MOVE_SPEED"] = eval_with_mods(base_move, "MOVE_SPEED", mods_by_stat)

	# Offensive scalars (as multipliers or percents)
	out["PHYS_DMG_MULT"] = eval_with_mods(base_phys_dmg_mult, "PHYS_DMG_MULT", mods_by_stat)
	out["RANGED_DMG_MULT"] = eval_with_mods(base_ranged_dmg_mult, "RANGED_DMG_MULT", mods_by_stat)
	out["SPELL_POWER_MULT"] = eval_with_mods(base_spell_power_mult, "SPELL_POWER_MULT", mods_by_stat)
	out["ATTACK_SPEED_PCT"] = eval_with_mods(base_attack_speed, "ATTACK_SPEED_PCT", mods_by_stat)
	out["CAST_SPEED_PCT"] = eval_with_mods(base_cast_speed, "CAST_SPEED_PCT", mods_by_stat)
	out["ACCURACY"] = eval_with_mods(base_accuracy, "ACCURACY", mods_by_stat)
	out["DODGE_PCT"] = eval_with_mods(base_dodge, "DODGE_PCT", mods_by_stat)

	# Defensives (placeholders for future)
	out["DR"] = int(round(eval_with_mods(0.0, "DR", mods_by_stat)))
	out["MR"] = int(round(eval_with_mods(0.0, "MR", mods_by_stat)))
	out["PHYS_ABSORB_PCT"] = clamp(eval_with_mods(0.0, "PHYS_ABSORB_PCT", mods_by_stat), 0.0, 0.75)
	out["MAG_ABSORB_PCT"] = clamp(eval_with_mods(0.0, "MAG_ABSORB_PCT", mods_by_stat), 0.0, 0.75)
	out["ALL_RES_PCT"] = clamp(eval_with_mods(0.0, "ALL_RES_PCT", mods_by_stat), 0.0, 0.75)

	# Crits
	out["CRIT_CHANCE_PCT"] = clamp(eval_with_mods(0.0, "CRIT_CHANCE_PCT", mods_by_stat), 0.0, 0.60)
	out["CRIT_DAMAGE_PCT"] = clamp(eval_with_mods(0.0, "CRIT_DAMAGE_PCT", mods_by_stat), 0.0, 2.0)

	return out


