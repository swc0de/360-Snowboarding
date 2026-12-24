extends SceneTree
## Saves made under the game's old name come along, once, and are not harmed.
## Needs an empty data folder of its own, which tests/run.sh gives it.
## XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --script res://tests/saves.gd

var _bad := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(label: String, ok: bool) -> void:
	_bad += 0 if ok else 1
	print("  %s %s" % ["ok  " if ok else "FAIL", label])


func _run() -> void:
	var here := OS.get_user_data_dir()
	var old := here.get_base_dir().path_join(Settings.OLD_NAME)
	if DirAccess.dir_exists_absolute(old) or FileAccess.file_exists(Settings.PATH):
		print("RESULT: FAILED, there are real saves here")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(old)
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "music", 3)
	cfg.set_value("bindings", "jump", ["k:G", "b:0"])
	cfg.save(old.path_join("settings.cfg"))
	cfg = ConfigFile.new()
	cfg.set_value("race", "emberwood", 61.25)
	cfg.save(old.path_join("records.cfg"))
	var ghost := FileAccess.open_compressed(old.path_join("ghost_emberwood.dat"), FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	ghost.store_var({version = Ghost.VERSION, data = PackedFloat32Array([1.0, 2.0])})
	ghost.close()
	FileAccess.open(old.path_join("notes.txt"), FileAccess.WRITE).store_string("not ours")
	Settings.read()
	Bindings.install(1)
	_check("the folder is named after the game", here.get_file() == "360 Snowboarding")
	_check("options come along", Settings.music == 3)
	_check("so do changed keys", Bindings.first("jump", false) == "k:G")
	_check("and records", Records.best("race", "emberwood") == 61.25)
	_check("and ghosts", Records.load_ghost("emberwood").get("data", PackedFloat32Array()).size() == 2)
	_check("nothing else does", not FileAccess.file_exists("user://notes.txt"))
	Records.erase()
	Settings._read = false
	Settings._carry_over()
	_check("erased records stay erased", Records.best("race", "emberwood") == 0.0)
	_check("the old folder is untouched", DirAccess.get_files_at(old).size() == 4)
	print("RESULT: ", "PASS" if _bad == 0 else "FAILED")
	quit(1 if _bad else 0)
