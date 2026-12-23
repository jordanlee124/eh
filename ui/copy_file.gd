## Hands a copy of a universe to the player as a file, and takes one back. In a browser that is a
## download and a file picker. On a computer it is the usual save and open windows.
class_name CopyFile
extends RefCounted

## Kept so that the browser's answer has somewhere to arrive.
static var _on_picked: JavaScriptObject


static func offer(over: Node, text: String, file_name: String) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(text.to_utf8_buffer(), file_name, "application/octet-stream")
		return
	var dialog: FileDialog = _dialog(over, FileDialog.FILE_MODE_SAVE_FILE)
	dialog.current_file = file_name
	dialog.file_selected.connect(func(path: String) -> void:
		var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
		if file:
			file.store_string(text)
			file.close())


static func ask(over: Node, then: Callable) -> void:
	if not OS.has_feature("web"):
		_dialog(over, FileDialog.FILE_MODE_OPEN_FILE).file_selected.connect(func(path: String) -> void:
			then.call(FileAccess.get_file_as_string(path)))
		return
	_on_picked = JavaScriptBridge.create_callback(func(found: Array) -> void: then.call(str(found[0])))
	var page: JavaScriptObject = JavaScriptBridge.get_interface("window")
	page.ehPicked = _on_picked
	JavaScriptBridge.eval("""(() => {
		const input = document.createElement('input');
		input.type = 'file';
		input.onchange = () => input.files[0] && input.files[0].text().then(text => window.ehPicked(text));
		input.click();
	})()""", true)


static func _dialog(over: Node, mode: FileDialog.FileMode) -> FileDialog:
	var dialog: FileDialog = FileDialog.new()
	dialog.file_mode = mode
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.use_native_dialog = true
	dialog.filters = PackedStringArray(["*.universe"])
	over.add_child(dialog)
	dialog.close_requested.connect(dialog.queue_free)
	dialog.popup_centered(Vector2i(700, 500))
	return dialog
