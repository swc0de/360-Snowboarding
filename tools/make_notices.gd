extends SceneTree
## Writes the licence notices that have to travel with the game: the engine's own
## and those of the libraries inside it.
## godot --headless --path . --script res://tools/make_notices.gd -- <file>


func _initialize() -> void:
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	f.store_line("360 Snowboarding was made with Godot Engine (https://godotengine.org).\nIts models, textures, sounds and music are original.\n")
	f.store_line("==== Godot Engine ====\n\n" + Engine.get_license_text())
	f.store_line("==== Libraries used by the engine ====\n")
	for part in Engine.get_copyright_info():
		f.store_line("- " + part.name)
		for q: Dictionary in part.parts:
			for who: String in q.copyright:
				f.store_line("    (c) " + who)
			f.store_line("    Licence: " + q.license)
	var texts := Engine.get_license_info()
	for name: String in texts:
		f.store_line("\n==== " + name + " ====\n\n" + texts[name])
	quit()
