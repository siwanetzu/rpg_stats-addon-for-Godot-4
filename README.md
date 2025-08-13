Godot RPG Stats & Progression (Godot 4)

A lightweight, classless RPG stats and progression module for Godot 4.

- Primary attributes: STR, DEX, VIT, INT, MAG, AGI
- Derived snapshot: MAX_HP, MAX_MP, HP/MP regen, MOVE_SPEED, damage multipliers, crits, placeholders for defenses
- Modifier model: flat, percent-add, percent-mult stages
- PlayerData: level, XP, stat points, JSON persistence

Installation

- Copy the `addons/rpg_stats` folder into your project.
- Optionally enable as a plugin if you add a `plugin.cfg` (not required).

Core Scripts

- `Scripts/Stats/StatModifier.gd`: Resource defining a stat modification entry
- `Scripts/Stats/StatsLib.gd`: Math helpers and snapshot builder
- `Scripts/Stats/Stats.gd`: Simple HP/MP container with signals
- `Scripts/PlayerData.gd`: Level/XP, primary stats, derived formulas, save/load

Usage

1) Add a `Stats` node to your unit scene.
2) Create a `PlayerData` node (autoload or instance) and configure exports if desired.
3) On boot or when stats change, call `PlayerData.apply_to_stats(stats_node)`.
4) Optionally read the full derived totals via `PlayerData.get_stats_snapshot()`.

Example (GDScript):

```gdscript
var pd := PlayerData.new()
add_child(pd)
var stats := $Stats
pd.apply_to_stats(stats)
var snap := pd.get_stats_snapshot()
print(snap["MAX_HP"], snap["PHYS_DMG_MULT"]) 
```

Customization

- Tweak formula parameters on `PlayerData` exports (`base_hp`, `hp_per_vit`, etc.).
- Add new secondaries inside `StatsLib.snapshot_from_primary` and consume them in your game.
- Use `StatModifier` to inject equipment or buff/debuff effects.

Persistence

`PlayerData` persists to `user://rpg_stats_playerdata.json` by default. Override `save_path` export if needed.

License

MIT — see `LICENSE`.


