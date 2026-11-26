class_name ShopScreen
extends Control
## Pazar: aile / rol / cadı / ritüel paketleri. Yenileme ve devam.

signal finished
signal rules_requested   # K: kurallar sayfası (Main açar)

const PaymentEffect := preload("res://scripts/ui/payment_effect.gd")
const ShopOffer := preload("res://scripts/ui/shop_offer.gd")
const SinSigil := preload("res://scripts/ui/sin_sigil.gd")
const Sfx := preload("res://scripts/ui/sfx.gd")

var run: RunState
var packs: Array[ShopPack] = []
var sold: Array[bool] = []
var pack_buttons: Array[ShopOffer] = []
var money_label: Label
var reroll_btn: Button
var witch_labels: Array[Label] = []
var witch_portraits: Array[TextureRect] = []
var witch_sigils: Array[Control] = []   # cadı panellerindeki günah mühürleri
var bonus_label: Label
var next_label: Label
var next_sigil: Control                 # sıradaki bölümün günahının mührü (özet satırının solunda)
var _done := false
var _rerolls := 0                      # bu ziyarette yapılan yenileme (fiyatı yükseltir)
var _opened_ms := 0
var _intro_tweens: Array[Tween] = []   # paket giriş animasyonları (yenilemede iptal edilir)


func _ready() -> void:
	_opened_ms = Time.get_ticks_msec()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(UITheme.backdrop())
	# paketlerin üstünde asılı lamba gibi titreşen sıcak ışık (tam 2x ölçek: 600x100)
	add_child(UITheme.CandleGlow.create(Rect2(20, 30, 600, 100), UITheme.GOLD, 0.12))

	var title := Label.new()
	title.text = "PAZAR"
	title.position = Vector2(12, 8)
	title.add_theme_color_override("font_color", UITheme.GOLD)
	title.add_theme_font_size_override("font_size", 14)
	add_child(title)
	add_child(UITheme.rule(Rect2(12, 27, 616, 1)))
	add_child(UITheme.family_strip(Rect2(12, 28, 616, 2)))

	money_label = Label.new()
	money_label.position = Vector2(500, 8)
	money_label.size = Vector2(128, 18)
	money_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	money_label.mouse_filter = Control.MOUSE_FILTER_STOP   # faiz özeti fare üstünde görünsün
	money_label.add_theme_color_override("font_color", UITheme.GOLD)
	money_label.add_theme_font_size_override("font_size", 14)
	add_child(money_label)

	next_label = Label.new()
	next_label.position = Vector2(110, 4)
	next_label.size = Vector2(380, 24)
	next_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	next_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	next_label.add_theme_font_size_override("font_size", 8)
	next_label.add_theme_color_override("font_color", UITheme.DIM.lightened(0.3))
	add_child(next_label)
	next_sigil = SinSigil.icon(0, 16.0)
	add_child(next_sigil)

	for i in 3:
		var b := ShopOffer.new()
		b.position = Vector2(12 + i * 210, 32)
		b.size = Vector2(196, 96)
		b.pressed.connect(_buy.bind(i))
		add_child(b)
		pack_buttons.append(b)

	for i in 4:
		var p := Panel.new()
		p.position = Vector2(12 + i * 157, 138)
		p.size = Vector2(151, 124)
		var fc: Color = Defs.FAMILY_COLORS[i]
		p.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL, fc))
		add_child(p)
		UITheme.dress(p, fc)
		var portrait := UITheme.witch_portrait(i, Vector2(151 - 36, 124 - 34), 0.3)
		p.add_child(portrait)
		witch_portraits.append(portrait)
		var bar := ColorRect.new()
		bar.color = fc
		bar.position = Vector2(3, 3)
		bar.size = Vector2(145, 2)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(bar)
		var icon := UITheme.glyph_icon(PixelArt.FAMILY_KEYS[i], 2, fc)
		icon.position = Vector2(151 - 7 - icon.size.x, 9)
		p.add_child(icon)
		var seal := SinSigil.icon(SinSigil.of_witch(run.get_witch(i)), 16.0)
		seal.position = Vector2(icon.position.x - 21.0, 7)
		p.add_child(seal)
		witch_sigils.append(seal)
		var l := Label.new()
		l.position = Vector2(5, 9)
		l.size = Vector2(141, 111)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", 9)
		p.add_child(l)
		witch_labels.append(l)

	bonus_label = Label.new()
	bonus_label.position = Vector2(12, 268)
	bonus_label.size = Vector2(616, 52)
	bonus_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bonus_label.add_theme_font_size_override("font_size", 9)
	add_child(bonus_label)

	reroll_btn = Button.new()
	reroll_btn.position = Vector2(12, 322)
	reroll_btn.size = Vector2(140, 28)
	reroll_btn.pressed.connect(_reroll)
	add_child(reroll_btn)

	var go := Button.new()
	go.text = "Sonraki tur (Enter)"
	go.position = Vector2(488, 322)
	go.size = Vector2(140, 28)
	go.pressed.connect(_continue)
	UITheme.style_button(go, Color(0.14, 0.27, 0.19), UITheme.GOOD.darkened(0.25))
	add_child(go)

	var hint := Label.new()
	hint.text = "Kısayol: 1-3 satın al, R yenile, K kurallar, Enter devam"
	hint.position = Vector2(160, 328)
	hint.size = Vector2(320, 18)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 8)
	hint.add_theme_color_override("font_color", UITheme.DIM)
	add_child(hint)

	_roll_packs()
	_refresh()
	_pack_intro()
	UITheme.tune_buttons(self)


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	var key: int = k.keycode
	if key >= KEY_1 and key <= KEY_3:
		_buy(key - KEY_1)
	elif key == KEY_R:
		_reroll()
	elif key == KEY_K:
		rules_requested.emit()
	elif UITheme.is_confirm_key(key):
		# pazara girerken basılan Enter/Boşluk pazarı hemen kapatmasın
		if UITheme.input_settled(_opened_ms):
			_continue()
	else:
		return
	get_viewport().set_input_as_handled()


func _continue() -> void:
	if _done:
		return
	_done = true
	finished.emit()


func _reroll_cost() -> int:
	return run.reroll_price(_rerolls)


func _roll_packs() -> void:
	packs.clear()
	sold.clear()
	for p in ShopPack.roll_offers(run):
		p.cost = run.pack_price(p.cost)
		packs.append(p)
		sold.append(false)


func _refresh() -> void:
	money_label.text = "$%d" % run.money
	for i in 3:
		pack_buttons[i].display(packs[i], run, i, sold[i])
	for fam in 4:
		var witch := run.get_witch(fam)
		witch_labels[fam].text = UITheme.witch_summary(witch)
		SinSigil.set_icon(witch_sigils[fam], SinSigil.of_witch(witch))
		# günahı olan cadının portresi belirginleşir
		witch_portraits[fam].modulate.a = 0.55 if witch.level > 0 else 0.25
	var parts: Array[String] = []
	for fam in 4:
		if run.family_level[fam] > 0:
			parts.append("%s +%d" % [Defs.FAMILY_NAMES[fam], run.family_level[fam]])
	for c in run.cards:
		if c.bonus_points > 0:
			parts.append("%s +%d" % [c.display_name(), c.bonus_points])
	bonus_label.text = "Geliştirmeler: " + (", ".join(parts) if not parts.is_empty() else "yok")
	bonus_label.text += "\n" + _mastery_summary()
	bonus_label.text += "\n" + _interest_summary() + "   ·   " + _deck_summary()
	var warning := run.last_round_warning()
	if warning != "":
		bonus_label.text += "\n" + warning
	reroll_btn.text = "Yenile ($%d) (R)" % _reroll_cost()
	reroll_btn.disabled = run.money < _reroll_cost()
	reroll_btn.tooltip_text = _reroll_note()
	money_label.tooltip_text = _interest_summary()
	next_label.text = run.next_round_text()
	_place_next_sigil()


## Cadı paketi alınınca cadının paneline günahın mührü basılır: büyük başlayıp yerine oturur, kendi renginde kıvılcım saçar.
func _stamp_seal(pack: ShopPack) -> void:
	var seal := witch_sigils[pack.family]
	var panel := witch_labels[pack.family].get_parent() as Control
	UITheme.pop(seal, 2.4)
	var center := panel.position + seal.position + seal.size / 2.0
	UITheme.spark_burst(self, center, Defs.SIN_COLORS[pack.sin], 10, 1.6)
	UITheme.shockwave(self, center, Defs.SIN_COLORS[pack.sin], 0.7)


## Sıradaki turun günahının mührü özet satırının hemen solunda durur; son turdaysa gizlenir.
## Satır ortalı olduğu için konum, yazının genişliğinden hesaplanır ("PAZAR" başlığına taşmaz).
func _place_next_sigil() -> void:
	var next := run.next_round()
	SinSigil.set_icon(next_sigil, Defs.ANTE_SINS[next["ante"]] if not next.is_empty() else 0)
	var width := get_theme_default_font().get_string_size(next_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	var center := next_label.position.x + next_label.size.x * 0.5
	next_sigil.position = Vector2(maxf(72.0, center - width * 0.5 - 22.0), 6.0)
	next_sigil.tooltip_text = ""


## Yenileme düğmesinin ipucu: sıradaki fiyat artışı ve faiz etkisi.
func _reroll_note() -> String:
	var until_rise := Defs.REROLL_RAMP_EVERY - _rerolls % Defs.REROLL_RAMP_EVERY
	var text := "Bu pazarda her %d yenilemede fiyat +$1 artar (%d yenileme sonra)." % [Defs.REROLL_RAMP_EVERY, until_rise]
	var interest := ShopOffer.interest_note(run, _reroll_cost())
	return text if interest == "" else text + "\n" + interest


## Tur ödülündeki faizin şu anki durumu ve bir sonraki basamağa uzaklığı: para harcamanın
## bedelini (faiz kaybı) oyuncu pazarlık yaparken görür.
func _interest_summary() -> String:
	var now := run.interest_for(run.money)
	var text := "Faiz: kasadaki paraya göre tur ödülüne +$%d" % now
	if now >= run.interest_cap():
		return text + " (tavan)"
	var next_at := (now + 1) * Defs.INTEREST_STEP
	return text + " (+$%d için $%d gerekir)" % [now + 1, next_at]


## Destenin kart sayısı; Arınma ile inceltildiyse kaç kartın çıkarıldığı da yazar.
func _deck_summary() -> String:
	var text := "Deste: %d kart" % run.cards.size()
	if run.purged > 0:
		text += " (%d arındı)" % run.purged
	return text


## Ustalık seviyesi olan el türlerinin kısa dökümü (Ritüel paketlerinin neye yaradığını gösterir).
func _mastery_summary() -> String:
	var parts: Array[String] = []
	for id: String in ShopPack.RITUAL_HANDS:
		var level := run.mastery_level(id)
		if level > 0:
			parts.append("%s Sv.%d" % [HandEvaluator.HANDS[id]["name"], level])
		elif run.plays_of(id) > 0:
			parts.append("%s (%d/%d)" % [HandEvaluator.HANDS[id]["name"], run.plays_of(id), Defs.MASTERY_STEPS[0]])
	return "Ustalık: " + (", ".join(parts) if not parts.is_empty() else "henüz yok, el türlerini oynadıkça kazanılır")


func _buy(i: int) -> void:
	var p := packs[i]
	if sold[i] or run.money < p.cost or not p.available(run):
		return
	run.spend(p.cost)
	p.apply(run)
	Sfx.play("coin", 1.0 + 0.05 * p.kind)
	sold[i] = true
	_refresh()
	UITheme.pulse(money_label)
	UITheme.pulse(witch_labels[p.family].get_parent())
	if p.kind == ShopPack.Kind.WITCH:
		_stamp_seal(p)
	var b := pack_buttons[i]
	var burst: Color = Defs.FAMILY_COLORS[p.family]
	if p.kind == ShopPack.Kind.PURGE:
		burst = Color(0.95, 0.42, 0.12)   # Arınma kor rengiyle yanar: kart külü savrulur
		UITheme.spark_burst(self, b.position + Vector2(b.size.x - 24.0, 52.0), Color(0.45, 0.40, 0.50), 8, 1.4)
	_show_payment(b, p.cost, burst)
	UITheme.spark_burst(self, b.position + b.size / 2.0, burst, 12, 2.2)
	UITheme.shockwave(self, b.position + b.size / 2.0, burst, 0.8)


func _reroll() -> void:
	var cost := _reroll_cost()
	if run.money < cost:
		return
	run.spend(cost)
	Sfx.play("deal", 1.25)
	_rerolls += 1
	_show_payment(reroll_btn, cost, UITheme.GOLD)
	_roll_packs()
	_refresh()
	_pack_intro()


func _show_payment(target: Button, price: int, tint: Color) -> void:
	var wallet := money_label.position + Vector2(money_label.size.x - 8, money_label.size.y)
	var finish := target.position + Vector2(12, target.size.y * 0.5)
	add_child(PaymentEffect.new(wallet, finish, price, tint))


## Paketler soldan sağa sırayla yukarı kayarak ve belirerek gelir (açılış ve yenilemede).
func _pack_intro() -> void:
	for old in _intro_tweens:
		if old.is_valid():
			old.kill()
	_intro_tweens.clear()
	for i in pack_buttons.size():
		var b := pack_buttons[i]
		b.modulate.a = 0.0
		b.position.y = 40.0
		var t := b.create_tween().set_parallel(true)
		t.tween_property(b, "modulate:a", 1.0, 0.2).set_delay(i * 0.07)
		t.tween_property(b, "position:y", 32.0, 0.26).set_delay(i * 0.07) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_intro_tweens.append(t)
