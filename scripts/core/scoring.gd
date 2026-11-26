class_name Scoring
extends RefCounted
## Saf (yan etkisiz) puan hesabı: hem önizleme hem gerçek oynama bunu kullanır.

const NEW_HAND_BONUS := 1.0   # turda ilk kez oynanan el türü için çarpan ödülü (geçici)


## Tempo serisinin çarpan karşılığı (seri en fazla TEMPO_MAX basamak sayılır).
static func tempo_mult(streak: int) -> float:
	return Defs.TEMPO_STEP * mini(maxi(streak, 0), Defs.TEMPO_MAX)


## `quiet` açıksa yalnızca sayılar hesaplanır; oyuncuya gösterilecek açıklama satırları üretilmez.
## Rehber ve ahit taraması yüzlerce seçimi puanlarken metin biçimlemekle vakit kaybetmesin diye.
static func score_hand(run: RunState, played: Array, held: Array, hand_all: Array,
		discards_used: int, hands_usable: int, hands_played: int = 0,
		seen_hands: Variant = null, tempo: int = 0, quiet := false) -> Dictionary:
	var hand := HandEvaluator.evaluate(played)
	var base := 0.0
	for c in played:
		if hand["id"] == "sabbat":
			base += Defs.SABBAT_POINTS
		else:
			base += run.card_points(c)

	var ctx := {
		"base": base,
		"mult": float(hand["mult"]),
		"scale": 1.0,
		"money": 0,
		"notes": [] as Array[String],
		"discards_used": discards_used,
		"hands_usable": hands_usable,
		"hands_played": hands_played,
		"quiet": quiet,
	}
	# Çeşitlilik ödülü: turda ilk kez oynanan el türü +1 çarpan (seen_hands verilmediyse kapalı).
	if seen_hands is Dictionary and not (seen_hands as Dictionary).has(hand["id"]):
		ctx["mult"] += NEW_HAND_BONUS
		if not quiet:
			ctx["notes"].append("Yeni el türü: +%s çarpan" % Defs.fmt(NEW_HAND_BONUS))
	# Ustalık: bu el türü run boyunca ne kadar çok oynandıysa o kadar çarpan.
	var mastery := run.mastery_level(hand["id"])
	if mastery > 0:
		ctx["mult"] += run.mastery_bonus(hand["id"])
		if not quiet:
			ctx["notes"].append("Ustalık Sv.%d: +%s çarpan" % [mastery, Defs.fmt(run.mastery_bonus(hand["id"]))])
	# Tempo: önceki eller el başı hedef payını tutturduysa seri çarpan verir.
	var tempo_bonus := tempo_mult(tempo)
	if tempo_bonus > 0.0:
		ctx["mult"] += tempo_bonus
		if not quiet:
			ctx["notes"].append("Tempo serisi %d: +%s çarpan" % [tempo, Defs.fmt(tempo_bonus)])
	WitchEffects.apply_score(held, played, hand_all, ctx)

	var final_base := maxf(0.0, ctx["base"])
	var final_mult := maxf(1.0, ctx["mult"] * ctx["scale"])
	return {
		"hand_id": hand["id"],
		"hand_name": hand["name"],
		"base": int(final_base),
		"mult": final_mult,
		"total": int(round(final_base * final_mult)),
		"money": ctx["money"],
		"mastery": mastery,
		"notes": ctx["notes"],
	}
