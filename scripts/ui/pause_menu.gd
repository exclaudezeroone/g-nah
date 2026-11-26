extends ColorRect
## Tur ekranındaki duraklatma menüsü (Esc): devam, kurallar, hız, tam ekran ve koşuyu bırakma.
## Tur durumu hiç değişmez; menü açıkken yalnızca bu panel tuş ve fare alır.

const Pace := preload("res://scripts/core/pace.gd")
const Sfx := preload("res://scripts/ui/sfx.gd")

signal resumed
signal rules_requested
signal speed_changed
signal abandoned

var summary: Label
var speed_btn: Button
var sound_btn: Button
var screen_btn: Button
var abandon_btn: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color(0.025, 0.015, 0.05, 0.86)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var panel := Panel.new()
	panel.position = Vector2(210, 34)
	panel.size = Vector2(220, 292)
	panel.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL, UITheme.GOLD))
	add_child(panel)
	UITheme.dress(panel, UITheme.GOLD)
	var title := Label.new()
	title.text = "DURAKLATILDI"
	title.position = Vector2(0, 10)
	title.size = Vector2(220, 18)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", UITheme.GOLD)
	panel.add_child(title)
	panel.add_child(UITheme.rule(Rect2(20, 32, 180, 1)))
	panel.add_child(UITheme.family_strip(Rect2(20, 34, 180, 2)))
	summary = Label.new()
	summary.position = Vector2(12, 42)
	summary.size = Vector2(196, 44)
	summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary.add_theme_font_size_override("font_size", 9)
	summary.add_theme_color_override("font_color", UITheme.DIM.lightened(0.35))
	panel.add_child(summary)
	var resume := _button(panel, 90, "Devam (Esc)", resumed.emit)
	UITheme.style_button(resume, Color(0.14, 0.27, 0.19), UITheme.GOOD.darkened(0.25))
	_button(panel, 122, "Kurallar (K)", rules_requested.emit)
	speed_btn = _button(panel, 154, "Hız", _cycle_speed)
	sound_btn = _button(panel, 186, "Ses", _toggle_sound)
	screen_btn = _button(panel, 218, "Tam ekran", _toggle_fullscreen)
	abandon_btn = _button(panel, 254, "Koşuyu bırak (Q)", Callable())
	UITheme.style_button(abandon_btn, Color(0.29, 0.13, 0.17), UITheme.BAD.darkened(0.25))
	UITheme.two_step(abandon_btn, "Emin misin? Tekrar bas", abandoned.emit)
	UITheme.tune_buttons(self)
	refresh()


func _button(parent: Control, y: float, caption: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = caption
	b.position = Vector2(30, y)
	b.size = Vector2(160, 28)   # en küçük yükseklik 28: daha kısası bitişik durur
	if not action.is_null():
		b.pressed.connect(action)
	parent.add_child(b)
	return b


## Menüyü açar: koşu özetini yazar, onay bekleyen "bırak" düğmesini sıfırlar.
func open(run: RunState) -> void:
	UITheme.disarm(abandon_btn)
	var lines := "%s\nPara $%d  ·  %d tur kazanıldı" % [run.round_title(), run.money, run.rounds_won]
	if run.tier > 0:
		lines += "  ·  Derece %d" % run.tier
	if Pace.quality_text() != "":
		lines += "\n" + Pace.quality_text()
	summary.text = lines
	refresh()
	show()


## Hız, ses ve tam ekran düğmelerinin yazısını güncel ayara çeker.
func refresh() -> void:
	speed_btn.text = "%s (F)" % Pace.speed_text()
	sound_btn.text = "Ses: %s (M)" % ("açık" if Pace.sound else "kapalı")
	screen_btn.text = "Tam ekran: %s (F11)" % ("açık" if Pace.fullscreen else "kapalı")


func _cycle_speed() -> void:
	Pace.cycle_speed()
	refresh()
	speed_changed.emit()


func _toggle_sound() -> void:
	Pace.toggle_sound()
	Sfx.refresh()
	refresh()


func _toggle_fullscreen() -> void:
	Pace.toggle_fullscreen()
	refresh()


## Tur ekranı menü açıkken her tuşu buraya yollar.
func handle_key(key: int) -> void:
	match key:
		KEY_ESCAPE, KEY_P, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			resumed.emit()
		KEY_K:
			rules_requested.emit()
		KEY_F:
			_cycle_speed()
		KEY_M:
			_toggle_sound()
		KEY_F11:
			_toggle_fullscreen()
		KEY_Q:
			abandon_btn.pressed.emit()
