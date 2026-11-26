extends Node
## Menü açıkken boş kalan karelerde oyunun tembel üretilen dokularını hazırlar:
## kart gravürleri, kart sırtı, kâğıt dokuları ve semboller. Böylece ilk tur ekranı ve
## pazar, bu dokuları o an üretmek zorunda kalıp takılmaz.
## Piksel döngüsü ağır olanlar (gravürler, kart yüzleri, sırt, masa, ışık havuzu) işçi iş parçacıklarında
## üretilir, ana iş parçacığı yalnızca bitenleri yerine koyar. Küçük olanlar kare başına küçük işlerle yapılır.

const Engraving := preload("res://scripts/ui/card_engraving.gd")
const CardBack := preload("res://scripts/ui/card_back.gd")
const CardFace := preload("res://scripts/ui/card_face.gd")
const FrameBudget := preload("res://scripts/core/frame_budget.gd")
const TableFelt := preload("res://scripts/ui/table_felt.gd")
const CandleGlow := preload("res://scripts/ui/candle_glow.gd")
const TextureBaker := preload("res://scripts/ui/texture_baker.gd")
const CardFoil := preload("res://scripts/ui/card_foil.gd")
const SinSigil := preload("res://scripts/ui/sin_sigil.gd")
const Sfx := preload("res://scripts/ui/sfx.gd")
const FACE_LOOKS := [[false, false], [true, false], [false, true]]   # [cadı, soylu] biçimleri

var _cursor := 0
var _jobs: Array[Callable] = []
var _baker := TextureBaker.new()
var _sounds: Array[Dictionary] = []   # arka planda pişen ses efektleri: {sound, data, task}


func _ready() -> void:
	_baker.add(TableFelt.image, TableFelt.store)
	_baker.add(CandleGlow.pool_image, CandleGlow.store_pool)
	_baker.add(CardBack.image, CardBack.store)
	for size in UITheme.SHADE_SIZES:
		if not UITheme.has_panel_shade(size):
			_baker.add(UITheme.panel_shade_image.bind(size), func(texture: ImageTexture): UITheme.store_panel_shade(size, texture))
	for sin in range(1, SinSigil.EMBLEMS.size()):
		if not SinSigil.has_texture(sin):
			_baker.add(SinSigil.image.bind(sin), func(texture: ImageTexture): SinSigil.store_texture(sin, texture))
	for tier in range(1, CardFoil.TIERS + 1):
		if not CardFoil.has_texture(tier):
			_baker.add(CardFoil.image.bind(tier), func(texture: ImageTexture): CardFoil.store(tier, texture))
	for glyph: String in PixelArt.GLYPHS:
		_jobs.append(func(): PixelArt._glyph_texture(glyph))
	for witch in [false, true]:
		_jobs.append(func(): CardView._paper_texture(witch))
	for sound: String in Sfx.SOUNDS:
		if TextureBaker.available():
			# uzun efektler (zafer, gong) onbinlerce örnek hesaplar: işçi iş parçacığında pişer, menü takılmaz
			var job := {"sound": sound, "data": PackedByteArray(), "task": -1}
			job["task"] = WorkerThreadPool.add_task(func(): job["data"] = Sfx.bake(sound), false, "ses")
			_sounds.append(job)
		else:
			_jobs.append(func(): Sfx.stream(sound))
	for step in Sfx.MUSIC_CHUNKS:
		_jobs.append(func(): Sfx.build_music_step(step))
	for family in Defs.FAMILY_NAMES.size():
		for role in Defs.Role.size():
			if role == Defs.Role.NUMBER:
				for rank in range(2, 11):
					_bake_plate(family, role, rank)
			else:
				_bake_plate(family, role)
			if role == Defs.Role.WITCH:
				for sin in range(1, SinSigil.EMBLEMS.size()):
					_bake_plate(family, role, sin)   # günahlı cadıların mühürlü gravürleri
		for look: Array in FACE_LOOKS:
			_bake_face(family, look[0], look[1])


## Biten ses işlerini akışa çevirip sıraya koyar; hâlâ bekleyen iş varsa true döner.
func _collect_sounds() -> bool:
	var index := 0
	while index < _sounds.size():
		var job := _sounds[index]
		if WorkerThreadPool.is_task_completed(job["task"]):
			WorkerThreadPool.wait_for_task_completion(job["task"])
			Sfx.store(job["sound"], job["data"])
			_sounds.remove_at(index)
		else:
			index += 1
	return not _sounds.is_empty()


## Önbellekte olmayan gravürü işçi iş parçacığına verir (menü yelpazesi gibi önceden üretilenler atlanır).
func _bake_plate(family: int, role: int, rank := 0) -> void:
	if Engraving.has_plate(family, role, rank):
		return
	_baker.add(Engraving.plate_image.bind(family, role, rank),
		func(texture: ImageTexture): Engraving.store_plate(family, role, rank, texture))


func _bake_face(family: int, witch: bool, royal: bool) -> void:
	if CardFace.has_face(family, witch, royal):
		return
	_baker.add(CardFace.face_image.bind(family, witch, royal),
		func(texture: ImageTexture): CardFace.store_face(family, witch, royal, texture))


func _process(_delta: float) -> void:
	var deadline := FrameBudget.deadline(true)
	if deadline < 0:
		return
	var start := Time.get_ticks_usec()
	var waiting := _baker.collect(deadline)
	waiting = _collect_sounds() or waiting   # ikisi de her karede toplanır (kısa devre sesleri bekletmesin)
	while _cursor < _jobs.size() and Time.get_ticks_usec() < deadline:
		_jobs[_cursor].call()
		_cursor += 1
	FrameBudget.account(start)
	if _cursor == _jobs.size() and not waiting:
		queue_free()
