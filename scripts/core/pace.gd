extends RefCounted
## Oyun hızı ve başarım ayarları.
##  - Animasyon hızı (x1 / x1.5 / x2 / x3): Engine.time_scale tüm tween, zamanlayıcı ve parçacıkları
##    birlikte hızlandırır. Seçim user://ayarlar.cfg dosyasında saklanır.
##  - Tam ekran (F11): seçim aynı dosyada saklanır.
##  - Kalite kademesi: kareler sürekli yavaşsa (zayıf makine) önce ağır süsler kısılır (kademe 1,
##    `reduced`), hâlâ yavaşsa süs hareketi ve parçacıklar iyice kısılır (kademe 2, `lite`).
##    Oynanış ve puan hesabı aynı kalır. Kareler uzun süre akıcı giderse kademe birer birer geri
##    açılır; ama makine toparlanır toparlanmaz yeniden yavaşlıyorsa (iki kez) kademe bir daha açılmaz.

const SPEEDS := [1.0, 1.5, 2.0, 3.0]
const BACKGROUND_FPS := 10  # pencere arka plandayken kare sınırı: süs hareketi boşuna işlemci yemesin
const SECTION := "hiz"
const SLOW_DELTA := 0.045   # bu süreyi aşan kare yavaş sayılır (~22 kare/sn altı)
const WINDOW := 150         # bu kadar karelik pencere değerlendirilir
const SLOW_LIMIT := 45      # pencerede bu kadar yavaş kare varsa hafif moda geçilir
const SOFT_DELTA := 0.028   # bu süreyi aşan kare "hafif yavaş" sayılır (~36 kare/sn altı)
const SOFT_LIMIT := 60      # pencerede bu kadar hafif yavaş kare varsa ağır süsler kısılır
const CALM_WINDOWS := 6     # bu kadar pencere üst üste akıcıysa kademe bir basamak geri açılır
const RELAPSE_MSEC := 60000 # geri açıldıktan sonra bu süre içinde yine yavaşlama "nüks" sayılır
const MAX_RELAPSES := 2     # bu kadar nükste kademe kilitlenir, bir daha geri açılmaz
const GAP_LIMIT := 0.5      # bundan uzun duraklamalar (pencere gizlendi, bekleme) sayılmaz

static var path := "user://ayarlar.cfg"   # testler başka bir dosya verebilir
static var speed_index := 0
static var fullscreen := false
static var sound := true       # ses efektleri ve fon müziği açık mı (M tuşu)
static var focused := true     # pencere odakta mı (değilse kare sınırı düşer, kalite izleme durur)
static var lite := false       # kademe 2: süs hareketi ve parçacıklar iyice kısık
static var reduced := false    # kademe 1 ve üstü: ağır süsler (sis, yarasa, akan yıldız, ışınlar) kapalı
static var level := 0
static var locked := false     # nüks sınırı aşıldı: kademe artık kendiliğinden düşmez
static var _seen := 0
static var _slow := 0
static var _soft := 0
static var _calm := 0
static var _relapses := 0
static var _lowered_at := -RELAPSE_MSEC


static func speed() -> float:
	return SPEEDS[speed_index]


static func speed_text() -> String:
	return "Hız x%s" % Defs.fmt(speed())


## Kayıtlı hızı okur ve uygular (oyun açılışında bir kez).
static func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(path) == OK:
		speed_index = clampi(int(cfg.get_value(SECTION, "animasyon", 0)), 0, SPEEDS.size() - 1)
		fullscreen = bool(cfg.get_value(SECTION, "tam_ekran", false))
		sound = bool(cfg.get_value(SECTION, "ses", true))
	_apply()
	if fullscreen:
		_apply_window()   # pencereli açılışta pencere moduna dokunulmaz


## Bir sonraki hıza geçer (x1 -> x1.5 -> x2 -> x3 -> x1), kaydeder ve yeni hızı döndürür.
static func cycle_speed() -> float:
	speed_index = (speed_index + 1) % SPEEDS.size()
	_apply()
	save_settings()
	return speed()


## Tam ekranı açar / kapatır, kaydeder ve yeni durumu döndürür.
static func toggle_fullscreen() -> bool:
	fullscreen = not fullscreen
	_apply_window()
	save_settings()
	return fullscreen


## Sesi açar / kapatır, kaydeder ve yeni durumu döndürür.
static func toggle_sound() -> bool:
	sound = not sound
	save_settings()
	return sound


## Hız, tam ekran ve ses seçimini birlikte yazar (biri diğerinin kaydını silmesin).
static func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value(SECTION, "animasyon", speed_index)
	cfg.set_value(SECTION, "tam_ekran", fullscreen)
	cfg.set_value(SECTION, "ses", sound)
	cfg.save(path)


static func _apply_window() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)


static func _apply() -> void:
	Engine.time_scale = speed()


## Her karede bir kez çağrılır (`real_delta`: hız çarpanından bağımsız gerçek kare süresi).
## Pencere dolunca yavaş kare payına göre kademe belirlenir: kötüleşme hemen uygulanır, iyileşme
## ancak `CALM_WINDOWS` pencere boyunca sürerse ve birer basamak geri açılır (iki mod arasında
## gidip gelme olmasın diye).
static func observe(real_delta: float) -> void:
	if real_delta > GAP_LIMIT or not focused:
		return
	_seen += 1
	if real_delta > SLOW_DELTA:
		_slow += 1
	if real_delta > SOFT_DELTA:
		_soft += 1
	if _seen >= WINDOW:
		_judge_window(Time.get_ticks_msec())
		_seen = 0
		_slow = 0
		_soft = 0


## Biten pencerenin istediği kademe: çok yavaş kare 2, orta yavaşlık 1, akıcı 0.
static func wanted_level() -> int:
	if _slow >= SLOW_LIMIT:
		return 2
	if _soft >= SOFT_LIMIT:
		return 1
	return 0


static func _judge_window(now_msec: int) -> void:
	var wanted := wanted_level()
	if wanted > level:
		if now_msec - _lowered_at < RELAPSE_MSEC:
			_relapses += 1
			locked = _relapses >= MAX_RELAPSES
		_calm = 0
		_set_level(wanted)
	elif wanted < level and not locked:
		_calm += 1
		if _calm >= CALM_WINDOWS:
			_calm = 0
			_lowered_at = now_msec
			_set_level(level - 1)
	else:
		_calm = 0


static func _set_level(value: int) -> void:
	level = value
	reduced = value >= 1
	lite = value >= 2


## Pencere odağı değişince çağrılır. Arka plandaki oyun saniyede `BACKGROUND_FPS` kare çizer (süs
## hareketi bile 30 kare/sn işlemci yer); bu yavaş kareler kalite izlemeyi yanıltmasın diye pencere
## odağa dönünce izleme baştan başlar.
static func set_focus(value: bool) -> void:
	if focused == value:
		return
	focused = value
	Engine.max_fps = 0 if value else BACKGROUND_FPS
	_seen = 0
	_slow = 0
	_soft = 0


static func reset_monitor() -> void:
	_set_level(0)
	locked = false
	_seen = 0
	_slow = 0
	_soft = 0
	_calm = 0
	_relapses = 0
	_lowered_at = -RELAPSE_MSEC


## Görünüm kısılmışsa nedenini söyleyen kısa not (duraklatma menüsü gösterir); tam kalitede boş.
## Kilitlenmişse oyuncuya bunun bu oturumda geri açılmayacağı da söylenir.
static func quality_text() -> String:
	var text := ""
	match level:
		1:
			text = "Görünüm kısık: ağır süsler kapalı (oyun yavaşladı)"
		2:
			text = "Görünüm hafif: süsler kısıldı (oyun yavaşladı)"
	if text != "" and locked:
		text += ", bu oturumda geri açılmaz"
	return text


## Süs hareketlerinin güncelleme aralığı çarpanı: kademe 0'da 1, kademe 1'de 1.5, hafif modda 2.
## Ambient, kartlar, mum ışığı ve tehlike kenarı aynı tablodan okur; kademeler tek yerden ayarlanır.
static func tick_scale() -> float:
	if lite:
		return 2.0
	return 1.5 if reduced else 1.0


## Parçacık sayısı: kademe 1'de dörtte biri kısılır, hafif modda yarıya iner (en az 1).
static func spark_count(wanted: int) -> int:
	if lite:
		return maxi(1, wanted >> 1)
	return maxi(1, wanted * 3 / 4) if reduced else wanted


## Mühür kurdelesinin kaç parçadan çizileceği.
static func ribbon_steps() -> int:
	return 6 if lite else 12


## Ekran sarsıntısı hafif modda kapalıdır.
static func allows_shake() -> bool:
	return not lite
