class_name Store
## Files of the player. The new one is written aside first, so that a power cut never leaves half of it.

const ASIDE := ".new"

static func write(path: String, data: Dictionary) -> void:
	var file := FileAccess.open(path + ASIDE, FileAccess.WRITE)
	if file == null: return
	var done := file.store_string(JSON.stringify(data))
	file.close()
	if done: DirAccess.rename_absolute(path + ASIDE, path)

static func exists(path: String) -> bool: return FileAccess.file_exists(path) or FileAccess.file_exists(path + ASIDE)

## What was saved, or an empty dictionary. If the change of names was cut short, the one aside is whole.
static func read(path: String) -> Dictionary:
	for one in [path, path + ASIDE]:
		if not FileAccess.file_exists(one): continue
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(one)) == OK and json.data is Dictionary: return json.data
	return {}
