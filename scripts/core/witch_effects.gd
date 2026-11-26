class_name WitchEffects
extends RefCounted
## Cadı günahlarının nimet + bedel mantığı.
## Efektler yalnızca cadı ELDEYKEN aktiftir. Seviye (1..7) hem nimeti hem bedeli büyütür.
## Aile "tadı": cadının ailesi günahın üstüne küçük bir ek getirir (bkz. `_apply_flavor`).


static func active(cards: Array) -> Array:
	var out: Array = []
	for c in cards:
		if c.is_witch() and c.sin != Defs.Sin.NONE and c.level > 0:
			out.append(c)
	return out


# --- Kural değiştiren bedeller/nimetler (elde tutulan cadılara göre) ---

static func hand_size_mod(held: Array) -> int:
	var mod := 0
	for w in active(held):
		match w.sin:
			Defs.Sin.ACGOZLULUK:
				mod -= 1 if w.level < 5 else 2
			Defs.Sin.OBURLUK:
				mod += 1 + floori(w.level / 3.0)
	return mod


## Bir atma eyleminin harcadığı atma hakkı.
static func discard_cost(held: Array) -> int:
	var cost := 1
	for w in active(held):
		if w.sin == Defs.Sin.OFKE:
			cost += 1
	return cost


## Tembellik: kilitlenen el hakkı sayısı.
static func locked_hands(held: Array) -> int:
	var n := 0
	for w in active(held):
		if w.sin == Defs.Sin.TEMBELLIK:
			n += 1
	return n


## Lethe oynanan elde cadıların puan bedelleri (taban/çarpan kesintileri) askıya alınır.
## Elde tutmaya bağlı bedeller (el boyutu, atma hakkı, kilitli el) etkilenmez.
static func has_lethe(played: Array) -> bool:
	for c in played:
		if c.role == Defs.Role.LETHE:
			return true
	return false


## Puan hesabına etkiler. `ctx` anahtarları:
## base, mult, scale, money, notes, discards_used, hands_usable, hands_played
static func apply_score(held: Array, played: Array, hand_all: Array, ctx: Dictionary) -> void:
	var lethe := has_lethe(played)
	var say: bool = not ctx.get("quiet", false)   # sessiz hesapta açıklama satırı üretilmez
	for w in active(held):
		var lv: int = w.level
		# Korku tadı: kendi günahının puan bedelleri hep askıdadır (Lethe gibi).
		var shield: bool = lethe or w.family == Defs.Family.KORKU
		var nm := "%s %s" % [Defs.FAMILY_NAMES[w.family], Defs.SIN_NAMES[w.sin]] if say else ""
		match w.sin:
			Defs.Sin.OFKE:
				var bonus: float = float(lv * int(ctx["discards_used"]))
				if bonus > 0.0:
					ctx["mult"] += bonus
					if say:
						ctx["notes"].append("%s: +%s çarpan" % [nm, Defs.fmt(bonus)])
			Defs.Sin.ACGOZLULUK:
				ctx["money"] += lv
				if say:
					ctx["notes"].append("%s: +$%d" % [nm, lv])
			Defs.Sin.KISKANCLIK:
				var counts := [0, 0, 0, 0]
				for c in hand_all:
					if not c.is_witch():
						counts[c.family] += 1
				var highest_count: int = counts.max()
				var delta := 0
				var waived := false
				for c in played:
					if c.is_witch():
						continue
					if counts[c.family] == highest_count:
						delta += lv
					elif shield:
						waived = true
					else:
						delta -= lv
				if delta != 0:
					ctx["base"] += delta
					if say:
						ctx["notes"].append("%s: %+d taban" % [nm, delta])
				if waived:
					if say:
						ctx["notes"].append("%s: Lethe bedeli askıya aldı" % nm)
			Defs.Sin.TEMBELLIK:
				var bonus2: float = float(lv * int(ctx["hands_usable"]))
				if bonus2 > 0.0:
					ctx["mult"] += bonus2
					if say:
						ctx["notes"].append("%s: +%s çarpan" % [nm, Defs.fmt(bonus2)])
			Defs.Sin.OBURLUK:
				var cut := Defs.GLUT_CUT * lv
				if shield:
					if say:
						ctx["notes"].append("%s: Lethe bedeli askıya aldı" % nm)
				else:
					ctx["mult"] -= cut
					if say:
						ctx["notes"].append("%s: -%s çarpan" % [nm, Defs.fmt(cut)])
			Defs.Sin.SEHVET:
				var one_family := not played.is_empty()
				for c in played:
					if c.family != played[0].family:
						one_family = false
				if one_family:
					ctx["mult"] += float(lv)
					if say:
						ctx["notes"].append("%s: +%d çarpan" % [nm, lv])
				elif shield:
					if say:
						ctx["notes"].append("%s: Lethe bedeli askıya aldı" % nm)
				else:
					ctx["scale"] *= 1.0 - Defs.LUST_CUT * lv
					if say:
						ctx["notes"].append("%s: karışık aile, çarpan x%s" % [nm, Defs.fmt(1.0 - Defs.LUST_CUT * lv)])
			Defs.Sin.KIBIR:
				if played.size() == 1:
					ctx["mult"] += Defs.PRIDE_SOLO_MULT * lv
					if say:
						ctx["notes"].append("%s: +%s çarpan" % [nm, Defs.fmt(Defs.PRIDE_SOLO_MULT * lv)])
				elif shield:
					if say:
						ctx["notes"].append("%s: Lethe bedeli askıya aldı" % nm)
				else:
					ctx["scale"] *= 1.0 - Defs.PRIDE_CUT * lv
					if say:
						ctx["notes"].append("%s: çok kart, çarpan x%s" % [nm, Defs.fmt(1.0 - Defs.PRIDE_CUT * lv)])
		_apply_flavor(w, played, lethe, ctx, say)


## Aile tadı (geçici değerler):
## Aşk cömert: her elde +$1. Nefret keskin: oynanan ele +2 x seviye taban.
## Korku güvenli: kendi günahının puan bedelleri askıda (apply_score içinde).
## Utanç önce-bedel: turun ilk elinde -1 çarpan (Lethe askıya alır), sonra oynanmış el sayısı kadar +çarpan.
static func _apply_flavor(w: CardData, played: Array, lethe: bool, ctx: Dictionary, say: bool) -> void:
	var fam_name: String = Defs.FAMILY_NAMES[w.family]
	match w.family:
		Defs.Family.ASK:
			ctx["money"] += 1
			if say:
				ctx["notes"].append("%s tadı: +$1" % fam_name)
		Defs.Family.NEFRET:
			var best := 0
			for c in played:
				if not c.is_witch():
					best = maxi(best, c.base_points + c.bonus_points)
			if best > 0:
				var gain := 2 * int(w.level)
				ctx["base"] += gain
				if say:
					ctx["notes"].append("%s tadı: +%d taban" % [fam_name, gain])
		Defs.Family.UTANC:
			var done: int = int(ctx.get("hands_played", 0))
			if done > 0:
				ctx["mult"] += float(done)
				if say:
					ctx["notes"].append("%s tadı: +%d çarpan" % [fam_name, done])
			elif lethe:
				if say:
					ctx["notes"].append("%s tadı: Lethe bedeli askıya aldı" % fam_name)
			else:
				ctx["mult"] -= 1.0
				if say:
					ctx["notes"].append("%s tadı: ilk el -1 çarpan" % fam_name)


## Ailenin kısa tadı açıklaması.
static func flavor_text(fam: int, lv: int) -> String:
	match fam:
		Defs.Family.ASK:
			return "Aşk tadı: her elde +$1"
		Defs.Family.NEFRET:
			return "Nefret tadı: oynanan ele +%d taban" % (2 * lv)
		Defs.Family.KORKU:
			return "Korku tadı: günahın puan bedelleri askıda"
		Defs.Family.UTANC:
			return "Utanç tadı: ilk el -1, sonra oynanan el sayısı kadar +çarpan"
	return ""


## Kartın üstünde gösterilen kısa açıklama (nimet + bedel).
static func describe(sin: Defs.Sin, lv: int) -> String:
	match sin:
		Defs.Sin.OFKE:
			return "+%d çarpan, bu turdaki her atma için\nBedel: atma 1 fazla hak harcar" % lv
		Defs.Sin.ACGOZLULUK:
			return "Her elde +$%d\nBedel: el boyutu -%d" % [lv, 1 if lv < 5 else 2]
		Defs.Sin.KISKANCLIK:
			return "En kalabalık aileler: kart başı +%d taban\nBedel: diğerleri -%d" % [lv, lv]
		Defs.Sin.TEMBELLIK:
			return "Kalan el başına +%d çarpan\nBedel: 1 el hakkı kilitli" % lv
		Defs.Sin.OBURLUK:
			return "El boyutu +%d\nBedel: çarpan -%s" % [1 + floori(lv / 3.0), Defs.fmt(Defs.GLUT_CUT * lv)]
		Defs.Sin.SEHVET:
			return "Tek aile eli: +%d çarpan\nBedel: karışık elde x%s" % [lv, Defs.fmt(1.0 - Defs.LUST_CUT * lv)]
		Defs.Sin.KIBIR:
			return "Tek kart: +%s çarpan\nBedel: çok kartta x%s" % [Defs.fmt(Defs.PRIDE_SOLO_MULT * lv), Defs.fmt(1.0 - Defs.PRIDE_CUT * lv)]
	return "Henüz bir günaha sahip değil."
