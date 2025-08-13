extends Resource

@export var stat: StringName
@export var mode: StringName # "flat", "percent_add", "percent_mult"
@export var value: float = 0.0
@export var tags: Array[StringName] = [] # e.g., ["global"], ["local", "weapon"]
@export var source_id: StringName = "" # optional identifier for debugging/stacks

func is_valid() -> bool:
	return stat != "" and (mode == "flat" or mode == "percent_add" or mode == "percent_mult")

func to_dict() -> Dictionary:
	return {
		"stat": stat,
		"mode": mode,
		"value": value,
		"tags": tags.duplicate(),
		"source_id": source_id
	}


