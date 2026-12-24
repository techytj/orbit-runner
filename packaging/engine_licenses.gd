extends SceneTree
## Writes the licences of the engine and everything built into it: godot -s packaging/engine_licenses.gd -- OUT
func _init() -> void:
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	f.store_line("Orbit Runner is made with the Godot Engine, https://godotengine.org\n\n" + Engine.get_license_text())
	f.store_line("\n\nThe engine includes these components:\n")
	for c: Dictionary in Engine.get_copyright_info():
		f.store_line(c.name)
		for p: Dictionary in c.parts:
			for who: String in p.copyright: f.store_line("    Copyright " + who)
			f.store_line("    Licence: " + p.license)
	var all := Engine.get_license_info()
	for k: String in all: f.store_line("\n\n==== %s ====\n\n%s" % [k, all[k]])
	quit()
