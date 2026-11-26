extends RefCounted

# Motiflerin her satırı bir piksel sırasıdır. Nokta zemini açık bırakır.
const ROSE := [
	"........gg........gg.......",
	".......gLLg......gLLg......",
	"........gg..iiii..gg.......",
	".........iiissssii.........",
	"......iiismmmhhmmsii.......",
	".....ismhhhmmsmmhhmsi......",
	"....ismhhmssiiissmmmsi.....",
	"....ishhmsimhLhmismhmsi....",
	"...ismhmssmhmmhsissmhsi....",
	"...ismmismhmsmmsimshhsi....",
	"...isssismhhiissiishmsi....",
	"....issmishhmmmsismhsi.....",
	"....ismmsisssssismhhsi.....",
	".....ismmmiiiiismhmsi......",
	"......issmhhhhhmmsii.......",
	".......iissmmmmmii.........",
	"....isssiiissssiisssi......",
	".....immmssiggiissmi.......",
	"......iisssiggiisii........",
	"...........iggi............",
	".....ii....iggi...iiii.....",
	"....ismii..iggi.iismhi.....",
	".....ismmi.iggiiismmi......",
	"......iissiggiisssii.......",
	".........iiggi.............",
	"..........iggi.............",
	"..........igi..............",
	"...........i...............",
]
const BLADE := [
	"............ig.............",
	".......m....iLg.....m......",
	"......mhm...iLLg...mhm.....",
	".......m....iLhgi...m......",
	"............iLhgi..........",
	"........s...iLhgi..........",
	".......ms...iLhgi...s......",
	"......mhs...iLhgi..sm......",
	".....mhms...iLhgi..shm.....",
	"....mhhms...iLhgi..smhm....",
	"...smhmmsm..iLhgi.msmhms...",
	"...smhmssms.iLhgi.shmhms...",
	"...smhhmssm.iLhgi.mhhmsi...",
	"....smhhmssmiLhgismhmsi....",
	".....ssmhmmmiLhgismmsi.....",
	"......issmssiLhgisssi......",
	"...igi...issiLhgisii..igi..",
	"...igLgi...iiLhgii..igLgi..",
	"....igLLgggggLhgggggLLgi...",
	".....iiggggggLLggggggii....",
	".........iiismmsiii........",
	"...........igggi...........",
	"...........ismmi...........",
	"...........igggi...........",
	"...........ismmi...........",
	"..........igLLggi..........",
	"...........ighgi...........",
	"............iii............",
]
const EYE := [
	".............g.............",
	"............gLg............",
	".............g.............",
	"......g......i......g......",
	".......g....igi....g.......",
	"........i...igi...i........",
	"....i...si..igi..is...i....",
	".....si..si.igi.is..is.....",
	"......si..iisssii..is......",
	"....i..iissmmhmmssii..i....",
	".....iismmhhhhhmmmmsii.....",
	"...iismhhhiisssiihhmmsii...",
	".iismhhhLismhhmsiLLhhmmsii.",
	"ismhhLLLismhLLmmsiLLLhhmmsi",
	".isshLLLishhiiimsiLLLhmssi.",
	"...isshLishhiiimsiLhhssi...",
	".....issismhhhhmsisssi.....",
	"......iisiismmssiisii......",
	".....is..iissssi..isi......",
	"....is..is..igi..is.is.....",
	".......is...igi...si.......",
	"......g.....igi....g.......",
	"............imi............",
	"...........imLmi...........",
	"...........ihLmi...........",
	"............imi............",
	".............i.............",
]
const MASK := [
	"......ii...........ii......",
	".....ighi.........ighi.....",
	".....ighgi.......igLgi.....",
	".....ishhggiiiiiggLhsi.....",
	".....ismhhhgggggLhhmsi.....",
	".....ismmhhhLLLhhhmsmi.....",
	".....issmmhhhLhhmmsmmi.....",
	".....ihsssmmhhhmmssmhi.....",
	".....imhhissmmmssihhmi.....",
	".....ismmiiisssiiimmsi.....",
	"......isssiiiLiiisssi......",
	"......ihhmmshLhsmhhmi......",
	"......immmsmhLhmshhmi......",
	".......imsmhhLhhmsmi.......",
	".......ismsmgLgmsmsi.......",
	"........imssgggssmi........",
	"........ihmmsssmhmi........",
	".........ihmiiimhi.........",
	".........imsi.ismi.........",
	"..........isi.isi..........",
	"...........ii.ii...........",
	".......ig.........gi.......",
	"......igLg.......gLgi......",
	"......ighg.......ghgi......",
	".......igi.......igi.......",
	"........i.........i........",
]
const FERRY := [
	".........ggg...............",
	".......ggLLg...............",
	"......gLLgg................",
	".....gLLg...........g......",
	".....gLLg..........gLg.....",
	"......gLLgg.........g......",
	".......ggLLgg..............",
	".........ggg....iii........",
	"...............ismmi.......",
	"..............ismhhmi......",
	"..............issgLsi...ig.",
	"..............issssi...ig..",
	".............ismmmsi..ig...",
	"............ismhhmsiiig....",
	"...........ismhhmsmhgi.....",
	"..........ismhhmsiigi......",
	".gg......ismmmmsiigi.....g.",
	".gLg....isssssiiigi....gLg.",
	".igLgggggggggggggiiiggLLgi.",
	"..isLhhhhhhhhhhhghhhhhLsi..",
	"...issmmmmmmsmmgmmmmmssi...",
	"....iissssssssgssssssii....",
	"......iiiiiiigiiiiiii......",
	"..mmm....mmmg......mmmm....",
	"....hhh....g...hhh.........",
	".......mm.gg......mmmm.....",
	"........ggg...hh...........",
]
const DIADEM := [
	".............g.............",
	"............gLg............",
	".............g.............",
	"......g.............g......",
	".....gLg....igi....gLg.....",
	"......g....igLgi....g......",
	"...........ihLhi...........",
	"....igi.....igi.....igi....",
	"...igLgi....igi....igLgi...",
	"....ighi...igLgi...ighi....",
	".....igi..igLmLgi..igi.....",
	".....iggiigLmhLmgiiggi.....",
	"..ii.igLgggmhLhmgggLgi.ii..",
	".ighi.igLLgmhLhmgLLgi.ighi.",
	"..iggi.igLgmmhmmgLgi.iggi..",
	"...iggiigLLgmmmgLLgiiggi...",
	"....igLggLLLgggLLLggLgi....",
	".....igLhhggLLLgghhLgi.....",
	"......iggmmhggghmmggi......",
	".......iggmhhLhhmggi.......",
	"........igggmmmgggi........",
	".........iiigggiii.........",
	"...........igLgi...........",
	"...........ihLhi...........",
	"............ihi............",
	".............i.............",
]
const CROWN := [
	"............igi............",
	"...........igLgi...........",
	"............igi............",
	"...igi.....igLgi.....igi...",
	"..igLgi....igLgi....igLgi..",
	"...igi....igLLLgi....igi...",
	"...iggi...igLhLgi...iggi...",
	"...igLgi.igLhmhLgi.igLgi...",
	".giigLLgigLhmmmhLgigLLgiig.",
	".gLigLLLgLhmmsmmhLgLLLgiLg.",
	".igLgLLLhhmmsssmmhhLLLgLgi.",
	"..igLhLhhmmssissmmhhLhLgi..",
	"..ighmmhmmssiisssmmhmmhgi..",
	"..igmmhmmsiiggggiismhmhgi..",
	"...igmsmsigghLhggismsmgi...",
	"...igsssigLhLhLhLgisssgi...",
	"...igggggghLhmhLhggggggi...",
	"...igLLLLLhmmsmmhLLLLLgi...",
	"...igLggggghmmmgggggLLgi...",
	"...ighgmmgLLhhhLLgmmghgi...",
	"...igggmmgggLLLgggmmgggi...",
	"....iggLLgggggggggLLggi....",
	".....iiggLLLhhhLLLggii.....",
	".......iiigggggggiii.......",
	"...........iiiii...........",
]
const WITCH := [
	"...............iiiii.......",
	".............iismhhsi......",
	"............ismhhiisi......",
	"...........ismhhi...i......",
	"..........ismhhmi..........",
	".........ismhhsmi..........",
	"........ismhhmsmmi.........",
	".......issmmmssmmi.........",
	"......iggggggmsmmi.........",
	".....igLLgggggggmsi........",
	"...iissgggLLggggggsii......",
	".iissmhmmmggLLLLggmmmsii...",
	"issmmmhhhhhmmmmmmmhhhhmmsi.",
	".iiissmmmmsssiiissmmmmssii.",
	"....ismisgLgi..igLgisi.....",
	"....ismhisssi..isssisi.....",
	"...ismhmishmmggmhmsismi....",
	"...ismmmishhmggmhmsismmi...",
	"..ismhmmsishhmmmhsiismhmi..",
	".ismhhmsiiismssmsi.ismhmi..",
	"..issmsi..iisggsi..issmmsi.",
	"....issiiismmhhmsiii.iissi.",
	"......iismmhhmmhhmmsii.....",
	"....iismmmmssggssmmmmmsi...",
	"...ismmmssiigLLgiissmmmmi..",
	"..ismmssii...gg...iissmmsi.",
	".isssii...............iissi",
]
const FAMILIES := [ROSE, BLADE, EYE, MASK]
const FIGURES := [FERRY, DIADEM, CROWN, WITCH]
static var _plates: Dictionary[int, ImageTexture] = {}
const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
# Gravür kartta 32x30 mantıksal piksellik yer kaplar; doku 2x yoğunlukta (64x60) üretilir.
const LOGICAL_W := 32
const LOGICAL_H := 30
const PLATE_W := 64
const PLATE_H := 60
const DENSITY := 2.0
const PIP := 5                    # sayı kartı noktasının kenarı (piksel)
const PIP_STEP := 11              # noktalar arası dikey adım
const SHADOW := Color(0.05, 0.02, 0.10, 0.38)
const SEAL_AT := Vector2i(2, 0)   # cadı gravüründe günah mührünün sol üst köşesi
const SinSigil := preload("res://scripts/ui/sin_sigil.gd")
const Polish := preload("res://scripts/ui/pixel_polish.gd")


## Önbellek anahtarı: sayı kartlarında nokta sayısı, cadılarda günah numarası anahtara girer; diğer rollerde girmez.
static func plate_key(family: int, role: int, rank := 0) -> int:
	return (family * Defs.Role.size() + role) * 16 + _variant(role, rank)


## Aynı rolün farklı gravürleri: sayı kartında nokta sayısı, cadıda günah (0 = günahsız, mühürsüz).
static func _variant(role: int, rank: int) -> int:
	if role == Defs.Role.NUMBER:
		return rank
	return rank if role == Defs.Role.WITCH and SinSigil.valid(rank) else 0


## Gravür dokusu. Sayı kartlarında `rank` verilirse kenarlara o sayı kadar altın nokta (pip) dizilir;
## cadıda `rank` günahın numarasıdır ve sol üst köşeye o günahın mührü basılır.
static func plate(family: int, role: int, rank := 0) -> Texture2D:
	var key := plate_key(family, role, rank)
	if _plates.has(key):
		return _plates[key]
	var texture := ImageTexture.create_from_image(plate_image(family, role, rank))
	_plates[key] = texture
	return texture


static func has_plate(family: int, role: int, rank := 0) -> bool:
	return _plates.has(plate_key(family, role, rank))


## Arka planda hazırlanmış dokuyu önbelleğe koyar; ana iş parçacığı aynı gravürü daha önce
## kendisi ürettiyse eskisi korunur (kartlar tek bir dokuyu paylaşsın).
static func store_plate(family: int, role: int, rank: int, texture: ImageTexture) -> void:
	var key := plate_key(family, role, rank)
	if not _plates.has(key):
		_plates[key] = texture


## Gravürün piksel verisi. Sahne ağacına ve paylaşılan duruma dokunmaz, bu yüzden işçi iş parçacığında da çalışır.
static func plate_image(family: int, role: int, rank := 0) -> Image:
	var variant := _variant(role, rank)
	var pips := variant if role == Defs.Role.NUMBER else 0
	var dye: Color = Defs.FAMILY_COLORS[family]
	var tones := {
		"i": Color("#24182e"),
		"s": PixelArt.shade(dye, -0.84),   # gölge mora, ışık sıcak sarıya kayar (bkz. PixelArt.shade)
		"m": PixelArt.shade(dye, -0.19),
		"h": PixelArt.shade(dye, 0.50),
		"g": Color("#b48149"),
		"L": Color("#ffe1a1"),
	}
	var motif: Array = Polish.blend_tones(PixelArt.upscale(FAMILIES[family] if role == Defs.Role.NUMBER else FIGURES[role - 1]))
	var img := Image.create_empty(PLATE_W, PLATE_H, false, Image.FORMAT_RGBA8)
	img.fill(Color.TRANSPARENT)
	var glow := glow_color(family, role, variant)
	_backdrop(img, role, glow, pips if role == Defs.Role.NUMBER else variant)
	var top := floori((img.get_height() - motif.size()) * 0.5)
	for y in motif.size():
		var row: String = motif[y]
		var left := floori((img.get_width() - row.length()) * 0.5)
		for x in row.length():
			if tones.has(row[x]):
				img.set_pixel(left + x, top + y, tones[row[x]])
	_selective_outline(img, tones["i"])
	Polish.rim_and_bounce(img, tones["i"], dye)
	Polish.gold_glints(img, tones["L"], family * 5 + role, 1 if role == Defs.Role.NUMBER else 2)
	if pips > 0:
		_pips(img, pips, tones)
	if role == Defs.Role.WITCH and variant > 0:
		_sin_seal(img, variant)
	if role != Defs.Role.NUMBER:
		Polish.family_crest(img, family, dye, tones["i"])   # soyluların boş köşesine ailenin arması
		Polish.motes(img, family * 5 + role, glow, 7, family)
	_cast_shadow(img)
	return img


## Cadının günah mührü sol üst köşeye basılır: o köşe şapkanın solunda boştur, mühür figürü kapatmaz.
## Mührün saydam köşeleri altındaki gravüre dokunmaz; yalnızca dolu pikseller yazılır.
static func _sin_seal(img: Image, sin: int) -> void:
	var seal := SinSigil.image(sin)
	for y in seal.get_height():
		for x in seal.get_width():
			var px := seal.get_pixel(x, y)
			if px.a > 0.5:
				img.set_pixel(SEAL_AT.x + x, SEAL_AT.y + y, px)


## Gravürün ışığının rengi: aile boyasının açığı; günahlı cadıda günahın rengine çalar.
static func glow_color(family: int, role: int, rank: int) -> Color:
	var glow: Color = Defs.FAMILY_COLORS[family].lightened(0.28)
	if role == Defs.Role.WITCH and SinSigil.valid(rank):
		glow = glow.lerp(Defs.SIN_COLORS[rank].lightened(0.15), 0.45)
	return glow


## Motifin arkasında noktalı (dither) bir ışık havuzu. Sayı kartlarında yüksek sayı daha parlak yanar (`rank`: nokta sayısı;
## cadıda günah numarası ve ışık günahın rengine çalar);
## Kral'ın ardında ışınlar, Prenses'in ardında kemer, Lethe'nin ardında nehir dalgaları, Cadı'nın ardında dolunay vardır.
static func _backdrop(img: Image, role: int, glow: Color, rank: int) -> void:
	var center := Vector2(PLATE_W / 2.0, PLATE_H / 2.0)
	var reach := 16.0 * DENSITY
	for y in PLATE_H:
		for x in PLATE_W:
			var p := Vector2(x + 0.5, y + 0.5)
			var d := p.distance_to(center)
			if d > reach:
				continue
			var falloff := 1.0 - d / reach
			var s := 0.0
			match role:
				Defs.Role.KING:
					var ray := absf(sin(atan2(p.y - center.y, p.x - center.x) * 6.0))
					s = falloff * (0.75 if ray > 0.82 else 0.14)
				Defs.Role.PRINCESS:
					s = 0.7 if absf(d - 13.0 * DENSITY) < 0.75 * DENSITY else falloff * 0.2
				Defs.Role.LETHE:
					s = 0.5 if (d > 5.0 * DENSITY and d < 15.0 * DENSITY and int(d / DENSITY) % 4 == 1) else 0.08
				Defs.Role.WITCH:
					s = 0.5 if d < 12.5 * DENSITY else 0.0
					if d < 12.5 * DENSITY and p.distance_to(center + Vector2(4.0, -3.0) * DENSITY) < 10.5 * DENSITY:
						s = 0.0   # dolunayın bir kenarı gölgeli: hilale dönüşür
				_:
					s = falloff * (0.30 + rank * 0.035)
			var cell: int = BAYER[(y & 3) * 4 + (x & 3)]
			if s > (cell + 0.5) / 16.0:
				img.set_pixel(x, y, Color(glow, 0.30))


## Seçici kontur (sel-out): motifin dış silüetindeki koyu kontur aynen kalır, ama motifin içindeki kontur
## pikselleri komşu dolgunun rengine doğru ısınır. Böylece iç çizgiler siyah mürekkep yerine renkli gölge gibi
## okunur; ışıklı yüzeyin yanındaki çizgi daha sıcak, gölgeli yüzeyin yanındaki daha koyu kalır.
static func _selective_outline(img: Image, ink: Color) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var source := img.duplicate() as Image   # komşuluk hep özgün resimden okunur, yazılanlardan değil
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			var px := source.get_pixel(x, y)
			if px.a < 0.95 or not px.is_equal_approx(ink):
				continue
			var open_sides := 0
			var fill_sum := Color(0, 0, 0, 0)
			var fills := 0
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n := source.get_pixel(x + d.x, y + d.y)
				if n.a < 0.95:
					open_sides += 1
				elif not n.is_equal_approx(ink):
					fill_sum += n
					fills += 1
			if open_sides > 0 or fills == 0:
				continue   # dış silüet ya da tek başına duran çizgi: koyu kalır
			var warm := fill_sum / float(fills)
			img.set_pixel(x, y, ink.lerp(Color(warm, 1.0), 0.42))


## Sayı kartı noktaları: sol sütunda sayının yarısı (yukarı yuvarlanır), sağ sütunda kalanı.
## Her nokta 5x5 altın küre gibi işlenir: sol üst parlak, sağ alt koyu, kenar köşeleri yuvarlak, orta dolgun.
static func _pips(img: Image, count: int, tones: Dictionary) -> void:
	for side in 2:
		var n := (count + 1) / 2 if side == 0 else count / 2
		var span := (n - 1) * PIP_STEP + PIP
		var start := (PLATE_H - span) / 2
		var x0 := 0 if side == 0 else PLATE_W - PIP
		for k in n:
			_pip(img, Vector2i(x0, start + k * PIP_STEP), tones)


static func _pip(img: Image, at: Vector2i, tones: Dictionary) -> void:
	for dy in PIP:
		for dx in PIP:
			if (dx == 0 or dx == PIP - 1) and (dy == 0 or dy == PIP - 1):
				continue   # köşeler kırpık: nokta yuvarlak okunur
			var tone: Color = tones["g"]
			if dx + dy <= 2:
				tone = tones["L"]
			elif dx + dy >= PIP * 2 - 4:
				tone = tones["i"]
			elif dx + dy >= PIP * 2 - 5:
				tone = tones["g"].darkened(0.28)
			img.set_pixelv(at + Vector2i(dx, dy), tone)


## Motifin sağ alt yanına iki piksellik koyu gölge düşer (yakın piksel koyu, uzaktaki yarı soluk):
## gravür zeminden ayrılıp yükselir.
static func _cast_shadow(img: Image) -> void:
	for y in range(PLATE_H - 1, 1, -1):
		for x in range(PLATE_W - 1, 1, -1):
			if img.get_pixel(x, y).a >= 0.5:
				continue
			if img.get_pixel(x - 1, y - 1).a > 0.95:
				img.set_pixel(x, y, SHADOW)
			elif img.get_pixel(x - 2, y - 2).a > 0.95:
				img.set_pixel(x, y, Color(SHADOW, SHADOW.a * 0.55))
