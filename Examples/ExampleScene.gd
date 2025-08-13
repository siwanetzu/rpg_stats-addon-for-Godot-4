extends Node

@onready var stats: Node = $Stats
var pd: Node

func _ready() -> void:
	pd = preload("res://addons/rpg_stats/Scripts/PlayerData.gd").new()
	add_child(pd)
	pd.apply_to_stats(stats)
	var snap := pd.get_stats_snapshot()
	print("Example MAX_HP=", snap.get("MAX_HP"), " PHYS_DMG_MULT=", snap.get("PHYS_DMG_MULT"))


