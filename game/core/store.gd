class_name Store
## Files of the player. The new one is written aside first, so that a power cut never leaves half of it.

const ASIDE := ".new"

static func write(path: String, data: Dictionary) -> void:
	var file := FileAccess.open(path + ASIDE, FileAccess.WRITE)
	if file == null: return
	var done := file.store_string(JSON.stringify(data))
	file.close()
	if done: DirAccess.rename_absolute(path + ASIDE, path)      # when something holds the old one, read() still finds this

static func exists(path: String) -> bool: return FileAccess.file_exists(path) or FileAccess.file_exists(path + ASIDE)

## What was saved, or an empty dictionary. One aside that is whole is newer: the change of names did not happen.
static func read(path: String) -> Dictionary:
	for one in [path + ASIDE, path]:
		if not FileAccess.file_exists(one): continue
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(one)) == OK and json.data is Dictionary: return json.data
	return {}
