extends RefCounted
## Koşular arası kalıcı rekorlar (user://rekor.cfg): "bir koşu daha" isteği için hedef gösterir.

const SECTION := "rekor"

var path := "user://rekor.cfg"   # testler başka bir dosya verebilir

var runs: int = 0
var wins: int = 0
var best_rounds: int = 0       # bir koşuda kazanılan en çok tur
var best_hand_total: int = 0
var best_hand_name: String = ""
var unlocked_tier: int = 0     # oynanabilen en yüksek Kefaret derecesi
var chosen_tier: int = 0       # menüde son seçilen derece
var best_tier_won: int = -1    # zaferle bitirilen en yüksek derece (-1: hiç zafer yok)
var best_endless: int = 0      # Sonsuz Gece'de geçilen en çok bölüm


func load_record() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	runs = int(cfg.get_value(SECTION, "runs", 0))
	wins = int(cfg.get_value(SECTION, "wins", 0))
	best_rounds = int(cfg.get_value(SECTION, "best_rounds", 0))
	best_hand_total = int(cfg.get_value(SECTION, "best_hand_total", 0))
	best_hand_name = str(cfg.get_value(SECTION, "best_hand_name", ""))
	unlocked_tier = Penance.clamp_tier(int(cfg.get_value(SECTION, "unlocked_tier", 0)))
	chosen_tier = clampi(int(cfg.get_value(SECTION, "chosen_tier", 0)), 0, unlocked_tier)
	best_tier_won = clampi(int(cfg.get_value(SECTION, "best_tier_won", -1)), -1, Penance.MAX_TIER)
	best_endless = maxi(0, int(cfg.get_value(SECTION, "best_endless", 0)))


func save_record() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value(SECTION, "runs", runs)
	cfg.set_value(SECTION, "wins", wins)
	cfg.set_value(SECTION, "best_rounds", best_rounds)
	cfg.set_value(SECTION, "best_hand_total", best_hand_total)
	cfg.set_value(SECTION, "best_hand_name", best_hand_name)
	cfg.set_value(SECTION, "unlocked_tier", unlocked_tier)
	cfg.set_value(SECTION, "chosen_tier", chosen_tier)
	cfg.set_value(SECTION, "best_tier_won", best_tier_won)
	cfg.set_value(SECTION, "best_endless", best_endless)
	cfg.save(path)


## Biten koşuyu rekorlara işler. Yeni rekorların listesini döndürür (boşsa rekor yok).
## Zaferi zaten işlenmiş bir koşu (Sonsuz Gece'de düşen) ikinci kez koşu ya da zafer olarak sayılmaz;
## yalnızca tur, bölüm ve el rekorları güncellenir.
func submit(run: RunState, won: bool) -> Array[String]:
	var fresh: Array[String] = []
	var counted := not run.victory_recorded
	if counted:
		runs += 1
	if won and counted:
		wins += 1
		best_tier_won = maxi(best_tier_won, run.tier)
		# En yüksek açık dereceyi kazanmak bir üstünü açar; seçim yeni dereceye kayar.
		if run.tier >= unlocked_tier and unlocked_tier < Penance.MAX_TIER:
			unlocked_tier = run.tier + 1
			chosen_tier = unlocked_tier
			fresh.append("Yeni Kefaret derecesi açıldı: %s" % Penance.label(unlocked_tier))
	if run.endless_antes_cleared() > best_endless:
		best_endless = run.endless_antes_cleared()
		fresh.append("Yeni Sonsuz Gece rekoru: %d bölüm" % best_endless)
	if run.rounds_won > best_rounds:
		best_rounds = run.rounds_won
		fresh.append("Yeni rekor: %d tur" % best_rounds)
	if run.best_hand_total > best_hand_total:
		best_hand_total = run.best_hand_total
		best_hand_name = run.best_hand_name
		fresh.append("Yeni en iyi el: %s, %d puan" % [best_hand_name, best_hand_total])
	save_record()
	return fresh


## Menüdeki derece seçicisini kaydırır (sınırlarda durur). Seçilen dereceyi döndürür.
func shift_tier(step: int) -> int:
	chosen_tier = clampi(chosen_tier + step, 0, unlocked_tier)
	return chosen_tier


## Menüde gösterilen tek satır.
func menu_text() -> String:
	if runs == 0:
		return ""
	var total := RunState.ANTE_COUNT * 3
	var text := "Rekor: %s tur  ·  %d koşu, %d zafer" % [
		"%d/%d" % [best_rounds, total] if best_rounds <= total else str(best_rounds), runs, wins]
	if best_endless > 0:
		text += "  ·  Sonsuz Gece: %d bölüm" % best_endless
	if best_hand_total > 0:
		text += "\nEn iyi el: %s, %d puan" % [best_hand_name, best_hand_total]
	if best_tier_won > 0:
		text += "  ·  En yüksek zafer: %s" % Penance.label(best_tier_won)
	return text
