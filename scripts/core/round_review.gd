class_name RoundReview
extends RefCounted
## Biten turun değerlendirmesi: saf mantık, arayüz yalnızca satırları gösterir.
## Kaybedilen turda "neden?" sorusuna oynanış verisinden (el günlüğü, kalan haklar, kasa, cadılar)
## en fazla MAX_HINTS somut ipucu verir; kazanılan turda kısa bir karne çıkarır.

const MAX_HINTS := 3
const NEAR_MISS := 0.85        # skor hedefin bu oranına ulaştıysa "ramak kaldı"
const IDLE_MONEY := 8          # kayıpta kasada bu kadar para kaldıysa pazar kullanılmamış sayılır
const THIN_HAND := 3.0         # ortalama kart sayısı bunun altındaysa eller "ince" sayılır
const THIN_DECK_ROUNDS := 4    # bu kadar tur kazanıp desteyi hiç inceltmeyen oyuncuya Arınma önerilir


## Tempo eşiğini tutturan el sayısı.
static func on_pace_count(rs: RoundState) -> int:
	var n := 0
	for entry in rs.hand_log:
		if entry["on_pace"]:
			n += 1
	return n


## Oynanan ellerde ortalama kart sayısı (hiç el yoksa 0).
static func average_cards(rs: RoundState) -> float:
	if rs.hand_log.is_empty():
		return 0.0
	var cards := 0
	for entry in rs.hand_log:
		cards += int(entry["cards"])
	return cards / float(rs.hand_log.size())


## Turda oynanan en iyi elin kaydı ({} = hiç el oynanmadı).
static func best_entry(rs: RoundState) -> Dictionary:
	var best := {}
	for entry in rs.hand_log:
		if best.is_empty() or int(entry["total"]) > int(best["total"]):
			best = entry
	return best


## Bütün ellerin aynı türden olup olmadığı (en az 3 el oynandıysa): çeşitlilik ödülü hiç alınmamıştır.
static func repeated_one_type(rs: RoundState) -> bool:
	if rs.hand_log.size() < 3:
		return false
	for entry in rs.hand_log:
		if entry["id"] != rs.hand_log[0]["id"]:
			return false
	return true


## Koşuda en az bir cadının günahı var mı? (Yoksa cadı gücü hiç kullanılmıyor.)
static func has_witch_power(run: RunState) -> bool:
	for c in run.cards:
		if c.is_witch() and c.level > 0:
			return true
	return false


## Kaybedilen tur için öncelik sırasına göre ipuçları (en fazla MAX_HINTS).
static func hints(rs: RoundState) -> Array[String]:
	var out: Array[String] = []
	if rs.won:
		return out
	var run := rs.run
	if rs.discards_left > 0 and rs.hands_played > 0:
		out.append("%d atma hakkı kullanılmadan kaldı: zayıf kartları atmak eli güçlendirirdi." % rs.discards_left)
	if run.money >= IDLE_MONEY:
		out.append("Kasada $%d kaldı: pazarda cadı ya da ritüel paketi almak gücü artırır." % run.money)
	if rs.hand_log.size() >= 2 and rs.hand_log.size() - on_pace_count(rs) >= 2:
		out.append("%d el tempo eşiğinin (%d) altında kaldı: iki zayıf el turu yarıda bırakır." % [
			rs.hand_log.size() - on_pace_count(rs), rs.pace()])
	if repeated_one_type(rs):
		out.append("Hep aynı el türünü oynadın: turda ilk kez oynanan tür +%s çarpan verir." % Defs.fmt(Scoring.NEW_HAND_BONUS))
	var avg := average_cards(rs)
	if rs.hands_played >= 2 and avg > 0.0 and avg < THIN_HAND and not (run.is_boss() and run.boss_sin() == Defs.Sin.KIBIR):
		out.append("Elde ortalama %s kart oynadın: dört kart oynamak tabanı büyütür." % Defs.fmt(snappedf(avg, 0.1)))
	if run.rounds_won > 0 and not has_witch_power(run):
		out.append("Hiçbir cadıya günah vermedin: cadı paketleri çarpanın ana kaynağıdır.")
	if run.is_boss() and rs.score < rs.target * 0.5:
		out.append("Patron kuralı: %s" % run.boss_text().trim_prefix("PATRON: "))
	if run.rounds_won >= THIN_DECK_ROUNDS and run.purged == 0 and rs.score < rs.target * NEAR_MISS:
		out.append("Desteyi hiç inceltmedin: Arınma paketi zayıf bir kartı çıkarır, iyi kartlar daha sık gelir.")
	if run.night > 0:
		out.append("Sonsuz Gece hedefleri her bölümde %%%d büyür: cadı seviyesi ve ustalık olmadan yetişmez." % roundi((Defs.ENDLESS_GROWTH - 1.0) * 100.0))
	if out.size() > MAX_HINTS:
		out.resize(MAX_HINTS)
	return out


## Tur sonu panelinde gösterilecek satırlar: karne, kaybedildiyse ramak kala ve ipuçları.
static func lines(rs: RoundState) -> Array[String]:
	var out: Array[String] = []
	if rs.vow.paid > 0:
		out.append("Ahit · %s · +$%d kasaya girdi" % [RoundState.HandVow.TITLES[rs.vow.path], rs.vow.paid])
	elif rs.vow.path != RoundState.HandVow.Path.NONE:
		out.append("%s ahdi yarım kaldı." % RoundState.HandVow.TITLES[rs.vow.path])
	var best := best_entry(rs)
	if not best.is_empty():
		out.append("En iyi el: %s, %d puan" % [best["name"], best["total"]])
	if not rs.hand_log.is_empty():
		out.append("Tempo: %d/%d el eşiği tuttu (el başı %d)" % [on_pace_count(rs), rs.hand_log.size(), rs.pace()])
	if rs.won:
		var spare := rs.hands_total - rs.hands_played
		if spare > 0:
			out.append("Hedefi %d elde geçtin, %d el artı kaldı" % [rs.hands_played, spare])
		return out
	var missing := rs.target - rs.score
	if rs.score >= rs.target * NEAR_MISS:
		out.append("Ramak kaldı: hedefe yalnızca %d puan eksik." % missing)
	else:
		out.append("Hedefe %d puan eksik kaldı (%%%d)." % [missing, roundi(100.0 * rs.score / maxf(1.0, float(rs.target)))])
	out.append_array(hints(rs))
	return out
