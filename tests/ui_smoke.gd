extends SceneTree
## Çalıştır: godot --headless --path . -s tests/ui_smoke.gd

func _init() -> void:
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._start_run()
	await process_frame
	var rs: RoundScreen = main.current
	# Witch ver, birkaç hamle yap
	for fam in 4:
		var w: CardData = main.run.get_witch(fam)
		w.sin = (1 + fam) as Defs.Sin
		w.level = 3
	rs.rs.start()
	rs._refresh()
	await process_frame
	var ok_count := 0
	for i in 6:
		if rs.rs.finished: break
		rs.selected.clear()
		for c in rs.rs.hand:
			if not c.is_witch() and rs.selected.size() < 2:
				rs.selected.append(c)
		rs._update_labels()
		rs._update_buttons()
		if i % 2 == 0:
			rs._on_play()
		else:
			rs._on_discard()
		await process_frame
		ok_count += 1
	print("UI hamle sayısı: ", ok_count, " skor: ", rs.rs.score)
	# Pazar ekranı
	main.run.money = 30
	var shop := ShopScreen.new()
	shop.run = main.run
	main.add_child(shop)
	await process_frame
	shop._buy(0)
	shop._reroll()
	await process_frame
	print("Pazar OK, para: ", main.run.money)
	main._show_end("TEST", "x")
	await process_frame
	print("Duman testi tamam")
	quit(0)
