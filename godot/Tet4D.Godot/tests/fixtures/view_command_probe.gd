extends "res://scripts/app/trace_replay_app.gd"

# Records every VIEW command the app executes, whichever input path asked.
var view_commands: Array = []


func _execute_view_command(command: String) -> bool:
	var handled := super._execute_view_command(command)
	if handled:
		view_commands.append(command)
	return handled
