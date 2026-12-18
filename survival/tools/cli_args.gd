class_name CliArgs
extends RefCounted


static func parse(user_args: PackedStringArray) -> Dictionary:
	var result := {
		"mode": "play",
		"seed": 1,
		"record": "",
		"replay": "",
		"config": "",
		"output": "user://results",
	}
	var index := 0
	while index < user_args.size():
		var raw := String(user_args[index])
		if not raw.begins_with("--"):
			index += 1
			continue
		var key := raw.substr(2)
		var value := ""
		var has_inline := false
		var eq_index := key.find("=")
		if eq_index >= 0:
			value = key.substr(eq_index + 1)
			key = key.substr(0, eq_index)
			has_inline = true
		if not has_inline and index + 1 < user_args.size():
			var next := String(user_args[index + 1])
			if not next.begins_with("--"):
				value = next
				index += 1
		match key:
			"mode":
				if value == "play" or value == "replay" or value == "tournament":
					result["mode"] = value
			"seed":
				if value.is_valid_int():
					result["seed"] = int(value)
			"record":
				result["record"] = value
			"replay":
				result["replay"] = value
			"config":
				result["config"] = value
			"output":
				result["output"] = value
			_:
				pass
		index += 1
	return result
