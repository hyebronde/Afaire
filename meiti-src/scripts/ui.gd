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
var icon := Control.new()               ## ไอคอนกล้องหรือเปลวไฟ ลอยเหนือจุดที่กดได้
var icon_kind := ""
var counter := Label.new()
var letter_n := Label.new()
var _icon_t := 0.0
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
	add_child(counter)
	counter.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	counter.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	counter.offset_top = 24
	counter.offset_right = -28
	counter.add_theme_font_size_override("font_size", 18)
	counter.add_theme_color_override("font_outline_color", Color(0.08, 0.08, 0.1, 0.75))
	counter.add_theme_constant_override("outline_size", 8)
	counter.modulate.a = 0.85
	add_child(icon)
	icon.size = Vector2(72, 72)
	icon.pivot_offset = Vector2(36, 36)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.draw.connect(_draw_icon)
	icon.visible = false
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
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 22)
	letter_box.add_child(lv)
	lv.add_child(letter_l)
	lv.add_child(letter_n)
	letter_n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	letter_n.add_theme_font_size_override("font_size", 16)
	letter_n.add_theme_color_override("font_color", Color(INK, 0.6))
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

func _draw_icon() -> void:
	var ink := Color(0.12, 0.10, 0.18)
	var paper := Color(0.98, 0.96, 0.90)
	icon.draw_circle(Vector2(36, 36), 34, paper)
	icon.draw_arc(Vector2(36, 36), 34, 0, TAU, 48, ink, 2.0, true)
	if icon_kind == "camera":
		icon.draw_rect(Rect2(16, 27, 40, 26), ink)
		icon.draw_rect(Rect2(28, 21, 16, 8), ink)
		icon.draw_circle(Vector2(36, 40), 9.5, paper)
		icon.draw_circle(Vector2(36, 40), 6.0, ink)
		icon.draw_rect(Rect2(49, 30, 4, 4), paper)
	else:
		var f := PackedVector2Array()
		for p: Vector2 in [Vector2(36, 13), Vector2(44, 25), Vector2(49, 36), Vector2(47, 46), Vector2(41, 53), Vector2(36, 55), Vector2(31, 53), Vector2(25, 46), Vector2(23, 37), Vector2(28, 30), Vector2(32, 32)]:
			f.append(p)
		icon.draw_colored_polygon(f, Color(0.90, 0.50, 0.22))
		icon.draw_circle(Vector2(36, 45), 6.5, Color(1.0, 0.85, 0.50))

## แสดงไอคอนที่ตำแหน่งบนจอ kind ว่าง = ซ่อน
func show_icon(kind: String, at := Vector2.ZERO) -> void:
	icon.visible = kind != ""
	if kind == "":
		return
	if kind != icon_kind:
		icon_kind = kind
		icon.queue_redraw()
	icon.position = at - Vector2(36, 36)

func _card(small: String, text: String, photo: Texture2D = null, dim := false) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(260, 184)
	p.add_theme_stylebox_override("panel", _style(Color(0.30, 0.28, 0.36) if dim else PAPER, 12))
	var v := VBoxContainer.new()
	p.add_child(v)
	var d := Label.new()
	d.text = small
	d.add_theme_font_size_override("font_size", 15)
	d.add_theme_color_override("font_color", Color(PAPER if dim else INK, 0.6))
	v.add_child(d)
	if photo:
		var t := TextureRect.new()
		t.texture = photo
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		t.custom_minimum_size = Vector2(236, 102)
		v.add_child(t)
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", hand)
	l.add_theme_font_size_override("font_size", 21 if not dim else 44)
	l.add_theme_color_override("font_color", Color(PAPER, 0.45) if dim else INK)
	if dim:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	return p

## เลือกภาพใส่ซอง: ภาพที่เลือกอยู่มีกรอบสว่าง
func fill_choice(photos: Array, pick: int) -> void:
	book_title.text = "เลือกภาพหนึ่งใบใส่ซอง        A  D  เลือก        E  ใส่ซอง"
	for c in grid.get_children():
		c.free()
	for i in photos.size():
		var c := _card("วันที่ %d" % photos[i].day, photos[i].text, photos[i].get("photo"))
		c.modulate = Color.WHITE if i == pick else Color(0.45, 0.45, 0.52)
		grid.add_child(c)
	(grid.get_parent() as ScrollContainer).scroll_vertical = 200 * (pick / 4)

## missing = ของแปลกของวันนี้ที่ยังไม่เห็น แสดงเป็นช่องว่าง, last = เติมหน้าสุดท้ายที่ว่าง
func fill_book(entries: Array, day := 0, missing := 0, last := false) -> void:
	book_title.text = "สมุดเล่มเดียวกัน" if last else "สมุดบันทึก"
	if last:
		entries = entries + [{"day": 0, "text": ""}]
	(grid.get_parent() as ScrollContainer).set_deferred("scroll_vertical", 0 if last else 100000)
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
		if e.day == 0:
			d.text = "หน้าสุดท้าย"
		grid.add_child(p)
	for i in missing:
		grid.add_child(_card("วันที่ %d" % day, "?", null, true))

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

func show_letter(text: String, note := "") -> void:
	letter_n.text = note
	letter_n.visible = note != ""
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
	_icon_t += delta
	icon.scale = Vector2.ONE * (1.0 + 0.07 * sin(_icon_t * 4.0))
	toast_l.modulate.a = clampf(_toast_t * 2.0, 0.0, 1.0)
