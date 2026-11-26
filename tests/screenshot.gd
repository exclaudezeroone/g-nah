extends SceneTree
## Çalıştır: godot --path . -s tests/screenshot.gd -- <çıktı_klasörü>
## Ekran görüntüsü alır (pencere gerekir, başsız modda çalışmaz).

func _init() -> void:
	var out := "user://"
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await create_timer(1.2).timeout
	root.get_viewport().get_texture().get_image().save_png(out.path_join("menu.png"))
	main._start_run()
	var run: RunState = main.run
	# örnek cadılar
	var sins := [Defs.Sin.OFKE, Defs.Sin.KIBIR, Defs.Sin.NONE, Defs.Sin.SEHVET]
	for fam in 4:
		var w: CardData = run.get_witch(fam)
		w.sin = sins[fam]
		w.level = 0 if w.sin == Defs.Sin.NONE else 2 + fam
	run.get_card(0, 11).bonus_points = 5
	await create_timer(0.4).timeout
	var rs: RoundScreen = main.current
	rs.rs.start()
	rs.rs.sort_hand(false)
	rs._refresh()
	await create_timer(0.3).timeout
	for c in rs.rs.hand:
		if not c.is_witch() and rs.selected.size() < 3:
			rs.selected.append(c)
	rs._refresh()
	await create_timer(0.3).timeout
	root.get_viewport().get_texture().get_image().save_png(out.path_join("round.png"))
	rs._on_play()
	await create_timer(3.0).timeout
	root.get_viewport().get_texture().get_image().save_png(out.path_join("played.png"))
	main.run.money = 20
	var shop := ShopScreen.new()
	shop.run = main.run
	main._swap(shop)
	await create_timer(0.4).timeout
	root.get_viewport().get_texture().get_image().save_png(out.path_join("shop.png"))
	quit(0)
