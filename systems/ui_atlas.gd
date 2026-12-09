extends RefCounted
# Atlas produced from the ten approved concept sheets, not screenshots of UI.
# Atlas coordinates are original crop bounds, no stretched grid cells.
const PATH := "res://assets/art/ui_kit/colapso_ui_atlas.png"
const SIZE := Vector2i(2560,1980)
const REGIONS := {
	"operator_portrait": Rect2(71,2,178,176),
	"campaign_city": Rect2(432,68,95,43),
	"containment": Rect2(737,67,126,46),
	"extraction": Rect2(1059,66,122,48),
	"survival": Rect2(1377,66,125,47),
	"vip": Rect2(1645,68,230,43),
	"power": Rect2(2002,71,155,37),
	"vaccine": Rect2(2338,71,123,37),
	"supply_crate": Rect2(77,233,165,74),
	"icon_play": Rect2(470,259,19,21),
	"icon_confirm": Rect2(787,258,26,23),
	"icon_delete": Rect2(1109,257,21,25),
	"icon_warning": Rect2(1428,256,23,28),
	"icon_settings": Rect2(1749,258,22,24),
	"icon_lock": Rect2(2068,258,24,24),
	"icon_back": Rect2(2391,260,18,20),
	"icon_next": Rect2(152,440,16,20),
	"operator_silhouette": Rect2(418,362,123,176),
	"icon_home": Rect2(788,439,23,21),
	"icon_arsenal": Rect2(1105,442,29,16),
	"icon_armor": Rect2(1429,440,21,20),
	"icon_workshop": Rect2(1748,439,23,21),
	"icon_training": Rect2(2068,440,24,20),
	"icon_achievement": Rect2(2387,439,25,21),
	"icon_mail": Rect2(148,620,24,19),
	"region_port": Rect2(400,610,159,39),
	"region_lab": Rect2(724,611,152,38),
	"icon_boss": Rect2(1107,616,26,28),
	"icon_star": Rect2(1427,619,26,22),
	"icon_map": Rect2(1747,617,25,26),
	"icon_target": Rect2(2066,615,28,30),
	"rank_emblem": Rect2(2352,594,95,71),
	"medal_containment": Rect2(129,770,62,79),
	"medal_extraction": Rect2(449,770,62,79),
	"medal_survival": Rect2(770,770,60,79),
	"medal_hunter": Rect2(1091,770,58,79),
	"medal_service": Rect2(1410,770,59,79),
	"weapon_rifle": Rect2(1602,786,316,48),
	"weapon_smg": Rect2(2021,784,118,51),
	"weapon_shotgun": Rect2(2343,786,113,47),
	"weapon_pistol": Rect2(105,968,110,44),
	"weapon_knife": Rect2(446,974,68,31),
	"weapon_axe": Rect2(764,969,71,41),
	"ammo_rifle": Rect2(1100,971,39,38),
	"ammo_shotgun": Rect2(1424,973,32,33),
	"grenade": Rect2(1742,968,35,43),
	"medkit": Rect2(2058,972,44,36),
	"armor_helmet": Rect2(2377,966,45,48),
	"armor_vest": Rect2(133,1147,54,46),
	"armor_gloves": Rect2(459,1149,42,42),
	"armor_boots": Rect2(775,1152,50,35),
	"armor_backpack": Rect2(1089,1147,61,45),
	"radio": Rect2(1423,1147,34,46),
	"workshop_scene": Rect2(1609,1111,301,118),
	"mod_chip": Rect2(2045,1145,70,49),
	"component_circuit": Rect2(2381,1156,38,28),
	"component_wire": Rect2(141,1336,37,27),
	"concept_minimap": Rect2(410,1281,139,138),
	"hud_health": Rect2(788,1339,24,21),
	"hud_shield": Rect2(1108,1339,23,22),
	"hud_energy": Rect2(1428,1340,23,19),
	"hud_infection": Rect2(1741,1340,38,20),
	"hud_boss": Rect2(2053,1321,54,57),
	"hud_hazard": Rect2(2363,1319,73,62),
	"currency_credit": Rect2(145,1515,30,29),
	"currency_parts": Rect2(465,1516,29,28),
	"currency_token": Rect2(787,1514,26,32),
	"crate_basic": Rect2(1075,1507,90,46),
	"crate_supply": Rect2(1393,1507,93,46),
	"crate_tactical": Rect2(1713,1507,93,46),
	"crate_advanced": Rect2(2035,1507,90,46),
	"crate_premium": Rect2(2353,1507,94,46),
	"settings_scene": Rect2(93,1647,134,125),
	"icon_audio": Rect2(459,1698,41,23),
	"icon_controls": Rect2(780,1698,40,23),
	"icon_accessibility": Rect2(1105,1696,29,28),
	"icon_language": Rect2(1426,1696,27,27),
	"icon_system": Rect2(1744,1696,31,27),
	"result_success": Rect2(2010,1659,140,101),
	"result_failure": Rect2(2256,1696,287,28),
	"result_levelup": Rect2(108,1869,103,41),
	"result_reward": Rect2(371,1855,218,69),
	"result_extraction": Rect2(681,1844,237,91),
	"future_event_horde": Rect2(1032,1865,175,49),
	"future_season": Rect2(1380,1842,119,96)
}
static var _regions: Dictionary = {}
const MODERN_PATH := "res://assets/art/ui_modern/"
static var _modern: Dictionary = {}
static var _catalog_ids: Array[String] = []
static var _modern_checked: bool = false

static func available() -> bool:
	return ResourceLoader.exists(PATH,"Texture2D")

# Load only requested crops, never complete source sheets. All old assets
# remain an offline-safe fallback until the separately verified pack exists.
static func modern(id: String) -> Texture2D:
	if _modern.has(id):
		return _modern[id] as Texture2D
	var path := MODERN_PATH+id+".png"
	var result: Texture2D = null
	if ResourceLoader.exists(path,"Texture2D"):
		result = ResourceLoader.load(path,"Texture2D") as Texture2D
	_modern[id] = result
	return result

static func modern_or(id: String,fallback: Texture2D) -> Texture2D:
	var texture := modern(id)
	return texture if texture!=null else fallback

static func crate_art(grade: int,fallback: Texture2D) -> Texture2D:
	var ids := ["crate_basic","crate_supply","crate_blue","crate_tactical","crate_advanced","crate_premium","crate_tactical","crate_infected"]
	return modern_or(str(ids[clampi(grade,0,ids.size()-1)]),fallback)

static func catalog_ids() -> Array[String]:
	if not _modern_checked:
		_modern_checked = true
		for id in REGIONS:
			_catalog_ids.append(str(id))
		if FileAccess.file_exists(MODERN_PATH+"manifest.json"):
			var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(MODERN_PATH+"manifest.json"))
			if raw is Dictionary and raw.get("assets") is Dictionary:
				for id in raw["assets"]:
					if not _catalog_ids.has(str(id)):
						_catalog_ids.append(str(id))
		_catalog_ids.sort()
	return _catalog_ids.duplicate()

static func art(id: String) -> Texture2D:
	var new_texture := modern(id)
	if new_texture!=null:
		return new_texture
	if not REGIONS.has(id) or not available():
		return null
	if _regions.has(id):
		return _regions[id] as Texture2D
	var sheet := ResourceLoader.load(PATH,"Texture2D") as Texture2D
	if sheet==null or Vector2i(sheet.get_size())!=SIZE:
		return null
	var region := AtlasTexture.new()
	region.atlas = sheet
	region.region = REGIONS[id]
	region.filter_clip = true
	_regions[id] = region
	return region

static func picture(parent: Control,id: String,dimensions: Vector2) -> TextureRect:
	var image := TextureRect.new()
	image.texture = art(id)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.custom_minimum_size = dimensions
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(image)
	return image

static func icon(button: Button,id: String,maximum: int=24) -> void:
	var image := art(id)
	if image!=null:
		button.icon = image
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width",maximum)
