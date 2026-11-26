class_name Defs
extends RefCounted
## Oyunun sabitleri ve ortak enum'lar.

enum Family { ASK, NEFRET, KORKU, UTANC }
enum Sin { NONE, OFKE, ACGOZLULUK, KISKANCLIK, TEMBELLIK, OBURLUK, SEHVET, KIBIR }
enum Role { NUMBER, LETHE, PRINCESS, KING, WITCH }

# --- Tur kuralları ---
const HAND_SIZE := 8          # elde tutulan kart
const PLAY_LIMIT := 4         # bir elde oynanabilecek en fazla kart
const DISCARD_LIMIT := 5      # bir seferde atılabilecek en fazla kart
const INTEREST_STEP := 5      # tur sonunda her bu kadar $ için +1 $ faiz
const INTEREST_CAP := 5       # faiz tavanı
const HANDS_PER_ROUND := 4
const DISCARDS_PER_ROUND := 3
const START_MONEY := 4
const MAX_WITCH_LEVEL := 7
const SABBAT_POINTS := 17     # Sabbat'ta her cadının puanı

# --- Ustalık: bir el türü run boyunca oynandıkça seviye atlar, her seviye çarpan ekler ---
const MASTERY_STEPS := [2, 5, 9]    # seviye 1, 2, 3 için gereken toplam oynama sayısı
const MASTERY_MULT := 0.5           # seviye başına +çarpan

# --- Tempo: el başına düşen hedef payını tutturan eller seri kurar, seri sonraki eli büyütür ---
const TEMPO_STEP := 0.5             # seri basamağı başına +çarpan
const TEMPO_MAX := 3                # en fazla bu kadar basamak sayılır
const TEMPO_PAYOUT_MIN := 2         # tur bitişinde bu seriyle $1, TEMPO_MAX ile $2 ödül

# --- Tur ödülü: hesap Payout sınıfındadır, sayılar burada ---
const REWARD_BASE := 3              # kazanılan her tur için; üstüne tur kademesi (0..2) eklenir
const OVERKILL_STEP := 0.5          # hedefin bu oranı kadar fazla skor için +$1 (taşırma)
const OVERKILL_CAP := 3             # taşırma ödülünün tavanı
const BOSS_BOUNTY_BASE := 2         # Patron turunu geçmenin ganimeti
const BOSS_BOUNTY_EVERY := 3        # ganimet her bu kadar bölümde +$1 büyür

# --- Arınma: pazardan alınan paket destedeki zayıf bir sayı kartını kalıcı olarak çıkarır ---
const PURGE_MAX_RANK := 7           # yalnızca 2..7 arası sayı kartları çıkarılabilir (krallar ve Lethe kalır)
const PURGE_FAMILY_FLOOR := 6       # bir ailede en az bu kadar sayı kartı (2-10) kalmalı: aile mührü ve aile eli tıkanmasın

# --- Sonsuz Gece: yedi bölüm bitince koşu baştan, her bölümde hedef bu oranla büyüyerek sürer ---
const ENDLESS_GROWTH := 1.34        # son bölümden sonraki her bölüm için hedef çarpanı
const ENDLESS_REWARD_CAP := 4       # Sonsuz Gece'nin tur ödülüne eklediği en fazla $

# --- Pazar ---
const REROLL_BASE_COST := 2         # pazarın ilk yenilemesi
const REROLL_RAMP_EVERY := 2        # aynı pazar ziyaretinde her bu kadar yenilemede fiyat +$1
const SHOP_OFFERS := 3              # bir pazardaki paket sayısı

# --- Cadı bedelleri (seviye başına): efekt hesabı ile kart açıklaması aynı sayıyı okur ---
const GLUT_CUT := 0.25              # Oburluk: çarpandan düşülen
const LUST_CUT := 0.07              # Şehvet: karışık ailede çarpan kaybı oranı
const PRIDE_CUT := 0.05             # Kibir: çok kartta çarpan kaybı oranı
const PRIDE_SOLO_MULT := 3.0        # Kibir: tek kart nimeti (çarpan)

# --- Sıra değerleri (kartın `rank` alanı) ---
# 0 = cadı, 1 = Lethe (sırada hep en altta), 2..10 sayılar, 11 = Prenses, 12 = Kral
const RANK_LETHE := 1
const RANK_PRINCESS := 11
const RANK_KING := 12

const FAMILY_NAMES := ["Aşk", "Nefret", "Korku", "Utanç"]
const SIN_NAMES := ["Boş", "Öfke", "Açgözlülük", "Kıskançlık", "Tembellik", "Oburluk", "Şehvet", "Kibir"]
const ROLE_NAMES := ["Sayı", "Lethe", "Prenses", "Kral", "Cadı"]

# Bölüm sırası: her bölüm bir günah (klasik sıra)
const ANTE_SINS := [
	Sin.KIBIR, Sin.ACGOZLULUK, Sin.SEHVET, Sin.OFKE,
	Sin.OBURLUK, Sin.KISKANCLIK, Sin.TEMBELLIK,
]

# Günah mühürlerinin ana rengi (SIN_NAMES sırasıyla; Boş gri). Dört aile renginden ayrışsın diye seçildi.
const SIN_COLORS := [
	Color(0.55, 0.55, 0.60),  # Boş
	Color(0.95, 0.32, 0.10),  # Öfke: ateş kızılı
	Color(0.58, 0.82, 0.24),  # Açgözlülük: yeşil altın
	Color(0.18, 0.74, 0.46),  # Kıskançlık: zümrüt
	Color(0.40, 0.60, 0.92),  # Tembellik: çelik mavisi
	Color(0.80, 0.56, 0.28),  # Oburluk: kehribar
	Color(0.82, 0.16, 0.42),  # Şehvet: koyu kırmızı
	Color(0.96, 0.78, 0.26),  # Kibir: kraliyet altını
]

const FAMILY_COLORS := [
	Color(0.86, 0.30, 0.55),  # Aşk: pembe
	Color(0.90, 0.38, 0.17),  # Nefret: kızıl turuncu
	Color(0.52, 0.40, 0.84),  # Korku: mor
	Color(0.24, 0.66, 0.60),  # Utanç: camgöbeği
]


static func fmt(v: float) -> String:
	var s := "%.2f" % v
	return s.rstrip("0").rstrip(".")
