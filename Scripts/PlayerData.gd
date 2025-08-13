extends Node

# Signals
signal level_changed(new_level)
signal xp_changed(new_xp, xp_required)
signal stats_changed()
signal stat_points_changed(new_points)
signal inventory_changed()

# Core progression
var level: int = 1
var xp: int = 0
var stat_points: int = 0

# Core attributes
var strength: int = 5
var vitality: int = 5
var dexterity: int = 5
var intelligence: int = 5
var magic: int = 5
var agility: int = 5

# Inventory (simple placeholder)
var inventory: Array = []

@export var save_path: String = "user://rpg_stats_playerdata.json"

# Explicit preloads kept local to addon
const StatsLib = preload("res://addons/rpg_stats/Scripts/Stats/StatsLib.gd")
const StatModifier = preload("res://addons/rpg_stats/Scripts/Stats/StatModifier.gd")

# --- HP/MP formula parameters (classless) ---
@export var base_hp := 100.0
@export var hp_per_vit := 2.2
@export var base_mp := 50.0
@export var mp_per_mag := 2.2

# Equipment-modifiable bonuses (flat and percent)
var flat_hp_bonus: int = 0
var flat_mp_bonus: int = 0
var percent_hp_bonus: float = 0.0 # 0.10 = +10%
var percent_mp_bonus: float = 0.0 # 0.10 = +10%

# Flat regen bonuses (items can increase per-tick regen)
var flat_hp_regen_bonus: int = 0
var flat_mp_regen_bonus: int = 0

func _ready() -> void:
	if not is_in_group("player_data"):
		add_to_group("player_data")
	load_from_disk()

# --- Derived stat calculations ---
func get_max_health() -> int:
	var derived := base_hp + float(vitality) * hp_per_vit
	derived += float(flat_hp_bonus)
	derived += floor(derived * percent_hp_bonus)
	return int(round(derived))

func get_max_mana() -> int:
	var derived := base_mp + float(magic) * mp_per_mag
	derived += float(flat_mp_bonus)
	derived += floor(derived * percent_mp_bonus)
	return int(round(derived))

func get_hp_regen_per_tick() -> int:
	return max(0, int(floor(vitality / 3.0)) + flat_hp_regen_bonus)

func get_mp_regen_per_tick() -> int:
	return max(0, int(floor(intelligence / 3.0)) + flat_mp_regen_bonus)

func get_move_speed() -> float:
	return 5.0 + float(agility) * 0.05

func get_xp_required_for_next_level() -> int:
	return 100 * max(1, level)

func award_xp(amount: int) -> void:
	if amount <= 0:
		return
	xp += amount
	var req := get_xp_required_for_next_level()
	while xp >= req:
		xp -= req
		_level_up()
		req = get_xp_required_for_next_level()
	_emit_progress_signals()
	save_to_disk()

func _level_up() -> void:
	level += 1
	stat_points += 5
	emit_signal("level_changed", level)
	emit_signal("stat_points_changed", stat_points)
	emit_signal("stats_changed")

func allocate_stat_points(delta_str: int, delta_vit: int, delta_dex: int, delta_int: int, delta_mag: int, delta_agi: int) -> bool:
	var total := delta_str + delta_vit + delta_dex + delta_int + delta_mag + delta_agi
	if total <= 0 or total > stat_points:
		return false
	strength += max(0, delta_str)
	vitality += max(0, delta_vit)
	dexterity += max(0, delta_dex)
	intelligence += max(0, delta_int)
	magic += max(0, delta_mag)
	agility += max(0, delta_agi)
	stat_points -= total
	emit_signal("stat_points_changed", stat_points)
	emit_signal("stats_changed")
	save_to_disk()
	return true

func apply_to_stats(stats: Node) -> void:
    if not stats:
        return
    var snap := get_stats_snapshot()
    if _has_property(stats, "max_health"):
        stats.set("max_health", int(snap.get("MAX_HP", get_max_health())))
    if _has_property(stats, "max_mana"):
        stats.set("max_mana", int(snap.get("MAX_MP", get_max_mana())))
    if _has_property(stats, "health") and _has_property(stats, "max_health"):
        stats.set("health", min(stats.get("health"), stats.get("max_health")))
    if _has_property(stats, "mana") and _has_property(stats, "max_mana"):
        stats.set("mana", min(stats.get("mana"), stats.get("max_mana")))
    if _has_property(stats, "move_speed"):
        stats.set("move_speed", float(snap.get("MOVE_SPEED", get_move_speed())))

func _has_property(obj: Object, prop_name: String) -> bool:
    var plist = obj.get_property_list()
    if not (plist is Array):
        return false
    for p in plist:
        if typeof(p) == TYPE_DICTIONARY and String(p.get("name", "")) == prop_name:
            return true
    return false

func get_stats_snapshot() -> Dictionary:
	var primary := {
		"STR": strength,
		"DEX": dexterity,
		"VIT": vitality,
		"INT": intelligence,
		"MAG": magic,
		"AGI": agility
	}
	var mods: Array = []
	if flat_hp_bonus != 0:
		var m := StatModifier.new()
		m.stat = "MAX_HP"
		m.mode = "flat"
		m.value = float(flat_hp_bonus)
		m.tags = ["global", "playerdata"]
		m.source_id = "PlayerData"
		mods.append(m)
	if percent_hp_bonus != 0.0:
		var m := StatModifier.new()
		m.stat = "MAX_HP"
		m.mode = "percent_add"
		m.value = float(percent_hp_bonus)
		m.tags = ["global", "playerdata"]
		m.source_id = "PlayerData"
		mods.append(m)
	if flat_mp_bonus != 0:
		var m := StatModifier.new()
		m.stat = "MAX_MP"
		m.mode = "flat"
		m.value = float(flat_mp_bonus)
		m.tags = ["global", "playerdata"]
		m.source_id = "PlayerData"
		mods.append(m)
	if percent_mp_bonus != 0.0:
		var m := StatModifier.new()
		m.stat = "MAX_MP"
		m.mode = "percent_add"
		m.value = float(percent_mp_bonus)
		m.tags = ["global", "playerdata"]
		m.source_id = "PlayerData"
		mods.append(m)
	if flat_hp_regen_bonus != 0:
		var m := StatModifier.new()
		m.stat = "HP_REGEN"
		m.mode = "flat"
		m.value = float(flat_hp_regen_bonus)
		m.tags = ["global", "playerdata"]
		m.source_id = "PlayerData"
		mods.append(m)
	if flat_mp_regen_bonus != 0:
		var m := StatModifier.new()
		m.stat = "MP_REGEN"
		m.mode = "flat"
		m.value = float(flat_mp_regen_bonus)
		m.tags = ["global", "playerdata"]
		m.source_id = "PlayerData"
		mods.append(m)
	return StatsLib.snapshot_from_primary(primary, mods)

func _emit_progress_signals() -> void:
	emit_signal("xp_changed", xp, get_xp_required_for_next_level())

# --- Persistence ---
func to_dict() -> Dictionary:
	return {
		"level": level,
		"xp": xp,
		"stat_points": stat_points,
		"strength": strength,
		"vitality": vitality,
		"dexterity": dexterity,
		"intelligence": intelligence,
		"magic": magic,
		"agility": agility,
		"inventory": inventory,
		"flat_hp_bonus": flat_hp_bonus,
		"flat_mp_bonus": flat_mp_bonus,
		"percent_hp_bonus": percent_hp_bonus,
		"percent_mp_bonus": percent_mp_bonus,
		"flat_hp_regen_bonus": flat_hp_regen_bonus,
		"flat_mp_regen_bonus": flat_mp_regen_bonus
	}

func from_dict(data: Dictionary) -> void:
	level = int(data.get("level", level))
	xp = int(data.get("xp", xp))
	stat_points = int(data.get("stat_points", stat_points))
	strength = int(data.get("strength", strength))
	vitality = int(data.get("vitality", vitality))
	dexterity = int(data.get("dexterity", dexterity))
	intelligence = int(data.get("intelligence", intelligence))
	magic = int(data.get("magic", magic))
	agility = int(data.get("agility", agility))
	var inv = data.get("inventory", [])
	if inv is Array:
		inventory = inv.duplicate(true)
	flat_hp_bonus = int(data.get("flat_hp_bonus", flat_hp_bonus))
	flat_mp_bonus = int(data.get("flat_mp_bonus", flat_mp_bonus))
	percent_hp_bonus = float(data.get("percent_hp_bonus", percent_hp_bonus))
	percent_mp_bonus = float(data.get("percent_mp_bonus", percent_mp_bonus))
	flat_hp_regen_bonus = int(data.get("flat_hp_regen_bonus", flat_hp_regen_bonus))
	flat_mp_regen_bonus = int(data.get("flat_mp_regen_bonus", flat_mp_regen_bonus))
	_emit_progress_signals()
	emit_signal("stats_changed")

func save_to_disk() -> void:
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if not f:
		return
	var json := JSON.stringify(to_dict())
	f.store_string(json)
	f.flush()
	f.close()

func load_from_disk() -> void:
	if not FileAccess.file_exists(save_path):
		# First run; persist defaults
		save_to_disk()
		return
	var f := FileAccess.open(save_path, FileAccess.READ)
	if not f:
		return
	var text := f.get_as_text()
	f.close()
	if text == "":
		return
	var parsed = JSON.parse_string(text)
	if typeof(parsed) == TYPE_DICTIONARY:
		from_dict(parsed)


