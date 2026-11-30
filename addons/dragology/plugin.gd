@tool
extends EditorPlugin

const PLUGIN_NAME = "Dragology"

func _enter_tree() -> void:
    # Register autoloads if needed
    pass

func _exit_tree() -> void:
    pass

func _get_plugin_name() -> String:
    return PLUGIN_NAME
