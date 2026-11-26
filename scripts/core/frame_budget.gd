extends RefCounted

# Arka plan işleri gerçek mikrosaniye kullanır. Animasyon hızı veya pencerenin
# yenileme hızı değiştiğinde tek bir karede biriken iş de buna göre sınırlanır.
const MIN_SLICE := 400
const MAX_SLICE := 2400
const IDLE_LIMIT := 900
const SETTLE_USEC := 120000
const LONG_GAP := 250000

static var _frame := -1
static var _previous_start := 0
static var _allowance := MIN_SLICE
static var _spent := 0
static var _settle_until := 0
static var _cadence := 16667.0
static var _recovery := 0

static func begin_frame() -> void:
	var number := Engine.get_process_frames()
	if _frame == number:
		return
	_frame = number
	var now := Time.get_ticks_usec()
	var interval := now - _previous_start
	_previous_start = now
	_spent = 0
	if interval <= 0 or interval > LONG_GAP:
		_recovery = 3
		_allowance = MIN_SLICE
		return
	if interval > maxi(21000, roundi(_cadence * 1.35)):
		_recovery = 3
	elif _recovery > 0:
		_recovery -= 1
	_cadence = lerpf(_cadence, clampf(float(interval), 6000, 40000), 0.12)
	if _recovery > 0:
		_allowance = MIN_SLICE
	else:
		_allowance = clampi(roundi(_cadence * 0.12), MIN_SLICE, MAX_SLICE)

static func interaction() -> void:
	_settle_until = Time.get_ticks_usec() + SETTLE_USEC

static func deadline(background: bool) -> int:
	begin_frame()
	var now := Time.get_ticks_usec()
	var available := _allowance - _spent
	if background:
		if _recovery > 0 or now < _settle_until:
			return -1
		available = mini(available, IDLE_LIMIT - _spent)
	if available <= 0:
		return -1
	return now + available

static func account(start: int) -> void:
	_spent += maxi(0, Time.get_ticks_usec() - start)
