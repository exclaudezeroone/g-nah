extends RefCounted
## Kodla üretilen ses: dış ses dosyası yoktur. Her efekt birkaç "ses" (dalga biçimi, başlangıç ve bitiş frekansı,
## süre, güç) toplanarak 16 bit PCM'e pişirilir; frekans süpürmesi fazın integralinden hesaplandığı için tıkırtı çıkmaz.
## Efektler ilk çalındıkları anda ya da menü açıkken `WarmUp` ile üretilir ve önbelleğe alınır.
## Fon müziği: Am akoru üzerinde kendi kendine dönen 8 saniyelik koyu bir vızıltı (tüm frekanslar döngüde
## tam sayıda devir yaptığı için dikişsiz), üstüne seyrek aralıklarla pentatonik çan sesleri düşer.
## M tuşu hepsini birlikte kapatır / açar (`Pace.sound`).

const Pace := preload("res://scripts/core/pace.gd")

enum Wave { SINE, TRI, SQUARE, NOISE, BELL }

const RATE := 22050
const VOICES := 6                 # aynı anda çalabilen efekt sayısı (en eskisi susturulur)
const MIN_GAP_MS := 28            # aynı efekt bu süreden sık çalmaz (art arda tıklamada tıkırtı birikmesin)
const BASE_DB := -7.0
const MUSIC_DB := -21.0
const CHIME_DB := -19.0
const MUSIC_RATE := 11025
const MUSIC_SECONDS := 8
const MUSIC_CHUNKS := 16          # müzik bu kadar parçada üretilir: her parça bir karenin bütçesine sığar
const MOOD_STEP := 0.035          # her bölümde müzik perdesi bu kadar yükselir (7. bölümde yaklaşık dört yarım ton)
const MOOD_BOSS := 0.05           # Patron turunda ek gerilim
const LOSS_MOOD := 0.84           # yenilgi ekranında müzik alçalır
const CHIME_PITCHES := [0.5, 0.594, 0.667, 0.749, 0.891, 1.0, 1.189, 1.335, 1.498]   # A minör pentatonik
# Müzik salınıcıları: [frekans (Hz, 1/8'in katı), güç, yavaş dalgalanma tekrarı]
const DRONE := [
	[55.0, 0.30, 1], [55.25, 0.22, 2], [82.5, 0.20, 1], [110.0, 0.16, 2], [130.75, 0.12, 1], [164.75, 0.07, 3],
]

# Her satır bir ses: [dalga, başlangıç Hz, bitiş Hz, başlama sn, süre sn, güç, (gürültüde) süzgeç 0..1]
const SOUNDS := {
	"select": [[Wave.TRI, 540.0, 700.0, 0.0, 0.07, 0.55], [Wave.SINE, 1080.0, 1400.0, 0.0, 0.05, 0.16]],
	"deselect": [[Wave.TRI, 460.0, 330.0, 0.0, 0.06, 0.45]],
	"click": [[Wave.SQUARE, 900.0, 700.0, 0.0, 0.022, 0.16], [Wave.NOISE, 0.0, 0.0, 0.0, 0.015, 0.22, 0.7]],
	"deal": [[Wave.NOISE, 0.0, 0.0, 0.0, 0.07, 0.40, 0.25], [Wave.TRI, 300.0, 200.0, 0.0, 0.05, 0.20]],
	"discard": [[Wave.NOISE, 0.0, 0.0, 0.0, 0.16, 0.50, 0.18], [Wave.TRI, 260.0, 120.0, 0.0, 0.12, 0.26]],
	"deny": [[Wave.SQUARE, 150.0, 140.0, 0.0, 0.07, 0.30], [Wave.SQUARE, 150.0, 130.0, 0.09, 0.09, 0.30]],
	"play": [
		[Wave.BELL, 523.25, 523.25, 0.0, 0.50, 0.40], [Wave.BELL, 784.0, 784.0, 0.07, 0.50, 0.32],
		[Wave.NOISE, 0.0, 0.0, 0.0, 0.05, 0.30, 0.3], [Wave.SINE, 110.0, 60.0, 0.0, 0.18, 0.60],
	],
	"play_big": [
		[Wave.BELL, 523.25, 523.25, 0.0, 0.60, 0.34], [Wave.BELL, 659.25, 659.25, 0.07, 0.60, 0.30],
		[Wave.BELL, 784.0, 784.0, 0.14, 0.65, 0.30], [Wave.BELL, 1046.5, 1046.5, 0.21, 0.80, 0.30],
		[Wave.NOISE, 0.0, 0.0, 0.0, 0.10, 0.35, 0.22], [Wave.SINE, 98.0, 48.0, 0.0, 0.30, 0.75],
	],
	"mastery": [
		[Wave.BELL, 659.25, 659.25, 0.0, 0.40, 0.32], [Wave.BELL, 880.0, 880.0, 0.08, 0.40, 0.30],
		[Wave.BELL, 1174.7, 1174.7, 0.16, 0.55, 0.30], [Wave.SINE, 1760.0, 2350.0, 0.16, 0.30, 0.12],
	],
	"coin": [[Wave.BELL, 1318.5, 1318.5, 0.0, 0.20, 0.34], [Wave.BELL, 1760.0, 1760.0, 0.07, 0.34, 0.34]],
	"win": [
		[Wave.BELL, 523.25, 523.25, 0.00, 0.70, 0.34], [Wave.BELL, 659.25, 659.25, 0.12, 0.70, 0.32],
		[Wave.BELL, 783.99, 783.99, 0.24, 0.80, 0.32], [Wave.BELL, 1046.5, 1046.5, 0.38, 1.40, 0.36],
		[Wave.TRI, 130.8, 130.8, 0.0, 1.20, 0.22],
	],
	"lose": [
		[Wave.BELL, 440.0, 440.0, 0.00, 0.70, 0.32], [Wave.BELL, 349.2, 349.2, 0.20, 0.80, 0.30],
		[Wave.BELL, 293.7, 293.7, 0.42, 1.60, 0.34], [Wave.SINE, 73.4, 55.0, 0.30, 1.50, 0.55],
	],
	"bell": [[Wave.BELL, 440.0, 440.0, 0.0, 2.20, 0.50]],
	"gong": [
		[Wave.BELL, 98.0, 98.0, 0.0, 1.90, 0.55], [Wave.BELL, 147.0, 147.0, 0.0, 1.50, 0.28],
		[Wave.NOISE, 0.0, 0.0, 0.0, 0.08, 0.30, 0.2],
	],
	"gong_boss": [   # Patron: aynı gong, üstüne uyumsuz bir tril (tritonus) ve derin bir düşüş
		[Wave.BELL, 98.0, 98.0, 0.0, 2.20, 0.55], [Wave.BELL, 138.6, 138.6, 0.0, 1.80, 0.34],
		[Wave.SINE, 58.0, 30.0, 0.0, 1.10, 0.75], [Wave.NOISE, 0.0, 0.0, 0.0, 0.12, 0.34, 0.18],
	],
	"streak_break": [[Wave.TRI, 360.0, 190.0, 0.0, 0.20, 0.42], [Wave.NOISE, 0.0, 0.0, 0.0, 0.05, 0.22, 0.4]],
	"seal": [[Wave.BELL, 1568.0, 1568.0, 0.0, 0.30, 0.30], [Wave.SINE, 2350.0, 3100.0, 0.0, 0.12, 0.10]],
	"hover": [[Wave.SINE, 900.0, 1100.0, 0.0, 0.025, 0.14]],
	"pulse": [[Wave.SINE, 82.0, 48.0, 0.0, 0.17, 0.85], [Wave.SINE, 70.0, 42.0, 0.2, 0.15, 0.55]],   # kalp atışı: lub-dub
}

static var _bank: Dictionary[String, AudioStreamWAV] = {}
static var _last: Dictionary[String, int] = {}
static var _host: Node
static var _players: Array[AudioStreamPlayer] = []
static var _next := 0
static var _music: AudioStreamPlayer
static var _chime_timer: Timer
static var _music_bytes := PackedByteArray()
static var _music_stream: AudioStreamWAV
static var _music_built := 0
static var _last_chime := -1
static var _mood_tween: Tween


## Bir efektin akışı: hazır değilse (menü açılırken arka planda üretilmediyse) burada üretilir ve saklanır.
## Bilinmeyen ad null döndürür.
static func stream(sound: String) -> AudioStreamWAV:
	if not SOUNDS.has(sound):
		return null
	if not _bank.has(sound):
		store(sound, bake(sound))
	return _bank[sound]


## Efektin 16 bit PCM verisi. Sahne ağacına ve paylaşılan duruma dokunmaz, işçi iş parçacığında da çalışır.
static func bake(sound: String) -> PackedByteArray:
	var samples := render(SOUNDS[sound])
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(samples[i] * 30000.0))
	return data


## Arka planda hazırlanmış veriyi akışa çevirip saklar (ana iş parçacığı önce üretmişse eskisi korunur).
static func store(sound: String, data: PackedByteArray) -> void:
	if SOUNDS.has(sound) and not _bank.has(sound):
		_bank[sound] = _wav_from_bytes(data, RATE)


## Sesleri toplayıp -1..1 örnek dizisine çevirir. Sahne ağacına dokunmaz.
static func render(voices: Array) -> PackedFloat32Array:
	var total := 0.0
	for v: Array in voices:
		total = maxf(total, float(v[3]) + float(v[4]))
	var count := int((total + 0.03) * RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var smooth := PackedFloat32Array()   # gürültü süzgeci her sesin kendi durumunu taşır
	smooth.resize(voices.size())
	for i in count:
		var t := float(i) / RATE
		var mix := 0.0
		for k in voices.size():
			var v: Array = voices[k]
			var local := t - float(v[3])
			if local < 0.0 or local >= float(v[4]):
				continue
			var raw := _wave(v, local, i)
			if int(v[0]) == Wave.NOISE:
				smooth[k] = lerpf(smooth[k], raw, float(v[6]) if v.size() > 6 else 0.5)
				raw = smooth[k] * 1.8
			mix += raw * float(v[5]) * _envelope(local, float(v[4]))
		samples[i] = clampf(mix, -1.0, 1.0)
	return samples


## Hızlı atak, üstel sönüm: sesin başı ve sonu sıfırdan başlar ve sıfıra iner (tıkırtı yok).
static func _envelope(local: float, length: float) -> float:
	return minf(1.0, local / 0.004) * pow(1.0 - local / length, 1.8)


static func _wave(v: Array, local: float, index: int) -> float:
	var length := float(v[4])
	var phase := float(v[1]) * local + (float(v[2]) - float(v[1])) * local * local / (2.0 * length)
	match int(v[0]):
		Wave.SINE:
			return sin(TAU * phase)
		Wave.TRI:
			return 2.0 * absf(2.0 * fposmod(phase, 1.0) - 1.0) - 1.0
		Wave.SQUARE:
			return 0.6 if fposmod(phase, 1.0) < 0.5 else -0.6
		Wave.NOISE:
			return fposmod(sin(float(index) * 12.9898 + 78.233) * 43758.5453, 1.0) * 2.0 - 1.0
		_:
			# çan: temel ses ve uyumsuz iki üst ses (2.76x ve 5.4x), üst sesler daha çabuk söner
			var decay := 1.0 - local / length
			return (sin(TAU * phase) + 0.5 * decay * sin(TAU * phase * 2.76) + 0.25 * decay * decay * sin(TAU * phase * 5.4)) / 1.75


static func _wav_from_bytes(data: PackedByteArray, rate: int) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	return wav


## Müziğin bir parçasını üretir (0..MUSIC_CHUNKS-1, sırayla). Sonuncu parça bitince akış kurulur ve müzik başlar.
static func build_music_step(step: int) -> void:
	var total := MUSIC_RATE * MUSIC_SECONDS
	if _music_bytes.size() != total * 2:
		_music_bytes.resize(total * 2)
		_music_built = 0
	if step != _music_built:
		return   # yalnızca sıradaki parça üretilir (aynı parça iki kez ya da atlanarak üretilmez)
	@warning_ignore("integer_division")
	var per := total / MUSIC_CHUNKS
	var stop := total if step == MUSIC_CHUNKS - 1 else (step + 1) * per   # son parça bölme artığını da kapatır
	for i in range(step * per, stop):
		var t := float(i) / MUSIC_RATE
		var mix := 0.0
		for tone: Array in DRONE:
			var swell := 0.65 + 0.35 * sin(TAU * t / MUSIC_SECONDS * int(tone[2]))
			mix += sin(TAU * float(tone[0]) * t) * float(tone[1]) * swell
		_music_bytes.encode_s16(i * 2, int(clampf(mix, -1.0, 1.0) * 26000.0))
	_music_built += 1
	if _music_built == MUSIC_CHUNKS:
		_music_stream = _wav_from_bytes(_music_bytes, MUSIC_RATE)
		_music_stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		_music_stream.loop_begin = 0
		_music_stream.loop_end = total
		refresh()


static func music_ready() -> bool:
	return _music_stream != null


## Oyuncuları `host` altına kurar (ana sahne bir kez çağırır; sahne yeniden kurulursa yeniden kurar).
static func attach(host: Node) -> void:
	if is_instance_valid(_host):
		return
	_host = host
	_players.clear()
	for i in VOICES:
		var player := AudioStreamPlayer.new()
		host.add_child(player)
		_players.append(player)
	_music = AudioStreamPlayer.new()
	_music.volume_db = MUSIC_DB
	host.add_child(_music)
	_chime_timer = Timer.new()
	_chime_timer.one_shot = true
	_chime_timer.timeout.connect(_chime)
	host.add_child(_chime_timer)
	refresh()


## Efekti çalar. `pitch` perdeyi, `db` ses şiddetini değiştirir (ör. tempo serisi arttıkça tiz).
static func play(sound: String, pitch := 1.0, db := 0.0) -> void:
	if not Pace.sound or not is_instance_valid(_host) or _players.is_empty():
		return
	var now := Time.get_ticks_msec()
	if now - int(_last.get(sound, -MIN_GAP_MS)) < MIN_GAP_MS:
		return
	var wav := stream(sound)
	if wav == null:
		return
	_last[sound] = now
	var player := _players[_next]
	_next = (_next + 1) % _players.size()
	player.stream = wav
	player.pitch_scale = pitch
	player.volume_db = BASE_DB + db
	player.play()


## Sesi `Pace.sound` ayarına uydurur: müziği başlatır ya da susturur, çan zamanlayıcısını kurar.
static func refresh() -> void:
	if not is_instance_valid(_host):
		return
	if Pace.sound and music_ready():
		if _music.stream != _music_stream:
			_music.stream = _music_stream
		if not _music.playing:
			_music.play()
		if _chime_timer.is_stopped() and _chime_timer.is_inside_tree():
			_chime_timer.start(randf_range(6.0, 11.0))
	else:
		_music.stop()
		_chime_timer.stop()


## Seyrek çan: her seferinde bir öncekinden farklı bir pentatonik perde, sonra yeniden uzun bir sessizlik.
static func _chime() -> void:
	if not Pace.sound or not is_instance_valid(_host):
		return
	var pick := randi() % CHIME_PITCHES.size()
	if pick == _last_chime:
		pick = (pick + 3) % CHIME_PITCHES.size()
	_last_chime = pick
	play("bell", CHIME_PITCHES[pick], CHIME_DB - BASE_DB)
	_chime_timer.start(randf_range(8.0, 15.0))


## Bölüm ve tura göre fon müziğinin perdesi (1.0 = sakin). Perde çalma hızıyla birlikte değişir; vızıltıda
## bu, akorun tamamının yükselmesi gibi duyulur.
static func mood_pitch(ante: int, stage: int) -> float:
	return 1.0 + MOOD_STEP * clampi(ante, 0, RunState.ANTE_COUNT - 1) + (MOOD_BOSS if stage == 2 else 0.0)


## Müziğin perdesini 1,6 saniyede yeni değere kaydırır (ekran değişince müzik sıçramaz).
static func set_mood(pitch: float) -> void:
	if not is_instance_valid(_host) or not is_instance_valid(_music):
		return
	if _mood_tween != null and _mood_tween.is_valid():
		_mood_tween.kill()
	_mood_tween = _host.create_tween()
	_mood_tween.tween_property(_music, "pitch_scale", pitch, 1.6)


## Tempo serisine göre oynama sesinin perdesi: her seri basamağı perdeyi yaklaşık 0,84 yarım ton yükseltir.
static func streak_pitch(streak: int) -> float:
	return pow(2.0, clampi(streak, 0, Defs.TEMPO_MAX) * 0.07)
