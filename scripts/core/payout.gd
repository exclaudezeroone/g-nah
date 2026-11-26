class_name Payout
extends RefCounted
## Tur ödülünün saf hesabı. Kazanılan turun parası, tur ekranındaki döküm ve testler aynı yerden okur;
## sayılar `Defs` içindedir.

## Döküm sırası ve adları: (anahtar, ekranda görünen ad)
const LINES := [
	["base", "Temel"], ["night", "Sonsuz Gece"], ["boss", "Patron ganimeti"], ["hands", "Kalan el"],
	["interest", "Faiz"], ["over", "Taşırma"], ["tempo", "Tempo"],
]


## Patron turunu geçmenin ganimeti; Patron değilse 0. Ganimet bölümle birlikte büyür,
## böylece geç bölümlerin ağır Patron kuralları para olarak da karşılığını verir.
static func boss_bounty(run: RunState) -> int:
	if not run.is_boss():
		return 0
	return Defs.BOSS_BOUNTY_BASE + floori(run.total_ante() / float(Defs.BOSS_BOUNTY_EVERY))


## Sonsuz Gece'nin tur ödülüne eklediği para: gece başına $1 (tavanlı). Hedefler katlanırken
## pazarın fiyatları sabit kaldığı için ödül de geceyle birlikte büyür.
static func night_bonus(run: RunState) -> int:
	return mini(run.night, Defs.ENDLESS_REWARD_CAP)


## Hedefi her yarım hedef kadar aşış için $1 (tavanlı).
static func overkill(score: int, target: int) -> int:
	return clampi(floori((score - target) / maxf(1.0, target * Defs.OVERKILL_STEP)), 0, Defs.OVERKILL_CAP)


## Tur bitişindeki tempo serisinin parası: TEMPO_PAYOUT_MIN'de $1, TEMPO_MAX'te $2.
static func tempo(streak: int) -> int:
	if streak >= Defs.TEMPO_MAX:
		return 2
	return 1 if streak >= Defs.TEMPO_PAYOUT_MIN else 0


## Kazanılan turun ödül sözlüğü. `spare_hands`: kullanılmadan kalan (kilitsiz) el hakkı.
## Faiz, ödül eklenmeden önceki kasaya göre hesaplanır.
static func compute(run: RunState, score: int, target: int, spare_hands: int, streak: int) -> Dictionary:
	var reward := {
		"base": Defs.REWARD_BASE + run.stage,
		"night": night_bonus(run),
		"boss": boss_bounty(run),
		"hands": maxi(0, spare_hands),
		"interest": run.interest_for(run.money),
		"over": overkill(score, target),
		"tempo": tempo(streak),
	}
	var total := 0
	for pair in LINES:
		total += int(reward[pair[0]])
	reward["total"] = total
	return reward


## "Temel $5 + Faiz $2 + Tempo $1": yalnızca sıfırdan büyük kalemler yazılır.
static func breakdown_text(reward: Dictionary) -> String:
	var parts: Array[String] = []
	for pair in LINES:
		var value := int(reward.get(pair[0], 0))
		if value > 0:
			parts.append("%s $%d" % [pair[1], value])
	return " + ".join(parts)
