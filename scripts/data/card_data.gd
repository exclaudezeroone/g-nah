class_name CardData
extends Resource
## Tek bir kart. Deste, el ve geliştirmeler bu nesneleri paylaşır;
## rol paketi `bonus_points`, cadı paketi `sin`/`level` alanını değiştirir.

@export var family: Defs.Family = Defs.Family.ASK
@export var rank: int = 0
@export var role: Defs.Role = Defs.Role.NUMBER
@export var base_points: int = 0
@export var bonus_points: int = 0            # rol paketlerinden gelen kalıcı artı
@export var sin: Defs.Sin = Defs.Sin.NONE    # yalnızca cadılar
@export var level: int = 0                   # cadı seviyesi (0 = boş, 1..7)


static func make(fam: Defs.Family, r: int) -> CardData:
	var c := CardData.new()
	c.family = fam
	c.rank = r
	match r:
		0:
			c.role = Defs.Role.WITCH
			c.base_points = 0
		Defs.RANK_LETHE:
			c.role = Defs.Role.LETHE
			c.base_points = 11
		Defs.RANK_PRINCESS:
			c.role = Defs.Role.PRINCESS
			c.base_points = 12
		Defs.RANK_KING:
			c.role = Defs.Role.KING
			c.base_points = 13
		_:
			c.role = Defs.Role.NUMBER
			c.base_points = r
	return c


## 4 aile x 13 kart = 52 kartlık standart deste.
static func standard_deck() -> Array[CardData]:
	var out: Array[CardData] = []
	for fam in 4:
		for r in 13:
			out.append(CardData.make(fam as Defs.Family, r))
	return out


func is_witch() -> bool:
	return role == Defs.Role.WITCH


## Köşede yazan kısa işaret.
func corner_label() -> String:
	match role:
		Defs.Role.PRINCESS: return "P"
		Defs.Role.KING: return "K"
		Defs.Role.WITCH: return "C"
		_: return str(rank)


func display_name() -> String:
	var fam: String = Defs.FAMILY_NAMES[family]
	if is_witch():
		return "%s Cadısı" % fam
	if role == Defs.Role.NUMBER:
		return "%s %d" % [fam, rank]
	return "%s %s" % [fam, Defs.ROLE_NAMES[role]]
