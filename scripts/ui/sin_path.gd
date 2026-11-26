extends Control
## Günah Yolu: yedi bölümün mühürleri yan yana. Koşu bitince kaçıncı günahta kaldığını tek bakışta gösterir:
## geçilen bölümlerin mühürü altın parlar, düşülen bölümün mührü kızıl çarpıyla kesilir, yolun gerisi soluktur.
## Mührün altındaki üç nokta o bölümde kazanılan turları (Küçük, Orta, Patron) sayar.

const SinSigil := preload("res://scripts/ui/sin_sigil.gd")
const Pace := preload("res://scripts/core/pace.gd")
const NightBadge := preload("res://scripts/ui/night_badge.gd")

enum State { PENDING, CLEARED, FALLEN }

const CELL := 22.0
const GAP := 14.0
const REVEAL_TIME := 0.9   # mühürlerin sırayla belirmesi (sn)

var states: Array[int] = []
var rounds: Array[int] = []     # bölüm başına kazanılan tur sayısı (0..3)
var night := 0                  # koşunun bittiği Sonsuz Gece (0 = ilk yedi bölüm; rozet yalnızca gecede çizilir)
var reveal := 7.0:
	set(value):
		reveal = value
		queue_redraw()


## Koşunun bölüm bölüm durumu. `ante`/`stage` koşunun bittiği yerdir; kazanılan koşuda yedi bölüm de geçilmiştir,
## kaybedilen ya da bırakılan koşuda `ante` bölümü düşülmüş sayılır, öncekiler geçilmiş, sonrakiler beklemededir.
static func layout(ante: int, stage: int, won: bool) -> Dictionary:
	var kinds: Array[int] = []
	var won_rounds: Array[int] = []
	for i in Defs.ANTE_SINS.size():
		if won or i < ante:
			kinds.append(State.CLEARED)
			won_rounds.append(3)
		elif i == ante:
			kinds.append(State.FALLEN)
			won_rounds.append(clampi(stage, 0, 2))
		else:
			kinds.append(State.PENDING)
			won_rounds.append(0)
	return {"states": kinds, "rounds": won_rounds}


## Yolu koşunun bittiği duruma göre kurar; `animate` açıksa mühürler sırayla belirir.
func setup(run: RunState, won: bool, animate := true) -> void:
	var info := layout(run.ante, run.stage, won)
	night = run.night
	states.assign(info["states"])
	rounds.assign(info["rounds"])
	size = Vector2(640, CELL + 12.0)
	mouse_filter = Control.MOUSE_FILTER_PASS
	reveal = float(states.size())
	if animate and not Pace.reduced:
		reveal = 0.0
		if is_inside_tree():
			_play()
		else:
			tree_entered.connect(_play, CONNECT_ONE_SHOT)
	queue_redraw()


func _play() -> void:
	var t := create_tween()
	t.tween_property(self, "reveal", float(states.size()), REVEAL_TIME).set_trans(Tween.TRANS_LINEAR)


## Gece rozetinin yeri: yolun solunda, ilk mührün önünde (rozet tam mantıksal boyutunda, bozulmadan çizilir).
func badge_rect() -> Rect2:
	return Rect2(Vector2(_cell_x(0) - NightBadge.LOGICAL.x - 12.0, 0.0), NightBadge.LOGICAL)


## Hücrenin sol kenarı: yol satıra ortalanır.
func _cell_x(i: int) -> float:
	var total := states.size() * CELL + (states.size() - 1) * GAP
	return (size.x - total) * 0.5 + i * (CELL + GAP)


func _get_tooltip(at_position: Vector2) -> String:
	for i in states.size():
		if absf(at_position.x - (_cell_x(i) + CELL * 0.5)) <= CELL * 0.5 + 2.0:
			var sin_name: String = Defs.SIN_NAMES[Defs.ANTE_SINS[i]]
			match states[i]:
				State.CLEARED: return "%s Bölümü: geçildi" % sin_name
				State.FALLEN: return "%s Bölümü: burada düştün (%d/3 tur)" % [sin_name, rounds[i]]
			return "%s Bölümü: ulaşılamadı" % sin_name
	return ""


func _draw() -> void:
	if night > 0:
		draw_texture_rect(NightBadge.texture(night), badge_rect(), false, Color(1, 1, 1, clampf(reveal, 0.0, 1.0)))
	for i in states.size():
		var x := _cell_x(i)
		var appear := clampf(reveal - i, 0.0, 1.0)
		if appear <= 0.0:
			break
		var sin_id: int = Defs.ANTE_SINS[i]
		var state: int = states[i]
		if i > 0:
			# önceki hücreyle bağlantı: geçilen yol altın noktalı, geçilmeyen soluk
			var lit: bool = states[i - 1] == State.CLEARED
			for dash in range(0, int(GAP) - 2, 4):
				draw_rect(Rect2(x - GAP + 1.0 + dash, CELL * 0.5, 2, 1),
					Color(UITheme.GOLD, (0.75 if lit else 0.18) * appear))
		var alpha := appear * (1.0 if state != State.PENDING else 0.30)
		if state == State.CLEARED:
			draw_circle(Vector2(x, 0) + Vector2.ONE * CELL * 0.5, CELL * 0.62, Color(UITheme.GOLD, 0.10 * appear))
		SinSigil.stamp(self, sin_id, Vector2(x, 0), CELL, alpha)
		if state == State.FALLEN:
			var c := Vector2(x, 0) + Vector2.ONE * CELL * 0.5
			var cut := UITheme.BAD.lightened(0.2)
			draw_line(c + Vector2(-7, -7), c + Vector2(7, 7), Color(0, 0, 0, 0.6 * appear), 4.0)
			draw_line(c + Vector2(7, -7), c + Vector2(-7, 7), Color(0, 0, 0, 0.6 * appear), 4.0)
			draw_line(c + Vector2(-7, -7), c + Vector2(7, 7), Color(cut, appear), 2.0)
			draw_line(c + Vector2(7, -7), c + Vector2(-7, 7), Color(cut, appear), 2.0)
		for k in 3:
			var on: bool = k < rounds[i]
			var dot := Rect2(x + CELL * 0.5 - 7.0 + k * 5.0, CELL + 4.0, 4, 4)
			draw_rect(dot, Color(UITheme.GOLD if on else UITheme.DIM, (0.95 if on else 0.30) * appear))
			if on:
				draw_rect(Rect2(dot.position, Vector2(2, 1)), Color(1, 0.95, 0.75, 0.8 * appear))
