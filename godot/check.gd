extends SceneTree

# Load resources outside the main scene too, including unused GDScript files.
var checked := 0
var failed := false


func _initialize() -> void:
    check_directory("res://")
    print("Godot: checked %d resources" % checked)
    quit(1 if failed else 0)


func check_directory(path: String) -> void:
    if FileAccess.file_exists(path.path_join(".gdignore")):
        return
    var directory := DirAccess.open(path)
    if directory == null:
        push_error("Cannot open " + path)
        failed = true
        return
    for file in directory.get_files():
        if file.get_extension() in ["gd", "tscn", "tres"]:
            checked += 1
            if ResourceLoader.load(path.path_join(file)) == null:
                failed = true
    for subdir in directory.get_directories():
        if not subdir.begins_with(".") and not directory.is_link(subdir):
            check_directory(path.path_join(subdir))
