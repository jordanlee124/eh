## Hands a copy of a universe to the player, and takes one back.
## On a computer that is the usual save and open windows. In a browser it is a small page over the
## game with the copy as text, because the game may sit inside a frame that blocks downloads, and
## because only a real text box can be copied from and pasted into on a phone.
class_name CopyFile
extends RefCounted

const PAGE: String = """((text, name, picked) => {
	document.getElementById('copies')?.remove();
	const make = (tag, words, css, into) => {
		const one = document.createElement(tag);
		one.textContent = words;
		one.style.cssText = css;
		into.append(one);
		return one;
	};
	const keeping = text !== null;
	const framed = window.top !== window.self;
	const cover = make('div', '', 'position:fixed;inset:0;z-index:9;display:grid;place-content:center;padding:16px;background:#000a', document.body);
	cover.id = 'copies';
	const card = make('div', '', 'box-sizing:border-box;width:min(420px,calc(100vw - 32px));display:grid;gap:12px;padding:20px;border-radius:18px;background:#151829;color:#f1ecdf;font:17px/1.4 system-ui,sans-serif', cover);
	card.setAttribute('role', 'dialog');
	card.setAttribute('aria-modal', 'true');
	const title = make('strong', keeping ? 'Keep a copy' : 'Open a copy', 'font-size:22px;font-weight:500', card);
	title.id = 'copies-title';
	card.setAttribute('aria-labelledby', title.id);
	const note = make('div', keeping ? 'This text is your whole universe. Paste it somewhere safe, such as a note to yourself.' : 'Paste the text you kept. It replaces the universe you have now.', 'color:#a9aac4', card);
	note.setAttribute('role', 'status');
	const box = make('textarea', '', 'box-sizing:border-box;width:100%;height:120px;resize:none;padding:10px;border:1px solid #a9aac466;border-radius:10px;background:#0b0d18;color:#f1ecdf;font:16px/1.3 monospace;touch-action:auto;word-break:break-all', card);
	box.setAttribute('aria-labelledby', title.id);
	box.spellcheck = false;
	box.autocapitalize = 'off';
	box.readOnly = keeping;
	box.value = text ?? '';
	const button = (words, colour, then) => {
		const one = make('button', words, `min-height:44px;border:0;border-radius:22px;background:${colour}22;color:${colour};font:16px system-ui,sans-serif;cursor:pointer`, card);
		one.onclick = then;
		return one;
	};
	const close = () => { cover.remove(); document.getElementById('canvas')?.focus(); };
	if (keeping) {
		button('Copy the text', '#ffe08a', async () => {
			let done = false;
			try { await navigator.clipboard.writeText(text); done = true; }
			catch { box.focus(); box.select(); box.setSelectionRange(0, text.length); done = document.execCommand('copy'); }
			note.textContent = done ? 'Copied. Now paste it somewhere safe.' : 'The browser would not copy it. It is selected, so copy it yourself.';
		});
		if (!framed) button('Save as a file', '#a9aac4', () => {
			const link = document.createElement('a');
			link.href = URL.createObjectURL(new Blob([text]));
			link.download = name;
			link.click();
			setTimeout(() => URL.revokeObjectURL(link.href), 60000);
		});
	} else {
		const hand = words => {
			if (picked(words)) close();
			else note.textContent = "That isn't a whole universe. Nothing has changed.";
		};
		button('Open it', '#ffe08a', () => hand(box.value));
		button('Choose a file', '#a9aac4', () => {
			const input = document.createElement('input');
			input.type = 'file';
			input.onchange = async () => input.files[0] && hand(await input.files[0].text());
			input.click();
		});
	}
	button('Close', '#a9aac4', close);
	cover.onkeydown = event => { if (event.key === 'Escape') close(); };
	box.focus({preventScroll: true});
})"""

## Kept so that the browser's answer has somewhere to arrive.
static var _on_picked: JavaScriptObject


static func offer(over: Node, text: String, file_name: String) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("%s(%s, %s, null)" % [PAGE, JSON.stringify(text), JSON.stringify(file_name)], true)
		return
	var dialog: FileDialog = _dialog(over, FileDialog.FILE_MODE_SAVE_FILE)
	dialog.current_file = file_name
	dialog.file_selected.connect(func(path: String) -> void:
		var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
		if file:
			file.store_string(text)
			file.close())


## then is given the text, and answers whether it was a whole universe.
static func ask(over: Node, then: Callable) -> void:
	if not OS.has_feature("web"):
		_dialog(over, FileDialog.FILE_MODE_OPEN_FILE).file_selected.connect(func(path: String) -> void:
			then.call(FileAccess.get_file_as_string(path)))
		return
	# A callback can't return a value to the page, so the answer is left where the page can read it.
	_on_picked = JavaScriptBridge.create_callback(func(found: Array) -> void:
		JavaScriptBridge.get_interface("window").ehAnswer = then.call(str(found[0])))
	JavaScriptBridge.get_interface("window").ehPicked = _on_picked
	JavaScriptBridge.eval("%s(null, '', words => { window.ehPicked(words); return window.ehAnswer; })" % PAGE, true)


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
