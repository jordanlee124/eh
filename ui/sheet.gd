## The one reading surface: a title, then rows of text that scroll under a finger.
## Any name written as [url] can be tapped.
class_name Sheet
extends PanelContainer

signal closed
signal went_back
signal followed(key: String)

var _title: Label = Look.label(22, Look.INK)
var _sub: Label = Look.label(15, Look.SOFT)
var _back: Button = Look.button("Back", Look.SOFT)
var _rows: VBoxContainer = VBoxContainer.new()
var _scroll: ScrollContainer = ScrollContainer.new()
var _down: Vector2 = Vector2.ZERO
var _held: bool = false
var _dragged: bool = false
var _speed: float = 0.0
var _at: float = 0.0


func _init() -> void:
	add_theme_stylebox_override("panel", Look.box(Look.PAPER, 18, 16))
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	add_child(column)
	var top: HBoxContainer = HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	column.add_child(top)
	_back.pressed.connect(func() -> void: went_back.emit())
	top.add_child(_back)
	var names: VBoxContainer = VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_theme_constant_override("separation", 0)
	names.add_child(_title)
	names.add_child(_sub)
	top.add_child(names)
	var shut: Button = Look.button("Close", Look.SOFT)
	shut.pressed.connect(func() -> void: closed.emit())
	top.add_child(shut)
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE    ## dragging is ours, since text swallows it
	column.add_child(_scroll)
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 14)
	_scroll.add_child(_rows)


## Clears the sheet for something new to be written on it.
func start(title: String, sub: String, can_go_back: bool = false) -> void:
	_title.text = title
	_sub.text = sub
	_sub.visible = sub != ""
	_back.visible = can_go_back
	clear_rows(0)
	_at = 0.0
	_speed = 0.0
	_scroll.scroll_vertical = 0
	visible = true


func clear_rows(keeping: int) -> void:
	for row: Node in _rows.get_children().slice(keeping):
		_rows.remove_child(row)
		row.queue_free()


func say(words: String, size: int = 17, c: Color = Look.INK, into: Container = _rows) -> void:
	if words == "": return
	var t: RichTextLabel = RichTextLabel.new()
	t.bbcode_enabled = true
	t.fit_content = true
	t.scroll_active = false
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.mouse_filter = Control.MOUSE_FILTER_PASS
	t.add_theme_font_size_override("normal_font_size", size)
	t.add_theme_constant_override("line_separation", 5)
	t.add_theme_color_override("default_color", c)
	t.text = words
	t.meta_clicked.connect(func(meta: Variant) -> void:
		if not _dragged: followed.emit(str(meta)))
	into.add_child(t)


## A button that ignores the end of a scroll. With once, it goes when pressed.
func offer(words: String, c: Color, then: Callable, into: Container = _rows, once: bool = false) -> Button:
	var b: Button = Look.button(words, c)
	b.pressed.connect(func() -> void:
		if not _dragged:
			then.call()
			if once: b.queue_free())
	into.add_child(b)
	return b


func group(sideways: bool = false) -> BoxContainer:
	var g: BoxContainer = BoxContainer.new()
	g.vertical = not sideways
	g.add_theme_constant_override("separation", 8 if sideways else 2)
	_rows.add_child(g)
	return g


func _input(e: InputEvent) -> void:
	if not is_visible_in_tree(): return
	if e is InputEventMouseButton:
		var inside: bool = get_global_rect().has_point(e.position)
		if e.button_index == MOUSE_BUTTON_LEFT:
			_held = e.pressed and inside
			if e.pressed:
				_down = e.position
				_dragged = false
				_speed = 0.0
		elif e.pressed and inside and e.button_index == MOUSE_BUTTON_WHEEL_UP: _slide(-50.0)
		elif e.pressed and inside and e.button_index == MOUSE_BUTTON_WHEEL_DOWN: _slide(50.0)
	elif e is InputEventMouseMotion and _held:
		if e.position.distance_to(_down) > 12.0: _dragged = true
		if _dragged:
			_slide(-e.relative.y)
			_speed = lerpf(_speed, -e.relative.y * 30.0, 0.5)


## The rows keep gliding a little after a flick.
func _process(delta: float) -> void:
	if _held or absf(_speed) < 10.0: return
	_slide(_speed * delta)
	_speed *= pow(0.04, delta)


func _slide(by: float) -> void:
	_at = clampf(_at + by, 0.0, maxf(0.0, _rows.size.y - _scroll.size.y))
	_scroll.scroll_vertical = int(_at)
