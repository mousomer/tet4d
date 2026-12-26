extends RefCounted

class_name DesignExportTransport

# Platform transport for an already generated nomination bundle.
#
#     DesignExportBundle  ->  preset.json / comparison_summary.json /
#                             DESIGN_PROPOSAL.md   (platform neutral)
#                       |
#     DesignExportTransport
#                       +-- desktop  : reveal the directory in the file manager
#                       +-- Android  : system document picker
#                       +-- iPadOS   : Files-app visible Documents directory
#
# This class never inspects, rewrites, or re-schemas bundle contents. It only
# moves the finished bundle somewhere a human can reach on the current
# platform, so an installed application never requires repository access to
# retrieve a nominated design.

const OperationResult = preload("res://scripts/operation_result.gd")
const DesignPlatformProfileScript = preload("res://scripts/platform/design_platform_profile.gd")

const ARCHIVE_EXTENSION := ".tet4ddesign.zip"

var _profile


func _init(profile = null) -> void:
	_profile = profile if profile != null else DesignPlatformProfileScript.new()


func profile():
	return _profile


# Deterministic single-file archive of the bundle directory. Entry order is
# sorted and relative, so two hosts archiving identical bundle contents produce
# byte-comparable member lists.
func portable_archive(bundle_directory: String, archive_path: String = "") -> Dictionary:
	var source := bundle_directory.trim_suffix("/")
	# Every filesystem operation here uses the globalized absolute path.
	# `DirAccess.open()` given a `user://` path can return a handle rooted at the
	# project directory instead of failing, which would silently archive the
	# wrong tree. Absolute paths remove that ambiguity on every platform.
	var absolute_source := ProjectSettings.globalize_path(source)
	if source.is_empty() or not DirAccess.dir_exists_absolute(absolute_source):
		return OperationResult.failure("A generated bundle directory is required before it can be shared.")
	var members := _collect_members(absolute_source)
	if members.is_empty():
		return OperationResult.failure("The bundle directory contains no files to share.")
	var destination := archive_path if not archive_path.is_empty() else "%s%s" % [source, ARCHIVE_EXTENSION]
	var packer := ZIPPacker.new()
	var open_error := packer.open(ProjectSettings.globalize_path(destination), ZIPPacker.APPEND_CREATE)
	if open_error != OK:
		return OperationResult.failure("Portable design archive could not be created (error %s)." % open_error)
	var bundle_name := absolute_source.get_file()
	for member in members:
		var handle := FileAccess.open(absolute_source.path_join(str(member)), FileAccess.READ)
		if handle == null:
			packer.close()
			return OperationResult.failure("Portable design archive could not read %s." % str(member))
		var bytes := handle.get_buffer(handle.get_length())
		handle.close()
		packer.start_file("%s/%s" % [bundle_name, str(member)])
		packer.write_file(bytes)
		packer.close_file()
	var close_error := packer.close()
	if close_error != OK:
		return OperationResult.failure("Portable design archive could not be finalised (error %s)." % close_error)
	return OperationResult.success({
		"archive_path": destination,
		"members": members,
		"entry_count": members.size(),
	})


# What externalisation will do on this platform, resolved without performing
# any OS call so it can be asserted headlessly.
func share_plan(archive_path: String, bundle_directory: String) -> Dictionary:
	var transport := str(_profile.export_transport_id())
	var target := archive_path if _profile.requires_portable_archive() else bundle_directory
	return {
		"transport": transport,
		"target": target,
		"requires_native_dialog": transport == DesignPlatformProfileScript.TRANSPORT_SYSTEM_DOCUMENT_PICKER,
		"user_accessible_without_repository": true,
		"hint": str(_profile.user_facing_export_hint()),
	}


# Documents root that the platform exposes to the user. On iOS the exported
# Info.plist marks this directory as file-sharing enabled, which is what makes
# it visible in the Files app without any native plugin.
func user_visible_root() -> String:
	if str(_profile.export_transport_id()) == DesignPlatformProfileScript.TRANSPORT_FILES_APP_DOCUMENTS:
		var documents := OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
		if not documents.strip_edges().is_empty():
			return documents
	return ProjectSettings.globalize_path("user://")


func publish(bundle_directory: String) -> Dictionary:
	if not _profile.requires_portable_archive():
		return OperationResult.success({
			"archive_path": "",
			"plan": share_plan("", bundle_directory),
		})
	var archived := portable_archive(bundle_directory)
	if not bool(archived.get("ok", false)):
		return archived
	var archive_path := str(archived.get("archive_path", ""))
	var visible := _install_into_user_visible_root(archive_path)
	if not bool(visible.get("ok", false)):
		return visible
	var published := str(visible.get("archive_path", archive_path))
	return OperationResult.success({
		"archive_path": published,
		"entry_count": archived.get("entry_count", 0),
		"plan": share_plan(published, bundle_directory),
	})


# Performs the actual OS handoff. Returns a structured refusal rather than
# failing hard when the mechanism is unavailable (headless CI, for example), so
# nomination itself is never blocked by transport.
#
# A system document picker answers later: the result says `pending`, and
# `on_saved` receives the final result once the archive is written, the player
# cancels, or the write fails.
func execute_share(archive_path: String, bundle_directory: String, on_saved: Callable = Callable()) -> Dictionary:
	var plan := share_plan(archive_path, bundle_directory)
	var transport := str(plan.get("transport", ""))
	var target := str(plan.get("target", ""))
	if transport == DesignPlatformProfileScript.TRANSPORT_SYSTEM_DOCUMENT_PICKER:
		if not _has_document_picker():
			return OperationResult.failure("This device has no system document picker; the archive is at %s." % target)
		var opened := _show_document_picker(target, func(accepted: bool, paths: PackedStringArray, _filter: int) -> void:
			var saved := _save_to_picked_path(target, paths[0]) if accepted and not paths.is_empty() \
				else OperationResult.failure("Sharing was cancelled; the archive is still at %s." % target)
			if on_saved.is_valid():
				on_saved.call(saved)
		)
		if opened != OK:
			return OperationResult.failure("The system document picker could not open (error %s); the archive is at %s." % [opened, target])
		return OperationResult.success({"mechanism": transport, "target": target, "pending": true})
	if transport == DesignPlatformProfileScript.TRANSPORT_FILES_APP_DOCUMENTS:
		# The archive already lives in the file-sharing enabled Documents
		# directory; no further OS call is needed to make it reachable.
		return OperationResult.success({"mechanism": transport, "target": target})
	if OS.has_method("shell_show_in_file_manager"):
		OS.shell_show_in_file_manager(ProjectSettings.globalize_path(target), true)
		return OperationResult.success({"mechanism": transport, "target": target})
	OS.shell_open("file://%s" % ProjectSettings.globalize_path(target))
	return OperationResult.success({"mechanism": transport, "target": target})


func _has_document_picker() -> bool:
	return DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE)


func _show_document_picker(target: String, on_answer: Callable) -> Error:
	return DisplayServer.file_dialog_show(
		"Save Tet4D design nomination",
		target.get_base_dir(),
		target.get_file(),
		false,
		DisplayServer.FILE_DIALOG_MODE_SAVE_FILE,
		["*.zip"],
		on_answer
	)


# Android answers with a content URI, which FileAccess can write to but
# DirAccess cannot copy to.
func _save_to_picked_path(archive_path: String, picked_path: String) -> Dictionary:
	var bytes := FileAccess.get_file_as_bytes(archive_path)
	if bytes.is_empty():
		return OperationResult.failure("The archive at %s could not be read." % archive_path)
	var file := FileAccess.open(picked_path, FileAccess.WRITE)
	if file == null:
		return OperationResult.failure("The chosen file could not be opened (error %s); the archive is still at %s." % [FileAccess.get_open_error(), archive_path])
	file.store_buffer(bytes)
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		return OperationResult.failure("The chosen file could not be written (error %s); the archive is still at %s." % [write_error, archive_path])
	return OperationResult.success({"saved_path": picked_path})


func _install_into_user_visible_root(archive_path: String) -> Dictionary:
	var root := user_visible_root()
	var absolute_archive := ProjectSettings.globalize_path(archive_path)
	if root.is_empty() or absolute_archive.get_base_dir() == root.trim_suffix("/"):
		return OperationResult.success({"archive_path": archive_path})
	var destination := root.trim_suffix("/").path_join(absolute_archive.get_file())
	if DirAccess.copy_absolute(absolute_archive, destination) != OK:
		# A non-writable documents root is not a nomination failure; the caller
		# still has the application-private archive.
		return OperationResult.success({"archive_path": archive_path})
	return OperationResult.success({"archive_path": destination})


# `directory` must already be a globalized absolute path.
static func _collect_members(directory: String) -> Array:
	var members: Array = []
	var listing := DirAccess.open(directory)
	if listing == null:
		return members
	listing.list_dir_begin()
	var entry := listing.get_next()
	while not entry.is_empty():
		if not listing.current_is_dir():
			members.append(entry)
		entry = listing.get_next()
	listing.list_dir_end()
	members.sort()
	return members
