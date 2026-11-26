class_name Penance
extends RefCounted
## Kefaret Derecesi: bir koşuyu kazanan oyuncu bir üst dereceyi açar. Dereceler birikimlidir:
## Derece N, 1..N arası tüm kuralları birlikte taşır. Derece 0 oyunun olağan hâlidir.

const MAX_TIER := 5
const NAMES := ["Masum", "Pişman", "Suçlu", "Mahkûm", "Lanetli", "Cehennemlik"]

const SHOP_SURCHARGE := 1        # Derece 1: pazar paketleri +$1
const TARGET_BONUS := 0.10       # Derece 2: tüm hedefler +%10
const REROLL_PENALTY := 1        # Derece 3: pazar yenilemesi +$1
const INTEREST_CAP_LOWERED := 3  # Derece 3: faiz tavanı
const BOSS_TARGET_BONUS := 0.20  # Derece 4: Patron hedefi ek +%20
const POOR_START_MONEY := 2      # Derece 5: başlangıç parası


static func clamp_tier(tier: int) -> int:
	return clampi(tier, 0, MAX_TIER)


static func tier_name(tier: int) -> String:
	return NAMES[clamp_tier(tier)]


## Pazar paketlerine eklenen fiyat.
static func price_extra(tier: int) -> int:
	return SHOP_SURCHARGE if tier >= 1 else 0


## Hedef çarpanı: Derece 2'den itibaren tüm turlar, Derece 4'ten itibaren Patron turları ayrıca.
static func target_mult(tier: int, boss: bool) -> float:
	var mult := 1.0
	if tier >= 2:
		mult += TARGET_BONUS
	if tier >= 4 and boss:
		mult += BOSS_TARGET_BONUS
	return mult


static func reroll_cost(tier: int, base: int) -> int:
	return base + (REROLL_PENALTY if tier >= 3 else 0)


static func interest_cap(tier: int, base: int) -> int:
	return mini(base, INTEREST_CAP_LOWERED) if tier >= 3 else base


static func start_money(tier: int, base: int) -> int:
	return mini(base, POOR_START_MONEY) if tier >= 5 else base


## Derecenin kendi getirdiği yeni kural (tek satır). Derece 0 için "".
static func rule_text(tier: int) -> String:
	match clamp_tier(tier):
		1: return "Pazar paketleri +$%d" % SHOP_SURCHARGE
		2: return "Tüm hedefler +%%%d" % roundi(TARGET_BONUS * 100)
		3: return "Yenileme +$%d, faiz tavanı $%d" % [REROLL_PENALTY, INTEREST_CAP_LOWERED]
		4: return "Patron hedefleri ayrıca +%%%d" % roundi(BOSS_TARGET_BONUS * 100)
		5: return "Başlangıç parası $%d" % POOR_START_MONEY
	return ""


## Dereceye kadar olan tüm kurallar, satır satır (koşu özeti ve bilgi için).
static func all_rules(tier: int) -> Array[String]:
	var out: Array[String] = []
	for t in range(1, clamp_tier(tier) + 1):
		out.append(rule_text(t))
	return out


## Menüde ve özetlerde kullanılan başlık: "Derece 2 · Suçlu".
static func label(tier: int) -> String:
	return "Derece %d · %s" % [clamp_tier(tier), tier_name(tier)]
