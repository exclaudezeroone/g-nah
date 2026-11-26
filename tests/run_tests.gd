extends SceneTree
## Çalıştır: godot --headless --path . -s tests/run_tests.gd

const RunRecord := preload("res://scripts/core/run_record.gd")
const Pace := preload("res://scripts/core/pace.gd")
const Ambient := preload("res://scripts/ui/ambient.gd")
const RulesScreen := preload("res://scripts/ui/rules_screen.gd")
const PauseMenu := preload("res://scripts/ui/pause_menu.gd")
const ShopOffer := preload("res://scripts/ui/shop_offer.gd")
const FrameBudget := preload("res://scripts/core/frame_budget.gd")
const TextureBaker := preload("res://scripts/ui/texture_baker.gd")
const Engraving := preload("res://scripts/ui/card_engraving.gd")
const CardFace := preload("res://scripts/ui/card_face.gd")
const CardBack := preload("res://scripts/ui/card_back.gd")
const NightScene := preload("res://scripts/ui/night_scene.gd")
const SinSigil := preload("res://scripts/ui/sin_sigil.gd")
const SinPath := preload("res://scripts/ui/sin_path.gd")
const RoundBanner := preload("res://scripts/ui/round_banner.gd")
const Polish := preload("res://scripts/ui/pixel_polish.gd")
const Sfx := preload("res://scripts/ui/sfx.gd")
const DangerEdge := preload("res://scripts/ui/danger_edge.gd")
const HandDiagram := preload("res://scripts/ui/hand_diagram.gd")
const CardFoil := preload("res://scripts/ui/card_foil.gd")
const WitchFrame := preload("res://scripts/ui/witch_frame.gd")
const NightBadge := preload("res://scripts/ui/night_badge.gd")

var fails := 0
var checks := 0


func _init() -> void:
	_test_deck()
	_test_hands()
	_test_witch_rules()
	_test_win_reward()
	_test_scoring()
	_test_packs()
	_test_mastery()
	_test_tempo()
	_test_hand_vows()
	_test_vow_planner()
	_test_ritual_pack()
	_test_run_record()
	_test_penance()
	_test_next_round()
	_test_rules_text()
	_test_pace()
	_test_pace_tiers()
	_test_frame_budget()
	_test_window_focus()
	_test_texture_baker()
	await _test_effect_cap()
	_test_witch_summary_cache()
	_test_evaluator_matches_reference()
	_test_quiet_scoring()
	_test_selection_analysis()
	_test_best_plays()
	_test_card_hit_area()
	_test_interest_helpers()
	_test_last_hand_warning()
	_test_settings_file()
	await _test_pause_menu()
	_test_ember_columns()
	_test_payout()
	_test_pace_follows_hand_count()
	_test_round_review()
	_test_shop_offers()
	_test_witch_sin_choice()
	_test_reroll_ramp()
	_test_run_log()
	_test_witch_constants()
	_test_sin_sigils()
	_test_witch_plates()
	_test_pixel_polish()
	await _test_sound()
	_test_round_banner()
	_test_sin_path()
	await _test_sins_page()
	_test_purge_pack()
	_test_endless()
	_test_endless_record()
	_test_hand_diagram()
	_test_card_foil()
	_test_witch_frame()
	_test_night_badge()
	_test_endless_review()
	_test_full_run_simulation()
	print("\n%d kontrol, %d hata" % [checks, fails])
	quit(1 if fails > 0 else 0)


func ok(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("HATA: ", msg)


func C(fam: int, rank: int) -> CardData:
	return CardData.make(fam as Defs.Family, rank)


func hand_id(cards: Array) -> String:
	return HandEvaluator.evaluate(cards)["id"]


func _test_deck() -> void:
	var d := CardData.standard_deck()
	ok(d.size() == 52, "deste 52 kart")
	var witches := 0
	for c in d:
		if c.is_witch(): witches += 1
	ok(witches == 4, "4 cadı")
	ok(C(0, 1).base_points == 11 and C(0, 1).rank == 1, "Lethe: rank 1, puan 11")
	ok(C(0, 11).base_points == 12 and C(0, 12).base_points == 13, "Prenses 12, Kral 13")
	ok(C(0, 7).base_points == 7, "7 = 7 puan")


func _test_hands() -> void:
	ok(hand_id([C(0, 5)]) == "high", "tek kart")
	ok(hand_id([C(0, 5), C(1, 5)]) == "pair", "çift")
	ok(hand_id([C(0, 5), C(1, 5), C(2, 9), C(3, 9)]) == "two_pair", "iki çift")
	ok(hand_id([C(0, 5), C(1, 5), C(2, 5)]) == "trips", "üçlü")
	ok(hand_id([C(0, 5), C(1, 5), C(2, 5), C(3, 5)]) == "quads", "dörtlü")
	ok(hand_id([C(0, 3), C(1, 4), C(2, 5)]) == "straight", "sıra (aile fark etmez)")
	ok(hand_id([C(0, 1), C(1, 2), C(2, 3)]) == "straight", "Lethe sırada 1")
	ok(hand_id([C(0, 10), C(1, 11), C(2, 12)]) == "straight", "10-Prenses-Kral sırası")
	ok(hand_id([C(0, 1), C(1, 11), C(2, 12)]) != "straight", "Lethe 10'un üstüne geçmez")
	ok(hand_id([C(0, 2), C(0, 6), C(0, 8), C(0, 9)]) == "flush", "aile eli")
	ok(hand_id([C(0, 5), C(0, 6), C(0, 7), C(0, 8)]) == "straight_flush", "saf sıra")
	ok(hand_id([C(2, 1), C(2, 11), C(2, 12), C(0, 4)]) == "dynasty", "hanedan + 4. kart")
	ok(hand_id([C(2, 1), C(2, 11), C(0, 12)]) != "dynasty", "hanedan aynı aile ister")
	var w := [C(0, 0), C(1, 0), C(2, 0), C(3, 0)]
	ok(hand_id(w) == "sabbat", "sabbat")


func _test_witch_rules() -> void:
	var run := RunState.new()
	var rs := RoundState.new(run)
	rs.start()
	ok(rs.hand.size() == Defs.HAND_SIZE, "8 kart çekildi")
	var witches := [run.get_witch(0), run.get_witch(1), run.get_witch(2), run.get_witch(3)]
	var normal := run.get_card(1, 5)
	rs.hand.assign(witches)
	rs.hand.append(normal)
	ok(rs.play_error([witches[0]]) != "", "tek cadı oynanamaz")
	ok(rs.play_error([witches[0], normal]) != "", "cadı + kart oynanamaz")
	ok(rs.play_error(witches) == "", "Sabbat oynanabilir")
	for invalid in [[normal, normal], [run.get_card(2, 5)]]:
		ok(rs.play(invalid).has("error") and not rs.discard(invalid), "geçersiz seçim reddedilir")
	ok(HandEvaluator.is_one_family([C(2, 1), C(2, 11), C(2, 12), C(2, 4)]), "4 kart aynı aile")
	ok(not HandEvaluator.is_one_family([C(2, 1), C(2, 11), C(2, 12)]), "3 kart aile eli sayılmaz")

	# Öfke: 3 atma hakkında 2+1 atma yapılabilir (tek hak boşa gitmez)
	var wr := run.get_witch(0)
	wr.sin = Defs.Sin.OFKE
	wr.level = 1
	var rs2 := RoundState.new(run)
	rs2.hand = [wr, C(1, 5), C(1, 6)]
	rs2.deck = Deck.new([] as Array[CardData])
	rs2.discards_left = 3
	ok(rs2.discard_cost() == 2, "Öfke: atma 2 hak")
	rs2.discards_left = 1
	ok(rs2.discard_cost() == 1, "Öfke: kalan 1 hak yeter")


## Turu kazandıran elden sonra kart çekilmez: destenin tepesindeki Tembellik cadısı
## ödüldeki kalan el sayısını düşürmemeli.
func _test_win_reward() -> void:
	var run := RunState.new()
	var lazy := run.get_witch(0)
	lazy.sin = Defs.Sin.TEMBELLIK
	lazy.level = 1
	var rs := RoundState.new(run)
	rs.start()
	rs.hand.erase(lazy)
	rs.deck.draw_pile.erase(lazy)
	rs.deck.draw_pile.append(lazy)   # ilk çekilecek kart
	rs.target = 1
	var card: CardData = rs.hand.filter(func(c): return not c.is_witch())[0]
	rs.play([card])
	ok(rs.won and rs.reward["hands"] == Defs.HANDS_PER_ROUND - 1, "kazanınca çekiş ödülü etkilemez (kalan el: %s)" % str(rs.reward.get("hands")))
	ok(lazy in rs.deck.draw_pile, "kazanılan elden sonra deste dokunulmaz")


func _score(run: RunState, played: Array, hand_all: Array = [], held: Array = [],
		du := 0, ha := 3) -> Dictionary:
	return Scoring.score_hand(run, played, held, hand_all if not hand_all.is_empty() else played, du, ha)


func _test_scoring() -> void:
	var run := RunState.new()
	# Kral+Kral+Prenses+9 çift: 13+13+12+9 = 47, x2 = 94
	var r := _score(run, [C(0, 12), C(1, 12), C(0, 11), C(2, 9)])
	ok(r["base"] == 47 and r["total"] == 94, "çift puanı 94 (aldı: %d)" % r["total"])
	# Sabbat: 4x17 = 68
	var s := _score(run, [C(0, 0), C(1, 0), C(2, 0), C(3, 0)])
	ok(s["base"] == 68, "Sabbat tabanı 68")
	# Aile paketi: Aşk +1
	run.family_level[0] = 1
	ok(run.card_points(C(0, 5)) == 6 and run.card_points(C(1, 5)) == 5, "aile paketi yalnız o aileye")
	run.family_level[0] = 0

	# Cadı efektleri
	var wch := C(0, 0)
	wch.sin = Defs.Sin.KIBIR
	wch.level = 2
	var solo := _score(run, [C(0, 13 - 1)], [], [wch])
	ok(solo["mult"] == 1.0 + 6.0, "Kibir tek kart: +6 çarpan")
	var duo := _score(run, [C(0, 5), C(1, 5)], [], [wch])
	ok(absf(duo["mult"] - 2.0 * 0.9) < 0.001, "Kibir çok kart bedeli")

	var lust := C(1, 0)
	lust.sin = Defs.Sin.SEHVET
	lust.level = 3
	var fam := _score(run, [C(0, 2), C(0, 3)], [], [lust])
	ok(fam["mult"] == 1.0 + 3.0, "Şehvet tek aile nimeti")

	var wrath := C(2, 0)
	wrath.sin = Defs.Sin.OFKE
	wrath.level = 2
	var rw := _score(run, [C(0, 5)], [], [wrath], 3)
	ok(rw["mult"] == 1.0 + 6.0, "Öfke atma sayısı kadar çarpan")
	ok(WitchEffects.discard_cost([wrath]) == 2, "Öfke bedeli: atma 2 hak")

	var greed := C(3, 0)
	greed.sin = Defs.Sin.ACGOZLULUK
	greed.level = 5
	ok(WitchEffects.hand_size_mod([greed]) == -2, "Açgözlülük Sv.5: -2 el")
	var gl := _score(run, [C(0, 5)], [], [greed])
	ok(gl["money"] == 5, "Açgözlülük para")

	# Lethe oynanınca cadı puan bedelleri askıya alınır
	var kib := C(0, 0)
	kib.sin = Defs.Sin.KIBIR
	kib.level = 2
	var shielded := _score(run, [C(0, 1), C(1, 5)], [], [kib])
	ok(shielded["mult"] == 1.0 and "Aşk Kibir: Lethe bedeli askıya aldı" in shielded["notes"],
		"Lethe: Kibir çok kart bedeli askıda")
	var shielded_glut := C(1, 0)
	shielded_glut.sin = Defs.Sin.OBURLUK
	shielded_glut.level = 4
	var sg := _score(run, [C(0, 1)], [], [shielded_glut])
	ok(sg["mult"] == 1.0, "Lethe: Oburluk bedeli askıda")
	ok(WitchEffects.has_lethe([C(0, 1)]) and not WitchEffects.has_lethe([C(0, 5)]), "has_lethe")

	# Hiçbir bedel çarpanı 1'in altına indirmez
	var glut := C(0, 0)
	glut.sin = Defs.Sin.OBURLUK
	glut.level = 7
	var gm := _score(run, [C(0, 5)], [], [glut])
	ok(gm["mult"] >= 1.0, "çarpan 1'in altına inmez")


func _test_packs() -> void:
	var run := RunState.new()
	var p := ShopPack.new()
	p.kind = ShopPack.Kind.WITCH
	p.family = 0
	p.sin = Defs.Sin.OFKE
	p.apply(run)
	var w := run.get_witch(0)
	ok(w.sin == Defs.Sin.OFKE and w.level == 1, "cadı günah kazandı")
	p.apply(run)
	ok(w.level == 2, "aynı günah: seviye 2")
	p.sin = Defs.Sin.KIBIR
	p.apply(run)
	ok(w.sin == Defs.Sin.KIBIR and w.level == 1, "farklı günah: dönüşüm, Sv.1")
	for i in 10:
		p.apply(run)
	ok(w.level == Defs.MAX_WITCH_LEVEL, "seviye tavanı 7")

	var rp := ShopPack.new()
	rp.kind = ShopPack.Kind.ROLE
	rp.family = 1
	rp.rank = Defs.RANK_KING
	rp.apply(run)
	ok(run.card_points(run.get_card(1, 12)) == 18, "Nefret Kralı 13+5")

	var fp := ShopPack.new()
	fp.kind = ShopPack.Kind.FAMILY
	fp.family = 2
	fp.apply(run)
	fp.apply(run)
	ok(run.card_points(run.get_card(2, 5)) == 7, "Korku paketi x2: 5+2")


func _test_mastery() -> void:
	var run := RunState.new()
	ok(run.mastery_level("pair") == 0 and run.mastery_bonus("pair") == 0.0, "ustalık 0'dan başlar")
	ok(not run.record_play("pair", 50), "ilk oynama seviye atlatmaz")
	ok(run.record_play("pair", 60) and run.mastery_level("pair") == 1, "2. oynama Sv.1 verir")
	ok(run.plays_to_next("pair") == 3, "Sv.2 için 3 oynama daha (aldı: %d)" % run.plays_to_next("pair"))
	ok(run.best_hand_total == 60 and run.best_hand_name == "Çift", "en iyi el kaydı")
	var r := _score(run, [C(0, 5), C(1, 5)])
	ok(r["mult"] == 2.5 and r["mastery"] == 1, "ustalık +0.5 çarpan ekler (aldı: %s)" % str(r["mult"]))
	ok(_score(run, [C(0, 5), C(1, 6)])["mult"] == 1.0, "ustalık yalnız o el türüne işler")
	for i in 20:
		run.record_play("pair", 1)
	ok(run.mastery_maxed("pair") and run.plays_to_next("pair") == -1, "ustalık tavanı")
	ok(is_equal_approx(run.mastery_bonus("pair"), 1.5), "Sv.3 = +1.5 çarpan")
	var run2 := RunState.new()
	run2.raise_mastery("trips")
	ok(run2.mastery_level("trips") == 1 and run2.plays_of("trips") == 2, "ritüel bir seviye atlatır")
	run2.raise_mastery("trips")
	ok(run2.mastery_level("trips") == 2 and run2.plays_of("trips") == 5, "ritüel ikinci seviyeye çeker")
	ok(run2.favorite_hand() == "trips" and "Çift" not in run2.summary_text(), "özet en çok oynanan eli söyler")
	ok("En çok oynanan: Üçlü" in run2.summary_text() and "Ustalık Sv.2" in run2.summary_text(), "özet ustalığı gösterir")


func _test_tempo() -> void:
	ok(Scoring.tempo_mult(0) == 0.0 and Scoring.tempo_mult(-2) == 0.0, "seri yokken çarpan yok")
	ok(Scoring.tempo_mult(2) == 1.0 and Scoring.tempo_mult(9) == 1.5, "seri çarpanı tavanlı")
	var run := RunState.new()
	var with_streak := Scoring.score_hand(run, [C(0, 5)], [], [C(0, 5)], 0, 3, 0, null, 2)
	ok(with_streak["mult"] == 2.0 and "Tempo serisi 2: +1 çarpan" in with_streak["notes"], "seri sonraki ele çarpan verir")

	var rs := RoundState.new(run)
	rs.start()
	rs.target = 40   # el başı pay: 10
	ok(rs.pace() == 10 and rs.keeps_pace(10) and not rs.keeps_pace(9), "tempo eşiği hedefin dörtte biri")
	rs.hand.assign([C(0, 10), C(1, 3)])
	var first := rs.play([rs.hand[0]])
	ok(first["on_pace"] and rs.streak == 1 and first["streak_before"] == 0, "tempoyu tutturan el seriyi başlatır")
	rs.hand.assign([C(0, 2), C(1, 3)])
	var weak := rs.play([rs.hand[0]])
	ok(not weak["on_pace"] and rs.streak == 0 and weak["streak_before"] == 1, "zayıf el seriyi bozar")
	ok(rs.best_streak == 1 and run.best_streak == 1, "en uzun seri tutulur")
	ok(weak["mult"] == 1.5, "bozulan eli yine önceki seri büyütür (aldı: %s)" % str(weak["mult"]))

	# tur bitişi tempo ödülü
	for pair in [[0, 0], [1, 1], [2, 2], [3, 2]]:
		var r2 := RoundState.new(RunState.new())
		r2.start()
		r2.target = 1
		r2.streak = pair[0]
		r2.hand.assign([C(0, 10), C(1, 3)])
		r2.play([r2.hand[0]])
		ok(r2.won and r2.reward["tempo"] == pair[1], "seri %d -> tempo ödülü $%d (aldı: %s)" % [pair[0] + 1, pair[1], str(r2.reward.get("tempo"))])
		ok(r2.run.rounds_won == 1, "kazanılan tur sayılır")


func _test_ritual_pack() -> void:
	var run := RunState.new()
	var rp := ShopPack.new()
	rp.kind = ShopPack.Kind.RITUAL
	rp.hand_id = "flush"
	ok(rp.title() == "Ritüel: Aile Eli" and "Sv.0 -> Sv.1" in rp.description(run), "ritüel paketi başlık ve açıklama")
	rp.apply(run)
	ok(run.mastery_level("flush") == 1, "ritüel ustalığı yükseltir")
	var other := ShopPack.new()
	other.kind = ShopPack.Kind.RITUAL
	other.hand_id = "pair"
	ok(not rp.same_as(other), "farklı el türleri ayrı paket")
	seed(11)
	var seen_ritual := false
	for i in 300:
		var p := ShopPack.random_pack(run)
		if p.kind == ShopPack.Kind.RITUAL:
			seen_ritual = true
			ok(p.hand_id in ShopPack.RITUAL_HANDS and p.cost == ShopPack.COST_RITUAL, "ritüel paketi geçerli el türü ve fiyat")
	ok(seen_ritual, "pazar ritüel paketi de çıkarır")
	for id: String in ShopPack.RITUAL_HANDS:
		for i in Defs.MASTERY_STEPS.size():
			run.raise_mastery(id)
	ok(ShopPack._pick_ritual_hand(run) == "", "hepsi tavandaysa ritüel seçilmez")
	for i in 200:
		ok(ShopPack.random_pack(run).kind != ShopPack.Kind.RITUAL, "tavandaki ustalığa ritüel çıkmaz")


func _test_run_record() -> void:
	var rec := RunRecord.new()
	rec.path = "user://rekor_test.cfg"
	ok(rec.menu_text() == "", "koşu yokken menüde rekor satırı yok")
	var run := RunState.new()
	run.rounds_won = 5
	run.record_play("pair", 80)
	var fresh := rec.submit(run, false)
	ok(fresh.size() == 2 and rec.runs == 1 and rec.wins == 0, "ilk koşu iki rekor kırar")
	var weaker := RunState.new()
	weaker.rounds_won = 3
	var weak_fresh := rec.submit(weaker, true)   # tek haber: yeni Kefaret derecesi (rekor yok)
	ok(weak_fresh.size() == 1 and "Kefaret" in weak_fresh[0] and rec.wins == 1, "düşük koşu rekor kırmaz, zafer sayılır")
	var reloaded := RunRecord.new()
	reloaded.path = rec.path
	reloaded.load_record()
	ok(reloaded.best_rounds == 5 and reloaded.best_hand_total == 80 and reloaded.runs == 2, "rekor dosyadan geri okunur")
	ok("5/21" in reloaded.menu_text() and "Çift, 80" in reloaded.menu_text(), "menü satırı rekoru gösterir")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(rec.path))


func _test_penance() -> void:
	var base := RunState.new()
	ok(base.tier == 0 and base.money == Defs.START_MONEY, "Derece 0 olağan oyundur")
	ok(base.target_score() == 150 and base.pack_price(4) == 4 and base.reroll_cost(2) == 2, "Derece 0'da hedef/fiyat değişmez")
	ok(base.interest_cap() == Defs.INTEREST_CAP, "Derece 0'da faiz tavanı olağan")
	var t1 := RunState.new(1)
	ok(t1.pack_price(4) == 5 and t1.target_score() == 150, "Derece 1: paket +$1, hedef aynı")
	var t2 := RunState.new(2)
	ok(t2.target_score() == 165 and t2.reroll_cost(2) == 2, "Derece 2: hedef +%10, yenileme aynı")
	var t3 := RunState.new(3)
	ok(t3.reroll_cost(2) == 3 and t3.interest_cap() == 3, "Derece 3: yenileme +$1, faiz tavanı 3")
	var t4 := RunState.new(4)
	t4.stage = 2
	ok(t4.target_score() == int(150 * 2.2 * 1.3), "Derece 4: Patron hedefi +%30 (%10 + %20)")
	t4.stage = 1
	ok(t4.target_score() == int(150 * 1.5 * 1.1), "Derece 4: Patron olmayan tur yalnız +%10")
	ok(RunState.new(5).money == 2 and RunState.new(99).tier == Penance.MAX_TIER, "Derece 5: $2 başlangıç; sınır aşılırsa tavana çekilir")
	ok(RunState.new(-3).tier == 0, "negatif derece 0 olur")
	ok(Penance.all_rules(3).size() == 3 and Penance.all_rules(0).is_empty(), "dereceler birikimli kural listesi verir")
	# derece 3'te faiz tavanı gerçekten ödülü kırpar
	var rich := RunState.new(3)
	rich.money = 40
	var rs := RoundState.new(rich)
	rs.start()
	rs.score = rs.target
	rs._check_end()
	ok(rs.reward["interest"] == 3, "Derece 3'te faiz $3'ü aşmaz")
	# kayıt: zafer bir üst dereceyi açar
	var rec := RunRecord.new()
	rec.path = "user://rekor_test.cfg"
	var win0 := RunState.new(0)
	win0.rounds_won = 21
	var fresh := rec.submit(win0, true)
	ok(rec.unlocked_tier == 1 and rec.chosen_tier == 1 and rec.best_tier_won == 0, "Derece 0 zaferi Derece 1'i açar")
	ok(fresh.any(func(line: String): return "Derece 1" in line), "yeni derece bildirimi rekor listesinde")
	rec.submit(RunState.new(0), true)
	ok(rec.unlocked_tier == 1, "alt derece zaferi yeni derece açmaz")
	rec.submit(RunState.new(1), false)
	ok(rec.unlocked_tier == 1, "yenilgi derece açmaz")
	ok(rec.shift_tier(1) == 1 and rec.shift_tier(5) == 1 and rec.shift_tier(-9) == 0, "seçici açık dereceler arasında kalır")
	rec.submit(RunState.new(1), true)
	var reloaded := RunRecord.new()
	reloaded.path = rec.path
	reloaded.load_record()
	ok(reloaded.unlocked_tier == 2 and reloaded.best_tier_won == 1, "derece ilerlemesi dosyadan geri okunur")
	ok("Derece 1" in reloaded.menu_text(), "menü satırı en yüksek zaferi gösterir")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(rec.path))


func _test_next_round() -> void:
	var run := RunState.new()
	var nxt := run.next_round()
	ok(nxt["ante"] == 0 and nxt["stage"] == 1 and nxt["target"] == 225 and nxt["boss_text"] == "", "sıradaki tur: Orta, boss kuralı yok")
	run.stage = 1
	nxt = run.next_round()
	ok(nxt["stage"] == 2 and nxt["boss_text"] == "PATRON: Tek kart oynanamaz", "Patrondan önce pazar Patron kuralını gösterir")
	ok("Hedef 330" in run.next_round_text() and "Tek kart" in run.next_round_text(), "özet metni hedefi ve kuralı içerir")
	run.stage = 2
	nxt = run.next_round()
	ok(nxt["ante"] == 1 and nxt["stage"] == 0 and nxt["target"] == 340, "Patrondan sonra sıradaki tur yeni bölümün ilki")
	run.ante = RunState.ANTE_COUNT - 1
	ok(run.next_round().is_empty() and run.next_round_text() == "", "son turdan sonra sıradaki tur yok")
	# Patron kuralı sonraki tur gösterimiyle gerçek kuralı aynı olmalı
	for ante in RunState.ANTE_COUNT:
		var r := RunState.new()
		r.ante = ante
		r.stage = 2
		ok(r.boss_text() == RunState.boss_rule(Defs.ANTE_SINS[ante]) and r.boss_text() != "", "her bölümün Patron kuralı var (%d)" % ante)


func _test_rules_text() -> void:
	var rules := RulesScreen.new()
	rules.unlocked_tier = 2
	var round_text := RulesScreen.round_text()
	ok("%d tur" % (RunState.ANTE_COUNT * 3) in round_text and "%d el" % Defs.HANDS_PER_ROUND in round_text, "kurallar sayfası tur sayılarını sabitlerden alır")
	ok(RulesScreen.hands_text().count("x") >= HandEvaluator.HANDS.size(), "kurallar sayfası her el türünü çarpanıyla listeler")
	ok("Sabbat x6" in RulesScreen.hands_text() and "Dörtlü x7" in RulesScreen.hands_text(), "çarpanlar tablodan okunur")
	var tiers := rules.penance_text()
	ok(tiers.count("(kilitli)") == Penance.MAX_TIER - 2, "açılmamış dereceler kilitli yazılır")
	ok("Cehennemlik" in tiers and "Pazar paketleri +$1" in tiers, "derece tablosu adları ve kuralları içerir")
	rules.free()


func _test_pace() -> void:
	Pace.path = "user://ayarlar_test.cfg"
	Pace.speed_index = 0
	ok(Pace.cycle_speed() == 1.5 and is_equal_approx(Engine.time_scale, 1.5), "hız x1.5 olur ve zaman ölçeğine yansır")
	ok(Pace.cycle_speed() == 2.0 and Pace.speed_text() == "Hız x2", "ikinci geçiş x2")
	ok(Pace.cycle_speed() == 3.0 and Pace.speed_text() == "Hız x3", "üçüncü geçiş x3")
	ok(Pace.cycle_speed() == 1.0, "dördüncü geçiş x1'e döner")
	Pace.cycle_speed()
	Pace.speed_index = 0
	Pace.load_settings()
	ok(Pace.speed_index == 1 and is_equal_approx(Engine.time_scale, 1.5), "hız ayarı dosyadan geri okunur")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Pace.path))
	Pace.speed_index = 0
	Pace.load_settings()
	ok(Pace.speed_index == 0 and is_equal_approx(Engine.time_scale, 1.0), "kayıt yoksa hız x1")
	Pace.path = "user://ayarlar.cfg"

	Pace.reset_monitor()
	for i in Pace.WINDOW:
		Pace.observe(0.016)
	ok(not Pace.lite, "akıcı kareler hafif modu açmaz")
	for i in Pace.WINDOW:
		Pace.observe(0.08 if i % 4 == 0 else 0.016)
	ok(not Pace.lite, "ara sıra yavaş kare (%25) hafif modu açmaz")
	for i in Pace.WINDOW:
		Pace.observe(2.0)
	ok(not Pace.lite, "uzun duraklamalar (pencere gizli) yavaş kare sayılmaz")
	for i in Pace.WINDOW:
		Pace.observe(0.08)
	ok(Pace.lite, "sürekli yavaş kareler hafif modu açar")
	ok(Pace.spark_count(10) == 5 and Pace.spark_count(1) == 1, "hafif modda parçacık yarıya iner, en az 1 kalır")
	ok(Pace.ribbon_steps() == 6 and not Pace.allows_shake(), "hafif modda kurdele kısalır, sarsıntı kapanır")
	Pace.reset_monitor()
	ok(Pace.spark_count(10) == 10 and Pace.ribbon_steps() == 12 and Pace.allows_shake(), "normal modda hiçbir şey kısılmaz")


## Kalite kademeleri: orta yavaşlık yalnız ağır süsleri kapatır, uzun akıcılık kademeyi geri açar,
## makine toparlanır toparlanmaz yeniden yavaşlıyorsa kademe kilitlenir.
func _test_pace_tiers() -> void:
	Pace.reset_monitor()
	for i in Pace.WINDOW:
		Pace.observe(0.040 if i % 2 == 0 else 0.016)   # yarısı hafif yavaş ama hiçbiri 0.045'i aşmıyor
	ok(Pace.level == 1 and Pace.reduced and not Pace.lite, "orta yavaşlık kademe 1: ağır süsler kapanır, hafif mod değil")
	ok(Pace.spark_count(10) == 7 and Pace.spark_count(1) == 1, "kademe 1'de parçacık dörtte bir kısılır, en az 1 kalır")
	ok(Pace.allows_shake() and Pace.tick_scale() == 1.5, "kademe 1'de sarsıntı kalır, süs güncellemesi seyrekleşir")
	for i in Pace.WINDOW:
		Pace.observe(0.08)
	ok(Pace.level == 2 and Pace.lite, "sürekli yavaşlık kademe 2'ye çıkarır")

	# akıcı pencereler: kademe birer basamak geri açılır
	for window in Pace.CALM_WINDOWS:
		ok(Pace.level == 2, "akıcı pencere %d: kademe henüz düşmedi" % window)
		for i in Pace.WINDOW:
			Pace.observe(0.016)
	ok(Pace.level == 1 and not Pace.lite and Pace.reduced, "yeterince akıcı pencereden sonra kademe 2'den 1'e iner")
	for window in Pace.CALM_WINDOWS:
		for i in Pace.WINDOW:
			Pace.observe(0.016)
	ok(Pace.level == 0 and not Pace.reduced, "akıcılık sürerse kademe tamamen kapanır")

	# toparlanır toparlanmaz yeniden yavaşlama: iki nükste kilitlenir
	Pace.reset_monitor()
	for relapse in Pace.MAX_RELAPSES + 1:
		for i in Pace.WINDOW:
			Pace.observe(0.08)
		for window in Pace.CALM_WINDOWS * 2:
			for i in Pace.WINDOW:
				Pace.observe(0.016)
	for i in Pace.WINDOW:
		Pace.observe(0.08)
	ok(Pace.locked and Pace.level == 2, "tekrar tekrar yavaşlayan makinede kademe kilitlenir")
	for window in Pace.CALM_WINDOWS * 2:
		for i in Pace.WINDOW:
			Pace.observe(0.016)
	ok(Pace.level == 2, "kilitli kademe akıcı karelerle de açılmaz")
	Pace.reset_monitor()
	ok(not Pace.locked and Pace.level == 0 and not Pace.lite and not Pace.reduced, "sıfırlama kademeyi ve kilidi temizler")
	ok(Pace.tick_scale() == 1.0 and Pace.quality_text() == "", "kademe 0'da süs güncellemesi aralığı değişmez, kalite notu yok")
	Pace.level = 1
	Pace.reduced = true
	ok(Pace.tick_scale() == 1.5, "kademe 1'de süs güncellemesi 1.5 kat seyrekleşir")
	Pace.level = 2
	Pace.lite = true
	ok(Pace.tick_scale() == 2.0, "hafif modda süs güncellemesi iki kat seyrekleşir")
	ok(Pace.quality_text().contains("hafif") and not Pace.quality_text().contains("geri açılmaz"), "hafif kademe nedeni söyler")
	Pace.locked = true
	ok(Pace.quality_text().contains("geri açılmaz"), "kilitli kademe geri açılmayacağını söyler")
	Pace.reset_monitor()


## Kare bütçesi: aynı karede ön plan işi pay alır, arka plan işi toparlanma ve etkileşim sırasında bekler.
func _test_frame_budget() -> void:
	FrameBudget.begin_frame()
	var now := Time.get_ticks_usec()
	var foreground := FrameBudget.deadline(false)
	ok(foreground > now and foreground - now <= FrameBudget.MAX_SLICE, "ön plan işi sınırlı bir kare payı alır")
	ok(FrameBudget.deadline(true) < 0, "ilk karelerde (toparlanma) arka plan işi bekler")
	FrameBudget.account(Time.get_ticks_usec() - FrameBudget.MAX_SLICE * 10)
	ok(FrameBudget.deadline(false) < 0, "pay tükenince aynı karede yeni iş verilmez")
	FrameBudget.interaction()
	ok(FrameBudget.deadline(true) < 0, "kullanıcı etkileşimi sırasında arka plan işi bekler")


## Pencere arka plana geçince kare sınırı düşer ve kalite izleme durur; odağa dönünce izleme baştan başlar.
func _test_window_focus() -> void:
	Pace.reset_monitor()
	Pace.set_focus(false)
	ok(Engine.max_fps == Pace.BACKGROUND_FPS and not Pace.focused, "arka planda kare sınırı düşer")
	for i in Pace.WINDOW * 2:
		Pace.observe(0.10)   # saniyede 10 kare: arka planda beklenen hız
	ok(Pace.level == 0 and not Pace.lite, "arka plandaki yavaş kareler kaliteyi düşürmez")
	for i in Pace.WINDOW - 1:
		Pace.observe(0.08)
	Pace.set_focus(true)
	ok(Engine.max_fps == 0 and Pace.focused, "odağa dönünce kare sınırı kalkar")
	Pace.observe(0.016)
	ok(Pace.level == 0, "odak değişince yarım kalan pencere sayımı sıfırlanır")
	Pace.set_focus(true)
	ok(Engine.max_fps == 0, "aynı odak durumu yinelenirse bir şey değişmez")
	Pace.reset_monitor()


## Doku pişirici: her iş tam bir kez bitirilir, sonuçlar paylaşılan önbelleği ezmez, görüntü üreticileri
## işçi iş parçacığına güvenle verilebilecek kadar belirlidir (aynı girdi, aynı pikseller).
func _test_texture_baker() -> void:
	var sizes: Array[Vector2i] = []
	var baker := TextureBaker.new()
	for n in 3:
		baker.add(func(): return Image.create_empty(7 + n, 5, false, Image.FORMAT_RGBA8),
			func(texture: ImageTexture): sizes.append(Vector2i(texture.get_width(), texture.get_height())))
	ok(baker.pending() == 3, "pişirici üç işi bekletir")
	baker.finish_all()
	sizes.sort_custom(func(a: Vector2i, b: Vector2i): return a.x < b.x)
	ok(baker.pending() == 0 and sizes == [Vector2i(7, 5), Vector2i(8, 5), Vector2i(9, 5)], "bütün işler bitirilir, her biri bir kez")

	# kare bütçesiyle toplama: biten işler sırayla alınır, hepsi sonunda tamamlanır
	var finished := [0]
	var slow := TextureBaker.new()
	for n in 12:
		slow.add(func(): return Image.create_empty(4, 4, false, Image.FORMAT_RGBA8), func(_t: ImageTexture): finished[0] += 1)
	var tries := 0
	while slow.collect(Time.get_ticks_usec() + 2000) and tries < 5000:
		tries += 1
		OS.delay_msec(1)
	ok(finished[0] == 12 and slow.pending() == 0, "bütçeli toplama bütün işleri sonunda bitirir")

	var batch: Array[Dictionary] = []
	var done := [0]
	for n in 4:
		batch.append({"build": Engraving.plate_image.bind(n, Defs.Role.WITCH, 0),
			"finish": func(_t: ImageTexture): done[0] += 1})
	TextureBaker.bake_now(batch)
	ok(done[0] == 4, "toplu pişirme dönmeden önce bütün işleri bitirir")

	# önbellek: önce üretilen doku korunur, yeni anahtar yerleşir
	var first := Engraving.plate(2, Defs.Role.NUMBER, 5)
	var stranger := ImageTexture.create_from_image(Image.create_empty(3, 3, false, Image.FORMAT_RGBA8))
	Engraving.store_plate(2, Defs.Role.NUMBER, 5, stranger)
	ok(is_same(first, Engraving.plate(2, Defs.Role.NUMBER, 5)), "hazır gravür arka planda gelen kopyayla ezilmez")
	ok(not Engraving.has_plate(0, Defs.Role.NUMBER, 15), "kullanılmamış gravür anahtarı boş")
	Engraving.store_plate(0, Defs.Role.NUMBER, 15, stranger)
	ok(Engraving.has_plate(0, Defs.Role.NUMBER, 15) and is_same(Engraving.plate(0, Defs.Role.NUMBER, 15), stranger),
		"arka planda gelen gravür boş anahtara yerleşir")
	ok(not CardFace.has_face(1, true, true), "kullanılmayan kart yüzü anahtarı boş")
	CardFace.store_face(1, true, true, stranger)
	ok(CardFace.has_face(1, true, true), "arka planda gelen kart yüzü önbelleğe girer")

	# üreticiler belirli ve beklenen boyutta
	var plate_a := Engraving.plate_image(1, Defs.Role.KING, Defs.RANK_KING)
	var plate_b := Engraving.plate_image(1, Defs.Role.KING, Defs.RANK_KING)
	ok(plate_a.get_data() == plate_b.get_data() and plate_a.get_size() == Vector2i(Engraving.PLATE_W, Engraving.PLATE_H),
		"gravür görüntüsü belirli ve doğru boyutta")
	ok(CardFace.face_image(0, false).get_size() == CardFace.SIZE and CardBack.image().get_size() == CardBack.SIZE,
		"kart yüzü ve sırtı doğru boyutta üretilir")
	var moon := NightScene.moon_image()
	var land := NightScene.skyline_image()
	ok(moon.get_size() == Vector2i(NightScene.MOON_SIZE, NightScene.MOON_SIZE) and land.get_size() == Vector2i(NightScene.W, NightScene.LAND_H),
		"ay ve siluet görüntüleri doğru boyutta")
	ok(land.get_data() == NightScene.skyline_image().get_data(), "siluet görüntüsü iki üretimde aynı")
	var land_rect := Rect2i(Vector2i.ZERO, land.get_size())
	var windows_inside := true
	for pane in NightScene.window_rects():
		windows_inside = windows_inside and land_rect.encloses(pane.grow(2))
	ok(windows_inside, "kule pencereleri çerçeveleriyle siluet dokusunun içinde")

	# panel kaplamaları: iki üretim aynı, boyut istenen kadar, büyük kenar boşluğu bırakmaz
	var shade_a := UITheme.panel_shade_image(Vector2i(113, 106))
	ok(shade_a.get_size() == Vector2i(113, 106) and shade_a.get_data() == UITheme.panel_shade_image(Vector2i(113, 106)).get_data(),
		"panel kaplaması belirli ve istenen boyutta")
	ok(not UITheme.has_panel_shade(Vector2i(31, 29)), "kullanılmayan kaplama boyutu boş")
	UITheme.store_panel_shade(Vector2i(31, 29), stranger)
	UITheme.store_panel_shade(Vector2i(31, 29), ImageTexture.create_from_image(shade_a))
	ok(UITheme.has_panel_shade(Vector2i(31, 29)) and is_same(UITheme._panel_shade(Vector2i(31, 29)), stranger),
		"kaplama önbelleğe ilk gelenle yerleşir, sonrakiler ezmez")
	ok(UITheme.SHADE_SIZES.size() >= 6 and UITheme.SHADE_SIZES.count(Vector2i(136, 214)) == 1,
		"ısıtılan panel boyutları listede tekrarsız duruyor")


## Süs efektleri tavanı: tavan dolunca yenileri açılmaz, efektler ağaçtan çıkınca sayaç geri iner.
func _test_effect_cap() -> void:
	Pace.reset_monitor()
	var stage := Control.new()
	root.add_child(stage)
	await process_frame   # ağaca girdiğinden emin ol: sayaç yalnızca ağaçtaki ebeveynlerde tutulur
	var base := UITheme.live_effects()
	for i in UITheme.EFFECT_CAP + 6:
		UITheme.spark_burst(stage, Vector2(10, 10), Color.WHITE, 3)
	ok(stage.get_child_count() == UITheme.EFFECT_CAP - base, "efekt tavanı dolunca yeni kıvılcım açılmaz (%d efekt)" % stage.get_child_count())
	var before := stage.get_child_count()
	UITheme.shockwave(stage, Vector2(20, 20), Color.RED, 1.0)
	ok(stage.get_child_count() == before, "tavan doluyken şok dalgası da açılmaz")
	ok(UITheme.live_effects() == UITheme.EFFECT_CAP, "canlı efekt sayacı tavanda")
	stage.get_child(0).free()
	ok(UITheme.live_effects() == UITheme.EFFECT_CAP - 1, "efekt ağaçtan çıkınca sayaç iner")
	UITheme.shockwave(stage, Vector2(20, 20), Color.RED, 1.0)
	ok(UITheme.live_effects() == UITheme.EFFECT_CAP, "yer açılınca yeni efekt kabul edilir")
	stage.free()
	ok(UITheme.live_effects() == base, "ebeveyn silinince bütün efektler sayaçtan düşer")
	ok(UITheme.effect_cap() == UITheme.EFFECT_CAP, "kademe 0'da tavan tam")
	Pace.level = 1
	Pace.reduced = true
	ok(UITheme.effect_cap() == UITheme.EFFECT_CAP / 2, "kademe 1'de tavan yarıya iner")
	Pace.reset_monitor()
	var detached := Control.new()
	UITheme.spark_burst(detached, Vector2.ZERO, Color.WHITE, 3)
	ok(detached.get_child_count() == 1 and UITheme.live_effects() == base, "ağaçta olmayan ebeveynde sayaç tutulmaz, efekt yine eklenir")
	detached.free()


## Cadı özeti metni önbelleğe alınır; aynı (aile, günah, seviye) için aynı metin, farklısı için farklı metin gelir.
func _test_witch_summary_cache() -> void:
	var run := RunState.new()
	var w := run.get_witch(1)
	var empty_text := UITheme.witch_summary(w)
	ok(empty_text.contains("Boş"), "günahsız cadı 'Boş' yazar")
	w.sin = Defs.Sin.OFKE
	w.level = 2
	var first := UITheme.witch_summary(w)
	ok(first != empty_text and first.contains("Sv.2"), "günah ve seviye metne yansır")
	w.level = 3
	ok(UITheme.witch_summary(w).contains("Sv.3"), "seviye artınca önbellek eski metni vermez")
	w.sin = Defs.Sin.NONE
	ok(UITheme.witch_summary(w) == empty_text, "günah silinince boş cadı metni geri gelir")
	var other := run.get_witch(2)
	ok(UITheme.witch_summary(other) != empty_text, "aile adı metni ayırır")


## Yedi günah mührü: boyut, kesilmiş köşeler, birbirinden farklı görünüm ve yardımcılar.
func _test_sin_sigils() -> void:
	ok(Defs.SIN_COLORS.size() == Defs.SIN_NAMES.size(), "her günahın (ve Boş'un) bir mühür rengi var")
	ok(SinSigil.EMBLEMS.size() == Defs.SIN_NAMES.size(), "her günahın bir amblemi var")
	var images: Array[Image] = []
	for sin in range(1, Defs.SIN_NAMES.size()):
		var emblem: Array = SinSigil.EMBLEMS[sin]
		var filled := 0
		var square := emblem.size() == 9
		for row: String in emblem:
			square = square and row.length() == 9
			filled += row.count("#")
		ok(square and filled >= 18, "%s amblemi 9x9 ve yeterince dolu" % Defs.SIN_NAMES[sin])
		var img := SinSigil.image(sin)
		images.append(img)
		ok(img.get_width() == SinSigil.DISC and img.get_height() == SinSigil.DISC, "mühür 24x24")
		ok(img.get_pixel(0, 0).a == 0.0 and img.get_pixel(SinSigil.DISC - 1, SinSigil.DISC - 1).a == 0.0, "mührün köşeleri saydam (yuvarlak disk)")
		ok(img.get_pixel(SinSigil.DISC / 2 - 1, 0).a == 1.0 and img.get_pixel(SinSigil.DISC / 2, SinSigil.DISC / 2).a == 1.0, "mührün kenarı ve merkezi dolu")
	var distinct := true
	for i in images.size():
		for j in range(i + 1, images.size()):
			distinct = distinct and images[i].get_data() != images[j].get_data()
	ok(distinct, "yedi mühür birbirinden farklı çizilir")
	ok(SinSigil.image(Defs.Sin.NONE).get_pixel(SinSigil.DISC / 2, SinSigil.DISC / 2).a == 0.0, "günahsız için boş mühür")
	ok(SinSigil.upper("Kibir") == "KİBİR" and SinSigil.upper("Kıskançlık") == "KISKANÇLIK" and SinSigil.upper("Tembellik") == "TEMBELLİK",
		"Türkçe büyük harf: i -> İ, ı -> I")
	var witch := C(0, 0)
	ok(SinSigil.of_witch(witch) == 0, "günahsız cadı mühür taşımaz")
	witch.sin = Defs.Sin.OFKE
	ok(SinSigil.of_witch(witch) == 0, "seviyesi 0 olan cadı mühür taşımaz")
	witch.level = 2
	ok(SinSigil.of_witch(witch) == Defs.Sin.OFKE and SinSigil.of_witch(C(0, 5)) == 0, "mühür yalnızca günahlı cadıda")
	var wrath_witch := C(0, 0)
	wrath_witch.sin = Defs.Sin.OFKE
	wrath_witch.level = 2
	var greed_witch := C(1, 0)
	greed_witch.sin = Defs.Sin.ACGOZLULUK
	greed_witch.level = 1
	var idle_witch := C(2, 0)
	var held := [wrath_witch, greed_witch, idle_witch, C(3, 0)]
	var notes := ["Aşk Öfke: +4 çarpan", "Yeni el türü: +1 çarpan", "Nefret Açgözlülük: +$1"]
	ok(SinSigil.fired_families(held, notes) == [0, 1], "puan notunda adı geçen günahlı cadıların aileleri bulunur")
	ok(SinSigil.fired_families(held, ["Ustalık Sv.1: +0.5 çarpan"]).is_empty(), "cadıyla ilgisiz notlar mührü tetiklemez")
	ok(SinSigil.fired_families([idle_witch], ["Korku Öfke: +1 çarpan"]).is_empty(), "günahsız cadı not yazsa bile tetiklenmez")
	var icon := SinSigil.icon(0)
	ok(not icon.visible, "günahsız simge gizli")
	SinSigil.set_icon(icon, Defs.Sin.SEHVET)
	ok(icon.visible and int(icon.get_meta("sin")) == Defs.Sin.SEHVET, "set_icon günahı yazar ve gösterir")
	SinSigil.set_glow(icon, true)
	ok(bool(icon.get_meta("glow")), "set_glow haleyi açar")
	SinSigil.set_glow(icon, false)
	ok(not bool(icon.get_meta("glow")), "set_glow haleyi kapatır")
	SinSigil.set_icon(icon, 99)
	ok(not icon.visible and int(icon.get_meta("sin")) == 0, "geçersiz günah simgeyi gizler")
	icon.free()


## Cadı gravürü günaha göre ayrışır; diğer rollerin önbellek anahtarı bundan etkilenmez.
func _test_witch_plates() -> void:
	var plain := Engraving.plate_key(0, Defs.Role.WITCH, 0)
	var keys := {plain: true}
	for sin in range(1, Defs.SIN_NAMES.size()):
		keys[Engraving.plate_key(0, Defs.Role.WITCH, sin)] = true
	ok(keys.size() == Defs.SIN_NAMES.size(), "her günah cadı gravürüne ayrı önbellek anahtarı verir")
	ok(Engraving.plate_key(0, Defs.Role.WITCH, 99) == plain, "geçersiz günah mühürsüz gravüre düşer")
	ok(Engraving.plate_key(0, Defs.Role.KING, 5) == Engraving.plate_key(0, Defs.Role.KING, 0), "Kral gravürü günah numarasından etkilenmez")
	ok(Engraving.plate_key(1, Defs.Role.NUMBER, 4) != Engraving.plate_key(1, Defs.Role.NUMBER, 5), "sayı kartlarında nokta sayısı anahtara girer")
	var bare := Engraving.plate_image(0, Defs.Role.WITCH, 0)
	var wrath := Engraving.plate_image(0, Defs.Role.WITCH, Defs.Sin.OFKE)
	var lust := Engraving.plate_image(0, Defs.Role.WITCH, Defs.Sin.SEHVET)
	ok(wrath.get_size() == bare.get_size(), "mühür gravür boyutunu değiştirmez")
	var corner := Rect2i(Engraving.SEAL_AT, Vector2i(SinSigil.DISC, SinSigil.DISC))
	ok(wrath.get_region(corner).get_data() != bare.get_region(corner).get_data(), "günahlı cadının sol üst köşesinde mühür var")
	ok(wrath.get_region(corner).get_data() != lust.get_region(corner).get_data(), "farklı günahlar farklı mühür basar")
	var tinted := false
	for y in bare.get_height():
		for x in range(corner.end.x, bare.get_width()):
			tinted = tinted or bare.get_pixel(x, y) != wrath.get_pixel(x, y)
	ok(tinted, "dolunayın ışığı günahın rengine çalar (mührün dışında da fark var)")
	var untouched := true
	for y in range(Engraving.SEAL_AT.y + SinSigil.DISC, bare.get_height()):
		for x in range(bare.get_width()):
			untouched = untouched and (bare.get_pixel(x, y).a > 0.95) == (wrath.get_pixel(x, y).a > 0.95)
	ok(untouched, "mühür figürün alt yarısındaki opak pikselleri değiştirmez")


## Boş (saydam) w x h resim; `fill` verilirse bütün piksellerini o renge boyar.
func _blank(w: int, h: int, fill := Color(0, 0, 0, 0)) -> Image:
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img.fill(fill)
	return img


## 8 bitlik resimden okunan renk, yazılan gerçek renkten en fazla bir basamak sapabilir.
func _near(a: Color, b: Color, tol := 0.012) -> bool:
	return absf(a.r - b.r) <= tol and absf(a.g - b.g) <= tol and absf(a.b - b.b) <= tol and absf(a.a - b.a) <= tol


## Piksel cilası: her adım saf ve tekrarlanabilir olmalı, figürün siluetine ve boş zemine zarar vermemeli.
func _test_pixel_polish() -> void:
	# ton geçişi: aynı boyut, yalnızca s/m/h harfleri değişir, çıktı tekrarlanabilir
	var motif := PixelArt.upscale(Engraving.ROSE)
	var soft := Polish.blend_tones(motif)
	ok(soft.size() == motif.size() and String(soft[0]).length() == String(motif[0]).length(), "ton geçişi motif boyutunu korur")
	var changed := 0
	var stable := true
	for y in motif.size():
		var before: String = motif[y]
		var after: String = soft[y]
		for x in before.length():
			if before[x] != after[x]:
				changed += 1
				stable = stable and Polish.RAMP.contains(before[x]) and Polish.RAMP.contains(after[x])
	ok(changed > 20 and stable, "ton geçişi yalnızca boya basamaklarının sınırında damalı piksel değiştirir (%d piksel)" % changed)
	ok(Polish.blend_tones(motif) == soft, "ton geçişi her çağrıda aynı sonucu verir")
	var strip := Polish.blend_tones(["smh", "smh"])
	ok(strip == ["smh", "smh"], "ince şerit (üç komşusu aynı olmayan pikseller) olduğu gibi kalır")

	# yansıyan ışık: mürekkep ve boşluk değişmez, üst-sol kenar parlar
	var ink := Color("#24182e")
	var dye := Color(0.86, 0.30, 0.55)
	var tile := _blank(9, 9)
	tile.fill_rect(Rect2i(1, 1, 7, 7), ink)
	tile.fill_rect(Rect2i(2, 2, 5, 5), PixelArt.shade(dye, -0.5))
	var before_tile := tile.duplicate() as Image
	Polish.rim_and_bounce(tile, ink, dye)
	ok(tile.get_pixel(0, 0) == before_tile.get_pixel(0, 0) and tile.get_pixel(1, 1) == before_tile.get_pixel(1, 1), "cila mürekkep ve boşluğa dokunmaz")
	ok(tile.get_pixel(2, 2).get_luminance() > before_tile.get_pixel(2, 2).get_luminance(), "ışığa dönük sol üst köşe parlar")
	ok(tile.get_pixel(6, 6) != before_tile.get_pixel(6, 6) and tile.get_pixel(6, 6).a == 1.0, "gölgedeki sağ alt köşe yansıyan ışık alır")
	ok(tile.get_pixel(4, 4) == before_tile.get_pixel(4, 4), "yüzün ortası değişmez")

	# altın parıltısı: yalnızca iç yüzeydeki parlak altın piksele yıldız konur
	var light := Color("#ffe1a1")
	var gold := _blank(11, 11, Color("#b48149"))
	gold.set_pixel(5, 5, light)
	gold.set_pixel(0, 0, light)   # kenardaki parlak piksel aday değil
	Polish.gold_glints(gold, light, 3, 2)
	ok(_near(gold.get_pixel(5, 5), Polish.TWINKLE) and _near(gold.get_pixel(0, 0), light), "parıltı iç yüzeye konur, kenara konmaz")
	ok(gold.get_pixel(6, 5).get_luminance() > Color("#b48149").get_luminance() and gold.get_pixel(5, 3).get_luminance() > Color("#b48149").get_luminance(), "yıldızın kolları iki piksel uzar")
	var nothing := _blank(8, 8, Color("#b48149"))
	Polish.gold_glints(nothing, light, 1)
	ok(_near(nothing.get_pixel(4, 4), Color("#b48149")), "parlak altın yoksa hiçbir şey çizilmez")

	# aile arması: boş köşeye basılır, dolu resme basılmaz
	for family in 4:
		var plate := _blank(Engraving.PLATE_W, Engraving.PLATE_H)
		var at := Polish.family_crest(plate, family, Defs.FAMILY_COLORS[family], ink)
		var glyph := PixelArt.glyph_image(PixelArt.FAMILY_KEYS[family])
		var painted := 0
		for y in glyph.get_height():
			for x in glyph.get_width():
				painted += 1 if plate.get_pixel(at.x + x, at.y + y).a > 0.5 else 0
		ok(at.x >= 0 and painted >= 14, "%s arması boş gravüre basılır (%d piksel)" % [Defs.FAMILY_NAMES[family], painted])
	var packed := _blank(Engraving.PLATE_W, Engraving.PLATE_H, Color.WHITE)
	ok(Polish.family_crest(packed, 0, dye, ink) == Vector2i(-1, -1) and packed.get_pixel(3, 3) == Color.WHITE, "dört köşesi dolu gravüre arma basılmaz")
	var one_corner := _blank(Engraving.PLATE_W, Engraving.PLATE_H)
	one_corner.fill_rect(Rect2i(0, 0, 16, 16), Color.WHITE)
	ok(Polish.family_crest(one_corner, 1, dye, ink).x > 0, "dolu köşe atlanır, arma başka köşeye basılır")

	# ışık tozu: yalnızca boş pikselleri boyar
	var full := _blank(64, 60, Color.WHITE)
	Polish.motes(full, 2, dye)
	ok(full.get_data() == _blank(64, 60, Color.WHITE).get_data(), "ışık tozu dolu pikselleri ezmez")
	var sky := _blank(64, 60)
	Polish.motes(sky, 2, dye)
	var specks := 0
	for y in 60:
		for x in 64:
			specks += 1 if sky.get_pixel(x, y).a > 0.0 else 0
	ok(specks >= 5, "ışık tozu boş zemine serpilir (%d piksel)" % specks)
	var again := _blank(64, 60)
	Polish.motes(again, 2, dye)
	ok(again.get_data() == sky.get_data(), "aynı tohum aynı ışık tozunu verir")
	var shaped: Array[PackedByteArray] = []
	for family in 4:
		var themed := _blank(64, 60)
		Polish.motes(themed, 2, dye, 7, family)
		shaped.append(themed.get_data())
	var distinct_motes := true
	for i in 4:
		distinct_motes = distinct_motes and shaped[i] != sky.get_data()
		for j in range(i + 1, 4):
			distinct_motes = distinct_motes and shaped[i] != shaped[j]
	ok(distinct_motes, "ışık tozları ailenin biçimini taşır (kalp, alev, göz, hilal) ve artı biçiminden ayrılır")
	for family in 4:
		var rows: Array = Polish.MOTE_SHAPES[family]
		ok(rows.size() == 3 and String(rows[0]).length() == 3 and String(rows[1]).length() == 3 and String(rows[2]).length() == 3, "%s ışık tozu biçimi 3x3" % Defs.FAMILY_NAMES[family])

	# inci dizisi: her inci 2x2 tam opak, sınır dışına taşan atlanır
	var ring := _blank(100, 100)
	Polish.bead_ring(ring, Vector2(50, 50), 35.0, 28, Color("#b48149"))
	var solid := 0
	for y in 100:
		for x in 100:
			solid += 1 if ring.get_pixel(x, y).a > 0.95 else 0
	ok(solid == 28 * 4, "28 inci, her biri 4 opak piksel (aldı %d)" % solid)
	var clipped := _blank(40, 40)
	Polish.bead_ring(clipped, Vector2(20, 20), 35.0, 28, Color("#b48149"))
	ok(clipped.get_data() == _blank(40, 40).get_data(), "resmin dışına düşen inciler çizilmez")

	# gravürler: cila sonrası da silüet ve kare boyutu sabit, soylu kartlarda arma veya toz var
	var king := Engraving.plate_image(0, Defs.Role.KING, Defs.RANK_KING)
	var number := Engraving.plate_image(0, Defs.Role.NUMBER, 5)
	ok(king.get_size() == Vector2i(Engraving.PLATE_W, Engraving.PLATE_H) and number.get_size() == king.get_size(), "gravür boyutu cilayla değişmez")
	var royal_lights := 0
	for y in king.get_height():
		for x in king.get_width():
			royal_lights += 1 if _near(king.get_pixel(x, y), Polish.TWINKLE) else 0
	ok(royal_lights >= 1, "Kral gravüründe altın parıltısı var")
	ok(Engraving.glow_color(0, Defs.Role.WITCH, Defs.Sin.OFKE) != Engraving.glow_color(0, Defs.Role.WITCH, 0), "günahlı cadının ışığı günahın rengine çalar")
	# kart sırtı: halkada parlak inciler
	var back := CardBack.image()
	var pearl := PixelArt.shade(PixelArt.shade(Color("#b48149"), 0.10), 0.75)
	var shine := 0
	for y in back.get_height():
		for x in back.get_width():
			if Vector2(x + 0.5, y + 0.5).distance_to(Vector2(CardBack.SIZE) / 2.0) > 33.0 and _near(back.get_pixel(x, y), pearl, 0.006):
				shine += 1
	ok(shine >= 20, "kart sırtında madalyonu çevreleyen inci dizisi var (%d parlak piksel)" % shine)
	# simge resmi: doku ile aynı veriyi paylaşır, boyutu mantıksal boyutun iki katıdır ve en az bir parlak piksel taşır
	for key: String in PixelArt.GLYPHS:
		var glyph := PixelArt.glyph_image(key)
		var bright := 0
		for y in glyph.get_height():
			for x in glyph.get_width():
				bright += 1 if glyph.get_pixel(x, y).r >= 0.99 else 0
		ok(Vector2(glyph.get_size()) == PixelArt.glyph_size(key, 1) * PixelArt.DENSITY and Vector2i(PixelArt._glyph_texture(key).get_size()) == glyph.get_size(), "%s simgesi 2x yoğunlukta" % key)
		ok(bright >= 2, "%s simgesinin ışığa dönük kenarı parlak" % key)
	# kâğıt yaşlanması: lekeler resim yuvasının dışında, aileye göre farklı, her çağrıda aynı
	var fox_sets: Array = []
	var in_paper := true
	for family in 4:
		var spots := CardFace.foxing_spots(family)
		fox_sets.append(spots)
		ok(spots.size() == CardFace.FOX_SPOTS, "%s kâğıdında %d yaşlanma lekesi var" % [Defs.FAMILY_NAMES[family], CardFace.FOX_SPOTS])
		for at in spots:
			in_paper = in_paper and not CardFace.WELL.has_point(at) and at.x >= 16 and at.y >= 16 \
				and at.x < CardFace.SIZE.x - 16 and at.y < CardFace.SIZE.y - 16
	ok(in_paper, "yaşlanma lekeleri kâğıdın içinde, resim yuvasının dışında")
	ok(fox_sets[0] != fox_sets[1] and fox_sets[2] != fox_sets[3], "lekeler aileye göre farklı dağılır")
	ok(CardFace.foxing_spots(2) == fox_sets[2] and CardFace.face_image(2, false).get_data() == CardFace.face_image(2, false).get_data(), "kart yüzü her üretimde aynıdır")
	ok(CardFace.face_image(0, false).get_data() != CardFace.face_image(1, false).get_data(), "ailelerin kâğıtları birbirinin kopyası değildir")
	# mühür: ışıma amblemin yanındaki diski günahın rengine yaklaştırır
	var seal := SinSigil.image(Defs.Sin.OFKE)
	var tinted_px := 0
	var wrath: Color = Defs.SIN_COLORS[Defs.Sin.OFKE]
	for y in range(SinSigil.EMBLEM_AT, SinSigil.EMBLEM_AT + 18):
		for x in range(SinSigil.EMBLEM_AT, SinSigil.EMBLEM_AT + 18):
			var px := seal.get_pixel(x, y)
			tinted_px += 1 if px.r > px.b * 1.5 and px.r < wrath.r * 0.8 else 0
	ok(tinted_px >= 10, "amblemin çevresi günahın rengiyle ışır (%d piksel)" % tinted_px)


## Ses: her efekt çalınabilir, tıkırtısız ve duyulur olmalı; müzik dikişsiz döner; ayar kaydedilir.
func _test_sound() -> void:
	for sound: String in Sfx.SOUNDS:
		var wav := Sfx.stream(sound)
		ok(wav != null and wav.data.size() > 400 and wav.mix_rate == Sfx.RATE and wav.format == AudioStreamWAV.FORMAT_16_BITS, "%s sesi üretilir" % sound)
		var samples := Sfx.render(Sfx.SOUNDS[sound])
		var peak := 0.0
		var finite := true
		for v in samples:
			peak = maxf(peak, absf(v))
			finite = finite and not is_nan(v)
		ok(finite and peak > 0.04 and peak <= 1.0, "%s sesi duyulur ve taşmaz (tepe %.2f)" % [sound, peak])
		ok(absf(samples[0]) < 0.02 and absf(samples[samples.size() - 1]) < 0.02, "%s sesi sessizlikten başlar ve sessizliğe biter" % sound)
	ok(DangerEdge.beat_number(0.0) == -1 and DangerEdge.beat_number(DangerEdge.BEAT * 3.0) == 2, "kalp atışı numarası periyodun dörtte birinde artar")
	ok(DangerEdge.beat_number(DangerEdge.BEAT * 3.3) == 3 and DangerEdge.beat_number(DangerEdge.BEAT * 3.3) != DangerEdge.beat_number(DangerEdge.BEAT * 4.3), "her periyotta tek atış")
	ok(Sfx.SOUNDS["pulse"].size() == 2 and Sfx.SOUNDS["pulse"][1][3] > Sfx.SOUNDS["pulse"][0][4], "kalp atışı iki ayrı vuruştur (lub-dub)")
	ok(Ambient.STAR_TINTS.size() == 4, "yıldızlar dört renkte parlar")
	ok(Sfx.stream("yok") == null, "bilinmeyen ses null döner")
	ok(Sfx.mood_pitch(0, 0) == 1.0 and Sfx.mood_pitch(6, 2) > Sfx.mood_pitch(6, 1) and Sfx.mood_pitch(6, 1) > Sfx.mood_pitch(3, 1), "müzik bölüm ilerledikçe ve Patron turunda gerilir")
	ok(Sfx.mood_pitch(99, 0) == Sfx.mood_pitch(RunState.ANTE_COUNT - 1, 0) and Sfx.LOSS_MOOD < 1.0, "müzik gerilimi tavanlıdır, yenilgide perde alçalır")
	Sfx.set_mood(1.2)   # sahneye bağlı olmayan ses sistemi perdeyi sessizce yok sayar
	ok(Sfx._mood_tween == null, "bağlı olmayan sahnede perde animasyonu başlamaz")
	ok(Sfx.stream("select") == Sfx.stream("select"), "üretilen ses önbellekten gelir")
	var baked := Sfx.bake("deal")
	ok(baked.size() == Sfx.render(Sfx.SOUNDS["deal"]).size() * 2 and baked == Sfx.stream("deal").data, "bake akışın PCM verisini aynen üretir")
	var held := Sfx.stream("deal")
	Sfx.store("deal", PackedByteArray([0, 0]))
	Sfx.store("yok", baked)
	ok(Sfx.stream("deal") == held and not Sfx._bank.has("yok"), "hazır ses ezilmez, bilinmeyen ad saklanmaz")
	ok(Sfx.render(Sfx.SOUNDS["deal"]) == Sfx.render(Sfx.SOUNDS["deal"]), "gürültü bile her üretimde aynıdır")
	ok(Sfx.streak_pitch(0) == 1.0 and Sfx.streak_pitch(2) > Sfx.streak_pitch(1) and Sfx.streak_pitch(99) == Sfx.streak_pitch(Defs.TEMPO_MAX), "seri perdeyi yükseltir, tavanı var")
	Sfx.play("click")   # ağaca bağlanmamışken sessizce yok sayılır
	ok(not Sfx._last.has("click"), "sahneye bağlanmamış ses çalınmaz")

	var host := Node.new()
	root.add_child(host)
	Sfx.attach(host)
	Sfx.set_mood(1.2)
	ok(Sfx._mood_tween != null and Sfx._mood_tween.is_valid(), "bağlı sahnede perde animasyonu başlar")
	ok(Sfx._players.size() == Sfx.VOICES and host.get_child_count() >= Sfx.VOICES + 2, "oyuncular ve çan zamanlayıcısı sahneye bağlanır")
	Sfx.play("select")
	ok(Sfx._last.has("select"), "bağlı sahnede ses çalınır")
	var stamp: int = Sfx._last["select"]
	Sfx.play("select")
	ok(Sfx._last["select"] == stamp, "aynı ses çok sık çalınmaz")
	var was := Pace.sound
	Pace.sound = false
	Sfx.play("deny")
	ok(not Sfx._last.has("deny"), "ses kapalıyken hiçbir efekt çalmaz")
	Pace.sound = was

	# müzik: parçalar sırayla üretilir, bittiğinde döngülü akış kurulur ve uçlar dikişsiz birleşir
	Sfx.build_music_step(3)
	ok(not Sfx.music_ready(), "sırası gelmeyen müzik parçası yok sayılır")
	for step in Sfx.MUSIC_CHUNKS:
		Sfx.build_music_step(step)
	ok(Sfx.music_ready(), "müzik bütün parçalar bitince hazır olur")
	var loop: AudioStreamWAV = Sfx._music_stream
	var length := Sfx.MUSIC_RATE * Sfx.MUSIC_SECONDS
	ok(loop.loop_mode == AudioStreamWAV.LOOP_FORWARD and loop.loop_end == length and loop.data.size() == length * 2, "müzik döngülüdür ve tam 8 saniyedir")
	ok(absi(loop.data.decode_s16(0) - loop.data.decode_s16((length - 1) * 2)) < 4000, "müziğin başı ve sonu birbirine uyar (döngüde tıkırtı yok)")
	var tail := loop.data.decode_s16((length - 1) * 2)
	ok(tail != 0 or loop.data.decode_s16((length - 2) * 2) != 0, "son parça bölme artığını da kapatır (sessiz kuyruk kalmaz)")
	host.free()
	Sfx.play("click")
	ok(not Sfx._last.has("click"), "sahnesi silinen ses sistemi susar, hata vermez")

	# ayar: kaydedilir, duraklatma menüsü ve M tuşu aynı ayarı değiştirir
	Pace.path = "user://ayarlar_ses_test.cfg"
	Pace.sound = false
	Pace.save_settings()
	Pace.sound = true
	Pace.load_settings()
	ok(not Pace.sound, "ses ayarı dosyaya yazılır ve geri okunur")
	var menu := PauseMenu.new()
	root.add_child(menu)
	await process_frame
	menu.open(RunState.new())
	ok(menu.sound_btn.text == "Ses: kapalı (M)", "duraklatma menüsü sesin kapalı olduğunu yazar")
	menu.handle_key(KEY_M)
	ok(Pace.sound and menu.sound_btn.text == "Ses: açık (M)", "M tuşu sesi açar ve düğme yazısı güncellenir")
	menu.free()
	Pace.sound = true
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Pace.path))
	Pace.path = "user://ayarlar.cfg"


## Tanıtım bandı: bölümün ilk turu ve Patron turu için içerik, ara tur için sessizlik.
func _test_round_banner() -> void:
	var run := RunState.new()
	for ante in RunState.ANTE_COUNT:
		run.ante = ante
		run.stage = 1
		ok(RoundBanner.plan(run).is_empty(), "ara tur tanıtılmaz")
		run.stage = 0
		var opening := RoundBanner.plan(run)
		var sin: int = Defs.ANTE_SINS[ante]
		ok(opening["sin"] == sin and not opening["boss"], "bölüm girişi o bölümün günahını taşır")
		ok(String(opening["title"]).contains("BÖLÜMÜ") and String(opening["title"]).begins_with(SinSigil.upper(Defs.SIN_NAMES[sin])), "giriş başlığı günahın adıdır")
		ok(String(opening["sub"]).contains(RunState.boss_rule(sin as Defs.Sin).trim_prefix("PATRON: ")), "giriş altyazısı Patron kuralını önceden söyler")
		run.stage = 2
		var boss := RoundBanner.plan(run)
		ok(boss["boss"] and String(boss["title"]).begins_with("PATRON"), "Patron turu başlığı")
		ok(String(boss["sub"]).contains(run.boss_text().trim_prefix("PATRON: ")) and String(boss["sub"]).contains("Hedef %d" % run.target_for(ante, 2)), "Patron altyazısı kural ve hedefi gösterir")
	ok(is_zero_approx(RoundBanner.openness(0.0)) and is_equal_approx(RoundBanner.openness(0.5), 1.0), "bant ortadan açılır ve bekleme boyunca tam açıktır")
	ok(RoundBanner.openness(0.95) < 1.0 and is_zero_approx(RoundBanner.openness(1.0)), "bant sonunda ortada kapanır")
	ok(is_equal_approx(RoundBanner.progress(RoundBanner.DURATION * 2.0), 1.0), "ilerleme 1'de durur")
	run.stage = 1
	var host := Control.new()
	ok(RoundBanner.attach(host, run) == null and host.get_child_count() == 0, "ara turda bant eklenmez")
	run.stage = 0
	var banner := RoundBanner.attach(host, run)
	ok(banner != null and host.get_child_count() == 1 and banner.mouse_filter == Control.MOUSE_FILTER_IGNORE, "bölüm girişinde bant eklenir ve fareyi yutmaz")
	host.free()


## Günah Yolu: kazanılan, düşülen ve ulaşılamayan bölümlerin dizilimi.
func _test_sin_path() -> void:
	var lost := SinPath.layout(3, 2, false)
	var states: Array = lost["states"]
	var rounds: Array = lost["rounds"]
	ok(states.size() == RunState.ANTE_COUNT and rounds.size() == RunState.ANTE_COUNT, "yolda bölüm sayısı kadar mühür var")
	ok(states.slice(0, 3) == [SinPath.State.CLEARED, SinPath.State.CLEARED, SinPath.State.CLEARED], "düşülen bölümden öncekiler geçilmiş")
	ok(states[3] == SinPath.State.FALLEN and rounds[3] == 2, "düşülen bölüm işaretlenir, kazanılan tur sayılır")
	ok(states.slice(4) == [SinPath.State.PENDING, SinPath.State.PENDING, SinPath.State.PENDING], "sonraki bölümler beklemede")
	ok(rounds.slice(0, 3) == [3, 3, 3] and rounds.slice(4) == [0, 0, 0], "geçilen bölümlerde 3 tur, ulaşılmayanlarda 0")
	var first := SinPath.layout(0, 0, false)
	ok(first["states"][0] == SinPath.State.FALLEN and first["rounds"][0] == 0, "ilk turda düşen koşuda hiç tur yok")
	var won := SinPath.layout(RunState.ANTE_COUNT - 1, 2, true)
	ok(won["states"].all(func(s): return s == SinPath.State.CLEARED), "zaferde yedi mühür de geçilmiş")
	ok(SinPath.layout(2, 9, false)["rounds"][2] == 2, "tur sayısı en çok 2'ye sıkışır (düşülen turlar sayılmaz)")
	var run := RunState.new()
	run.ante = 4
	run.stage = 1
	var path := SinPath.new()
	path.setup(run, false, false)
	var fallen_x: float = path._cell_x(4) + SinPath.CELL * 0.5
	ok(path._get_tooltip(Vector2(path._cell_x(0) + 4.0, 5.0)).contains("geçildi"), "geçilen bölümün ipucu")
	ok(path._get_tooltip(Vector2(fallen_x, 5.0)).contains("düştün") and path._get_tooltip(Vector2(fallen_x, 5.0)).contains(Defs.SIN_NAMES[Defs.ANTE_SINS[4]]), "düşülen bölümün ipucu günahı söyler")
	ok(path._get_tooltip(Vector2(path._cell_x(6) + 4.0, 5.0)).contains("ulaşılamadı"), "ulaşılmayan bölümün ipucu")
	ok(path._get_tooltip(Vector2(-50.0, 5.0)) == "", "mühür dışında ipucu yok")
	path.free()
	# Sonsuz Gece'de düşen koşunun yolu, gece rozetini yolun başında taşır
	var night_run := RunState.new()
	night_run.night = 2
	night_run.ante = 1
	var night_path := SinPath.new()
	night_path.setup(night_run, false, false)
	ok(night_path.night == 2 and night_path.badge_rect().end.x < night_path._cell_x(0) and night_path.badge_rect().size == NightBadge.LOGICAL, "yolun başındaki gece rozeti mühürlere taşmaz")
	night_path.setup(RunState.new(), false, false)
	ok(night_path.night == 0, "normal koşuda rozet yok")
	night_path.free()


## Kurallar ekranının Günahlar sayfası: her günah için mühür, nimet-bedel ve Patron kuralı.
func _test_sins_page() -> void:
	var entries := RulesScreen.sin_entries()
	ok(entries.size() == RunState.ANTE_COUNT, "yedi günah listelenir")
	for i in entries.size():
		var e: Dictionary = entries[i]
		var sin: int = Defs.ANTE_SINS[i]
		ok(e["sin"] == sin and String(e["title"]).begins_with("%d. %s" % [i + 1, Defs.SIN_NAMES[sin]]), "günahlar bölüm sırasıyla dizilir")
		ok(String(e["effect"]).contains("Nimet:") and String(e["effect"]).contains("Bedel:"), "%s: nimet ve bedel yazar" % Defs.SIN_NAMES[sin])
		ok(String(e["boss"]).begins_with("PATRON:"), "%s: Patron kuralı yazar" % Defs.SIN_NAMES[sin])
	var screen := RulesScreen.new()
	root.add_child(screen)
	await process_frame   # _ready sayfaları kurar
	ok(screen._rules_page.visible and not screen._sins_page.visible and screen._title.text == "Kurallar", "ekran Kurallar sayfasıyla açılır")
	screen.toggle_page()
	ok(screen._sins_page.visible and not screen._rules_page.visible and screen._title.text == "Yedi Günah", "G ile Günahlar sayfası açılır")
	ok(screen._page_btn.text.begins_with("Kurallar"), "sayfa düğmesi geri dönüşü gösterir")
	screen.toggle_page()
	ok(screen._rules_page.visible and screen._page_btn.text.begins_with("Günahlar"), "ikinci basış Kurallar'a döner")
	screen.free()


## Bit maskeli el değerlendirmesi, önceki sözlük tabanlı hesapla her seçimde aynı sonucu vermeli.
func _reference_hand(cards: Array) -> String:
	if cards.is_empty():
		return "high"
	if cards.size() == Defs.PLAY_LIMIT and HandEvaluator.witch_count(cards) == Defs.PLAY_LIMIT:
		return "sabbat"
	var counts := {}
	var fams := {}
	for c in cards:
		counts[c.rank] = int(counts.get(c.rank, 0)) + 1
		fams[c.family] = true
	var max_count := 0
	var pairs := 0
	for r in counts:
		max_count = maxi(max_count, counts[r])
		if counts[r] == 2:
			pairs += 1
	var ranks: Array = counts.keys()
	ranks.sort()
	var best_run := 0
	var run := 0
	var prev := -100
	for r in ranks:
		run = run + 1 if r == prev + 1 else 1
		best_run = maxi(best_run, run)
		prev = r
	var same_family := fams.size() == 1 and cards.size() == Defs.PLAY_LIMIT
	var found: Array[String] = ["high"]
	if max_count >= 2: found.append("pair")
	if pairs >= 2: found.append("two_pair")
	if max_count >= 3: found.append("trips")
	if max_count == 4: found.append("quads")
	if best_run >= 3: found.append("straight")
	if same_family: found.append("flush")
	if same_family and best_run >= 4: found.append("straight_flush")
	for fam in 4:
		var has := {}
		for c in cards:
			if c.family == fam:
				has[c.rank] = true
		if has.has(Defs.RANK_LETHE) and has.has(Defs.RANK_PRINCESS) and has.has(Defs.RANK_KING):
			found.append("dynasty")
			break
	var best := "high"
	for id in found:
		if HandEvaluator.HANDS[id]["mult"] > HandEvaluator.HANDS[best]["mult"]:
			best = id
	return best


func _test_evaluator_matches_reference() -> void:
	seed(5)
	var deck := CardData.standard_deck()
	var mismatches := 0
	var seen := {}
	for trial in 4000:
		deck.shuffle()
		# küçük bir rank havuzu pair/üçlü/sıra/hanedan gibi nadir elleri sık üretir
		var pool: Array[CardData] = []
		for card in deck:
			if card.rank <= 1 or card.rank >= 10 or randf() < 0.25:
				pool.append(card)
		var pick: Array = pool.slice(0, 1 + randi() % Defs.PLAY_LIMIT)
		var expected := _reference_hand(pick)
		seen[expected] = true
		if hand_id(pick) != expected:
			mismatches += 1
	ok(mismatches == 0, "bit maskeli el değerlendirmesi eski hesapla aynı (%d fark)" % mismatches)
	ok(seen.size() >= 6, "rastgele eller çok sayıda farklı el türünü kapsadı (%d tür)" % seen.size())
	ok(hand_id([C(0, 0), C(1, 0), C(2, 0), C(3, 0)]) == "sabbat" and hand_id([]) == "high", "Sabbat ve boş seçim değişmedi")
	ok(hand_id([C(1, 2), C(1, 3), C(1, 4), C(1, 5)]) == "straight_flush" and hand_id([C(1, 1), C(2, 11), C(3, 12), C(0, 4)]) != "dynasty",
		"Saf Sıra ve karışık aileli Hanedan benzeri el doğru ayrılır")


## Sessiz hesap yalnız açıklama satırlarını atlar: puan, el türü ve mühürler aynı kalır.
func _test_quiet_scoring() -> void:
	seed(21)
	var differences := 0
	var silent_notes := 0
	var loud_notes := 0
	for game in 10:
		var run := RunState.new()
		run.ante = randi() % 7
		run.stage = randi() % 3
		for fam in 4:
			if randf() < 0.8:
				var w := run.get_witch(fam)
				w.sin = (1 + randi() % 7) as Defs.Sin
				w.level = 1 + randi() % 7
		var rs := RoundState.new(run)
		rs.start()
		for pick in 12:
			var sel: Array[CardData] = []
			var pool := rs.hand.duplicate()
			pool.shuffle()
			for i in 1 + randi() % Defs.PLAY_LIMIT:
				sel.append(pool[i])
			if rs.play_error(sel) != "":
				continue
			var loud := rs.preview(sel)
			var quiet := rs.preview(sel, true)
			if loud["total"] != quiet["total"] or loud["hand_id"] != quiet["hand_id"] \
					or loud["new_seals"] != quiet["new_seals"] or loud["seal_reward"] != quiet["seal_reward"] \
					or loud["money"] != quiet["money"] or not is_equal_approx(loud["mult"], quiet["mult"]):
				differences += 1
			silent_notes += quiet["notes"].size()
			loud_notes += loud["notes"].size()
	ok(differences == 0, "sessiz önizleme tam önizlemeyle aynı sayıları verir (%d fark)" % differences)
	ok(silent_notes == 0 and loud_notes > 0, "sessiz önizleme açıklama üretmez, tam önizleme üretir")

	# rehberin örnekleri taramadan sonra da açıklamalı gelir
	var run2 := RunState.new()
	var guide_state := RoundState.new(run2)
	guide_state.start()
	var best := guide_state.best_plays()
	var annotated := true
	for id in best:
		annotated = annotated and best[id]["result"].has("vow") and best[id]["result"].has("notes")
	ok(not best.is_empty() and annotated, "rehber örnekleri tam sonuçla (ahit ve notlarla) saklanır")


## Seçim analizi: aynı seçim ve durum için aynı sonuç gelir, durum ya da seçim değişince yenilenir.
func _test_selection_analysis() -> void:
	var run := RunState.new()
	var rs := RoundState.new(run)
	rs.start()
	var plain: Array[CardData] = []
	for card in rs.hand:
		if not card.is_witch():
			plain.append(card)
	var first: Array[CardData] = [plain[0]]
	var report := rs.analyze(first)
	ok(report["play_error"] == rs.play_error(first) and report["discard_error"] == rs.discard_error(first),
		"analiz, oynama ve atma hatalarını doğrudan sorguyla aynı verir")
	ok(report["preview"]["total"] == rs.preview(first)["total"], "analiz önizlemesi doğrudan önizlemeyle aynı")
	ok(is_same(report, rs.analyze(first)), "aynı seçim ve durum için analiz önbellekten gelir")
	var other: Array[CardData] = [plain[0], plain[1]]
	ok(not is_same(report, rs.analyze(other)), "seçim değişince analiz yenilenir")
	var empty: Array[CardData] = []
	var nothing := rs.analyze(empty)
	ok(nothing["play_error"] != "" and nothing["preview"].is_empty(), "boş seçimde oynama hatası verilir, önizleme boş kalır")
	var again := rs.analyze(first)
	rs.sort_hand(true)
	ok(not is_same(again, rs.analyze(first)), "el sıralanınca (durum değişince) analiz yenilenir")
	var before := rs.analyze(first)
	var played_card := first[0]
	var result := rs.play(first)
	ok(result.has("total"), "analizden sonra el yine oynanabilir")
	var after := rs.analyze([played_card] as Array[CardData])
	ok(after["play_error"] != "" and not is_same(before, after), "oynanan kart artık elde değil: analiz bunu yeni durumdan okur")


## Rehberin budanmış araması, tüm alt kümeleri deneyen kaba kuvvetle aynı sonucu vermeli.
func _brute_best(rs: RoundState) -> Dictionary:
	var best := {}
	var n := rs.hand.size()
	for mask in range(1, 1 << n):
		var cards: Array[CardData] = []
		for i in n:
			if mask & (1 << i):
				cards.append(rs.hand[i])
		if cards.size() > Defs.PLAY_LIMIT or rs.play_error(cards) != "":
			continue
		var r := rs.preview(cards)
		best[r["hand_id"]] = maxi(int(best.get(r["hand_id"], -1)), int(r["total"]))
	return best


func _test_best_plays() -> void:
	seed(11)
	for game in 12:
		var run := RunState.new()
		run.ante = randi() % 7
		run.stage = randi() % 3
		for fam in 4:
			if randf() < 0.6:
				var w := run.get_witch(fam)
				w.sin = (1 + randi() % 7) as Defs.Sin
				w.level = 1 + randi() % 7
		var rs := RoundState.new(run)
		rs.start()
		var plays := rs.best_plays()
		var brute := _brute_best(rs)
		var same := plays.size() == brute.size()
		for id in brute:
			same = same and plays.has(id) and plays[id]["result"]["total"] == brute[id]
		ok(same, "rehber araması kaba kuvvetle aynı (oyun %d)" % game)
		ok(is_same(plays, rs.best_plays()), "el değişmedi: sonuç önbellekten gelir (oyun %d)" % game)
		rs.sort_hand(true)
		ok(not is_same(plays, rs.best_plays()), "el değişince önbellek yenilenir (oyun %d)" % game)

	var solo_run := RunState.new()
	var solo := RoundState.new(solo_run)
	solo.start()
	var witches: Array[CardData] = [solo_run.get_witch(0), solo_run.get_witch(1), solo_run.get_witch(2), solo_run.get_witch(3), C(0, 5)]
	solo.hand.assign(witches)
	solo.revision += 1
	var sabbat := solo.best_plays()
	ok(sabbat.has("sabbat") and sabbat.has("high"), "dört cadı Sabbat olarak, yanındaki kart tek kart olarak önerilir")
	ok(sabbat["high"]["cards"].size() == 1 and not sabbat["high"]["cards"][0].is_witch(), "cadı tek başına önerilmez")


func _test_ember_columns() -> void:
	var low := 1000.0
	var high := -1.0
	var seen := {}
	for index in Ambient.EMBER_COUNT:
		for turn in 40:
			var x := Ambient.ember_column(index, turn)
			low = minf(low, x)
			high = maxf(high, x)
			seen[snappedf(x, 1.0)] = true
	ok(low >= Ambient.EMBER_COLUMN_MIN and high < Ambient.EMBER_COLUMN_MIN + Ambient.EMBER_COLUMN_SPAN, "kor sütunları ekran içinde kalır")
	ok(seen.size() > 200, "kor sütunları her döngüde çeşitlenir (%d farklı)" % seen.size())
	ok(is_equal_approx(Ambient.ember_column(3, 7), Ambient.ember_column(3, 7)), "aynı kor ve döngü hep aynı sütunu verir")


func _test_card_hit_area() -> void:
	var view := CardView.new()
	view.setup(C(0, 5), 5)
	view.rest_y = 12.0
	view.position.y = 12.0
	ok(not view._has_point(Vector2(10, 85)) and view._has_point(Vector2(10, 79)), "dinlenen kartın tıklama alanı kartın kendisi")
	view.position.y = 12.0 - CardView.HOVER_LIFT
	ok(view._has_point(Vector2(10, 82)), "üstüne gelinip kalkan kartın alt kenar şeridi hâlâ karta ait (titreme yok)")
	view.position.y = 12.0 - CardView.SELECT_LIFT
	ok(view._has_point(Vector2(10, 89)) and not view._has_point(Vector2(10, 91)), "seçili kartın şeridi kalkış payı kadar")
	view.position.y = -200.0
	ok(not view._has_point(Vector2(10, 95)), "uzaktan uçan kartın tıklama alanı sınırlı kalır")
	view.free()


func _test_interest_helpers() -> void:
	var run := RunState.new()
	run.money = 12
	ok(run.interest_for(12) == 2 and run.interest_for(4) == 0 and run.interest_for(-3) == 0, "faiz her $%d için $1, eksi para faiz vermez" % Defs.INTEREST_STEP)
	ok(run.interest_for(500) == Defs.INTEREST_CAP, "faiz tavanı aşılmaz")
	ok(run.interest_loss(2) == 0 and run.interest_loss(3) == 1 and run.interest_loss(7) == 1 and run.interest_loss(8) == 2, "harcamanın faiz bedeli basamak geçişine göre hesaplanır")
	ok(run.interest_loss(0) == 0, "hiç harcamamak faiz kaybettirmez")
	var rs := RoundState.new(run)
	rs.start()
	rs.score = rs.target - 1
	var money_before := run.money
	rs.hand.clear()
	rs.hand.append(C(0, 5))
	rs.hand.append(C(1, 5))
	rs.play([rs.hand[0], rs.hand[1]])
	ok(rs.won and rs.reward["interest"] == run.interest_for(money_before), "tur ödülü faizi RunState'ten alır")
	run.money = 12
	var plain: String = ShopOffer.interest_note(run, 3)
	ok(plain.contains("azalır") or plain.contains("değişmez"), "pazar fiyat ipucu faiz etkisini söyler")
	run.money = 1
	ok(ShopOffer.interest_note(run, 3) == "", "alınamayan paket için ipucu yok")


func _test_last_hand_warning() -> void:
	var run := RunState.new()
	var rs := RoundState.new(run)
	rs.start()
	rs.hands_left = 2
	ok(not rs.is_losing_play(1), "birden fazla el varken uyarı yok")
	rs.hands_left = 1
	ok(rs.is_losing_play(rs.target - 1), "son el hedefe yetmiyorsa uyarı verir")
	ok(not rs.is_losing_play(rs.target), "son el hedefi tutturuyorsa uyarı yok")
	rs.score = rs.target - 10
	ok(not rs.is_losing_play(10) and rs.is_losing_play(9), "birikmiş skor hesaba katılır")
	rs.finished = true
	ok(not rs.is_losing_play(0), "biten turda uyarı yok")


func _test_settings_file() -> void:
	Pace.path = "user://ayarlar_ux_test.cfg"
	Pace.speed_index = 0
	Pace.fullscreen = true
	Pace.save_settings()
	Pace.cycle_speed()   # hız kaydı tam ekran seçimini silmemeli
	var cfg := ConfigFile.new()
	ok(cfg.load(Pace.path) == OK and bool(cfg.get_value(Pace.SECTION, "tam_ekran", false)), "hız değişince tam ekran kaydı korunur")
	ok(int(cfg.get_value(Pace.SECTION, "animasyon", 0)) == 1, "hız ve tam ekran aynı dosyada saklanır")
	Pace.fullscreen = false
	Pace.speed_index = 0
	Pace._apply()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Pace.path))
	Pace.path = "user://ayarlar.cfg"


func _test_pause_menu() -> void:
	var menu := PauseMenu.new()
	root.add_child(menu)
	await process_frame   # _ready (arayüz kurulumu) ağaç hazır olunca çalışır
	var log := {"resumed": 0, "rules": 0, "abandoned": 0}
	menu.resumed.connect(func(): log["resumed"] += 1)
	menu.rules_requested.connect(func(): log["rules"] += 1)
	menu.abandoned.connect(func(): log["abandoned"] += 1)
	menu.open(RunState.new())
	ok(menu.visible and "Para $%d" % Defs.START_MONEY in menu.summary.text, "duraklatma menüsü koşu özetini gösterir")
	menu.handle_key(KEY_ESCAPE)
	menu.handle_key(KEY_SPACE)
	ok(log["resumed"] == 2, "Esc ve Boşluk oyuna döner")
	menu.handle_key(KEY_K)
	ok(log["rules"] == 1, "K kurallar sayfasını ister")
	menu.handle_key(KEY_Q)
	ok(log["abandoned"] == 0 and menu.abandon_btn.text.begins_with("Emin"), "koşuyu bırakmak ilk basışta onay ister")
	menu.handle_key(KEY_Q)
	ok(log["abandoned"] == 1 and menu.abandon_btn.text == "Koşuyu bırak (Q)", "ikinci basış koşuyu bırakır, düğme eski haline döner")
	menu.handle_key(KEY_Q)
	UITheme.disarm(menu.abandon_btn)
	menu.handle_key(KEY_Q)
	ok(log["abandoned"] == 1, "onay beklerken sıfırlanan düğme yeniden onay ister")
	var view := CardView.new()
	view.setup(C(0, 5), 5)
	view.set_cursor(true)
	ok(view.cursor, "kart klavye imlecini taşıyabilir")
	view.free()
	menu.free()


func _test_payout() -> void:
	var run := RunState.new()
	var reward := Payout.compute(run, 300, 200, 2, 3)
	ok(reward["base"] == 3 and reward["hands"] == 2 and reward["tempo"] == 2 and reward["boss"] == 0, "ödül kalemleri (aldı: %s)" % str(reward))
	ok(reward["over"] == 1, "hedefin yarısı kadar fazla skor $1 taşırma (aldı: %s)" % str(reward["over"]))
	ok(reward["total"] == reward["base"] + reward["hands"] + reward["interest"] + reward["over"] + reward["tempo"] + reward["boss"], "toplam kalemlerin toplamı")
	ok(Payout.overkill(10000, 100) == Defs.OVERKILL_CAP and Payout.overkill(99, 100) == 0, "taşırma tavanlı, eksik skor ödül vermez")
	ok(Payout.tempo(1) == 0 and Payout.tempo(2) == 1 and Payout.tempo(3) == 2 and Payout.tempo(9) == 2, "tempo ödülü basamakları")
	ok(Payout.compute(run, 100, 100, -4, 0)["hands"] == 0, "eksi el hakkı ödül eksiltmez")
	var text := Payout.breakdown_text(reward)
	ok(text.begins_with("Temel $3") and "Kalan el $2" in text and "Patron" not in text and "Faiz" not in text, "döküm yalnız sıfırdan büyük kalemleri yazar: %s" % text)

	# Patron ganimeti: bölümle büyür, Patron olmayan turda yok
	var boss := RunState.new()
	boss.stage = 2
	var bounties := []
	for ante in RunState.ANTE_COUNT:
		boss.ante = ante
		bounties.append(Payout.boss_bounty(boss))
	ok(bounties[0] == Defs.BOSS_BOUNTY_BASE and bounties[RunState.ANTE_COUNT - 1] == Defs.BOSS_BOUNTY_BASE + 2, "ganimet $%d'den $%d'e büyür" % [bounties[0], bounties[RunState.ANTE_COUNT - 1]])
	ok(bounties[3] == bounties[0] + 1, "ganimet %d bölümde bir artar" % Defs.BOSS_BOUNTY_EVERY)
	boss.stage = 1
	ok(Payout.boss_bounty(boss) == 0, "Patron olmayan turda ganimet yok")
	# gerçek turda kasaya yazılır ve günlüğe işlenir
	var br := RunState.new()
	br.stage = 2
	br.money = 0
	var rs := RoundState.new(br)
	rs.start()
	rs.target = 1
	rs.hand.assign([C(1, 10), C(2, 3)])
	var before := br.money
	rs.play([rs.hand[0], rs.hand[1]])
	ok(rs.won and rs.reward["boss"] == Defs.BOSS_BOUNTY_BASE and br.money == before + rs.reward["total"], "Patron turu ganimeti kasaya geçer")
	ok(br.bounty_earned == Defs.BOSS_BOUNTY_BASE, "ganimet koşu toplamına işlenir")


func _test_pace_follows_hand_count() -> void:
	var run := RunState.new()
	run.ante = 6
	run.stage = 2   # Tembellik Patronu: 1 el hakkı eksik
	var rs := RoundState.new(run)
	rs.start()
	rs.target = 90
	ok(rs.hands_total == Defs.HANDS_PER_ROUND - 1 and rs.hands_left == rs.hands_total, "Tembellik Patronu 3 el bırakır")
	ok(rs.pace() == 30, "tempo eşiği 3 ele bölünür, 4'e değil (aldı: %d)" % rs.pace())
	var normal := RoundState.new(RunState.new())
	normal.start()
	normal.target = 90
	ok(normal.pace() == 23, "olağan turda 4 ele bölünür (aldı: %d)" % normal.pace())
	# kalan el başına gereken puan
	normal.score = 30
	ok(normal.required_after(0) == 20, "3 el kala 60 puan: el başı 20 (aldı: %d)" % normal.required_after(0))
	ok(normal.required_after(60) == 0, "hedefi tamamlayan el için ek gereksinim yok")
	normal.hands_left = 1
	ok(normal.required_after(10) == 0, "son elden sonra el kalmaz, gereksinim gösterilmez")


func _round_with_log(entries: Array, discards_left := 3, money := 4) -> RoundState:
	var run := RunState.new()
	run.money = money
	var rs := RoundState.new(run)
	rs.start()
	rs.target = 400
	rs.discards_left = discards_left
	for e in entries:
		rs.hand_log.append({"id": e[0], "name": e[0], "total": e[1], "cards": e[2], "on_pace": e[1] >= rs.pace()})
	rs.hands_played = entries.size()
	rs.score = 0
	for e in entries:
		rs.score += e[1]
	return rs


func _test_round_review() -> void:
	var weak := _round_with_log([["pair", 40, 2], ["pair", 50, 2], ["pair", 30, 2], ["pair", 20, 2]], 2, 10)
	ok(RoundReview.on_pace_count(weak) == 0 and is_equal_approx(RoundReview.average_cards(weak), 2.0), "karne tempo ve kart sayısını sayar")
	ok(RoundReview.repeated_one_type(weak) and RoundReview.best_entry(weak)["total"] == 50, "aynı tür tekrarı ve en iyi el bulunur")
	var hints := RoundReview.hints(weak)
	ok(hints.size() == RoundReview.MAX_HINTS, "ipucu sayısı tavanlı (aldı: %d)" % hints.size())
	ok("atma hakkı" in hints[0] and "$10" in hints[1], "ipuçları öncelik sırasında: atma hakkı, sonra kasa")
	var lines := RoundReview.lines(weak)
	ok("En iyi el: pair, 50 puan" == lines[0] and lines[2].begins_with("Hedefe") and "(%35)" in lines[2], "kayıp satırları: en iyi el, tempo, eksik puan (%s)" % lines[2])

	var close := _round_with_log([["trips", 100, 4], ["pair", 100, 4], ["pair", 100, 4], ["high", 95, 4]], 0, 0)
	ok("Ramak kaldı" in RoundReview.lines(close)[2] and RoundReview.hints(close).is_empty(), "ramak kalan kayıpta hata ipucu uydurulmaz")

	var won := _round_with_log([["flush", 450, 4]], 3, 0)
	won.finished = true
	won.won = true
	ok(RoundReview.hints(won).is_empty(), "kazanılan turda ipucu yok")
	var win_lines := RoundReview.lines(won)
	ok("1 elde geçtin" in win_lines[2] and "3 el artı" in win_lines[2], "kazanç karnesi artı el sayısını söyler")

	var boss_run := RunState.new()
	boss_run.stage = 2
	boss_run.rounds_won = 3
	var br := RoundState.new(boss_run)
	br.start()
	br.target = 1000
	br.hands_played = 2
	br.hand_log.append({"id": "high", "name": "Yüksek Kart", "total": 10, "cards": 1, "on_pace": false})
	br.hand_log.append({"id": "pair", "name": "Çift", "total": 20, "cards": 2, "on_pace": false})
	br.score = 30
	br.discards_left = 0
	var boss_hints := RoundReview.hints(br)
	ok(boss_hints.any(func(h: String): return "Patron kuralı" in h and "PATRON" not in h), "Patron turunda kural hatırlatılır")
	ok(boss_hints.any(func(h: String): return "cadıya günah" in h) or boss_hints.size() == RoundReview.MAX_HINTS, "kazanılmış tur olup cadısı boşsa cadı ipucu verilir ya da liste dolar")
	var kibir_run := RunState.new()
	kibir_run.stage = 2
	kibir_run.rounds_won = 3
	var kr := RoundState.new(kibir_run)
	kr.start()
	kr.hands_played = 3
	for i in 3:
		kr.hand_log.append({"id": "high", "name": "Yüksek Kart", "total": 5, "cards": 1, "on_pace": false})
	kr.score = 15
	ok(not RoundReview.hints(kr).any(func(h: String): return "ortalama" in h), "Kibir Patronunda tek kart zorunlu: ince el uyarısı verilmez")
	var kib_run2 := RunState.new()
	kib_run2.ante = 0
	kib_run2.stage = 2
	ok(kib_run2.boss_sin() == Defs.Sin.KIBIR, "ilk bölümün Patronu Kibir")


func _test_shop_offers() -> void:
	seed(5)
	var run := RunState.new()
	var offers_ok := true
	var empty_cover := true
	for i in 200:
		var offers := ShopPack.roll_offers(run)
		offers_ok = offers_ok and offers.size() == Defs.SHOP_OFFERS
		for a in offers.size():
			for b in range(a + 1, offers.size()):
				offers_ok = offers_ok and not offers[a].same_as(offers[b])
		var gives_sin := false
		for p in offers:
			if p.kind == ShopPack.Kind.WITCH and run.get_witch(p.family).sin == Defs.Sin.NONE:
				gives_sin = true
		empty_cover = empty_cover and gives_sin
	ok(offers_ok, "pazar her seferinde 3 farklı paket verir")
	ok(empty_cover, "günahsız cadı varken pazar ona günah veren paket garanti eder")
	# tüm cadılar günahlı ve tavanda değilken de ilerleme paketi çıkar
	for fam in 4:
		var w := run.get_witch(fam)
		w.sin = (1 + fam) as Defs.Sin
		w.level = 2
	var progress := true
	for i in 300:
		var offers := ShopPack.roll_offers(run)
		var found := false
		for p in offers:
			found = found or p.kind == ShopPack.Kind.WITCH or p.kind == ShopPack.Kind.RITUAL
		progress = progress and found
	ok(progress, "her pazarda en az bir cadı ya da ritüel paketi var")
	ok(ShopPack.empty_witch_families(run).is_empty(), "tüm cadılar günahlıyken boş aile listesi boş")
	run.get_witch(2).sin = Defs.Sin.NONE
	ok(ShopPack.empty_witch_families(run) == [2], "boş cadının ailesi bulunur")


func _test_witch_sin_choice() -> void:
	seed(21)
	var run := RunState.new()
	var low := run.get_witch(0)
	low.sin = Defs.Sin.OFKE
	low.level = 1
	var high := run.get_witch(1)
	high.sin = Defs.Sin.KIBIR
	high.level = 5
	var low_deepen := 0
	var high_deepen := 0
	for i in 600:
		if ShopPack._pick_sin(run, 0) == Defs.Sin.OFKE:
			low_deepen += 1
		if ShopPack._pick_sin(run, 1) == Defs.Sin.KIBIR:
			high_deepen += 1
	ok(high_deepen > low_deepen, "seviye yükseldikçe derinleştirme teklifi artar (%d > %d)" % [high_deepen, low_deepen])
	ok(high_deepen > 600 * 0.7 and low_deepen < 600 * 0.6, "oranlar Sv.1-2 ~%%50, Sv.3+ ~%%80")
	# maks. seviyedeki cadıya derinleştirme değil yalnız dönüşüm önerilir
	high.level = Defs.MAX_WITCH_LEVEL
	var never_same := true
	for i in 100:
		never_same = never_same and ShopPack._pick_sin(run, 1) != Defs.Sin.KIBIR
	ok(never_same, "tavandaki cadıya aynı günah önerilmez")
	# dönüşümde başka cadıda olan günah ağırlıkla elenir
	var taken := {Defs.Sin.OFKE: 0, Defs.Sin.KIBIR: 0}
	var other := run.get_witch(2)
	other.sin = Defs.Sin.NONE
	for i in 700:
		var pick := ShopPack._pick_sin(run, 2)
		if taken.has(pick):
			taken[pick] += 1
	ok(taken[Defs.Sin.OFKE] + taken[Defs.Sin.KIBIR] < 700 * 2 / 7.0, "boş cadıya öteki cadılardaki günahlar daha seyrek önerilir")


func _test_reroll_ramp() -> void:
	var run := RunState.new()
	ok(run.reroll_price(0) == 2 and run.reroll_price(1) == 2 and run.reroll_price(2) == 3 and run.reroll_price(4) == 4, "yenileme fiyatı her 2 yenilemede +$1")
	ok(run.reroll_price(-3) == 2, "eksi sayaç taban fiyatı verir")
	var lanetli := RunState.new(3)
	ok(lanetli.reroll_price(0) == 3 and lanetli.reroll_price(2) == 4, "Derece 3 zammı yenileme artışıyla birleşir")
	run.money = 10
	run.spend(4)
	run.spend(2)
	ok(run.money == 4 and run.money_spent == 6, "harcama kasadan düşer ve toplama yazılır")


func _test_run_log() -> void:
	var run := RunState.new()
	ok(run.tightest_win().is_empty() and "En çetin" not in run.summary_text(), "günlük boşken özet çetin tur yazmaz")
	var first := RoundState.new(run)
	first.start()
	first.target = 100
	first.hand.assign([C(0, 12), C(1, 12), C(2, 9)])
	first.play([first.hand[0], first.hand[1], first.hand[2]])
	ok(first.won and run.round_log.size() == 1 and run.round_log[0]["won"], "biten tur günlüğe yazılır")
	run.advance()
	var second := RoundState.new(run)
	second.start()
	second.target = 100
	second.score = 105
	second._check_end()
	ok(run.round_log.size() == 2 and run.tightest_win()["score"] == 105, "hedefe en yakın geçilen tur bulunur")
	second._check_end()
	ok(run.round_log.size() == 2 and run.rounds_won == 2, "biten tur ikinci kez ödül ya da günlük üretmez")
	var text := run.summary_text()
	ok("En çetin tur" in text and "%105" in text, "özet en çetin turu yazar (%s)" % text)
	ok(run.last_round_warning().contains("%105"), "hedefe ramak kala geçilen tur pazarda uyarı verir")
	second.score = 300
	run.round_log[-1]["score"] = 300
	ok(run.last_round_warning() == "" and RunState.new().last_round_warning() == "", "rahat geçilen turda ve tur yokken uyarı yok")
	run.spend(5)
	ok("Pazar: $5 harcandı" in run.summary_text(), "özet pazar harcamasını yazar")
	var lost_run := RunState.new()
	var lost := RoundState.new(lost_run)
	lost.start()
	lost.hands_left = 0
	lost._check_end()
	ok(lost.finished and not lost.won and lost_run.round_log.size() == 1 and not lost_run.round_log[0]["won"], "kaybedilen tur da günlüğe girer")
	ok(lost_run.tightest_win().is_empty(), "yalnız kazanılan turlar çetinlik sayılır")


func _test_witch_constants() -> void:
	var run := RunState.new()
	# açıklama ile gerçek hesap aynı sabitten okur: Kibir Sv.2 tek kart +6, çok kart x0.9
	var pride := C(0, 0)
	pride.sin = Defs.Sin.KIBIR
	pride.level = 2
	ok("+6 çarpan" in WitchEffects.describe(pride.sin, 2) and "x0.9" in WitchEffects.describe(pride.sin, 2), "Kibir açıklaması hesapla uyumlu")
	var solo := _score(run, [C(1, 5)], [], [pride])
	ok(is_equal_approx(solo["mult"], 1.0 + Defs.PRIDE_SOLO_MULT * 2), "Kibir nimeti sabitten gelir")
	var lust := C(1, 0)
	lust.sin = Defs.Sin.SEHVET
	lust.level = 4
	ok("x0.72" in WitchEffects.describe(lust.sin, 4), "Şehvet Sv.4 açıklaması x0.72")
	var mixed := _score(run, [C(0, 5), C(1, 5)], [], [lust])
	ok(is_equal_approx(mixed["mult"], 2.0 * (1.0 - Defs.LUST_CUT * 4)), "Şehvet bedeli sabitten gelir")
	var glut := C(0, 0)   # Korku cadısı kendi bedelini askıya alır: Aşk cadısı kullanılır
	glut.sin = Defs.Sin.OBURLUK
	glut.level = 4
	ok("-1" in WitchEffects.describe(glut.sin, 4), "Oburluk Sv.4 açıklaması çarpan -1")
	var cut := _score(run, [C(0, 5), C(1, 5)], [], [glut])
	ok(is_equal_approx(cut["mult"], 2.0 - Defs.GLUT_CUT * 4), "Oburluk bedeli sabitten gelir")


## Rastgele oynayan botla birkaç tur: çökme/kilitlenme olmamalı.
func _test_full_run_simulation() -> void:
	seed(7)
	for game in 30:
		var run := RunState.new()
		# rastgele cadılar kur
		for fam in 4:
			if randf() < 0.7:
				var w := run.get_witch(fam)
				w.sin = (1 + randi() % 7) as Defs.Sin
				w.level = 1 + randi() % 7
		var rs := RoundState.new(run)
		rs.start()
		var steps := 0
		while not rs.finished and steps < 200:
			steps += 1
			var sel: Array = []
			var pool: Array = rs.hand.filter(func(c): return not c.is_witch())
			pool.shuffle()
			for i in mini(randi_range(1, 4), pool.size()):
				sel.append(pool[i])
			if randf() < 0.3 and rs.discard_error(sel) == "":
				rs.discard(sel)
			elif rs.play_error(sel) == "":
				rs.play(sel)
			else:
				if not rs.discard(sel):
					# oynayamıyor, atamıyor: cadıları atmayı dene, olmazsa bitir
					var ws := rs.witches_in_hand()
					if ws.is_empty() or not rs.discard(ws):
						break
		ok(steps < 200, "simülasyon sonsuz döngüye girmedi (oyun %d)" % game)


func _test_hand_vows() -> void:
	const Vow = RoundState.HandVow
	var run := RunState.new()
	var rs := RoundState.new(run)
	rs.start()
	rs.target = 2000
	var first := C(0, 4)
	var other := C(1, 4)
	var third := C(2, 4)
	var spare := C(3, 2)
	rs.hand.assign([first, other, third, spare])
	rs.deck.draw_pile.clear()
	ok(rs.choose_vow(Vow.Path.STAIR) and rs.choose_vow(Vow.Path.ECHO), "ilk elden önce ahit değişebilir")
	var initial_money := run.money
	rs.preview([first])
	ok(rs.vow.anchor.is_empty(), "önizleme ahde iz bırakmaz")
	rs.play([first])
	ok(not rs.choose_vow(Vow.Path.STAIR), "ilk el ahdi kilitler")
	ok(rs.vow.discard_hint(rs.hand, [other, third]) != "", "son eşleşmeleri atarken uyarır")
	ok(rs.discard([spare]) and rs.vow.anchor.cards[0] == first, "kart atma ahit zincirini bozmaz")
	var forecast := rs.preview([other])
	ok(forecast.vow.reward == 1 and run.money == initial_money, "Yankı önizlemesinde ödeme yok")
	rs.play([other])
	rs.play([third])
	ok(run.money == initial_money + 1 and rs.vow.closing.cards[0] == other, "aynı ahit bir kez ödenir")
	var queen := Vow.imprint([C(0, 11)], "high")
	var king := Vow.imprint([C(1, 12)], "high")
	var lethe := Vow.imprint([C(2, 1)], "high")
	ok(Vow.linked(Vow.Path.STAIR, queen, king), "Basamak Prenses'ten Kral'a çıkar")
	ok(not Vow.linked(Vow.Path.STAIR, king, lethe), "Basamak Kral'dan başa sarmaz")
	var pair := Vow.imprint([C(0, 5), C(1, 5)], "pair")
	var plain := Vow.imprint([C(0, 2), C(1, 7)], "high")
	ok(Vow.linked(Vow.Path.MIRROR, plain, pair), "Ayna aynı boyutta farklı tür ister")
	ok(not Vow.linked(Vow.Path.MIRROR, lethe, pair), "Ayna farklı boyutta kapanmaz")


func _test_vow_planner() -> void:
	var rs := RoundState.new(RunState.new())
	rs.start()
	rs.hand.assign([C(0, 4), C(1, 4), C(2, 5), C(3, 6)])
	var planner = preload("res://scripts/core/vow_planner.gd").new()
	planner.update(rs)
	for path: int in RoundState.HandVow.PATHS:
		var plan: Dictionary = planner.example(path, 0)
		ok(not plan.is_empty() and not plan.held.is_empty(), "eldeki iki ayrı gruptan ahit örneği")
		if plan.is_empty() or plan.held.is_empty():
			continue
		ok((int(plan.play.mask) & int(plan.held.mask)) == 0, "saklanacak kart açılışta harcanmaz")
		ok(RoundState.HandVow.linked(path, plan.play.mark, plan.held.mark), "önerilen iki el ahdi kapatır")
	rs.choose_vow(RoundState.HandVow.Path.ECHO)
	var card := rs.hand[0]
	rs.play([card])
	planner.update(rs)
	var ending: Dictionary = planner.example(RoundState.HandVow.Path.ECHO, 1)
	ok(not ending.is_empty() and ending.closes, "oynama sonrasında bir kartlık kapanış güncellenir")


## Arınma paketi: zayıf sayı kartını kalıcı çıkarır, ailenin tabanını korur, aynı pazarda iki kez delmez.
func _test_purge_pack() -> void:
	var run := RunState.new()
	ok(run.can_purge(1, 3) and run.can_purge(1, Defs.PURGE_MAX_RANK), "2-7 arası sayı kartı çıkarılabilir")
	ok(not run.can_purge(1, 1) and not run.can_purge(1, 8) and not run.can_purge(1, Defs.RANK_KING) and not run.can_purge(0, 0), "Lethe, 8+ sayılar, soylular ve cadılar çıkarılamaz")
	ok(run.number_cards_of(2) == 9, "her ailede dokuz sayı kartı var")
	var pack := ShopPack.new()
	pack.kind = ShopPack.Kind.PURGE
	pack.family = 2
	pack.rank = 4
	ok(pack.title() == "Arınma: Korku 4" and "52 → 51" in pack.description(run), "Arınma başlığı ve deste özeti (aldı: %s)" % pack.description(run))
	pack.apply(run)
	ok(run.cards.size() == 51 and run.get_card(2, 4) == null and run.purged == 1, "kart desteden çıkar ve sayılır")
	var rs := RoundState.new(run)
	rs.start()
	ok(rs.hand.size() + rs.deck.draw_pile.size() == 51, "yeni tur inceltilmiş desteyle başlar")
	ok(run.purge_card(2, 2) and run.purge_card(2, 3), "tabana kadar çıkarmaya devam edilir")
	ok(run.number_cards_of(2) == Defs.PURGE_FAMILY_FLOOR and not run.can_purge(2, 5) and not run.purge_card(2, 5), "ailede en az %d sayı kartı kalır" % Defs.PURGE_FAMILY_FLOOR)
	var stale := ShopPack.new()
	stale.kind = ShopPack.Kind.PURGE
	stale.family = 2
	stale.rank = 6
	ok(not stale.available(run) and ("en az %d" % Defs.PURGE_FAMILY_FLOOR) in stale.description(run), "tabana inmiş ailenin Arınma paketi kullanılamaz")
	stale.apply(run)
	ok(run.cards.size() == 49 and run.purged == 3, "kullanılamayan paket desteye dokunmaz")
	ok("Arınma: 3 kart çıkarıldı (deste 49 kart)" in run.summary_text(), "koşu özeti Arınma'yı söyler")
	var twin := ShopPack.new()
	twin.kind = ShopPack.Kind.PURGE
	twin.family = 0
	twin.rank = 4
	var other := ShopPack.new()
	other.kind = ShopPack.Kind.PURGE
	other.family = 0
	other.rank = 5
	ok(twin.available(run) and not twin.same_as(other) and twin.same_as(twin), "farklı kartlar farklı paket sayılır")

	# teklif üretimi
	seed(17)
	var fresh := RunState.new()
	var seen := 0
	for i in 400:
		var p := ShopPack.random_pack(fresh)
		if p.kind == ShopPack.Kind.PURGE:
			seen += 1
			ok(p.cost == ShopPack.COST_PURGE and fresh.can_purge(p.family, p.rank), "Arınma teklifi geçerli bir kart ve fiyat taşır")
	ok(seen >= 20, "pazar Arınma paketi de çıkarır (%d / 400)" % seen)
	var thin := RunState.new()
	for fam in 4:
		for rank in [2, 3, 4]:
			thin.purge_card(fam, rank)
	ok(ShopPack.purge_pack(thin) == null and thin.cards.size() == 40, "her aile tabana inince Arınma teklif edilmez")
	var never := true
	for i in 200:
		never = never and ShopPack.random_pack(thin).kind != ShopPack.Kind.PURGE
	ok(never and ShopPack.roll_offers(thin).size() == Defs.SHOP_OFFERS, "çıkarılacak kart kalmayınca pazar yine üç paket verir")


## Sonsuz Gece: yedi bölümden sonra bölümler baştan, hedefler katlanarak büyür, ödül ve ganimet geceyle artar.
func _test_endless() -> void:
	var run := RunState.new()
	run.ante = RunState.ANTE_COUNT - 1
	run.stage = 2
	ok(run.is_last_round() and run.next_round().is_empty(), "normal koşuda son tur vardır")
	run.begin_endless()
	ok(not run.is_last_round() and not run.next_round().is_empty(), "Sonsuz Gece'de son tur yoktur")
	var nxt := run.next_round()
	ok(nxt["ante"] == 0 and nxt["stage"] == 0 and nxt["night"] == 1 and nxt["target"] == run.target_for(0, 0, 1), "yedinci bölümden sonra bölüm 0 ve gece 1")
	ok("Sonsuz Gece 1 · Kibir Bölümü" in run.next_round_text(), "pazar özeti geceyi söyler (aldı: %s)" % run.next_round_text())
	run.advance()
	ok(run.night == 1 and run.ante == 0 and run.stage == 0 and run.total_ante() == RunState.ANTE_COUNT, "advance bölümü başa sarar ve geceyi artırır")
	ok(run.round_title() == "Sonsuz Gece 1 · Kibir Bölümü, Küçük Tur" and run.target_score() == run.target_for(0, 0, 1), "tur başlığı ve hedef geceye göre")
	# aynı kademedeki hedefler (Küçük, Orta, Patron) bölümden bölüme, geceler boyunca hep büyür
	var rising := true
	for st in 3:
		var last := 0
		for n in 4:
			for a in RunState.ANTE_COUNT:
				var t := run.target_for(a, st, n)
				rising = rising and t > last
				last = t
	ok(rising, "her kademenin hedefi bir önceki bölümden büyük")
	ok(absi(run.target_for(0, 0, 1) - roundi(3500.0 * Defs.ENDLESS_GROWTH)) <= 1, "Sonsuz Gece ilk hedefi son bölümün %.2f katı" % Defs.ENDLESS_GROWTH)
	ok(run.target_for(0, 0, 1) > run.target_for(6, 0, 0), "Sonsuz Gece son normal bölümden zordur")
	var tier2 := RunState.new(2)
	ok(tier2.target_for(0, 0, 1) == int(3500.0 * Defs.ENDLESS_GROWTH * 1.1), "Kefaret derecesi Sonsuz Gece hedefine de işler")
	# ödül: gece başına $1 (tavanlı), ganimet toplam bölümle büyür
	var pay := Payout.compute(run, 100, 100, 0, 0)
	ok(pay["night"] == 1 and "Sonsuz Gece $1" in Payout.breakdown_text(pay), "ödül dökümü Sonsuz Gece kalemini yazar")
	run.night = 30
	ok(Payout.night_bonus(run) == Defs.ENDLESS_REWARD_CAP, "gece ödülü tavanlı")
	run.night = 1
	run.ante = 6
	run.stage = 2
	ok(Payout.boss_bounty(run) == Defs.BOSS_BOUNTY_BASE + floori((RunState.ANTE_COUNT + 6) / float(Defs.BOSS_BOUNTY_EVERY)), "Patron ganimeti toplam bölüme göre büyür")
	# tur gerçekten yeni hedefle kurulur
	var rs := RoundState.new(run)
	rs.start()
	ok(rs.target == run.target_for(6, 2, 1) and run.boss_sin() == Defs.ANTE_SINS[6], "tur Sonsuz Gece hedefiyle ve bölümün Patron kuralıyla başlar")
	var fresh := RunState.new()
	ok(fresh.night == 0 and not fresh.endless and Payout.night_bonus(fresh) == 0 and RunState.night_prefix(0) == "", "normal koşuda gece yok")


## Sonsuz Gece rekoru: zaferle işlenen koşu, gecede düşünce ikinci kez koşu ya da zafer sayılmaz.
func _test_endless_record() -> void:
	var rec := RunRecord.new()
	rec.path = "user://rekor_test_sonsuz.cfg"
	var run := RunState.new()
	run.rounds_won = 21
	rec.submit(run, true)
	run.victory_recorded = true
	run.begin_endless()
	run.advance()
	run.night = 1
	run.ante = 3
	run.rounds_won = 26
	var fresh := rec.submit(run, false)
	ok(rec.runs == 1 and rec.wins == 1, "Sonsuz Gece düşüşü koşuyu ikinci kez saymaz (koşu %d, zafer %d)" % [rec.runs, rec.wins])
	ok(rec.best_endless == 3 and rec.best_rounds == 26, "gece bölümü ve tur rekoru güncellenir")
	ok(fresh.any(func(line: String): return "Sonsuz Gece rekoru: 3" in line), "yeni Sonsuz Gece rekoru bildirilir")
	ok("26 tur" in rec.menu_text() and "Sonsuz Gece: 3 bölüm" in rec.menu_text(), "menü satırı Sonsuz Gece rekorunu gösterir (%s)" % rec.menu_text())
	var reloaded := RunRecord.new()
	reloaded.path = rec.path
	reloaded.load_record()
	ok(reloaded.best_endless == 3, "Sonsuz Gece rekoru dosyadan geri okunur")
	ok("Sonsuz Gece: 3 bölüm geçildi" in run.summary_text(), "koşu özeti geçilen gece bölümlerini söyler")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(rec.path))


## El şemaları: her el türü dört minik kartla çizilir, desene katılan kartlar yükselir, diğerleri kararır.
func _test_hand_diagram() -> void:
	ok(HandDiagram.PATTERNS.size() == HandEvaluator.HANDS.size(), "her el türünün şeması var")
	for id: String in HandEvaluator.HANDS:
		ok(HandDiagram.PATTERNS.has(id) and HandDiagram.PATTERNS[id].size() == HandDiagram.COUNT, "%s şeması dört kart gösterir" % id)
		var img := HandDiagram.image(id)
		var texture_size := Vector2(img.get_size()) / float(HandDiagram.DENSITY)
		ok(texture_size == HandDiagram.SIZE, "%s şeması mantıksal boyuta oturur" % id)
		var painted := 0
		for y in img.get_height():
			for x in img.get_width():
				painted += 1 if img.get_pixel(x, y).a > 0.9 else 0
		ok(painted > 700, "%s şeması dolu çizilir (%d piksel)" % [id, painted])
		ok(HandDiagram.image(id).get_data() == img.get_data(), "%s şeması her çağrıda aynı resmi verir" % id)
	# şemadaki kartlar gerçekten o eli oluşturur
	for id: String in HandEvaluator.HANDS:
		var hot: Array[CardData] = []
		for spec: Array in HandDiagram.PATTERNS[id]:
			if spec[2] == 1:
				hot.append(C(spec[0], spec[1]))
		ok(hot.size() == HandDiagram.hot_count(id) and hot.size() >= 1, "%s şemasında desene katılan kart var" % id)
		if id != "high":
			ok(hand_id(hot) == id, "%s şemasının parlayan kartları gerçekten %s oluşturur (aldı: %s)" % [id, id, hand_id(hot)])
	ok(HandDiagram.image("yok").get_pixel(5, 5).a == 0.0 and HandDiagram.hot_count("yok") == 0, "bilinmeyen el türü boş şema verir")
	# yazı tipi
	ok(HandDiagram.rank_text(0) == "C" and HandDiagram.rank_text(1) == "L" and HandDiagram.rank_text(11) == "P" and HandDiagram.rank_text(12) == "K" and HandDiagram.rank_text(7) == "7", "değer yazıları")
	ok(HandDiagram.text_width("7") == 6 and HandDiagram.text_width("10") == 14, "yazı eni 3x5 yazı tipinin iki katı")
	var text := _blank(20, 12)
	HandDiagram.draw_text(text, Vector2i(1, 1), "7", Color.WHITE)
	ok(text.get_pixel(1, 1).a == 1.0 and text.get_pixel(6, 2).a == 1.0 and text.get_pixel(1, 7).a == 0.0, "7 rakamı üst çubuğu ve sağ çizgisiyle çizilir")
	for glyph: String in HandDiagram.FONT:
		ok(HandDiagram.FONT[glyph].size() == 5 and HandDiagram.FONT[glyph].all(func(row: String): return row.length() == 3), "%s harfi 3x5" % glyph)
	var lifted := HandDiagram.image("pair")
	ok(lifted.get_pixel(HandDiagram.CARD_W / 2, 1).a > 0.9 and lifted.get_pixel(HandDiagram.CARD_W * 2 + HandDiagram.GAP * 2 + HandDiagram.CARD_W / 2, 1).a < 0.1, "desene katılan kart yukarıdadır, katılmayan aşağıda kalır")


## Foil: kademe puan artışından gelir, kademe büyüdükçe yansıma zenginleşir ve prizmaya döner.
func _test_card_foil() -> void:
	ok(CardFoil.tier_for(0) == 0 and CardFoil.tier_for(1) == 1 and CardFoil.tier_for(2) == 1 and CardFoil.tier_for(3) == 2 and CardFoil.tier_for(6) == 3 and CardFoil.tier_for(40) == 3, "foil kademeleri artıştan gelir")
	var counts := []
	for tier in range(1, CardFoil.TIERS + 1):
		var img := CardFoil.image(tier)
		ok(img.get_size() == CardFoil.SIZE, "foil %d kart yüzüyle aynı boyda" % tier)
		var lit := 0
		var outside := 0
		for y in img.get_height():
			for x in img.get_width():
				if img.get_pixel(x, y).a > 0.0:
					lit += 1
					outside += 0 if CardFoil.PAPER.has_point(Vector2i(x, y)) else 1
		counts.append(lit)
		ok(lit > 400 and outside == 0, "foil %d kâğıdın içinde kalır (%d piksel, dışarıda %d)" % [tier, lit, outside])
		ok(CardFoil.image(tier).get_data() == img.get_data(), "foil %d tekrarlanabilir" % tier)
	ok(counts[1] > counts[0] and counts[2] > counts[1], "kademe büyüdükçe yansıma zenginleşir (%s)" % str(counts))
	var gold := CardFoil.band_color(1, 100.0)
	var hues := {}
	for along in range(0, 400, 50):
		hues[snappedf(CardFoil.band_color(3, float(along)).h, 0.05)] = true
	ok(gold == CardFoil.GOLD and hues.size() >= 3, "prizma kademesinde bantın rengi konumla değişir (%d ayrı ton)" % hues.size())
	ok(CardFoil.texture(2).get_size() == Vector2(CardFoil.SIZE) and CardFoil.has_texture(2), "foil dokusu üretilir ve önbelleğe girer")


## Cadı çerçevesi: Sv.3'ten itibaren başlar, kademe büyüdükçe zenginleşir ve mücevheri günahın renginde parlar.
func _test_witch_frame() -> void:
	ok(WitchFrame.tier_for(1) == 0 and WitchFrame.tier_for(2) == 0 and WitchFrame.tier_for(3) == 1 and WitchFrame.tier_for(4) == 1, "Sv.3'ten önce çerçeve yok")
	ok(WitchFrame.tier_for(5) == 2 and WitchFrame.tier_for(6) == 2 and WitchFrame.tier_for(Defs.MAX_WITCH_LEVEL) == 3, "çerçeve kademeleri Sv.3, 5 ve 7'de atlar")
	ok(WitchFrame.texture(2, Defs.Sin.OFKE) == null and WitchFrame.texture(3, Defs.Sin.OFKE) != null, "çerçevesiz seviyede doku yok")
	var sizes := []
	for tier in range(1, 4):
		var img := WitchFrame.image(tier, Defs.Sin.KIBIR)
		var lit := 0
		var middle := 0
		for y in img.get_height():
			for x in img.get_width():
				if img.get_pixel(x, y).a > 0.0:
					lit += 1
					middle += 1 if Rect2i(24, 24, 64, 112).has_point(Vector2i(x, y)) else 0
		sizes.append(lit)
		ok(img.get_size() == WitchFrame.SIZE and middle == 0, "çerçeve %d yalnızca kenarda durur, resim yuvasına taşmaz (içeride %d piksel)" % [tier, middle])
		ok(WitchFrame.image(tier, Defs.Sin.KIBIR).get_data() == img.get_data(), "çerçeve %d tekrarlanabilir" % tier)
	ok(sizes[1] > sizes[0] and sizes[2] > sizes[1], "çerçeve seviyeyle zenginleşir (%s)" % str(sizes))
	# günah rengi: mücevher pikselleri günaha göre değişir
	var wrath := WitchFrame.image(2, Defs.Sin.OFKE)
	var pride := WitchFrame.image(2, Defs.Sin.KIBIR)
	ok(wrath.get_data() != pride.get_data(), "mücevherler günahın renginde")
	var at := WitchFrame._corner_point(0, 7)
	ok(_near(wrath.get_pixelv(at), Defs.SIN_COLORS[Defs.Sin.OFKE], 0.4) and wrath.get_pixelv(at) != pride.get_pixelv(at), "köşe mücevheri günahın tonunu taşır")
	ok(WitchFrame.texture(7, Defs.Sin.KIBIR) == WitchFrame.texture(7, Defs.Sin.KIBIR), "çerçeve dokusu önbellekten gelir")


## Gece rozeti: madalyon dolu, köşeleri saydam, halka geceyle kızıla döner, numara levhası geceye göre değişir.
func _test_night_badge() -> void:
	var one := NightBadge.image(1)
	ok(one.get_size() == NightBadge.SIZE and Vector2(one.get_size()) / float(PixelArt.DENSITY) == NightBadge.LOGICAL, "rozet 2x yoğunlukta, 32x32 mantıksal")
	ok(one.get_pixel(1, 1).a == 0.0 and one.get_pixel(62, 62).a == 0.0 and one.get_pixel(32, 30).a == 1.0, "rozet yuvarlaktır, köşeleri saydam")
	var moon := 0
	for y in one.get_height():
		for x in one.get_width():
			moon += 1 if _near(one.get_pixel(x, y), NightBadge.MOON, 0.02) else 0
	ok(moon >= 100, "rozette açık renkli hilal var (%d piksel)" % moon)
	ok(NightBadge.image(1).get_data() == one.get_data(), "rozet tekrarlanabilir")
	ok(NightBadge.image(2).get_data() != one.get_data() and NightBadge.image(12).get_data() != NightBadge.image(2).get_data(), "gece numarası ve yıldız dizilimi geceye göre değişir")
	ok(NightBadge.image(500).get_data() == NightBadge.image(NightBadge.MAX_SHOWN).get_data() and NightBadge.image(-3).get_data() == one.get_data(), "uç geceler sınırlanır")
	var first := NightBadge.ring_color(1)
	var late := NightBadge.ring_color(NightBadge.DEEP_NIGHT)
	ok(late.g < first.g - 0.2 and late.r > late.b, "derin gecede halka altından kızıla döner")
	ok(NightBadge.ring_color(99) == NightBadge.ring_color(NightBadge.DEEP_NIGHT), "halka rengi tavanda durur")
	ok(NightBadge.texture(3).get_size() == Vector2(NightBadge.SIZE) and NightBadge.texture(3) == NightBadge.texture(3), "rozet dokusu önbellekten gelir")


## Tur değerlendirmesi yeni mekanikleri öğretir: Arınma önerisi ve Sonsuz Gece uyarısı.
func _test_endless_review() -> void:
	var run := RunState.new()
	run.rounds_won = RoundReview.THIN_DECK_ROUNDS
	var rs := RoundState.new(run)
	rs.start()
	rs.score = 0
	rs.finished = true
	var hints := RoundReview.hints(rs)
	ok(hints.any(func(h: String): return "Arınma" in h), "dört tur kazanıp desteyi inceltmeyene Arınma önerilir (%s)" % str(hints))
	run.purged = 1
	ok(not RoundReview.hints(rs).any(func(h: String): return "Arınma" in h), "desteyi inceltmiş oyuncuya öneri yapılmaz")
	run.purged = 0
	run.rounds_won = 1
	ok(not RoundReview.hints(rs).any(func(h: String): return "Arınma" in h), "erken turda Arınma önerilmez")
	run.night = 2
	ok(RoundReview.hints(rs).any(func(h: String): return "Sonsuz Gece hedefleri" in h and ("%%%d" % roundi((Defs.ENDLESS_GROWTH - 1.0) * 100.0)) in h), "Sonsuz Gece kaybında hedef artışı hatırlatılır")
