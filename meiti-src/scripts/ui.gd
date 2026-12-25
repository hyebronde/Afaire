class_name Ui
extends CanvasLayer
## หน้าจอทั้งหมด: คำสั่ง ข้อความ จดหมาย สมุด ช่องมองภาพ และจอเปลี่ยนวัน

var prompt := Label.new()
var toast_l := Label.new()
var help := Label.new()
var bar := ProgressBar.new()
var letter_box := PanelContainer.new()
var letter_l := Label.new()
var book := ColorRect.new()
var grid := GridContainer.new()
var book_title := Label.new()
var finder := Control.new()
var flash := ColorRect.new()
var fade := ColorRect.new()
var fade_l := Label.new()
var end_l := Label.new()
var hand: Font = load("res://fonts/Mali-Medium.ttf")
var _toast_t := 0.0

const INK := Color(0.20, 0.19, 0.24)
const PAPER := Color(0.97, 0.95, 0.89)

func _ready() -> void:
	_label(prompt, 26, Control.PRESET_CENTER_BOTTOM, -96)
	_label(toast_l, 24, Control.PRESET_CENTER_TOP, 56)
	_label(help, 18, Control.PRESET_BOTTOM_LEFT, -44)
	help.offset_left = 28
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	help.modulate.a = 0.85
	add_child(bar)
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bar.offset_left = -90
	bar.offset_right = 90
	bar.offset_top = -52
	bar.offset_bottom = -44
	bar.add_theme_stylebox_override("background", _style(Color(0, 0, 0, 0.35), 0, 4))
	bar.add_theme_stylebox_override("fill", _style(PAPER, 0, 4))
	bar.visible = false
	_letter()
	_book()
	_finder()
	for r in [flash, fade]:
		add_child(r)
		r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.color = Color(1, 1, 1, 0)
	fade.color = Color(0.05, 0.05, 0.07, 1)
	fade.add_child(fade_l)
	fade_l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fade_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fade_l.add_theme_font_size_override("font_size", 46)
	fade.add_child(end_l)
	end_l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	end_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	end_l.add_theme_font_size_override("font_size", 24)
	end_l.visible = false

func _style(c: Color, margin: int, radius := 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_content_margin_all(margin)
	s.set_corner_radius_all(radius)
	return s

func _label(l: Label, size: int, preset: int, y: float) -> void:
	add_child(l)
	l.set_anchors_and_offsets_preset(preset)
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH if preset != Control.PRESET_BOTTOM_LEFT else Control.GROW_DIRECTION_END
	l.offset_top += y
	l.offset_bottom += y
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.08, 0.1, 0.75))
	l.add_theme_constant_override("outline_size", 8)

func _letter() -> void:
	var c := CenterContainer.new()
	add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(letter_box)
	letter_box.add_theme_stylebox_override("panel", _style(PAPER, 54))
	letter_box.custom_minimum_size = Vector2(560, 0)
	letter_box.add_child(letter_l)
	letter_l.add_theme_font_override("font", hand)
	letter_l.add_theme_font_size_override("font_size", 29)
	letter_l.add_theme_color_override("font_color", INK)
	letter_box.visible = false

func _book() -> void:
	add_child(book)
	book.color = Color(0.10, 0.09, 0.10, 0.88)
	book.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	book.visible = false
	var v := VBoxContainer.new()
	book.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 90
	v.offset_right = -90
	v.offset_top = 44
	v.offset_bottom = -30
	v.add_theme_constant_override("separation", 18)
	v.add_child(book_title)
	book_title.add_theme_font_size_override("font_size", 28)
	var s := ScrollContainer.new()
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(s)
	s.add_child(grid)
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)

func fill_book(entries: Array) -> void:
	book_title.text = "สมุดบันทึก"
	for c in grid.get_children():
		c.queue_free()
	for e: Dictionary in entries:
		var p := PanelContainer.new()
		p.custom_minimum_size = Vector2(260, 184)
		p.add_theme_stylebox_override("panel", _style(PAPER, 12))
		var v := VBoxContainer.new()
		p.add_child(v)
		var d := Label.new()
		d.text = "วันที่ %d" % e.day
		d.add_theme_font_size_override("font_size", 15)
		d.add_theme_color_override("font_color", Color(INK, 0.6))
		v.add_child(d)
		if e.has("photo"):
			var t := TextureRect.new()
			t.texture = e.photo
			t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			t.custom_minimum_size = Vector2(236, 102)
			v.add_child(t)
		var l := Label.new()
		l.text = e.text
		l.add_theme_font_override("font", hand)
		l.add_theme_font_size_override("font_size", 21)
		l.add_theme_color_override("font_color", INK)
		v.add_child(l)
		grid.add_child(p)

func _finder() -> void:
	add_child(finder)
	finder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	finder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	finder.draw.connect(func() -> void:
		var s := finder.size
		var m := Vector2(s.x * 0.11, s.y * 0.10)
		var k := Color(0.04, 0.04, 0.05, 0.92)
		finder.draw_rect(Rect2(0, 0, s.x, m.y), k)
		finder.draw_rect(Rect2(0, s.y - m.y, s.x, m.y), k)
		finder.draw_rect(Rect2(0, m.y, m.x, s.y - m.y * 2), k)
		finder.draw_rect(Rect2(s.x - m.x, m.y, m.x, s.y - m.y * 2), k)
		finder.draw_arc(s / 2, 26, 0, TAU, 40, Color(1, 1, 1, 0.7), 2.0, true))
	finder.visible = false

func toast(text: String, secs := 3.0) -> void:
	toast_l.text = text
	_toast_t = secs

func show_letter(text: String) -> void:
	letter_l.text = text
	letter_box.visible = true

func fade_to(a: float, secs: float) -> void:
	var tw := create_tween()
	tw.tween_property(fade, "color:a", a, secs)
	await tw.finished

func do_flash() -> void:
	flash.color.a = 0.9
	create_tween().tween_property(flash, "color:a", 0.0, 0.45)

func _process(delta: float) -> void:
	_toast_t -= delta
	toast_l.modulate.a = clampf(_toast_t * 2.0, 0.0, 1.0)
